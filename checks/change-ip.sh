#!/bin/bash

CRON_FILE=/etc/cron.d/change-ip
SCRIPT=/usr/local/bin/change-ip.sh

# Сервіс cron має бути активним і увімкненим
if ! systemctl is-active --quiet crond || ! systemctl is-enabled --quiet crond; then
    echo "FAIL: crond не працює або не увімкнений"
    exit 1
fi

# Чи є активний (не закоментований) рядок запуску change-ip.sh у cron
cron_active() {
    [[ -f "$CRON_FILE" ]] && \
    grep -Eq '^[[:space:]]*[^#[:space:]].*/usr/local/bin/change-ip\.sh' "$CRON_FILE"
}

# Скрипт може бути запущений cron, лише якщо він існує і виконуваний
if ! cron_active || [[ ! -x "$SCRIPT" ]]; then
    echo "PASS"
    exit 0
fi

echo "FAIL: запис у cron активний, файл $SCRIPT виконуваний — IP змінюватиметься"
exit 1
