import type { AdminRole } from '../../../shared/auth/auth.decorators';

export interface AdminUser {
  id: string;
  email: string;
  passwordHash: string;
  totpSecret: string | null;
  role: AdminRole;
  isActive: boolean;
}

export abstract class AdminRepository {
  abstract findByEmail(email: string): Promise<AdminUser | null>;
  abstract findById(id: string): Promise<AdminUser | null>;
  abstract audit(adminId: string, action: string, entityType: string, entityId: string | null, payload?: unknown): Promise<void>;
  /** Блокировка: флаг + отзыв всех сессий (refresh перестаёт работать сразу, access — истекает за ≤15 мин). */
  abstract setUserBlocked(userId: string, blocked: boolean): Promise<boolean>;
}
