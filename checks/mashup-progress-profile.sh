# Show grading notifications at the next interactive Bash prompt.
[[ -n "${BASH_VERSION:-}" && $- == *i* ]] || return 0
[[ "$(id -un)" == "student" && -t 1 ]] || return 0
[[ -z "${__mashup_notify_installed:-}" ]] || return 0
__mashup_notify_installed=1

_mashup_notify() {
    local last_status=$?
    /usr/bin/mashup-progress --notify
    return "$last_status"
}

if [[ "$(declare -p PROMPT_COMMAND 2>/dev/null)" == "declare -a "* ]]; then
    PROMPT_COMMAND=(_mashup_notify "${PROMPT_COMMAND[@]}")
else
    PROMPT_COMMAND="_mashup_notify${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
fi
