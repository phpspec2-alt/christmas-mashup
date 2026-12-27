#!/usr/bin/env bash
set -uo pipefail

# Перевірка: student увійшов на router з vm1 (lab_net1, 192.168.56.128/25),
# а не через NAT (10.0.2.2) і не з інших адрес.

in_lab_net1() {
    local ip="$1"
    local IFS=.
    read -r a b c d <<< "$ip"
    [[ "$a.$b.$c" == "192.168.56" ]] && (( d >= 129 && d <= 254 ))
}

BOOT_TIME=$(who -b | awk '{print $3, $4}')

while read -r _ _ src _; do
    src="${src//[()]/}"
    [[ "$src" =~ ^[0-9.]+$ ]] || continue
    if in_lab_net1 "$src"; then
        echo "PASS"
        exit 0
    fi
done < <(last -i student --since "$BOOT_TIME" 2>/dev/null | awk '$1 == "student"')

echo "FAIL: Вхід student з vm1 не зафіксовано."
exit 1
