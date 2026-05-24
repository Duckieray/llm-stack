#!/usr/bin/env bash
set -euo pipefail

PLATFORM="$(bash ./scripts/detect-platform.sh)"
REQUESTED_RUNTIME="${OLLAMA_RUNTIME:-auto}"
NETWORK_NAME="${LLM_STACK_NETWORK:-llm-stack-net}"
OPENWEBUI_CONTAINER_NAME="${OPENWEBUI_CONTAINER_NAME:-open-webui-ollama}"
OPENWEBUI_PORT="${OPENWEBUI_PORT:-3000}"
OLLAMA_PORT="${OLLAMA_PORT:-11434}"
HOST_ARGS=()

choose_runtime() {
  if [[ "$REQUESTED_RUNTIME" != "auto" ]]; then
    echo "$REQUESTED_RUNTIME"
    return
  fi

  case "$PLATFORM" in
    macos-arm64)
      echo "host"
      ;;
    *)
      echo "docker"
      ;;
  esac
}

RUNTIME="$(choose_runtime)"

if [[ "$RUNTIME" == "docker" ]]; then
  OLLAMA_BASE_URL="${OPENWEBUI_OLLAMA_URL:-http://ollama:11434}"
else
  OLLAMA_BASE_URL="${OPENWEBUI_OLLAMA_URL:-http://host.docker.internal:${OLLAMA_PORT}}"

  case "$PLATFORM" in
    linux|wsl)
      HOST_ARGS+=(--add-host=host.docker.internal:host-gateway)
      ;;
  esac
fi

bash ./scripts/ensure-docker-network.sh
docker rm -f "$OPENWEBUI_CONTAINER_NAME" >/dev/null 2>&1 || true

docker run --rm \
  --name "$OPENWEBUI_CONTAINER_NAME" \
  --network "$NETWORK_NAME" \
  "${HOST_ARGS[@]}" \
  --no-healthcheck \
  -p "${OPENWEBUI_PORT}:8080" \
  -e OLLAMA_BASE_URL="$OLLAMA_BASE_URL" \
  -v openwebui_ollama_data:/app/backend/data \
  ghcr.io/open-webui/open-webui:main
