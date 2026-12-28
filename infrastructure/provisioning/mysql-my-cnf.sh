#!/usr/bin/env bash
set -euo pipefail

# Навчальна поломка клієнта MySQL для завдання mysql_my_cnf.
# Ставиться на router і vm3 для тестування. Виправлення: видалити рядок
# delimiter= або встановити delimiter=; у секції [mysql].

STUDENT_HOME="/home/student"
MY_CNF="${STUDENT_HOME}/.my.cnf"

id student &>/dev/null || useradd -m -s /bin/bash student

cat > "$MY_CNF" <<'EOF'
[mysql]
delimiter=
EOF

chown student:student "$MY_CNF"
chmod 600 "$MY_CNF"

echo "[mysql-my-cnf] ${MY_CNF} записано з поломкою delimiter="
