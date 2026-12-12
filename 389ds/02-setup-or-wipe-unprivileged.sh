#!/bin/bash
# Create or recreate the test instance and load the seed data.
# Runs as the unprivileged user without sudo.
# Idempotent: An existing instance is reset to "factory" defaults.
#
#   ./02-setup-or-wipe-unprivileged.sh            Create instance if missing. Seed if empty, leave as-is by default
#   ./02-setup-or-wipe-unprivileged.sh --wipe     Remove the instance and create it fresh
#   ./02-setup-or-wipe-unprivileged.sh --purge    Remove the instance and the DS root
#   BULK=250 ./02-...sh                           Number of ou=bulk entries (0 = none)
set -eu
. "$(dirname "$0")/common.sh"

MODE=${1:-}
BULK=${BULK:-250}

ds_need ldapadd
ds_need python3

# Rootless DS root and wrappers from the step01 skeleton.
if [ "$MODE" != --purge ] && { [ ! -d "$DS_ROOT/etc/dirsrv" ] || [ ! -x "$DS_BIN/dsctl" ]; }; then
    if [ ! -d "$DS_SKELETON/config" ] || [ ! -d "$DS_SKELETON/schema" ]; then
        echo "No skeleton in $DS_SKELETON. Run 01-install-tools-ubuntu26.sh first!" >&2
        exit 1
    fi
    # Cleanup leftovers of complete or incomplete earlier runs.
    rm -rf "$DS_ROOT"
    rm -f "$DS_BIN/dscreate" "$DS_BIN/dsctl" "$DS_BIN/dsconf" "$DS_BIN/dsidm"
    mkdir -p "$DS_BIN"
    python3 "$DS_SCRIPT_DIR/ds-root-from-skeleton.py" "$DS_SKELETON" "$DS_ROOT" "$DS_BIN"
    hash -r
fi
ds_need dscreate
ds_need dsconf

wipe() {
    if ds_exists; then
        dsctl "$DS_INSTANCE" remove --do-it
    fi
}

case "$MODE" in
    --purge) wipe; rm -rf "$DS_ROOT" "$DS_BIN/dscreate" "$DS_BIN/dsctl" "$DS_BIN/dsconf" "$DS_BIN/dsidm"; echo "purged"; exit 0 ;;
    --wipe) wipe ;;
    '') ;;
    *) echo "unknown option $MODE" >&2; exit 2 ;;
esac

if ! ds_exists; then
    inf=$(mktemp)
    trap 'rm -f "$inf"' EXIT
    chmod 600 "$inf"
    cat >"$inf" <<EOF
[general]
full_machine_name = localhost
start = True
strict_host_checking = False

[slapd]
instance_name = $DS_INSTANCE
port = $DS_PORT
secure_port = $DS_SECURE_PORT
root_password = $DS_ADMIN_PW
self_sign_cert = True

[backend-userroot]
suffix = $DS_SUFFIX
create_suffix_entry = True
sample_entries = no
EOF
    dscreate from-file "$inf"
    # dscreate binds all interfaces by default. Restrict to loopback.
    dsconf "$DS_INSTANCE" config replace \
        nsslapd-listenhost=127.0.0.1 nsslapd-securelistenhost=127.0.0.1
    dsctl "$DS_INSTANCE" restart
else
    ds_running || dsctl "$DS_INSTANCE" start
fi

ldap_add() {
    ldapadd -x -H "$DS_URI" -D "$DS_ADMIN_DN" -w "$DS_ADMIN_PW" "$@"
}

# Seed only into a fresh directory (ou=people missing).
if ! ldapsearch -x -H "$DS_URI" -D "$DS_ADMIN_DN" -w "$DS_ADMIN_PW" \
    -b "ou=people,$DS_SUFFIX" -s base -LLL dn >/dev/null 2>&1; then
    ldap_add -f "$DS_SCRIPT_DIR/seed.ldif" >/dev/null
    echo "seeded $DS_SUFFIX"

    i=1
    while [ "$i" -le "$BULK" ]; do
        id=$(printf '%04d' "$i")
        printf 'dn: uid=bulk%s,ou=bulk,%s\nobjectClass: top\nobjectClass: person\nobjectClass: organizationalPerson\nobjectClass: inetOrgPerson\nuid: bulk%s\ncn: Bulk User %s\nsn: Bulk%s\n\n' \
            "$id" "$DS_SUFFIX" "$id" "$id" "$id"
        i=$((i + 1))
    done | ldap_add >/dev/null
    echo "Added $BULK entries below ou=bulk,$DS_SUFFIX"
else
    echo "Seed data already present."
fi
