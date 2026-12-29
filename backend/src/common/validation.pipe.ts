import {
  ArgumentMetadata,
  BadRequestException,
  ValidationError,
  ValidationPipe,
} from '@nestjs/common';
import { ErrorDetailDto } from './error-response.dto.js';

export function flattenValidationErrors(
  errors: ValidationError[],
  parent = '',
): ErrorDetailDto[] {
  return errors.flatMap((error) => {
    const field = parent ? `${parent}.${error.property}` : error.property;
    return [
      ...Object.values(error.constraints ?? {}).map((reason) => ({
        field,
        reason,
      })),
      ...flattenValidationErrors(error.children ?? [], field),
    ];
  });
}

/** The path of text that PostgreSQL cannot store: a zero byte or half a character. */
function findBrokenText(value: unknown, path = ''): string | null {
  if (typeof value === 'string') {
    return value.includes('\0') || /\p{Surrogate}/u.test(value) ? path : null;
  }
  if (typeof value !== 'object' || value === null) return null;
  for (const [key, child] of Object.entries(value)) {
    const found = findBrokenText(child, path ? `${path}.${key}` : key);
    if (found !== null) return found;
  }
  return null;
}

class RequestValidationPipe extends ValidationPipe {
  override async transform(value: unknown, metadata: ArgumentMetadata) {
    // Custom parameters, such as the current user, do not come from the client.
    const broken = metadata.type === 'custom' ? null : findBrokenText(value);
    if (broken !== null) {
      throw new BadRequestException({
        code: 'VALIDATION_ERROR',
        message: 'The submitted data is invalid.',
        details: [
          {
            field: broken || (metadata.data ?? ''),
            reason: 'must not contain invalid characters',
          },
        ],
      });
    }
    return (await super.transform(value, metadata)) as unknown;
  }
}

export function createValidationPipe(): ValidationPipe {
  return new RequestValidationPipe({
    whitelist: true,
    forbidNonWhitelisted: true,
    transform: true,
    exceptionFactory: (errors) =>
      new BadRequestException({
        code: 'VALIDATION_ERROR',
        message: 'The submitted data is invalid.',
        details: flattenValidationErrors(errors),
      }),
  });
}
