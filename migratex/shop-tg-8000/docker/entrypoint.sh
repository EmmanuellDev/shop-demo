#!/bin/sh
set -e

# Graceful shutdown: trap SIGTERM and give in-flight requests time to finish
_term() {
  echo "Caught SIGTERM, waiting for in-flight requests..."
  sleep 10
  if [ -n "$UVICORN_PID" ]; then
    kill -TERM "$UVICORN_PID" 2>/dev/null || true
    wait "$UVICORN_PID" 2>/dev/null || true
  fi
}
trap _term TERM

exec uvicorn app.main:app --host 0.0.0.0 --port "${SHOP_PORT:-8001}" &
UVICORN_PID=$!
wait "$UVICORN_PID"
