import { Module } from '@nestjs/common';
import { EditSuggestionsController } from './edit-suggestions.controller.js';
import { EditSuggestionsService } from './edit-suggestions.service.js';

@Module({
  controllers: [EditSuggestionsController],
  providers: [EditSuggestionsService],
})
export class EditSuggestionsModule {}
