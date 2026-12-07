#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
python3 - "$root" <<'PYTHON'
import json,sys
from pathlib import Path
root=Path(sys.argv[1])
pack=root/'packs/memory-fabric'
meta=json.loads((pack/'00-sphere.json').read_text())
articles=[json.loads(f.read_text()) for f in (pack/'articles').glob('*.json')]
assert meta['version']=='0.10'
assert set(meta['start_here'])=={a['id'] for a in articles}
assert all(a['sphere']=='memory-fabric' for a in articles)
assert all(len(p['sha256'])==64 for a in articles for p in a['provenance'])
print('PASS standalone Gopher sphere v0.10 structural validation (not canonical Gopher activation)')
PYTHON
