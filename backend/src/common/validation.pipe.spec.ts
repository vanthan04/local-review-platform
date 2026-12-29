import { BadRequestException } from '@nestjs/common';
import { Type } from 'class-transformer';
import { IsInt, Max, Min, ValidateNested } from 'class-validator';
import { createValidationPipe } from './validation.pipe.js';

class RatingDto {
  @IsInt()
  @Min(1)
  @Max(5)
  rating: number;
}

class ParentDto {
  @ValidateNested()
  @Type(() => RatingDto)
  child: RatingDto;
}

describe('createValidationPipe', () => {
  const pipe = createValidationPipe();
  const validate = (value: unknown, metatype: new () => object) =>
    pipe.transform(value, { type: 'body', metatype });

  async function detailsOf(value: unknown, metatype: new () => object) {
    const error: unknown = await validate(value, metatype).catch(
      (e: unknown) => e,
    );
    expect(error).toBeInstanceOf(BadRequestException);
    return (error as BadRequestException).getResponse();
  }

  it('accepts valid input', async () => {
    await expect(validate({ rating: 5 }, RatingDto)).resolves.toEqual({
      rating: 5,
    });
  });

  it('reports the field and reason', async () => {
    expect(await detailsOf({ rating: 6 }, RatingDto)).toMatchObject({
      code: 'VALIDATION_ERROR',
      details: [{ field: 'rating', reason: expect.any(String) }],
    });
  });

  it('uses a path for nested fields', async () => {
    expect(await detailsOf({ child: { rating: 0 } }, ParentDto)).toMatchObject({
      details: [{ field: 'child.rating' }],
    });
  });

  it.each(['zero\0byte', 'half \ud800 character'])(
    'rejects text that the database cannot store',
    async (text) => {
      expect(
        await detailsOf({ child: { rating: text } }, ParentDto),
      ).toMatchObject({ details: [{ field: 'child.rating' }] });
    },
  );

  it('accepts emoji', async () => {
    // Refused only because it is not a number.
    expect(await detailsOf({ rating: '😀' }, RatingDto)).toMatchObject({
      details: expect.arrayContaining([
        { field: 'rating', reason: 'rating must be an integer number' },
      ]),
    });
  });

  it('rejects unknown fields', async () => {
    expect(
      await detailsOf({ rating: 5, userId: 'x' }, RatingDto),
    ).toMatchObject({ details: [{ field: 'userId' }] });
  });
});
