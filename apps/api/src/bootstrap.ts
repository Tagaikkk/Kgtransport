import { INestApplication } from '@nestjs/common';
import { NestExpressApplication } from '@nestjs/platform-express';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import { Env } from './config/env';
import { AllExceptionsFilter } from './shared/http/all-exceptions.filter';
import { createValidationPipe } from './shared/http/validation';

/** Общая настройка для main.ts и e2e-тестов — тесты гоняют ровно то же приложение. */
export function configureApp(app: INestApplication, env: Env): void {
  app.setGlobalPrefix('api/v1');
  app.useGlobalPipes(createValidationPipe());
  app.useGlobalFilters(new AllExceptionsFilter());
  app.enableShutdownHooks();
  const origins = env.CORS_ORIGINS.split(',').map((o) => o.trim()).filter(Boolean);
  if (origins.length) app.enableCors({ origin: origins, maxAge: 600 });
  if (env.TRUST_PROXY) (app as NestExpressApplication).set('trust proxy', 1);
  (app as NestExpressApplication).disable('x-powered-by');

  if (env.NODE_ENV !== 'production') {
    const config = new DocumentBuilder()
      .setTitle('KG Transport API')
      .setDescription('Межгород · Грузоперевозки · Спецтехника. Суммы — тыйыны, даты — ISO 8601 UTC, язык — Accept-Language: ru|ky.')
      .setVersion('0.1.0')
      .addBearerAuth()
      .build();
    SwaggerModule.setup('api/docs', app, () => SwaggerModule.createDocument(app, config), { jsonDocumentUrl: 'api/docs/openapi.json' });
  }
}
