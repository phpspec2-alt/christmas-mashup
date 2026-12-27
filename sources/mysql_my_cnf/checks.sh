#!/usr/bin/env bash
set -euo pipefail

# Визначення домашнього каталогу учасника
USER_HOME="${HOME:-/home/student}"
MY_CNF="${USER_HOME}/.my.cnf"

# 1. Перевірка наявності файлу
if [[ ! -f "$MY_CNF" ]]; then
    echo "FAIL: Файл $MY_CNF не знайдено."
    exit 1
fi

# 2. Перевірка, що в секції [mysql] немає порожнього delimiter=
EMPTY_DELIM=$(awk '
    BEGIN { in_mysql = 0; bad = 0 }
    /^[[:space:]]*\[[^]]+\][[:space:]]*$/ {
        sect = $0
        gsub(/^[[:space:]]*\[|\][[:space:]]*$/, "", sect)
        in_mysql = (sect == "mysql")
        next
    }
    in_mysql && /^[[:space:]]*delimiter[[:space:]]*=[[:space:]]*$/ {
        bad = 1
    }
    END { print bad }
' "$MY_CNF")

if [[ "$EMPTY_DELIM" -eq 1 ]]; then
    echo "FAIL: У файлі $MY_CNF у секції [mysql] залишився порожній параметр delimiter=."
    exit 1
fi

# 3. Перевірка, що секція [mysql] містить коректний непорожній delimiter (якщо параметр присутній)
INVALID_DELIM=$(awk '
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
        if (val == "") { bad = 1 }
    }
    END { print bad }
' "$MY_CNF")

if [[ "$INVALID_DELIM" -eq 1 ]]; then
    echo "FAIL: Параметр delimiter у секції [mysql] має некоректне значення."
    exit 1
fi


echo "PASS: Параметри у файлі $MY_CNF коректні."
exit 0
