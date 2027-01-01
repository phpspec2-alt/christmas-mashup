#!/usr/bin/env bash
set -euo pipefail

install -m 755 -o root -g root /vagrant/provisioning/change-ip.sh /usr/local/bin/change-ip.sh

cat > /etc/cron.d/change-ip <<'EOF'
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
* * * * * root /usr/local/bin/change-ip.sh
EOF
chmod 644 /etc/cron.d/change-ip

systemctl enable --now crond
