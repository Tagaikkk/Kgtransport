/** Хранилище одноразовых кодов: в БД коды не пишем, только Redis с TTL. */
export abstract class OtpStore {
  abstract save(phone: string, codeHash: string, ttlSec: number): Promise<void>;
  /** Атомарно +1 попытка и вернуть хэш; null — кода нет или истёк. */
  abstract registerAttempt(phone: string): Promise<{ attempts: number; codeHash: string } | null>;
  abstract delete(phone: string): Promise<void>;
}
