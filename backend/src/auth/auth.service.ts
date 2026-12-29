import {
  ConflictException,
  Injectable,
  Logger,
  UnauthorizedException,
  UnprocessableEntityException,
} from '@nestjs/common';
import { PrismaService } from '../database/prisma.service.js';
import { Prisma } from '../generated/prisma/client.js';
import { MailService } from '../mail/mail.service.js';
import { currentUserSelect } from '../users/dto/current-user.dto.js';
import { UsersService } from '../users/users.service.js';
import {
  AuthSessionDto,
  LoginDto,
  RegisterDto,
  ResetPasswordDto,
} from './dto/auth.dto.js';
import { hashPassword, verifyPassword } from './password.js';
import {
  createOpaqueToken,
  hashOpaqueToken,
  TokenService,
} from './token.service.js';

const RESET_TOKEN_MINUTES = 30;

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);
  /** Checked when no account matches, so both cases take similar time. */
  private readonly placeholderHash = hashPassword(createOpaqueToken());

  constructor(
    private readonly prisma: PrismaService,
    private readonly tokens: TokenService,
    private readonly mail: MailService,
    private readonly users: UsersService,
  ) {}

  async register(dto: RegisterDto): Promise<AuthSessionDto> {
    const { password, ...profile } = dto;
    const passwordHash = await hashPassword(password);
    try {
      const user = await this.prisma.user.create({
        data: { ...profile, passwordHash },
        select: currentUserSelect,
      });
      return {
        ...(await this.tokens.startSession(user.id)),
        user: await this.users.toDto(user),
      };
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2002'
      ) {
        throw await this.registrationConflict(dto.email);
      }
      throw error;
    }
  }

  async login(dto: LoginDto): Promise<AuthSessionDto> {
    const account = await this.prisma.user.findFirst({
      where: { email: dto.email, deletedAt: null },
      select: { ...currentUserSelect, passwordHash: true },
    });
    const valid = await verifyPassword(
      account?.passwordHash ?? (await this.placeholderHash),
      dto.password,
    );
    if (!account?.passwordHash || !valid) throw this.invalidCredentials();
    const { passwordHash, ...user } = account;
    const session = await this.prisma.$transaction(async (tx) => {
      // The password may have been reset while it was being checked.
      const [current] = await tx.$queryRaw<{ hash: string | null }[]>`
        SELECT password_hash AS hash FROM users
        WHERE id = ${user.id}::uuid FOR SHARE`;
      if (current?.hash !== passwordHash) throw this.invalidCredentials();
      return this.tokens.startSession(user.id, tx);
    });
    return {
      ...session,
      user: await this.users.toDto(user),
    };
  }

  /** Runs in the background, so the response does not reveal whether the account exists. */
  requestPasswordReset(email: string): void {
    this.sendPasswordReset(email).catch((error: unknown) => {
      this.logger.error({
        event: 'password_reset_email_failed',
        error: error instanceof Error ? error.name : 'Unknown',
      });
    });
  }

  async resetPassword(dto: ResetPasswordDto): Promise<void> {
    const tokenHash = hashOpaqueToken(dto.token);
    const reset = await this.prisma.passwordResetToken.findFirst({
      where: {
        tokenHash,
        usedAt: null,
        expiresAt: { gt: new Date() },
        user: { deletedAt: null },
      },
      select: { userId: true },
    });
    if (!reset) throw this.invalidResetToken();

    const passwordHash = await hashPassword(dto.newPassword);
    await this.prisma.$transaction(async (tx) => {
      const { count } = await tx.passwordResetToken.updateMany({
        where: { tokenHash, usedAt: null },
        data: { usedAt: new Date() },
      });
      if (count === 0) throw this.invalidResetToken();
      await tx.passwordResetToken.updateMany({
        where: { userId: reset.userId, usedAt: null },
        data: { usedAt: new Date() },
      });
      await tx.user.update({
        where: { id: reset.userId },
        data: { passwordHash },
      });
      await this.tokens.revoke({ userId: reset.userId }, tx);
    });
  }

  private async sendPasswordReset(email: string): Promise<void> {
    const user = await this.prisma.user.findFirst({
      where: { email, deletedAt: null, passwordHash: { not: null } },
      select: { id: true },
    });
    if (!user) return;
    const token = createOpaqueToken();
    await this.prisma.passwordResetToken.create({
      data: {
        userId: user.id,
        tokenHash: hashOpaqueToken(token),
        expiresAt: new Date(Date.now() + RESET_TOKEN_MINUTES * 60_000),
      },
    });
    await this.mail.sendPasswordReset(email, token, RESET_TOKEN_MINUTES);
  }

  private async registrationConflict(email: string) {
    const emailTaken = await this.prisma.user.findUnique({
      where: { email },
      select: { id: true },
    });
    return new ConflictException(
      emailTaken
        ? {
            code: 'EMAIL_ALREADY_USED',
            message: 'An account with this email already exists.',
          }
        : {
            code: 'USERNAME_ALREADY_USED',
            message: 'This username is already taken.',
          },
    );
  }

  private invalidCredentials() {
    return new UnauthorizedException({
      code: 'INVALID_CREDENTIALS',
      message: 'The email or password is incorrect.',
    });
  }

  private invalidResetToken() {
    return new UnprocessableEntityException({
      code: 'RESET_TOKEN_INVALID',
      message: 'The reset code is invalid or has expired.',
    });
  }
}
