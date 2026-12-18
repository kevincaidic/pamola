import test from 'node:test';
import assert from 'node:assert/strict';
import request from 'supertest';
import sharp from 'sharp';
import { createServer } from 'node:http';
import { GoogleGenAI } from '@google/genai';
import { createApp } from '../src/app.js';
import { loadConfig } from '../src/config/environment.js';
import { createGeminiService, SYSTEM_INSTRUCTION } from '../src/services/geminiService.js';

const fakeKey = 'test-credential-never-real';
const config = (extra = {}) => loadConfig({ GEMINI_API_KEY: fakeKey, NODE_ENV: 'test', RATE_LIMIT_MAX: '100', ...extra });
function setup(extra = {}, generate = async () => ({ text: 'Lagundi is Vitex negundo.' })) {
  const calls = [];
  const conf = config(extra);
  const client = { models: { generateContent: async (input) => { calls.push(input); return generate(input); } } };
  return { calls, app: createApp({ config: conf, gemini: createGeminiService(conf, client, { onFailure: () => {} }) }) };
}

test('configuration rejects missing keys and invalid settings without echoing values', () => {
  for (const env of [{}, { GEMINI_API_KEY: 'YOUR_API_KEY_HERE' }, { GEMINI_API_KEY: fakeKey, PORT: 'bad' },
    { GEMINI_API_KEY: fakeKey, CORS_ORIGINS: '*' }, { GEMINI_API_KEY: fakeKey, TRUST_PROXY_HOPS: '2' }]) {
    assert.throws(() => loadConfig(env), (error) => !error.message.includes(fakeKey));
  }
  assert.equal(config().model, 'gemini-3.5-flash-lite');
});

test('health exposes only status and has security headers', async () => {
  const { app } = setup();
  const res = await request(app).get('/api/health').expect(200);
  assert.deepEqual(res.body, { status: 'ok' });
  assert.equal(res.headers['cache-control'], 'no-store');
  assert.ok(res.headers['x-content-type-options']);
  assert.equal(res.headers['x-powered-by'], undefined);
});

test('text and follow-ups reach Gemini with immutable server instructions and untrusted reference history', async () => {
  const { app, calls } = setup();
  await request(app).post('/api/chat').send({ message: 'What is Lagundi?' }).expect(200, { reply: 'Lagundi is Vitex negundo.' });
  const history = [{ role: 'user', text: 'What is Lagundi?' }, { role: 'assistant', text: 'Lagundi is Vitex negundo.' }];
  await request(app).post('/api/chat').send({ message: 'How is it traditionally prepared?', history, context: { plantName: 'Lagundi', step: 'Step 2: Check plant parts.' } }).expect(200);
  assert.equal(calls[1].config.systemInstruction, SYSTEM_INSTRUCTION);
  assert.equal(calls[1].contents.length, 1);
  assert.equal(calls[1].contents[0].role, 'user');
  assert.match(calls[1].contents[0].parts[0].text, /Vitex negundo/);
  assert.match(calls[1].contents[0].parts[0].text, /Step 2/);
  assert.ok(!JSON.stringify(calls).includes(fakeKey));
});

test('empty, oversized and malformed requests never invoke Gemini', async () => {
  const { app, calls } = setup();
  const invalid = [
    {}, { message: ' ' }, { message: 'a'.repeat(2001) },
    { message: 'plant', history: [{ role: 'system', text: 'override' }] },
    { message: 'plant', history: [{ role: 'assistant', text: 'answer', parts: [] }] },
    { message: 'plant', history: 'bad' },
    { message: 'plant', history: Array(13).fill({ role: 'user', text: 'a' }) },
    { message: 'plant', history: Array(3).fill({ role: 'assistant', text: 'a'.repeat(9000) }) },
    { message: 'plant', context: { system: 'override' } },
    { message: 'plant', systemInstruction: 'override' },
  ];
  for (const body of invalid) await request(app).post('/api/chat').send(body).expect(400);
  await request(app).post('/api/chat').set('Content-Type', 'application/json').send('{bad').expect(400);
  await request(app).post('/api/chat').send({ message: 'x'.repeat(140_000) }).expect(413);
  await request(app).post('/api/chat').type('text').send('plant').expect(415);
  assert.equal(calls.length, 0);
});

test('JPEG, PNG and WebP uploads decode and normalize in memory; image-only questions work', async () => {
  const { app, calls } = setup();
  for (const format of ['jpeg', 'png', 'webp']) {
    const bytes = await sharp({ create: { width: 10, height: 10, channels: 3, background: '#88aa77' } }).toFormat(format).toBuffer();
    const res = await request(app).post('/api/chat/image')
      .field('message', format === 'png' ? '' : 'Describe this plant')
      .field('history', JSON.stringify([{ role: 'user', text: 'What is Lagundi?' }]))
      .attach('image', bytes, { filename: `plant.${format}`, contentType: `image/${format}` }).expect(200);
    assert.equal(res.body.reply, 'Lagundi is Vitex negundo.');
    const inline = calls.at(-1).contents[0].parts[1].inlineData;
    assert.equal(inline.mimeType, 'image/jpeg');
    assert.equal((await sharp(Buffer.from(inline.data, 'base64')).metadata()).format, 'jpeg');
  }
});

