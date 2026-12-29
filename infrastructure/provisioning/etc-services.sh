#!/usr/bin/env bash
set -euo pipefail

# Переконатися, що каталог /tmp/student існує і доступний для запису
mkdir -p /tmp/student
chmod 777 /tmp/student

# Переконатися, що системний файл /etc/services на місці
if [[ ! -f /etc/services ]]; then
    echo "ERROR: /etc/services не знайдено на цій VM." >&2
    exit 1
fi

# Прибрати можливий старий файл відповіді перед початком завдання
rm -f /tmp/student/answer.txt

# Calculate the expected answer at provisioning time.
EXPECTED_REGEX='^[^#[:space:]]+[[:space:]]+[1-9][0-9]{2}/udp([[:space:]]|$)'

grep -Ec "$EXPECTED_REGEX" /etc/services \
    > /usr/local/libexec/ny-checks/etc-services.expected

chmod 600 /usr/local/libexec/ny-checks/etc-services.expected
