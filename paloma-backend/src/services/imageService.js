import sharp from 'sharp';
import { HttpError } from '../middleware/errorHandler.js';
import { MAX_IMAGE_BYTES } from '../middleware/validateRequest.js';

export async function prepareImage(file) {
  if (!file) throw new HttpError(400, 'IMAGE_REQUIRED', 'Attach one plant image.');
  if (file.buffer.length > MAX_IMAGE_BYTES) throw new HttpError(413, 'IMAGE_TOO_LARGE', 'Choose an image smaller than 5 MB.');
  const formats = { 'image/jpeg': 'jpeg', 'image/png': 'png', 'image/webp': 'webp' };
  if (!formats[file.mimetype]) throw new HttpError(415, 'INVALID_IMAGE', 'Choose a JPEG, PNG, or WebP image.');
  try {
    const image = sharp(file.buffer, { limitInputPixels: 16_000_000, failOn: 'warning' });
    const info = await image.metadata();
    if (info.format !== formats[file.mimetype] || (info.pages ?? 1) > 1) throw new Error('Invalid image');
    // Decode fully, bound pixels, normalize orientation and strip metadata in memory.
    const buffer = await image.rotate().resize(1600, 1600, { fit: 'inside', withoutEnlargement: true })
      .jpeg({ quality: 85 }).toBuffer();
    return { mimeType: 'image/jpeg', data: buffer.toString('base64') };
  } catch {
    throw new HttpError(415, 'INVALID_IMAGE', 'This image is invalid, animated, or too large to decode. Choose another JPEG, PNG, or WebP photograph.');
  }
}
