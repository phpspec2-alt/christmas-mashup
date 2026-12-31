#!/usr/bin/env python3
import http.client
import ipaddress
import json
import os
from pathlib import Path
import tempfile
import time

START_FILE = Path("/home/student/.christmas-mashup/quest-start.tsv")
STATE_DIR = Path("/var/lib/mashup-progress")
RUNTIME_DIR = Path("/run/mashup-progress")
ROUTER_FILE = Path("/usr/local/libexec/ny-checks/router.expected")

DURATION = 7200
PASS_SCORE = 60
FRESH_SECONDS = 60

# Task, VM, check name, points.
TASKS = [
    ("1", "vm1", "change-ip", 15),
    ("2", "vm1", "etc-services", 10),
    ("3", "vm1", "router-discovery", 10),
    ("4", "router", "router-discovery-login", 10),
    ("5", "router", "db-access", 10),
    ("6", "router", "mysql-my-cnf", 10),
    ("7", "vm3", "christmas-db", 15),
    ("snow", "router", "easter-snow", 3),
    ("reindeer", "router", "easter-reindeer", 3),
    ("countdown", "router", "easter-countdown", 3),
    ("network-reset", "router", "easter-network-reset", 6),
    ("ip-function", "all", "ip-function", 5),
]

EXPECTED = {
    vm: {check for _, host, check, _ in TASKS if host == vm or host == "all"}
    for vm in ("vm1", "router", "vm3")
}
assert sum(points for _, _, _, points in TASKS) == 100


def parse_report(raw, vm, now):
    rows = {}
    for line in raw.decode("utf-8").splitlines():
        key, value = line.split("\t")
        if key in rows:
            raise ValueError("Duplicate report row")
        rows[key] = value
    stamp = int(rows.pop("timestamp"))
    if stamp <= 0 or stamp > now + 5:
        raise ValueError("Invalid report timestamp")
    if set(rows) != EXPECTED[vm]:
        raise ValueError("Unexpected check names")
    if not all(value in ("PASS", "FAIL", "ERROR") for value in rows.values()):
        raise ValueError("Invalid status")
    return {"timestamp": stamp, "checks": rows}


def score(reports):
    result = {}
    for task, vm, check, points in TASKS:
        if vm == "all":
            statuses = [
                reports.get(host, {}).get("checks", {}).get(check, "PENDING")
                for host in EXPECTED
            ]
            if all(value == "PASS" for value in statuses):
                status = "PASS"
            elif "FAIL" in statuses:
                status = "FAIL"
            elif "ERROR" in statuses:
                status = "ERROR"
            else:
                status = "PENDING"
        else:
            status = reports.get(vm, {}).get("checks", {}).get(check, "PENDING")
        result[task] = {"status": status, "points": points if status == "PASS" else 0,
                        "max_points": points}
    return sum(row["points"] for row in result.values()), result


def new_state(name, start):
    return {"player_name": name, "start_epoch": start,
            "deadline_epoch": start + DURATION, "reports": {},
            "deadline_reports": {}, "official": None, "completed_epoch": None}


def advance(state, incoming, now):
    if state["completed_epoch"] is not None:
        return state
    for vm, report in incoming.items():
        stamp = report["timestamp"]
        if stamp < state["start_epoch"]:
            continue
        previous = state["reports"].get(vm, {}).get("timestamp", 0)
        if stamp >= previous:
            state["reports"][vm] = report
        if state["official"] is None and stamp <= state["deadline_epoch"]:
            previous = state["deadline_reports"].get(vm, {}).get("timestamp", 0)
            if stamp >= previous:
                state["deadline_reports"][vm] = report

    total, tasks = score(state["reports"])
    fresh = all(
        0 <= now - state["reports"].get(vm, {}).get("timestamp", 0) <= FRESH_SECONDS
        for vm in EXPECTED
    )
    state["current_score"] = total
    state["tasks"] = tasks
    state["updated_epoch"] = now
    state["stale_vms"] = [
        vm for vm in EXPECTED
        if now - state["reports"].get(vm, {}).get("timestamp", 0) > FRESH_SECONDS
    ]

    if state["official"] is None and now >= state["deadline_epoch"]:
        official_score, _ = score(state["deadline_reports"])
        state["official"] = {
            "score": official_score,
            "status": "PASS" if official_score >= PASS_SCORE else "FAIL",
            "recorded_epoch": now,
        }

    if total == 100 and fresh:
        state["completed_epoch"] = now
        if state["official"] is None:
            state["official"] = {"score": 100, "status": "PASS", "recorded_epoch": now}
    return state


def fetch(router, endpoint):
    conn = http.client.HTTPConnection(router, 8765, timeout=3)
    try:
        conn.request("GET", endpoint)
        response = conn.getresponse()
        if response.status != 200:
            raise ValueError("Report unavailable")
        raw = response.read(4097)
        if len(raw) > 4096:
            raise ValueError("Report too large")
        return raw
    finally:
        conn.close()


def send_summary(router, summary):
    conn = http.client.HTTPConnection(router, 8765, timeout=3)
    try:
        data = json.dumps(summary, ensure_ascii=False).encode("utf-8")
        conn.request("POST", "/summary", body=data, headers={"Content-Type": "application/json"})
        return conn.getresponse().status == 204
    finally:
        conn.close()


def atomic_json(path, data, mode):
    fd, temp = tempfile.mkstemp(dir=path.parent, prefix=".mashup-")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as output:
            json.dump(data, output, ensure_ascii=False, indent=2)
            output.write("\n")
            output.flush()
            os.fsync(output.fileno())
        os.chmod(temp, mode)
        os.replace(temp, path)
    finally:
        if os.path.exists(temp):
            os.unlink(temp)


def main():
    STATE_DIR.mkdir(mode=0o700, parents=True, exist_ok=True)
    RUNTIME_DIR.mkdir(mode=0o755, parents=True, exist_ok=True)
    state_file = STATE_DIR / "score.json"
    if state_file.exists():
        state = json.loads(state_file.read_text(encoding="utf-8"))
    else:
        try:
            name, start, _ = START_FILE.read_text(encoding="utf-8").rstrip("\n").split("\t")
            start = int(start)
            if not name.strip() or not 0 < start <= int(time.time()):
                return
        except (OSError, ValueError):
            # The student has not started the mashup yet.
            return
        state = new_state(name, start)

    try:
        router = str(ipaddress.IPv4Address(ROUTER_FILE.read_text().strip()))
    except (OSError, ValueError):
        router = None

    if state["completed_epoch"] is None:
        incoming = {}
        try:
            incoming["vm1"] = parse_report(
                (RUNTIME_DIR / "local.tsv").read_bytes(), "vm1", int(time.time()))
        except (OSError, ValueError, KeyError):
            pass
        if router:
            for vm, endpoint in (("router", "/report"), ("vm3", "/vm3-report")):
                try:
                    incoming[vm] = parse_report(fetch(router, endpoint), vm, int(time.time()))
                except (OSError, ValueError, KeyError, http.client.HTTPException):
                    pass
        advance(state, incoming, int(time.time()))
        atomic_json(state_file, state, 0o600)

    summary = {key: state[key] for key in (
        "player_name", "start_epoch", "deadline_epoch", "current_score",
        "tasks", "updated_epoch", "stale_vms", "official", "completed_epoch")}
    atomic_json(RUNTIME_DIR / "summary.json", summary, 0o644)
    if router:
        try:
            send_summary(router, summary)
        except (OSError, http.client.HTTPException):
            # Keep the local result and retry on the next run.
            pass


if __name__ == "__main__":
    main()
