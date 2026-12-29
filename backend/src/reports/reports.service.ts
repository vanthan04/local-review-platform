import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { isUniqueViolation } from '../common/unique-violation.js';
import { PrismaService } from '../database/prisma.service.js';
import type { Prisma } from '../generated/prisma/client.js';
import { CreateReportDto, ReportDto } from './reports.dto.js';

@Injectable()
export class ReportsService {
  constructor(private readonly prisma: PrismaService) {}

  async reportPlace(
    reporterId: string,
    placeId: string,
    dto: CreateReportDto,
  ): Promise<ReportDto> {
    const place = await this.prisma.place.findFirst({
      where: { id: placeId, status: 'PUBLISHED', deletedAt: null },
      select: { id: true },
    });
    if (!place) throw new NotFoundException('The place does not exist.');
    return this.create(reporterId, dto, { targetType: 'PLACE', placeId });
  }

  async reportReview(
    reporterId: string,
    reviewId: string,
    dto: CreateReportDto,
  ): Promise<ReportDto> {
    const review = await this.prisma.review.findFirst({
      where: {
        id: reviewId,
        status: 'PUBLISHED',
        deletedAt: null,
        place: { status: 'PUBLISHED', deletedAt: null },
      },
      select: { userId: true },
    });
    if (!review) throw new NotFoundException('The review does not exist.');
    if (review.userId === reporterId) throw new ForbiddenException();
    return this.create(reporterId, dto, { targetType: 'REVIEW', reviewId });
  }

  private async create(
    reporterId: string,
    { reason, description }: CreateReportDto,
    target: Pick<
      Prisma.ReportUncheckedCreateInput,
      'targetType' | 'placeId' | 'reviewId'
    >,
  ): Promise<ReportDto> {
    try {
      return await this.prisma.report.create({
        data: {
          reporterId,
          reason,
          description: description || null,
          ...target,
        },
        select: { id: true, status: true },
      });
    } catch (error) {
      if (!isUniqueViolation(error)) throw error;
      throw new ConflictException({
        code: 'REPORT_ALREADY_EXISTS',
        message: 'Your earlier report is still waiting for a moderator.',
      });
    }
  }
}
