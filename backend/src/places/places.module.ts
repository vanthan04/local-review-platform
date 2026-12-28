import { Module } from '@nestjs/common';
import { MediaModule } from '../media/media.module.js';
import { PlacesController } from './places.controller.js';
import { PlacesService } from './places.service.js';

@Module({
  imports: [MediaModule],
  controllers: [PlacesController],
  providers: [PlacesService],
})
export class PlacesModule {}
