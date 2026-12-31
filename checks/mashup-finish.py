#!/usr/bin/env python3
# -*- coding: utf-8 -*-

import argparse
import fcntl
import json
import os
import re
import runpy
import socket
import subprocess
import tempfile
import time

from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import urlencode, urlsplit
from urllib.request import Request, urlopen

SCORE_FILE = Path("/var/lib/mashup-progress/score.json")
SCORER = Path("/usr/local/libexec/ny-checks/mashup-score.py")
STATE_DIR = Path("/var/lib/mashup-finish")

FORM_URL = "https://docs.google.com/forms/d/e/1FAIpQLSfXS4bhC1lq2UmJ73-Ng-pS9-xG0ehMv1ttnI_LFcJk1dNsuQ/formResponse"

RETRY_SECONDS = 300


# --- ЗБЕРЕЖЕННЯ РЕЗУЛЬТАТІВ ---


def save(path, data):
    fd, temp = tempfile.mkstemp(dir=path.parent, prefix=".finish-")

    try:
        with os.fdopen(fd, "w", encoding="utf-8") as output:
            json.dump(data, output, ensure_ascii=False, indent=2)
            output.flush()
            os.fsync(output.fileno())

        os.replace(temp, path)

    finally:
        if os.path.exists(temp):
            os.unlink(temp)


# --- ОТРИМАННЯ ОФІЦІЙНОГО РЕЗУЛЬТАТУ ---


def build_result(state, score):

    official = state.get("official")

    if official is None:
        return None

    start = int(state["start_epoch"])
    recorded = int(official["recorded_epoch"])
    deadline = int(state["deadline_epoch"])

    reports = state["deadline_reports"] if recorded >= deadline else state["reports"]

    points, tasks = score(reports)

    if points != official["score"]:
        raise ValueError("Official score does not match stored reports")

    passed = sum(row["status"] == "PASS" for row in tasks.values())

    return {
        "player": state["player_name"],
        "start": start,
        "elapsed": max(0, min(recorded, deadline) - start),
        "points": points,
        "verdict": official["status"],
        "passed": passed,
        "failed": len(tasks) - passed,
        "total": len(tasks),
    }


# --- СВЯТКОВЕ ОФОРМЛЕННЯ ---


