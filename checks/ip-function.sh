#!/bin/bash

# Check the persistent student configuration, without sourcing it as root.
if [[ -f /home/student/.bashrc ]] &&
    grep -Eq '^[[:space:]]*(function[[:space:]]+ip([[:space:]]*\([[:space:]]*\))?|ip[[:space:]]*\([[:space:]]*\))([[:space:]]*\{|[[:space:]]*$)' /home/student/.bashrc; then
    echo "FAIL"
    exit 1
fi

echo "PASS"
exit 0
