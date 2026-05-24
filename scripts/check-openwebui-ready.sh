#!/usr/bin/env bash
set -euo pipefail

curl -fsS "http://localhost:${OPENWEBUI_PORT:-3000}/health" >/dev/null
