#!/usr/bin/env python3
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
import sys
import json
import os
import tempfile

REPORTS = {"/report": Path("/run/mashup-progress/local.tsv")}
PORT = 8765
SUMMARY = Path("/run/mashup-summary/summary.json")
MAX_SUMMARY_BYTES = 8192
WEIGHTS = {"1": 15, "2": 10, "3": 10, "4": 10, "5": 10, "6": 10,
           "7": 15, "snow": 3, "reindeer": 3, "countdown": 3,
           "network-reset": 6, "ip-function": 5}


def validate_summary(data):
    if not isinstance(data, dict):
        raise ValueError("Expected a JSON object")
    needed = {"player_name", "start_epoch", "deadline_epoch", "current_score",
              "tasks", "updated_epoch", "stale_vms", "official", "completed_epoch"}
    if set(data) != needed:
        raise ValueError("Unexpected summary fields")
    name = data["player_name"]
    if not isinstance(name, str) or not name.strip() or len(name) > 200:
        raise ValueError("Invalid participant name")
    if any(ord(c) < 32 or ord(c) == 127 for c in name):
        raise ValueError("Invalid participant name")
    for key in ("start_epoch", "deadline_epoch", "updated_epoch", "current_score"):
        if type(data[key]) is not int or data[key] < 0:
            raise ValueError("Invalid numeric field")
    if data["deadline_epoch"] != data["start_epoch"] + 7200:
        raise ValueError("Invalid deadline")
    if data["updated_epoch"] < data["start_epoch"]:
        raise ValueError("Invalid update time")
    tasks = data["tasks"]
    if not isinstance(tasks, dict) or set(tasks) != set(WEIGHTS):
        raise ValueError("Invalid tasks")
    total = 0
    for task, weight in WEIGHTS.items():
        row = tasks[task]
        if not isinstance(row, dict) or set(row) != {"status", "points", "max_points"}:
            raise ValueError("Invalid task row")
        status = row["status"]
        if status not in ("PASS", "FAIL", "ERROR", "PENDING"):
            raise ValueError("Invalid task status")
        if row["max_points"] != weight or row["points"] != (weight if status == "PASS" else 0):
            raise ValueError("Invalid task points")
        total += row["points"]
    if data["current_score"] != total:
        raise ValueError("Invalid total score")
    stale = data["stale_vms"]
    if not isinstance(stale, list) or any(vm not in ("vm1", "router", "vm3") for vm in stale):
        raise ValueError("Invalid stale VM list")
    official = data["official"]
    if official is not None:
        if not isinstance(official, dict) or set(official) != {"score", "status", "recorded_epoch"}:
            raise ValueError("Invalid official result")
        if type(official["score"]) is not int or not 0 <= official["score"] <= 100:
            raise ValueError("Invalid official score")
        if official["status"] != ("PASS" if official["score"] >= 60 else "FAIL"):
            raise ValueError("Invalid official status")
        if type(official["recorded_epoch"]) is not int or not data["start_epoch"] <= official["recorded_epoch"] <= data["updated_epoch"]:
            raise ValueError("Invalid official timestamp")
    complete = data["completed_epoch"]
    if complete is not None:
        if type(complete) is not int or not data["start_epoch"] <= complete <= data["updated_epoch"]:
            raise ValueError("Invalid completion timestamp")
        if total != 100 or stale or official is None:
            raise ValueError("Invalid completion state")


def store_summary(data):
    try:
        old = json.loads(SUMMARY.read_text(encoding="utf-8"))
        if (data["start_epoch"], data["updated_epoch"]) < (old["start_epoch"], old["updated_epoch"]):
            raise ValueError("Older summary")
    except FileNotFoundError:
        pass
    fd, temp = tempfile.mkstemp(dir=SUMMARY.parent, prefix=".summary-")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as output:
            json.dump(data, output, ensure_ascii=False)
            output.write("\n")
        os.chmod(temp, 0o644)
        os.replace(temp, SUMMARY)
    finally:
        if os.path.exists(temp):
            os.unlink(temp)


class ReportHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        report = REPORTS.get(self.path)
        if report is None:
            self.send_error(404)
            return

        try:
            data = report.read_bytes()
        except OSError:
            self.send_error(503, "Report not available")
            return

        self.send_response(200)
        self.send_header("Content-Type", "text/tab-separated-values; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_POST(self):
        if self.path != "/summary":
            self.send_error(404)
            return
        try:
            size = int(self.headers.get("Content-Length", "0"))
            if not 0 < size <= MAX_SUMMARY_BYTES:
                self.send_error(413)
                return
            if self.headers.get_content_type() != "application/json":
                self.send_error(415)
                return
            raw = self.rfile.read(size)
            if len(raw) != size:
                raise ValueError("Incomplete summary")
            data = json.loads(raw)
            validate_summary(data)
            store_summary(data)
        except (ValueError, KeyError, TypeError, UnicodeError):
            self.send_error(400, "Invalid summary")
            return
        except OSError:
            self.send_error(503, "Cannot save summary")
            return
        self.send_response(204)
        self.end_headers()

    def log_message(self, format, *args):
        pass


class ReportServer(HTTPServer):
    def get_request(self):
        connection, address = super().get_request()
        connection.settimeout(3)
        return connection, address


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[2] not in ("router", "vm3-target"):
        sys.exit("Expected lab interface IP address and VM role")
    if sys.argv[2] == "router":
        REPORTS["/vm3-report"] = Path("/run/mashup-progress/vm3.tsv")
    with ReportServer((sys.argv[1], PORT), ReportHandler) as server:
        server.serve_forever()
