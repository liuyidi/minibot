import { http } from '@kit.NetworkKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { httpFetch } from 'minibot_client';

export interface AuthUser {
  id: string;
  email: string;
  nickname: string;
  bio?: string;
  avatar_url?: string;
  phone?: string;
}

export interface TokenResponse {
  access_token: string;
  refresh_token: string;
  token_type?: string;
  expires_in: number;
}

export interface AuthResponse {
  user: AuthUser;
  tokens: TokenResponse;
}

export interface EmailCodeStartResult {
  email: string;
  expires_in?: number;
  resend_after_seconds?: number;
  debug_code?: string;
}

export class AuthError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'AuthError';
  }
}

/** mini-auth IdP client — mirrors Android/iOS MiniAuthClient (email OTP + demo). */
export class MiniAuthClient {
  static readonly DEFAULT_BASE_URL: string = 'https://auth.liuyidi.me';

  static async startEmailLogin(baseUrl: string, email: string): Promise<EmailCodeStartResult> {
    return MiniAuthClient.postJson(baseUrl, '/api/v1/auth/email/start', {
      'email': email.trim().toLowerCase(),
    });
  }

  static async verifyEmailLogin(
    baseUrl: string,
    email: string,
    code: string,
    username?: string,
  ): Promise<AuthResponse> {
    const body: Record<string, string> = {
      'email': email.trim().toLowerCase(),
      'code': code.trim(),
    };
    if (username && username.trim().length > 0) {
      body['nickname'] = username.trim();
    }
    const response = await MiniAuthClient.postJson<AuthResponse>(baseUrl, '/api/v1/auth/email/verify', body);
    if (!response.tokens.access_token || !response.tokens.refresh_token) {
      throw new AuthError('登录响应缺少 token');
    }
    return response;
  }

  static async demoLogin(baseUrl: string): Promise<AuthResponse> {
    const response = await MiniAuthClient.postJson<AuthResponse>(baseUrl, '/api/v1/auth/demo-login', {
      'email': 'demo@mini-auth.dev',
      'nickname': 'demo',
    });
    if (!response.tokens.access_token || !response.tokens.refresh_token) {
      throw new AuthError('Demo login response is missing tokens');
    }
    return response;
  }

  static async refresh(baseUrl: string, refreshToken: string): Promise<TokenResponse> {
    return MiniAuthClient.postJson(baseUrl, '/api/v1/auth/refresh', {
      'refresh_token': refreshToken,
    });
  }

  static async logout(baseUrl: string, refreshToken: string): Promise<void> {
    await MiniAuthClient.postRaw(baseUrl, '/api/v1/auth/logout', {
      'refresh_token': refreshToken,
    });
  }

  private static async postJson<T>(
    baseUrl: string,
    path: string,
    body: Record<string, string>,
  ): Promise<T> {
    const data = await MiniAuthClient.postRaw(baseUrl, path, body);
    try {
      return JSON.parse(data) as T;
    } catch (_e) {
      throw new AuthError('无法解析响应');
    }
  }

  private static async postRaw(
    baseUrl: string,
    path: string,
    body: Record<string, string>,
  ): Promise<string> {
    const base = baseUrl.replace(/\/+$/, '');
    const result = await httpFetch(
      `${base}${path}`,
      http.RequestMethod.POST,
      {
        'Content-Type': 'application/json',
        'X-Device-Label': MiniAuthClient.deviceLabel(),
      },
      JSON.stringify(body),
    );
    if (result.status < 200 || result.status >= 300) {
      throw new AuthError(MiniAuthClient.parseDetail(result.body) ?? `请求失败 (${result.status})`);
    }
    return result.body;
  }

  private static parseDetail(raw: string): string | undefined {
    try {
      const obj = JSON.parse(raw) as Record<string, Object>;
      const detail = obj['detail'];
      if (typeof detail === 'string') {
        return detail;
      }
    } catch (_e) {
      // ignore
    }
    return raw.length > 0 ? raw : undefined;
  }

  private static deviceLabel(): string {
    try {
      const model = deviceInfo.marketName || deviceInfo.productModel || '';
      return (model.trim().length > 0 ? model.trim() : 'HarmonyOS').substring(0, 255);
    } catch (_e) {
      return 'HarmonyOS';
    }
  }
}
