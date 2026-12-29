import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { Injectable, UnauthorizedException } from '@nestjs/common';
import { JwtService, TokenExpiredError } from '@nestjs/jwt';
import { PrismaService } from '../database/prisma.service.js';
import type { Prisma } from '../generated/prisma/client.js';

const REFRESH_TOKEN_DAYS = 30;

export interface TokenPair {
  accessToken: string;
  refreshToken: string;
}

export const createOpaqueToken = () => randomBytes(32).toString('base64url');
/** Opaque tokens have 256 random bits, so a fast hash is enough. */
export const hashOpaqueToken = (token: string) =>
  createHash('sha256').update(token).digest('hex');

@Injectable()
export class TokenService {
  constructor(
    private readonly jwt: JwtService,
    private readonly prisma: PrismaService,
  ) {}

  async verifyAccessToken(token: string): Promise<string> {
    try {
      const { sub } = await this.jwt.verifyAsync<{ sub: string }>(token);
      return sub;
    } catch (error) {
      throw error instanceof TokenExpiredError
        ? new UnauthorizedException({
            code: 'TOKEN_EXPIRED',
            message: 'The access token has expired.',
          })
        : new UnauthorizedException();
    }
  }

  /** Starts a new refresh-token family for a login. */
  async startSession(
    userId: string,
    db: Prisma.TransactionClient = this.prisma,
  ): Promise<TokenPair> {
    const { refreshToken } = await this.createSession(db, userId, randomUUID());
    return { accessToken: await this.signAccessToken(userId), refreshToken };
  }

  /** Exchanges a refresh token. Reusing an old one revokes the whole family. */
  async rotate(token: string): Promise<TokenPair> {
    const session = await this.prisma.refreshSession.findUnique({
      where: { tokenHash: hashOpaqueToken(token) },
      include: { user: { select: { deletedAt: true } } },
    });
    if (!session || session.expiresAt <= new Date() || session.user.deletedAt) {
      throw this.invalidRefreshToken();
    }

    const refreshToken = await this.prisma.$transaction(async (tx) => {
      // Waits for a password reset, logout or deletion of the account. They
      // wait for this in turn, and then also end the new session.
      await tx.$queryRaw`SELECT id FROM users WHERE id = ${session.userId}::uuid FOR SHARE`;
      // The conditional update lets only one concurrent request win.
      const { count } = await tx.refreshSession.updateMany({
        where: { id: session.id, revokedAt: null },
        data: { revokedAt: new Date() },
      });
      if (count === 0) return null;
      const next = await this.createSession(
        tx,
        session.userId,
        session.familyId,
      );
      await tx.refreshSession.update({
        where: { id: session.id },
        data: { replacedById: next.id },
      });
      return next.refreshToken;
    });

    if (refreshToken === null) {
      // Outside the transaction, so the error does not undo the revocation.
      await this.revoke({ familyId: session.familyId });
      throw this.invalidRefreshToken();
    }
    return {
      accessToken: await this.signAccessToken(session.userId),
      refreshToken,
    };
  }

  /** Ends the login that the token belongs to. Unknown tokens are ignored. */
  async endSession(token: string): Promise<void> {
    const session = await this.prisma.refreshSession.findUnique({
      where: { tokenHash: hashOpaqueToken(token) },
      select: { familyId: true, userId: true },
    });
    if (!session) return;
    await this.prisma.$transaction(async (tx) => {
      // Waits for a running refresh, which would otherwise outlive the logout.
      await tx.$queryRaw`SELECT id FROM users WHERE id = ${session.userId}::uuid FOR UPDATE`;
      await this.revoke({ familyId: session.familyId }, tx);
    });
  }

  async revoke(
    where: { familyId: string } | { userId: string },
    db: Prisma.TransactionClient = this.prisma,
  ): Promise<void> {
    await db.refreshSession.updateMany({
      where: { ...where, revokedAt: null },
      data: { revokedAt: new Date() },
    });
  }

  private signAccessToken(userId: string): Promise<string> {
    return this.jwt.signAsync({ sub: userId });
  }

  private async createSession(
    db: Prisma.TransactionClient,
    userId: string,
    familyId: string,
  ): Promise<{ id: string; refreshToken: string }> {
    const refreshToken = createOpaqueToken();
    const { id } = await db.refreshSession.create({
      data: {
        userId,
        familyId,
        tokenHash: hashOpaqueToken(refreshToken),
        expiresAt: new Date(Date.now() + REFRESH_TOKEN_DAYS * 86_400_000),
      },
      select: { id: true },
    });
    return { id, refreshToken };
  }

  private invalidRefreshToken() {
    return new UnauthorizedException({
      code: 'REFRESH_TOKEN_INVALID',
      message: 'The session has ended. Sign in again.',
    });
  }
}
