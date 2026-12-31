#!/usr/bin/env bash
set -euo pipefail

cd "$(git rev-parse --show-toplevel)/infrastructure/box/vm3"

vagrant destroy build-vm3 -f || true
vagrant status build-vm3
vagrant up build-vm3

vagrant ssh build-vm3 -c '
  set -e
  rpm -q percona-server-server >/dev/null
  test -z "$(sudo ls -A /var/lib/mysql)"
  test ! -e /var/log/mysqld.log
  test "$(systemctl is-enabled mysqld)" = "disabled"
'

vagrant ssh build-vm3 -c 'sudo rm -f /home/vagrant/.bash_history'

vagrant halt build-vm3
vagrant package build-vm3 --output ol9-percona-mysql84.box
vagrant box add --name christmas-mashup/ol9-percona-mysql84 ol9-percona-mysql84.box --force
vagrant destroy build-vm3 -f
rm -f ol9-percona-mysql84.box
vagrant box list
