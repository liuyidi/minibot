import { common } from '@kit.AbilityKit';
import {
  ApiError,
  ConnectionStatus,
  createClient,
  MinibotClient,
  SessionSummary,
  Unsubscribe,
} from 'minibot_client';
import { AuthResponse, MiniAuthClient } from './MiniAuthClient';
import { PreferencesStore } from './PreferencesStore';

@ObservedV2
export class AppModel {
  preferences: PreferencesStore = new PreferencesStore();

  @Trace client: MinibotClient | null = null;
  @Trace connectionStatus: ConnectionStatus = 'idle';
  @Trace sessions: SessionSummary[] = [];
  @Trace bootstrapped: boolean = false;
  @Trace lastError: string | null = null;
  @Trace isBusy: boolean = false;
  @Trace ready: boolean = false;
  /** Bumped on login/logout so UI re-evaluates auth gates. */
  @Trace authEpoch: number = 0;

  private statusUnsub: Unsubscribe | null = null;

  get needsLogin(): boolean {
    return this.preferences.needsLogin;
  }

  async init(context: common.UIAbilityContext): Promise<void> {
    await this.preferences.init(context);
    this.ready = true;
    this.rebuildClient();
  }

  setLastError(message: string | null): void {
    this.lastError = message;
  }

  rebuildClient(): void {
    if (this.statusUnsub) {
      this.statusUnsub();
      this.statusUnsub = null;
    }
    this.bootstrapped = false;
    this.connectionStatus = 'idle';
    const prefs = this.preferences;
    this.client = createClient({
      baseUrl: prefs.baseUrl,
      getSecret: async (): Promise<string | undefined> => {
        return prefs.gatewaySecret.length > 0 ? prefs.gatewaySecret : undefined;
      },
      getAccessToken: async (): Promise<string | undefined> => {
        return await this.validAccessToken();
      },
      debug: false,
      reconnect: true,
    });
  }

  async applyAuthResponse(response: AuthResponse, asGuest: boolean = false): Promise<void> {
    await this.preferences.applyAuthSession(
      response.user,
      response.tokens.access_token,
      response.tokens.refresh_token,
      response.tokens.expires_in,
      asGuest,
    );
    this.authEpoch += 1;
    this.rebuildClient();
    await this.ensureReady();
  }

  async logout(): Promise<void> {
    const refresh = this.preferences.refreshToken;
    const authBase = this.preferences.authBaseUrl;
    if (refresh.length > 0) {
      try {
        await MiniAuthClient.logout(authBase, refresh);
      } catch (_e) {
        // ignore logout errors
      }
    }
    await this.preferences.clearAuth();
    this.authEpoch += 1;
    this.rebuildClient();
    this.sessions = [];
    this.lastError = null;
  }

  async validAccessToken(): Promise<string | undefined> {
    if (this.preferences.gatewaySecret.length > 0) {
      return undefined;
    }
    let token = this.preferences.accessToken;
    if (token.length === 0) {
      return undefined;
    }
    if (this.preferences.isAccessTokenExpired && this.preferences.refreshToken.length > 0) {
      try {
        const tokens = await MiniAuthClient.refresh(
          this.preferences.authBaseUrl,
          this.preferences.refreshToken,
        );
        await this.preferences.setAccessToken(tokens.access_token);
        await this.preferences.setRefreshToken(tokens.refresh_token);
        await this.preferences.setTokenExpiresAt(Date.now() + tokens.expires_in * 1000);
        token = tokens.access_token;
      } catch (_e) {
        await this.preferences.clearAuth();
        return undefined;
      }
    }
    return token;
  }

  async ensureReady(): Promise<void> {
    if (this.preferences.needsLogin) {
      this.bootstrapped = false;
      this.lastError = null;
      return;
    }
    if (!this.client) {
      this.rebuildClient();
    }
    const client = this.client;
    if (!client) {
      return;
    }
    this.isBusy = true;
    this.lastError = null;
    try {
      await client.health();
      await client.bootstrap();
      this.bootstrapped = true;
      const ws = client.ensureWs();
      if (this.statusUnsub) {
        this.statusUnsub();
      }
      this.statusUnsub = ws.onStatus((status: ConnectionStatus) => {
        this.connectionStatus = status;
      });
      ws.connect();
      await this.refreshSessions();
    } catch (e) {
      this.lastError = this.describeConnectionError(e, this.preferences.baseUrl);
      this.bootstrapped = false;
    } finally {
      this.isBusy = false;
    }
  }

  async refreshSessions(): Promise<void> {
    const client = this.client;
    if (!client) {
      return;
    }
    this.sessions = await client.sessions.list();
  }

  async createSession(title: string = ''): Promise<SessionSummary> {
    const client = this.client;
    if (!client) {
      throw new ApiError(0, 'No client');
    }
    const created = await client.sessions.create(title);
    await this.refreshSessions();
    return created;
  }

  async deleteSession(session: SessionSummary): Promise<void> {
    const client = this.client;
    if (!client) {
      return;
    }
    await client.sessions.delete(session.key);
    await this.refreshSessions();
  }

  private describeConnectionError(error: Object, baseUrl: string): string {
    if (error instanceof ApiError) {
      const detail = ApiError.parseDetail(error.message) ?? error.message;
      if (error.status === 401) {
        return `Unauthorized (${detail}). Set Gateway secret or mini-auth Access Token in Settings, then Reconnect.`;
      }
      return detail;
    }
    const message = error instanceof Error ? error.message : `${error}`;
    let host = baseUrl;
    try {
      const withoutScheme = baseUrl.replace(/^https?:\/\//i, '');
      host = withoutScheme.split('/')[0].split(':')[0];
    } catch (_e) {
      // keep baseUrl
    }
    const isLocal = host === '127.0.0.1' || host === 'localhost' || host === '::1';
    if (isLocal) {
      return `无法连接本地 Gateway（${baseUrl}）。请先启动 minibot，或在「服务器」改成 https://bot.liuyidi.me。`;
    }
    if (message.length > 0) {
      return `无法连接 Gateway（${baseUrl}）：${message}`;
    }
    return `无法连接 Gateway（${baseUrl}）。请检查网络后下拉刷新。`;
  }
}
