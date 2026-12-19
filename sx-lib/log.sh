#!/usr/bin/env bash
# Diagnostics go exclusively to stderr, leaving stdout available for data.
# SX_LOG_LEVEL: debug, info (default), warn, error, quiet.
# SX_LOG_TIMESTAMP=1 adds a UTC timestamp to sx-log messages.
# NO_COLOR disables ANSI colors. Terminal detection occurs at call time.

# Internal: assign colors to dynamically scoped local variables.
_sx-log-colors() {
    SX_RESET="" SX_BOLD="" SX_RED="" SX_GREEN="" SX_YELLOW="" SX_BLUE="" SX_CYAN=""
    if [[ -t 2 && -z ${NO_COLOR:-} ]]; then
        SX_RESET=$'\033[0m' SX_BOLD=$'\033[1m' SX_RED=$'\033[31m'
        SX_GREEN=$'\033[32m' SX_YELLOW=$'\033[33m' SX_BLUE=$'\033[34m' SX_CYAN=$'\033[36m'
    fi
}

# Preserve the original color variables for scripts that reference them.
# Logging functions still calculate their own colors at call time.
_sx-log-colors

# Internal: convert level to threshold. Unknown message levels use INFO rank.
_sx-log-rank() {
    case "$1" in
        debug) printf 10 ;;
        info|ok|success) printf 20 ;;
        warn|warning) printf 30 ;;
        error|err) printf 40 ;;
        quiet) printf 50 ;;
        *) printf 20 ;;
    esac
}

# sx-log <level> <message...>
# Filter by minimum severity. Custom labels remain supported at INFO rank.
sx-log() {
    local level="${1:-info}" color label stamp="" rank minimum
    local SX_RESET SX_BOLD SX_RED SX_GREEN SX_YELLOW SX_BLUE SX_CYAN
    shift || true

    rank=$(_sx-log-rank "$level")

    minimum=$(_sx-log-rank "${SX_LOG_LEVEL:-info}")

    (( rank >= minimum && minimum < 50 )) || return 0

    _sx-log-colors

    case "$level" in
        debug) color="$SX_CYAN"; label="DEBUG" ;;
        info) color="$SX_BLUE"; label="INFO" ;;
        ok|success) color="$SX_GREEN"; label=" OK " ;;
        warn|warning) color="$SX_YELLOW"; label="WARN" ;;
        error|err) color="$SX_RED"; label="ERR " ;;
        *) color="$SX_CYAN"; label="$level" ;;
    esac

    if [[ ${SX_LOG_TIMESTAMP:-0} == 1 ]]; then
        stamp=$(TZ=UTC date '+%Y-%m-%dT%H:%M:%SZ') || return 1
        stamp+=" "
    fi
    printf '%s%s[%s]%s %s\n' "$stamp" "${color}${SX_BOLD}" "$label" "$SX_RESET" "$*" >&2
}

# Headers and banners are INFO-level diagnostics, without timestamps.
sx-header() {
    local SX_RESET SX_BOLD SX_RED SX_GREEN SX_YELLOW SX_BLUE SX_CYAN
    (( $(_sx-log-rank "${SX_LOG_LEVEL:-info}") <= 20 )) || return 0
    _sx-log-colors
    printf '\n%s%s== %s ==%s\n\n' "$SX_BOLD" "$SX_CYAN" "$*" "$SX_RESET" >&2
}

sx-section() {
    local SX_RESET SX_BOLD SX_RED SX_GREEN SX_YELLOW SX_BLUE SX_CYAN
    (( $(_sx-log-rank "${SX_LOG_LEVEL:-info}") <= 20 )) || return 0
    _sx-log-colors
    printf '\n%s-- %s --%s\n' "${SX_BOLD}${SX_BLUE}" "$*" "$SX_RESET" >&2
}

# Original SXLTXN banner.
sx-banner() {
    local SX_RESET SX_BOLD SX_RED SX_GREEN SX_YELLOW SX_BLUE SX_CYAN
    (( $(_sx-log-rank "${SX_LOG_LEVEL:-info}") <= 20 )) || return 0
    _sx-log-colors
    {
    printf '%s%s' "$SX_BOLD" "$SX_CYAN"
    cat <<'BANNER'
 ███████╗██╗  ██╗██╗  ████████╗██╗  ██╗███╗   ██╗
 ██╔════╝╚██╗██╔╝██║  ╚══██╔══╝╚██╗██╔╝████╗  ██║
 ███████╗ ╚███╔╝ ██║     ██║    ╚███╔╝ ██╔██╗ ██║
 ╚════██║ ██╔██╗ ██║     ██║    ██╔██╗ ██║╚██╗██║
 ███████║██╔╝ ██╗███████╗██║   ██╔╝ ██╗██║ ╚████║
 ╚══════╝╚═╝  ╚═╝╚══════╝╚═╝   ╚═╝  ╚═╝╚═╝  ╚═══╝
BANNER
    printf '%s\n' "$SX_RESET"
    } >&2
}

# The only helper intentionally terminating the calling shell.
sx-die() {
    sx-log error "$*" || true
    exit 1
}
