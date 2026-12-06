import { Inject, Injectable } from '@nestjs/common';
import { createHash, createHmac, randomBytes, randomUUID, timingSafeEqual } from 'node:crypto';
import { ENV } from '../../../config/config.module';
import { Env } from '../../../config/env';
import { OtpChannel, OtpGateway } from '../../../infrastructure/otp/otp-gateway';
import { RateLimiter } from '../../../infrastructure/redis/rate-limiter';
import { TokenService } from '../../../shared/auth/token.service';
import { normalizeKgPhone } from '../../../shared/domain/phone';
import { AppError } from '../../../shared/errors/app-error';
import { Locale } from '../../../shared/i18n/locale';
import { DevicePlatform, SessionRepository, UserRepository } from '../../users/domain/user';
import { generateOtpCode, OTP_POLICY, parseTestCodes } from '../domain/otp-policy';
import { OtpStore } from '../domain/otp-store';

export interface DeviceInfo { deviceId: string; platform: DevicePlatform; appVersion?: string; fcmToken?: string }
export interface IssuedTokens { accessToken: string; refreshToken: string; expiresIn: number }

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
const sha256 = (s: string) => createHash('sha256').update(s).digest('hex');

@Injectable()
export class AuthService {
  private readonly testCodes: Map<string, string>;

  constructor(
    @Inject(ENV) private readonly env: Env,
    private readonly otpStore: OtpStore,
    private readonly otpGateway: OtpGateway,
    private readonly rateLimiter: RateLimiter,
    private readonly users: UserRepository,
    private readonly sessions: SessionRepository,
    private readonly tokens: TokenService,
  ) {
    this.testCodes = parseTestCodes(env.OTP_TEST_CODES);
  }

  private parsePhone(raw: string): string {
    const phone = normalizeKgPhone(raw);
    if (!phone) throw new AppError('INVALID_PHONE', 400);
    return phone;
  }

  private hashCode(phone: string, code: string): string {
    return createHmac('sha256', this.env.OTP_HMAC_SECRET).update(`${phone}:${code}`).digest('hex');
  }

  async requestOtp(rawPhone: string, preferred: OtpChannel, ctx: { ip: string; locale: Locale }) {
    const phone = this.parsePhone(rawPhone);

    const cooldownKey = `otp:cooldown:${phone}`;
    const wait = await this.rateLimiter.cooldown(cooldownKey, OTP_POLICY.RESEND_COOLDOWN_SEC);
    if (wait > 0) throw new AppError('OTP_RESEND_TOO_EARLY', 429, { params: { seconds: wait }, details: { retry_after: wait } });

    const [byPhone, byIp] = await Promise.all([
      this.rateLimiter.hit(`otp:phone:${phone}`, OTP_POLICY.MAX_PER_PHONE_PER_HOUR, 3600),
      this.rateLimiter.hit(`otp:ip:${ctx.ip}`, OTP_POLICY.MAX_PER_IP_PER_HOUR, 3600),
    ]);
    if (!byPhone.allowed || !byIp.allowed) {
      const retryAfter = Math.max(byPhone.retryAfter, byIp.retryAfter);
      throw new AppError('OTP_TOO_MANY_REQUESTS', 429, { details: { retry_after: retryAfter } });
    }

    const testCode = this.testCodes.get(phone);
    const code = testCode ?? generateOtpCode();
    await this.otpStore.save(phone, this.hashCode(phone, code), OTP_POLICY.TTL_SEC);

    let channel = preferred;
    if (!testCode) {
      try {
        channel = await this.otpGateway.deliver({ phone, code, locale: ctx.locale }, preferred);
      } catch (e) {
        // код не дошёл — не заставляем ждать кулдаун и не оставляем «висящий» код
        await Promise.all([this.otpStore.delete(phone), this.rateLimiter.release(cooldownKey)]);
        throw e;
      }
    }

    return {
      phone,
      channel,
      code_length: OTP_POLICY.CODE_LENGTH,
      expires_in: OTP_POLICY.TTL_SEC,
      resend_after: OTP_POLICY.RESEND_COOLDOWN_SEC,
    };
  }

