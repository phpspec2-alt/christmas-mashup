#!/usr/bin/env bash
set -uo pipefail

BASE_DIR=/usr/local/libexec/ny-checks
HOST_DIR="$BASE_DIR/$(hostname -s)"
status=0
mode="${1:-}"

if [[ -n "$mode" && "$mode" != "--report" ]] || [[ $# -gt 1 ]]; then
    echo "Usage: $0 [--report]" >&2
    exit 2
fi

shopt -s nullglob
checks=("$HOST_DIR"/*.sh)
shopt -u nullglob

if [ "${#checks[@]}" -eq 0 ]; then
    [[ "$mode" == "--report" ]] || echo "Для цієї ВМ ($(hostname -s)) перевірок немає."
    exit 0
fi

for check in "${checks[@]}"; do
    name=$(basename "$check" .sh)
    if [[ "$mode" == "--report" ]]; then
        if timeout 10 bash "$check" >/dev/null 2>&1; then
            result=PASS
        else
            rc=$?
            if [[ "$rc" -eq 1 ]]; then
                result=FAIL
            else
                result=ERROR
            fi
        fi
        printf '%s\t%s\n' "$name" "$result"
        continue
    fi

    if timeout 10 bash "$check"; then
        echo "$name: PASS"
    else
        echo "$name: FAIL"
        status=1
    fi
done

exit $status
