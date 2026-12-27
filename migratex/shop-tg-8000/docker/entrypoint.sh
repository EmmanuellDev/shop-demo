#!/bin/bash
set -euo pipefail
exec uvicorn app.main:app --host 0.0.0.0 --port "${SHOP_PORT:-8000}"
