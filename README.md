# llm-stack

Local LLM stack using:
- Ollama
- vLLM
- Open WebUI
- Nix Flakes
- process-compose

Note: the stack is tested against the `process-compose` version provided by this flake. Older or distro-packaged versions may differ in supported config keys.

## Quick start

From this repository:

```bash
nix run
```

Run the Ollama stack explicitly:

```bash
nix run .#ollama
```

Run the vLLM stack explicitly:

```bash
nix run .#vllm
```

`nix run` remains equivalent to `nix run .#ollama`.

## Backends and runtimes

This repo separates backend choice from runtime choice:

- Backend: `ollama` or `vllm`
- Runtime: `auto`, `docker`, or `host`

Default runtime selection is platform-aware:

- `nix run .#ollama`
  - Linux and WSL2: `OLLAMA_RUNTIME=docker`
  - macOS Apple Silicon: `OLLAMA_RUNTIME=host`
- `nix run .#vllm`
  - Linux and WSL2: `VLLM_RUNTIME=docker`
  - macOS Apple Silicon: `VLLM_RUNTIME=host`

Examples:

```bash
OLLAMA_RUNTIME=host nix run .#ollama
VLLM_RUNTIME=docker nix run .#vllm
VLLM_RUNTIME=host nix run .#vllm
```

## Platform support

| Platform | Ollama backend | vLLM backend | Recommended vLLM runtime |
|---|---:|---:|---|
| Linux + NVIDIA | ✅ | ✅ | Docker CUDA |
| Windows WSL2 + NVIDIA | ✅ | ✅ | Docker CUDA inside WSL2 |
| macOS Apple Silicon | ✅ | ✅ | Host/native vLLM |
| Linux AMD | ✅ | ⚠️ | Advanced/manual |
| Linux CPU-only | ✅ | ⚠️ | Host/manual; Ollama recommended |
| Native Windows | ✅ | ⚠️ | WSL2 recommended for vLLM |

## Ports and defaults

- Open WebUI: `${OPENWEBUI_PORT:-3000}`
- Ollama: `${OLLAMA_PORT:-11434}`
- vLLM: `${VLLM_PORT:-8000}`
- Docker network: `${LLM_STACK_NETWORK:-llm-stack-net}`

Default vLLM model:

```text
cyankiwi/Qwen3-4B-Instruct-2507-AWQ-4bit
```

Default vLLM max context length:

```text
65536
```

Default vLLM GPU memory utilization:

```text
0.92
```

Default vLLM served model name:

```text
local-vllm
```

Ollama and vLLM model names are intentionally separate. This repo does not try to reuse Ollama-downloaded models for vLLM.

## Ollama notes

The existing Ollama Docker GPU auto-detection is preserved:

- AMD/ROCm when `/dev/kfd` and `/dev/dri` exist
- NVIDIA when NVIDIA devices, `nvidia-smi`, or Docker `nvidia` runtime are detected
- CPU fallback otherwise

You can still force Docker acceleration mode:

```bash
OLLAMA_ACCEL=amd nix run .#ollama
OLLAMA_ACCEL=nvidia nix run .#ollama
OLLAMA_ACCEL=cpu nix run .#ollama
```

Ollama startup still auto-pulls the models listed in `scripts/ensure-models.sh`.

## vLLM notes

Linux and WSL2 use Docker vLLM by default and require:

- Docker
- NVIDIA GPU
- NVIDIA Container Toolkit

The first vLLM startup may take a while because the model is downloaded into the Docker volume `vllm_hf_cache`. If you have a Hugging Face token, set `HF_TOKEN` or `HUGGING_FACE_HUB_TOKEN` to avoid lower anonymous rate limits.

To use a host-backed Hugging Face cache instead of the default Docker volume, set `VLLM_HF_CACHE_DIR` when starting the stack.

On WSL, prefer a Linux-native path instead of a Windows-mounted path under `/mnt/...`, because checkpoint loading from 9P-mounted Windows filesystems is much slower.

Recommended on WSL:

```bash
VLLM_HF_CACHE_DIR=$HOME/.cache/huggingface nix run .#vllm
```

Avoid on WSL for large vLLM checkpoints:

```bash
VLLM_HF_CACHE_DIR=/mnt/e/.cache/huggingface nix run .#vllm
```

On WSL, the Docker vLLM path defaults to eager mode to avoid long or fragile startup behavior from the compiled path. Override with `VLLM_ENFORCE_EAGER=false` if you want to try the compiled mode.

macOS Apple Silicon uses host vLLM by default. The repo intentionally does not pin a specific Apple Silicon installation workflow. If `python3 -m pip install vllm` is not the right path for your setup, install vLLM using the current recommended macOS method and retry.

Native Windows is not a first-pass vLLM target. Prefer WSL2.

### Hermes Agent compatibility

The vLLM startup scripts in this repo now enable tool calling by default so Hermes Agent can use the server without extra flags:

- `--enable-auto-tool-choice`
- `--tool-call-parser hermes`

Defaults:

```bash
VLLM_ENABLE_AUTO_TOOL_CHOICE=1
VLLM_TOOL_CALL_PARSER=hermes
VLLM_SERVED_MODEL_NAME=local-vllm
```

For the default Docker vLLM model `cyankiwi/Qwen3-4B-Instruct-2507-AWQ-4bit`, point Hermes at:

```text
http://localhost:8000/v1
```

and use model name:

```text
local-vllm
```

## Prerequisites

- Nix with flakes enabled
- Docker running locally for Open WebUI and Docker runtimes
- Optional host installs depending on platform:
  - `ollama` for `OLLAMA_RUNTIME=host`
  - Python 3 + `vllm` for `VLLM_RUNTIME=host`

## Useful commands

Run from the current directory:

```bash
nix run .#
```

Enter a dev shell:

```bash
nix develop
```

Stop the stack with `Ctrl+C` in the running terminal.

The flake launcher also performs explicit Docker cleanup on exit so interrupted `nix run` sessions do not leave the stack containers running.
