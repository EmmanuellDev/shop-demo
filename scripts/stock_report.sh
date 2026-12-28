#!/bin/bash
# Scheduled job that passes: prints how many products the shop has.
set -euo pipefail
cd "$(dirname "$0")/.."
PYTHON=.venv/bin/python
[ -x "$PYTHON" ] || PYTHON=python3
"$PYTHON" -c 'from app.main import PRODUCTS; print(f"stock report: {len(PRODUCTS)} products")'
