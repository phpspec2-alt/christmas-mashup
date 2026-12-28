#!/usr/bin/env bash
set -euo pipefail

LAB_NET2_MAC="02:00:00:00:03:02"
PROFILE="mashup-lab-net2"
ADDRESS="192.168.57.10/25"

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

LAB_IFACE=$(find_interface_by_mac "${LAB_NET2_MAC}")

# Створення профілю лабораторної мережі.
nmcli connection delete "${PROFILE}" >/dev/null 2>&1 || true

nmcli connection add \
    type ethernet \
    con-name "${PROFILE}" \
    ifname "${LAB_IFACE}" \
    ethernet.mac-address "${LAB_NET2_MAC}" \
    ipv4.method manual \
    ipv4.addresses "${ADDRESS}" \
    ipv4.never-default yes \
    ipv4.ignore-auto-dns yes \
    ipv6.method disabled \
    connection.autoconnect yes

nmcli connection up "${PROFILE}"

echo
echo "=== VM3 network interfaces ==="
ip -br address

echo
echo "=== Routing table ==="
ip route

# Сервер MySQL (Percona) — має бути встановлений до налаштування мережі.
bash /vagrant/provisioning/mysql-server.sh

# Мережевий доступ до MySQL з роутера (TCP, не лише сокет).
MYSQL_CONF_DIR="/etc/my.cnf.d"
install -d -m 0755 "$MYSQL_CONF_DIR"
cat > "${MYSQL_CONF_DIR}/90-christmas-mashup-network.cnf" <<'EOF'
[mysqld]
bind-address = 192.168.57.10
EOF

# Відкриваємо 3306 лише для lab_net2 (роутер).
if systemctl is-active --quiet firewalld; then
    firewall-cmd --permanent --add-rich-rule='rule family="ipv4" source address="192.168.57.1" port port="3306" protocol="tcp" accept'
    firewall-cmd --reload
fi

systemctl restart mysqld

# Клієнт MySQL і навчальна поломка .my.cnf.
bash /vagrant/provisioning/mysql-my-cnf.sh

echo
echo "VM3 provisioning completed."
