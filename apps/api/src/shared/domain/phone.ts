/**
 * Нормализация номера КР в E.164: "+996XXXXXXXXX".
 * Принимает: "+996 700 12-34-56", "996700123456", "00996700123456", "0700123456", "700123456".
 */
export function normalizeKgPhone(input: string): string | null {
  let digits = input.replace(/\D/g, '');
  if (digits.startsWith('00')) digits = digits.slice(2);

  let national: string;
  if (digits.length === 12 && digits.startsWith('996')) national = digits.slice(3);
  else if (digits.length === 10 && digits.startsWith('0')) national = digits.slice(1);
  else if (digits.length === 9) national = digits;
  else return null;

  return /^[1-9]\d{8}$/.test(national) ? `+996${national}` : null;
}

/** "+996700123456" → "+996 700 123 456" (логи, админка) */
export function formatKgPhone(e164: string): string {
  const n = e164.slice(4);
  return `+996 ${n.slice(0, 3)} ${n.slice(3, 6)} ${n.slice(6)}`;
}
