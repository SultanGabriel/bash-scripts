# Changelog

## [0.1.1]

| Module | Type | Change |
|---|---|---|
| `log.sh` | Changed | Diagnostics use stderr; dynamic color detection. |
| `log.sh` | Added | Severity filtering, debug level and optional UTC timestamps. |
| `env.sh` | Fixed | Propagate source status and restore `allexport`. |
| `env.sh` | Enhanced | Check multiple commands and nonempty variables; validate variable names. |
| `archive.sh` | Fixed | Stage and verify ZIP before atomic replacement; preserve old archive on failure. |
| `archive.sh` | Added | `sx-zip-test`; private archive permissions and staging cleanup. |
| `notify.sh` | Enhanced | Connection/transfer timeouts, optional retries, literal body and header validation; discard response body. |
| `ssh.sh` | Enhanced | Shared SSH/SCP options, batch mode, strict host verification and keepalives. |
| `files.sh` | Changed | Bounded waits with shared deadline and timeout status `124`. |
| `files.sh` | Added | `sx-temp-dir`, `sx-temp-file`, `sx-atomic-move`. |
| `init.sh` | Fixed | Guard against repeated initialization; synchronize version. |
| Documentation | Added | Function comments, API reference and migration notes. |
| Tests | Added | Regression suite. |

### Migration notes

| Area | Behavior in 0.1.1 |
|---|---|
| Logging | Capture stderr instead of stdout. |
| File waits | Default timeout: 300 seconds; `0` checks immediately. |
| ZIP | Destination parent must exist; directory archives must be placed outside the source tree. Symlinks stored as links; private permissions. |
| Atomic move | Same-filesystem regular-file rename only; existing destination may be replaced. |
| SSH/SCP | Host keys must already be trusted; no interactive prompts. |
| Notifications | Retries disabled by default; enabling them can cause duplicate delivery. |

## [0.1.0]

| Type | Change |
|---|---|
| Initial release | Logging, environment loading, notifications, SSH/SCP, file helpers and ZIP creation. |
