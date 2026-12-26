#!/usr/bin/env bash
export LC_ALL=C

# ==============================================================================
# Загальні параметри анімацій
# ==============================================================================
INTERVAL=6           # Пауза між циклами (у секундах)
SPEED=0.15           # Затримка між кадрами (у секундах)

# Параметри снігопаду
SNOW_DURATION=10     # Тривалість одного снігопаду (у секундах)
SNOW_INTENSITY=8     # Кількість нових сніжинок за один кадр

# Параметри новорічних картинок (олені, Санта, ялинка)
FRAME_DURATION=5     # Тривалість однієї анімації (у секундах)

# ==============================================================================
# ASCII-зображення
# ==============================================================================
DEER=(
'          \|/                 \|/'
'         --Y--               --Y--'
'           |                   |'
'          /o\__               /o\__'
'  /\_____/    _>     /\_____/    _>'
'  \          /       \          /'
'   ||------||         ||------||'
'   /\      /\         /\      /\ '
)

SANTA=(
'       ___'
'      /___\ '
'      (o o)'
'   ___(~~~)___'
'  |   SANTA   |'
'   \_________/'
'  __/_______/__'
)

TREE=(
'      *'
'     / \ '
'    / o \ '
'   / * o \ '
'  / o * o \ '
' / * o * o \ '
'/___________\ '
'     |||'
'  [X]   [X]'
)

# Глобальні асоціативні масиви для відстеження координат на екранах
declare -gA snow_screens=()
declare -gA frame_screens=()

# ==============================================================================
# Допоміжні функції
# ==============================================================================

# Пошук активних Bash-терміналів усіх користувачів
get_terminals() {
    ps -eo tty=,comm= | awk '$1 ~ /^pts\// && $2 ~ /bash$/ {
        dev = "/dev/" $1
        if (system("test -e " dev) == 0) print dev
    }' | sort -u
}

# Отримання розмірів термінала (рядки стовпці)
get_size() {
    local dev="$1"
    stty -F "$dev" size 2>/dev/null
}

# Поточний час у секундах (з дробовою частиною)
now() {
    if [[ -n "${EPOCHREALTIME:-}" ]]; then
        echo "$EPOCHREALTIME"
    else
        date +%s.%N
    fi
}

# Запис даних у термінал (помилки ігноруються, якщо термінал закрився)
write_tty() {
    local dev="$1"
    local data="$2"
    printf '%s' "$data" > "$dev" 2>/dev/null || true
}

# Малювання або стирання сніжинок (координати "y;x y;x ...")
draw_snow() {
    local dev="$1"
    local symbol="$2"
    local positions="$3"

    [[ -z "$positions" ]] && return

    local data=$'\0337'
    local pos
    for pos in $positions; do
        data+=$'\033['"${pos}H${symbol}"
    done
    data+=$'\0338'

    write_tty "$dev" "$data"
}

# Повне очищення сніжинок та малюнків з усіх терміналів
cleanup_all() {
    local dev pos y x len spaces data

    for dev in "${!snow_screens[@]}"; do
        draw_snow "$dev" " " "${snow_screens[$dev]}"
    done
    snow_screens=()

    for dev in "${!frame_screens[@]}"; do
        [[ -z "${frame_screens[$dev]}" ]] && continue
        data=$'\0337'
        for pos in ${frame_screens[$dev]}; do
            IFS=':' read -r y x len <<< "$pos"
            data+=$'\033['"${y};${x}H"
            printf -v spaces '%*s' "$len" ""
            data+="$spaces"
        done
        data+=$'\033[0m\0338'
        write_tty "$dev" "$data"
    done
    frame_screens=()
}

