import { Module } from '@nestjs/common';
import { MediaCleanupService } from './media-cleanup.service.js';
import { MediaController } from './media.controller.js';
import { MediaService } from './media.service.js';
import { StorageService } from './storage.service.js';

@Module({
  controllers: [MediaController],
  providers: [MediaService, MediaCleanupService, StorageService],
  exports: [MediaService],
})
export class MediaModule {}
