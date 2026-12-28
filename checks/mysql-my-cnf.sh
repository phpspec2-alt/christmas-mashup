#!/usr/bin/env bash
set -euo pipefail

# Абсолютний шлях: run-checks.sh запускається від root, тому $HOME не підходить.
MY_CNF="/home/student/.my.cnf"

if [[ ! -f "$MY_CNF" ]]; then
    echo "PASS: Параметри у $MY_CNF коректні."
    exit 0
fi

# Знаходимо всі значення delimiter у секції [mysql].
# Порожній delimiter= (або без значення) вважаємо помилкою.
# Допустимо або відсутність рядка, або непорожнє значення (наприклад, ;).
RESULT=$(awk '
    BEGIN { in_mysql = 0; bad = 0 }
    /^[[:space:]]*\[[^]]+\][[:space:]]*$/ {
        sect = $0
        gsub(/^[[:space:]]*\[|\][[:space:]]*$/, "", sect)
        in_mysql = (sect == "mysql")
        next
    }
    in_mysql && /^[[:space:]]*delimiter[[:space:]]*=/ {
        val = $0
        sub(/^[^=]*=[[:space:]]*/, "", val)
        sub(/[[:space:]]*$/, "", val)
        if (val == "") bad = 1
    }
    END { print bad }
' "$MY_CNF")

if [[ "$RESULT" -eq 1 ]]; then
    echo "FAIL: чи робоча конфігурація?"
    exit 1
fi

echo "PASS: Параметри у $MY_CNF коректні."
exit 0
