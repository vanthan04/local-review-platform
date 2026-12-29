import {
  ConflictException,
  Injectable,
  NotFoundException,
  UnprocessableEntityException,
} from '@nestjs/common';
import { isUniqueViolation } from '../common/unique-violation.js';
import { PrismaService } from '../database/prisma.service.js';
import {
  CreateEditSuggestionDto,
  EditSuggestionDto,
  SUGGESTED_FIELDS,
} from './edit-suggestions.dto.js';

@Injectable()
export class EditSuggestionsService {
  constructor(private readonly prisma: PrismaService) {}

  async create(
    submittedById: string,
    placeId: string,
    { changes, note }: CreateEditSuggestionDto,
  ): Promise<EditSuggestionDto> {
    if (
      (changes.latitude === undefined) !==
      (changes.longitude === undefined)
    ) {
      throw new UnprocessableEntityException({
        code: 'VALIDATION_ERROR',
        message: 'Send latitude and longitude together.',
      });
    }
    const place = await this.prisma.place.findFirst({
      where: { id: placeId, status: 'PUBLISHED', deletedAt: null },
      select: { name: true, address: true, latitude: true, longitude: true },
    });
    if (!place) throw new NotFoundException('The place does not exist.');

    const changed = SUGGESTED_FIELDS.filter(
      (key) => changes[key] !== undefined && changes[key] !== place[key],
    );
    if (changed.length === 0) {
      throw new UnprocessableEntityException({
        code: 'NO_CHANGES',
        message: 'The suggestion is the same as the place.',
      });
    }
    const pick = (source: typeof changes) =>
      Object.fromEntries(changed.map((key) => [key, source[key]!]));

    try {
      const { id, status } = await this.prisma.placeEditSuggestion.create({
        data: {
          placeId,
          submittedById,
          proposedChanges: pick(changes),
          previousValues: pick(place),
          note: note || null,
        },
        select: { id: true, status: true },
      });
      return { id, status, changes: pick(changes) };
    } catch (error) {
      if (!isUniqueViolation(error)) throw error;
      throw new ConflictException({
        code: 'EDIT_SUGGESTION_PENDING',
        message: 'Your earlier suggestion is still waiting for a moderator.',
      });
    }
  }
}
