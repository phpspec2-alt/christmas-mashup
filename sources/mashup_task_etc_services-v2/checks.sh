#!/usr/bin/env bash
set -euo pipefail

SERVICES_FILE="/etc/services"
ANSWER_FILE="/tmp/student/answer.txt"

# Еталонний регулярний вираз (ERE) для обчислення очікуваної кількості
EXPECTED_REGEX='^[^#[:space:]]+[[:space:]]+[1-9][0-9]{2}/udp([[:space:]]|$)'
EXPECTED_COUNT=$(grep -E -c "$EXPECTED_REGEX" "$SERVICES_FILE" || true)

# 1. Перевірка наявності файлу з відповіддю
if [[ ! -s "$ANSWER_FILE" ]]; then
    echo "FAIL: Файл $ANSWER_FILE не знайдено або він порожній."
    exit 1
fi

# 2. Перевірка відповіді (кількості)
USER_ANSWER=$(tr -d '[:space:]' < "$ANSWER_FILE")
if [[ ! "$USER_ANSWER" =~ ^[0-9]+$ ]]; then
    echo "FAIL: У файлі $ANSWER_FILE має бути лише ціле число (отримано: '$USER_ANSWER')."
    exit 1
fi

if [[ "$USER_ANSWER" -ne "$EXPECTED_COUNT" ]]; then
    echo "FAIL: Неправильна кількість збігів. Отримано: $USER_ANSWER, очікується: $EXPECTED_COUNT."
    exit 1
fi

echo "PASS: Завдання виконано правильно (знайдено $EXPECTED_COUNT сервісів)."
exit 0
