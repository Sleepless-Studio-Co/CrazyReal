import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';
import { NestExpressApplication } from '@nestjs/platform-express';
import { SwaggerModule, DocumentBuilder } from '@nestjs/swagger';
import { ValidationPipe } from '@nestjs/common';
import { join } from 'path';
import { AdminBootstrapService } from './bootstrap/admin-bootstrap.service';
import helmet from 'helmet';
import { requireSignedMedia, SignMediaInterceptor } from './media/signed-media';
import { corsOrigins } from './cors';

async function bootstrap() {
  const app = await NestFactory.create<NestExpressApplication>(AppModule);
  const isProd = process.env.NODE_ENV === 'production';

  // Derrière Caddy/nginx : sans ça le throttler voit une seule IP pour tout le
  // monde. Ne l'activer QUE derrière un proxy, sinon n'importe qui peut forger
  // X-Forwarded-For et contourner le throttler.
  if (process.env.TRUST_PROXY) {
    app.set(
      'trust proxy',
      Number(process.env.TRUST_PROXY) || process.env.TRUST_PROXY,
    );
  }

  app.use(
    helmet({
      // CSP inutile pour une API JSON ; en dev elle casse l'UI Swagger.
      contentSecurityPolicy: isProd ? undefined : false,
      // Les médias sont affichés par l'app (et Flutter Web) depuis une autre origine.
      crossOriginResourcePolicy: { policy: 'cross-origin' },
    }),
  );

  app.enableCors({
    origin: corsOrigins,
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
  app.useGlobalInterceptors(new SignMediaInterceptor());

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
  if (!isProd || process.env.ENABLE_SWAGGER === 'true') {
    SwaggerModule.setup('api', app, documentFactory);
  }

  app.use('/uploads', requireSignedMedia);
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
