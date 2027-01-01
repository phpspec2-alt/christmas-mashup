Зміна ip на vm1 відмикає встановлене з'єднання ВМ1-роутер. 
Тобто заважає, як і очікувалось.

nmap -sn -PR 192.168.56.0/24
Starting Nmap 7.993 ( https://nmap.org ) at 2027-01-01 15:33 +0000
Nmap scan report for 192.168.56.92
Host is up (0.000069s latency).
Nmap done: 256 IP addresses (1 host up) scanned in 11.21 seconds


ARP, Request who-has 192.168.56.198 tell 192.168.56.57, length 28
ARP, Request who-has 192.168.56.215 tell 192.168.56.57, length 28
ARP, Request who-has 192.168.56.1 tell 192.168.56.92, length 28
ARP, Request who-has 192.168.56.2 tell 192.168.56.92, length 28


nmap не зупиняється під час сканування, якщо змінюється ip.
Просто продовжує.

Сканування відбувається за 10-40 секунд, тому зміна ip навіть щохвилинно  може бути не помічена.

student@vm1-entry:~$ ip n
192.168.56.201 dev eth1 FAILED 
10.0.2.2 dev eth0 lladdr 52:54:00:12:35:00 REACHABLE 
10.0.2.3 dev eth0 lladdr 52:54:00:12:35:00 REACHABLE 
fd17:625c:f037:2::3 dev eth0 lladdr 52:54:00:12:35:00 router STALE 
fd17:625c:f037:2::2 dev eth0 lladdr 52:54:00:12:35:00 router STALE 
fe80::2 dev eth0 lladdr 52:54:00:12:35:00 router STALE 

ip n як елемент перевірки дає підказку щодо ip router. Можна приховати.

Очікувана поведінка системи:

student@vm1-entry:~$ ping 192.168.56.201
PING 192.168.56.201 (192.168.56.201) 56(84) bytes of data.
64 bytes from 192.168.56.201: icmp_seq=1 ttl=64 time=2.08 ms
64 bytes from 192.168.56.201: icmp_seq=2 ttl=64 time=0.942 ms
64 bytes from 192.168.56.201: icmp_seq=3 ttl=64 time=1.05 ms
^C
--- 192.168.56.201 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2000ms
rtt min/avg/max/mdev = 0.942/1.358/2.080/0.512 ms

Загальний прогрес: 20% (очікуємо актуальні дані з усіх ВМ)

student@vm1-entry:~$ ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128 
eth0             UP             10.0.2.15/24 fd17:625c:f037:2:a00:27ff:fe28:7199/64 fe80::a00:27ff:fe28:7199/64 
eth1             UP             192.168.56.149/24 

Загальний прогрес: 10% (очікуємо актуальні дані з усіх ВМ)
