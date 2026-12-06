import { Inject, Injectable } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { ENV } from '../../config/config.module';
import { Env } from '../../config/env';
import { AdminRole, AuthAdmin, AuthUser } from './auth.decorators';

interface AccessClaims { sub: string; sid: string; typ: 'access' }
interface AdminClaims { sub: string; role: AdminRole; typ: 'admin' }

@Injectable()
export class TokenService {
  constructor(
    private readonly jwt: JwtService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  signAccess(userId: string, sessionId: string): { token: string; expiresIn: number } {
    const claims: AccessClaims = { sub: userId, sid: sessionId, typ: 'access' };
    const expiresIn = this.env.JWT_ACCESS_TTL_SEC;
    return { token: this.jwt.sign(claims, { secret: this.env.JWT_ACCESS_SECRET, expiresIn }), expiresIn };
  }

  verifyAccess(token: string): AuthUser | null {
    try {
      const c = this.jwt.verify<AccessClaims>(token, { secret: this.env.JWT_ACCESS_SECRET });
      return c.typ === 'access' ? { id: c.sub, sessionId: c.sid } : null;
    } catch {
      return null;
    }
  }

  signAdmin(adminId: string, role: AdminRole): { token: string; expiresIn: number } {
    const claims: AdminClaims = { sub: adminId, role, typ: 'admin' };
    const expiresIn = this.env.ADMIN_JWT_TTL_SEC;
    return { token: this.jwt.sign(claims, { secret: this.env.ADMIN_JWT_SECRET, expiresIn }), expiresIn };
  }

  verifyAdmin(token: string): AuthAdmin | null {
    try {
      const c = this.jwt.verify<AdminClaims>(token, { secret: this.env.ADMIN_JWT_SECRET });
      return c.typ === 'admin' ? { id: c.sub, role: c.role } : null;
    } catch {
      return null;
    }
  }
}
