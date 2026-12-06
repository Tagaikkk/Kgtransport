import { randomInt } from 'node:crypto';

export const OTP_POLICY = {
  CODE_LENGTH: 6,
  TTL_SEC: 120,
  RESEND_COOLDOWN_SEC: 60,
  MAX_ATTEMPTS: 5,
  MAX_PER_PHONE_PER_HOUR: 5,
  MAX_PER_IP_PER_HOUR: 30,
} as const;

export function generateOtpCode(): string {
  return randomInt(0, 10 ** OTP_POLICY.CODE_LENGTH).toString().padStart(OTP_POLICY.CODE_LENGTH, '0');
}

/** "+996700000000:111111,+996555000000:222222" → Map */
export function parseTestCodes(raw: string): Map<string, string> {
  const map = new Map<string, string>();
  for (const pair of raw.split(',').map((s) => s.trim()).filter(Boolean)) {
    const [phone, code] = pair.split(':');
    if (/^\+996\d{9}$/.test(phone) && /^\d{6}$/.test(code ?? '')) map.set(phone, code);
  }
  return map;
}
