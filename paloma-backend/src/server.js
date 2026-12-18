import dotenv from 'dotenv';
import { fileURLToPath } from 'node:url';
import { loadConfig, ConfigurationError } from './config/environment.js';
import { createGeminiService } from './services/geminiService.js';
import { createApp } from './app.js';

dotenv.config({ path: fileURLToPath(new URL('../.env', import.meta.url)), quiet: true });
try {
  const config = loadConfig();
  const app = createApp({ config, gemini: createGeminiService(config) });
  const server = app.listen(config.port, '0.0.0.0', () => console.info(`PALOMA backend listening on port ${config.port}.`));
  server.requestTimeout = 45_000;
  server.headersTimeout = 10_000;
  server.on('error', () => { console.error('Unable to start backend. Check port availability.'); process.exitCode = 1; });
  for (const signal of ['SIGINT', 'SIGTERM']) {
    process.on(signal, () => {
      server.close(() => process.exit(0));
      setTimeout(() => process.exit(0), 35_000).unref();
    });
  }
} catch (error) {
  console.error(error instanceof ConfigurationError ? error.message : 'Backend startup failed. Check server configuration.');
  process.exitCode = 1;
}
