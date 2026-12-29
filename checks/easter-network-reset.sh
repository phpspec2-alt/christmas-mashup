#!/bin/bash

if pgrep -f '(^|[[:space:]])/usr/local/bin/network-reset\.sh([[:space:]]|$)' >/dev/null; then
    echo "FAIL"
    exit 1
fi

if [[ -f /etc/cron.d/msh-network ]] &&
   awk '!/^[[:space:]]*#/ && index($0, "/usr/local/bin/network-reset.sh") {found=1}
        END {exit !found}' /etc/cron.d/msh-network; then
    echo "FAIL"
    exit 1
fi

if ! systemctl is-active --quiet crond || ! systemctl is-enabled --quiet crond; then
    echo "FAIL"
    exit 1
fi

echo "PASS"
exit 0
