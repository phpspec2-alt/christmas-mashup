#!/bin/bash
set -e

cd "$(dirname "$0")"

mysql --no-defaults --no-login-paths -u root -p <<EOF
SOURCE celebrations.sql;

CREATE USER IF NOT EXISTS 'dbuser'@'%'
IDENTIFIED BY 'Test123!';

GRANT SELECT ON celebrations.* TO 'dbuser'@'%';

CREATE USER IF NOT EXISTS 'greeting_init'@'localhost'
IDENTIFIED BY 'GreetingInit123!';

GRANT UPDATE (message), SELECT (id)
ON celebrations.greetings
TO 'greeting_init'@'localhost';
EOF

# Install greeting assignment files
mkdir -p /opt/mashup/christmas
chmod 700 /opt/mashup/christmas

cp assign_greeting.sh christmas_greetings.txt mysql.cnf \
    /opt/mashup/christmas/

chmod 600 /opt/mashup/christmas/mysql.cnf

# Install systemd service
cp assign-greeting.service /etc/systemd/system/
systemctl daemon-reload

echo "Christmas database setup completed."
