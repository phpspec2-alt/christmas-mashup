#!/usr/bin/env bash
set -euo pipefail

HOST_DIR="$1"
shift
BASE=/usr/local/libexec/ny-checks

install -d -m 700 -o root -g root "$BASE"
install -m 700 -o root -g root /home/vagrant/run-checks.sh "$BASE/run-checks.sh"
rm -f /home/vagrant/run-checks.sh

if [ "$#" -gt 0 ]; then
    install -d -m 700 -o root -g root "$BASE/$HOST_DIR"
    for check in "$@"; do
        install -m 700 -o root -g root "/home/vagrant/$check" "$BASE/$HOST_DIR/$check"
        rm -f "/home/vagrant/$check"
    done
fi

# Install the local report collector and enable its timer for the next boot.
install -m 700 -o root -g root /home/vagrant/save-report.sh "$BASE/save-report.sh"
for unit in mashup-report.service mashup-report.timer; do
    install -m 644 -o root -g root "/home/vagrant/$unit" "/etc/systemd/system/$unit"
    rm -f "/home/vagrant/$unit"
done
rm -f /home/vagrant/save-report.sh
systemctl daemon-reload
systemctl enable --now mashup-report.timer

# The grader HTTP service is reachable only on the lab-side address.
case "$HOST_DIR" in
    router) lab_address=192.168.56.201 ;;
    vm3-target) lab_address=192.168.57.10 ;;
    *) lab_address="" ;;
esac

if [[ -n "$lab_address" ]]; then
    install -m 755 -o root -g root /home/vagrant/mashup-http.py /usr/local/libexec/mashup-http.py
    install -m 644 -o root -g root /home/vagrant/mashup-http.service /etc/systemd/system/mashup-http.service
    printf 'MASHUP_BIND_ADDRESS=%s\n' "$lab_address" > /etc/mashup-http.conf
    printf 'MASHUP_ROLE=%s\n' "$HOST_DIR" >> /etc/mashup-http.conf
    chmod 600 /etc/mashup-http.conf
    rm -f /home/vagrant/mashup-http.py /home/vagrant/mashup-http.service
    systemctl daemon-reload
    systemctl enable --now mashup-http.service
fi

# The router retrieves VM3's status over the existing lab network.
if [[ "$HOST_DIR" == "router" ]]; then
    printf '%s\n' 'http://192.168.57.10:8765/report' > /etc/mashup-vm3-report.conf
    chmod 600 /etc/mashup-vm3-report.conf
fi

if [[ "$HOST_DIR" == "vm1-entry" ]]; then
    install -m 700 -o root -g root /home/vagrant/mashup-score.py "$BASE/mashup-score.py"
    rm -f /home/vagrant/mashup-score.py
fi

# Install progress display and the prompt hook on every VM.
install -m 755 -o root -g root /home/vagrant/mashup-progress.py /usr/bin/mashup-progress
install -m 644 -o root -g root /home/vagrant/mashup-progress-profile.sh /etc/profile.d/zz-christmas-mashup-progress.sh
rm -f /home/vagrant/mashup-progress.py /home/vagrant/mashup-progress-profile.sh
