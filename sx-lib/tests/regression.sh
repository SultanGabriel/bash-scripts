#!/usr/bin/env bash
# Dependency-light regression suite: Bash, coreutils, zip, unzip, Python 3.
# Network commands are mocked; no SSH or HTTP connection is attempted.
set -Eeuo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
source "$ROOT/init.sh"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
count=0
check() { "$@" || { printf 'FAIL: %s\n' "$*" >&2; exit 1; }; count=$((count+1)); }
status_is() { local expected="$1" rc=0; shift; "$@" || rc=$?; [[ $rc == "$expected" ]]; }
contains() { grep -Fq -- "$1" "$2"; }
not_contains() { ! grep -Fq -- "$1" "$2"; }
empty() { [[ ! -s $1 ]]; }
unchanged() { cmp -s -- "$1" "$2"; }
file_exists() { [[ -f $1 ]]; }
not_exists() { [[ ! -e $1 ]]; }
not_exported() { [[ $(export -p) != *" $1="* ]]; }
no_allexport() { [[ $- != *a* ]]; }
with_allexport() { [[ $- == *a* ]]; }
version_ok() { [[ $SX_LIB_VERSION == 0.1.1 && $(cat "$ROOT/VERSION") == "$SX_LIB_VERSION" ]]; }
check version_ok
check not_exported _SX_LIB_INITIALIZED
# A user override proves that initialization does not source modules twice.
sx-section() { :; }
source "$ROOT/init.sh"
check status_is 0 sx-section example
[[ $(declare -f sx-section) != *SX_LOG_LEVEL* ]] || { echo 'init guard failed' >&2; exit 1; }
count=$((count+1))
# Logs and headers must not contaminate stdout.
{ sx-log info hello; sx-header header; sx-banner; } >"$work/out" 2>"$work/err"
check empty "$work/out"
check contains '[INFO] hello' "$work/err"
check contains '== header ==' "$work/err"
SX_LOG_LEVEL=warn sx-log info hidden 2>"$work/err"
check empty "$work/err"
SX_LOG_LEVEL=debug SX_LOG_TIMESTAMP=1 sx-log debug visible 2>"$work/err"
check contains '[DEBUG] visible' "$work/err"
check grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z ' "$work/err"
# Source status and original allexport state.
printf 'SX_TEST_VALUE="hello world"\n' >"$work/env"
printf 'return 7\n' >"$work/fail-env"
printf 'set +a\nreturn 9\n' >"$work/change-env"
check sx-env "$work/env"
check no_allexport
check bash -c '[[ $SX_TEST_VALUE == "hello world" ]]'
check status_is 7 sx-env "$work/fail-env"
check no_allexport
set -a
check status_is 9 sx-env "$work/change-env"
check with_allexport
set +a
check status_is 1 sx-env "$work/missing"
check sx-require bash zip unzip
check status_is 1 sx-require nonexistent_cmd_123 nonexistent_cmd_456
check sx-require-var SX_LIB_VERSION SX_TEST_VALUE
check status_is 1 sx-require-var SX_TEST_VALUE UNSET_TEST_VAR_123
check status_is 1 sx-require-var 'bad[1]' ''
# Bounded waits, including success before deadline and immediate timeout.
touch "$work/one" "$work/two"
check sx-file-wait "$work/one" 1 0
check sx-files-wait 1 --timeout 0 "$work/one" "$work/two"
check status_is 124 sx-file-wait "$work/missing" 10 1
check status_is 124 sx-files-wait 1 --timeout 0 "$work/one" "$work/missing"
check status_is 1 sx-file-wait "$work/one" 0 1
check status_is 1 sx-files-wait 1 --timeout 1
(sleep 1; touch "$work/late") &
check sx-file-wait "$work/late" 1 4
wait
check sx-ensure-dir "$work/new dir"
tmpfile=$(sx-temp-file "$work")
tmpdir=$(sx-temp-dir "$work")
check file_exists "$tmpfile"
check test -d "$tmpdir"
check test "$(stat -c %a "$tmpfile")" = 600
check test "$(stat -c %a "$tmpdir")" = 700
printf 'old' >"$work/target"
printf 'new' >"$tmpfile"
check sx-atomic-move "$tmpfile" "$work/target"
check contains new "$work/target"
check not_exists "$tmpfile"
ln -s "$work/target" "$work/link"
printf 'newer' >"$work/source"
check status_is 1 sx-atomic-move "$work/source" "$work/link"
# Exercise the old-coreutils fallback without replacing the real mv binary.
mkdir "$work/fake"
printf '#!/usr/bin/env bash\necho old-mv\n' >"$work/fake/mv"
chmod +x "$work/fake/mv"
PATH="$work/fake:$PATH" check sx-atomic-move "$work/source" "$work/target"
check contains newer "$work/target"
# Cross-device publication must fail rather than copy (if available).
if [[ -d /dev/shm && -w /dev/shm ]] && [[ $(stat -c %d "$work") != $(stat -c %d /dev/shm) ]]; then
    other=$(mktemp /dev/shm/sx-test.XXXXXXXXXX)
    printf 'original' >"$other"
    printf 'replacement' >"$work/cross-source"
    rc=0
    sx-atomic-move "$work/cross-source" "$other" || rc=$?
    check test "$rc" -ne 0
    check contains original "$other"
    check contains replacement "$work/cross-source"
    rm -f -- "$other"
