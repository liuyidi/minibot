import { BusinessError } from '@kit.BasicServicesKit';
import { webSocket } from '@kit.NetworkKit';
import {
  ConnectionStatus,
  InboundEvent,
  OutboundMedia,
  StreamError,
  WorkspaceScope,
} from './types';

export type Unsubscribe = () => void;
export type EventHandler = (ev: InboundEvent) => void;
export type StatusHandler = (status: ConnectionStatus) => void;
export type ErrorHandler = (error: StreamError) => void;
export type ReauthFn = () => Promise<string | null>;

interface PendingNewChat {
  resolve: (chatId: string) => void;
  reject: (err: Error) => void;
  timerId: number;
}

interface WorkspaceScopePayload {
  path: string;
}

interface AttachFrame {
  type: string;
  chat_id: string;
}

interface AbortFrame {
  type: string;
  chat_id: string;
}

interface MessageFrame {
  type: string;
  chat_id: string;
  content: string;
  webui: boolean;
  turn_id?: string;
  media?: OutboundMedia[];
}

interface NewChatFrame {
  type: string;
  workspace_scope?: WorkspaceScopePayload;
}

/**
 * Multiplexed WebSocket client (one socket, many chat_ids).
 * Mirrors packages/minibot-client MinibotWsClient.
 */
export class MinibotWsClient {
  private static readonly PENDING_INBOUND_MAX: number = 2000;

  private socket: webSocket.WebSocket | null = null;
  private statusHandlers: Map<string, StatusHandler> = new Map();
  private errorHandlers: Map<string, ErrorHandler> = new Map();
  private chatHandlers: Map<string, Map<string, EventHandler>> = new Map();
  private pendingInboundByChat: Map<string, InboundEvent[]> = new Map();
  private knownChats: Set<string> = new Set();
  private sendQueue: string[] = [];
  private reconnectAttempts: number = 0;
  private reconnectTimerId: number = -1;
  private shouldReconnect: boolean;
  private maxBackoffMs: number;
  private currentUrl: string;
  private statusValue: ConnectionStatus = 'idle';
  private readyChatIdValue: string | null = null;
  private intentionallyClosed: boolean = false;
  private debug: boolean;
  private onReauth: ReauthFn | null = null;
  private pendingNewChat: PendingNewChat | null = null;
  private handlerSeq: number = 0;

  constructor(
    url: string,
    reconnect: boolean = true,
    maxBackoffMs: number = 15_000,
    debug: boolean = false,
  ) {
    this.currentUrl = url;
    this.shouldReconnect = reconnect;
    this.maxBackoffMs = maxBackoffMs;
    this.debug = debug;
  }

  get status(): ConnectionStatus {
    return this.statusValue;
  }

  get defaultChatId(): string | null {
    return this.readyChatIdValue;
  }

  updateUrl(url: string): void {
    this.currentUrl = url;
  }

  setOnReauth(fn: ReauthFn | null): void {
    this.onReauth = fn;
  }

  onStatus(handler: StatusHandler): Unsubscribe {
    const id = `${++this.handlerSeq}`;
    this.statusHandlers.set(id, handler);
    handler(this.statusValue);
    return (): void => {
      this.statusHandlers.delete(id);
    };
  }

  onError(handler: ErrorHandler): Unsubscribe {
    const id = `${++this.handlerSeq}`;
    this.errorHandlers.set(id, handler);
    return (): void => {
      this.errorHandlers.delete(id);
    };
  }

  onChat(chatId: string, handler: EventHandler): Unsubscribe {
    const id = `${++this.handlerSeq}`;
    let handlers = this.chatHandlers.get(chatId);
    if (!handlers) {
      handlers = new Map();
      this.chatHandlers.set(chatId, handlers);
    }
    handlers.set(id, handler);
    const pending = this.pendingInboundByChat.get(chatId);
    if (pending && pending.length > 0) {
      this.pendingInboundByChat.delete(chatId);
      for (const ev of pending) {
        handler(ev);
      }
    }
    this.attach(chatId);
    return (): void => {
      const current = this.chatHandlers.get(chatId);
      if (!current) {
        return;
      }
      current.delete(id);
      if (current.size === 0) {
        this.chatHandlers.delete(chatId);
      }
    };
  }

