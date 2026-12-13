#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# sx-lib: ssh.sh
#
# Small wrappers around ssh and scp.
# These do not hide SSH itself; they just keep common options consistent.
# -----------------------------------------------------------------------------

# sx-ssh-check <target> <key> [port]
# Checks that the supplied key can authenticate without a password prompt.
sx-ssh-check() {
    local target="${1:-}"
    local key="${2:-}"
    local port="${3:-22}"

    if [[ -z "$target" || -z "$key" ]]; then
        sx-log error "Usage: sx-ssh-check <target> <key> [port]"
        return 1
    fi

    ssh \
        -i "$key" \
        -p "$port" \
        -o IdentitiesOnly=yes \
        -o BatchMode=yes \
        -o ConnectTimeout=10 \
        "$target" \
        'true'
}

# sx-scp <source> <target> <key> [port]
# Example target: user@example.com:/srv/uploads/
sx-scp() {
    local source="${1:-}"
    local target="${2:-}"
    local key="${3:-}"
    local port="${4:-22}"

    if [[ -z "$source" || -z "$target" || -z "$key" ]]; then
        sx-log error "Usage: sx-scp <source> <target> <key> [port]"
        return 1
    fi

    scp \
        -i "$key" \
        -P "$port" \
        -o IdentitiesOnly=yes \
        "$source" \
        "$target"
}
