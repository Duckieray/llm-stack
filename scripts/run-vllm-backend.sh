#!/usr/bin/env bash
set -euo pipefail

PLATFORM="$(bash ./scripts/detect-platform.sh)"
REQUESTED_RUNTIME="${VLLM_RUNTIME:-auto}"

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
    exec bash ./scripts/run-vllm-docker.sh
    ;;
  host)
    exec bash ./scripts/run-vllm-host.sh
    ;;
  unsupported)
    echo "vLLM is not configured for platform: $PLATFORM" >&2
    echo "Use Linux/WSL2 + NVIDIA Docker, or macOS Apple Silicon with host vLLM." >&2
    exit 1
    ;;
  *)
    echo "Invalid VLLM_RUNTIME: $RUNTIME" >&2
    echo "Use: auto, docker, or host" >&2
    exit 1
    ;;
esac
