import sharp from 'sharp';
import { normalizeImage } from './image.js';

const create = (width: number, height: number) =>
  sharp({ create: { width, height, channels: 3, background: 'red' } });

describe('normalizeImage', () => {
  it('removes metadata and applies the orientation', async () => {
    const input = await create(40, 20)
      .withExif({ IFD3: { GPSLatitudeRef: 'N', GPSLatitude: '10/1 46/1 0/1' } })
      .withMetadata({ orientation: 6 })
      .jpeg()
      .toBuffer();
    expect((await sharp(input).metadata()).exif).toBeDefined();

    const output = await sharp((await normalizeImage(input))!).metadata();
    expect(output.exif).toBeUndefined();
    expect(output.orientation).toBeUndefined();
    expect([output.width, output.height]).toEqual([20, 40]);
  });

  it.each(['png', 'webp'] as const)('converts %s to JPEG', async (format) => {
    const output = await normalizeImage(
      await create(10, 10).toFormat(format).toBuffer(),
    );
    expect((await sharp(output!).metadata()).format).toBe('jpeg');
  });

  it('shrinks large images', async () => {
    const output = await normalizeImage(
      await create(4000, 1000).png().toBuffer(),
    );
    const { width, height } = await sharp(output!).metadata();
    expect([width, height]).toEqual([2048, 512]);
  });

  it('rejects other content', async () => {
    expect(await normalizeImage(Buffer.from('<script>'))).toBeNull();
    expect(
      await normalizeImage(
        Buffer.from(
          '<svg xmlns="http://www.w3.org/2000/svg" width="9" height="9"/>',
        ),
      ),
    ).toBeNull();
    expect(
      await normalizeImage(await create(10, 10).gif().toBuffer()),
    ).toBeNull();
  });
});
