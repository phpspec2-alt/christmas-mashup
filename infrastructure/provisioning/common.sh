#!/usr/bin/env bash
set -euo pipefail

# Користувач квесту
STUDENT_USER="student"
STUDENT_PASSWORD="student"

echo "[common] Creating user: ${STUDENT_USER}"

# Створення користувача, якщо він ще не існує
if ! id "${STUDENT_USER}" &>/dev/null; then
    useradd --create-home --shell /bin/bash "${STUDENT_USER}"
fi

# Додавання до групи адміністраторів
usermod -aG wheel "${STUDENT_USER}"

# Встановлення пароля
echo "${STUDENT_USER}:${STUDENT_PASSWORD}" | chpasswd

echo "[common] Configuring SSH password authentication"

# Окремий файл конфігурації SSH
install -d -m 0755 /etc/ssh/sshd_config.d

cat > /etc/ssh/sshd_config.d/00-christmas-mashup.conf <<'EOF'
PasswordAuthentication yes
KbdInteractiveAuthentication yes
PubkeyAuthentication yes
PermitRootLogin no
EOF

# Перевірка конфігурації перед застосуванням
sshd -t

# Увімкнення SSH-сервера
systemctl enable --now sshd
systemctl reload sshd

# --- [НОВОРІЧНІ АЛІАСИ] ---
# Повідомлення йдуть у stderr, щоб не ламати пайпи та перенаправлення.
cat > /etc/profile.d/zz-christmas-mashup-aliases.sh <<'EOF'
# Новорічні аліаси (лише для student в інтерактивних сесіях)
[[ $- == *i* && "$(id -un)" == "student" ]] || return 0

alias ls='echo "Хочеш знайти подарунок? Шукай краще!" >&2; ls'
alias clear='clear; echo "Від Санти нічого не приховаєш!" >&2'
alias pwd='echo "Ти заблукав? Навіть GPS не допоможе!" >&2; pwd'
alias whoami='echo "Ельф на випробувальному терміні" >&2; whoami'
alias df='echo "Місце для подарунків ще є?" >&2; df -h'
EOF
chmod 0644 /etc/profile.d/zz-christmas-mashup-aliases.sh

echo "[common] Налаштування пасхалки ps"
bash /vagrant/provisioning/easter-ps.sh

echo "[common] Configuration completed successfully"