  connect(): void {
    if (this.socket) {
      return;
    }
    this.intentionallyClosed = false;
    this.setStatus('connecting');
    const sock = webSocket.createWebSocket();
    this.socket = sock;

    sock.on('open', (_err: BusinessError, _value: Object) => {
      this.handleOpen();
    });
    sock.on('message', (_err: BusinessError, value: string | ArrayBuffer) => {
      const text = typeof value === 'string' ? value : '';
      this.handleMessage(text);
    });
    sock.on('close', (_err: BusinessError, _value: webSocket.CloseResult) => {
      this.handleClose();
    });
    sock.on('error', (_err: BusinessError) => {
      if (this.debug) {
        console.warn('[minibot ws] error');
      }
      this.handleClose();
    });

    sock.connect(this.currentUrl, (err: BusinessError) => {
      if (err) {
        if (this.debug) {
          console.warn(`[minibot ws] connect failed: ${err.message}`);
        }
        this.handleClose();
      }
    });
  }

  close(): void {
    this.intentionallyClosed = true;
    if (this.reconnectTimerId >= 0) {
      clearTimeout(this.reconnectTimerId);
      this.reconnectTimerId = -1;
    }
    const sock = this.socket;
    this.socket = null;
    if (sock) {
      try {
        sock.close();
      } catch (_e) {
        // ignore
      }
    }
    this.setStatus('closed');
  }

  newChat(timeoutMs: number = 5_000, workspaceScope?: WorkspaceScope | null): Promise<string> {
    if (this.pendingNewChat) {
      return Promise.reject(new Error('newChat already in flight'));
    }
    return new Promise<string>((resolve: (v: string) => void, reject: (e: Error) => void) => {
      const timerId = setTimeout((): void => {
        this.pendingNewChat = null;
        reject(new Error('newChat timed out'));
      }, timeoutMs) as number;
      const pending: PendingNewChat = { resolve: resolve, reject: reject, timerId: timerId };
      this.pendingNewChat = pending;
      const frame: NewChatFrame = { type: 'new_chat' };
      if (workspaceScope?.path) {
        const scope: WorkspaceScopePayload = { path: workspaceScope.path };
        frame.workspace_scope = scope;
      }
      this.queueSend(JSON.stringify(frame));
    });
  }

  attach(chatId: string): void {
    this.knownChats.add(chatId);
    if (this.socket && this.statusValue === 'open') {
      const frame: AttachFrame = { type: 'attach', chat_id: chatId };
      this.queueSend(JSON.stringify(frame));
    }
  }

  sendMessage(chatId: string, content: string, media?: OutboundMedia[], turnId?: string): void {
    this.knownChats.add(chatId);
    const frame: MessageFrame = {
      type: 'message',
      chat_id: chatId,
      content: content,
      webui: true,
    };
    if (turnId) {
      frame.turn_id = turnId;
    }
    if (media && media.length > 0) {
      frame.media = media;
    }
    this.queueSend(JSON.stringify(frame));
  }

  abort(chatId: string): void {
    const frame: AbortFrame = { type: 'abort', chat_id: chatId };
    this.queueSend(JSON.stringify(frame));
  }

  send(frame: Record<string, Object>): void {
    this.queueSend(JSON.stringify(frame));
  }

  private setStatus(status: ConnectionStatus): void {
    if (this.statusValue === status) {
      return;
    }
    this.statusValue = status;
    this.statusHandlers.forEach((handler: StatusHandler) => {
      handler(status);
    });
  }

  private handleOpen(): void {
    this.setStatus('open');
    this.reconnectAttempts = 0;
    this.knownChats.forEach((chatId: string) => {
      const frame: AttachFrame = { type: 'attach', chat_id: chatId };
      this.rawSend(JSON.stringify(frame));
    });
    const queued = this.sendQueue.splice(0);
    for (const frame of queued) {
      this.rawSend(frame);
    }
  }

