#!/usr/bin/env python3
import fcntl
import json
import os
from pathlib import Path
import sys
import tempfile
import time

SUMMARY_FILES = (Path("/var/lib/mashup-results/final.json"),
                 Path("/run/mashup-progress/summary.json"),
                 Path("/run/mashup-summary/summary.json"))

TITLES = {
    "1": "Мережеві пустощі тролів",
    "2": "Заплутаний список ельфів",
    "3": "Загублений роутер подарунків",
    "4": "Таємниця різдвяної вуглинки",
    "5": "Зниклий ключ від сховища",
    "6": "Зламаний помічник ельфів",
    "7": "Загублене різдвяне привітання",
    "snow": "Снігова завірюха",
    "reindeer": "Неслухняні олені",
    "countdown": "Зачарований годинник",
    "network-reset": "Загублені маршрути",
    "ip-function": "Спотворені мережеві підказки",
}


def duration(seconds):
    seconds = max(0, int(seconds))
    hours, rest = divmod(seconds, 3600)
    minutes, seconds = divmod(rest, 60)
    return f"{hours:02d}:{minutes:02d}:{seconds:02d}"


def score_line(summary):
    suffix = ""
    if summary["stale_vms"] and summary["completed_epoch"] is None:
        suffix = " (очікуємо актуальні дані з усіх ВМ)"
    return f"Загальний прогрес: {summary['current_score']}%{suffix}"


def notifications(summary, previous):
    start = summary["start_epoch"]
    if previous.get("start_epoch") != start:
        previous = {"start_epoch": start, "seen": [], "score": None,
                    "official_shown": False, "completed_shown": False}
    else:
        previous = previous.copy()
    messages = []
    seen = set(previous.get("seen", []))
    for task, title in TITLES.items():
        row = summary["tasks"][task]
        if row["status"] == "PASS" and task not in seen:
            label = f"Завдання №{task}" if task.isdigit() else "Пасхалка"
            messages.append(f"🎁 {label} — {title}: виконано! +{row['points']} балів.")
            seen.add(task)
    if messages or (previous["score"] is not None and previous["score"] != summary["current_score"]):
        messages.append(score_line(summary))
    elif previous["score"] is None and summary["current_score"] > 0:
        messages.append(score_line(summary))
    previous["seen"] = sorted(seen)
    previous["score"] = summary["current_score"]

    official = summary["official"]
    complete = summary["completed_epoch"]
    if official is not None and not previous["official_shown"]:
        if complete is None or complete > summary["deadline_epoch"]:
            messages.extend(["⏰ Дві години минули! Ельфи підбивають підсумки.",
                             f"Результат за відведений час: {official['score']}% — {official['status']}",
                             "Ви можете продовжити виконання завдань. Санта ще чекає!"])
        previous["official_shown"] = True
    if complete is not None and not previous["completed_shown"]:
        messages.extend(["🎄 Різдво врятовано! Дзвенять дзвіночки, сани готові до польоту!",
                         f"Результат: 100% — загальний час: {duration(complete - start)}",
                         f"Екзаменаційний результат: {official['score']}% — {official['status']}",
                         "Merry Christmas! 🎅"])
        previous["completed_shown"] = True
    return messages, previous


def load_summary():
    for path in SUMMARY_FILES:
        try:
            return json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            continue
    return None


def save_state(path, state):
    fd, temp = tempfile.mkstemp(dir=path.parent, prefix=".notice-")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as output:
            json.dump(state, output)
        os.replace(temp, path)
    finally:
        if os.path.exists(temp):
            os.unlink(temp)


def notify(summary):
    directory = Path.home() / ".christmas-mashup"
    directory.mkdir(mode=0o700, parents=True, exist_ok=True)
    path = directory / "notification-state.json"
    with (directory / "notification.lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return
        try:
            previous = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            previous = {}
        messages, state = notifications(summary, previous)
        if state != previous:
            save_state(path, state)
        if messages:
            print("\n" + "\n".join(messages) + "\n")


def display(summary):
    print("🎄 CHRISTMAS MASHUP — Результати")
    name = summary.get("player_name", "")
    if isinstance(name, str):
        print("Учасник: " + "".join(c for c in name if c.isprintable()))
    for task, title in TITLES.items():
        row = summary["tasks"][task]
        print(f"{title}: {row['points']}/{row['max_points']} ({row['status']})")
    print(score_line(summary))
    now = summary["completed_epoch"] or int(time.time())
    print("Витрачений час: " + duration(now - summary["start_epoch"]))
    if summary["official"] is None:
        print("Залишилося часу: " + duration(summary["deadline_epoch"] - now))
    else:
        official = summary["official"]
        print(f"Екзаменаційний результат: {official['score']}% — {official['status']}")
    if summary["completed_epoch"] is not None:
        print("🎅 Різдво врятовано! Merry Christmas!")
    elif time.time() - summary["updated_epoch"] > 60:
        print("Увага: останні результати ще не оновлено.")


def main():
    if sys.argv[1:] not in ([], ["--notify"]):
        print("Використання: mashup-progress [--notify]", file=sys.stderr)
        return 2
    silent = sys.argv[1:] == ["--notify"]
    try:
        summary = load_summary()
        if summary is None:
            if not silent:
                print("Ельфи ще збирають результати. Спробуйте трохи пізніше.")
            return 0
        if silent:
            notify(summary)
        else:
            display(summary)
    except (OSError, ValueError, KeyError, TypeError):
        if not silent:
            print("Не вдалося прочитати результати. Спробуйте трохи пізніше.")
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
