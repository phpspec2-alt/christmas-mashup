#!/usr/bin/env bash
# Тест checks/router-discovery.sh на VM1.
# Запускати з хоста, з кореня репозиторію: bash tests/router-discovery-test.sh
# Не виконує provisioning, тож стан між кейсами зберігається.
set -uo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT" || exit 2

VM="vm1"
IFACE_MAC="02:00:00:00:01:01"
CHECK="/usr/local/libexec/ny-checks/vm1-entry/router-discovery.sh"
ADDR_OK="192.168.56.205/25"
ADDR_OUT="192.168.56.50/30"
ROUTER="192.168.56.201"

commit=$(git rev-parse --short HEAD 2>/dev/null || echo "unknown")
date_utc=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
failures=0

# Виконати команду на VM1 від root, повернути її stdout і exit-код.
on_vm() {
    (cd "$REPO_ROOT/infrastructure" && vagrant ssh "$VM" -c "$1") 2>&1 | tr -d '\r'
}

# Визначити ім'я інтерфейсу за MAC на VM1.
iface=$(on_vm "for p in /sys/class/net/*; do [ \"\$(cat \$p/address)\" = '$IFACE_MAC' ] && basename \$p; done" | tr -d '\r' | tail -n1)
if [[ -z "$iface" ]]; then
    echo "Не знайдено інтерфейс з MAC $IFACE_MAC на $VM" >&2
    exit 2
fi

# run_case <назва> <очікуваний exit> <команда підготовки на VM>
run_case() {
    local name="$1" expected="$2" prep="$3"
    local out rc
    out=$(on_vm "sudo ip addr flush dev $iface scope global 2>/dev/null; sudo ip addr add 192.168.56.10/30 dev $iface 2>/dev/null; $prep; sudo bash $CHECK; echo \"exit=\$?\"")
    rc=$(sed -n 's/^exit=//p' <<< "$out" | tail -n1 | tr -d '[:space:]')
    local verdict="OK"
    if [[ "$rc" != "$expected" ]]; then
        verdict="ПОМИЛКА"
        failures=$((failures + 1))
    fi
    printf '%-28s очікувано exit=%s, факт exit=%s  [%s]\n' "$name" "$expected" "$rc" "$verdict"
    results+=("| $name | $expected | ${rc:-?} | $verdict |")
}

results=()
echo "Коміт: $commit  Час (UTC): $date_utc  Інтерфейс: $iface"
echo

run_case "1. без адреси з /25"       1 "true"
run_case "2. /25 + ARP пройшов"      0 "sudo ip addr add $ADDR_OK dev $iface; ping -c 2 $ROUTER >/dev/null"
run_case "3. адреса поза /25"        1 "sudo ip addr add $ADDR_OUT dev $iface"
run_case "4. /25, ARP-запису немає"  1 "sudo ip addr add $ADDR_OK dev $iface; sudo ip neigh flush dev $iface"

# Прибрати тестові адреси, залишивши початкову 192.168.56.10/30.
on_vm "sudo ip addr flush dev $iface scope global; sudo ip addr add 192.168.56.10/30 dev $iface" >/dev/null

echo
echo "Підсумок: $((4 - failures))/4 OK"

mkdir -p "$REPO_ROOT/docs/test-results"

# Таблиця в markdown для вставки в тіло коміту або журнал.
{
    echo "Тест router-discovery.sh, коміт $commit, $date_utc"
    echo
    echo "| Кейс | Очікувано exit | Факт exit | Результат |"
    echo "|---|---|---|---|"
    printf '%s\n' "${results[@]}"
} > "$REPO_ROOT/docs/test-results/router-discovery.md"


[[ $failures -eq 0 ]]
