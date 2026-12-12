#!/bin/bash
# Start a loopback test server and wait until it answers.
set -eu
. "$(dirname "$0")/common.sh"

ds_need dsctl
if ! ds_exists; then
    echo "No instance found. Run 02-setup-or-wipe-unprivileged.sh first" >&2
    exit 1
fi

ds_running || dsctl "$DS_INSTANCE" start

for _ in $(seq 1 30); do
    if ldapsearch -x -H "$DS_URI" -s base -b '' -LLL namingContexts >/dev/null 2>&1; then
        echo "389ds up on $DS_URI (suffix $DS_SUFFIX)"
        echo "Next: source 04-export-env-sourceme.sh"
        exit 0
    fi
    sleep 1
done
echo "Server did not answer on $DS_URI" >&2
exit 1
