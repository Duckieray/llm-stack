#!/usr/bin/env bash
set -euo pipefail

os="$(uname -s)"
arch="$(uname -m)"

is_wsl() {
  grep -qi microsoft /proc/version 2>/dev/null
}

case "$os" in
  Linux)
    if is_wsl; then
      echo "wsl"
    else
      echo "linux"
    fi
    ;;
  Darwin)
    if [[ "$arch" == "arm64" ]]; then
      echo "macos-arm64"
    else
      echo "macos"
    fi
    ;;
  MINGW*|MSYS*|CYGWIN*)
    echo "windows-native"
    ;;
  *)
    echo "unknown"
    ;;
esac
