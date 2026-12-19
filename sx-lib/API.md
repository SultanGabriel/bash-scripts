# sx-lib API — v0.1.1

```bash
source "/path/to/sx-lib/init.sh"
```

Bash on Linux. Diagnostics go to stderr; data to stdout. `0` means success, nonzero means failure. `sx-die` exits the shell. Square brackets indicate optional arguments.

## Functions

| Module | Signature | Behavior |
|---|---|---|
| `log` | `sx-log <level> <message...>` | Log at severity; `debug`, `info`, `ok`, `warn`, `error`. |
| `log` | `sx-header <text...>` | Print heading. |
| `log` | `sx-section <text...>` | Print section heading. |
| `log` | `sx-banner` | Print SXLTXN banner. |
| `log` | `sx-die <message...>` | Log error; exit `1`. |
| `env` | `sx-env [file]` | Source and export trusted shell configuration; default `.env`. |
| `env` | `sx-require <command> [command...]` | Check all commands exist. |
| `env` | `sx-require-var <name> [name...]` | Check all scalar variables are nonempty. |
| `notify` | `sx-notify [title] [body] [priority] [tags]` | Send ntfy POST; return transfer status. |
| `ssh` | `sx-ssh-check <target> <key> [port]` | Check SSH authentication and remote execution; port `22`. |
| `ssh` | `sx-scp <source> <target> <key> [port]` | Copy noninteractively; port `22`. |
| `files` | `sx-ensure-dir <directory>` | Create directory and parents. |
| `files` | `sx-file-wait <file> [seconds] [timeout]` | Wait for regular file; poll every `5` seconds by default. |
| `files` | `sx-files-wait <seconds> [--timeout <seconds>] <file> [file...]` | Wait for all regular files; one shared deadline. |
| `files` | `sx-temp-dir [parent]` | Create private temporary directory; print path. |
| `files` | `sx-temp-file [parent]` | Create private temporary file; print path. |
| `files` | `sx-atomic-move <source-file> <destination-file>` | Atomically rename regular file; replace existing file. |
| `archive` | `sx-zip <source> <archive.zip>` | Create, verify and atomically publish ZIP. |
| `archive` | `sx-zip-test <archive.zip>` | Verify ZIP structure and CRCs. |

## Configuration

| Variable | Default | Purpose |
|---|---|---|
| `SX_LOG_LEVEL` | `info` | Minimum level: `debug`, `info`, `warn`, `error`, `quiet`. |
| `SX_LOG_TIMESTAMP` | `0` | `1` enables UTC timestamps for `sx-log`. |
| `NO_COLOR` | Unset | Nonempty disables colors. |
| `SX_FILE_WAIT_TIMEOUT` | `300` | Wait timeout (s). |
| `SX_SSH_CONNECT_TIMEOUT` | `10` | Connection timeout (s). |
| `SX_SSH_KEEPALIVE_INTERVAL` | `15` | Keepalive interval (s). |
| `SX_SSH_KEEPALIVE_COUNT` | `3` | Maximum unanswered keepalives. |
| `NTFY_URL` | Required | ntfy base URL. |
| `NTFY_TOPIC` | Required | ntfy topic. |
| `NTFY_TOKEN` | Optional | Bearer token. |
| `NTFY_CONNECT_TIMEOUT` | `5` | Connection timeout (s). |
| `NTFY_TIMEOUT` | `15` | Transfer timeout per attempt (s). |
| `NTFY_RETRIES` | `0` | Additional transient-error retries. |
| `NTFY_RETRY_MAX_TIME` | `30` | Retry-start budget (s); final attempt may exceed it. |
| `TMPDIR` | `/tmp` | Default temporary parent directory. |

## Operational notes

| Area | Contract |
|---|---|
| Environment | Trusted Bash files only; returns source status, not a transactional rollback. |
| Waits | `124` on timeout; `0` timeout checks immediately. Existence does not imply completeness. |
| Temporary paths | Parent must exist; caller cleans up. |
| Atomic move | Same filesystem only; no symlinks or directory targets; no fsync guarantee. GNU `mv --no-copy` or Python 3 required. |
| ZIP | Requires `zip` and `unzip`; parent must exist; destination outside source directory. CRCs do not prove database restorability. |
| SSH | Pretrusted host keys; connection settings do not cap total runtime. |
| ntfy | Requires `curl`; retries may duplicate delivery. Avoid tracing secrets. |

## Example

```bash
sx-env .env || sx-die "Configuration failed"
sx-require docker zip unzip || sx-die "Missing dependencies"
sx-require-var BACKUP_DIR || sx-die "Missing backup directory"
sx-zip "$BACKUP_DIR/dump.sql" "$BACKUP_DIR/dump.zip" || sx-die "ZIP failed"
sx-notify "Backup" "Completed" || sx-log warn "Notification failed"
```
