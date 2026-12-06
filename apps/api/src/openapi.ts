import { NestFactory } from '@nestjs/core';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { AppModule } from './app.module';
import { loadEnv } from './config/env';

/** npm run openapi → packages/api-contract/openapi.json — контракт для мобильного клиента и админки. Нужны Postgres и Redis из .env. */
async function main() {
  const env = loadEnv();
  const app = await NestFactory.create(AppModule.forRoot(env), { logger: ['error'] });
  app.setGlobalPrefix('api/v1');
  const config = new DocumentBuilder().setTitle('KG Transport API').setVersion('0.2.0').addBearerAuth().build();
  const doc = SwaggerModule.createDocument(app, config);
  const out = join(__dirname, '..', '..', '..', 'packages', 'api-contract', 'openapi.json'); // из dist/
  writeFileSync(out, JSON.stringify(doc, null, 2) + '\n');
  console.log(`written ${out}: ${Object.keys(doc.paths).length} paths`);
  await app.close();
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
