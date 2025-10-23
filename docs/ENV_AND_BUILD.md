# Environment and Build Workflows

This document standardizes environment management and one-command runs for development, staging, and production.

## Environment sources
- Primary: dart-defines passed at runtime/build time
- Secondary (dev convenience): .env.* files loaded by flutter_dotenv and used as fallback via `EnvironmentConfig`

Required keys (non-exhaustive):
- FIREBASE_PROJECT_ID, FIREBASE_API_KEY, FIREBASE_AUTH_DOMAIN, FIREBASE_STORAGE_BUCKET
- OPENAI_API_KEY, ENCRYPTION_KEY (32 chars), JWT_SECRET
- API_BASE_URL, WEBSOCKET_URL

## Files
- .env.development: developer local defaults
- .env.staging: staging defaults
- .env.production: production defaults

Never commit real secrets. Commit templates only.

## One-command run scripts (zsh)
Use scripts to convert an .env.* file to --dart-define flags and run flutter.

- scripts/run_dev.sh: uses .env.development
- scripts/run_staging.sh: uses .env.staging
- scripts/run_prod.sh: uses .env.production

If you prefer a different device or target, pass additional args after the environment file.

## Firebase options
Regenerate `lib/firebase_options.dart` for all target platforms with FlutterFire CLI.

## Quality gates
- No hardcoded secrets or URLs in code
- Switch environment without rebuild (dev only) via dotenv read + provider reload
- CI injects dart-defines for staging/prod
