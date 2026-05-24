#!/usr/bin/env bash
set -euo pipefail

PLATFORM="$(bash ./scripts/detect-platform.sh)"
REQUESTED_RUNTIME="${OLLAMA_RUNTIME:-auto}"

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

run_host() {
  local ollama_host

  if ! command -v ollama >/dev/null 2>&1; then
    echo "Ollama is required for OLLAMA_RUNTIME=host." >&2
    exit 1
  fi

  ollama_host="${OLLAMA_HOST:-0.0.0.0:${OLLAMA_PORT:-11434}}"
  export OLLAMA_HOST="$ollama_host"

  if [[ -n "${LLM_STACK_OLLAMA_HOME:-}" ]]; then
    mkdir -p "${LLM_STACK_OLLAMA_HOME}"
    export OLLAMA_MODELS="${LLM_STACK_OLLAMA_HOME}"
  fi

  exec ollama serve
}

RUNTIME="$(choose_runtime)"

case "$RUNTIME" in
  docker)
    exec bash ./scripts/run-ollama-docker.sh
    ;;
  host)
    run_host
    ;;
  *)
    echo "Invalid OLLAMA_RUNTIME: $RUNTIME" >&2
    echo "Use: auto, docker, or host" >&2
    exit 1
    ;;
esac
