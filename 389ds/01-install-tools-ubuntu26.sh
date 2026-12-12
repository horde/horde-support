#!/bin/bash
# Run this once with a sudo-enabled user:
#
#   sudo ./01-install-tools-ubuntu26.sh [LOGIN]
#
# LOGIN defaults to the unprivileged user who invoked sudo.
#   1. Install 389-ds-base and ldap-utils but don't start or enable service,
#   2. Copy the package skeleton to the unprivileged user
#      (/etc/dirsrv/config and /etc/dirsrv/schema
#      Step 02 depends on that copy as its source.
# Idempotent: The skeleton is refreshed from the installed package on rerun.
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "run as root: sudo $0 [LOGIN]" >&2
    exit 1
fi

LOGIN=${1:-${SUDO_USER:-}}
if [ -z "$LOGIN" ] || [ "$LOGIN" = root ]; then
    echo "name the unprivileged user: sudo $0 LOGIN" >&2
    exit 1
fi
id "$LOGIN" >/dev/null
HOME_DIR=$(getent passwd "$LOGIN" | cut -d: -f6)
DS_SKELETON=${DS_SKELETON:-$HOME_DIR/.local/share/horde-389ds/skeleton}

export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y 389-ds-base ldap-utils

rm -rf "$DS_SKELETON"
mkdir -p "$DS_SKELETON"
cp -a /etc/dirsrv/config /etc/dirsrv/schema "$DS_SKELETON/"
chown -R "$LOGIN:$(id -gn "$LOGIN")" "$HOME_DIR/.local/share/horde-389ds"
chmod -R u+rwX "$DS_SKELETON"

echo "Skeleton copied to $DS_SKELETON. Continue as $LOGIN with 02-setup-or-wipe-unprivileged.sh"
