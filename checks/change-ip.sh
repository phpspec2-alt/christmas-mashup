#!/bin/bash

if ! systemctl is-active --quiet crond ||
   ! systemctl is-enabled --quiet crond; then
    echo "FAIL"
    exit 1
fi

if [ -f /etc/cron.d/change-ip ] &&
    grep -Eq '^[[:space:]]*[^#[:space:]].*/usr/local/bin/change-ip\.sh' /etc/cron.d/change-ip
then
    echo "FAIL"
    exit 1
fi

echo "PASS"
exit 0
