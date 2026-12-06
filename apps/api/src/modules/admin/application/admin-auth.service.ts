import { Injectable } from '@nestjs/common';
import { hash, verify } from '@node-rs/argon2';
import { RateLimiter } from '../../../infrastructure/redis/rate-limiter';
import { TokenService } from '../../../shared/auth/token.service';
import { verifyTotp } from '../../../shared/crypto/totp';
import { AppError } from '../../../shared/errors/app-error';
import { AdminRepository, AdminUser } from '../domain/admin';

@Injectable()
export class AdminAuthService {
  // хэш-заглушка: проверка пароля занимает одинаковое время для существующего и несуществующего email
  private readonly dummyHash = hash('timing-equalizer-not-a-password');

  constructor(
    private readonly admins: AdminRepository,
    private readonly tokens: TokenService,
    private readonly rateLimiter: RateLimiter,
  ) {}

  async login(email: string, password: string, totpCode: string | undefined, ip: string) {
    const normalized = email.trim().toLowerCase();
    const [byEmail, byIp] = await Promise.all([
      this.rateLimiter.hit(`admin:login:${normalized}`, 10, 900),
      this.rateLimiter.hit(`admin:login-ip:${ip}`, 30, 900),
    ]);
    if (!byEmail.allowed || !byIp.allowed) {
      throw new AppError('TOO_MANY_REQUESTS', 429, { details: { retry_after: Math.max(byEmail.retryAfter, byIp.retryAfter) } });
    }

    const admin = await this.admins.findByEmail(normalized);
    const passwordOk = await verify(admin?.passwordHash ?? (await this.dummyHash), password);
    if (!admin || !admin.isActive || !passwordOk) throw new AppError('ADMIN_INVALID_CREDENTIALS', 401);
    if (admin.totpSecret && !(totpCode && verifyTotp(admin.totpSecret, totpCode))) throw new AppError('ADMIN_INVALID_CREDENTIALS', 401);

    await this.admins.audit(admin.id, 'admin.login', 'admin', admin.id, { ip });
    const t = this.tokens.signAdmin(admin.id, admin.role);
    return { accessToken: t.token, expiresIn: t.expiresIn, admin };
  }

  async me(adminId: string): Promise<AdminUser> {
    const admin = await this.admins.findById(adminId);
    if (!admin || !admin.isActive) throw new AppError('UNAUTHORIZED', 401);
    return admin;
  }

  async setUserBlocked(adminId: string, userId: string, blocked: boolean, reason?: string): Promise<void> {
    if (!(await this.admins.setUserBlocked(userId, blocked))) throw new AppError('NOT_FOUND', 404);
    await this.admins.audit(adminId, blocked ? 'user.block' : 'user.unblock', 'user', userId, { reason: reason ?? null });
  }
}
