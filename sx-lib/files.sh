#!/usr/bin/env bash
# Filesystem helpers for automation scripts. All diagnostics use stderr.

# sx-ensure-dir <directory>
# Create a directory and any missing parents.
sx-ensure-dir() {
    local dir="${1:-}"
    if [[ -z "$dir" ]]; then
        sx-log error "Usage: sx-ensure-dir <directory>"
        return 1
    fi
    mkdir -p -- "$dir"
}

# Internal: wait for all files using one shared deadline.
# Delay: positive whole seconds. Timeout: nonnegative whole seconds.
# Return 124 on timeout; 0 if all paths are regular files (even if empty).
_sx-files-wait() {
    local delay="$1" limit="$2"; shift 2
    local start=$SECONDS elapsed remaining pause file missing
    # Bound integers to avoid octal interpretation and arithmetic overflow.
    if [[ ! $delay =~ ^[1-9][0-9]{0,8}$ || ! $limit =~ ^(0|[1-9][0-9]{0,8})$ ]] || (( $# == 0 )); then
        sx-log error "File wait requires a positive poll interval, a nonnegative timeout, and files"
        return 1
    fi
    for file in "$@"; do
        if [[ -z $file ]]; then sx-log error "Empty file path"; return 1; fi
    done
    while :; do
        missing=""
        for file in "$@"; do
            if [[ ! -f "$file" ]]; then missing="$file"; break; fi
        done
        [[ -n "$missing" ]] || return 0
        elapsed=$(( SECONDS - start ))
        remaining=$(( limit - elapsed ))
        if (( remaining <= 0 )); then
            sx-log error "Timed out waiting for file: $missing"
            return 124
        fi
        # Never sleep longer than the remaining deadline.
        pause=$delay
        if (( pause > remaining )); then pause=$remaining; fi
        sleep "$pause" || return "$?"
    done
}

# sx-file-wait <file> [seconds] [timeout]
# Default polling: 5 seconds. Default timeout: SX_FILE_WAIT_TIMEOUT or 300.
# A timeout of zero performs one immediate check.
sx-file-wait() {
    if [[ -z ${1:-} ]] || (( $# > 3 )); then
        sx-log error "Usage: sx-file-wait <file> [seconds] [timeout]"
        return 1
    fi
    _sx-files-wait "${2:-5}" "${3:-${SX_FILE_WAIT_TIMEOUT:-300}}" "$1"
}

# sx-files-wait <seconds> [--timeout <seconds>] <file> [file...]
# Existing positional arguments are unchanged. Use ./--timeout as a literal
# filename when it would otherwise be interpreted as the timeout option.
sx-files-wait() {
    local delay="${1:-5}" limit="${SX_FILE_WAIT_TIMEOUT:-300}"
    if (( $# == 0 )); then
        sx-log error "Usage: sx-files-wait <seconds> [--timeout <seconds>] <file> [file...]"
        return 1
    fi
    shift
    if [[ ${1:-} == --timeout ]]; then
        if (( $# < 3 )); then sx-log error "Missing timeout or file"; return 1; fi
        limit="$2"; shift 2
    fi
    _sx-files-wait "$delay" "$limit" "$@"
}

# sx-temp-dir [parent]
# Create a private temporary directory and return its path on stdout.
# The caller owns cleanup. The parent must already exist.
sx-temp-dir() {
    local parent="${1:-${TMPDIR:-/tmp}}"
    sx-require mktemp || return 1
    mktemp -d -- "${parent%/}/sx.XXXXXXXXXX"
}

# sx-temp-file [parent]
# Create a private temporary file and return its path on stdout.
sx-temp-file() {
    local parent="${1:-${TMPDIR:-/tmp}}"
    sx-require mktemp || return 1
    mktemp -- "${parent%/}/sx.XXXXXXXXXX"
}

# sx-atomic-move <source-file> <destination-file>
# Publish a regular file via rename, replacing an existing file atomically.
# Never copy across filesystems. Reject symlinks and directory targets.
# Atomic visibility is not an fsync/power-loss durability guarantee.
# Use GNU mv --no-copy if available, otherwise Python's os.replace.
sx-atomic-move() {
    local src="${1:-}" dst="${2:-}" help
    if [[ -z $src || -z $dst || ! -f $src || -L $src || -L $dst || -d $dst || ( -e $dst && ! -f $dst ) ]]; then
        sx-log error "sx-atomic-move requires regular source and destination files"
        return 1
    fi
    if [[ $src -ef $dst ]]; then sx-log error "Source and destination are the same file"; return 1; fi
    if command -v mv >/dev/null 2>&1; then
        help=$(LC_ALL=C mv --help 2>/dev/null) || help=""
        if [[ $help == *--no-copy* ]]; then
            mv --no-copy -T -- "$src" "$dst" >&2
            return "$?"
        fi
    fi
    sx-require python3 || return 1
    python3 - "$src" "$dst" <<'PY'
import os
import sys
try:
    os.replace(sys.argv[1], sys.argv[2])
except OSError as exc:
    print(f"Atomic rename failed: {exc}", file=sys.stderr)
    sys.exit(1)
PY
}
