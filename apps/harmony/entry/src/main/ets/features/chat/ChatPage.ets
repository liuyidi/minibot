import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { util } from '@kit.ArkTS';
import {
  InboundEvent,
  OutboundMedia,
  SessionKey,
  SessionSummary,
  Unsubscribe,
} from 'minibot_client';
import { AppModel } from '../../services/AppModel';
import { NestedNavBar } from '../../theme/AppIcons';
import { BrandPalette } from '../../theme/BrandPalette';

class ChatAttachment {
  id: string;
  filename: string;
  mediaType: string;
  dataUrl: string;

  constructor(id: string, filename: string, mediaType: string, dataUrl: string) {
    this.id = id;
    this.filename = filename;
    this.mediaType = mediaType;
    this.dataUrl = dataUrl;
  }

  label(): string {
    return this.filename.length > 0 ? this.filename : 'image';
  }
}

class ChatMessage {
  id: string;
  role: string;
  content: string;
  reasoning: string;
  isStreaming: boolean;
  attachments: ChatAttachment[];

  constructor(
    id: string,
    role: string,
    content: string,
    reasoning: string = '',
    isStreaming: boolean = false,
    attachments: ChatAttachment[] = [],
  ) {
    this.id = id;
    this.role = role;
    this.content = content;
    this.reasoning = reasoning;
    this.isStreaming = isStreaming;
    this.attachments = attachments;
  }
}

const MAX_ATTACHMENTS = 4;
const MAX_FILE_BYTES = 6 * 1024 * 1024;

@ComponentV2
export struct ChatPage {
  @Param appModel: AppModel = new AppModel();
  @Param brand: BrandPalette = BrandPalette.Light;
  @Param session: SessionSummary = {
    id: '',
    key: '',
    title: '',
    preview: '',
  };
  @Param onBack: () => void = () => {
  };

  @Local messages: ChatMessage[] = [];
  @Local draft: string = '';
  @Local pending: ChatAttachment[] = [];
  @Local isStreaming: boolean = false;
  @Local isImporting: boolean = false;
  @Local errorText: string = '';
  @Local streamingAssistantId: string = '';
  private unsub: Unsubscribe | null = null;
  private chatId: string = '';

  aboutToAppear(): void {
    this.chatId = SessionKey.bareId(this.session.key);
    void this.bootstrapChat();
  }

  aboutToDisappear(): void {
    if (this.unsub) {
      this.unsub();
      this.unsub = null;
    }
  }

  private get zh(): boolean {
    return this.appModel.preferences.isZh;
  }

  private get canSend(): boolean {
    return (this.draft.trim().length > 0 || this.pending.length > 0) && !this.isStreaming &&
      !this.isImporting;
  }

  private suggestionTips(): string[] {
    if (this.zh) {
      return ['总结一下当前会话', '帮我写一段回复', '列出可执行的下一步'];
    }
    return ['Summarize this chat', 'Draft a reply', 'List next steps'];
  }

  private finishStream(): void {
    this.isStreaming = false;
    if (this.streamingAssistantId.length > 0) {
      const idx = this.messages.findIndex((m: ChatMessage) => m.id === this.streamingAssistantId);
      if (idx >= 0) {
        const updated = this.messages.slice();
        const current = updated[idx];
        updated[idx] =
          new ChatMessage(current.id, current.role, current.content, current.reasoning, false,
            current.attachments);
        this.messages = updated;
      }
    }
    this.streamingAssistantId = '';
  }

  private handleEvent(event: InboundEvent): void {
    if (event.event === 'delta') {
      const id = this.streamingAssistantId;
      if (id.length === 0) {
        return;
      }
      const idx = this.messages.findIndex((m: ChatMessage) => m.id === id);
      if (idx >= 0) {
        const updated = this.messages.slice();
        const current = updated[idx];
        updated[idx] = new ChatMessage(
          current.id,
          current.role,
          current.content + (event.text ?? ''),
          current.reasoning,
          true,
          current.attachments,
        );
        this.messages = updated;
      }
      return;
    }
    if (event.event === 'message') {
      if (event.kind === 'reasoning' || !(event.text && event.text.length > 0)) {
        return;
      }
      const id = this.streamingAssistantId;
      if (id.length === 0) {
        return;
      }
      const idx = this.messages.findIndex((m: ChatMessage) => m.id === id);
      if (idx >= 0 && this.messages[idx].content.length === 0) {
        const updated = this.messages.slice();
        const current = updated[idx];
        updated[idx] =
          new ChatMessage(current.id, current.role, event.text ?? '', current.reasoning, true,
            current.attachments);
        this.messages = updated;
      }
      return;
    }
    if (event.event === 'reasoning_delta') {
      const id = this.streamingAssistantId;
      if (id.length === 0) {
        return;
      }
      const idx = this.messages.findIndex((m: ChatMessage) => m.id === id);
      if (idx >= 0) {
        const updated = this.messages.slice();
        const current = updated[idx];
        updated[idx] = new ChatMessage(
          current.id,
          current.role,
          current.content,
          current.reasoning + (event.text ?? ''),
          true,
          current.attachments,
        );
        this.messages = updated;
      }
      return;
    }
    if (event.event === 'reasoning_end' || event.event === 'stream_end' || event.event === 'turn_end') {
      this.finishStream();
      return;
    }
    if (event.event === 'error') {
      this.errorText = event.detail ?? event.reason ?? 'stream error';
      this.finishStream();
    }
  }

