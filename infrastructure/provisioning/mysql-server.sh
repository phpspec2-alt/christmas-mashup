#!/usr/bin/env bash
set -euo pipefail

# Встановлення Percona Server (≈600 МБ) відбувається лише один раз.
if ! rpm -q percona-server-server &>/dev/null; then
    if ! rpm -q percona-release &>/dev/null; then
        dnf install -y https://repo.percona.com/yum/percona-release-latest.noarch.rpm
    fi
    percona-release setup -y ps-84-lts
    dnf install -y percona-server-server percona-server-client
else
    echo "[mysql-server] percona-server-server вже встановлено, пропускаємо"
fi

systemctl enable --now mysqld
