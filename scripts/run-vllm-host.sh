#!/usr/bin/env bash
set -euo pipefail

VLLM_MODEL="${VLLM_MODEL:-cyankiwi/Qwen3-4B-Instruct-2507-AWQ-4bit}"
VLLM_SERVED_MODEL_NAME="${VLLM_SERVED_MODEL_NAME:-local-vllm}"
VLLM_PORT="${VLLM_PORT:-8000}"
VLLM_HOST="${VLLM_HOST:-0.0.0.0}"
VLLM_ENABLE_AUTO_TOOL_CHOICE="${VLLM_ENABLE_AUTO_TOOL_CHOICE:-1}"
VLLM_TOOL_CALL_PARSER="${VLLM_TOOL_CALL_PARSER:-hermes}"
VLLM_GENERATION_CONFIG="${VLLM_GENERATION_CONFIG:-vllm}"

EXTRA_ARGS=()

if [[ "$VLLM_ENABLE_AUTO_TOOL_CHOICE" == "1" ]]; then
  EXTRA_ARGS+=(--enable-auto-tool-choice --tool-call-parser "$VLLM_TOOL_CALL_PARSER")
fi

if [[ -n "$VLLM_GENERATION_CONFIG" ]]; then
  EXTRA_ARGS+=(--generation-config "$VLLM_GENERATION_CONFIG")
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "python3 is required for VLLM_RUNTIME=host." >&2
  exit 1
fi

if ! python3 -c "import vllm" >/dev/null 2>&1; then
  echo "Host vLLM Python package was not found." >&2
  echo >&2
  echo "Install vLLM for your platform, then retry:" >&2
  echo "  python3 -m pip install vllm" >&2
  echo >&2
  echo "On Apple Silicon, use the currently recommended vLLM/macOS installation path." >&2
  exit 1
fi

exec python3 -m vllm.entrypoints.openai.api_server \
  --model "$VLLM_MODEL" \
  --served-model-name "$VLLM_SERVED_MODEL_NAME" \
  --host "$VLLM_HOST" \
  --port "$VLLM_PORT" \
  "${EXTRA_ARGS[@]}"
