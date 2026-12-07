#!/usr/bin/env python3
"""Repair the specific dev24 DEX staging error; never silently repair other APKs."""
import argparse
import hashlib
import re
import subprocess
import tempfile
import zipfile
from pathlib import Path
from audit_apk_layout import audit
from audit_apk import inspect

BAD = '../dex/classes.dex'
SIGNATURE = re.compile(r'META-INF/(?:MANIFEST\.MF|[^/]+\.(?:SF|RSA|DSA|EC))$', re.I)

def repack(source, target):
    with zipfile.ZipFile(source) as old:
        names = old.namelist()
        if names.count(BAD) != 1 or 'classes.dex' in names or len(names) != len(set(names)):
            raise ValueError('not the known dev24 malformed layout')
        if old.testzip() is not None:
            raise ValueError('source CRC failure')
        with zipfile.ZipFile(target, 'w') as new:
            for entry in old.infolist():
                if SIGNATURE.fullmatch(entry.filename):
                    continue
                name = 'classes.dex' if entry.filename == BAD else entry.filename
                data = old.read(entry)
                if name == 'classes.dex' and not data.startswith(b'dex\n'):
                    raise ValueError('invalid DEX magic')
                new.writestr(name, data, compress_type=entry.compress_type)
    errors = audit(str(target))
    if errors:
        raise ValueError('; '.join(errors))


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('source', type=Path)
    p.add_argument('output', type=Path)
    p.add_argument('--build-tools', type=Path, required=True)
    p.add_argument('--keystore', type=Path, required=True)
    p.add_argument('--alias', required=True)
    args = p.parse_args()
    if args.output.exists() or args.output.resolve() == args.source.resolve():
        p.error('output must be a new file')
    bt = args.build_tools.resolve()
    def run(tool, *argv):
        subprocess.run([str(bt / tool), *map(str, argv)], check=True)
    with tempfile.TemporaryDirectory(dir=args.output.resolve().parent) as td:
        tmp = Path(td)
        unsigned, aligned, signed = (tmp / x for x in ('unsigned.apk','aligned.apk','signed.apk'))
        repack(args.source, unsigned)
        run('zipalign', '-P', '16', '-f', '4', unsigned, aligned)
        run('apksigner', 'sign', '--ks', args.keystore.resolve(), '--ks-key-alias', args.alias, '--out', signed, aligned)
        run('apksigner', 'verify', '--verbose', '--print-certs', signed)
        run('zipalign', '-c', '-P', '16', '4', signed)
        run('aapt', 'dump', 'badging', signed)
        if audit(str(signed)) or not inspect(signed, require_host=True)['pass']:
            raise ValueError('final APK failed layout or native closure gate')
        signed.rename(args.output)
    print('SHA256', hashlib.sha256(args.output.read_bytes()).hexdigest(), args.output)

if __name__ == '__main__':
    main()
