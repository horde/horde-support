# Rootless 389 Directory Server for the Horde\Ldap integration tests

A throw-away [389 Directory Server](https://www.port389.org/) that runs as an
unprivileged user, listens on loopback with high ports and keeps all state
under `$HOME`. It supports the controls the library uses: Simple Paged Results
(1.2.840.113556.1.4.319), Server Side Sort (1.2.840.113556.1.4.473) and VLV
(2.16.840.1.113730.3.4.9). Tested with `389-ds-base` 2.4.5 on Ubuntu.

| Item | Value |
|---|---|
| LDAP / LDAPS (self-signed) | `ldap://127.0.0.1:3389` / `ldaps://127.0.0.1:3636` |
| Suffix | `dc=example,dc=org` |
| Admin | `cn=Directory Manager` / `hordetest-admin` |
| Instance | `horde-test` |
| DS root / wrappers | `~/mydsroot` / `~/bin` |

All values can be overridden through `DS_ROOT`, `DS_BIN`, `DS_SKELETON`, `DS_INSTANCE`,
`DS_PORT`, `DS_SECURE_PORT`, `DS_ADMIN_DN`, `DS_ADMIN_PW`, `DS_SUFFIX`
(see `common.sh`).

## Scripts

| Script | Runs as | Purpose |
|---|---|---|
| `01-install-tools-ubuntu26.sh` | root | Installs `389-ds-base` and `ldap-utils`; copies the root-restricted package skeleton (`/etc/dirsrv/config`, `/etc/dirsrv/schema`) to a user-owned directory (`~/.local/share/horde-389ds/skeleton`). |
| `02-setup-or-wipe-unprivileged.sh` | user | Builds the rootless DS root and wrappers from the skeleton (`ds-root-from-skeleton.py`), creates the instance (loopback only) and seeds it. Idempotent. `--wipe` recreates it fresh, `--purge` removes instance and DS root. `BULK=N` sets the number of paging test entries (default 250). |
| `03-testcase-up.sh` | user | Starts the server and waits until it answers. |
| `04-export-env-sourceme.sh` | user | **Source it** to set the `HORDE_LDAP_TEST_*` variables. |
| `05-testcase-down.sh` | user | Stops the server; data is kept. |

```sh
sudo ./01-install-tools-ubuntu26.sh YOURLOGIN   # once per machine
./02-setup-or-wipe-unprivileged.sh
./03-testcase-up.sh
. ./04-export-env-sourceme.sh
(cd /path/to/Ldap && vendor/bin/phpunit --testsuite integration)
./05-testcase-down.sh
```

## Why step 01 needs root

- Package installation. The package creates no instance.
- Ubuntu makes `/etc/dirsrv` readable only by `dirsrv`, but `dscreate ds-root`
  copies `/etc/dirsrv/config` and `/etc/dirsrv/schema` (configuration and
  schema, no keys) into the private root, and refuses to run as root. Instead
  of ACLs or group membership (filesystem specific), step 01 copies those two
  directories to a user-owned skeleton, and `ds-root-from-skeleton.py` runs the
  stock `prepare_ds_root` with its copy sources redirected to that skeleton.
- Re-run step 01 after a 389-ds-base upgrade to refresh the skeleton, then
  `02-… --purge` and `02-…` to rebuild the root.

The wrappers (`dscreate`, `dsctl`, `dsconf`, `dsidm`) set `PREFIX` and
`INSTALL_PREFIX` so the tools operate on `~/mydsroot`. `~/bin` must precede
`/usr/sbin` in `PATH`; `common.sh` takes care of that.

## Instance details (step 02)

- Ports above 1023 are required (the defaults 1389/1636 are replaced by
  3389/3636). `create_suffix_entry` creates the suffix entry itself.
- `dscreate` binds all interfaces by default, so the script sets
  `nsslapd-listenhost` and `nsslapd-securelistenhost` to `127.0.0.1` and
  restarts. Verify with `ss -ltn | grep -E ':(3389|3636)'`.
- `dsctl status` exits 0 even when the instance is stopped; the scripts parse
  its output.
- `seed.ldif` adds `ou=people` (users `cbailey`/`bailey-secret`, `ppeople`,
  `amueller`), `ou=groups` (`cn=staff`) and `ou=bulk`, which gets the
  `uid=bulkNNNN` entries. The integration suite does not depend on this data;
  it creates and removes its own scratch subtree.
- Quick checks:
  `ldapwhoami -x -H ldap://127.0.0.1:3389 -D 'cn=Directory Manager' -w hordetest-admin`,
  `ldapsearch -x -H ldap://127.0.0.1:3389 -b '' -s base supportedControl -LLL`.

## Environment for PHPUnit

`04-export-env-sourceme.sh` exports `HORDE_LDAP_TEST_HOST`, `_PORT`,
`_BASE_DN`, `_BIND_DN`, `_BIND_PW`, `_TLS`. The suite also understands
`_TLS_VERIFY` and `_TLS_CA` (documented in `test/Integration/IntegrationTestCase.php`
of horde/Ldap). Any other server works if these variables point to it.

## Notes for CI

- Only step 01 needs root; bake it into the image.
- LDAPS uses a self-signed CA in `~/mydsroot/etc/dirsrv/ssca`: trust it via
  `HORDE_LDAP_TEST_TLS_CA` or set `HORDE_LDAP_TEST_TLS_VERIFY=0`.
- Logs: `~/mydsroot/var/log/dirsrv/slapd-horde-test`; data:
  `~/mydsroot/var/lib/dirsrv/slapd-horde-test`; ldapi socket:
  `~/mydsroot/run/slapd-horde-test.socket`.
