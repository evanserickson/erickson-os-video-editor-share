#!/usr/bin/env bash
# AI Video Editing Studio — one-shot local bootstrap.
#
# Usage:
#   git clone https://github.com/evanserickson/erickson-os-ai-video-editing.git
#   cd ai-video-editing-studio
#   ./install.sh
#
# Re-running is safe (idempotent): it pulls/updates instead of re-cloning.
#
# Env overrides:
#   VIDEO_USE_DIR=/custom/path   ./install.sh   # where the video-use skill lives (default ~/Developer/video-use)
#   CLONE_HYPERFRAMES_SRC=1      ./install.sh   # also clone the hyperframes engine source (large, Git LFS)

set -euo pipefail

STUDIO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VIDEO_USE_DIR="${VIDEO_USE_DIR:-$HOME/Developer/video-use}"
CLONE_HYPERFRAMES_SRC="${CLONE_HYPERFRAMES_SRC:-0}"
OS="$(uname -s)"

log()  { printf '\n\033[1;36m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*"; }
err()  { printf '\033[1;31m[err]\033[0m %s\n' "$*" >&2; }
have() { command -v "$1" >/dev/null 2>&1; }

# --- 1. System prerequisites -------------------------------------------------
log "Checking system prerequisites"
if [ "$OS" = "Darwin" ]; then
  if ! have brew; then
    err "Homebrew not found. Install it from https://brew.sh then re-run."
    exit 1
  fi
  have node   || { log "Installing node";            brew install node; }
  have ffmpeg || { log "Installing ffmpeg";          brew install ffmpeg; }
  have uv     || { log "Installing uv";              brew install uv; }
  have yt-dlp || { log "Installing yt-dlp (optional)"; brew install yt-dlp || warn "yt-dlp failed (optional, URL sources only)"; }
else
  warn "Non-macOS detected — install these manually: node>=20, ffmpeg, uv, Google Chrome."
  MISSING=0
  for t in node ffmpeg uv; do have "$t" || { err "Missing required tool: $t"; MISSING=1; }; done
  [ "$MISSING" = 0 ] || exit 1
fi

if have node; then
  NODE_MAJOR="$(node -p 'process.versions.node.split(".")[0]')"
  [ "$NODE_MAJOR" -ge 20 ] || warn "Node $NODE_MAJOR found; HyperFrames needs >=20 (22+ recommended)."
fi
if [ "$OS" = "Darwin" ] && [ ! -d "/Applications/Google Chrome.app" ]; then
  warn "Google Chrome not found — HyperFrames renders via headless Chrome. Install: https://www.google.com/chrome/"
fi

# --- 2. Reference projects (gitignored, local-only) --------------------------
log "Setting up reference projects"
cd "$STUDIO_DIR"
if [ ! -d hyperframes-student-kit/.git ]; then
  git clone https://github.com/nateherkai/hyperframes-student-kit.git
else
  ( cd hyperframes-student-kit && git pull --ff-only || warn "student-kit pull skipped" )
fi
( cd hyperframes-student-kit && npm install )

if [ "$CLONE_HYPERFRAMES_SRC" = "1" ] && [ ! -d hyperframes/.git ]; then
  log "Cloning hyperframes engine source (Git LFS content skipped)"
  GIT_LFS_SKIP_SMUDGE=1 git clone https://github.com/heygen-com/hyperframes.git
fi

# --- 3. video-use (footage-editor skill) -------------------------------------
log "Installing video-use → $VIDEO_USE_DIR"
mkdir -p "$(dirname "$VIDEO_USE_DIR")"
if [ ! -d "$VIDEO_USE_DIR/.git" ]; then
  git clone https://github.com/browser-use/video-use "$VIDEO_USE_DIR"
else
  ( cd "$VIDEO_USE_DIR" && git pull --ff-only || warn "video-use pull skipped" )
fi
( cd "$VIDEO_USE_DIR" && uv sync )

mkdir -p "$HOME/.claude/skills"
ln -sfn "$VIDEO_USE_DIR" "$HOME/.claude/skills/video-use"

# --- 4. HyperFrames skills (global) ------------------------------------------
log "Installing HyperFrames skills globally"
npx --yes skills add heygen-com/hyperframes -g -s '*' -y || warn "skills install hiccup — re-run: npx skills add heygen-com/hyperframes"

# Arcads skills (AI actor/persona ad generation — MCP at https://mcp.arcads.ai)
npx --yes skills add arcads-ai/skills -g -s '*' -y || true

# --- 5. ElevenLabs API key ---------------------------------------------------
log "ElevenLabs API key (required for video-use transcription)"
if grep -q '^ELEVENLABS_API_KEY=..' "$VIDEO_USE_DIR/.env" 2>/dev/null; then
  echo "Key already present in $VIDEO_USE_DIR/.env"
else
  cp "$STUDIO_DIR/.env.example" "$VIDEO_USE_DIR/.env"
  chmod 600 "$VIDEO_USE_DIR/.env"
  warn "Add your key to $VIDEO_USE_DIR/.env  →  ELEVENLABS_API_KEY=sk_..."
  warn "Get one (with 'Speech to Text' permission) at https://elevenlabs.io/app/settings/api-keys"
fi

# --- 6. Verify ---------------------------------------------------------------
log "Verifying render environment"
if [ -d "$STUDIO_DIR/hyperframes-student-kit/video-projects/may-shorts-19" ]; then
  ( cd "$STUDIO_DIR/hyperframes-student-kit/video-projects/may-shorts-19" && npx --yes hyperframes doctor ) || warn "doctor reported issues — review above."
fi

log "Done."
cat <<'NEXT'

Next steps
  1. Make sure ELEVENLABS_API_KEY is set (see warning above, if any).
  2. Restart your agent (Claude Code) so the newly installed skills load.
  3. Drop a raw video in inbox/ or clients/<client>/<project>/, then ask:
       "edit this into a launch video"

NEXT