  async verifyOtp(rawPhone: string, code: string, device: DeviceInfo, ctx: { locale: Locale }) {
    const phone = this.parsePhone(rawPhone);
    const entry = await this.otpStore.registerAttempt(phone);
    if (!entry) throw new AppError('OTP_EXPIRED', 400);
    if (entry.attempts > OTP_POLICY.MAX_ATTEMPTS) {
      await this.otpStore.delete(phone);
      throw new AppError('OTP_TOO_MANY_ATTEMPTS', 429);
    }

    const expected = Buffer.from(entry.codeHash, 'hex');
    const actual = Buffer.from(this.hashCode(phone, code), 'hex');
    if (expected.length !== actual.length || !timingSafeEqual(expected, actual)) {
      const attemptsLeft = OTP_POLICY.MAX_ATTEMPTS - entry.attempts;
      if (attemptsLeft <= 0) {
        await this.otpStore.delete(phone);
        throw new AppError('OTP_TOO_MANY_ATTEMPTS', 429);
      }
      throw new AppError('OTP_INVALID', 400, { params: { attemptsLeft }, details: { attempts_left: attemptsLeft } });
    }

    await this.otpStore.delete(phone);
    const { user, isNew } = await this.users.findOrCreateByPhone(phone, ctx.locale);
    if (user.isBlocked) throw new AppError('USER_BLOCKED', 403);

    const tokens = await this.startSession(user.id, device);
    return { tokens, userId: user.id, isNew };
  }

  /** Refresh-токен = "<sessionId>.<secret>", в БД — только sha256(secret). */
  private newRefresh(sessionId: string): { token: string; hash: string } {
    const secret = randomBytes(32).toString('base64url');
    return { token: `${sessionId}.${secret}`, hash: sha256(secret) };
  }

  private refreshExpiry(): Date {
    return new Date(Date.now() + this.env.REFRESH_TTL_DAYS * 86_400_000);
  }

  private async startSession(userId: string, device: DeviceInfo): Promise<IssuedTokens> {
    const sessionId = randomUUID();
    const refresh = this.newRefresh(sessionId);
    await this.sessions.upsert({ id: sessionId, userId, ...device, refreshHash: refresh.hash, expiresAt: this.refreshExpiry() });
    const access = this.tokens.signAccess(userId, sessionId);
    return { accessToken: access.token, refreshToken: refresh.token, expiresIn: access.expiresIn };
  }

  /**
   * Ротация: старый refresh одноразовый. Повторное предъявление уже использованного токена =
   * признак кражи → сессия отзывается целиком (и у злоумышленника, и у владельца).
   */
  async refresh(refreshToken: string): Promise<IssuedTokens> {
    const [sessionId, secret] = refreshToken.split('.');
    if (!sessionId || !secret || !UUID_RE.test(sessionId)) throw new AppError('REFRESH_INVALID', 401);

    const next = this.newRefresh(sessionId);
    const rotated = await this.sessions.rotate(sessionId, sha256(secret), next.hash, this.refreshExpiry());
    if (!rotated) {
      await this.sessions.revoke(sessionId);
      throw new AppError('REFRESH_INVALID', 401);
    }

    const user = await this.users.findById(rotated.userId);
    if (!user || user.isBlocked) {
      await this.sessions.revoke(sessionId);
      throw new AppError(user ? 'USER_BLOCKED' : 'REFRESH_INVALID', user ? 403 : 401);
    }
    const access = this.tokens.signAccess(user.id, sessionId);
    return { accessToken: access.token, refreshToken: next.token, expiresIn: access.expiresIn };
  }

  async logout(sessionId: string): Promise<void> {
    await this.sessions.revoke(sessionId);
  }
}
