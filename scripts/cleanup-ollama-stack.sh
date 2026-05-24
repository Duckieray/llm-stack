#!/usr/bin/env bash
set -euo pipefail

docker rm -f \
  "${OLLAMA_CONTAINER_NAME:-ollama}" \
  "${OPENWEBUI_CONTAINER_NAME:-open-webui-ollama}" \
  >/dev/null 2>&1 || true
