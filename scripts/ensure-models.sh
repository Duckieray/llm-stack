#!/usr/bin/env bash
set -euo pipefail

PLATFORM="$(bash ./scripts/detect-platform.sh)"
REQUESTED_RUNTIME="${OLLAMA_RUNTIME:-auto}"
OLLAMA_CONTAINER_NAME="${OLLAMA_CONTAINER_NAME:-ollama}"

MODELS=(
  "llama3.1:8b"
  "qwen3-coder:30b"
  "hermes3"
  "JollyLlama/GLM-Z1-32B-0414-Q4_K_M"
  "MichelRosselli/GLM-4.5-Air:IQ1_M"
  "magistral:24b-small-2506-q4_K_M"
  "brnpistone/Qwen3-4B-AgentCoder-q6-k"
  "deepseek-r1:8b"
  "qwen2.5-coder:7b"
  "qwen3.5:4b"
  "rnj-1:8b"
)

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

for model in "${MODELS[@]}"; do
  if [[ "$RUNTIME" == "host" ]]; then
    ollama pull "$model" || true
  else
    docker exec "$OLLAMA_CONTAINER_NAME" ollama pull "$model" || true
  fi
done
