#!/bin/bash

set -euo pipefail

ORIGINAL_IP="192.168.56.10"
ROUTER_IP="192.168.56.201"
ADDITIONAL_IP="192.168.56.205/25"

# Знаходимо інтерфейс із початковою адресою VM1.
IFACE=$(
    ip -o -4 addr show |
    awk -v ip="$ORIGINAL_IP" '
        $4 ~ ("^" ip "/") {
            print $2
            exit
        }
    '
)

if [[ -z "$IFACE" ]]; then
    echo "FAIL: Початкову адресу VM1 не знайдено."
    exit 1
fi

# Перевіряємо, що початкова адреса залишилася.
if ! ip -o -4 addr show dev "$IFACE" |
     grep -q "$ORIGINAL_IP/"; then
    echo "FAIL: Початкова IP-адреса відсутня."
    exit 1
fi

# Перевіряємо додаткову адресу.
if ! ip -o -4 addr show dev "$IFACE" |
     grep -q "$ADDITIONAL_IP"; then
    echo "FAIL: Додаткову адресу $ADDITIONAL_IP не знайдено."
    exit 1
fi

# Перевіряємо ARP/neighbor-запис маршрутизатора.
NEIGHBOR=$(
    ip neigh show to "$ROUTER_IP" dev "$IFACE"
)

if [[ -z "$NEIGHBOR" ]]; then
    echo "FAIL: Neighbor-запис маршрутизатора відсутній."
    exit 1
fi

if grep -Eq '\b(FAILED|INCOMPLETE)\b' <<< "$NEIGHBOR"; then
    echo "FAIL: ARP-запит не отримав коректної відповіді."
    exit 1
fi

if ! grep -Eq 'lladdr ([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}' <<< "$NEIGHBOR"; then
    echo "FAIL: MAC-адресу маршрутизатора не визначено."
    exit 1
fi

echo "PASS"
exit 0
