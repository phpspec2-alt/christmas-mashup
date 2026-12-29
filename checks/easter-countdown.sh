#!/bin/bash

if pgrep -f '(^|[[:space:]])/usr/local/bin/mashup-clock([[:space:]]|$)' >/dev/null; then
    echo "FAIL"
    exit 1
fi

if [[ -f /etc/profile.d/mashup-clock.sh ]] &&
   awk '!/^[[:space:]]*#/ && index($0, "/usr/local/bin/mashup-clock") {found=1}
        END {exit !found}' /etc/profile.d/mashup-clock.sh; then
    echo "FAIL"
    exit 1
fi

echo "PASS"
exit 0
