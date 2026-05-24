#!/usr/bin/env bash
set -euo pipefail

ACCEL_MODE="${OLLAMA_ACCEL:-auto}"
GPU_ARGS=()
OLLAMA_IMAGE="${OLLAMA_IMAGE:-ollama/ollama:0.17.6}"
OLLAMA_CONTAINER_NAME="${OLLAMA_CONTAINER_NAME:-ollama}"
OLLAMA_PORT="${OLLAMA_PORT:-11434}"
OLLAMA_HOME="${LLM_STACK_OLLAMA_HOME:-$HOME/.ollama}"
NETWORK_NAME="${LLM_STACK_NETWORK:-llm-stack-net}"

has_amd_devices() {
  [[ -e /dev/kfd && -d /dev/dri ]]
}

has_nvidia_devices() {
  if [[ -e /dev/nvidiactl || -d /proc/driver/nvidia ]]; then
    return 0
  fi

  if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi -L >/dev/null 2>&1; then
    return 0
  fi

  if docker info --format '{{json .Runtimes}}' 2>/dev/null | grep -q '"nvidia"'; then
    return 0
  fi

  return 1
}

select_mode() {
  case "$ACCEL_MODE" in
    auto)
      if has_amd_devices; then
        echo "amd"
      elif has_nvidia_devices; then
        echo "nvidia"
      else
        echo "cpu"
      fi
      ;;
    amd|rocm)
      echo "amd"
      ;;
    nvidia|cpu)
      echo "$ACCEL_MODE"
      ;;
    *)
      echo "Invalid OLLAMA_ACCEL value '$ACCEL_MODE'. Use: auto|amd|rocm|nvidia|cpu" >&2
      exit 1
      ;;
  esac
}

MODE="$(select_mode)"

case "$MODE" in
  amd)
    OLLAMA_IMAGE="ollama/ollama:rocm"
    GPU_ARGS+=(--device /dev/kfd --device /dev/dri --group-add video)
    ;;
  nvidia)
    GPU_ARGS+=(--gpus all)
    ;;
  cpu)
    ;;
esac

mkdir -p "$OLLAMA_HOME"
bash ./scripts/ensure-docker-network.sh

echo "Starting Ollama with runtime='docker' mode='$MODE' image='$OLLAMA_IMAGE'"
docker rm -f "$OLLAMA_CONTAINER_NAME" >/dev/null 2>&1 || true
docker run --rm \
  --name "$OLLAMA_CONTAINER_NAME" \
  --network "$NETWORK_NAME" \
  "${GPU_ARGS[@]}" \
  -e OLLAMA_MODELS=/root/.ollama \
  -e OLLAMA_KEEP_ALIVE="${OLLAMA_KEEP_ALIVE:-30m}" \
  -p "${OLLAMA_PORT}:11434" \
  -v "${OLLAMA_HOME}:/root/.ollama" \
  "$OLLAMA_IMAGE"
