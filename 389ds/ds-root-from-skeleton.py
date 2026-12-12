#!/usr/bin/env python3
"""Rootless equivalent of `dscreate ds-root ROOT_DIR BIN_DIR`.

`dscreate ds-root` copies /etc/dirsrv/config and /etc/dirsrv/schema, which
Ubuntu makes readable only for the dirsrv user. This wrapper reads those two
directories from a user-owned copy (made by 01-install-tools-ubuntu26.sh)
instead and leaves everything else to the stock implementation.

Usage: ds-root-from-skeleton.py SKELETON_DIR ROOT_DIR BIN_DIR
"""
import argparse
import logging
import shutil
import sys

import lib389.cli_ctl.instance as instance

skeleton, root_dir, bin_dir = sys.argv[1:4]
stock_copytree = shutil.copytree
redirects = {
    '/etc/dirsrv/config': skeleton + '/config',
    '/etc/dirsrv/schema': skeleton + '/schema',
}


def copytree(src, dst, *args, **kwargs):
    return stock_copytree(redirects.get(src, src), dst, *args, **kwargs)


instance.copytree = copytree
logging.basicConfig(level=logging.INFO, format='%(message)s')
ok = instance.prepare_ds_root(
    None, logging.getLogger('ds-root'),
    argparse.Namespace(root_dir=root_dir, bin_dir=bin_dir),
)
sys.exit(0 if ok else 1)
