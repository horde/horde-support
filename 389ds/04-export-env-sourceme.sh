# Source this file. Merely executing it won't help.
# It sets up environment variables used by LDAP-bound test suites.
#
#   source ./04-export-env-sourceme.sh # csh, bash, zsh
#   . ./04-export-env-sourceme.sh # posix -- should work for all, including strange versions of sh
#   /usr/local/bin/phpunit --testsuite integration # Horde test suites should skip integration tests by default
#
_ds_here=$(cd "$(dirname "${BASH_SOURCE[0]:-${(%):-%x}}")" && pwd)
. "$_ds_here/common.sh"
unset _ds_here

export HORDE_LDAP_TEST_HOST=127.0.0.1
export HORDE_LDAP_TEST_PORT=$DS_PORT
export HORDE_LDAP_TEST_BASE_DN=$DS_SUFFIX
export HORDE_LDAP_TEST_BIND_DN=$DS_ADMIN_DN
export HORDE_LDAP_TEST_BIND_PW=$DS_ADMIN_PW
export HORDE_LDAP_TEST_TLS=none
