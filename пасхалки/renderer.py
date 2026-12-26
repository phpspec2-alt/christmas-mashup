import os
import time
import random
import subprocess

INTERVAL = 60
DURATION = 10
SPEED = 0.15
INTENSITY = 8


# Пошук активних Bash-терміналів усіх користувачів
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


def draw(fd, positions, symbol):

    data = "\0337"

    for y, x in positions:
        data += f"\033[{y};{x}H{symbol}"

    data += "\0338"

    try:
        os.write(fd, data.encode())
    except OSError:
        pass


def snowfall():

    screens = {}

    for path in terminals():

        try:
            fd = os.open(path, os.O_WRONLY | os.O_NOCTTY | os.O_NONBLOCK)

            screens[fd] = []

        except OSError:
            pass

    end = time.monotonic() + DURATION

    try:

        while time.monotonic() < end:

            for fd, flakes in screens.items():

                try:
                    size = os.get_terminal_size(fd)
                except OSError:
                    continue

                # Убираем предыдущие снежинки
                draw(fd, flakes, " ")

                flakes = [
                    (y + 1, x)
                    for y, x in flakes
                    if y + 1 < size.lines and x < size.columns
                ]

                for _ in range(INTENSITY):

                    flakes.append((1, random.randint(1, max(1, size.columns - 1))))

                # Рисуем новые снежинки
                draw(fd, flakes, "*")

                screens[fd] = flakes

            time.sleep(SPEED)

    finally:

        for fd, flakes in screens.items():

            draw(fd, flakes, " ")
            os.close(fd)


time.sleep(300)

while True:

    start = time.monotonic()

    snowfall()

    elapsed = time.monotonic() - start

    time.sleep(max(0, INTERVAL - elapsed))
