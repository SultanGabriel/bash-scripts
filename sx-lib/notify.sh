#!/usr/bin/env bash
# ntfy notifications. Required: NTFY_URL and NTFY_TOPIC.
# Optional: NTFY_TOKEN, NTFY_CONNECT_TIMEOUT (5), NTFY_TIMEOUT (15),
# NTFY_RETRIES (0), NTFY_RETRY_MAX_TIME (30). Time values are whole seconds.

# sx-notify [title] [body] [priority] [tags]
# Return curl's status; do not terminate the calling script.
# A retry can deliver duplicates if a server received the original POST.
# Response bodies are discarded; curl errors remain on stderr.
sx-notify() {
    local title="${1:-Notification}" body="${2:-No body provided}"
    local priority="${3:-default}" tags="${4:-}"
    local connect="${NTFY_CONNECT_TIMEOUT:-5}" timeout="${NTFY_TIMEOUT:-15}"
    local retries="${NTFY_RETRIES:-0}" retry_time="${NTFY_RETRY_MAX_TIME:-30}" value
    sx-require curl || return 1
    sx-require-var NTFY_URL NTFY_TOPIC || return 1
    for value in "$connect" "$timeout" "$retry_time"; do
        if [[ ! $value =~ ^[1-9][0-9]{0,5}$ ]]; then
            sx-log error "ntfy timeouts must be positive whole seconds"
            return 1
        fi
    done
    if [[ ! $retries =~ ^(0|[1-9][0-9]?)$ ]]; then
        sx-log error "NTFY_RETRIES must be an integer from 0 to 99"
        return 1
    fi
    # Prevent multiline values from injecting additional HTTP headers.
    for value in "$title" "$priority" "$tags" "${NTFY_TOKEN:-}"; do
        if [[ $value == *$'\r'* || $value == *$'\n'* ]]; then
            sx-log error "Invalid newline in ntfy header"
            return 1
        fi
    done
    local args=(
        -fsS -X POST --output /dev/null
        --connect-timeout "$connect" --max-time "$timeout"
        --retry "$retries" --retry-max-time "$retry_time"
        -H "Title: $title" -H "Priority: $priority"
    )
    [[ -z $tags ]] || args+=(-H "Tags: $tags")
    [[ -z ${NTFY_TOKEN:-} ]] || args+=(-H "Authorization: Bearer $NTFY_TOKEN")
    # -q must be first: ignore ~/.curlrc so defaults cannot override policy.
    # -- prevents option injection through the configured URL.
    # Read the literal body from stdin; a leading @ must not read a local file.
    printf '%s' "$body" | curl -q "${args[@]}" --globoff --proto '=http,https' \
        --data-binary @- -- "${NTFY_URL%/}/${NTFY_TOPIC}"
}
