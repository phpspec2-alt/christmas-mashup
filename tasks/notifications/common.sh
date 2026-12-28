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
