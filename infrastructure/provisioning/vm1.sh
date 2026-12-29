#!/usr/bin/env bash
set -euo pipefail

LAB_NET1_MAC="02:00:00:00:01:01"
PROFILE="mashup-lab-net1"
ADDRESS="192.168.56.10/30"

# Пошук інтерфейсу за MAC-адресою.
find_interface_by_mac() {
    local target_mac="${1,,}"
    local iface
    local found=""

    for path in /sys/class/net/*; do
        iface="${path##*/}"

        [[ "${iface}" == "lo" ]] && continue

        local current_mac
        current_mac=$(<"${path}/address")

        if [[ "${current_mac,,}" == "${target_mac}" ]]; then
            if [[ -n "${found}" ]]; then
                echo "ERROR: MAC ${target_mac} знайдено кілька разів" >&2
                return 1
            fi

            found="${iface}"
        fi
    done

    if [[ -z "${found}" ]]; then
        echo "ERROR: Інтерфейс із MAC ${target_mac} не знайдено" >&2
        return 1
    fi

    echo "${found}"
}

LAB_IFACE=$(find_interface_by_mac "${LAB_NET1_MAC}")

# Створення профілю лабораторної мережі.
nmcli connection delete "${PROFILE}" >/dev/null 2>&1 || true

nmcli connection add \
    type ethernet \
    con-name "${PROFILE}" \
    ifname "${LAB_IFACE}" \
    ethernet.mac-address "${LAB_NET1_MAC}" \
    ipv4.method manual \
    ipv4.addresses "${ADDRESS}" \
    ipv4.never-default yes \
    ipv4.ignore-auto-dns yes \
    ipv6.method disabled \
    connection.autoconnect yes

nmcli connection up "${PROFILE}"

# Store the expected router address for the discovery checker.
printf '%s\n' '192.168.56.201' > /usr/local/libexec/ny-checks/router.expected
chmod 600 /usr/local/libexec/ny-checks/router.expected

# Налаштування під окремі завдання
bash /vagrant/provisioning/change-ip-setup.sh
bash /vagrant/provisioning/dak-router-setup.sh

echo
echo "=== VM1 network interfaces ==="
ip -br address

echo
echo "=== Routing table ==="
ip route

echo
echo "VM1 provisioning completed."

