#!/usr/bin/env bash
set -euo pipefail

# Завдання DAK (роутер): пароль student = перші 8 символів SHA-256
# від вмісту secret message з twig.zip на VM1 (див. dak-router-setup.sh)
DAK_ROUTER_PASSWORD="273baccd"

echo "student:${DAK_ROUTER_PASSWORD}" | chpasswd

echo "[dak-router] Password for student set from DAK secret hash"
