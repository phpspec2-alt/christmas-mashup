#!/usr/bin/env bash
set -euo pipefail

# Інтерфейс Ethernet 1 визначається за MAC-адресою (NAT-інтерфейс Vagrant не чіпаємо)
LAB_MAC="02:00:00:00:01:01"
SUBNET_PREFIX="192.168.56"
# Адреси вузлів лабораторії, які не можна займати випадково
RESERVED=(0 1 10 20 100 201 205 255)

IFACE=""
for path in /sys/class/net/*; do
    iface="${path##*/}"
    [[ "${iface}" == "lo" ]] && continue
    if [[ "$(<"${path}/address")" == "${LAB_MAC}" ]]; then
        IFACE="${iface}"
        break
    fi
done
[[ -n "${IFACE}" ]] || { echo "change-ip: інтерфейс з MAC ${LAB_MAC} не знайдено" >&2; exit 1; }

# Вибір випадкового октету, якого немає в списку зарезервованих
while true; do
    OCTET=$(( RANDOM % 253 + 2 ))   # 2..254
    skip=0
    for r in "${RESERVED[@]}"; do
        [[ "${OCTET}" -eq "${r}" ]] && { skip=1; break; }
    done
    [[ "${skip}" -eq 0 ]] && break
done

# Прибираємо лише адреси з підмережі лабораторії, решту не чіпаємо
while read -r addr; do
    ip addr del "${addr}" dev "${IFACE}"
done < <(ip -o -4 addr show dev "${IFACE}" | awk -v p="${SUBNET_PREFIX}." '$4 ~ "^"p {print $4}')

ip addr add "${SUBNET_PREFIX}.${OCTET}/24" dev "${IFACE}"
