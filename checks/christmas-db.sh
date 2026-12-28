#!/usr/bin/env bash
set -euo pipefail

ANSWER_FILE="/tmp/christmas.txt"
MYSQL_CNF="/root/.my-christmas-check.cnf"

# Перевірка наявності відповіді.
if [[ ! -s "$ANSWER_FILE" ]]; then
    echo "FAIL"
    exit 1
fi

# Перевірка доступу до бази та отримання очікуваного привітання.
expected=$(mysql \
    --defaults-file="$MYSQL_CNF" \
    --no-login-paths \
    --protocol=SOCKET \
    -N -B celebrations \
    -e "SELECT greetings.message
        FROM greetings
        JOIN holidays ON greetings.holiday_id = holidays.id
        WHERE holidays.name = 'Christmas';") || {
    echo "FAIL"
    exit 1
}

# Порівняння відповіді учасника з даними бази.
if [[ -n "$expected" ]] && [[ "$(cat "$ANSWER_FILE")" == "$expected" ]]; then
    echo "PASS"
    exit 0
else
    echo "FAIL"
    exit 1
fi
