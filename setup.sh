#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SETUP_PY="$SCRIPT_DIR/setup.py"

if [ ! -f "$SETUP_PY" ]; then
    echo "[!] Missing setup.py in $SCRIPT_DIR" >&2
    exit 1
fi

PY_BIN=""
for cand in python3 python /opt/homebrew/bin/python3 /usr/local/bin/python3 /usr/bin/python3; do
    if command -v "$cand" >/dev/null 2>&1 || [ -x "$cand" ]; then
        resolved="$(command -v "$cand" 2>/dev/null || echo "$cand")"
        if "$resolved" -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 8) else 1)" >/dev/null 2>&1; then
            PY_BIN="$resolved"
            break
        fi
    fi
done

if [ -z "$PY_BIN" ]; then
    echo "[!] Python 3.8+ not found. Install python3 first (brew install python / apt install python3)." >&2
    exit 1
fi

exec "$PY_BIN" -B "$SETUP_PY" "$@"
