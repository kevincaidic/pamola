import { validateChat } from '../middleware/validateRequest.js';
import { HttpError } from '../middleware/errorHandler.js';
import { prepareImage } from '../services/imageService.js';

export function chatController(gemini, withImage = false) {
  return async (req, res) => {
    res.locals.processing = true;
    try {
      const type = withImage ? 'multipart/form-data' : 'application/json';
      if (!req.is(type)) throw new HttpError(415, 'INVALID_CONTENT_TYPE', `Send a ${withImage ? 'multipart image' : 'JSON chat'} request.`);
      const input = validateChat(req.body, withImage);
      if (withImage) input.image = await prepareImage(req.file);
      const reply = await gemini.reply(input);
      if (!res.destroyed) res.json({ reply });
    } finally {
      res.locals.processing = false;
      res.locals.releaseUsage?.();
    }
  };
}
