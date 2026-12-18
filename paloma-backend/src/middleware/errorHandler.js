import multer from 'multer';

export class HttpError extends Error {
  constructor(status, code, message) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

// Never serialize or log provider errors, request bodies, headers, or stack traces.
export function errorHandler(error, _req, res, _next) {
  if (error instanceof HttpError) {
    return res.status(error.status).json({ error: { code: error.code, message: error.message } });
  }
  if (error instanceof multer.MulterError) {
    const oversized = error.code === 'LIMIT_FILE_SIZE';
    return res.status(oversized ? 413 : 400).json({ error: {
      code: oversized ? 'IMAGE_TOO_LARGE' : 'INVALID_UPLOAD',
      message: oversized ? 'Choose an image smaller than 5 MB.' : 'Send one image and valid chat fields.',
    } });
  }
  if (error.type === 'entity.too.large') {
    return res.status(413).json({ error: { code: 'REQUEST_TOO_LARGE', message: 'The request is too large.' } });
  }
  if (error.type === 'entity.parse.failed') {
    return res.status(400).json({ error: { code: 'INVALID_JSON', message: 'Send a valid JSON request.' } });
  }
  return res.status(500).json({ error: { code: 'INTERNAL_ERROR', message: 'Unable to process the request. Please retry later.' } });
}
