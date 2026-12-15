import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';
import { NestExpressApplication } from '@nestjs/platform-express';
import { Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { AdminBootstrapService } from './bootstrap/admin-bootstrap.service';
import { configureApp } from './app.setup';

async function bootstrap() {
  const app = await NestFactory.create<NestExpressApplication>(AppModule);
  const config = app.get(ConfigService);
  const logger = new Logger('Bootstrap');
  configureApp(app);

  const adminBootstrapService = app.get(AdminBootstrapService);

  try {
    await adminBootstrapService.createDefaultUser();
  } catch {
    logger.warn('Admin bootstrap failed on startup.');
  }

  app.enableShutdownHooks();

  const port = Number(config.get<string>('API_PORT') ?? 3000);
  const host = config.get<string>('API_HOST') ?? '0.0.0.0';
  await app.listen(port, host);
  logger.log(`API démarrée sur http://${host}:${port}`);
}
void bootstrap();
