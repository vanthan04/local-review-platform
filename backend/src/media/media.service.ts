import { randomUUID } from 'node:crypto';
import {
  HttpException,
  HttpStatus,
  Injectable,
  Logger,
  NotFoundException,
  UnprocessableEntityException,
} from '@nestjs/common';
import { PrismaService } from '../database/prisma.service.js';
import { MediaPurpose, type Prisma } from '../generated/prisma/client.js';
import {
  ConfirmedUploadDto,
  CreateUploadDto,
  MAX_UPLOAD_BYTES,
  UploadDto,
} from './dto.js';
import { normalizeImage } from './image.js';
import { StorageService } from './storage.service.js';

const UPLOAD_URL_SECONDS = 600;
/** Unattached files may be cleaned up after this. */
const KEEP_UNATTACHED_MS = 24 * 3_600_000;
/** Per user. Without this, one account could fill the storage. */
export const MAX_UNATTACHED = 50;

const FOLDERS: Record<MediaPurpose, string> = {
  PLACE_IMAGE: 'places',
  REVIEW_IMAGE: 'reviews',
  AVATAR: 'avatars',
};

@Injectable()
export class MediaService {
  private readonly logger = new Logger(MediaService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly storage: StorageService,
  ) {}

  urlFor(storageKey: string): Promise<string> {
    return this.storage.signRead(storageKey);
  }

  async createUpload(
    ownerId: string,
    dto: CreateUploadDto,
  ): Promise<UploadDto> {
    const unattached = await this.prisma.media.count({
      where: {
        ownerId,
        status: { not: 'ATTACHED' },
        expiresAt: { gt: new Date() },
      },
    });
    if (unattached >= MAX_UNATTACHED) {
      throw new HttpException(
        {
          code: 'RATE_LIMITED',
          message: 'Too many uploads are waiting to be used. Try again later.',
        },
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }
    const id = randomUUID();
    const storageKey = `uploads/${id}`;
    const uploadUrl = await this.storage.signUpload(
      storageKey,
      dto.contentType,
      dto.fileSize,
      UPLOAD_URL_SECONDS,
    );
    await this.prisma.media.create({
      data: {
        id,
        ownerId,
        purpose: dto.purpose,
        storageKey,
        contentType: dto.contentType,
        fileSize: dto.fileSize,
        expiresAt: new Date(Date.now() + KEEP_UNATTACHED_MS),
      },
    });
    return {
      mediaId: id,
      uploadUrl,
      expiresAt: new Date(Date.now() + UPLOAD_URL_SECONDS * 1000),
    };
  }

  /**
   * Checks the uploaded file and stores a clean copy under its final key. The
   * upload URL cannot reach that key, so the image can no longer be replaced.
   */
  async confirm(ownerId: string, id: string): Promise<ConfirmedUploadDto> {
    const media = await this.prisma.media.findFirst({
      where: { id, ownerId, expiresAt: { gt: new Date() } },
      select: { status: true, storageKey: true, purpose: true },
    });
    if (!media) throw new NotFoundException('The upload does not exist.');
    if (media.status !== 'PENDING') {
      return { mediaId: id, status: media.status };
    }

    const upload = await this.storage.read(media.storageKey, MAX_UPLOAD_BYTES);
    if (!upload) {
      // A repeated request may have confirmed it, and removed the original.
      const { status } = await this.prisma.media.findUniqueOrThrow({
        where: { id },
        select: { status: true },
      });
      if (status !== 'PENDING') return { mediaId: id, status };
      throw new UnprocessableEntityException({
        code: 'UPLOAD_NOT_FOUND',
        message: 'The file has not been uploaded.',
      });
    }
    const image = await normalizeImage(upload);
    if (!image) {
      throw new UnprocessableEntityException({
        code: 'UPLOAD_INVALID',
        message: 'The file is not a supported image.',
      });
    }

    const storageKey = `${FOLDERS[media.purpose]}/${id}.jpg`;
    await this.storage.write(storageKey, image, 'image/jpeg');
    await this.prisma.media.updateMany({
      where: { id, status: 'PENDING' },
      data: {
        status: 'CONFIRMED',
        storageKey,
        contentType: 'image/jpeg',
        fileSize: image.length,
        confirmedAt: new Date(),
      },
    });
    await this.storage.delete(media.storageKey).catch((error: unknown) => {
      // Harmless leftover: the original is private and no longer referenced.
      this.logger.warn({
        event: 'upload_delete_failed',
        mediaId: id,
        error: error instanceof Error ? error.name : 'Unknown',
      });
    });
    return { mediaId: id, status: 'CONFIRMED' };
  }

  /** Claims confirmed media of this owner inside the caller's transaction. */
  async attach(
    tx: Prisma.TransactionClient,
    ownerId: string,
    purpose: MediaPurpose,
    ids: string[],
  ): Promise<void> {
    if (ids.length === 0) return;
    const { count } = await tx.media.updateMany({
      where: {
        id: { in: ids },
        ownerId,
        purpose,
        status: 'CONFIRMED',
        // Expired files may be deleted at any moment.
        expiresAt: { gt: new Date() },
      },
      data: { status: 'ATTACHED' },
    });
    if (count !== ids.length) {
      throw new UnprocessableEntityException({
        code: 'UPLOAD_NOT_CONFIRMED',
        message: 'Every image must be a confirmed upload that is not in use.',
      });
    }
  }

  /** Marks media that is no longer used as ready for cleanup. */
  async release(tx: Prisma.TransactionClient, id: string): Promise<void> {
    await tx.media.update({
      where: { id },
      data: { status: 'CONFIRMED', expiresAt: new Date() },
    });
  }
}
