#!/bin/bash
# Status line for the video studio: shows the current task Progress/ETA at the
# bottom of the Claude Code UI, read from .claude/progress (written by the agent).
input=$(cat)
dir=$(printf '%s' "$input" | jq -r '.workspace.current_dir // .cwd // "."')
model=$(printf '%s' "$input" | jq -r '.model.display_name // "Claude"')

progress=""
if [ -f "$dir/.claude/progress" ]; then
  progress=$(head -c 200 "$dir/.claude/progress")
fi

if [ -n "$progress" ]; then
  printf '🎬 %s  ·  %s' "$progress" "$model"
else
  printf '🎬 %s  ·  ready  ·  %s' "${dir##*/}" "$model"
fi
