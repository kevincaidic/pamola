export class ConfigurationError extends Error {}

export function loadConfig(env = process.env) {
  const fail = (name) => { throw new ConfigurationError(`Invalid or missing ${name}.`); };
  const integer = (name, fallback, min, max) => {
    const raw = env[name] ?? String(fallback);
    const value = Number(raw);
    if (!/^\d+$/.test(raw) || !Number.isSafeInteger(value) || value < min || value > max) fail(name);
    return value;
  };
  const apiKey = env.GEMINI_API_KEY?.trim();
  if (!apiKey || apiKey === 'YOUR_API_KEY_HERE' || /\s/.test(apiKey)) fail('GEMINI_API_KEY');
  const model = env.GEMINI_MODEL?.trim() || 'gemini-3.5-flash-lite';
  if (!/^gemini-[a-z0-9.-]+$/.test(model)) fail('GEMINI_MODEL');
  const nodeEnv = env.NODE_ENV || 'development';
  if (!['development', 'test', 'production'].includes(nodeEnv)) fail('NODE_ENV');
  const origins = (env.CORS_ORIGINS || '').split(',').map((v) => v.trim()).filter(Boolean);
  for (const origin of origins) {
    try {
      const url = new URL(origin);
      if (url.origin !== origin || !['http:', 'https:'].includes(url.protocol) ||
          (nodeEnv === 'production' && url.protocol !== 'https:')) fail('CORS_ORIGINS');
    } catch { fail('CORS_ORIGINS'); }
  }
  return Object.freeze({
    apiKey, model, origins, production: nodeEnv === 'production',
    port: integer('PORT', 3000, 1, 65535),
    timeoutMs: integer('GEMINI_TIMEOUT_MS', 25000, 1000, 30000),
    rateLimitMax: integer('RATE_LIMIT_MAX', 15, 1, 100),
    dailyRequestLimit: integer('DAILY_REQUEST_LIMIT', 200, 1, 10000),
    maxConcurrent: integer('MAX_CONCURRENT_REQUESTS', 3, 1, 10),
    trustProxyHops: integer('TRUST_PROXY_HOPS', 0, 0, 1),
  });
}
