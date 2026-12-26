#!/bin/bash
TTY_DEV="$1"

cleanup() {
  pkill -TERM -f "/usr/local/bin/snow.sh" 2>/dev/null || true
  pkill -TERM -f "/usr/local/bin/newyear.sh" 2>/dev/null || true
  exit 0
}
trap cleanup TERM INT

while true; do
  if [ -n "$TTY_DEV" ] && [ -e "$TTY_DEV" ]; then
    /usr/local/bin/snow.sh "$TTY_DEV" <"$TTY_DEV" >"$TTY_DEV" 2>&1
  else
    /usr/local/bin/snow.sh >/dev/null 2>&1
  fi
  sleep 0.5
  /usr/local/bin/newyear.sh >/dev/null 2>&1
  sleep 0.5
done
