Анімація:

vi /root/renderer.py
vi /root/frames.py

керуючий скрипт для зміни пасхалок. Коли видалять процес сніг, запуститься друга:
vi /root/runner.sh

Додай скрипт у загальний каталог:

install -m 755 /root/renderer.py /usr/local/bin/renderer.py
install -m 755 /root/frames.py /usr/local/bin/frames.py
install -m 755 /root/runner.sh /usr/local/bin/runner.sh

Налаштуй cron (наприклад):
vi /etc/cron.d/batch

@reboot root /bin/bash /usr/local/bin/runner.sh

chmod 644 /etc/cron.d/batch
systemctl enable --now crond

Перезавантаж: reboot
