#!/usr/bin/env bash
set -euo pipefail
WS="${WS:-/tmp/kavia/workspace/code-generation/documentation-draft-session-236908-236909/Documentation}"
PORT="${PORT:-8000}"
cd "$WS"
mkdir -p "$WS/logs"
LOGFILE="$WS/logs/mkdocs.log"
PIDFILE="$WS/.mkdocs.pid"
# build site
if [ -x "$WS/.venv/bin/mkdocs" ]; then
  "$WS/.venv/bin/mkdocs" build --clean || { echo "error: mkdocs build failed" >&2; exit 4; }
else
  echo "error: venv mkdocs missing at $WS/.venv/bin/mkdocs" >&2; exit 2
fi
# portable port check binding to 0.0.0.0 for parity with mkdocs serve
python3 - <<PY
import socket,sys
s=socket.socket(socket.AF_INET,socket.SOCK_STREAM)
try:
  s.bind(('0.0.0.0', int(${PORT})))
except Exception:
  sys.exit(1)
finally:
  s.close()
PY
if [ $? -ne 0 ]; then echo "error: port $PORT appears to be in use (0.0.0.0 bind failed)" >&2; exit 6; fi
# ensure start.sh helper exists
if [ ! -x "$WS/start.sh" ]; then echo "error: start.sh helper missing; run .init/scaffold.sh" >&2; exit 3; fi
# start server via start.sh (which writes pidfile)
./start.sh > /dev/null 2>&1 &
# wait up to 30s for pidfile
SECS=0
until [ -s "$PIDFILE" ] || [ $SECS -ge 30 ]; do sleep 1; SECS=$((SECS+1)); done
if [ ! -s "$PIDFILE" ]; then
  echo "error: server pidfile not created within 30s" >&2
  echo "--- mkdocs log ---" >&2
  sed -n '1,200p' "$LOGFILE" >&2 || true
  exit 7
fi
MKDOCS_PID=$(cat "$PIDFILE")
if ! kill -0 "$MKDOCS_PID" >/dev/null 2>&1; then
  echo "error: mkdocs process $MKDOCS_PID not running" >&2
  echo "--- mkdocs log ---" >&2
  sed -n '1,200p' "$LOGFILE" >&2 || true
  exit 8
fi
# wait for HTTP 200 up to 30s (probe 127.0.0.1 though bind checked on 0.0.0.0)
SECS=0
until curl -sSf "http://127.0.0.1:$PORT/" >/dev/null 2>&1 || [ $SECS -ge 30 ]; do sleep 1; SECS=$((SECS+1)); done
if curl -sSf "http://127.0.0.1:$PORT/" >/dev/null 2>&1; then
  echo "validation: server responded"
  # terminate process group of mkdocs PID
  PGID=$(ps -o pgid= "$MKDOCS_PID" | tr -d ' ')
  if [ -n "$PGID" ]; then
    kill -TERM -"$PGID" || true
    sleep 2
    if kill -0 "$MKDOCS_PID" >/dev/null 2>&1; then
      kill -KILL -"$PGID" || true
    fi
  else
    kill -TERM "$MKDOCS_PID" || true
  fi
  # wait for process to exit (use small loop)
  for i in {1..10}; do
    if ! kill -0 "$MKDOCS_PID" >/dev/null 2>&1; then break; fi
    sleep 0.5
  done || true
  rm -f "$PIDFILE" || true
  exit 0
else
  echo "validation: server did not respond within timeout" >&2
  echo "--- mkdocs log ---" >&2
  sed -n '1,200p' "$LOGFILE" >&2 || true
  # attempt termination
  if [ -s "$PIDFILE" ]; then
    MKDOCS_PID=$(cat "$PIDFILE" 2>/dev/null || true)
    if [ -n "$MKDOCS_PID" ] && kill -0 "$MKDOCS_PID" >/dev/null 2>&1; then
      PGID=$(ps -o pgid= "$MKDOCS_PID" | tr -d ' ')
      if [ -n "$PGID" ]; then kill -TERM -"$PGID" || true; sleep 1; kill -KILL -"$PGID" || true; fi
      kill -TERM "$MKDOCS_PID" || true
    fi
  fi
  rm -f "$PIDFILE" || true
  exit 2
fi
