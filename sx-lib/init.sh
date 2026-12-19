#!/usr/bin/env bash
# Main entry point. Source once per shell; do not export the guard.
# Set the guard only after every module loads successfully.
if [[ ${_SX_LIB_INITIALIZED:-} == 0.1.1 ]] && declare -F sx-log >/dev/null; then
    return 0
fi

SX_LIB_VERSION="0.1.1"
SX_LIB_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)" || return 1

# Explicit order: later modules depend on logging and dependency checks.
source "$SX_LIB_DIR/log.sh" || return 1
source "$SX_LIB_DIR/env.sh" || return 1
source "$SX_LIB_DIR/notify.sh" || return 1
source "$SX_LIB_DIR/ssh.sh" || return 1
source "$SX_LIB_DIR/files.sh" || return 1
source "$SX_LIB_DIR/archive.sh" || return 1
_SX_LIB_INITIALIZED="$SX_LIB_VERSION"
export -n _SX_LIB_INITIALIZED
