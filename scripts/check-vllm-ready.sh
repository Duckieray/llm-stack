#!/usr/bin/env bash
set -euo pipefail

curl -fsS "http://localhost:${VLLM_PORT:-8000}/v1/models" >/dev/null
