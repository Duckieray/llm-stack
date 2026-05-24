#!/usr/bin/env bash
set -euo pipefail

PLATFORM="$(bash ./scripts/detect-platform.sh)"

case "$PLATFORM" in
  linux|wsl)
    ;;
  *)
    echo "Docker vLLM runtime is intended for Linux/WSL2 with NVIDIA CUDA." >&2
    echo "On Apple Silicon, use: VLLM_RUNTIME=host nix run .#vllm" >&2
    exit 1
    ;;
esac

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker is required for VLLM_RUNTIME=docker." >&2
  exit 1
fi

if ! command -v nvidia-smi >/dev/null 2>&1; then
  echo "nvidia-smi was not found." >&2
  echo "Docker vLLM runtime requires NVIDIA CUDA." >&2
  exit 1
fi

if ! docker info --format '{{json .Runtimes}}' 2>/dev/null | grep -q 'nvidia'; then
  echo "Docker NVIDIA runtime was not detected." >&2
  echo "Install/configure NVIDIA Container Toolkit." >&2
  exit 1
fi

NETWORK_NAME="${LLM_STACK_NETWORK:-llm-stack-net}"
VLLM_IMAGE="${VLLM_IMAGE:-vllm/vllm-openai:latest}"
VLLM_CONTAINER_NAME="${VLLM_CONTAINER_NAME:-vllm}"
VLLM_MODEL="${VLLM_MODEL:-cyankiwi/Qwen3-4B-Instruct-2507-AWQ-4bit}"
VLLM_SERVED_MODEL_NAME="${VLLM_SERVED_MODEL_NAME:-local-vllm}"
VLLM_PORT="${VLLM_PORT:-8000}"
VLLM_GPU_MEMORY_UTILIZATION="${VLLM_GPU_MEMORY_UTILIZATION:-0.92}"
VLLM_MAX_MODEL_LEN="${VLLM_MAX_MODEL_LEN:-65536}"
VLLM_ENABLE_AUTO_TOOL_CHOICE="${VLLM_ENABLE_AUTO_TOOL_CHOICE:-1}"
VLLM_TOOL_CALL_PARSER="${VLLM_TOOL_CALL_PARSER:-hermes}"
VLLM_ENFORCE_EAGER="${VLLM_ENFORCE_EAGER:-auto}"
VLLM_HF_CACHE_DIR="${VLLM_HF_CACHE_DIR:-}"
VLLM_GENERATION_CONFIG="${VLLM_GENERATION_CONFIG:-vllm}"

EXTRA_ARGS=()
CACHE_MOUNT=(-v vllm_hf_cache:/root/.cache/huggingface)

if [[ -n "$VLLM_HF_CACHE_DIR" ]]; then
  mkdir -p "$VLLM_HF_CACHE_DIR"
  CACHE_MOUNT=(-v "$VLLM_HF_CACHE_DIR:/root/.cache/huggingface")
fi

case "$VLLM_ENFORCE_EAGER" in
  auto)
    if [[ "$PLATFORM" == "wsl" ]]; then
      EXTRA_ARGS+=(--enforce-eager)
    fi
    ;;
  1|true|TRUE|yes|YES)
    EXTRA_ARGS+=(--enforce-eager)
    ;;
  0|false|FALSE|no|NO)
    ;;
  *)
    echo "Invalid VLLM_ENFORCE_EAGER value '$VLLM_ENFORCE_EAGER'. Use: auto|true|false" >&2
    exit 1
    ;;
esac

if [[ -n "${VLLM_QUANTIZATION:-}" ]]; then
  EXTRA_ARGS+=(--quantization "$VLLM_QUANTIZATION")
fi

if [[ -n "${VLLM_DTYPE:-}" ]]; then
  EXTRA_ARGS+=(--dtype "$VLLM_DTYPE")
fi

if [[ -n "${VLLM_TENSOR_PARALLEL_SIZE:-}" ]]; then
  EXTRA_ARGS+=(--tensor-parallel-size "$VLLM_TENSOR_PARALLEL_SIZE")
fi

if [[ "$VLLM_ENABLE_AUTO_TOOL_CHOICE" == "1" ]]; then
  EXTRA_ARGS+=(--enable-auto-tool-choice --tool-call-parser "$VLLM_TOOL_CALL_PARSER")
fi

if [[ -n "$VLLM_GENERATION_CONFIG" ]]; then
  EXTRA_ARGS+=(--generation-config "$VLLM_GENERATION_CONFIG")
fi

bash ./scripts/ensure-docker-network.sh

docker rm -f "$VLLM_CONTAINER_NAME" >/dev/null 2>&1 || true

docker run --rm \
  --name "$VLLM_CONTAINER_NAME" \
  --network "$NETWORK_NAME" \
  --gpus all \
  -p "${VLLM_PORT}:8000" \
  "${CACHE_MOUNT[@]}" \
  -e HF_TOKEN="${HF_TOKEN:-${HUGGING_FACE_HUB_TOKEN:-}}" \
  -e HUGGING_FACE_HUB_TOKEN="${HUGGING_FACE_HUB_TOKEN:-}" \
  -e HF_HUB_ENABLE_HF_TRANSFER="${HF_HUB_ENABLE_HF_TRANSFER:-1}" \
  "$VLLM_IMAGE" \
  "$VLLM_MODEL" \
  --served-model-name "$VLLM_SERVED_MODEL_NAME" \
  --host 0.0.0.0 \
  --port 8000 \
  --gpu-memory-utilization "$VLLM_GPU_MEMORY_UTILIZATION" \
  --max-model-len "$VLLM_MAX_MODEL_LEN" \
  "${EXTRA_ARGS[@]}"
