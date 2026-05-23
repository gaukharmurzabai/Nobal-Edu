#!/usr/bin/env sh
set -e
cd "$(dirname "$0")/.."
docker compose exec -T -e PYTHONPATH=/app api pytest tests/ -v --tb=short "$@"
