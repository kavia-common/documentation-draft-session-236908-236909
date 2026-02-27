#!/usr/bin/env bash
set -euo pipefail
WS="${WS:-/tmp/kavia/workspace/code-generation/documentation-draft-session-236908-236909/Documentation}"
mkdir -p "$WS" "$WS/logs" "$WS/docs"
cd "$WS"
# Create minimal mkdocs config if missing
if [ ! -f "$WS/mkdocs.yml" ]; then
  cat > "$WS/mkdocs.yml" <<YML
site_name: Demo Site
nav:
  - Home: index.md
repo_url: "${REPO_URL:-}"
YML
fi
# Create minimal index.md
if [ ! -f "$WS/docs/index.md" ]; then
  cat > "$WS/docs/index.md" <<MD
# Welcome

This is a minimal MkDocs site used for validation.
MD
fi
# Create a simple start.sh helper that launches the venv mkdocs serve binding 0.0.0.0:$PORT
if [ ! -f "$WS/start.sh" ]; then
  cat > "$WS/start.sh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
WS="${WS:-/tmp/kavia/workspace/code-generation/documentation-draft-session-236908-236909/Documentation}"
PORT="${PORT:-8000}"
cd "$WS"
mkdir -p "$WS/logs"
LOGFILE="$WS/logs/mkdocs.log"
PIDFILE="$WS/.mkdocs.pid"
# ensure venv mkdocs exists
if [ ! -x "$WS/.venv/bin/mkdocs" ]; then
echo "error: venv mkdocs missing" >&2; exit 2
fi
# choose launcher
if command -v setsid >/dev/null 2>&1; then
  setsid "$WS/.venv/bin/mkdocs" serve -a 0.0.0.0:"$PORT" >"$LOGFILE" 2>&1 &
  MKPID=$!
else
  nohup "$WS/.venv/bin/mkdocs" serve -a 0.0.0.0:"$PORT" >"$LOGFILE" 2>&1 &
  MKPID=$!
fi
# write real pid
echo "$MKPID" >"$PIDFILE"
# wait for process (block until killed)
wait "$MKPID"
SH
  chmod +x "$WS/start.sh"
fi

echo "scaffold: done"
