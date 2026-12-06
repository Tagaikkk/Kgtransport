export type Locale = 'ru' | 'ky';
export const DEFAULT_LOCALE: Locale = 'ru';

/** Accept-Language: "ky", "ky-KG", "ru-RU,ru;q=0.9" → 'ky' | 'ru' */
export function resolveLocale(header: string | string[] | undefined): Locale {
  const value = (Array.isArray(header) ? header[0] : header)?.trim().toLowerCase() ?? '';
  return value.startsWith('ky') ? 'ky' : DEFAULT_LOCALE;
}