# ==============================================================================
# Функція 1: Снігопад
# ==============================================================================
run_snowfall() {
    snow_screens=()

    local dev
    while IFS= read -r dev; do
        [[ -w "$dev" ]] && snow_screens["$dev"]=""
    done < <(get_terminals)

    [[ ${#snow_screens[@]} -eq 0 ]] && return

    local end
    end=$(awk -v n="$(now)" -v d="$SNOW_DURATION" 'BEGIN { printf "%.6f", n + d }')

    while awk -v n="$(now)" -v e="$end" 'BEGIN { exit !(n < e) }'; do
        for dev in "${!snow_screens[@]}"; do
            local size lines cols
            size=$(get_size "$dev") || continue
            [[ -z "$size" ]] && continue
            read -r lines cols <<< "$size"

            draw_snow "$dev" " " "${snow_screens[$dev]}"

            local new_flakes="" pos y x
            for pos in ${snow_screens[$dev]}; do
                y="${pos%;*}"
                x="${pos#*;}"
                y=$((y + 1))
                if (( y < lines && x < cols )); then
                    new_flakes+=" ${y};${x}"
                fi
            done

            local max_x=$(( cols > 1 ? cols - 1 : 1 ))
            local i rand_x
            for (( i = 0; i < SNOW_INTENSITY; i++ )); do
                rand_x=$(( RANDOM % max_x + 1 ))
                new_flakes+=" 1;${rand_x}"
            done

            draw_snow "$dev" "*" "$new_flakes"
            snow_screens["$dev"]="$new_flakes"
        done

        sleep "$SPEED"
    done

    cleanup_all
}

# ==============================================================================
# Функція 2: Анімація малюнка (олені / Санта / ялинка)
# ==============================================================================
run_frame() {
    local pic_name="$1"
    local moving="$2"
    local tree="$3"

    local -n picture="$pic_name"
    frame_screens=()

    local dev
    while IFS= read -r dev; do
        [[ -w "$dev" ]] && frame_screens["$dev"]=""
    done < <(get_terminals)

    [[ ${#frame_screens[@]} -eq 0 ]] && return

    local pic_width=0 line
    for line in "${picture[@]}"; do
        (( ${#line} > pic_width )) && pic_width=${#line}
    done
    local pic_height=${#picture[@]}

    local start end frame=0
    start=$(now)
    end=$(awk -v s="$start" -v d="$FRAME_DURATION" 'BEGIN { printf "%.6f", s + d }')

    while true; do
        local current
        current=$(now)

        awk -v c="$current" -v e="$end" 'BEGIN { exit !(c < e) }' || break

        local progress
        progress=$(awk -v c="$current" -v s="$start" -v d="$FRAME_DURATION" 'BEGIN { print (c - s) / d }')

        for dev in "${!frame_screens[@]}"; do
            local size height cols width
            size=$(get_size "$dev") || continue
            [[ -z "$size" ]] && continue
            read -r height cols <<< "$size"
            width=$(( cols - 1 ))

            local data=$'\0337'

            local pos y x len spaces
            for pos in ${frame_screens[$dev]}; do
                IFS=':' read -r y x len <<< "$pos"
                if (( y <= height && x <= width )); then
                    local clear_len=$(( width - x + 1 ))
                    (( len < clear_len )) && clear_len=$len
                    printf -v spaces '%*s' "$clear_len" ""
                    data+=$'\033['"${y};${x}H${spaces}"
                fi
            done

            frame_screens["$dev"]=""
            local new_positions=""

            local position
            if (( moving == 1 )); then
                position=$(awk -v p="$progress" -v w="$width" -v pw="$pic_width" '
                    BEGIN { print int(p * (w + pw)) - pw }
                ')
            else
                position=$(( (width - pic_width) / 2 ))
            fi

            local i base_y line_text left right vis_len visible draw_x
            base_y=$(( height - pic_height - 1 ))
            (( base_y < 1 )) && base_y=1

            for (( i = 0; i < pic_height; i++ )); do
                y=$(( base_y + i ))
                (( y > height )) && break

                line_text="${picture[$i]}"

                if (( tree == 1 && frame % 2 == 0 )); then
                    line_text="${line_text//o/+}"
                fi

                left=$(( -position ))
                (( left < 0 )) && left=0

                right=$(( width - position ))
                (( right > ${#line_text} )) && right=${#line_text}

                (( right <= left )) && continue

                vis_len=$(( right - left ))
                visible="${line_text:left:vis_len}"

                draw_x=$(( position + 1 ))
                (( draw_x < 1 )) && draw_x=1

                data+=$'\033['"${y};${draw_x}H"

                if (( tree == 1 )); then
                    if (( frame % 2 == 0 )); then
                        data+=$'\033[32m'
                    else
                        data+=$'\033[92m'
                    fi
                fi

                data+="${visible}"$'\033[0m'
                new_positions+=" ${y}:${draw_x}:${vis_len}"
            done

            frame_screens["$dev"]="$new_positions"

            data+=$'\0338'
            write_tty "$dev" "$data"
        done

        frame=$(( frame + 1 ))
        sleep "$SPEED"
    done

    cleanup_all
}

# ==============================================================================
# Головний цикл
# ==============================================================================

trap 'cleanup_all; exit 0' INT TERM

sleep "$INTERVAL"

while true; do
    for item in "SNOW" "DEER 1 0" "SNOW" "SANTA 1 0" "SNOW" "TREE 0 1"; do
        cycle_start=$(now)

        if [[ "$item" == "SNOW" ]]; then
            run_snowfall
        else
            read -r pic moving tree <<< "$item"
            run_frame "$pic" "$moving" "$tree"
        fi

        sleep_time=$(awk -v s="$cycle_start" -v n="$(now)" -v i="$INTERVAL" '
            BEGIN {
                diff = i - (n - s)
                print (diff > 0 ? diff : 0)
            }
        ')

        sleep "$sleep_time"
    done
done
