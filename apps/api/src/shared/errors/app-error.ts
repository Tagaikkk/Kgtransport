import { ErrorCode } from '../i18n/messages';

/**
 * Единственный тип бизнес-ошибки. Фильтр превращает его в
 * { code, message (ru/ky по Accept-Language), details }.
 */
export class AppError extends Error {
  constructor(
    readonly code: ErrorCode,
    readonly status: number,
    readonly options: { params?: Record<string, string | number>; details?: unknown } = {},
  ) {
    super(code);
  }
}
