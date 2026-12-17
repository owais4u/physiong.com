import 'reflect-metadata';
import { ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { AppModule } from './modules/app.module';

async function bootstrap() {
  const isProduction = process.env.NODE_ENV === 'production';
  const devTokensAllowed = process.env.ALLOW_DEV_TOKENS === 'true';
  const jwtSecret = process.env.AUTH_JWT_SECRET;
  if (!process.env.DATABASE_URL || !process.env.REDIS_PASSWORD) {
    throw new Error('DATABASE_URL and REDIS_PASSWORD are required.');
  }
  if (isProduction) {
    if (devTokensAllowed) throw new Error('ALLOW_DEV_TOKENS must be disabled in production.');
    if (!process.env.AUTH0_ISSUER_BASE_URL || !process.env.AUTH0_AUDIENCE) {
      throw new Error('AUTH0_ISSUER_BASE_URL and AUTH0_AUDIENCE are required in production.');
    }
  } else if (devTokensAllowed && (!jwtSecret || jwtSecret.length < 32)) {
    throw new Error('A 32-character AUTH_JWT_SECRET is required when local development tokens are enabled.');
  }
  const app = await NestFactory.create(AppModule, { bufferLogs: true });
  app.setGlobalPrefix('api/v1');
  app.enableCors({ origin: process.env.CORS_ORIGIN?.split(',').map((value) => value.trim()) ?? false });
  app.useGlobalPipes(new ValidationPipe({ whitelist: true, forbidNonWhitelisted: true, transform: true }));
  app.enableShutdownHooks();
  await app.listen(Number(process.env.API_PORT ?? 4000), '0.0.0.0');
}

void bootstrap();
