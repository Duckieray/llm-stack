#!/usr/bin/env bash
set -euo pipefail

MAX_RETRIES="${OPENWEBUI_CONFIG_RETRIES:-60}"
SLEEP_SECS="${OPENWEBUI_CONFIG_SLEEP_SECS:-2}"
OPENWEBUI_BACKEND="${OPENWEBUI_BACKEND:-ollama}"
OPENWEBUI_CONTAINER_NAME="${OPENWEBUI_CONTAINER_NAME:-open-webui-ollama}"
PLATFORM="$(bash ./scripts/detect-platform.sh)"
REQUESTED_RUNTIME="${OLLAMA_RUNTIME:-auto}"
OLLAMA_PORT="${OLLAMA_PORT:-11434}"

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

TARGET_OLLAMA_URL="${OPENWEBUI_OLLAMA_URL:-}"

if [[ -z "$TARGET_OLLAMA_URL" ]]; then
  if [[ "$(choose_runtime)" == "docker" ]]; then
    TARGET_OLLAMA_URL="http://ollama:11434"
  else
    TARGET_OLLAMA_URL="http://host.docker.internal:${OLLAMA_PORT}"
  fi
fi

wait_for_openwebui_container() {
  local i
  for i in $(seq 1 "$MAX_RETRIES"); do
    if docker ps --format '{{.Names}}' | grep -qx "$OPENWEBUI_CONTAINER_NAME"; then
      return 0
    fi
    sleep "$SLEEP_SECS"
  done
  return 1
}

configure_openwebui() {
  docker exec -i "$OPENWEBUI_CONTAINER_NAME" python3 - <<PY
import json
import sqlite3
import sys

db = "/app/backend/data/webui.db"
target_url = "$TARGET_OLLAMA_URL"

con = sqlite3.connect(db)
cur = con.cursor()
row = cur.execute("SELECT id, data FROM config ORDER BY id DESC LIMIT 1").fetchone()
if row is None:
    sys.exit(2)

config_id, raw = row
data = json.loads(raw)
ollama = data.setdefault("ollama", {})
changed = False

if ollama.get("enable") is not True:
    ollama["enable"] = True
    changed = True

if ollama.get("base_urls") != [target_url]:
    ollama["base_urls"] = [target_url]
    changed = True

api_configs = ollama.get("api_configs")
if not isinstance(api_configs, dict) or not api_configs:
    ollama["api_configs"] = {"0": {}}
    changed = True

if changed:
    cur.execute(
        "UPDATE config SET data = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?",
        (json.dumps(data), config_id),
    )
    con.commit()
    print("Open WebUI config updated: Ollama enabled")
else:
    print("Open WebUI config already correct")
PY
}

echo "Ensuring Open WebUI is configured to use Ollama..."

if [[ "$OPENWEBUI_BACKEND" != "ollama" ]]; then
  echo "Open WebUI database configuration is only required for Ollama."
  exit 0
fi

wait_for_openwebui_container

for i in $(seq 1 "$MAX_RETRIES"); do
  if configure_openwebui; then
    exit 0
  fi
  sleep "$SLEEP_SECS"
done

echo "Failed to configure Open WebUI after ${MAX_RETRIES} attempts" >&2
exit 1
