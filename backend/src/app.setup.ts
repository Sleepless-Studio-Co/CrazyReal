import { NestExpressApplication } from '@nestjs/platform-express';
import { SwaggerModule, DocumentBuilder } from '@nestjs/swagger';
import { ValidationPipe } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { basename } from 'path';
import helmet from 'helmet';
import type { NextFunction, Request, Response } from 'express';
import { MediaUrlSigner } from './media/media-url.signer';
import { UPLOADS_DIR } from './media/media-files';
import { corsOrigins } from './config/cors';

/**
 * Everything main.ts sets up on the app besides listening. Shared with the
 * e2e tests so they exercise the exact production configuration.
 */
export function configureApp(app: NestExpressApplication) {
  const config = app.get(ConfigService);
  const isProduction = config.get<string>('NODE_ENV') === 'production';

  // Behind a reverse proxy (Caddy/nginx), the throttler must see the client
  // IP, not the proxy's (otherwise every user shares the same rate limit).
  // TRUST_PROXY = number of proxy hops, e.g. 1.
  const trustProxy = config.get<string>('TRUST_PROXY');
  if (trustProxy) {
    const hops = Number(trustProxy);
    app.set('trust proxy', Number.isInteger(hops) ? hops : trustProxy);
  }

  app.disable('x-powered-by');
  app.use(
    helmet({
      // Media and the verification page are loaded cross-origin by the app.
      crossOriginResourcePolicy: { policy: 'cross-origin' },
      // Swagger UI needs inline scripts; the API itself serves no HTML app.
      contentSecurityPolicy: false,
    }),
  );

  app.enableCors({
    origin: corsOrigins(),
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization', 'Accept-Language'],
  });

  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      transform: true,
      forbidNonWhitelisted: true,
    }),
  );

  // Swagger lists every route: off in production unless explicitly enabled.
  const swaggerEnabled =
    config.get<string>('SWAGGER_ENABLED') === 'true' || !isProduction;
  if (swaggerEnabled) {
    const swaggerConfig = new DocumentBuilder()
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
    const documentFactory = () =>
      SwaggerModule.createDocument(app, swaggerConfig);
    SwaggerModule.setup('api', app, documentFactory);
  }

  // Post media are only served through signed, expiring URLs (see
  // MediaUrlSigner); avatars stay public.
  const signer = app.get(MediaUrlSigner);
  app.use('/uploads', (req: Request, res: Response, next: NextFunction) => {
    let fileName: string;
    try {
      fileName = basename(decodeURIComponent(req.path));
    } catch {
      res.status(400).end();
      return;
    }
    if (!signer.verify(fileName, req.query.exp, req.query.sig)) {
      res.status(403).end();
      return;
    }
    next();
  });
  app.useStaticAssets(UPLOADS_DIR, {
    prefix: '/uploads/',
    // URLs change at least every 12 h (new signature), so the content of a
    // given URL never changes.
    maxAge: '1d',
    immutable: true,
  });
}
