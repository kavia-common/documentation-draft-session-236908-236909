#!/usr/bin/env bash
set -euo pipefail
WS="${WS:-/tmp/kavia/workspace/code-generation/documentation-draft-session-236908-236909/Documentation}"
MARKDOWNLINT_VERSION="${MARKDOWNLINT_VERSION:-0.35.0}"
cd "$WS"
# ensure workspace exists
[ -d "$WS" ] || { echo "error: workspace missing: $WS" >&2; exit 10; }
# build site using venv-local mkdocs (fail-fast)
if [ -x "$WS/.venv/bin/mkdocs" ]; then
  "$WS/.venv/bin/mkdocs" build --clean
else
  echo "error: venv mkdocs missing; please run env-001 to create .venv and install mkdocs" >&2; exit 2
fi
# collect markdown files under docs/
mapfile -t FILES < <(find docs -type f -name '*.md' -print)
if [ ${#FILES[@]} -eq 0 ]; then
  echo "no markdown files to lint"; exit 0
fi
# run markdownlint: prefer npx, fallback to workspace-local node_modules
if command -v npx >/dev/null 2>&1; then
  # npx will return non-zero on lint failures which is desired
  npx "markdownlint-cli@${MARKDOWNLINT_VERSION}" -- "${FILES[@]}"
else
  if [ -x "node_modules/.bin/markdownlint" ]; then
    node_modules/.bin/markdownlint "${FILES[@]}"
  else
    echo "error: markdownlint not available (npx missing and node_modules/.bin/markdownlint not found); run dependencies-001" >&2; exit 3
  fi
fi
