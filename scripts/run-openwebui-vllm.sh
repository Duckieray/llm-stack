#!/usr/bin/env bash
set -euo pipefail

PLATFORM="$(bash ./scripts/detect-platform.sh)"
REQUESTED_RUNTIME="${VLLM_RUNTIME:-auto}"
NETWORK_NAME="${LLM_STACK_NETWORK:-llm-stack-net}"
OPENWEBUI_CONTAINER_NAME="${OPENWEBUI_CONTAINER_NAME:-open-webui-vllm}"
OPENWEBUI_PORT="${OPENWEBUI_PORT:-3000}"
VLLM_PORT="${VLLM_PORT:-8000}"
HOST_ARGS=()

choose_runtime() {
  if [[ "$REQUESTED_RUNTIME" != "auto" ]]; then
    echo "$REQUESTED_RUNTIME"
    return
  fi

  case "$PLATFORM" in
    linux|wsl)
      echo "docker"
      ;;
    macos-arm64)
      echo "host"
      ;;
    *)
      echo "unsupported"
      ;;
  esac
}

RUNTIME="$(choose_runtime)"

case "$RUNTIME" in
  docker)
    OPENAI_API_BASE_URL="${OPENWEBUI_OPENAI_BASE_URL:-http://vllm:8000/v1}"
    ;;
  host)
    OPENAI_API_BASE_URL="${OPENWEBUI_OPENAI_BASE_URL:-http://host.docker.internal:${VLLM_PORT}/v1}"

    case "$PLATFORM" in
      linux|wsl)
        HOST_ARGS+=(--add-host=host.docker.internal:host-gateway)
        ;;
    esac
    ;;
  *)
    echo "Unsupported vLLM runtime for Open WebUI: $RUNTIME" >&2
    exit 1
    ;;
esac

bash ./scripts/ensure-docker-network.sh
docker rm -f "$OPENWEBUI_CONTAINER_NAME" >/dev/null 2>&1 || true

docker run --rm \
  --name "$OPENWEBUI_CONTAINER_NAME" \
  --network "$NETWORK_NAME" \
  "${HOST_ARGS[@]}" \
  --no-healthcheck \
  -p "${OPENWEBUI_PORT}:8080" \
  -e OPENAI_API_BASE_URL="$OPENAI_API_BASE_URL" \
  -e OPENAI_API_KEY="${OPENAI_API_KEY:-dummy}" \
  -e ENABLE_OLLAMA_API=false \
  -v openwebui_vllm_data:/app/backend/data \
  ghcr.io/open-webui/open-webui:main
