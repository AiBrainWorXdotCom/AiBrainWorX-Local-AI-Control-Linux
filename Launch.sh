#!/usr/bin/env bash
set -euo pipefail

# AiBrainWorX Model Launcher — Linux Workstation Launcher (v0.5.0-alpha.1)
# Defaults to the loopback Fullscreen Dockable Web UI Workstation (http://127.0.0.1:8085).
# Pass --legacy to start the classic plugin-host workspace (app/linux_app.py on 127.0.0.1:8765).

APP_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_PATH="$APP_ROOT/config.local.json"
WEB_PORT=""
NO_BROWSER=0
ACTION="webui"
LEGACY=0
LEGACY_ARGS=()

usage() {
  cat <<'EOF'
AiBrainWorX Model Launcher — Linux Launcher (v0.5.0-alpha.1)

Usage: bash Launch.sh [options]
  --port PORT       Override Web UI loopback port (default: 8085 or config WebPort)
  --config FILE     Path to private config.local.json
  --no-browser      Do not open xdg-open automatically (great for SSH / headless)
  --headless        Alias for --no-browser
  --action NAME     webui (default) | status | start | stop | diagnose
  --legacy          Launch the classic Linux workspace (app/linux_app.py on port 8765)
  -h, --help        Show this help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --legacy) LEGACY=1; shift ;;
    --port) WEB_PORT="$2"; LEGACY_ARGS+=("$1" "$2"); shift 2 ;;
    --config) CONFIG_PATH="$2"; shift 2 ;;
    --no-browser|--headless) NO_BROWSER=1; LEGACY_ARGS+=("--no-browser"); shift ;;
    --action) ACTION="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) LEGACY_ARGS+=("$1"); shift ;;
  esac
done

PYTHON_BIN="$(command -v python3 || command -v python || true)"
if [[ -z "$PYTHON_BIN" ]]; then
  echo "ERROR: Python 3.11+ not found on PATH." >&2
  exit 1
fi

if [[ "$LEGACY" -eq 1 ]]; then
  exec "$PYTHON_BIN" -B "$APP_ROOT/app/linux_app.py" "${LEGACY_ARGS[@]}"
fi

if [[ ! -f "$CONFIG_PATH" ]]; then
  echo "Initializing private Linux configuration at $CONFIG_PATH ..."
  bash "$APP_ROOT/Setup.sh" --non-interactive
fi

if [[ -z "$WEB_PORT" ]]; then
  WEB_PORT="$("$PYTHON_BIN" -B -c "import json,sys; d=json.load(open(sys.argv[1],encoding='utf-8-sig')); print(int(d.get('WebPort') or 8085))" "$CONFIG_PATH" 2>/dev/null || echo 8085)"
fi

case "$ACTION" in
  status|start|stop)
    exec "$PYTHON_BIN" -B "$APP_ROOT/app/model_lifecycle.py" --config "$CONFIG_PATH" --action "$ACTION"
    ;;
  diagnose)
    exec "$PYTHON_BIN" -B -c "import json,sys; sys.path.insert(0,sys.argv[1]); import control_core as c; print(json.dumps(c.diagnose(c.load_config(sys.argv[2])), indent=2))" "$APP_ROOT/app" "$CONFIG_PATH"
    ;;
  webui)
    URL="http://127.0.0.1:$WEB_PORT"
    echo "Starting AiBrainWorX Local AI Workstation (v0.5.0-alpha.1) at $URL ..."
    echo "Press Ctrl+C to stop."
    if [[ "$NO_BROWSER" -eq 0 && ( -n "${DISPLAY:-}" || -n "${WAYLAND_DISPLAY:-}" ) ]] && command -v xdg-open >/dev/null 2>&1; then
      (
        for _ in $(seq 1 30); do
          if "$PYTHON_BIN" -B -c "import urllib.request; urllib.request.urlopen('$URL/api/health', timeout=0.5)" >/dev/null 2>&1; then
            xdg-open "$URL" >/dev/null 2>&1 || true
            break
          fi
          sleep 0.2
        done
      ) &
    fi
    exec "$PYTHON_BIN" -B "$APP_ROOT/app/web_ui.py" --config "$CONFIG_PATH" --port "$WEB_PORT"
    ;;
  *)
    echo "Unsupported action: $ACTION" >&2
    exit 2
    ;;
esac