  private handleMessage(text: string): void {
    let parsed: InboundEvent;
    try {
      parsed = JSON.parse(text) as InboundEvent;
    } catch (_e) {
      if (this.debug) {
        console.warn('[minibot ws] invalid JSON');
      }
      return;
    }
    if (!parsed.event) {
      return;
    }
    if (this.debug) {
      console.info(`[minibot ws] ${parsed.event} ${parsed.chat_id ?? ''}`);
    }

    if (parsed.event === 'ready') {
      const chatId = parsed.chat_id;
      if (chatId) {
        this.readyChatIdValue = chatId;
        this.knownChats.add(chatId);
      }
      return;
    }

    if (parsed.event === 'attached') {
      const chatId = parsed.chat_id;
      if (chatId) {
        this.knownChats.add(chatId);
        if (this.pendingNewChat) {
          clearTimeout(this.pendingNewChat.timerId);
          this.pendingNewChat.resolve(chatId);
          this.pendingNewChat = null;
        }
        this.dispatch(chatId, parsed);
      }
      return;
    }

    if (parsed.event === 'error') {
      if (parsed.detail === 'workspace_scope_rejected') {
        const streamErr: StreamError = {
          kind: 'workspace_scope_rejected',
          reason: parsed.reason,
          chatId: parsed.chat_id,
        };
        this.emitError(streamErr);
      }
      if (this.pendingNewChat) {
        clearTimeout(this.pendingNewChat.timerId);
        this.pendingNewChat.reject(new Error(parsed.detail ?? 'server error'));
        this.pendingNewChat = null;
      }
    }

    if (parsed.chat_id) {
      this.dispatch(parsed.chat_id, parsed);
    }
  }

  private dispatch(chatId: string, ev: InboundEvent): void {
    const handlers = this.chatHandlers.get(chatId);
    if (handlers && handlers.size > 0) {
      handlers.forEach((handler: EventHandler) => {
        handler(ev);
      });
      return;
    }
    let q = this.pendingInboundByChat.get(chatId);
    if (!q) {
      q = [];
      this.pendingInboundByChat.set(chatId, q);
    }
    q.push(ev);
    const over = q.length - MinibotWsClient.PENDING_INBOUND_MAX;
    if (over > 0) {
      q.splice(0, over);
    }
  }

  private handleClose(): void {
    this.socket = null;
    if (this.pendingNewChat) {
      clearTimeout(this.pendingNewChat.timerId);
      this.pendingNewChat.reject(new Error('socket closed'));
      this.pendingNewChat = null;
    }
    if (this.intentionallyClosed || !this.shouldReconnect) {
      this.setStatus('closed');
      return;
    }
    this.scheduleReconnect();
  }

  private emitError(error: StreamError): void {
    this.errorHandlers.forEach((handler: ErrorHandler) => {
      try {
        handler(error);
      } catch (_e) {
        // ignore
      }
    });
  }

  private scheduleReconnect(): void {
    this.setStatus('reconnecting');
    const attempt = this.reconnectAttempts;
    this.reconnectAttempts += 1;
    const shift = Math.min(attempt, 5);
    const delayMs = Math.min(500 * Math.pow(2, shift), this.maxBackoffMs);
    if (this.reconnectTimerId >= 0) {
      clearTimeout(this.reconnectTimerId);
    }
    this.reconnectTimerId = setTimeout((): void => {
      this.reconnectTimerId = -1;
      void this.reconnect();
    }, delayMs) as number;
  }

  private async reconnect(): Promise<void> {
    if (this.onReauth) {
      try {
        const next = await this.onReauth();
        if (next) {
          this.currentUrl = next;
        }
      } catch (_e) {
        // keep old url
      }
    }
    this.connect();
  }

  private queueSend(frame: string): void {
    const open = this.socket !== null && this.statusValue === 'open';
    if (open) {
      this.rawSend(frame);
      return;
    }
    this.sendQueue.push(frame);
    if (!this.socket) {
      this.connect();
    }
  }

  private rawSend(frame: string): void {
    const sock = this.socket;
    if (!sock) {
      this.sendQueue.push(frame);
      return;
    }
    sock.send(frame, (err: BusinessError) => {
      if (err) {
        this.sendQueue.push(frame);
        if (this.debug) {
          console.warn('[minibot ws] send failed / queued');
        }
      }
    });
  }
}
