#!/usr/bin/env bash
# Environment loading and dependency checks.

# sx-env [file]
# Source a TRUSTED shell file, exporting assignments to child processes.
# Restore allexport to its original state and return source's exit status.
# This is not a dotenv parser or a transaction: earlier assignments survive
# a failure, and arbitrary code in the file can modify the calling shell.
sx-env() {
    local _sx_env_file="${1:-.env}" _sx_env_status=0 _sx_env_export=0
    if [[ ! -f "$_sx_env_file" || ! -r "$_sx_env_file" ]]; then
        sx-log error "Environment file not readable: $_sx_env_file"
        return 1
    fi
    # Prevent Bash's source from searching PATH for a bare filename.
    [[ $_sx_env_file == */* ]] || _sx_env_file="./$_sx_env_file"
    [[ $- == *a* ]] && _sx_env_export=1
    set -a
    # Conditional execution lets us restore allexport even on failure.
    # As with any conditional source, errexit is suppressed inside the file.
    source "$_sx_env_file" || _sx_env_status=$?
    if (( _sx_env_export )); then set -a; else set +a; fi
    return "$_sx_env_status"
}

# sx-require <command> [command...]
# Report every missing command; return 1 if any check fails.
sx-require() {
    local _sx_req_command _sx_req_status=0
    if (( $# == 0 )); then
        sx-log error "Usage: sx-require <command> [command...]"
        return 1
    fi
    for _sx_req_command in "$@"; do
        if [[ -z $_sx_req_command ]] || ! command -v -- "$_sx_req_command" >/dev/null 2>&1; then
            sx-log error "Required command not found: $_sx_req_command"
            _sx_req_status=1
        fi
    done
    return "$_sx_req_status"
}

# sx-require-var <variable-name> [variable-name...]
# Check nonempty scalar shell variables (not necessarily exported).
# Validate identifiers before indirect expansion; never print values.
sx-require-var() {
    local _sx_req_name _sx_req_status=0
    if (( $# == 0 )); then
        sx-log error "Usage: sx-require-var <variable-name> [variable-name...]"
        return 1
    fi
    for _sx_req_name in "$@"; do
        if [[ ! $_sx_req_name =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ || $_sx_req_name == _sx_req_* ]]; then
            sx-log error "Invalid or reserved variable name: $_sx_req_name"
            _sx_req_status=1
        elif [[ -z ${!_sx_req_name:-} ]]; then
            sx-log error "Required variable is not set: $_sx_req_name"
            _sx_req_status=1
        fi
    done
    return "$_sx_req_status"
}
