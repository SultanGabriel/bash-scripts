#!/usr/bin/env bash
# ZIP helpers. Create and test before replacing a previous archive.

# sx-zip-test <archive.zip>
# Test ZIP structure and CRCs. This does not verify database restorability.
sx-zip-test() {
    local archive="${1:-}"
    if [[ -z $archive || ! -f $archive ]]; then
        sx-log error "ZIP archive not found: $archive"
        return 1
    fi
    sx-require unzip || return 1
    [[ $archive == /* ]] || archive="./$archive"
    UNZIP= UNZIPOPT= unzip -tq "$archive" >&2
}

# sx-zip <source> <archive.zip>
# A subshell contains cleanup traps; the calling script's traps stay intact.
# Stage in the destination directory to guarantee a same-filesystem rename.
# The old archive is never removed before the new archive passes validation.
sx-zip() (
    local source="${1:-}" archive="${2:-}" parent stage="" source_abs destination
    if [[ -z $source || -z $archive ]]; then
        sx-log error "Usage: sx-zip <source> <archive.zip>"
        return 1
    fi
    sx-require zip unzip realpath mktemp dirname basename || return 1
    if [[ ! -e $source ]]; then sx-log error "Source does not exist: $source"; return 1; fi
    if [[ -L $archive || -d $archive || ( -e $archive && ! -f $archive ) ]]; then
        sx-log error "Invalid ZIP destination: $archive"
        return 1
    fi
    parent=$(cd -- "$(dirname -- "$archive")" && pwd -P) || return 1
    destination="${parent%/}/$(basename -- "$archive")"
    source_abs=$(realpath -e -- "$source") || return 1
    # Avoid archiving the destination or the staging directory recursively.
    if [[ $source_abs == "$destination" || $source -ef $destination || ( -d $source && $destination == "${source_abs%/}/"* ) ]]; then
        sx-log error "ZIP destination must be outside the source directory"
        return 1
    fi

    # Normalize leading dash so zip does not interpret it as an option.
    [[ $source != -* ]] || source="./$source"
    trap 'if [[ -n $stage ]]; then rm -rf -- "$stage"; fi' EXIT
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM

    # Archive contents can contain database credentials or private data.
    umask 077
    stage=$(sx-temp-dir "$parent") || return 1

    # Keep the original ZIP path layout; store symlinks as links to avoid
    # following them into the staging directory or outside the source tree.
    ZIP= ZIPOPT= zip -q -r -y "$stage/archive.zip" "$source" >&2 || return "$?"
    sx-zip-test "$stage/archive.zip" || return "$?"
    sx-atomic-move "$stage/archive.zip" "$destination" || return "$?"
)
