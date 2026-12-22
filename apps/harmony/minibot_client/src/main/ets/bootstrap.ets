import { http } from '@kit.NetworkKit';
import { ApiError, UrlHelpers, requestJson } from './http';
import { BootstrapResponse, HealthResponse } from './types';

export async function fetchBootstrap(
  baseUrl: string,
  secret?: string,
  accessToken?: string,
): Promise<BootstrapResponse> {
  const base = UrlHelpers.trimTrailingSlash(baseUrl);
  const headers: Record<string, string> = {};
  if (secret && secret.length > 0) {
    headers['X-Minibot-Auth'] = secret;
  } else if (accessToken && accessToken.length > 0) {
    headers['Authorization'] = `Bearer ${accessToken}`;
  }
  const info = await requestJson<BootstrapResponse>(
    `${base}/webui/bootstrap`,
    http.RequestMethod.GET,
    headers,
  );
  if (!info.token || !info.ws_path) {
    throw new ApiError(0, 'bootstrap response missing token or ws_path');
  }
  return info;
}

export function resolveWsUrl(
  baseUrl: string,
  token: string,
  wsPath: string,
  wsUrl?: string | null,
): string {
  const query = `token=${encodeURIComponent(token)}`;
  let path: string;
  if (wsPath.startsWith('/')) {
    path = wsPath;
  } else if (wsPath.length === 0) {
    path = '/ws';
  } else {
    path = `/${wsPath}`;
  }

  if (wsUrl && /^(wss?|minibot-host):\/\//i.test(wsUrl)) {
    const join = wsUrl.includes('?') ? '&' : '?';
    return `${wsUrl}${join}${query}`;
  }

  const base = UrlHelpers.trimTrailingSlash(baseUrl);
  const lower = base.toLowerCase();
  if (lower.startsWith('https://')) {
    return `wss://${base.substring(8)}${path}?${query}`;
  }
  if (lower.startsWith('http://')) {
    return `ws://${base.substring(7)}${path}?${query}`;
  }
  return `ws://127.0.0.1:8766${path}?${query}`;
}

export async function fetchHealth(baseUrl: string): Promise<HealthResponse> {
  const base = UrlHelpers.trimTrailingSlash(baseUrl);
  return requestJson<HealthResponse>(`${base}/health`, http.RequestMethod.GET, {}, undefined, 10_000);
}
