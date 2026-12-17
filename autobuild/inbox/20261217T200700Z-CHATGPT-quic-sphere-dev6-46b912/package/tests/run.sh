#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
python3 - "$ROOT" <<'PY'
import json,pathlib,sys
root=pathlib.Path(sys.argv[1]); pack=root/'packs'/'quic-socket-provider'
sphere=json.loads((pack/'00-sphere.json').read_text())
profile=json.loads((root/'profiles'/'quic-socket-provider.json').read_text())
assert sphere['id']==profile['id']=='quic-socket-provider'
articles={}
for p in (pack/'articles').glob('*.json'):
    o=json.loads(p.read_text()); articles[o['id']]=o
assert set(sphere['start_here']) <= set(articles)
assert '0.1-dev6' in articles['quic.current']['summary']
assert 'r13938' in articles['quic.qualification']['summary']
assert 'QuicSocketAddress' in ' '.join(articles['quic.boundary']['invariants'])
assert 'private key' in ' '.join(articles['quic.security']['invariants']).lower()
assert 'SocketStreamAdapter' in ' '.join(articles['quic.multiplexing']['invariants'])
assert 'COTS' in articles['quic.continuation']['summary']
assert 'MU/MI' in ' '.join(articles['quic.continuation']['invariants'])
print('PASS QUIC socket-provider sphere dev6 continuity invariants')
PY
