"""Optional offline host adapter. Emit file hashes only, never extract ZIPs."""
import hashlib
from pathlib import Path
import sys
from zipfile import ZipFile


def digest(stream):
    h = hashlib.sha256()
    for block in iter(lambda: stream.read(65536), b''):
        h.update(block)
    return h.hexdigest()


def inventory(source):
    result = {}

    def add(name, stream):
        if (name in result or not name.isprintable() or name != name.strip()
                or '\\' in name or any(s in ('', '.', '..') for s in name.split('/'))):
            raise ValueError(f'Invalid or duplicate path: {name!r}')
        result[name] = digest(stream)

    if source.is_dir():
        for p in source.rglob('*'):
            if p.is_symlink():
                raise ValueError(f'Link: {p}')
            if p.is_file():
                with p.open('rb') as f:
                    add(p.relative_to(source).as_posix(), f)
    else:
        with ZipFile(source) as z:
            roots = set()
            for entry in z.infolist():
                if entry.is_dir():
                    continue
                root, _, name = entry.filename.partition('/')
                roots.add(root)
                if root in ('', '.', '..') or len(roots) != 1 or (entry.external_attr >> 28) == 10:
                    raise ValueError('Expected one enclosing ZIP folder and no links')
                with z.open(entry) as f:
                    add(name, f)
    if not result:
        raise ValueError('Empty source')
    return result


if __name__ == '__main__':
    args = sys.argv[1:]
    if len(args) == 4 and args[0] == '--three':
        base, left, right = map(inventory, map(Path, args[1:]))
        names = sorted(base.keys() | left.keys() | right.keys())
        print('BEGIN', len(names))
        for name in names:
            print('FILE', base.get(name, '-'), left.get(name, '-'), right.get(name, '-'), name)
        print('END')
    elif len(args) == 2:
        left, right = map(inventory, map(Path, args))
        for name in sorted(left.keys() | right.keys()):
            print(left.get(name, '-'), right.get(name, '-'), name)
    else:
        sys.exit('pairs.py [--three BASE] LEFT RIGHT')
