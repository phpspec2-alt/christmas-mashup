#!/bin/bash

EXPECTED_FILE="/usr/local/libexec/ny-checks/etc-services.expected"
ANSWER_FILE="/tmp/student/answer.txt"

if [[ -s "$ANSWER_FILE" && -s "$EXPECTED_FILE" ]] &&
   [[ "$(cat "$ANSWER_FILE")" == "$(cat "$EXPECTED_FILE")" ]]; then
    echo "PASS"
    exit 0
fi

echo "FAIL"
exit 1
