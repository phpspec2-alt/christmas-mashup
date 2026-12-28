#!/bin/bash
set -e

cd "$(dirname "$0")"

install -m 755 hint /usr/bin/hint

install -d -m 700 -o root -g root /var/lib/mashup-hints

echo "Hint system installed successfully."
