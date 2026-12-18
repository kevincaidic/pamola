# PALOMA Gemini backend

Flutter sends requests to this Express service; only this service calls Google Gemini through `@google/genai`. The existing chat layout, photo picker, retry, navigation and other application features are reused. MobileNetV2 integration is not changed; the checked-in identification service currently identifies itself as a demo. Gemini is a conversational assistant, not a replacement classifier.

## Local setup

Use Node.js 22.12+ (Node 24 LTS recommended). From the project root in PowerShell:

```powershell
cd paloma-backend
npm ci --ignore-scripts
Copy-Item .env.example .env
```

Open `.env` locally and replace **only** `YOUR_API_KEY_HERE` with a newly generated Gemini key. Do not paste keys into chat, Dart, command-line arguments, or committed files. A key shared in a conversation or screenshot should be revoked/replaced in Google AI Studio. For the requested local connected run, the supplied key was configured exclusively in the private `.env`; replace it there when rotating it. `.env` is ignored by both backend and project ignore rules. This workspace has no Git repository, so tracked files/history could not be audited. Before the first commit, inspect `git status --ignored` and use secret scanning.

```powershell
npm start
```

Startup fails safely if the key is missing or configuration is invalid. `.env` is loaded relative to the backend directory; hosting environment variables take precedence. Logs contain startup status and fixed failure categories/numeric upstream status codes, never questions, photos, keys or raw provider errors.

`GEMINI_MODEL` defaults to `gemini-3.5-flash-lite`, a text/image model. Google currently recommends this over the deprecated 2.5 Flash for new projects; check model availability for your project and change the variable as needed. No automatic fallback to a different model is performed.

