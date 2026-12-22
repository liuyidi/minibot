import { fetchBootstrap, fetchHealth, resolveWsUrl } from './bootstrap';
import { ApiError, UrlHelpers } from './http';
import { SessionsApi } from './sessions';
import { BootstrapResponse, HealthResponse } from './types';
import { MinibotWsClient } from './ws';

export interface CreateClientOptions {
  baseUrl: string;
  getSecret?: () => Promise<string | undefined>;
  getAccessToken?: () => Promise<string | undefined>;
  debug?: boolean;
  reconnect?: boolean;
}

export class MinibotClient {
  readonly baseUrl: string;
  readonly sessions: SessionsApi;
  private options: CreateClientOptions;
  private tokenValue: string = '';
  private bootstrapInfoValue: BootstrapResponse | null = null;
  private wsClient: MinibotWsClient | null = null;

  constructor(options: CreateClientOptions) {
    const trimmed = UrlHelpers.trimTrailingSlash(options.baseUrl);
    if (trimmed.length === 0) {
      throw new Error('createClient: baseUrl is required');
    }
    this.baseUrl = trimmed;
    this.options = options;
    this.sessions = new SessionsApi(
      (): string => this.baseUrl,
      (): string => this.tokenValue,
    );
  }

  get token(): string | null {
    return this.tokenValue.length > 0 ? this.tokenValue : null;
  }

  get bootstrapInfo(): BootstrapResponse | null {
    return this.bootstrapInfoValue;
  }

  get ws(): MinibotWsClient {
    return this.ensureWs();
  }

  async bootstrap(): Promise<BootstrapResponse> {
    const secret = (await this.options.getSecret?.()) ?? '';
    const accessToken = secret.length > 0 ? '' : ((await this.options.getAccessToken?.()) ?? '');
    const info = await fetchBootstrap(
      this.baseUrl,
      secret.length > 0 ? secret : undefined,
      accessToken.length > 0 ? accessToken : undefined,
    );
    const wsUrl = resolveWsUrl(this.baseUrl, info.token, info.ws_path, info.ws_url);
    this.tokenValue = info.token;
    this.bootstrapInfoValue = info;

    if (this.wsClient) {
      this.wsClient.updateUrl(wsUrl);
    } else {
      this.wsClient = new MinibotWsClient(
        wsUrl,
        this.options.reconnect ?? true,
        15_000,
        this.options.debug ?? false,
      );
      this.wsClient.setOnReauth(async (): Promise<string | null> => {
        try {
          const again = await this.bootstrap();
          return resolveWsUrl(this.baseUrl, again.token, again.ws_path, again.ws_url);
        } catch (_e) {
          return null;
        }
      });
    }
    return info;
  }

  ensureWs(): MinibotWsClient {
    if (this.wsClient) {
      return this.wsClient;
    }
    if (!this.tokenValue || !this.bootstrapInfoValue) {
      throw new ApiError(401, 'Call bootstrap() before using client.ws');
    }
    const wsUrl = resolveWsUrl(
      this.baseUrl,
      this.tokenValue,
      this.bootstrapInfoValue.ws_path,
      this.bootstrapInfoValue.ws_url,
    );
    this.wsClient = new MinibotWsClient(
      wsUrl,
      this.options.reconnect ?? true,
      15_000,
      this.options.debug ?? false,
    );
    return this.wsClient;
  }

  async health(): Promise<HealthResponse> {
    return fetchHealth(this.baseUrl);
  }
}

export function createClient(options: CreateClientOptions): MinibotClient {
  return new MinibotClient(options);
}
