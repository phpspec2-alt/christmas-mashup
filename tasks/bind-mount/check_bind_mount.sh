#!/bin/bash

if [ -f /opt/mashup/backup/access.txt ] &&
   ! mountpoint -q /opt/mashup/backup &&
   ! findmnt --fstab --mountpoint /opt/mashup/backup >/dev/null; then
    echo "PASS"
    exit 0
else
    echo "FAIL"
    exit 1
fi