- [Google model catalog](https://aistudio.google.com/docs/models)
- [Official JavaScript SDK](https://github.com/googleapis/js-genai)
- [SDK HTTP timeout options](https://googleapis.github.io/js-genai/release_docs/interfaces/types.HttpOptions.html)

## Connect the existing Flutter interface

`PALOMA_BACKEND_URL` is a public **origin**, without `/api`, credentials or query parameters. Changing a Dart define requires restarting/rebuilding the app; hot reload does not change it. With no URL configured, the existing local demo is retained. Configured connections never silently fall back to fabricated demo answers after an error.

For Android emulator or USB-connected Android phone, forward the backend port:

```powershell
adb reverse tcp:3000 tcp:3000
flutter run --dart-define=PALOMA_BACKEND_URL=http://127.0.0.1:3000
```

If `adb` is not on PATH, use your Android SDK's `platform-tools/adb.exe`. Select the device with `-s <device-id>` for adb and `-d <device-id>` for Flutter when several devices are connected. The existing Android network policy permits localhost HTTP; use this forwarding method rather than weakening the policy for LAN addresses. Re-run forwarding after device reconnection. For iOS simulator use `http://localhost:3000` on the Mac running the backend. iOS must be verified on macOS; it has not been built here.

For production:

```powershell
flutter build apk --release --dart-define=PALOMA_BACKEND_URL=https://YOUR-SERVICE.onrender.com
```

Release/profile Flutter connections require HTTPS. Only public backend URLs are stored in the app. There is no shared backend password in the client and no direct Gemini request from Flutter.

## API contract

`GET /api/health` returns `{"status":"ok"}` without checking Gemini or exposing configuration. It is a process health check, not proof that credentials, billing or model access work.

`POST /api/chat`, `Content-Type: application/json`:

```json
{
  "message": "What is Lagundi?",
  "history": [
    {"role":"user","text":"Tell me about herbal plants."},
    {"role":"assistant","text":"Which plant would you like to discuss?"}
  ],
  "context": {"plantName":"Lagundi","scientificName":"Vitex negundo"}
}
```

Response: `{"reply":"..."}`. Message maximum: 2,000 characters. History: at most 12 messages, 20,000 total characters; individual user messages at most 2,000 and assistant messages at most 10,000. Flutter automatically retains the newest messages within these limits. Failed messages and the current submission are excluded from history. Optional context accepts `plantName`, `scientificName` and `step`.

`POST /api/chat/image` uses multipart form fields `message`, optional JSON strings `history` and `context`, and one file field `image`. An image without a caption is supported. JPEG, PNG and WebP only; maximum upload 5 MiB, maximum decoded area 16 million pixels, one nonanimated frame. The server verifies format and fully decodes, rotates, resizes and re-encodes images with metadata removed in memory. No backend file is created. Flutter's existing media service normalizes picked photos to PNG before sending and rejects normalized files larger than 5 MiB. A small compressed source photo can exceed that limit after normalization; choose a smaller photo in that case.

Only the current image is sent. Later follow-ups use text history and Gemini's earlier description. Reattach the image when another visual inspection is needed. Chat context lives while the screen is active and is cleared on New Conversation; no backend conversation database is created. Sent questions/photos are processed by Google Gemini; consider the provider's data policies before sending personal information.

Errors have the shape `{"error":{"code":"...","message":"..."}}`. Status codes include 400 validation, 403 origin rejection, 413 body/image limit, 415 invalid image/content type, 429 usage limit, 502 empty upstream response, 503 provider unavailable/busy, 504 timeout. The Flutter client maps status codes to safe, friendly messages. Raw errors/stacks never reach the client.

## Anonymous access and production limitations

The existing app has no Firebase Authentication. This implementation preserves anonymous use and does not introduce login. All chat routes share a per-IP limit (default 15/minute, IPv6 grouped by /56), a per-process daily request circuit breaker (200 attempts/day, UTC reset), and a concurrency limit (3). Body limits apply before model calls; multipart uploads have file, field and part limits. Malformed attempts count toward these budgets. The Google SDK and backend enforce a 25-second deadline with cancellation. SDK fetch retries are disabled to preserve upstream status codes; the service retries transient network/server failures once within the same total deadline. Quota/authentication errors are not retried. Each admitted chat request can therefore make up to two provider calls. Model outputs are bounded to 2,048 tokens and 10,000 returned characters.

These controls limit basic abuse; **they do not authenticate installations**. Bots can call the public mobile endpoint, omit Origin and rotate IP addresses. CORS only restricts browsers. Conversation roles are whitelisted but cannot be authenticated; history is provided as untrusted user reference data, never privileged SDK/system roles. The system prompt is server-owned; prompt-based safety is not a guarantee that every model answer is correct.

Rate/budget stores are in memory, reset on restart, and are independent per replica. A malicious user can exhaust the anonymous daily allowance. Before public production deployment, review anonymous protection with the app owner: for example server-verified short-lived app-attestation tokens (Play Integrity / App Attest), potentially Firebase App Check without adding a user login. This requires platform credentials and is not wired into this app. Combine it with a gateway/WAF, durable shared rate/quota storage, Google provider quota controls and usage alerts. Budget alerts alone do not enforce spending caps. Do not embed a static secret in Flutter as a substitute.

Keep `TRUST_PROXY_HOPS=0` for direct/local serving. Set 1 only when *all* traffic arrives through exactly one trusted proxy that overwrites forwarded headers and the service cannot be reached directly. A wrong proxy setting can allow IP/HTTPS spoofing. Validate the deployed platform's actual proxy behavior; adjust trusted proxy configuration if the topology differs. Production rejects plaintext chat requests; a trusted HTTPS terminator must supply the correct scheme. CORS origins must be exact HTTPS origins in production, comma-separated, without trailing slashes. Leave empty for native-only clients. Health remains available over HTTP for hosting probes.

## Tests

```powershell
cd paloma-backend
npm test
cd ..
flutter analyze
flutter test
```

Backend tests inject a mocked Gemini client and consume no API quota. They cover normal text, follow-ups, safe role handling, supported images, invalid/corrupt/spoofed/oversized images, input limits, CORS, security headers, rate/daily/concurrency limits, HTTPS, provider errors, timeouts and secret redaction. Flutter tests cover HTTP serialization, multipart attachments, context/history, safe errors, offline/timeouts, and existing app/attachment behavior.

Verified on November 4, 2026: 14 backend tests passed (including the official SDK calling a local mock HTTP provider), all 43 Flutter tests passed, and `flutter analyze --no-pub` reported no issues. Dependency installation/audit reported zero known vulnerabilities after upgrading sharp to 0.35.5. A source scan found no Gemini key patterns in the application/backend source. Subsequently, the connected debug app was built and launched on the Infinix X6532, port 3000 was forwarded over USB, and a real `/api/chat` request returned a Cebuano Gemini reply. No deployment was performed.

After privately configuring a replacement key, test a real response locally:

```powershell
Invoke-RestMethod http://127.0.0.1:3000/api/health
Invoke-RestMethod http://127.0.0.1:3000/api/chat -Method Post -ContentType application/json -Body '{"message":"What is Lagundi?"}'
```

In the app, ask a text question, ask a follow-up, attach a plant photograph, try English/Filipino/Cebuano, then stop the backend and verify the retry/error flow. Also smoke-test scanning, library, 3D view and narration on device. Real text connectivity was verified during the local connected run; repeat it with a replacement key after rotation. Live image and full device feature smoke tests remain to be completed.

## Render deployment preparation (not deployed)

1. Commit the project to your repository after checking ignore rules and scanning for secrets. No Git metadata is present in this workspace.
2. Review `render.yaml`; it disables automatic deploys and expects this backend at repository path `paloma-backend`. Use it as a Blueprint, or manually create a Node web service with root directory `paloma-backend`, build `npm ci --omit=dev --ignore-scripts`, start `npm start`, health check `/api/health`. Dependencies and platform-specific sharp binaries are supplied through npm packages; install scripts are not required for supported platforms.
3. Set `GEMINI_API_KEY` privately in hosting secrets. Set `NODE_ENV=production`, supported `GEMINI_MODEL`, exact `CORS_ORIGINS` (empty for native-only), and verified `TRUST_PROXY_HOPS`. Hosting supplies `PORT`; do not hardcode it. Review concurrency and quota defaults against provider limits and your budget.
4. Obtain the owner's approval before provisioning/deploying. No service has been provisioned or deployed by this change.
5. Confirm HTTPS, proxy/IP attribution and limits in hosting, then set Flutter's URL to the resulting HTTPS origin and build the app. Run a real text/image smoke test and review privacy notices and anonymous abuse protection before public release.

## Changed files

Created `paloma-backend/` with configuration, Express app/server, routes/controller, Gemini/image services, validation/security middleware, environment template, locked dependencies, tests and Render preparation. Added Flutter `lib/services/backend_chat_service.dart` and `test/backend_chat_service_test.dart`. Modified `chat_service.dart` (disposal hook), `app_state.dart` (service selection/lifecycle), `chat_screen.dart` (safe errors, attachment limit and connected greeting), `pubspec.yaml`/lock (existing HTTP package made direct), project `.gitignore` and the root README. No unrelated feature implementation is changed.
