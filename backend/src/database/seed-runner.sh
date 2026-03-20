#!/usr/bin/env bash
# Run the seed script against the local Docker Compose database.
# Usage: ./src/database/seed-runner.sh [--reset]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$SCRIPT_DIR/../.."

# Load .env if present
if [[ -f "$ROOT_DIR/.env" ]]; then
  export $(grep -v '^#' "$ROOT_DIR/.env" | xargs)
fi

# Defaults
export DB_HOST="${DB_HOST:-localhost}"
export DB_PORT="${DB_PORT:-5432}"
export DB_NAME="${DB_NAME:-task_manager}"
export DB_USER="${DB_USER:-postgres}"
export DB_PASSWORD="${DB_PASSWORD:-changeme}"

echo "🌱 Running seed against $DB_HOST:$DB_PORT/$DB_NAME ..."

cd "$ROOT_DIR"
npx ts-node \
  --project tsconfig.json \
  --require tsconfig-paths/register \
  src/database/seed.ts
