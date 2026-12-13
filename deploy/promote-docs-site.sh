#!/usr/bin/env bash
# Atomically promote a prebuilt Fumadocs dist into deploy/docs-site-dist.
# Expects STAGING to already contain a finished build (zh/index.html present).
# Used by Publish Docs Site (ECS) after CI uploads dist-staging via scp.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LIVE="$ROOT/deploy/docs-site-dist"
STAGING="${1:-$ROOT/deploy/docs-site-dist-staging}"

if [[ ! -f "${STAGING}/zh/index.html" ]]; then
  echo "promote-docs-site: staging is missing zh/index.html (${STAGING})" >&2
  exit 1
fi

rm -rf "${LIVE}"
mv "${STAGING}" "${LIVE}"
echo "promote-docs-site: wrote ${LIVE}"
