#!/bin/bash

set -e

mkdir -p /opt/mashup/backup /mnt/storage #assuming /mnt/storage does not already exist or contain files

printf 'user=dbuser\npassword=Test123!\n' > /opt/mashup/backup/access.txt

mount --bind /mnt/storage /opt/mashup/backup

echo '/mnt/storage /opt/mashup/backup none bind 0 0' >> /etc/fstab
