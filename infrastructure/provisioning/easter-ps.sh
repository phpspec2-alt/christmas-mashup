#!/usr/bin/env bash
# Навчальна пасхалка: перевизначає ps для інтерактивних bash-сесій користувача student.
# Це не захист від навмисного обходу. Команду можна викликати через /usr/bin/ps,
# command ps або в скрипті, який не читає .bashrc. Мета: зробити пасхалку помітною,
# а не непроникною.
set -euo pipefail

BASHRC="${BASHRC:-/home/student/.bashrc}"
BEGIN_MARK="# >>> christmas-mashup: ps-easter-egg >>>"
END_MARK="# <<< christmas-mashup: ps-easter-egg <<<"

# Видаляємо попередній блок (ідемпотентність і оновлення при зміні коду)
if [[ -f "$BASHRC" ]] && grep -qF "$BEGIN_MARK" "$BASHRC"; then
    sed -i "\|$BEGIN_MARK|,\|$END_MARK|d" "$BASHRC"
fi

cat >> "$BASHRC" <<'BLOCK'
# >>> christmas-mashup: ps-easter-egg >>>
ps() {
    local arg letters="" all=1
    for arg in "$@"; do
        if [[ "$arg" =~ ^-?[aefux]+$ ]]; then
            letters+="${arg#-}"
        else
            all=0
            break
        fi
    done

    command ps "$@"
    if (( all && $# > 0 )) && [[ "$letters" == *[ae]* ]]; then
        echo -e "\e[35mНавіть тролі знають не лише одну команду! 🧌🎄\e[0m" >&2
    fi
}
# <<< christmas-mashup: ps-easter-egg <<<
BLOCK

if id student &>/dev/null; then
    chown student:student "$BASHRC"
fi

echo "[easter-ps] ps-easter-egg налаштовано у ${BASHRC}"
