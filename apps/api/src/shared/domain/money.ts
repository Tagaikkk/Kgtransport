/** Деньги — целые тыйыны (1 сом = 100 тыйын). */
export const SOM = 100;

/** Для текстов ошибок: 150000 → "1500", 12345 → "123.45". */
export function formatSom(tyiyn: number | bigint): string {
  const n = Number(tyiyn);
  return n % SOM === 0 ? String(n / SOM) : (n / SOM).toFixed(2);
}

/** Процент от суммы с округлением до целого тыйына (банковское округление не нужно: суммы малы). */
export function percentOf(amount: number, percent: number): number {
  return Math.round((amount * percent) / 100);
}
