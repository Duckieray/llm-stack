{
  description = "Local LLM stack with selectable Ollama and vLLM backends";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.05";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { nixpkgs, flake-utils, ... }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };

        runtimeInputs = with pkgs; [
          bash
          coreutils
          curl
          docker
          gnugrep
          jq
          process-compose
        ];

        mkStackApp = name: composeFile: cleanupScript: pkgs.writeShellApplication {
          inherit name;
          runtimeInputs = runtimeInputs;
          text = ''
            set -euo pipefail
            pc_pid=""

            cleanup() {
              local exit_code
              exit_code=$?

              if [[ -n "$pc_pid" ]] && kill -0 "$pc_pid" >/dev/null 2>&1; then
                kill "$pc_pid" >/dev/null 2>&1 || true
                wait "$pc_pid" >/dev/null 2>&1 || true
              fi

              bash "${cleanupScript}"
              exit "$exit_code"
            }

            trap cleanup EXIT INT TERM

            echo "=== Starting ${name} stack ==="
            process-compose -f "${composeFile}" up -t=false --no-server &
            pc_pid=$!
            wait "$pc_pid"
          '';
        };

        ollamaStack = mkStackApp "llm-stack-ollama" "./process-compose.ollama.yaml" "./scripts/cleanup-ollama-stack.sh";
        vllmStack = mkStackApp "llm-stack-vllm" "./process-compose.vllm.yaml" "./scripts/cleanup-vllm-stack.sh";
      in
      {
        apps.default = {
          type = "app";
          program = "${ollamaStack}/bin/llm-stack-ollama";
        };

        apps.ollama = {
          type = "app";
          program = "${ollamaStack}/bin/llm-stack-ollama";
        };

        apps.vllm = {
          type = "app";
          program = "${vllmStack}/bin/llm-stack-vllm";
        };

        packages.default = ollamaStack;
        packages.ollama = ollamaStack;
        packages.vllm = vllmStack;

        devShells.default = pkgs.mkShell {
          buildInputs = runtimeInputs;
        };
      }
    );
}
