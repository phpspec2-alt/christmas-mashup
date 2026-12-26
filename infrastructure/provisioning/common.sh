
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

echo "[common] Configuration completed successfully"

