import { HttpError } from './errorHandler.js';

export const MAX_IMAGE_BYTES = 5 * 1024 * 1024;
const invalid = (message) => { throw new HttpError(400, 'INVALID_REQUEST', message); };
const object = (value) => value !== null && typeof value === 'object' && !Array.isArray(value);
function text(value, name, max, allowEmpty = false) {
  if (typeof value !== 'string' || value.length > max || /[\u0000-\u0008\u000b\u000c\u000e-\u001f]/.test(value)) invalid(`Invalid ${name}.`);
  if (!allowEmpty && !value.trim()) invalid(`${name} must not be empty.`);
  return value.trim();
}

export function validateChat(body, withImage = false) {
  if (!object(body)) invalid('Send a valid chat request.');
  if (Object.keys(body).some((key) => !['message', 'history', 'context'].includes(key))) invalid('Unknown chat field.');
  const message = text(body.message ?? '', 'message', 2000, withImage);
  let history = body.history ?? [];
  let context = body.context ?? {};
  if (withImage) {
    try {
      if (typeof history === 'string') history = JSON.parse(history);
      if (typeof context === 'string') context = JSON.parse(context);
    } catch { invalid('Invalid conversation history or plant context.'); }
  }
  if (!Array.isArray(history) || history.length > 12) invalid('History must contain at most 12 messages.');
  let total = 0;
  history = history.map((entry) => {
    if (!object(entry) || Object.keys(entry).some((key) => !['role', 'text'].includes(key)) ||
        !['user', 'assistant'].includes(entry.role)) invalid('Invalid conversation history.');
    const value = text(entry.text, 'history message', entry.role === 'user' ? 2000 : 10000);
    total += value.length;
    return { role: entry.role, text: value };
  });
  if (total > 20000) invalid('Conversation history is too long.');
  if (!object(context) || Object.keys(context).some((key) => !['plantName', 'scientificName', 'step'].includes(key))) invalid('Invalid plant context.');
  const safeContext = {};
  for (const [key, value] of Object.entries(context)) {
    safeContext[key] = text(value, 'plant context', key === 'step' ? 3000 : 200);
  }
  return { message, history, context: safeContext };
}
