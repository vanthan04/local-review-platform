import { Module } from '@nestjs/common';
import { MediaModule } from '../media/media.module.js';
import { PlacesController } from './places.controller.js';
import { PlacesSearchService } from './places-search.service.js';
import { PlacesService } from './places.service.js';

@Module({
  imports: [MediaModule],
  controllers: [PlacesController],
  providers: [PlacesService, PlacesSearchService],
  exports: [PlacesService],
})
export class PlacesModule {}
