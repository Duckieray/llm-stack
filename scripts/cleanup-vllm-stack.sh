#!/usr/bin/env bash
set -euo pipefail

docker rm -f \
  "${VLLM_CONTAINER_NAME:-vllm}" \
  "${OPENWEBUI_CONTAINER_NAME:-open-webui-vllm}" \
  >/dev/null 2>&1 || true