def banner(result, sent=False, color=False):

    name = "".join(c for c in str(result["player"]) if c.isprintable())[:100]

    seconds = result["elapsed"]

    elapsed = (
        f"{seconds // 3600:02d}:" f"{seconds % 3600 // 60:02d}:" f"{seconds % 60:02d}"
    )

    points = result["points"]

    bar = "#" * (points // 5) + "-" * (20 - points // 5)

    headline = (
        "РІЗДВО ВРЯТОВАНО!"
        if points == 100
        else (
            "МІСІЮ ВИКОНАНО!"
            if result["verdict"] == "PASS"
            else "САНТА ДЯКУЄ ЗА ПРИГОДУ!"
        )
    )

    delivery = (
        "Результат надіслано Санті (HTTP 200)."
        if sent
        else "Результат збережено. Надсилання ще очікується."
    )

    gold = "\033[1;33m" if color else ""
    green = "\033[1;32m" if color else ""
    reset = "\033[0m" if color else ""

    return f"""
{green}                        *
                       /_\\
                      /___\\
                     /_____\\
                    /_______\\
                   /_________\\
                       |||{reset}
{gold}==================================================
              CHRISTMAS MASHUP 2027
                 {headline}
=================================================={reset}

  Учасник: {name}
  Час проходження: {elapsed}
  Віртуальні машини: VM1 + Router + VM3

  PASS: {result['passed']}  |  Не зараховано: {result['failed']}  |  Всього: {result['total']}

  [{bar}] {points}/100
  Офіційний результат: {result['verdict']}

  {delivery}

           Ho-Ho-Ho! Merry Christmas!
{gold}=================================================={reset}
"""


# --- НАДСИЛАННЯ В GOOGLE FORMS ---


def submit(result):

    fields = {
        "entry.1559048531": result["player"],
        "entry.1218383346": "ALL-VMs",
        "entry.1994590447": datetime.fromtimestamp(
            result["start"], timezone.utc
        ).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "entry.1594565609": result["elapsed"],
        "entry.1806422176": result["passed"],
        "entry.816996872": result["failed"],
        "entry.669229267": result["points"],
    }

    request = Request(
        FORM_URL,
        data=urlencode(fields).encode("utf-8"),
        headers={"Content-Type": "application/x-www-form-urlencoded"},
        method="POST",
    )

    with urlopen(request, timeout=15) as response:

        destination = urlsplit(response.geturl())

        if (
            response.status != 200
            or destination.scheme != "https"
            or destination.hostname != "docs.google.com"
            or destination.path != urlsplit(FORM_URL).path
        ):
            raise ValueError("Unexpected Google Forms response")


# --- АВТОМАТИЧНИЙ ВИВІД БЕЗ WALL ---


def announce(message):

    try:
        sessions = subprocess.check_output(
            ["/usr/bin/who"], encoding="utf-8", errors="replace", timeout=5
        )

    except (OSError, subprocess.SubprocessError) as error:

        print(f"[finish] who: {error}", flush=True)

        return False

    terminals = set()

    for line in sessions.splitlines():

        fields = line.split()

        if len(fields) >= 2 and fields[0] == "student":

            terminal = fields[1]

            if re.fullmatch(r"(pts/[0-9]+|tty[0-9]+)", terminal):

                terminals.add(terminal)

    payload = ("\n" + message + "\n").encode("utf-8")

    delivered = False

    for terminal in sorted(terminals):

        try:

            fd = os.open(
                "/dev/" + terminal,
                os.O_WRONLY | os.O_NONBLOCK | os.O_NOFOLLOW | os.O_NOCTTY,
            )

            try:

                if not os.isatty(fd):
                    continue

                remaining = memoryview(payload)

                while remaining:

                    written = os.write(fd, remaining)

                    if written <= 0:
                        raise OSError("Terminal write failed")

                    remaining = remaining[written:]

                delivered = True

            finally:

                os.close(fd)

        except OSError as error:

            print(f"[finish] {terminal}: {error}", flush=True)

    return delivered


# --- ОБРОБКА ЗАВЕРШЕННЯ КВЕСТУ ---


def process(show=False):

    if not SCORE_FILE.is_file():

        if show:
            print("Квест ще не розпочато.")

        return

    state = json.loads(SCORE_FILE.read_text(encoding="utf-8"))

    if state.get("official") is None:

        if show:
            print("Квест ще триває.")

        return

    # Використовуємо наявну систему оцінювання

    scorer = runpy.run_path(str(SCORER))["score"]

    result = build_result(state, scorer)

    path = STATE_DIR / f"result-{result['start']}.json"

    record = (
        json.loads(path.read_text(encoding="utf-8"))
        if path.exists()
        else {
            "result": result,
            "announced": False,
            "last_attempt": None,
            "sent_at": None,
        }
    )

    if record["result"] != result:

        raise ValueError("Saved official result differs; administrator review required")

    # Режим ручного перегляду без надсилання

    if show:

        print(banner(result, record["sent_at"] is not None, color=os.isatty(1)))

        return

    # Сумісність із попередньою версією надсилання

    previous = state.get("google_submission", {})

    if previous.get("submitted_epoch") and not record["sent_at"]:

        record["sent_at"] = previous["submitted_epoch"]

        save(path, record)

    now = int(time.time())

    last_attempt = record.get("last_attempt")

    # Автоматичне надсилання результатів

    if record["sent_at"] is None and (
        last_attempt is None or now - last_attempt >= RETRY_SECONDS
    ):

        record["last_attempt"] = now

        save(path, record)

        try:

            submit(result)

        except (OSError, ValueError) as error:

            print(
                f"[finish] Google submission failed; " f"retry in 5 minutes: {error}",
                flush=True,
            )

        else:

            record["sent_at"] = int(time.time())

            save(path, record)

            print("[finish] Official result sent; HTTP 200.", flush=True)

    # Одноразовий святковий вивід

    if not record["announced"]:

        if announce(banner(result, record["sent_at"] is not None, color=True)):

            record["announced"] = True

            save(path, record)


# --- ЗАПУСК ПРОГРАМИ ---


def main():

    parser = argparse.ArgumentParser()

    parser.add_argument(
        "--show", action="store_true", help="Display only; never submit"
    )

    args = parser.parse_args()

    # Працюємо лише на VM1

    if socket.gethostname().split(".")[0] != "vm1-entry":
        return

    STATE_DIR.mkdir(mode=0o700, parents=True, exist_ok=True)

    with (STATE_DIR / "finish.lock").open("a") as lock:

        fcntl.flock(lock, fcntl.LOCK_EX)

        process(args.show)


if __name__ == "__main__":
    main()
