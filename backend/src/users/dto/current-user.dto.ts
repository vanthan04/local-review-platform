import { ApiProperty } from '@nestjs/swagger';
import { type Prisma, UserRole } from '../../generated/prisma/client.js';

/** Fields a user may see about themselves. */
export const currentUserSelect = {
  id: true,
  email: true,
  username: true,
  displayName: true,
  bio: true,
  role: true,
  createdAt: true,
} satisfies Prisma.UserSelect;

export class CurrentUserDto {
  @ApiProperty({ format: 'uuid' })
  id: string;

  @ApiProperty({ type: String, nullable: true })
  email: string | null;

  @ApiProperty()
  username: string;

  @ApiProperty()
  displayName: string;

  @ApiProperty({ type: String, nullable: true })
  bio: string | null;

  @ApiProperty({ enum: UserRole })
  role: UserRole;

  @ApiProperty()
  createdAt: Date;
}
