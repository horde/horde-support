#!/bin/bash
# Stop the test server. Data is kept; 03-testcase-up.sh starts it again.
set -eu
. "$(dirname "$0")/common.sh"

ds_need dsctl
if ds_exists && ds_running; then
    dsctl "$DS_INSTANCE" stop
    echo "389ds stopped"
else
    echo "389ds not running"
fi
