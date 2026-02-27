#!/usr/bin/env bash
set -euo pipefail
WS="${WS:-/tmp/kavia/workspace/code-generation/documentation-draft-session-236908-236909/Documentation}"
PORT="${PORT:-8000}"
cd "$WS"
if [ ! -x "$WS/start.sh" ]; then
  echo "error: workspace helper start.sh missing; run .init/scaffold.sh" >&2; exit 3
fi
# Launch workspace helper in background; it will write $WS/.mkdocs.pid and logs to $WS/logs/mkdocs.log
./start.sh > /dev/null 2>&1 &
echo $! > "$WS/.init_start_helper.pid"
