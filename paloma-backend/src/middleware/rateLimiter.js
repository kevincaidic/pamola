import { rateLimit } from 'express-rate-limit';
import { HttpError } from './errorHandler.js';

export function createRateLimiter(config) {
  return rateLimit({
    windowMs: 60_000,
    limit: config.rateLimitMax,
    standardHeaders: 'draft-8',
    legacyHeaders: false,
    ipv6Subnet: 56,
    message: { error: { code: 'RATE_LIMITED', message: 'Too many requests. Wait a minute and try again.' } },
  });
}

// Single-process circuit breakers. Use a shared store before scaling horizontally.
export function createUsageGuard(config) {
  let day = '', count = 0, active = 0;
  return (_req, res, next) => {
    const today = new Date().toISOString().slice(0, 10);
    if (today !== day) { day = today; count = 0; }
    if (count >= config.dailyRequestLimit) return next(new HttpError(429, 'DAILY_LIMIT', 'The assistant has reached its daily limit. Please try again tomorrow.'));
    if (active >= config.maxConcurrent) return next(new HttpError(503, 'BUSY', 'The assistant is busy. Please retry shortly.'));
    count++;
    active++;
    let released = false;
    const release = () => { if (!released) { active--; released = true; } };
    res.locals.releaseUsage = release;
    res.once('finish', release);
    res.once('close', () => { if (!res.locals.processing) release(); });
    next();
  };
}
