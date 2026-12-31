#!/usr/bin/env bash
# збірка, package, реєстрація, перевірка до destroy
set -euo pipefail

cd "$(git rev-parse --show-toplevel)/infrastructure/box/router"

vagrant destroy build-router -f || true
vagrant up build-router

vagrant ssh build-router -c '
  set -e
  command -v mysql
  mysql --version
'

vagrant ssh build-router -c 'sudo rm -f /home/vagrant/.bash_history'

vagrant halt build-router
vagrant package build-router --output ol9-mysql-client.box
vagrant box add --name christmas-mashup/ol9-mysql-client ol9-mysql-client.box --force
vagrant destroy build-router -f
rm -f ol9-mysql-client.box
vagrant box list
