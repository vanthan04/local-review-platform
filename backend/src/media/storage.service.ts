import {
  DeleteObjectCommand,
  GetObjectCommand,
  NoSuchKey,
  PutObjectCommand,
  S3Client,
  type S3ClientConfig,
} from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { Injectable, OnApplicationShutdown } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import type { EnvironmentVariables } from '../config/env.validation.js';

const READ_URL_SECONDS = 3600;
const READ_URL_STEP_MS = 1_800_000;

/** Private S3 bucket. Clients only ever receive short-lived signed URLs. */
@Injectable()
export class StorageService implements OnApplicationShutdown {
  private readonly bucket: string;
  private readonly client: S3Client;
  /** Signs URLs with the host that the app uses. */
  private readonly publicClient: S3Client;

  constructor(config: ConfigService<EnvironmentVariables, true>) {
    const get = (key: keyof EnvironmentVariables) =>
      String(config.get(key, { infer: true }));
    const accessKeyId = get('S3_ACCESS_KEY_ID');
    const create = (endpoint: string) => {
      const options: S3ClientConfig = {
        region: get('S3_REGION'),
        // Otherwise signed upload URLs demand the checksum of an empty body.
        requestChecksumCalculation: 'WHEN_REQUIRED',
        ...(endpoint && { endpoint, forcePathStyle: true }),
        ...(accessKeyId && {
          credentials: {
            accessKeyId,
            secretAccessKey: get('S3_SECRET_ACCESS_KEY'),
          },
        }),
      };
      return new S3Client(options);
    };
    this.bucket = get('S3_BUCKET');
    this.client = create(get('S3_ENDPOINT'));
    this.publicClient = create(get('S3_PUBLIC_ENDPOINT') || get('S3_ENDPOINT'));
  }

  /** Runs after the last request has been answered. */
  onApplicationShutdown(): void {
    this.client.destroy();
    this.publicClient.destroy();
  }

  /** The upload must have exactly this type and size. */
  signUpload(
    key: string,
    contentType: string,
    size: number,
    expiresIn: number,
  ): Promise<string> {
    return getSignedUrl(
      this.publicClient,
      new PutObjectCommand({
        Bucket: this.bucket,
        Key: key,
        ContentType: contentType,
        ContentLength: size,
      }),
      {
        expiresIn,
        signableHeaders: new Set(['host', 'content-type', 'content-length']),
      },
    );
  }

  signRead(key: string): Promise<string> {
    // Same URL for half an hour, so that the app can cache the image.
    const signingDate = new Date(
      Math.floor(Date.now() / READ_URL_STEP_MS) * READ_URL_STEP_MS,
    );
    return getSignedUrl(
      this.publicClient,
      new GetObjectCommand({ Bucket: this.bucket, Key: key }),
      { expiresIn: READ_URL_SECONDS, signingDate },
    );
  }

  /** Returns null when the object is missing or larger than [maxBytes]. */
  async read(key: string, maxBytes: number): Promise<Buffer | null> {
    try {
      const { Body, ContentLength } = await this.client.send(
        new GetObjectCommand({ Bucket: this.bucket, Key: key }),
      );
      if (!Body) return null;
      if ((ContentLength ?? Infinity) > maxBytes) {
        // Drops the connection instead of downloading the rest.
        (Body as { destroy?: () => void }).destroy?.();
        return null;
      }
      return Buffer.from(await Body.transformToByteArray());
    } catch (error) {
      if (error instanceof NoSuchKey) return null;
      throw error;
    }
  }

  async write(key: string, body: Buffer, contentType: string): Promise<void> {
    await this.client.send(
      new PutObjectCommand({
        Bucket: this.bucket,
        Key: key,
        Body: body,
        ContentType: contentType,
        CacheControl: 'private, max-age=31536000, immutable',
      }),
    );
  }

  async delete(key: string): Promise<void> {
    await this.client.send(
      new DeleteObjectCommand({ Bucket: this.bucket, Key: key }),
    );
  }
}
