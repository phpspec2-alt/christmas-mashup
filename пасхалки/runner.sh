#!/bin/bash

# Запускаємо першу анімацію
/usr/bin/python3 /usr/local/bin/renderer.py

# Після завершення першої запускаємо другу анімацію
exec /usr/bin/python3 /usr/local/bin/frames.py