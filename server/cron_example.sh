#!/usr/bin/env bash
set -euo pipefail

# Example: refresh profiles/briefings daily at 02:10
# 10 2 * * * /path/to/cron_example.sh

BASE_URL="${BASE_URL:-http://localhost:8000}"
USER_ID="${USER_ID:-local-dev-user}"

curl -sS -H "X-User-ID: ${USER_ID}" "${BASE_URL}/profile" > /dev/null
curl -sS -H "X-User-ID: ${USER_ID}" "${BASE_URL}/briefing" > /dev/null
