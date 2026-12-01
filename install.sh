#!/usr/bin/env bash
# AI Video Editing Studio — one-shot local bootstrap.
#
# Usage:
#   git clone https://github.com/evanserickson/erickson-os-video-editor-share.git
#   cd erickson-os-video-editor-share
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

node_major() {
  if have node; then
    node -p 'process.versions.node.split(".")[0]'
  else
    echo 0
  fi
}

# Homebrew and nvm live in the login shell. This script is not a login shell,
# so load them explicitly or `brew` / `node` look missing on a fresh Terminal.
load_user_env() {
  if [ -x /opt/homebrew/bin/brew ]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [ -x /usr/local/bin/brew ]; then
    eval "$(/usr/local/bin/brew shellenv)"
  fi
  export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
  if [ -s "$NVM_DIR/nvm.sh" ]; then
    # nvm's script reads unset variables. Relax nounset only while loading it.
    set +u
    # shellcheck disable=SC1091
    . "$NVM_DIR/nvm.sh"
    set -u
  fi
  hash -r || true
}

# --- 1. System prerequisites -------------------------------------------------
log "Checking system prerequisites"
load_user_env

if [ "$OS" = "Darwin" ] && ! xcode-select -p >/dev/null 2>&1; then
  err "Xcode Command Line Tools are not installed."
  err "Run: xcode-select --install"
  err "Click Install in the popup, wait until it finishes, then re-run ./install.sh."
  exit 1
fi
if ! have git; then
  err "git not found. On a Mac, run: xcode-select --install"
  err "Wait for the Command Line Tools to finish, then re-run ./install.sh."
  exit 1
fi

if [ "$OS" = "Darwin" ]; then
  if ! have brew; then
    err "Homebrew not found. Install it with the command in the README (step 2), then re-run."
    exit 1
  fi
  # Don't stop to ask questions. A first-time Mac install has to finish unattended.
  export NONINTERACTIVE=1
  export HOMEBREW_NO_ENV_HINTS=1

  if [ "$(node_major)" -lt 22 ]; then
    if type nvm >/dev/null 2>&1; then
      log "Installing Node.js 22 with nvm (HyperFrames requires it)"
      set +u
      nvm install 22
      nvm alias default 22
      set -u
      hash -r || true
    else
      log "nvm not found. Installing Node.js 22+ with Homebrew."
      if brew list --formula node >/dev/null 2>&1; then
        brew upgrade node || brew install node
      else
        brew install node
      fi
      export PATH="$(brew --prefix)/bin:${PATH}"
      hash -r || true
    fi
  fi
  have ffmpeg || { log "Installing ffmpeg"; brew install ffmpeg; }
  have uv     || { log "Installing uv";     brew install uv; }
  have yt-dlp || { log "Installing yt-dlp (optional)"; brew install yt-dlp || warn "yt-dlp failed (optional, URL sources only)"; }
  if [ ! -d "/Applications/Google Chrome.app" ] && [ ! -d "$HOME/Applications/Google Chrome.app" ]; then
    log "Installing Google Chrome (HyperFrames renders with it)"
    brew install --cask google-chrome || warn "Chrome install failed. Install it from https://www.google.com/chrome/ and re-run."
  fi
else
  warn "Non-macOS detected. This studio is Mac-only for now."
  warn "If you continue anyway, install these yourself: node>=22, ffmpeg, uv, Google Chrome."
  MISSING=0
  for t in node ffmpeg uv; do have "$t" || { err "Missing required tool: $t"; MISSING=1; }; done
  [ "$MISSING" = 0 ] || exit 1
fi

NODE_MAJOR="$(node_major)"
if [ "$NODE_MAJOR" -lt 22 ]; then
  err "Node $NODE_MAJOR is on PATH. HyperFrames needs Node 22 or newer."
  err "From the README, install nvm, then run: nvm install 22"
  exit 1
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
SKILL_LINK="$HOME/.claude/skills/video-use"
if [ -e "$SKILL_LINK" ] && [ ! -L "$SKILL_LINK" ]; then
  err "$SKILL_LINK already exists and is not a symlink."
  err "Move that folder aside, then re-run ./install.sh."
  exit 1
fi
ln -sfn "$VIDEO_USE_DIR" "$SKILL_LINK"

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
