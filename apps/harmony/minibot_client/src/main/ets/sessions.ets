import { http } from '@kit.NetworkKit';
import { ApiError, SessionKey, UrlHelpers, httpFetch, requestJson } from './http';
import { SessionSummary, WebuiThreadPayload } from './types';

interface SessionRow {
  id?: string;
  key?: string;
  title?: string;
  preview?: string;
  workspace_path?: string;
  created_at?: string | null;
  updated_at?: string | null;
}

interface SessionsListResponse {
  sessions: SessionRow[];
}

interface CreateSessionBody {
  title: string;
  workspace_path: string | null;
}

export class SessionsApi {
  private getBaseUrl: () => string;
  private getToken: () => string;

  constructor(getBaseUrl: () => string, getToken: () => string) {
    this.getBaseUrl = getBaseUrl;
    this.getToken = getToken;
  }

  private base(): string {
    return UrlHelpers.trimTrailingSlash(this.getBaseUrl());
  }

  private token(): string {
    const t = this.getToken();
    if (!t) {
      throw new ApiError(401, 'Not bootstrapped: call client.bootstrap() first');
    }
    return t;
  }

  private authHeaders(): Record<string, string> {
    return { 'Authorization': `Bearer ${this.token()}` };
  }

  async list(): Promise<SessionSummary[]> {
    const body = await requestJson<SessionsListResponse>(
      `${this.base()}/api/sessions`,
      http.RequestMethod.GET,
      this.authHeaders(),
    );
    const rows = body.sessions ?? [];
    return rows.map((row: SessionRow): SessionSummary => {
      const id = row.id ?? (row.key ? SessionKey.bareId(row.key) : '');
      const key = SessionKey.normalize(row.key ?? id);
      return {
        id: id,
        key: key,
        title: row.title ?? '',
        preview: row.preview ?? '',
        workspace_path: row.workspace_path,
        created_at: row.created_at ?? null,
        updated_at: row.updated_at ?? null,
      };
    });
  }

  async create(title: string = '', workspacePath?: string | null): Promise<SessionSummary> {
    const payloadObj: CreateSessionBody = {
      title: title,
      workspace_path: workspacePath ?? null,
    };
    const headers: Record<string, string> = this.authHeaders();
    headers['Content-Type'] = 'application/json';
    const row = await requestJson<SessionRow>(
      `${this.base()}/api/sessions`,
      http.RequestMethod.POST,
      headers,
      JSON.stringify(payloadObj),
    );
    const id = row.id ?? '';
    return {
      id: id,
      key: SessionKey.normalize(row.key ?? id),
      title: row.title ?? '',
      preview: row.preview ?? '',
      workspace_path: row.workspace_path,
      created_at: row.created_at ?? null,
      updated_at: row.updated_at ?? null,
    };
  }

  async getThread(idOrKey: string): Promise<WebuiThreadPayload | null> {
    const key = SessionKey.normalize(idOrKey);
    const encoded = encodeURIComponent(key);
    const result = await httpFetch(
      `${this.base()}/api/sessions/${encoded}/webui-thread`,
      http.RequestMethod.GET,
      this.authHeaders(),
    );
    if (result.status === 404) {
      return null;
    }
    if (result.status < 200 || result.status >= 300) {
      throw new ApiError(result.status, result.body.length > 0 ? result.body : `HTTP ${result.status}`);
    }
    return JSON.parse(result.body) as WebuiThreadPayload;
  }

  async delete(idOrKey: string): Promise<void> {
    const key = SessionKey.normalize(idOrKey);
    const encoded = encodeURIComponent(key);
    const result = await httpFetch(
      `${this.base()}/api/sessions/${encoded}/delete`,
      http.RequestMethod.GET,
      this.authHeaders(),
    );
    if (result.status < 200 || result.status >= 300) {
      throw new ApiError(result.status, result.body.length > 0 ? result.body : `HTTP ${result.status}`);
    }
  }
}
