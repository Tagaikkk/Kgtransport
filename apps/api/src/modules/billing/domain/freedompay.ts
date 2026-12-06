import { createHash, randomBytes } from 'node:crypto';

/**
 * Подпись Freedom Pay (бывш. PayBox): md5("<script>;<значения параметров по алфавиту ключей>;<secret>").
 * script — последний сегмент URL запроса: init_payment.php для создания, имя пути колбэка для result_url.
 */
export function freedomPaySignature(script: string, params: Record<string, string>, secret: string): string {
  const values = Object.keys(params)
    .filter((k) => k !== 'pg_sig')
    .sort()
    .map((k) => params[k]);
  return createHash('md5').update([script, ...values, secret].join(';')).digest('hex');
}

export function verifyFreedomPay(script: string, params: Record<string, string>, secret: string): boolean {
  const sig = params.pg_sig;
  return typeof sig === 'string' && sig.length === 32 && sig.toLowerCase() === freedomPaySignature(script, params, secret);
}

export const freedomPaySalt = () => randomBytes(8).toString('hex');

const escapeXml = (s: string) => s.replace(/[<>&'"]/g, (c) => ({ '<': '&lt;', '>': '&gt;', '&': '&amp;', "'": '&apos;', '"': '&quot;' })[c]!);

/** Ответ на колбэк: агрегатор принимает только подписанный XML. */
export function freedomPayResponse(script: string, status: 'ok' | 'rejected', description: string, secret: string): string {
  const params: Record<string, string> = { pg_status: status, pg_description: description, pg_salt: freedomPaySalt() };
  params.pg_sig = freedomPaySignature(script, params, secret);
  const body = Object.entries(params).map(([k, v]) => `<${k}>${escapeXml(v)}</${k}>`).join('');
  return `<?xml version="1.0" encoding="utf-8"?><response>${body}</response>`;
}

/** Плоский разбор XML-ответа init_payment.php: <pg_status>ok</pg_status>... */
export function parseFreedomPayXml(xml: string): Record<string, string> {
  const out: Record<string, string> = {};
  for (const m of xml.matchAll(/<(pg_[a-z_]+)>([^<]*)<\/\1>/g)) out[m[1]] = m[2];
  return out;
}

/** "150" / "150.5" сом → тыйыны; null, если не число. */
export function parseSomAmount(v: string | undefined): number | null {
  if (!v || !/^\d+(\.\d{1,2})?$/.test(v)) return null;
  return Math.round(Number(v) * 100);
}
