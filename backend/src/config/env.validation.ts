import { plainToInstance } from 'class-transformer';
import {
  IsEnum,
  IsInt,
  IsNotEmpty,
  IsString,
  IsUrl,
  Matches,
  Max,
  Min,
  MinLength,
  validateSync,
} from 'class-validator';

export enum AppEnvironment {
  Development = 'development',
  Test = 'test',
  Staging = 'staging',
  Production = 'production',
}

export class EnvironmentVariables {
  @IsEnum(AppEnvironment)
  NODE_ENV: AppEnvironment = AppEnvironment.Development;

  @IsInt()
  @Min(1)
  @Max(65535)
  PORT: number = 3000;

  @IsString()
  @IsNotEmpty()
  @Matches(/^postgres(ql)?:\/\//, {
    message: 'DATABASE_URL must be a PostgreSQL connection string',
  })
  DATABASE_URL: string;

  /** Comma-separated list of allowed browser origins. Empty disables CORS. */
  @IsString()
  CORS_ORIGINS: string = '';

  /** Number of reverse proxies in front of the API. Rate limits need the real client IP. */
  @IsInt()
  @Min(0)
  @Max(5)
  TRUSTED_PROXY_HOPS: number = 0;

  @IsString()
  @MinLength(32, {
    message: 'JWT_ACCESS_SECRET must have at least 32 characters',
  })
  JWT_ACCESS_SECRET: string;

  @IsUrl(
    { protocols: ['smtp', 'smtps'], require_tld: false },
    { message: 'SMTP_URL must be an smtp:// or smtps:// URL' },
  )
  SMTP_URL: string;

  @IsString()
  @IsNotEmpty()
  MAIL_FROM: string;

  /** Only for S3-compatible storage other than AWS. */
  @IsString()
  S3_ENDPOINT: string = '';

  /** The endpoint that the app can reach, when it differs from S3_ENDPOINT. */
  @IsString()
  S3_PUBLIC_ENDPOINT: string = '';

  @IsString()
  @IsNotEmpty()
  S3_REGION: string;

  @IsString()
  @IsNotEmpty()
  S3_BUCKET: string;

  /** Empty uses the default AWS credentials, such as an IAM role. */
  @IsString()
  S3_ACCESS_KEY_ID: string = '';

  @IsString()
  S3_SECRET_ACCESS_KEY: string = '';
}

export function validateEnv(
  config: Record<string, unknown>,
): EnvironmentVariables {
  const env = plainToInstance(EnvironmentVariables, config, {
    enableImplicitConversion: true,
    exposeDefaultValues: true,
  });
  const errors = validateSync(env, { skipMissingProperties: false });
  if (errors.length > 0) {
    // Report constraint messages only: values may contain credentials.
    const reasons = errors.flatMap((e) => Object.values(e.constraints ?? {}));
    throw new Error(`Invalid environment: ${reasons.join('; ')}`);
  }
  // The values in this repository are public.
  if (
    env.NODE_ENV === AppEnvironment.Production &&
    env.JWT_ACCESS_SECRET.includes('change-me')
  ) {
    throw new Error('Invalid environment: JWT_ACCESS_SECRET is the example');
  }
  return env;
}
