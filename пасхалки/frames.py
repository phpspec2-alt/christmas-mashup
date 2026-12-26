#!/usr/bin/env python3

import os
import time
import signal
import subprocess

# Параметри анімації
INTERVAL = 60
DURATION = 5
SPEED = 0.15

# Зображення оленів
DEER = [
    r"          \|/                 \|/",
    r"         --Y--               --Y--",
    r"           |                   |",
    r"          /o\__               /o\__",
    r"  /\_____/    _>     /\_____/    _>",
    r"  \          /       \          /",
    r"   ||------||         ||------||",
    r"   /\      /\         /\      /\ ",
]

# Зображення Санти
SANTA = [
    r"       ___",
    r"      /___\ ",
    r"      (o o)",
    r"   ___(~~~)___",
    r"  |   SANTA   |",
    r"   \_________/",
    r"  __/_______/__",
]

# Зображення ялинки
TREE = [
    r"      *",
    r"     / \ ",
    r"    / o \ ",
    r"   / * o \ ",
    r"  / o * o \ ",
    r" / * o * o \ ",
    r"/___________\ ",
    r"     |||",
    r"  [X]   [X]",
]


# Пошук активних Bash-терміналів
def terminals():

    result = subprocess.check_output(["ps", "-eo", "tty=,comm="], text=True)

    devices = set()

    for line in result.splitlines():

        fields = line.split()

        if len(fields) != 2:
            continue

        terminal, command = fields

        if terminal.startswith("pts/") and command == "bash":

            path = "/dev/" + terminal

            if os.path.exists(path):
                devices.add(path)

    return devices


# Запис даних у термінал
def write(fd, data):

    try:
        os.write(fd, data.encode())
    except OSError:
        pass


# Показ анімації
def animate(picture, moving=True, tree=False):

    screens = {}

    for path in terminals():

        try:
            fd = os.open(path, os.O_WRONLY | os.O_NOCTTY | os.O_NONBLOCK)

            screens[fd] = []

        except OSError:
            pass

    start = time.monotonic()
    frame = 0

    try:

        while time.monotonic() - start < DURATION:

            progress = (time.monotonic() - start) / DURATION

            for fd in screens:

                try:
                    size = os.get_terminal_size(fd)
                except OSError:
                    continue

                width = size.columns - 1
                height = size.lines

                picture_width = max(len(line) for line in picture)

                # Зберігаємо позицію курсора
                data = "\0337"

                # Прибираємо попереднє зображення
                for y, x, length in screens[fd]:

                    if y <= height and x <= width:

                        data += f"\033[{y};{x}H"
                        data += " " * min(length, width - x + 1)

                screens[fd] = []

                # Розраховуємо позицію малюнка
                if moving:

                    position = int(progress * (width + picture_width)) - picture_width

                else:

                    position = (width - picture_width) // 2

                # Малюємо зображення внизу термінала
                for i, line in enumerate(picture):

                    y = max(1, height - len(picture) - 1) + i

                    if y > height:
                        break

                    # Блимання вогників ялинки
                    if tree and frame % 2 == 0:

                        line = line.replace("o", "+")

                    left = max(0, -position)
                    right = min(len(line), width - position)

                    if right <= left:
                        continue

                    visible = line[left:right]
                    x = max(1, position + 1)

                    data += f"\033[{y};{x}H"

                    # Колір ялинки
                    if tree:

                        if frame % 2 == 0:
                            data += "\033[32m"
                        else:
                            data += "\033[92m"

                    data += visible
                    data += "\033[0m"

                    screens[fd].append((y, x, len(visible)))

                # Відновлюємо позицію курсора
                data += "\0338"

                write(fd, data)

            frame += 1
            time.sleep(SPEED)

    finally:

        # Прибираємо останній кадр
        for fd, positions in screens.items():

            data = "\0337"

            for y, x, length in positions:

                data += f"\033[{y};{x}H"
                data += " " * length

            data += "\033[0m\0338"

            write(fd, data)
            os.close(fd)


# Обробка сигналу завершення
def stop(signum, frame):
    raise SystemExit


signal.signal(signal.SIGTERM, stop)


# Очікування перед першою анімацією
time.sleep(INTERVAL)

# Послідовний запуск новорічних анімацій
while True:

    for picture, moving, tree in [
        (DEER, True, False),
        (SANTA, True, False),
        (TREE, False, True),
    ]:

        start = time.monotonic()

        animate(picture, moving, tree)

        elapsed = time.monotonic() - start

        time.sleep(max(0, INTERVAL - elapsed))
