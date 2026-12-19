#!/usr/bin/env bash
# Non-interactive SSH and SCP helpers. Known hosts must be enrolled first.
# Host key checking is never disabled. Keepalives detect broken connections.

# Internal: shared options passed via a dynamically scoped local array.
_sx-ssh-options() {
    local key="$1" port="$2" connect="${SX_SSH_CONNECT_TIMEOUT:-10}"
    local interval="${SX_SSH_KEEPALIVE_INTERVAL:-15}" count="${SX_SSH_KEEPALIVE_COUNT:-3}"
    local n
    if [[ ! $port =~ ^[1-9][0-9]{0,4}$ ]] || (( port > 65535 )); then
        sx-log error "Invalid SSH port: $port"
        return 1
    fi
    for n in "$connect" "$interval" "$count"; do
        if [[ ! $n =~ ^[1-9][0-9]{0,5}$ ]]; then
            sx-log error "SSH timeouts and keepalive count must be positive integers"
            return 1
        fi
    done
    _sx_ssh_args=(
        -i "$key"
        -o IdentitiesOnly=yes
        -o BatchMode=yes
        -o StrictHostKeyChecking=yes
        -o "ConnectTimeout=$connect"
        -o "ServerAliveInterval=$interval"
        -o "ServerAliveCountMax=$count"
    )
}

# sx-ssh-check <target> <key> [port]
# Check key authentication and execution of a harmless remote command.
sx-ssh-check() {
    local target="${1:-}" key="${2:-}" port="${3:-22}"
    local -a _sx_ssh_args=()
    if [[ -z $target || -z $key ]]; then
        sx-log error "Usage: sx-ssh-check <target> <key> [port]"
        return 1
    fi
    sx-require ssh || return 1
    _sx-ssh-options "$key" "$port" || return 1
    ssh "${_sx_ssh_args[@]}" -p "$port" -- "$target" true >&2
}

# sx-scp <source> <target> <key> [port]
# Example target: user@example.com:/srv/uploads/
# Batch mode disables password prompts; progress and errors go to stderr.
sx-scp() {
    local source="${1:-}" target="${2:-}" key="${3:-}" port="${4:-22}"
    local -a _sx_ssh_args=()
    if [[ -z $source || -z $target || -z $key ]]; then
        sx-log error "Usage: sx-scp <source> <target> <key> [port]"
        return 1
    fi
    sx-require scp || return 1
    _sx-ssh-options "$key" "$port" || return 1
    scp -B "${_sx_ssh_args[@]}" -P "$port" -- "$source" "$target" >&2
}
