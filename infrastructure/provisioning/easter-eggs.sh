#!/usr/bin/env bash
set -euo pipefail

SRC=/home/vagrant/easter-eggs

install -m 755 "$SRC/renderer.py"      /usr/local/bin/renderer.py
install -m 755 "$SRC/frames.py"        /usr/local/bin/frames.py
install -m 755 "$SRC/runner.sh"        /usr/local/bin/runner.sh
install -m 755 "$SRC/network-reset.sh" /usr/local/bin/network-reset.sh
install -m 755 "$SRC/mashup-clock"     /usr/local/bin/mashup-clock

echo '@reboot root /bin/bash /usr/local/bin/runner.sh' > /etc/cron.d/batch
chmod 644 /etc/cron.d/batch

echo '@reboot root /bin/bash /usr/local/bin/network-reset.sh' > /etc/cron.d/msh-network
chmod 644 /etc/cron.d/msh-network

cat > /etc/profile.d/mashup-clock.sh <<'EOF'
#!/bin/bash
if [[ $- == *i* && -t 0 && -t 1 ]]; then
    /usr/local/bin/mashup-clock </dev/null >/dev/null 2>&1 &
fi
EOF
chmod 644 /etc/profile.d/mashup-clock.sh

systemctl enable --now crond
