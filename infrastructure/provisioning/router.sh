#!/usr/bin/env bash
set -euo pipefail

LAB_NET1_MAC="02:00:00:00:02:01"
LAB_NET2_MAC="02:00:00:00:02:02"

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

configure_interface() {
    local mac="$1"
    local profile="$2"
    local address="$3"
    local iface

    iface=$(find_interface_by_mac "${mac}")

    nmcli connection delete "${profile}" >/dev/null 2>&1 || true

    nmcli connection add \
        type ethernet \
        con-name "${profile}" \
        ifname "${iface}" \
        ethernet.mac-address "${mac}" \
        ipv4.method manual \
        ipv4.addresses "${address}" \
        ipv4.never-default yes \
        ipv4.ignore-auto-dns yes \
        ipv6.method disabled \
        connection.autoconnect yes

    nmcli connection up "${profile}"

    echo "Configured ${profile}: ${iface} (${mac}) -> ${address}"
}

# Налаштування лабораторних мереж.
NET1_IFACE=$(find_interface_by_mac "${LAB_NET1_MAC}")
NET2_IFACE=$(find_interface_by_mac "${LAB_NET2_MAC}")

configure_interface \
    "${LAB_NET1_MAC}" \
    "mashup-lab-net1" \
    "192.168.56.201/25"

configure_interface \
    "${LAB_NET2_MAC}" \
    "mashup-lab-net2" \
    "192.168.57.1/25"

# Перевірка, що MAC відповідають різним інтерфейсам.
if [[ "${NET1_IFACE}" == "${NET2_IFACE}" ]]; then
    echo "ERROR: Обидві лабораторні мережі визначили один інтерфейс"
    exit 1
fi

# Налаштування окремих завдань для цієї ВМ
bash /vagrant/provisioning/bind-mount.sh
# Завдання DAK: пароль student на роутері
bash /vagrant/provisioning/dak-router-password.sh


# Початкові параметри мережевої поведінки Router.
cat > /etc/sysctl.d/90-christmas-mashup-router.conf <<'EOF'
net.ipv4.ip_forward = 0

net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1

net.ipv4.conf.all.arp_filter = 1
net.ipv4.conf.default.arp_filter = 1

net.ipv4.conf.all.arp_ignore = 1
net.ipv4.conf.default.arp_ignore = 1
EOF

sysctl --system

# Застосування параметрів до конкретних інтерфейсів.
for iface in "${NET1_IFACE}" "${NET2_IFACE}"; do
    sysctl -w "net.ipv4.conf.${iface}.rp_filter=1"
    sysctl -w "net.ipv4.conf.${iface}.arp_filter=1"
    sysctl -w "net.ipv4.conf.${iface}.arp_ignore=1"
done

echo
echo "=== Network interfaces ==="
ip -br address

echo
echo "=== Routing table ==="
ip route

echo
echo "=== Interface mapping ==="
echo "lab_net1: ${NET1_IFACE} (${LAB_NET1_MAC})"
echo "lab_net2: ${NET2_IFACE} (${LAB_NET2_MAC})"

# Клієнт MySQL для завдання christmas-db та mysql_my_cnf
# Клієнт MySQL має бути в образі christmas-mashup/ol9-mysql-client.
# dnf лишається запасним варіантом, але його спрацювання видно в логу.
if ! command -v mysql &>/dev/null; then
    echo "WARNING: клієнт MySQL відсутній в образі christmas-mashup/ol9-mysql-client, використовуємо fallback через dnf" >&2
    dnf install -y mysql 2>/dev/null || dnf install -y mariadb
fi
command -v mysql >/dev/null || { echo "ERROR: клієнт MySQL недоступний після fallback" >&2; exit 1; }

bash /vagrant/provisioning/mysql-my-cnf.sh

echo
echo "=== Router sysctl ==="
sysctl \
    net.ipv4.ip_forward \
    net.ipv4.conf.all.rp_filter \
    net.ipv4.conf.default.rp_filter \
    net.ipv4.conf.all.arp_filter \
    net.ipv4.conf.default.arp_filter \
    net.ipv4.conf.all.arp_ignore \
    net.ipv4.conf.default.arp_ignore

echo
echo "Router provisioning completed."

