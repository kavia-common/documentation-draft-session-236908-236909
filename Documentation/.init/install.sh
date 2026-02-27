#!/usr/bin/env bash
set -euo pipefail
WS="${WS:-/tmp/kavia/workspace/code-generation/documentation-draft-session-236908-236909/Documentation}"
MARKDOWNLINT_VERSION="${MARKDOWNLINT_VERSION:-0.35.0}"
cd "$WS"
mkdir -p "$WS/node_modules/.bin"
# helper: compare installed markdownlint version if present
if [ -x "$WS/node_modules/.bin/markdownlint" ]; then
  INST_V=$("$WS/node_modules/.bin/markdownlint" --version 2>/dev/null || true)
  if [ -n "$INST_V" ] && [ "$INST_V" = "$MARKDOWNLINT_VERSION" ]; then
    echo "markdownlint: local binary present and matches ${MARKDOWNLINT_VERSION}"
    exit 0
  else
    echo "markdownlint: local binary present but version mismatch (found: ${INST_V:-unknown}, want: ${MARKDOWNLINT_VERSION})"
    # remove binary to allow deterministic reinstall
    rm -f "$WS/node_modules/.bin/markdownlint"
  fi
fi
# Try npx first (transient, no install)
if command -v npx >/dev/null 2>&1; then
  # Use npx to fetch and run the requested version; fail if npx cannot fetch/run
  if npx --no-install "markdownlint-cli@${MARKDOWNLINT_VERSION}" --version >/dev/null 2>&1; then
    echo "markdownlint: available via npx (markdownlint-cli@${MARKDOWNLINT_VERSION})"
    exit 0
  fi
  # If --no-install failed (npx present but no cache/network), fall back to normal npx run which may fetch
  if npx "markdownlint-cli@${MARKDOWNLINT_VERSION}" --version >/dev/null 2>&1; then
    echo "markdownlint: available via npx (markdownlint-cli@${MARKDOWNLINT_VERSION})"
    exit 0
  fi
  echo "warning: npx present but unable to run markdownlint-cli@${MARKDOWNLINT_VERSION}; falling back to local install" >&2
fi
# Fallback: deterministic local --no-save install into workspace
if command -v npm >/dev/null 2>&1; then
  # Use local install into WS (ensures node_modules placed in workspace)
  npm i --no-save --no-audit --no-fund --silent "markdownlint-cli@${MARKDOWNLINT_VERSION}" >/dev/null || {
    echo "error: npm install failed for markdownlint-cli@${MARKDOWNLINT_VERSION}" >&2; exit 3
  }
  if [ -x "$WS/node_modules/.bin/markdownlint" ]; then
    INST_V=$("$WS/node_modules/.bin/markdownlint" --version 2>/dev/null || true)
    if [ "$INST_V" = "$MARKDOWNLINT_VERSION" ]; then
      echo "markdownlint: installed locally (markdownlint-cli@${MARKDOWNLINT_VERSION})"
      exit 0
    else
      echo "error: installed markdownlint version mismatch (installed: ${INST_V:-unknown}, expected: ${MARKDOWNLINT_VERSION})" >&2
      exit 5
    fi
  else
    echo "error: markdownlint binary not found after npm install" >&2; exit 4
  fi
else
  echo "error: neither npx nor npm available to provide markdownlint" >&2; exit 2
fi
