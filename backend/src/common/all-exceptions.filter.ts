import {
  ArgumentsHost,
  Catch,
  ExceptionFilter,
  HttpException,
  Logger,
} from '@nestjs/common';
import type { Response } from 'express';

const DEFAULT_CODES: Record<number, string> = {
  400: 'VALIDATION_ERROR',
  401: 'UNAUTHENTICATED',
  403: 'FORBIDDEN',
  404: 'RESOURCE_NOT_FOUND',
  409: 'CONFLICT',
  413: 'PAYLOAD_TOO_LARGE',
  422: 'UNPROCESSABLE',
  429: 'RATE_LIMITED',
  503: 'SERVICE_UNAVAILABLE',
};

/** Messages of Prisma quote the arguments, and with them what users wrote. */
export function safeStack({ name, stack }: Error): string | undefined {
  if (!name.startsWith('Prisma')) return stack;
  const frames = stack?.split('\n').filter((line) => /^\s+at /.test(line));
  return [name, ...(frames ?? [])].join('\n');
}

/** Converts every error to the shape in docs/16-error-handling-and-api-conventions.md. */
@Catch()
export class AllExceptionsFilter implements ExceptionFilter {
  private readonly logger = new Logger(AllExceptionsFilter.name);

  catch(exception: unknown, host: ArgumentsHost): void {
    const res = host.switchToHttp().getResponse<Response>();
    const requestId = String(res.locals.requestId ?? '');
    const { statusCode, body } = this.describe(exception);

    if (statusCode >= 500 && !(exception instanceof HttpException)) {
      this.logger.error(
        {
          requestId,
          error: exception instanceof Error ? exception.name : 'Unknown',
          code: (exception as { code?: unknown } | null)?.code,
        },
        exception instanceof Error ? safeStack(exception) : undefined,
      );
    }
    if (res.headersSent) {
      res.end();
      return;
    }
    res.status(statusCode).json({
      ...body,
      statusCode,
      requestId,
    });
  }

  private describe(exception: unknown): {
    statusCode: number;
    body: { code: string; message: string } & Record<string, unknown>;
  } {
    if (exception instanceof HttpException) {
      const statusCode = exception.getStatus();
      const response = exception.getResponse();
      const code = DEFAULT_CODES[statusCode] ?? 'HTTP_ERROR';
      if (typeof response === 'object' && 'code' in response) {
        // Raised by this application with an explicit code and extra fields.
        return {
          statusCode,
          body: {
            message: exception.message,
            ...response,
            code: String(response.code),
          },
        };
      }
      return { statusCode, body: { code, message: exception.message } };
    }

    // Body-parser errors (malformed JSON, oversized body) are not HttpExceptions.
    const status = (exception as { status?: unknown } | null)?.status;
    if (typeof status === 'number' && status >= 400 && status < 500) {
      return {
        statusCode: status,
        body: {
          code: DEFAULT_CODES[status] ?? 'HTTP_ERROR',
          message: 'The request could not be read.',
        },
      };
    }
    return {
      statusCode: 500,
      body: {
        code: 'INTERNAL_ERROR',
        message: 'An unexpected error occurred.',
      },
    };
  }
}
