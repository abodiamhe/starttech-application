#!/usr/bin/env bash
# Usage: ./scripts/health-check.sh https://d3qye1zegm5w5q.cloudfront.net
set -euo pipefail
BASE="${1:?usage: health-check.sh <https://cloudfront-domain>}"

check() {  # $1 = path, $2 = expected status
  for i in 1 2 3 4 5; do
    code="$(curl -s -o /dev/null -w '%{http_code}' "${BASE}$1" || true)"
    [[ "$code" == "$2" ]] && { echo "OK   $1 -> $code"; return 0; }
    echo "WAIT $1 -> $code (attempt $i/5)"; sleep 5
  done
  echo "FAIL $1 (wanted $2)"; return 1
}

check /api/v1/health 200   # API through CloudFront
check /dashboard 200       # SPA fallback (S3 403/404 -> index.html)