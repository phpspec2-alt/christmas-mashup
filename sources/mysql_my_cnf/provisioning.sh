#!/usr/bin/env bash
set -euo pipefail

# Переконатися, що користувач student і домашній каталог існують
if ! id student &>/dev/null; then
    useradd -m -s /bin/bash student
fi

USER_HOME="/home/student"
MY_CNF="${USER_HOME}/.my.cnf"

mkdir -p "$USER_HOME"

# Створити файл ~/.my.cnf, якщо його немає
if [[ ! -f "$MY_CNF" ]]; then
    touch "$MY_CNF"
fi

# Записати в ~/.my.cnf секцію [mysql] і порожній delimiter=
cat << 'EOF' > "$MY_CNF"
[mysql]
delimiter=
EOF

chown student:student "$MY_CNF"
chmod 600 "$MY_CNF"
