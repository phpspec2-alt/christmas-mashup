#!/bin/bash

ANSWER_FILE="/home/student/christmas.txt"

if [ ! -f "$ANSWER_FILE" ]; then
    echo "FAIL"
    exit 1
fi

expected=$(mysql --no-defaults --no-login-paths \
    --protocol=SOCKET -u dbuser -p'Test123!' \
    -N -B celebrations \
    -e "SELECT greetings.message FROM greetings
        JOIN holidays ON greetings.holiday_id = holidays.id
        WHERE holidays.name = 'Christmas';") || {
    echo "FAIL"
    exit 1
}

if [ -n "$expected" ] && [ "$(cat "$ANSWER_FILE")" = "$expected" ]; then
    echo "PASS"
    exit 0
else
    echo "FAIL"
    exit 1
fi
