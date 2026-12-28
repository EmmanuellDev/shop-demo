#!/bin/bash
# Scheduled job that always fails (exit 3), to check that a failed run is shown.
echo "price check: supplier price list is missing" >&2
exit 3
