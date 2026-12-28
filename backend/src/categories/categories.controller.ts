import { Controller, Get } from '@nestjs/common';
import { ApiOkResponse, ApiProperty, ApiTags } from '@nestjs/swagger';
import { Public } from '../auth/public.decorator.js';
import { PrismaService } from '../database/prisma.service.js';

export const categorySelect = {
  id: true,
  name: true,
  slug: true,
  iconKey: true,
} as const;

export class CategoryDto {
  @ApiProperty({ format: 'uuid' })
  id: string;

  @ApiProperty({ example: 'Quán cà phê' })
  name: string;

  @ApiProperty({ example: 'cafe' })
  slug: string;

  @ApiProperty({ type: String, nullable: true, example: 'local_cafe' })
  iconKey: string | null;
}

@ApiTags('categories')
@Public()
@Controller('categories')
export class CategoriesController {
  constructor(private readonly prisma: PrismaService) {}

  @Get()
  @ApiOkResponse({ type: [CategoryDto] })
  list(): Promise<CategoryDto[]> {
    return this.prisma.category.findMany({
      where: { isActive: true },
      orderBy: [{ sortOrder: 'asc' }, { name: 'asc' }],
      select: categorySelect,
    });
  }
}
