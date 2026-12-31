#!/bin/bash
set -euo pipefail
umask 077

STATE_DIR=/run/mashup-progress
FINAL_DIR=/var/lib/mashup-results
FINAL_FILE="$FINAL_DIR/final.json"
REMOTE_SUMMARY=/run/mashup-summary/summary.json
SCORE_SCRIPT=/usr/local/libexec/ny-checks/mashup-score.py

install -d -m 755 "$STATE_DIR" "$FINAL_DIR"
tmp=""
trap 'if [[ -n "$tmp" ]]; then rm -f "$tmp"; fi' EXIT

# Retain a confirmed completion across reboot, separately from temporary reports.
save_final() {
    [[ -s "$FINAL_FILE" ]] && return 0

    local source="$REMOTE_SUMMARY"
    if [[ -x "$SCORE_SCRIPT" ]]; then
        source="$STATE_DIR/summary.json"
    fi
    [[ -s "$source" ]] || return 0

    /usr/bin/python3 - "$source" "$FINAL_FILE" <<'PYFINAL'
import json
import os
from pathlib import Path
import sys
import tempfile

source, destination = map(Path, sys.argv[1:])
try:
    data = json.loads(source.read_text(encoding="utf-8"))
    if (data.get("current_score") != 100
            or type(data.get("completed_epoch")) is not int
            or data.get("stale_vms")
            or not isinstance(data.get("official"), dict)):
        sys.exit(0)
except (OSError, ValueError, AttributeError):
    sys.exit(0)

fd, temporary = tempfile.mkstemp(dir=destination.parent, prefix=".final-")
try:
    with os.fdopen(fd, "w", encoding="utf-8") as output:
        json.dump(data, output, ensure_ascii=False)
        output.write("\n")
    os.chmod(temporary, 0o644)
    os.replace(temporary, destination)
finally:
    if os.path.exists(temporary):
        os.unlink(temporary)
PYFINAL
}

save_final

# After global completion, only the lightweight final-result delivery remains.
if [[ ! -s "$FINAL_FILE" ]]; then
    tmp=$(mktemp "$STATE_DIR/local.XXXXXX")
    bash /usr/local/libexec/ny-checks/run-checks.sh --report > "$tmp"
    printf 'timestamp\t%s\n' "$(date +%s)" >> "$tmp"
    chmod 644 "$tmp"
    mv -f "$tmp" "$STATE_DIR/local.tsv"
fi

# Only the router has this peer configuration.
PEER_FILE=/etc/mashup-vm3-report.conf
peer=""
if [[ -s "$PEER_FILE" ]]; then
    read -r peer < "$PEER_FILE"
fi
if [[ -n "$peer" && ! -s "$FINAL_FILE" ]]; then
    tmp=$(mktemp "$STATE_DIR/vm3.XXXXXX")

    if curl --fail --silent --connect-timeout 2 --max-time 3 \
        --noproxy '*' --max-filesize 4096 -o "$tmp" "$peer" &&
       awk -F '\t' '
           NF != 2 { bad=1 }
           $1 == "timestamp" && $2 ~ /^[0-9]+$/ { timestamps++; next }
           ($1 == "ip-function" || $1 == "christmas-db") &&
             ($2 == "PASS" || $2 == "FAIL" || $2 == "ERROR") {
               if (seen[$1]++) bad=1
               next
           }
           { bad=1 }
           END { exit (bad || timestamps != 1 || length(seen) != 2) }
       ' "$tmp"; then
        chmod 644 "$tmp"
        mv -f "$tmp" "$STATE_DIR/vm3.tsv"
    fi
fi

# The router forwards the display-only summary to VM3, retrying on outages.
summary="$REMOTE_SUMMARY"
if [[ -s "$FINAL_FILE" ]]; then
    summary="$FINAL_FILE"
fi
if [[ -n "$peer" && -s "$summary" ]]; then
    curl --fail --silent --connect-timeout 2 --max-time 3 --noproxy '*' \
        -H 'Content-Type: application/json' \
        --data-binary "@$summary" \
        "${peer%/report}/summary" >/dev/null 2>&1 || true
fi

# Only VM1 has the central score calculator.
if [[ -x "$SCORE_SCRIPT" ]]; then
    /usr/bin/python3 "$SCORE_SCRIPT"
    save_final
fi
