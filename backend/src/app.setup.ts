import type { NestExpressApplication } from '@nestjs/platform-express';
import { ConfigService } from '@nestjs/config';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import helmet from 'helmet';
import { AllExceptionsFilter } from './common/all-exceptions.filter.js';
import {
  REQUEST_ID_HEADER,
  requestContext,
} from './common/request-context.middleware.js';
import { createValidationPipe } from './common/validation.pipe.js';
import {
  AppEnvironment,
  type EnvironmentVariables,
} from './config/env.validation.js';

/** HTTP configuration shared by the server and the e2e tests. */
export function configureApp(app: NestExpressApplication): void {
  const config: ConfigService<EnvironmentVariables, true> =
    app.get(ConfigService);
  const origins = config
    .get('CORS_ORIGINS', { infer: true })
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean);

  app.set('trust proxy', config.get('TRUSTED_PROXY_HOPS', { infer: true }));
  app.use(requestContext);
  app.use(helmet());
  if (origins.length > 0) {
    app.enableCors({ origin: origins, exposedHeaders: [REQUEST_ID_HEADER] });
  }
  app.setGlobalPrefix('api/v1');
  app.useGlobalPipes(createValidationPipe());
  app.useGlobalFilters(new AllExceptionsFilter());
  app.enableShutdownHooks();

  if (config.get('NODE_ENV', { infer: true }) !== AppEnvironment.Production) {
    const document = SwaggerModule.createDocument(
      app,
      new DocumentBuilder()
        .setTitle('Local Review Map API')
        .setVersion('1.0')
        .addBearerAuth()
        .build(),
    );
    SwaggerModule.setup('api/docs', app, document);
  }
}