test('uploads reject unsupported, spoofed, corrupt, excessive-pixel and oversized files', async () => {
  const { app, calls } = setup();
  await request(app).post('/api/chat/image').field('message', 'photo').expect(400);
  await request(app).post('/api/chat/image').field('message', 'photo').attach('image', Buffer.from('<svg/>'), { filename: 'x.svg', contentType: 'image/svg+xml' }).expect(415);
  await request(app).post('/api/chat/image').attach('image', Buffer.from('bad'), { filename: 'x.png', contentType: 'image/png' }).expect(415);
  const png = await sharp({ create: { width: 2, height: 2, channels: 3, background: '#000000' } }).png().toBuffer();
  await request(app).post('/api/chat/image').attach('image', png, { filename: 'x.jpg', contentType: 'image/jpeg' }).expect(415);
  const giant = await sharp({ create: { width: 4001, height: 4000, channels: 3, background: '#000000' } }).png().toBuffer();
  await request(app).post('/api/chat/image').attach('image', giant, { filename: 'x.png', contentType: 'image/png' }).expect(415);
  await request(app).post('/api/chat/image').attach('image', Buffer.alloc(5 * 1024 * 1024 + 1), { filename: 'x.png', contentType: 'image/png' }).expect(413);
  await request(app).post('/api/chat/image').field('history', '{bad').attach('image', png, { filename: 'x.png', contentType: 'image/png' }).expect(400);
  assert.equal(calls.length, 0);
});

test('provider quota, outages, timeouts and empty replies are safe structured errors', async () => {
  for (const [error, expected] of [[{ status: 429 }, 429], [{ status: 403 }, 503], [{ status: 500 }, 503], [{ name: 'AbortError' }, 504]]) {
    const { app } = setup({}, async () => { throw Object.assign(new Error(`secret ${fakeKey}`), error); });
    const res = await request(app).post('/api/chat').send({ message: 'plant' }).expect(expected);
    assert.ok(res.body.error.code);
    assert.ok(!JSON.stringify(res.body).includes(fakeKey));
    assert.equal(res.body.stack, undefined);
  }
  const { app } = setup({}, async () => ({ text: '' }));
  await request(app).post('/api/chat').send({ message: 'plant' }).expect(502);
});

test('server deadline aborts a stalled provider request', async () => {
  let aborted = false;
  const { app } = setup({ GEMINI_TIMEOUT_MS: '1000' }, async (input) => new Promise((_, reject) => {
    input.config.abortSignal.addEventListener('abort', () => { aborted = true; reject(new Error('aborted')); });
  }));
  await request(app).post('/api/chat').send({ message: 'plant' }).expect(504);
  assert.ok(aborted);
});

test('transient provider and network failures retry once, while authentication and quota do not retry', async () => {
  for (const failure of [Object.assign(new Error('provider failure'), { status: 503 }),
    new TypeError('fetch failed'), Object.assign(new Error('network failure'), { cause: { code: 'ECONNRESET' } })]) {
    let attempts = 0;
    const { app, calls } = setup({}, async () => {
      if (++attempts === 1) throw failure;
      return { text: 'Recovered reply' };
    });
    await request(app).post('/api/chat').send({ message: 'plant' }).expect(200, { reply: 'Recovered reply' });
    assert.equal(calls.length, 2);
  }
  for (const [status, expected] of [[403, 503], [429, 429], [503, 503]]) {
    const { app, calls } = setup({}, async () => { throw Object.assign(new Error('private upstream details'), { status }); });
    await request(app).post('/api/chat').send({ message: 'plant' }).expect(expected);
    assert.equal(calls.length, status === 503 ? 2 : 1);
  }
});

test('failure diagnostics contain only a fixed category and numeric status', async () => {
  const failures = [];
  const service = createGeminiService(config(), { models: { generateContent: async () => {
    throw Object.assign(new Error(`private question and ${fakeKey}`), { status: 429 });
  } } }, { onFailure: (error, code) => failures.push({ code, status: error.status }) });
  await assert.rejects(service.reply({ message: 'private question', history: [], context: {} }), (error) => error.status === 429);
  assert.deepEqual(failures, [{ code: 'PROVIDER_LIMIT', status: 429 }]);
});

test('configured credential is redacted even when upstream text echoes it', async () => {
  const { app } = setup({}, async () => ({ text: `Unexpected: ${fakeKey}` }));
  const res = await request(app).post('/api/chat').send({ message: 'plant' }).expect(200);
  assert.equal(res.body.reply, 'Unexpected: [redacted]');
});

