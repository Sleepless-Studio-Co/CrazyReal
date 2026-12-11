import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';
import { NestExpressApplication } from '@nestjs/platform-express';
import { SwaggerModule, DocumentBuilder } from '@nestjs/swagger';
import { ValidationPipe } from '@nestjs/common';
import { join } from 'path';
import { AdminBootstrapService } from './bootstrap/admin-bootstrap.service';

async function bootstrap() {
  const app = await NestFactory.create<NestExpressApplication>(AppModule);

  // Behind Caddy: trust the first proxy so req.ip (rate limiting) is the real client IP.
  app.set('trust proxy', 1);

  app.enableCors({
    origin: true,
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization'],
  });

  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      transform: true,
      forbidNonWhitelisted: true,
    }),
  );

  if (process.env.NODE_ENV !== 'production') {
    const config = new DocumentBuilder()
      .setTitle('CrazyReal API')
      .setDescription('The CrazyReal API documentation')
      .setVersion('1.0')
      .addTag('crazyreal')
      .addBearerAuth(
        {
          type: 'http',
          scheme: 'bearer',
          bearerFormat: 'JWT',
          in: 'header',
        },
        'access-token',
      )
      .build();
    const documentFactory = () => SwaggerModule.createDocument(app, config);
    SwaggerModule.setup('api', app, documentFactory);
  }

  app.useStaticAssets(join(__dirname, '..', 'uploads'), {
    prefix: '/uploads/',
  });

  const adminBootstrapService = app.get(AdminBootstrapService);

  try {
    await adminBootstrapService.createDefaultUser();
  } catch (error) {
    console.warn('Admin bootstrap failed on startup.');
  }

  await app.listen(3000, '0.0.0.0');
  console.log('🚀 API démarrée sur http://0.0.0.0:3000');
}
bootstrap();
