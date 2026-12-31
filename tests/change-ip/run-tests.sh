#!/usr/bin/env bash
# Запускати на хості з кореня репозиторію: bash tests/change-ip/run-tests.sh
# Сценарії: tests/change-ip/SCENARIOS.md
# Перед кожним кейсом скрипт сам приводить VM1 у потрібний стан.
# Після серії видаляє тестові файли і запускає crond, тобто VM1 не відповідає
# стану реального завдання; для його відновлення: vagrant provision vm1.
set -uo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT/infrastructure" || exit 2

VM="vm1"
CHECK="/usr/local/libexec/ny-checks/vm1-entry/change-ip.sh"
SCRIPT="/usr/local/bin/change-ip.sh"
CRON="/etc/cron.d/change-ip"

RESULTS_DIR="$REPO_ROOT/tests/change-ip/results"
mkdir -p "$RESULTS_DIR"

commit=$(git -C "$REPO_ROOT" rev-parse --short HEAD 2>/dev/null || echo "unknown")
ts=$(date -u +%Y%m%dT%H%M%SZ)
date_utc=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
out="$RESULTS_DIR/${ts}_${commit}.md"
failures=0

# Виконати команду на VM1 від root.
on_vm() {
    vagrant ssh "$VM" -c "sudo bash -c '$1'" 2>&1 | tr -d '\r'
}

# Записати вміст у файл на VM1 без проблем з лапками й спецсимволами.
# $1 вміст, $2 шлях на VM1, $3 права
on_vm_write() {
    local data
    data=$(printf '%s' "$1" | base64 -w0)
    on_vm "echo $data | base64 -d > $2 && chmod $3 $2"
}

# Привести VM1 у стан кейсу. $1 crond, $2 файл, $3 cron
setup() {
    local crond="$1" file="$2" cron="$3"

    case "$crond" in
        run)  on_vm "systemctl start crond" >/dev/null ;;
        stop) on_vm "systemctl stop crond" >/dev/null ;;
    esac

    on_vm "rm -f $SCRIPT $CRON" >/dev/null

    case "$file" in
        present) on_vm_write $'#!/bin/bash\nexit 0' "$SCRIPT" 755 ;;
        noexec)  on_vm_write $'#!/bin/bash\nexit 0' "$SCRIPT" 644 ;;
    esac

    case "$cron" in
        active)    on_vm_write "*/10 * * * * root $SCRIPT" "$CRON" 644 ;;
        commented) on_vm_write "#*/10 * * * * root $SCRIPT" "$CRON" 644 ;;
    esac
}

# № | crond | файл | cron | очікувано
CASES=(
    "1|stop|present|active|FAIL"
    "2|run|present|active|FAIL"
    "3|run|present|commented|PASS"
    "4|run|absent|active|PASS"
    "5|run|noexec|active|PASS"
    "6|run|present|absent|PASS"
)

rows=()
echo "Коміт: $commit  Час (UTC): $date_utc"
echo

for c in "${CASES[@]}"; do
    IFS='|' read -r n crond file cron exp <<< "$c"
    setup "$crond" "$file" "$cron"

    raw=$(on_vm "bash $CHECK 2>/dev/null")
    got=$(sed -n 's/^\(PASS\|FAIL\).*/\1/p' <<< "$raw" | tail -n1)
    [[ -z "$got" ]] && got="?"

    st="OK"
    if [[ "$got" != "$exp" ]]; then
        st="ПОМИЛКА"
        failures=$((failures + 1))
    fi
    printf 'Кейс %s: очікувано %s, факт %s  [%s]\n' "$n" "$exp" "$got" "$st"
    rows+=("| $n | $crond | $file | $cron | $exp | $got | $st |")
done

# Прибрати тестові файли і повернути crond
on_vm "systemctl start crond; rm -f $SCRIPT $CRON" >/dev/null

total=${#CASES[@]}
ok=$((total - failures))

{
    echo "# Результати тестування: change-ip.sh"
    echo
    echo "Дата (UTC): $date_utc"
    echo "Коміт: $commit"
    echo
    echo "| # | crond | файл | cron | очікувано | факт | статус |"
    echo "|---|---|---|---|---|---|---|"
    printf '%s\n' "${rows[@]}"
    echo
    echo "Підсумок: $ok/$total OK"
} > "$out"

echo
echo "Підсумок: $ok/$total OK"
echo "Результат збережено: ${out#"$REPO_ROOT"/}"

[[ $failures -eq 0 ]]
