#!/bin/bash
CHARS=("*" "❄" "❅" "❆" "·" "+")

TTY="${1:-$(tty 2>/dev/null)}"
if [[ "$TTY" != /dev/* ]] || [ ! -w "$TTY" ]; then
  exit 0
fi

while true; do
  [ -w "$TTY" ] || exit 0

  COLS=80
  LINES=24
  if command -v tput >/dev/null 2>&1; then
    COLS=$(tput cols 2>/dev/null || echo 80)
    LINES=$(tput lines 2>/dev/null || echo 24)
  fi

  for i in {1..20}; do
    R=$((RANDOM % (LINES - 2) + 1))
    C=$((RANDOM % (COLS - 2) + 1))
    CH=${CHARS[$((RANDOM % ${#CHARS[@]}))]}
    printf "\033[s\033[%d;%dH\033[1;37m%s\033[0m\033[u" "$R" "$C" "$CH" > "$TTY" 2>/dev/null || exit 0
    sleep 0.05
  done

  sleep 2
done
