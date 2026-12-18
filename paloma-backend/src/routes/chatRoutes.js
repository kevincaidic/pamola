import { Router } from 'express';
import multer from 'multer';
import { MAX_IMAGE_BYTES } from '../middleware/validateRequest.js';
import { HttpError } from '../middleware/errorHandler.js';
import { chatController } from '../controllers/chatController.js';

export function createChatRoutes(gemini) {
  const router = Router();
  const upload = multer({
    storage: multer.memoryStorage(),
    limits: { fileSize: MAX_IMAGE_BYTES, files: 1, fields: 3, parts: 4, fieldSize: 100_000, fieldNameSize: 50 },
    fileFilter: (_req, file, callback) => {
      if (!['image/jpeg', 'image/png', 'image/webp'].includes(file.mimetype)) {
        return callback(new HttpError(415, 'INVALID_IMAGE', 'Choose a JPEG, PNG, or WebP image.'));
      }
      callback(null, true);
    },
  });
  router.post('/', chatController(gemini));
  router.post('/image', upload.single('image'), chatController(gemini, true));
  return router;
}
