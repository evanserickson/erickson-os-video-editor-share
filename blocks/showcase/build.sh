#!/usr/bin/env bash
# Rebuild the blocks showcase montage: ~2.2s of each block in blocks/, labeled,
# concatenated into showcase.mp4. Re-run after adding or changing a block.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BLOCKS_DIR="$(cd "$HERE/.." && pwd)"
SEG=2.2                     # seconds shown per block
FONT="/System/Library/Fonts/Supplemental/Arial.ttf"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# order + display labels (label uses ':' escaped for drawtext)
blocks=(lower-third stat-callout flow-3step pillars bar-chart cta-card)
labels=("LOWER THIRD" "STAT CALLOUT" "3-STEP FLOW" "SERVICE PILLARS" "BAR CHART" "CTA CARD")

list="$TMP/list.txt"
: > "$list"
i=0
for b in "${blocks[@]}"; do
  src="$BLOCKS_DIR/$b/preview.mp4"
  [ -f "$src" ] || { echo "missing $src — render the block first" >&2; exit 1; }
  out="$TMP/seg_$i.mp4"
  ffmpeg -y -loglevel error -t "$SEG" -i "$src" \
    -vf "drawtext=fontfile=$FONT:text='${labels[$i]}':fontcolor=0xF5F1E8:fontsize=46:box=1:boxcolor=0x0E2A47@0.78:boxborderw=22:x=(w-text_w)/2:y=70" \
    -c:v libx264 -preset medium -crf 20 -pix_fmt yuv420p -r 24 -an "$out"
  echo "file '$out'" >> "$list"
  i=$((i+1))
done

ffmpeg -y -loglevel error -f concat -safe 0 -i "$list" -c:v libx264 -preset medium -crf 20 -pix_fmt yuv420p "$HERE/showcase.mp4"
echo "showcase.mp4 built: $HERE/showcase.mp4"
ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$HERE/showcase.mp4"
