#!/bin/bash
set -euo pipefail

# Graceful shutdown: allow in-flight requests to finish before the task stops.
_term() {
    echo "Caught SIGTERM, waiting 10s before shutting down..."
    sleep 10
    kill -TERM "$child" 2>/dev/null || true
}

trap _term SIGTERM

exec uvicorn app.main:app --host 0.0.0.0 --port "${SHOP_PORT:-8001}" &
child=$!
wait "$child"
