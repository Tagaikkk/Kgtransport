import { CanActivate, ExecutionContext, Injectable } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { Request } from 'express';
import { AppError } from '../errors/app-error';
import { ADMIN_ROLES, AdminRole, AUTH_KIND } from './auth.decorators';
import { TokenService } from './token.service';

/**
 * Глобальный guard: безопасный дефолт — всё закрыто пользовательским JWT,
 * открывается явно через @Public(), админка — через @AdminOnly().
 * Access-токен живёт 15 мин и проверяется без БД; блокировка = отзыв сессий + отказ в refresh.
 */
@Injectable()
export class AuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly tokens: TokenService,
  ) {}

  canActivate(ctx: ExecutionContext): boolean {
    const targets = [ctx.getHandler(), ctx.getClass()];
    const kind = this.reflector.getAllAndOverride<'public' | 'admin' | undefined>(AUTH_KIND, targets) ?? 'user';
    if (kind === 'public') return true;

    const req = ctx.switchToHttp().getRequest<Request & Record<string, unknown>>();
    const header = req.headers.authorization ?? '';
    const token = header.startsWith('Bearer ') ? header.slice(7) : '';
    if (!token) throw new AppError('UNAUTHORIZED', 401);

    if (kind === 'admin') {
      const admin = this.tokens.verifyAdmin(token);
      if (!admin) throw new AppError('UNAUTHORIZED', 401);
      const roles = this.reflector.getAllAndOverride<AdminRole[]>(ADMIN_ROLES, targets) ?? [];
      if (admin.role !== 'superadmin' && roles.length > 0 && !roles.includes(admin.role)) {
        throw new AppError('FORBIDDEN', 403);
      }
      req.admin = admin;
      return true;
    }

    const user = this.tokens.verifyAccess(token);
    if (!user) throw new AppError('UNAUTHORIZED', 401);
    req.user = user;
    return true;
  }
}
