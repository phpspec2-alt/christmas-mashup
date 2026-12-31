#!/bin/bash

if pgrep -f '(^|[[:space:]])/usr/local/bin/renderer\.py([[:space:]]|$)' >/dev/null ||
   pgrep -f '(^|[[:space:]])/usr/local/bin/runner\.sh([[:space:]]|$)' >/dev/null; then
    echo "FAIL"
    exit 1
fi

if [[ -f /etc/cron.d/batch ]] &&
   awk '!/^[[:space:]]*#/ && index($0, "/usr/local/bin/runner.sh") {found=1}
        END {exit !found}' /etc/cron.d/batch; then
    echo "FAIL"
    exit 1
fi

echo "PASS"
exit 0
