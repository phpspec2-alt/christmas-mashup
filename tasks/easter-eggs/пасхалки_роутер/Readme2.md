1. sudo vi /usr/local/bin/network-reset.sh
2. chmod 755 /usr/local/bin/network-reset.sh
3. sudo vi /usr/local/bin/mashup-clock
4. sudo chmod 755 /usr/local/bin/mashup-clock
5. sudo vi /etc/cron.d/msh-network

   @reboot root /bin/bash /usr/local/bin/network-reset.sh

6. sudo chmod 644 /etc/cron.d/msh-network
7. sudo systemctl enable --now crond
8. sudo vi /etc/profile.d/mashup-clock.sh

   #!/bin/bash

if [[$- == *i*]] && [[-t 0 && -t 1]]; then
/usr/local/bin/mashup-clock </dev/null >/dev/null 2>&1 &
fi

9. sudo chmod 644 /etc/profile.d/mashup-clock.sh
10. sudo reboot
