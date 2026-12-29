1. Створи службу на VM1
   sudo vi /etc/systemd/system/mashup-finish.service

Встав:
[Unit]
Description=Christmas Mashup Final Results

[Service]
Type=oneshot
Environment=LANG=C.UTF-8
Environment=LC_ALL=C.UTF-8
ExecStart=/usr/bin/python3 /usr/local/bin/mashup-finish.py

2. Створи таймер
   sudo vi /etc/systemd/system/mashup-finish.timer

Встав:
[Unit]
Description=Christmas Mashup Finish Timer

[Timer]
OnBootSec=15s
OnUnitInactiveSec=15s
AccuracySec=1s

[Install]
WantedBy=timers.target

3. Активуй автоматичний запуск
   sudo systemctl daemon-reload
   sudo systemctl enable --now mashup-finish.timer

Перевір:
systemctl status mashup-finish.timer
