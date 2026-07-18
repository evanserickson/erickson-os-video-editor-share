#!/usr/bin/env bash
# Stronger voice cleanup for a video project: fresh ElevenLabs Audio
# Isolation from work/base.mp4, then high-pass + gentle spectral denoise to kill
# residual room tone / background bleed, loudnorm to brand spec, and overwrite
# studio-en/assets/voice.mp3 (+ -live copy). Use when a single isolation pass
# left audible background noise.
#
# Usage: clean_voice.sh <video-project-dir>
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RNNN="$SCRIPT_DIR/rnnoise/sh.rnnn"   # RNNoise speech-denoise model (wind/background)
ROOT="$(cd "$1" && pwd)"
WORK="$ROOT/work"
ASSETS="$ROOT/studio-en/assets"

export $(grep -v '^#' ~/Developer/video-use/.env | grep ELEVENLABS_API_KEY | xargs)

cd "$WORK"
echo "[clean] extracting audio from base.mp4"
ffmpeg -y -i base.mp4 -vn -ac 1 -ar 44100 -c:a pcm_s16le voice_raw.wav -loglevel error

echo "[clean] ElevenLabs Audio Isolation"
curl -s -X POST "https://api.elevenlabs.io/v1/audio-isolation" \
  -H "xi-api-key: $ELEVENLABS_API_KEY" \
  -F "audio=@voice_raw.wav" -o voice_iso.mp3
if ! file voice_iso.mp3 | grep -qi "audio\|MPEG"; then
  echo "[clean] FAILED — response was not audio:"; head -c 400 voice_iso.mp3; exit 1
fi

# Evan-approved chain: high-pass kills wind rumble, arnndn (RNNoise) handles
# non-stationary wind/background. NO afftdn — its FFT spectral subtraction left
# a "musical-noise" / computer-y / echo-y artifact on the voice. RNNoise alone
# is artifact-light and keeps her voice smooth.
echo "[clean] high-pass + RNNoise + loudnorm -> voice.mp3"
ffmpeg -y -i voice_iso.mp3 \
  -af "highpass=f=120:poles=2,arnndn=m=$RNNN,loudnorm=I=-14:TP=-1.5:LRA=11" \
  -c:a libmp3lame -q:a 2 voice.mp3 -loglevel error

cp voice.mp3 "$ASSETS/voice.mp3"
[ -d "$ROOT/studio-en-live/assets" ] && cp voice.mp3 "$ROOT/studio-en-live/assets/voice.mp3"

echo -n "  noise floor (cleaned): "
ffmpeg -hide_banner -i voice.mp3 -af astats -f null - 2>&1 | grep "Noise floor dB" | tail -1
echo "[clean] done."
