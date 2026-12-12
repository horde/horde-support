# Shared settings for the 389ds scripts. Sourced, not executed.
# Every value can be overridden from the environment.

DS_ROOT=${DS_ROOT:-$HOME/mydsroot}
DS_BIN=${DS_BIN:-$HOME/bin}
DS_SKELETON=${DS_SKELETON:-$HOME/.local/share/horde-389ds/skeleton}
DS_INSTANCE=${DS_INSTANCE:-horde-test}
DS_PORT=${DS_PORT:-3389}
DS_SECURE_PORT=${DS_SECURE_PORT:-3636}
DS_ADMIN_DN=${DS_ADMIN_DN:-cn=Directory Manager}
DS_ADMIN_PW=${DS_ADMIN_PW:-hordetest-admin}
DS_SUFFIX=${DS_SUFFIX:-dc=example,dc=org}
DS_URI="ldap://127.0.0.1:$DS_PORT"
DS_SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)

# The rootless wrappers (dscreate, dsctl, dsconf) live in $DS_BIN and must win
# over the system tools in /usr/sbin.
case ":$PATH:" in
    ":$DS_BIN:"*) ;;
    *) PATH="$DS_BIN:$PATH" ;;
esac
export PATH

ds_need() {
    command -v "$1" >/dev/null 2>&1 || { echo "missing command: $1 (run 01-install-tools-ubuntu26.sh first)" >&2; return 1; }
}

ds_running() {
    # dsctl status exits 0 even for a stopped instance
    dsctl "$DS_INSTANCE" status 2>&1 | grep -q 'is running'
}

ds_exists() {
    [ -d "$DS_ROOT/etc/dirsrv/slapd-$DS_INSTANCE" ]
}
