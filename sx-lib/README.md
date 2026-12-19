# sx-lib

Small, composable Bash helper library for personal scripts.

Version: **0.1.1**

## Usage

Source `lib/init.sh` from your script (adjust the path to your copy):

```bash
#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/init.sh"

sx-header "My script"
sx-log info "Starting"
sx-require bash zip unzip
```

All diagnostics go to stderr. Data-returning functions write to stdout. Functions
return nonzero on failure; only `sx-die` deliberately terminates the script.
Initialization is guarded against repeat sourcing of the same version.

## API

| Module | Function | Purpose |
| --- | --- | --- |
| log | `sx-log <level> <message...>` | Filtered diagnostics |
| log | `sx-header`, `sx-section`, `sx-banner` | INFO-level headings and original banner |
| log | `sx-die <message...>` | Log an error and exit 1 |
| env | `sx-env [file]` | Load trusted shell configuration; default `.env` |
| env | `sx-require <command> [command...]` | Check all commands |
| env | `sx-require-var <name> [name...]` | Check all nonempty scalar variables |
| notify | `sx-notify [title] [body] [priority] [tags]` | Send ntfy notification |
| ssh | `sx-ssh-check <target> <key> [port]` | Check authentication |
| ssh | `sx-scp <source> <target> <key> [port]` | Copy with noninteractive SSH |
| files | `sx-ensure-dir <directory>` | Create directory and parents |
| files | `sx-file-wait <file> [seconds] [timeout]` | Wait for regular file |
| files | `sx-files-wait <seconds> [--timeout <seconds>] <file> [file...]` | Wait for all regular files |
| files | `sx-temp-dir [parent]` | Create private temporary directory; print path |
| files | `sx-temp-file [parent]` | Create private temporary file; print path |
| files | `sx-atomic-move <source-file> <destination-file>` | Publish a file with an atomic rename |
| archive | `sx-zip <source> <archive.zip>` | Create, verify, then publish ZIP |
| archive | `sx-zip-test <archive.zip>` | Verify ZIP integrity and CRCs |

## Configuration

Set variables before calling the respective helpers. The library reads these at
call time. Defaults apply to unset or empty values.

| Variable | Default | Description |
| --- | --- | --- |
| `SX_LOG_LEVEL` | `info` | `debug`, `info`, `warn`, `error`, or `quiet` |
| `SX_LOG_TIMESTAMP` | `0` | `1` enables UTC timestamps for `sx-log` |
| `NO_COLOR` | unset | Nonempty disables ANSI colors |
| `SX_FILE_WAIT_TIMEOUT` | `300` | Default wait timeout in seconds |
| `SX_SSH_CONNECT_TIMEOUT` | `10` | SSH connection timeout |
| `SX_SSH_KEEPALIVE_INTERVAL` | `15` | SSH keepalive interval |
| `SX_SSH_KEEPALIVE_COUNT` | `3` | Number of unanswered keepalives |
| `NTFY_URL` | required | ntfy base URL, preferably HTTPS |
| `NTFY_TOPIC` | required | ntfy topic |
| `NTFY_TOKEN` | optional | Bearer token |
| `NTFY_CONNECT_TIMEOUT` | `5` | curl connection timeout |
| `NTFY_TIMEOUT` | `15` | Maximum time per curl transfer attempt |
| `NTFY_RETRIES` | `0` | Number of additional retries for transient errors |
| `NTFY_RETRY_MAX_TIME` | `30` | Retry-start time budget; final attempt can exceed it |

### Examples

```bash
SX_LOG_LEVEL=debug
SX_LOG_TIMESTAMP=1
sx-log debug "Preparing backup"

sx-env "$SCRIPT_DIR/.env"
sx-require docker zip unzip
sx-require-var BACKUP_DIR DB_CONTAINER

sx-file-wait "$BACKUP_DIR/dump.sql" 2 120
sx-files-wait 2 --timeout 120 "$BACKUP_DIR/a.sql" "$BACKUP_DIR/b.sql"

sx-zip "$BACKUP_DIR/dump.sql" "$BACKUP_DIR/dump.zip"
sx-zip-test "$BACKUP_DIR/dump.zip"

# Notification failure should not invalidate the completed backup.
sx-notify "Done" "Backup completed" default rocket \
    || sx-log warn "Notification failed"
```

## Operational notes and migration from 0.1.0

- **Logging:** stdout no longer receives logs, headings, banners, or successful
  notification response bodies. Use `2>file` or `2>&1` if you intentionally capture logs.
- **Environment:** `sx-env` restores the original `allexport` setting and returns
  the status of `source`. It is not a sandbox or transactional dotenv parser. An
  intermediate failing command followed by a successful command is not necessarily
  detected; use explicit `return` on configuration failure. Other intentional shell
  state changes in the sourced file remain in effect. Use only trusted files.
- **Waits:** waits now default to five minutes instead of being infinite. A zero
  timeout checks immediately; a timeout returns 124. Waits check file existence,
  not completeness. For producer/consumer jobs, publish finished files atomically.
- **ZIP:** `zip` and `unzip` are required. The destination directory must exist and
  must be outside a directory being archived. ZIPs are private (mode 0600 under
  normal Linux permissions), and symlinks are stored as links instead of followed.
  Existing archives survive creation/validation failures. A valid ZIP does not
  prove that its database contents are consistent or restorable.
- **Atomic move:** requires GNU `mv` with `--no-copy`, or Python 3 as a fallback
  on older systems. Cross-filesystem moves are rejected; there is no copy fallback.
  Atomic visibility is not an fsync/power-loss durability guarantee. Use a trusted
  destination directory; concurrent writers need external coordination.
- **SSH:** host keys must already be trusted in `known_hosts`; interactive prompts
  are disabled. The connection timeout and keepalives do not cap total runtime.
- **Notifications:** retries are opt-in and may result in duplicate delivery.
  Use trusted configuration and avoid shell tracing (`set -x`) around secrets.
  The token is passed as a curl header argument, so process inspection may expose
  it on systems without appropriate process isolation. No live credentials are
  included in this library.
- **Temporary files:** created with `mktemp`; the caller owns cleanup. The ZIP
  helper cleans its own staging directory on normal exit and handled signals.

## Dependencies and testing

Designed for Bash on Linux. External tools are checked when a helper needs them.
Use standard GNU coreutils, `zip`, `unzip`, `curl` and OpenSSH clients as needed.
Python 3 is only needed for the atomic-move fallback (and its regression test).

Run the included tests:

```bash
bash tests/regression.sh
```

The suite uses real filesystem and ZIP operations, and mocked SSH/SCP/curl
commands. It runs with `set -Eeuo pipefail` and requires no network or databases.
