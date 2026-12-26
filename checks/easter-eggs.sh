#!/usr/bin/env bash

if pgrep -f '/usr/local/bin/renderer.py' >/dev/null; then
    echo "FAIL: сніг ще працює."
    exit 1
fi

if ! pgrep -f '/usr/local/bin/frames.py' >/dev/null; then
    echo "FAIL: frames.py не запущено."
    exit 1
fi

echo "PASS"
exit 0
