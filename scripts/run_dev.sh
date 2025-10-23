#!/usr/bin/env zsh
set -euo pipefail

ENV_FILE=".env.development"
if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing $ENV_FILE" >&2
  exit 1
fi

# Export vars for local tools and pass as dart-defines
DART_DEFINES=()
while IFS='=' read -r key value; do
  [[ -z "$key" || "$key" == \#* ]] && continue
  export "$key"="$value"
  DART_DEFINES+=(--dart-define "${key}=${value}")
done < "$ENV_FILE"

flutter run ${DART_DEFINES[@]} "$@"
