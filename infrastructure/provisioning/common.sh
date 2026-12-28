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

echo "[common] Configuring colored prompt"

# Колір PS1 залежить від імені ВМ, яке передає Vagrantfile (vm1-entry, router, vm3-target)
HOST_NAME="${1:-$(hostname -s)}"

case "${HOST_NAME}" in
    vm1-entry)   PROMPT_COLOR='1;32' ;;
    router)      PROMPT_COLOR='1;33' ;;
    vm3-target)  PROMPT_COLOR='1;94' ;;
    *)           PROMPT_COLOR='1;37' ;;
esac

cat > /etc/profile.d/christmas-mashup-prompt.sh <<EOF
# Кольоровий PS1 для інтерактивних оболонок
if [[ \$- == *i* ]]; then
    if [ "\$(id -u)" -eq 0 ]; then
        PS1='\[\e[1;31m\]\u@\h\[\e[0m\]:\[\e[${PROMPT_COLOR}m\]\w\[\e[0m\]# '
    else
        PS1='\[\e[${PROMPT_COLOR}m\]\u@\h\[\e[0m\]:\[\e[1;34m\]\w\[\e[0m\]\$ '
    fi
fi
EOF
chmod 644 /etc/profile.d/christmas-mashup-prompt.sh

# Підміна утиліти ip функцією
BASHRC=/home/student/.bashrc
touch "$BASHRC"

# Видаляємо попередній блок, якщо він є (ідемпотентність)
sed -i '/^# >>> christmas-mashup ip-override >>>$/,/^# <<< christmas-mashup ip-override <<<$/d' "$BASHRC"

cat >> "$BASHRC" <<'EOF'
# >>> christmas-mashup ip-override >>>
ip() {
    if [[ $# -eq 1 ]]; then
        case "$1" in
            a)
                command ip -6 addr show
                return
                ;;
            r)
                command ip route show table local
                return
                ;;
        esac
    fi

    command ip "$@"
}
# <<< christmas-mashup ip-override <<<
EOF

chown student:student "$BASHRC"

echo "[common] Configuration completed successfully"
