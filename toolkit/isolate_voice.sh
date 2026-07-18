#!/usr/bin/env bash
# Isolate the speaker's voice (ElevenLabs Audio Isolation) for one video project,
# loudnorm to brand spec, and overwrite <project>/studio-en/assets/voice.mp3.
# MANDATORY on every final — strips original room noise / background music.
#
# Usage: isolate_voice.sh <video-project-dir>
#   where <video-project-dir> contains work/base.mp4 and studio-en/assets/
#   e.g.  isolate_voice.sh clients/<client>/videos/<video>
set -euo pipefail
ROOT="$(cd "$1" && pwd)"
WORK="$ROOT/work"
ASSETS="$ROOT/studio-en/assets"

export $(grep -v '^#' ~/Developer/video-use/.env | grep ELEVENLABS_API_KEY | xargs)

cd "$WORK"
echo "[isolate] extracting audio from base.mp4"
ffmpeg -y -i base.mp4 -vn -ac 1 -ar 44100 -c:a pcm_s16le voice_raw.wav -loglevel error

echo "[isolate] ElevenLabs Audio Isolation"
curl -s -X POST "https://api.elevenlabs.io/v1/audio-isolation" \
  -H "xi-api-key: $ELEVENLABS_API_KEY" \
  -F "audio=@voice_raw.wav" -o voice_iso.mp3
if ! file voice_iso.mp3 | grep -qi "audio\|MPEG"; then
  echo "[isolate] FAILED — response was not audio:"; head -c 400 voice_iso.mp3; exit 1
fi

echo "[isolate] loudnorm -> voice.mp3"
ffmpeg -y -i voice_iso.mp3 -af "loudnorm=I=-14:TP=-1.5:LRA=11" \
  -c:a libmp3lame -q:a 2 voice.mp3 -loglevel error

cp voice.mp3 "$ASSETS/voice.mp3"
[ -d "$ROOT/studio-en-live/assets" ] && cp voice.mp3 "$ROOT/studio-en-live/assets/voice.mp3"

echo "[isolate] done."
echo -n "  base.mp4 : "; ffprobe -v error -show_entries format=duration -of csv=p=0 base.mp4
echo -n "  voice.mp3: "; ffprobe -v error -show_entries format=duration -of csv=p=0 voice.mp3
