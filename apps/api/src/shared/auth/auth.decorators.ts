import { applyDecorators, createParamDecorator, ExecutionContext, SetMetadata } from '@nestjs/common';

export type AdminRole = 'superadmin' | 'moderator' | 'support' | 'finance';

export interface AuthUser { id: string; sessionId: string }
export interface AuthAdmin { id: string; role: AdminRole }

export const AUTH_KIND = 'auth:kind';
export const ADMIN_ROLES = 'auth:admin_roles';

/** По умолчанию любой эндпоинт требует пользовательский JWT. */
export const Public = () => SetMetadata(AUTH_KIND, 'public');
/** Эндпоинт админки: отдельный JWT + проверка роли (superadmin проходит всегда). */
export const AdminOnly = (...roles: AdminRole[]) =>
  applyDecorators(SetMetadata(AUTH_KIND, 'admin'), SetMetadata(ADMIN_ROLES, roles));

export const CurrentUser = createParamDecorator((_: unknown, ctx: ExecutionContext): AuthUser => ctx.switchToHttp().getRequest().user);
export const CurrentAdmin = createParamDecorator((_: unknown, ctx: ExecutionContext): AuthAdmin => ctx.switchToHttp().getRequest().admin);
