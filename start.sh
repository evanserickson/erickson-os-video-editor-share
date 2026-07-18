#!/usr/bin/env bash
# Erickson OS — open the live studio UI at http://localhost:3002.
#
# SAFE-WATCH MODEL: the studio serves a disposable WORKING COPY (<project>-live),
# never your master project. So you (or anyone) can scrub, click, and poke at the
# UI without ever corrupting the real file. Your agent edits the master and pushes
# updates into the working copy; canvas edits in the browser only touch the copy.
#
# Usage:
#   ./start.sh                      # opens the most recently edited project (safe copy)
#   ./start.sh path/to/hf-studio    # opens a specific project (safe copy)
#   ./start.sh --here               # serve the master directly (advanced, not safe-watch)
#   PORT=3010 ./start.sh            # use a different port
#
# Companion: ./save.sh  promotes the working copy back onto the master (a manual "save").

set -euo pipefail

STUDIO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PORT="${PORT:-3002}"
cd "$STUDIO_DIR"

SERVE_MASTER=0
ARG=""
for a in "$@"; do
  case "$a" in
    --here) SERVE_MASTER=1 ;;
    *) ARG="$a" ;;
  esac
done

pick_master() {
  if [ -n "$ARG" ]; then echo "$ARG"; return; fi
  local found
  found="$(find videos inbox clients -type d \( -name 'studio-*' -o -name 'hf-studio' \) -not -name '*-live' -not -path '*/node_modules/*' 2>/dev/null \
            | while read -r d; do printf '%s\t%s\n' "$(stat -f '%m' "$d/index.html" 2>/dev/null || echo 0)" "$d"; done \
            | sort -rn | head -1 | cut -f2-)"
  if [ -n "$found" ]; then echo "$found"; return; fi
  echo "hyperframes-student-kit/video-projects/hyperframes-sizzle"
}

MASTER="$(pick_master)"
if [ ! -f "$MASTER/index.html" ]; then
  echo "No HyperFrames project found at: $MASTER" >&2
  echo "Drop a video in inbox/ and ask your agent to edit it first, or pass a path." >&2
  exit 1
fi

if [ "$SERVE_MASTER" = "1" ]; then
  SERVE="$MASTER"
  echo "==> [advanced] serving MASTER directly (canvas edits WILL modify it): $SERVE"
else
  # Build/refresh a sibling working copy: <name>-live
  LIVE="${MASTER%/}-live"
  rm -rf "$LIVE"
  mkdir -p "$LIVE"
  # copy the lightweight composition files; symlink heavy assets so we don't duplicate video
  for f in index.html hyperframes.json meta.json transcript.json; do
    [ -f "$MASTER/$f" ] && cp "$MASTER/$f" "$LIVE/$f"
  done
  [ -d "$MASTER/compositions" ] && cp -R "$MASTER/compositions" "$LIVE/compositions"
  [ -d "$MASTER/assets" ] && ln -sfn "../$(basename "$MASTER")/assets" "$LIVE/assets"
  SERVE="$LIVE"
  echo "==> Master (protected): $MASTER"
  echo "==> Serving safe working copy: $SERVE"
fi

echo "==> http://localhost:$PORT  (changes reload automatically; master is safe)"

npx --yes hyperframes preview --kill-all >/dev/null 2>&1 || true
exec npx --yes hyperframes preview "$SERVE" --port "$PORT"
