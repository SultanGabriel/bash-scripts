#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# sx-lib: archive.sh
#
# Simple ZIP archive helper.
# -----------------------------------------------------------------------------

# sx-zip <source> <archive.zip>
# Archives a file or directory using zip -r.
sx-zip() {
    local source="${1:-}"
    local archive="${2:-}"

    if [[ -z "$source" || -z "$archive" ]]; then
        sx-log error "Usage: sx-zip <source> <archive.zip>"
        return 1
    fi

    sx-require zip || return 1

    if [[ ! -e "$source" ]]; then
        sx-log error "Source does not exist: $source"
        return 1
    fi

    rm -f "$archive"
    zip -r "$archive" "$source"
}