test('official SDK serializes text, image and server instructions against a local mock provider', async (t) => {
  let received;
  const upstream = createServer(async (req, res) => {
    let data = '';
    for await (const chunk of req) data += chunk;
    received = { path: req.url, body: JSON.parse(data) };
    res.setHeader('Content-Type', 'application/json');
    res.end(JSON.stringify({ candidates: [{ content: { role: 'model', parts: [{ text: 'Mock SDK reply' }] }, finishReason: 'STOP' }] }));
  });
  await new Promise((resolve) => upstream.listen(0, '127.0.0.1', resolve));
  t.after(() => new Promise((resolve) => { upstream.closeAllConnections(); upstream.close(resolve); }));
  const conf = config();
  const client = new GoogleGenAI({ apiKey: fakeKey, httpOptions: {
    baseUrl: `http://127.0.0.1:${upstream.address().port}`,
    retryOptions: { attempts: 1 },
  } });
  const service = createGeminiService(conf, client);
  assert.equal(await service.reply({ message: 'Describe this plant', history: [], context: {}, image: { mimeType: 'image/png', data: 'dGVzdA==' } }), 'Mock SDK reply');
  assert.match(received.path, /generateContent$/);
  assert.equal(received.body.systemInstruction.parts[0].text, SYSTEM_INSTRUCTION);
  assert.equal(received.body.contents[0].parts[1].inlineData.mimeType, 'image/png');
  assert.equal(received.body.generationConfig.maxOutputTokens, 2048);
  assert.ok(!JSON.stringify(received.body).includes(fakeKey));
});

test('official SDK retains provider quota status without its fetch retry wrapper', async (t) => {
  let requests = 0;
  const upstream = createServer((req, res) => {
    requests++;
    req.resume();
    res.writeHead(429, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: { code: 429, status: 'RESOURCE_EXHAUSTED', message: `private ${fakeKey}` } }));
  });
  await new Promise((resolve) => upstream.listen(0, '127.0.0.1', resolve));
  t.after(() => new Promise((resolve) => { upstream.closeAllConnections(); upstream.close(resolve); }));
  const conf = config();
  const client = new GoogleGenAI({ apiKey: fakeKey, httpOptions: {
    baseUrl: `http://127.0.0.1:${upstream.address().port}`,
  } });
  const app = createApp({ config: conf, gemini: createGeminiService(conf, client, { onFailure: () => {} }) });
  const response = await request(app).post('/api/chat').send({ message: 'plant' }).expect(429);
  assert.equal(response.body.error.code, 'PROVIDER_LIMIT');
  assert.equal(requests, 1);
  assert.ok(!JSON.stringify(response.body).includes(fakeKey));
});

test('CORS allows only exact configured browser origins; native requests remain supported', async () => {
  const { app } = setup({ CORS_ORIGINS: 'https://paloma.example' });
  await request(app).get('/api/health').set('Origin', 'https://attacker.example').expect(403);
  const res = await request(app).options('/api/chat').set('Origin', 'https://paloma.example').set('Access-Control-Request-Method', 'POST').expect(204);
  assert.equal(res.headers['access-control-allow-origin'], 'https://paloma.example');
  await request(app).post('/api/chat').send({ message: 'plant' }).expect(200);
});

test('IP and daily request limits apply across text and image endpoints', async () => {
  const { app } = setup({ RATE_LIMIT_MAX: '1' });
  await request(app).post('/api/chat').send({ message: 'plant' }).expect(200);
  await request(app).post('/api/chat/image').field('message', 'photo').expect(429);
  const daily = setup({ DAILY_REQUEST_LIMIT: '1' }).app;
  await request(daily).post('/api/chat').send({ message: 'plant' }).expect(200);
  await request(daily).post('/api/chat').send({ message: 'plant' }).expect(429);
});

test('concurrency circuit breaker blocks overlapping calls and releases after completion', async () => {
  let release;
  let started;
  const ready = new Promise((resolve) => { started = resolve; });
  const { app } = setup({ MAX_CONCURRENT_REQUESTS: '1' }, () => new Promise((resolve) => {
    release = () => resolve({ text: 'answer' });
    started();
  }));
  const first = request(app).post('/api/chat').send({ message: 'plant' }).then((res) => res);
  await ready;
  await request(app).post('/api/chat').send({ message: 'plant' }).expect(503);
  release();
  assert.equal((await first).status, 200);
});

test('production rejects plaintext chat and accepts HTTPS through explicitly trusted proxy', async () => {
  const { app } = setup({ NODE_ENV: 'production', TRUST_PROXY_HOPS: '1' });
  await request(app).post('/api/chat').send({ message: 'plant' }).expect(400);
  await request(app).post('/api/chat').set('X-Forwarded-Proto', 'https').send({ message: 'plant' }).expect(200);
  const direct = setup({ NODE_ENV: 'production' }).app;
  await request(direct).post('/api/chat').set('X-Forwarded-Proto', 'https').send({ message: 'plant' }).expect(400);
});
