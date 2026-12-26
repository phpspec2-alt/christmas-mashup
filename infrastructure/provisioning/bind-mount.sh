#!/usr/bin/env bash
set -euo pipefail

mkdir -p /opt/mashup/backup /mnt/storage

printf 'user=dbuser\npassword=Test123!\n' > /opt/mashup/backup/access.txt

mount --bind /mnt/storage /opt/mashup/backup

echo '/mnt/storage /opt/mashup/backup none bind 0 0' >> /etc/fstab
