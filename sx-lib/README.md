# sx-lib

Small Bash helper library for personal scripts.

Version: **0.1.0**

## Usage

Source `lib/init.sh` from your script:

```bash
#!/usr/bin/env bash
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/init.sh"

sx-header "My script"
sx-log info "Starting"
```

If you use `sx-notify`, load your environment first:

```bash
sx-env "$SCRIPT_DIR/.env"
sx-notify "Done" "The job finished" default rocket
```

Expected ntfy variables:

```bash
NTFY_URL="https://ntfy.example.com"
NTFY_TOPIC="my-topic"
NTFY_TOKEN="optional-token"
```

The library deliberately stays small and uses ordinary Bash constructs so it is easy to read and modify.
