#!/usr/bin/env bash
set -euo pipefail
WS="${WS:-/tmp/kavia/workspace/code-generation/documentation-draft-session-236908-236909/Documentation}"
cd "$WS"
if [ -x "$WS/.venv/bin/mkdocs" ]; then
  "$WS/.venv/bin/mkdocs" build --clean
else
  echo "error: venv mkdocs missing at $WS/.venv/bin/mkdocs" >&2
  exit 2
fi
