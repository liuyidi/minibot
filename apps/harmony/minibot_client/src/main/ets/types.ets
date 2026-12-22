/** Shared protocol types aligned with packages/minibot-client / docs/client-api.md. */

export interface BootstrapResponse {
  token: string;
  ws_path: string;
  expires_in: number;
  model_name?: string;
  runtime_surface?: string;
  ws_url?: string | null;
}

export interface HealthResponse {
  status: string;
  runtime?: string;
}

export interface SessionSummary {
  id: string;
  key: string;
  title: string;
  preview: string;
  workspace_path?: string;
  created_at?: string | null;
  updated_at?: string | null;
}

export interface ThreadMediaAttachment {
  kind?: string;
  url?: string;
  name?: string;
}

export interface ThreadMessage {
  id: string;
  role: string;
  content: string;
  kind?: string;
  reasoning?: string;
  createdAt?: number;
  media?: ThreadMediaAttachment[];
}

export interface WebuiThreadPayload {
  schemaVersion?: number;
  sessionKey?: string;
  messages: ThreadMessage[];
}

export interface WorkspaceScope {
  path?: string;
}

export type ConnectionStatus =
  | 'idle'
  | 'connecting'
  | 'open'
  | 'reconnecting'
  | 'closed'
  | 'error';

export interface OutboundMedia {
  data_url: string;
  name?: string;
}

export interface InboundEvent {
  event: string;
  chat_id?: string;
  text?: string;
  kind?: string;
  stream_id?: string;
  client_id?: string;
  detail?: string;
  reason?: string;
  latency_ms?: number;
}

export type StreamErrorKind = 'message_too_big' | 'workspace_scope_rejected';

export interface StreamError {
  kind: StreamErrorKind;
  reason?: string;
  chatId?: string;
}
