import { BadRequestException } from '@nestjs/common';

/** Packs the sort values of the last item, so that the next page starts after it. */
export function encodeCursor(values: (string | number)[]): string {
  return Buffer.from(JSON.stringify(values)).toString('base64url');
}

/** `parse` returns null for values that the endpoint did not create. */
export function decodeCursor<T>(
  cursor: string,
  parse: (values: unknown[]) => T | null,
): T {
  let position: T | null = null;
  try {
    const values: unknown = JSON.parse(
      Buffer.from(cursor, 'base64url').toString(),
    );
    if (Array.isArray(values)) position = parse(values as unknown[]);
  } catch {
    // Reported below.
  }
  if (position !== null) return position;
  throw new BadRequestException({
    code: 'VALIDATION_ERROR',
    message: 'The submitted data is invalid.',
    details: [{ field: 'cursor', reason: 'cursor is not valid' }],
  });
}
