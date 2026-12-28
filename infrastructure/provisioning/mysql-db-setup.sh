
#!/usr/bin/env bash
set -euo pipefail

# Ідемпотентна підготовка бази celebrations на VM3 (Percona Server).
# Запускається з Vagrantfile після vm3.sh.
#
# Аргументи:
#   $1 — MYSQL_ROOT_PASSWORD
#   $2 — DBUSER_PASSWORD
#   $3 — GREETING_INIT_PASSWORD (необов'язково; за замовчуванням $2)

MYSQL_ROOT_PASSWORD="${1:-}"
DBUSER_PASSWORD="${2:-}"
GREETING_INIT_PASSWORD="${3:-${DBUSER_PASSWORD}}"

if [[ -z "$MYSQL_ROOT_PASSWORD" || -z "$DBUSER_PASSWORD" ]]; then
    echo "ERROR: передайте MYSQL_ROOT_PASSWORD і DBUSER_PASSWORD через змінні середовища на хості" >&2
    exit 1
fi

DUMP_SRC="/tmp/celebrations.sql"

# Визначаємо поточний root-пароль.
ROOT_CNF="$(mktemp)"
trap 'rm -f "$ROOT_CNF"' EXIT
chmod 600 "$ROOT_CNF"

if mysql --no-defaults -u root -p"${MYSQL_ROOT_PASSWORD}" -e "SELECT 1" &>/dev/null; then
    echo "[mysql-db-setup] root уже має потрібний пароль"
else
    TEMP_PW="${MYSQL_TEMP_ROOT_PASSWORD:-$(grep 'temporary password' /var/log/mysqld.log | tail -n1 | awk '{print $NF}')}"
    if [[ -z "$TEMP_PW" ]]; then
        echo "ERROR: не знайдено тимчасовий пароль root і root-пароль не встановлено" >&2
        exit 1
    fi

    mysql --no-defaults --connect-expired-password -u root -p"${TEMP_PW}" <<EOF
ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';
EOF

    echo "[mysql-db-setup] пароль root змінено"
fi

# Тимчасовий файл з обліковими даними root.
cat > "$ROOT_CNF" <<EOF
[client]
user=root
password=${MYSQL_ROOT_PASSWORD}
EOF

MYSQL_ROOT=(mysql --defaults-file="$ROOT_CNF")

# Імпорт бази, якщо її ще немає.
if ! "${MYSQL_ROOT[@]}" -e "USE celebrations" &>/dev/null; then
    if [[ ! -f "$DUMP_SRC" ]]; then
        echo "ERROR: не знайдено $DUMP_SRC" >&2
        exit 1
    fi

    "${MYSQL_ROOT[@]}" < "$DUMP_SRC"
    rm -f "$DUMP_SRC"
    echo "[mysql-db-setup] базу celebrations імпортовано"
fi

# Створення користувачів та налаштування прав.
"${MYSQL_ROOT[@]}" <<EOF
SET PERSIST validate_password.policy = 'LOW';
SET PERSIST validate_password.length = 4;
CREATE USER IF NOT EXISTS 'dbuser'@'%' IDENTIFIED BY '${DBUSER_PASSWORD}';
ALTER USER 'dbuser'@'%' IDENTIFIED BY '${DBUSER_PASSWORD}';
GRANT SELECT ON celebrations.* TO 'dbuser'@'%';

CREATE USER IF NOT EXISTS 'greeting_init'@'localhost' IDENTIFIED BY '${GREETING_INIT_PASSWORD}';
ALTER USER 'greeting_init'@'localhost' IDENTIFIED BY '${GREETING_INIT_PASSWORD}';
GRANT UPDATE (message), SELECT (id) ON celebrations.greetings TO 'greeting_init'@'localhost';

FLUSH PRIVILEGES;
EOF

echo "[mysql-db-setup] користувачі dbuser і greeting_init налаштовані"

# Окремий конфігураційний файл для автоматичної перевірки Christmas DB.
CHECK_CNF="/root/.my-christmas-check.cnf"

umask 077
cat > "$CHECK_CNF" <<EOF
[client]
user=dbuser
password=${DBUSER_PASSWORD}
EOF

chown root:root "$CHECK_CNF"
chmod 600 "$CHECK_CNF"

echo "[mysql-db-setup] конфігурацію перевірки Christmas DB створено"
