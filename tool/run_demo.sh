#!/usr/bin/env sh
# Start the real API and PostgreSQL, then create/reuse demo fixtures.
set -eu
cd "$(dirname "$0")/.."
./tool/fetch_backend.sh
# Keep this demo separate from other projects named finalProject.
COMPOSE_PROJECT_NAME=${COMPOSE_PROJECT_NAME:-finance-tracker-demo}
BACKEND_PORT=${BACKEND_PORT:-8081}
export COMPOSE_PROJECT_NAME BACKEND_PORT
docker compose -f compose.yaml -f compose.backend.yaml -f compose.demo.yaml up --build -d database backend
# An explicit run executes on EVERY invocation, including stopped/reused stacks.
docker compose -f compose.yaml -f compose.backend.yaml -f compose.demo.yaml run --rm --no-deps demo-seed
printf '\nAPI: http://localhost:%s\nDemo users: minh@example.test, lan@example.test, huy@example.test\n' "$BACKEND_PORT"
printf 'Default demo password: Demo12345! (or your DEMO_PASSWORD override)\n'
printf 'Android: flutter run --dart-define=API_BASE_URL=http://10.0.2.2:%s\n' "$BACKEND_PORT"
