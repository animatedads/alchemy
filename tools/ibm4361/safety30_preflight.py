#!/usr/bin/env python3
"""Read-only Safety30 qualification prerequisite audit. No guest state is changed.

Architecture Tom Dyer; tooling ChatGPT. This is NOT a Safety30 seal.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent
CHECKPOINT = 'evidence/mvt_safety30_candidate9_ic650000.state'
JAY_DASD_SHA256 = '095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49'
DEPENDENCIES = {
    'ALCHEMY_OBJECTS_ROOT': ('AlchemyObject.cls', ('', 'src')),
    'OOREXX_CRYPTO_ROOT': ('crypto.cls', ('', 'src')),
    'MSQLSHIM_ROOT': ('MySQLDeflate.cls', ('', 'src')),
    'RUNTIME_REFERENCE_ROOT': ('RuntimeImplementationReference.cls', ('', 'src')),
    'OOREXX_FOREIGN_RUNTIME_ROOT': ('foreign.cls', ('', 'rexx')),
}

def digest(path):
    h = hashlib.sha256()
    with open(path, 'rb') as fp:
        for chunk in iter(lambda: fp.read(1024 * 1024), b''):
            h.update(chunk)
    return h.hexdigest()

def audit(root=ROOT, env=None):
    env = dict(os.environ if env is None else env)
    checks = []
    def record(name, ok, detail):
        checks.append({'name':name, 'ok':bool(ok), 'detail':detail})
    manifest = root/'MANIFEST_CANDIDATE10.sha256'
    if not manifest.is_file():
        record('manifest_present', False, str(manifest))
    else:
        entries = 0
        failures = []
        for number, line in enumerate(manifest.read_text().splitlines(), 1):
            if not line.strip():
                continue
            try:
                expected, rel = line.split('  ', 1)
                candidate = (root/rel).resolve()
                if not candidate.is_relative_to(root.resolve()):
                    raise ValueError('escaped package root')
                if not candidate.is_file() or digest(candidate) != expected.lower():
                    failures.append(rel)
                entries += 1
            except (ValueError, OSError) as exc:
                failures.append(f'line {number}: {exc}')
        record('candidate10_manifest', entries > 0 and not failures,
               {'entries':entries, 'failures':failures[:20], 'failed_count':len(failures)})
    cp = root/CHECKPOINT
    record('checkpoint_650k', cp.is_file(),
           {'path':CHECKPOINT, 'sha256':digest(cp) if cp.is_file() else None})
    for key, (marker, subdirs) in DEPENDENCIES.items():
        base = Path(env[key]) if env.get(key) else None
        found = next((base/sub/marker for sub in subdirs if (base/sub/marker).is_file()), None) if base else None
        record(key, found is not None, str(found or f'{key} missing {marker}'))
    foreign = Path(env['OOREXX_FOREIGN_RUNTIME_ROOT']) if env.get('OOREXX_FOREIGN_RUNTIME_ROOT') else None
    lib = next((foreign/sub/'libforeign_runtime.so' for sub in ('', 'build') if (foreign/sub/'libforeign_runtime.so').is_file()), None) if foreign else None
    record('foreign_native_library', lib is not None, str(lib or 'libforeign_runtime.so missing'))
    media_dir = Path(env['MVT_TOPOLOGY_MEDIA_DIR']) if env.get('MVT_TOPOLOGY_MEDIA_DIR') else None
    media = media_dir/'mvtres.350' if media_dir else None
    if media_dir and media_dir.is_dir() and not (media and media.is_file()):
        found = list(media_dir.rglob('mvtres.350'))
        media = found[0] if len(found)==1 else None
    media_digest = digest(media) if media and media.is_file() else None
    record('jay_mvtres_350', media_digest == JAY_DASD_SHA256,
           {'path':str(media) if media else None, 'sha256':media_digest, 'expected':JAY_DASD_SHA256})
    return {'status':'READY_FOR_RUNTIME' if all(c['ok'] for c in checks) else 'BLOCKED',
            'seal_status':'UNSEALED', 'checks':checks}

if __name__ == '__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--root', type=Path, default=ROOT)
    args=p.parse_args()
    output=audit(args.root.resolve())
    print(json.dumps(output, indent=2))
    sys.exit(0 if output['status']=='READY_FOR_RUNTIME' else 2)
