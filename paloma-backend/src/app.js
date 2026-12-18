import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import { createChatRoutes } from './routes/chatRoutes.js';
import { createRateLimiter, createUsageGuard } from './middleware/rateLimiter.js';
import { errorHandler, HttpError } from './middleware/errorHandler.js';

export function createApp({ config, gemini }) {
  const app = express();
  app.disable('x-powered-by');
  app.set('trust proxy', config.trustProxyHops);
  app.use(helmet());
  app.use((_req, res, next) => { res.set('Cache-Control', 'no-store'); next(); });
  app.use(cors({
    origin: (origin, callback) => {
      if (!origin || config.origins.includes(origin)) return callback(null, true);
      callback(new HttpError(403, 'ORIGIN_DENIED', 'This web client is not allowed.'));
    },
    methods: ['GET', 'POST'],
    allowedHeaders: ['Content-Type'],
    credentials: false,
    maxAge: 600,
  }));
  app.get('/api/health', (_req, res) => res.json({ status: 'ok' }));
  app.use('/api/chat', (req, _res, next) => {
    if (config.production && !req.secure) return next(new HttpError(400, 'HTTPS_REQUIRED', 'Use HTTPS to contact the assistant.'));
    next();
  }, createRateLimiter(config), createUsageGuard(config), express.json({ limit: '128kb', strict: true }), createChatRoutes(gemini));
  app.use((_req, _res, next) => next(new HttpError(404, 'NOT_FOUND', 'Endpoint not found.')));
  app.use(errorHandler);
  return app;
}
