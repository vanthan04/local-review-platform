import sharp from 'sharp';

const MAX_SIDE = 2048;
const MAX_PIXELS = 40_000_000;

/**
 * Decodes an uploaded image and writes a new JPEG. This proves that the file is
 * an image, limits its size, and drops metadata such as the GPS position.
 * Returns null when the file is not a supported image.
 */
export async function normalizeImage(input: Buffer): Promise<Buffer | null> {
  try {
    const image = sharp(input, { limitInputPixels: MAX_PIXELS });
    const { format } = await image.metadata();
    if (!['jpeg', 'png', 'webp'].includes(format ?? '')) return null;
    return await image
      .rotate() // Applies the EXIF orientation before it is dropped.
      .resize(MAX_SIDE, MAX_SIDE, { fit: 'inside', withoutEnlargement: true })
      .flatten({ background: '#ffffff' })
      .jpeg({ quality: 82 })
      .toBuffer();
  } catch {
    return null;
  }
}
