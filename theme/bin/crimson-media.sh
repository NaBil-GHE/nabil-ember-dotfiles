#!/usr/bin/env bash
set -euo pipefail

ACTION="${1:-status}"

get_player() {
  local players p st
  players=$(qdbus6 2>/dev/null | awk '/org\.mpris\.MediaPlayer2\./ {print $1}')
  [ -z "$players" ] && return 1
  for p in $players; do
    st=$(qdbus6 "$p" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player.PlaybackStatus 2>/dev/null || true)
    if [ "$st" = "Playing" ]; then
      echo "$p"
      return 0
    fi
  done
  echo "$players" | head -n 1
}

PLAYER=$(get_player || true)
if [ -z "$PLAYER" ]; then
  [ "$ACTION" = "status" ] && echo "Stopped||"
  exit 0
fi

case "$ACTION" in
  status)
    st=$(qdbus6 "$PLAYER" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player.PlaybackStatus 2>/dev/null || echo "Stopped")
    meta=$(qdbus6 "$PLAYER" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player.Metadata 2>/dev/null || true)
    title=$(printf '%s\n' "$meta" | awk -F': ' '/^xesam:title:/ {sub(/^xesam:title: /, ""); print; exit}' | tr '|' ' ')
    artist=$(printf '%s\n' "$meta" | awk -F': ' '/^xesam:artist:/ {sub(/^xesam:artist: /, ""); print; exit}' | tr '|' ' ')
    echo "${st}|${title}|${artist}"
    ;;
  toggle)
    qdbus6 "$PLAYER" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player.PlayPause >/dev/null 2>&1 || true
    ;;
  next)
    qdbus6 "$PLAYER" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player.Next >/dev/null 2>&1 || true
    ;;
  prev)
    qdbus6 "$PLAYER" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player.Previous >/dev/null 2>&1 || true
    ;;
esac
