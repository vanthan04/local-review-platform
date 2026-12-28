import { Transform } from 'class-transformer';

const mapString = (map: (value: string) => string) =>
  Transform(({ value }: { value: unknown }) =>
    typeof value === 'string' ? map(value) : value,
  );

export const Trim = () => mapString((value) => value.trim());
export const TrimLowerCase = () =>
  mapString((value) => value.trim().toLowerCase());

/** For query parameters. Unlike `@Type(() => Number)`, empty text is not 0. */
export const ToNumber = () =>
  Transform(({ value }: { value: unknown }) =>
    typeof value === 'string' && value.trim() !== '' ? Number(value) : value,
  );
