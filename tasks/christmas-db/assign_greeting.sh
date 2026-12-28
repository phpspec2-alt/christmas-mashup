#!/bin/bash
set -e

cd /opt/mashup/christmas

if [ -f assigned ]; then
    rm -f christmas_greetings.txt
    exit 0
fi

greeting=$(shuf -n 1 christmas_greetings.txt)
[ -n "$greeting" ]

mysql --defaults-file=./mysql.cnf --no-login-paths celebrations <<EOF
UPDATE greetings
SET message = '$greeting'
WHERE id = 5264;
EOF

touch assigned
rm -f christmas_greetings.txt

echo "Christmas greeting assigned successfully."
