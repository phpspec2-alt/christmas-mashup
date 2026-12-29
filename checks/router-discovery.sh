#!/usr/bin/env bash
set -uo pipefail

ROUTER_IP="192.168.56.201"
LAB_MAC="02:00:00:00:01:01"

iface=""
for path in /sys/class/net/*; do
    if [[ "$(cat "$path/address" 2>/dev/null)" == "$LAB_MAC" ]]; then
        iface="${path##*/}"
        break
    fi
done
[[ -n "$iface" ]] || { echo "FAIL"; exit 1; }

has_lab_address=0
while read -r _ _ _ addr _; do
    ip_only="${addr%/*}"
    IFS=. read -r a b c d <<< "$ip_only"
    if [[ "$a.$b.$c" == "192.168.56" ]] && (( d >= 129 && d <= 254 )) && [[ "$ip_only" != "$ROUTER_IP" ]]; then
        has_lab_address=1
        break
    fi
done < <(ip -o -4 addr show dev "$iface")
(( has_lab_address )) || { echo "FAIL"; exit 1; }

neigh_state=$(ip neigh show dev "$iface" to "$ROUTER_IP" | awk '{print $NF}' | head -n1)
case "$neigh_state" in
    REACHABLE|STALE|DELAY|PROBE) echo "PASS"; exit 0 ;;
    *) echo "FAIL"; exit 1 ;;
esac