  private async bootstrapChat(): Promise<void> {
    const client = this.appModel.client;
    if (!client) {
      this.errorText = 'Client not ready — check Settings / refresh Sessions';
      return;
    }
    if (!this.appModel.bootstrapped) {
      await this.appModel.ensureReady();
    }
    try {
      const thread = await client.sessions.getThread(this.session.key);
      if (thread) {
        const loaded: ChatMessage[] = [];
        for (const row of thread.messages) {
          if (row.role === 'user' || row.role === 'assistant') {
            loaded.push(new ChatMessage(row.id, row.role, row.content, row.reasoning ?? '', false));
          }
        }
        this.messages = loaded;
      }
    } catch (e) {
      this.errorText = e instanceof Error ? e.message : `${e}`;
    }
    const ws = client.ensureWs();
    if (ws.status !== 'open') {
      ws.connect();
    }
    if (this.unsub) {
      this.unsub();
    }
    this.unsub = ws.onChat(this.chatId, (event: InboundEvent) => {
      this.handleEvent(event);
    });
  }

  private guessMime(name: string): string {
    const lower = name.toLowerCase();
    if (lower.endsWith('.png')) {
      return 'image/png';
    }
    if (lower.endsWith('.webp')) {
      return 'image/webp';
    }
    if (lower.endsWith('.gif')) {
      return 'image/gif';
    }
    return 'image/jpeg';
  }

  private async pickImages(): Promise<void> {
    if (this.isStreaming || this.isImporting) {
      return;
    }
    if (this.pending.length >= MAX_ATTACHMENTS) {
      this.errorText = this.zh ? `最多添加 ${MAX_ATTACHMENTS} 个附件` :
        `At most ${MAX_ATTACHMENTS} attachments`;
      return;
    }
    this.isImporting = true;
    this.errorText = '';
    try {
      const picker = new photoAccessHelper.PhotoViewPicker();
      const remain = MAX_ATTACHMENTS - this.pending.length;
      const result = await picker.select({
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: remain,
      });
      const uris = result.photoUris ?? [];
      const next: ChatAttachment[] = this.pending.slice();
      for (let i = 0; i < uris.length; i++) {
        const uri = uris[i];
        const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
        try {
          const stat = fileIo.statSync(file.fd);
          if (stat.size > MAX_FILE_BYTES) {
            this.errorText = this.zh ? '图片过大（单文件 ≤ 6MB）' : 'Image too large (≤ 6MB)';
            continue;
          }
          const buf = new ArrayBuffer(stat.size);
          fileIo.readSync(file.fd, buf);
          const bytes = new Uint8Array(buf);
          const helper = new util.Base64Helper();
          const b64 = helper.encodeToStringSync(bytes);
          const name = `image-${Date.now()}-${i}.jpg`;
          const mime = this.guessMime(name);
          next.push(new ChatAttachment(
            `att-${Date.now()}-${i}`,
            name,
            mime,
            `data:${mime};base64,${b64}`,
          ));
        } finally {
          fileIo.closeSync(file);
        }
      }
      this.pending = next;
    } catch (e) {
      const msg = e instanceof Error ? e.message : `${e}`;
      if (msg.indexOf('cancel') < 0 && msg.indexOf('Cancel') < 0) {
        this.errorText = msg;
      }
    } finally {
      this.isImporting = false;
    }
  }

  private removePending(id: string): void {
    this.pending = this.pending.filter((a: ChatAttachment) => a.id !== id);
  }

  private send(): void {
    const text = this.draft.trim();
    const client = this.appModel.client;
    if (!client || !this.canSend) {
      return;
    }
    const attachments = this.pending.slice();
    this.draft = '';
    this.pending = [];
    const userId = `u-${Date.now()}`;
    const assistantId = `a-${Date.now()}`;
    const next = this.messages.slice();
    next.push(new ChatMessage(userId, 'user', text, '', false, attachments));
    next.push(new ChatMessage(assistantId, 'assistant', '', '', true));
    this.messages = next;
    this.streamingAssistantId = assistantId;
    this.isStreaming = true;
    this.errorText = '';
    const media: OutboundMedia[] = [];
    for (const item of attachments) {
      if (item.dataUrl.length > 0) {
        const m: OutboundMedia = { data_url: item.dataUrl, name: item.filename };
        media.push(m);
      }
    }
    client.ws.sendMessage(this.chatId, text, media.length > 0 ? media : undefined);
  }

  private abort(): void {
    this.appModel.client?.ws.abort(this.chatId);
    this.finishStream();
  }

