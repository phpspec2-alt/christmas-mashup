#!/usr/bin/env bash
set -euo pipefail

# Архів із секретом: постійне місце, переживає перезавантаження
TWIG_DIR="/var/lib/mashup"
SECRET_DIR="$(mktemp -d)"
mkdir -p "${TWIG_DIR}"

# Структура twig/2a/ всередині архіву
mkdir -p "${SECRET_DIR}/twig/2a" "${SECRET_DIR}/twig/0a" "${SECRET_DIR}/twig/0b"
printf '%s' 'PHP placeholder' > "${SECRET_DIR}/twig/2a/2a1671e6192004ebdfd14d3b473c12cb.php"
# Без завершального \n: хеш 273baccd відповідає саме цьому вмісту
printf '%s' 'Mary X-mas and happy new year' > "${SECRET_DIR}/twig/2a/secret message"

# Архів створюємо стандартним Python (присутній в образі), без додаткових пакетів
rm -f "${TWIG_DIR}/twig.zip"
(cd "${SECRET_DIR}" && python3 -m zipfile -c "${TWIG_DIR}/twig.zip" twig)
rm -rf "${SECRET_DIR}"

# Обманка для студента
install -d -m 755 -o student -g student /home/student
printf 'decoy\n' | gzip > /home/student/7-zip.gz
chown student:student /home/student/7-zip.gz
