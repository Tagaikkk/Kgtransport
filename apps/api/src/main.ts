import 'reflect-metadata';
import { Logger } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';
import { configureApp } from './bootstrap';
import { loadEnv } from './config/env';

async function main(): Promise<void> {
  const env = loadEnv();
  const app = await NestFactory.create(AppModule.forRoot(env));
  configureApp(app, env);
  await app.listen(env.PORT);
  Logger.log(`API on :${env.PORT} (docs: /api/docs)`, 'Bootstrap');
}

void main();
