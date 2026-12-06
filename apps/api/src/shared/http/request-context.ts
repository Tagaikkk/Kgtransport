import { createParamDecorator, ExecutionContext } from '@nestjs/common';
import { Request } from 'express';
import { Locale, resolveLocale } from '../i18n/locale';

export const RequestLocale = createParamDecorator((_: unknown, ctx: ExecutionContext): Locale =>
  resolveLocale(ctx.switchToHttp().getRequest<Request>().headers['accept-language']),
);

export const ClientIp = createParamDecorator(
  (_: unknown, ctx: ExecutionContext): string => ctx.switchToHttp().getRequest<Request>().ip ?? 'unknown',
);