  @Builder
  MessageRow(msg: ChatMessage) {
    Column({ space: 6 }) {
      Text(msg.role === 'user' ? (this.zh ? '你' : 'You') : 'Minibot')
        .fontSize(12)
        .fontColor(this.brand.textSecondary)
        .fontWeight(FontWeight.Medium)

      if (msg.reasoning.length > 0) {
        Text(msg.reasoning)
          .fontSize(12)
          .fontColor(this.brand.muted)
          .width('100%')
          .padding(10)
          .backgroundColor(this.brand.lightGray)
          .borderRadius(8)
      }

      if (msg.attachments.length > 0) {
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(msg.attachments, (att: ChatAttachment) => {
            Text(att.label())
              .fontSize(12)
              .fontColor(this.brand.text)
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .backgroundColor(this.brand.lightGray)
              .borderRadius(8)
              .margin({ right: 6, bottom: 4 })
          }, (att: ChatAttachment) => att.id)
        }
        .width('100%')
      }

      Text(msg.content.length > 0 ? msg.content : (msg.isStreaming ? '…' : ''))
        .fontSize(15)
        .fontColor(msg.role === 'user' ? this.brand.userBubbleText : this.brand.text)
        .width('100%')
        .padding(12)
        .backgroundColor(msg.role === 'user' ? this.brand.userBubble : Color.Transparent)
        .borderRadius(12)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ top: 6, bottom: 6 })
  }

  build() {
    Column() {
      NestedNavBar({
        title: this.session.title.length > 0 ? this.session.title : (this.zh ? '对话' : 'Chat'),
        brandPrimary: this.brand.primary,
        brandHeading: this.brand.heading,
        brandBorder: this.brand.border,
        brandBackground: this.brand.background,
        onBack: () => {
          this.onBack();
        },
      })

      List() {
        if (this.messages.length === 0) {
          ListItem() {
            Column({ space: 8 }) {
              Text(this.zh ? '开始对话' : 'Start chatting')
                .fontSize(18)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.brand.heading)
              Text(this.zh ? '输入消息，或点下方建议快速开始。' :
                'Type a message or tap a suggestion.')
                .fontSize(14)
                .fontColor(this.brand.textSecondary)
            }
            .padding({ top: 48, left: 16, right: 16 })
            .alignItems(HorizontalAlign.Start)
          }
        }
        ForEach(this.messages, (msg: ChatMessage) => {
          ListItem() {
            this.MessageRow(msg)
          }
        }, (msg: ChatMessage) => msg.id)
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 16, right: 16 })

      if (this.errorText.length > 0) {
        Text(this.errorText)
          .fontSize(13)
          .fontColor(this.brand.red)
          .padding({ left: 16, right: 16, bottom: 6 })
          .width('100%')
      }

      if (this.messages.length === 0) {
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.suggestionTips(), (tip: string) => {
            Text(tip)
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.brand.text)
              .padding({ left: 12, right: 12, top: 8, bottom: 8 })
              .backgroundColor(this.brand.card)
              .border({ width: 0.5, color: this.brand.border })
              .borderRadius(20)
              .margin({ right: 8, bottom: 8 })
              .onClick(() => {
                this.draft = tip;
              })
          }, (tip: string) => tip)
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 4 })
      }

      Column() {
        if (this.pending.length > 0) {
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(this.pending, (att: ChatAttachment) => {
              Text(att.label())
                .fontSize(12)
                .fontColor(this.brand.text)
                .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                .backgroundColor(this.brand.lightGray)
                .borderRadius(8)
                .margin({ right: 8, bottom: 4 })
                .onClick(() => {
                  this.removePending(att.id);
                })
            }, (att: ChatAttachment) => att.id)
          }
          .width('100%')
          .padding({ bottom: 8 })
        }

        Row({ space: 8 }) {
          Text(this.zh ? '图' : 'Img')
            .fontSize(14)
            .fontColor((this.isStreaming || this.isImporting ||
              this.pending.length >= MAX_ATTACHMENTS) ? this.brand.gray : this.brand.primary)
            .padding({ left: 8, right: 8 })
            .onClick(() => {
              void this.pickImages();
            })

          TextInput({ placeholder: this.zh ? '输入消息' : 'Message', text: this.draft })
            .layoutWeight(1)
            .height(44)
            .onChange((v: string) => {
              this.draft = v;
            })

          Button(this.isStreaming ? (this.zh ? '停止' : 'Stop') : (this.zh ? '发送' : 'Send'))
            .height(44)
            .backgroundColor((this.isStreaming || this.canSend) ? this.brand.primary :
              this.brand.lightGray)
            .fontColor((this.isStreaming || this.canSend) ? this.brand.onPrimary : this.brand.gray)
            .enabled(this.isStreaming || this.canSend)
            .onClick(() => {
              if (this.isStreaming) {
                this.abort();
              } else {
                this.send();
              }
            })
        }
        .width('100%')
      }
      .width('100%')
      .padding(12)
      .backgroundColor(this.brand.card)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.brand.background)
  }
}
