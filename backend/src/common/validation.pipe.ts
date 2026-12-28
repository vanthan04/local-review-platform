import {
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

export function createValidationPipe(): ValidationPipe {
  return new ValidationPipe({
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
