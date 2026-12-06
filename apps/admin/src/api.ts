export const API_URL: string = import.meta.env.VITE_API_URL ?? 'http://localhost:3000/api/v1';

export type AdminRole = 'superadmin' | 'moderator' | 'support' | 'finance';
export interface Admin { id: string; email: string; role: AdminRole }

export class ApiError extends Error {
  constructor(readonly status: number, readonly code: string, message: string, readonly details?: unknown) {
    super(message);
  }
}

const TOKEN_KEY = 'kgt_admin_token';
let onUnauthorized: () => void = () => undefined;

export const session = {
  get token() {
    return sessionStorage.getItem(TOKEN_KEY);
  },
  set(token: string | null) {
    if (token) sessionStorage.setItem(TOKEN_KEY, token);
    else sessionStorage.removeItem(TOKEN_KEY);
  },
  onExpired(fn: () => void) {
    onUnauthorized = fn;
  },
};

/** fetch к API: Bearer-токен админа, ошибки API → ApiError с переведённым message. */
export async function api<T>(path: string, init: { method?: string; body?: unknown; query?: Record<string, unknown> } = {}): Promise<T> {
  const url = new URL(API_URL.replace(/\/$/, '') + path);
  for (const [k, v] of Object.entries(init.query ?? {})) if (v !== undefined && v !== null && v !== '') url.searchParams.set(k, String(v));
  const headers: Record<string, string> = { 'Accept-Language': 'ru' };
  if (init.body !== undefined) headers['Content-Type'] = 'application/json';
  if (session.token) headers.Authorization = `Bearer ${session.token}`;

  let res: Response;
  try {
    res = await fetch(url, { method: init.method ?? 'GET', headers, body: init.body === undefined ? undefined : JSON.stringify(init.body) });
  } catch {
    throw new ApiError(0, 'NETWORK', `Нет связи с API (${API_URL})`);
  }
  if (res.status === 204) return undefined as T;
  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    if (res.status === 401 && session.token) {
      session.set(null);
      onUnauthorized();
    }
    throw new ApiError(res.status, data.code ?? 'HTTP_' + res.status, data.message ?? res.statusText, data.details);
  }
  return data as T;
}

export const can = (admin: Admin, ...roles: AdminRole[]) => admin.role === 'superadmin' || roles.includes(admin.role);
