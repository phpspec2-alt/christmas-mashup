#!/bin/bash

INTERVAL=300
COUNTDOWN=60

INTERFACES=(eth1 eth2)

DEADLINE="/run/mashup-network-reset/deadline"

mkdir -p /run/mashup-network-reset

cleanup() {
    rm -f "$DEADLINE"
}

trap cleanup EXIT
trap 'exit 0' TERM INT

NEXT_RESET=$((SECONDS + INTERVAL))

while true; do

    WAIT=$((NEXT_RESET - SECONDS - COUNTDOWN))

    if (( WAIT > 0 )); then
        sleep "$WAIT"
    fi

    echo "$(($(date +%s) + COUNTDOWN))" > "$DEADLINE"

  


    WAIT=$((NEXT_RESET - SECONDS))

    if (( WAIT > 0 )); then
        sleep "$WAIT"
    fi

    nmcli con reload

    for IFACE in "${INTERFACES[@]}"; do

        UUID=$(nmcli -t -f UUID,DEVICE con show --active |
            awk -F: -v iface="$IFACE" '$2 == iface {print $1; exit}')

        if [[ -n "$UUID" ]]; then

            nmcli --wait 30 con up uuid "$UUID" ifname "$IFACE"

        fi

    done

    rm -f "$DEADLINE"

    NEXT_RESET=$((NEXT_RESET + INTERVAL))

done