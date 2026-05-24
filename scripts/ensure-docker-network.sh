#!/usr/bin/env bash
set -euo pipefail

NETWORK_NAME="${LLM_STACK_NETWORK:-llm-stack-net}"

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker is required." >&2
  exit 1
fi

if ! docker network inspect "$NETWORK_NAME" >/dev/null 2>&1; then
  docker network create "$NETWORK_NAME" >/dev/null
fi
