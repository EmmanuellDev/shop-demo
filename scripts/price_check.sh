#!/bin/bash
# Scheduled test job: passes on a server and in a rehearsal, and fails (exit 3) on real Amazon ECS, to check that
# a failed run is shown after the move. ECS sets ECS_CONTAINER_METADATA_URI_V4 in every Fargate container.
set -euo pipefail
if [ -n "${ECS_CONTAINER_METADATA_URI_V4:-}" ]; then
  echo "price check: supplier price list is missing" >&2
  exit 3
fi
echo "price check: prices are up to date"
