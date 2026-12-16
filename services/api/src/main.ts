import 'reflect-metadata';
import { ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { AppModule } from './modules/app.module';

async function bootstrap() {
  const jwtSecret = process.env.AUTH_JWT_SECRET;
  if (!process.env.DATABASE_URL || !process.env.REDIS_PASSWORD || !jwtSecret || jwtSecret.length < 32) {
    throw new Error('DATABASE_URL, REDIS_PASSWORD, and a 32-character AUTH_JWT_SECRET are required.');
  }
  const app = await NestFactory.create(AppModule, { bufferLogs: true });
  app.setGlobalPrefix('api/v1');
  app.enableCors({ origin: process.env.CORS_ORIGIN?.split(',').map((value) => value.trim()) ?? false });
  app.useGlobalPipes(new ValidationPipe({ whitelist: true, forbidNonWhitelisted: true, transform: true }));
  app.enableShutdownHooks();
  await app.listen(Number(process.env.API_PORT ?? 4000), '0.0.0.0');
}

void bootstrap();
