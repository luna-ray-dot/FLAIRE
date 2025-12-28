# Browse API (Web Search + Extraction)

This folder implements **server-side web search + page extraction** for the Flutter AI Tutor.

## Endpoints

All endpoints are mounted under the existing Express function: `api`.

- `GET /api/browse/health`
- `GET /api/browse/search?q=...&count=5`
- `GET /api/browse/fetch?url=...&maxChars=12000`
- `POST /api/browse/answer`
  - Body: `{ "query": string, "maxSources"?: number, "maxCharsPerSource"?: number }`
  - Response: `{ answer: string, sources: [{ id, url, title?, excerpt? }] }`

## Authentication

Requests must include a Firebase ID token:

- `Authorization: Bearer <firebase_id_token>`

The Flutter client obtains the token via `FirebaseAuth.instance.currentUser.getIdToken()`.

## Required configuration

### Search provider

This implementation uses **Brave Search**.

Set one of:

- `firebase functions:config:set brave.api_key="..."`
- or `BRAVE_API_KEY` in `functions/.env`

### Answer synthesis

Answer synthesis uses the existing OpenAI config already used elsewhere:

- `firebase functions:config:set openai.api_key="..."`
- or `OPENAI_API_KEY` in `functions/.env`

## Security notes

- SSRF protections block localhost/private IP ranges and URL credentials.
- Only `http` and `https` URLs are allowed.
- Basic per-user rate limiting is enforced via Firestore (`rate_limits` collection).

## Local sanity check

A small self-test exists (no test runner):

- `node lib/browse/selftest.js`
