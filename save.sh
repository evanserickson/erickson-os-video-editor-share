#!/usr/bin/env bash
# Promote the studio working copy (<project>-live) back onto the master project.
# Use this if you made good edits via the studio canvas and want to keep them.
#
# Usage:
#   ./save.sh                      # save the most recently edited project's working copy
#   ./save.sh path/to/hf-studio    # save a specific project

set -euo pipefail
STUDIO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$STUDIO_DIR"

MASTER="${1:-}"
if [ -z "$MASTER" ]; then
  MASTER="$(find videos inbox clients -type d \( -name 'studio-*' -o -name 'hf-studio' \) -not -name '*-live' -not -path '*/node_modules/*' 2>/dev/null \
            | while read -r d; do printf '%s\t%s\n' "$(stat -f '%m' "$d/index.html" 2>/dev/null || echo 0)" "$d"; done \
            | sort -rn | head -1 | cut -f2-)"
fi
LIVE="${MASTER%/}-live"

if [ ! -f "$LIVE/index.html" ]; then
  echo "No working copy at $LIVE — nothing to save." >&2
  exit 1
fi

cp "$LIVE/index.html" "$MASTER/index.html"
[ -d "$LIVE/compositions" ] && cp -R "$LIVE/compositions/." "$MASTER/compositions/" 2>/dev/null || true
echo "Saved working copy → master: $MASTER/index.html"
echo "Tip: run 'npx hyperframes lint' in $MASTER to verify it's still valid."
