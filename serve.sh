#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
PORT="${1:-8080}"
echo "Serving fakrsearx on http://0.0.0.0:${PORT}/ (LAN/public-on-local-network)"
echo "Local:   http://127.0.0.1:${PORT}/index.html"
echo "S3-style path when uploaded: https://s3.amazonaws.com/<bucket>/index.html"
exec python3 -m http.server "${PORT}" --bind 0.0.0.0