fi
# ZIP output is verified before replacement. Mock failures both before and
# during integrity checking, ensuring old bytes and staging cleanup survive.
mkdir "$work/input"
printf 'payload' >"$work/input/data"
check sx-zip "$work/input" "$work/backup.zip"
check sx-zip-test "$work/backup.zip"
check test "$(stat -c %a "$work/backup.zip")" = 600
cp "$work/backup.zip" "$work/reference.zip"
printf 'modified' >"$work/input/data"
printf '#!/usr/bin/env bash\nexit 17\n' >"$work/fake/zip"
chmod +x "$work/fake/zip"
PATH="$work/fake:$PATH" check status_is 17 sx-zip "$work/input" "$work/backup.zip"
check unchanged "$work/reference.zip" "$work/backup.zip"
rm "$work/fake/zip"
printf '#!/usr/bin/env bash\nexit 19\n' >"$work/fake/unzip"
chmod +x "$work/fake/unzip"
PATH="$work/fake:$PATH" check status_is 19 sx-zip "$work/input" "$work/backup.zip"
check unchanged "$work/reference.zip" "$work/backup.zip"
rm "$work/fake/unzip" "$work/fake/mv"
check status_is 1 sx-zip "$work/input" "$work/input/recursive.zip"
check sx-zip "$work/input" "$work/backup.zip"
check sx-zip-test "$work/backup.zip"
check test "$(find "$work" -maxdepth 1 -name 'sx.*' -type d | wc -l)" -eq 1
# Network mocks record arguments and literal request body.
export SX_TEST_CAPTURE="$work/capture" SX_TEST_BODY="$work/body"
cat >"$work/fake/curl" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "$@" >"$SX_TEST_CAPTURE"
cat >"$SX_TEST_BODY"
exit "${SX_TEST_RC:-0}"
MOCK
cat >"$work/fake/ssh" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "$@" >"$SX_TEST_CAPTURE"
exit "${SX_TEST_RC:-0}"
MOCK
cp "$work/fake/ssh" "$work/fake/scp"
chmod +x "$work/fake/"*
export PATH="$work/fake:$PATH"
export NTFY_URL=https://example.invalid NTFY_TOPIC=test
check sx-notify title '@literal body' default rocket
check contains '@literal body' "$work/body"
check contains --connect-timeout "$work/capture"
check contains --max-time "$work/capture"
check contains --retry "$work/capture"
check contains --retry-max-time "$work/capture"
NTFY_RETRIES=2 SX_TEST_RC=28 check status_is 28 sx-notify title body
check grep -Fxq 2 "$work/capture"
NTFY_TIMEOUT=0 check status_is 1 sx-notify title body
check status_is 1 sx-notify $'title\ninvalid' body
check sx-ssh-check user@example.invalid /tmp/key 2222
check contains BatchMode=yes "$work/capture"
check contains StrictHostKeyChecking=yes "$work/capture"
check contains ServerAliveInterval=15 "$work/capture"
check contains 2222 "$work/capture"
check sx-scp '/tmp/file space' user@example.invalid:/tmp/ /tmp/key 2222
check contains BatchMode=yes "$work/capture"
check contains StrictHostKeyChecking=yes "$work/capture"
check contains ServerAliveCountMax=3 "$work/capture"
check contains '/tmp/file space' "$work/capture"
check status_is 1 sx-ssh-check user@example.invalid /tmp/key 99999
SX_TEST_RC=255 check status_is 255 sx-ssh-check user@example.invalid /tmp/key
printf 'PASS: %s regression checks\n' "$count"
