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

alias ls='echo -e "\e[32m🎄 Хочеш знайти подарунок? Шукай краще! 🎁🎄\e[0m" >&2; ls'
alias clear='clear; echo -e "\e[31mВід Санти нічого не приховаєш! 🎅👀\e[0m" >&2'
alias pwd='echo -e "\e[33mТи заблукав? Навіть GPS не допоможе! 🧭🗺️\e[0m" >&2; pwd'
alias whoami='echo -e "\e[35mЕльф на випробувальному терміні 🧝🎄\e[0m" >&2; whoami'
alias df='echo -e "\e[36mМісце для подарунків ще є? 🎁📦\e[0m" >&2; df -h'
EOF
chmod 0644 /etc/profile.d/zz-christmas-mashup-aliases.sh

echo "[common] Налаштування пасхалки ps"
bash /home/vagrant/easter-ps.sh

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

if [[ "$HOST_NAME" == "vm1-entry" ]]; then

cat > /etc/profile.d/zz-christmas-mashup-start.sh <<'EOF'
#!/bin/bash

[[ $- == *i* ]] || return 0
[[ "$(id -un)" == "student" ]] || return 0
[[ -t 0 && -t 1 ]] || return 0

STATE_DIR="$HOME/.christmas-mashup"
STATE_FILE="$STATE_DIR/quest-start.tsv"

if [[ ! -s "$STATE_FILE" ]]; then

    (
        umask 077
        mkdir -p "$STATE_DIR"

        exec 9>"$STATE_DIR/start.lock"
        flock -x 9 || exit 1

        # Повторна перевірка для паралельних SSH-сесій
        [[ ! -s "$STATE_FILE" ]] || exit 0

        START_EPOCH=$(date +%s)
        START_UTC=$(date -u -d "@$START_EPOCH" \
            +"%Y-%m-%dT%H:%M:%SZ")

        trap 'printf "\n"' INT
        trap 'exit 1' HUP TERM

        clear

        printf '\033[1;32m'
        cat <<'TREE'

                    *
                   /_\
                  /___\
                 /_____\
                /_______\
               /_________\
                   |||

TREE

        printf '\033[1;33m'
        echo "=============================================="
        echo "          CHRISTMAS MASHUP 2027"
        echo "=============================================="
        printf '\033[0m\n'

        echo "Вітаємо в майстерні Санти!"
        echo "Перш ніж розпочати пригоду, представтеся."
        echo

        while true; do

            printf '\033[1;36mВаше ім’я та прізвище: \033[0m'

            if ! IFS= read -e -r PLAYER_NAME; then
                echo
                echo "Санта все ще чекає на ваше ім’я!"
                sleep 1
                continue
            fi

            PLAYER_NAME=${PLAYER_NAME//$'\t'/ }

            if [[ "$PLAYER_NAME" =~ [^[:space:]] ]]; then
                break
            fi

            echo "Без імені пригода не розпочнеться!"

        done

        printf '%s\t%s\t%s\n' \
            "$PLAYER_NAME" \
            "$START_EPOCH" \
            "$START_UTC" > "$STATE_FILE"

        printf '\n\033[1;32mВітаємо, %s!\033[0m\n' \
            "$PLAYER_NAME"

        echo "Відлік часу розпочато!"
        echo "Нехай щастить!"

    ) || exit 1

fi

IFS=$'\t' read -r \
    CHRISTMAS_MASHUP_PLAYER_NAME \
    CHRISTMAS_MASHUP_STARTED_AT_EPOCH \
    CHRISTMAS_MASHUP_STARTED_AT < "$STATE_FILE"

export CHRISTMAS_MASHUP_PLAYER_NAME
export CHRISTMAS_MASHUP_STARTED_AT_EPOCH
export CHRISTMAS_MASHUP_STARTED_AT

EOF

chmod 644 /etc/profile.d/zz-christmas-mashup-start.sh

fi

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
