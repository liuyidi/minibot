import { http } from '@kit.NetworkKit';

export class ApiError extends Error {
  status: number;
  code?: string;

  constructor(status: number, message: string, code?: string) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
    this.code = code;
  }

  static parseDetail(raw: string): string | undefined {
    const trimmed = raw.trim();
    if (!trimmed.startsWith('{')) {
      return undefined;
    }
    try {
      const obj = JSON.parse(trimmed) as Record<string, Object>;
      const detail = obj['detail'];
      if (typeof detail === 'string') {
        return detail;
      }
    } catch (_e) {
      // ignore
    }
    return undefined;
  }

  static fromHttp(status: number, body: string): ApiError {
    const text = body.trim();
    const detail = ApiError.parseDetail(text);
    return new ApiError(status, detail ?? (text.length > 0 ? text : `HTTP ${status}`));
  }
}

export const DEFAULT_HTTP_TIMEOUT_MS = 20_000;

export class SessionKey {
  static normalize(idOrKey: string): string {
    const raw = idOrKey.trim();
    if (raw.length === 0) {
      return raw;
    }
    return raw.includes(':') ? raw : `websocket:${raw}`;
  }

  static bareId(idOrKey: string): string {
    const key = SessionKey.normalize(idOrKey);
    const idx = key.indexOf(':');
    return idx >= 0 ? key.substring(idx + 1) : key;
  }
}

export class UrlHelpers {
  static trimTrailingSlash(url: string): string {
    let s = url.trim();
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  static resolveMediaUrl(raw: string | undefined, baseUrl: string): string | undefined {
    const value = (raw ?? '').trim();
    if (value.length === 0) {
      return undefined;
    }
    if (value.startsWith('data:') || value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    const base = UrlHelpers.trimTrailingSlash(baseUrl);
    return value.startsWith('/') ? `${base}${value}` : `${base}/${value}`;
  }
}

export interface HttpResult {
  status: number;
  body: string;
}

export async function httpFetch(
  url: string,
  method: http.RequestMethod = http.RequestMethod.GET,
  headers: Record<string, string> = {},
  body?: string,
  timeoutMs: number = DEFAULT_HTTP_TIMEOUT_MS,
): Promise<HttpResult> {
  const req = http.createHttp();
  try {
    const response = await req.request(url, {
      method: method,
      header: headers,
      extraData: body,
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: timeoutMs,
      readTimeout: timeoutMs,
    });
    const result = response.result;
    const text = typeof result === 'string' ? result : JSON.stringify(result);
    return { status: response.responseCode, body: text };
  } finally {
    req.destroy();
  }
}

export async function requestJson<T>(
  url: string,
  method: http.RequestMethod = http.RequestMethod.GET,
  headers: Record<string, string> = {},
  body?: string,
  timeoutMs: number = DEFAULT_HTTP_TIMEOUT_MS,
): Promise<T> {
  const result = await httpFetch(url, method, headers, body, timeoutMs);
  if (result.status < 200 || result.status >= 300) {
    throw ApiError.fromHttp(result.status, result.body);
  }
  const text = result.body.trim();
  if (text.toLowerCase().startsWith('<!doctype')) {
    throw new ApiError(
      result.status,
      'Gateway returned HTML instead of JSON. Is baseUrl pointing at minibot?',
    );
  }
  try {
    return JSON.parse(text) as T;
  } catch (e) {
    const msg = e instanceof Error ? e.message : 'decode failed';
    throw new ApiError(result.status, `JSON decode failed: ${msg}`);
  }
}
