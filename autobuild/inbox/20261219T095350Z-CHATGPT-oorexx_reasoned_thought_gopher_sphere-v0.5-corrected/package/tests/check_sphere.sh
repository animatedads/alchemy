#!/bin/sh
set -eu
: "${ALCHEMY_REPO_ROOT:?accepted estate checkout required}"
GOPHER="$ALCHEMY_REPO_ROOT/packages/llm_gopher_v0.21-dev1/gopher"
[ -x "$GOPHER" ]
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cp -R "$root" "$tmp/sphere"
rm -f "$tmp/sphere/qualification/MANIFEST.sha256" # Gopher 0.21 pre-package enumeration otherwise includes previous manifest
export LLM_GOPHER_ENV="$tmp/env"
"$GOPHER" sphere edit validate reasoned-thought --path "$tmp/sphere"
"$GOPHER" sphere edit lint reasoned-thought --path "$tmp/sphere"
"$GOPHER" sphere edit package reasoned-thought --path "$tmp/sphere" --out "$tmp/sphere.zip"
"$GOPHER" sphere load reasoned-thought --override "$tmp/sphere.zip"
"$GOPHER" --profile reasoned-thought context reasoned-thought --full > "$tmp/context.json"
"$GOPHER" --profile reasoned-thought open reasoned-thought.image-binding > "$tmp/open.json"
"$GOPHER" --profile reasoned-thought open reasoned-thought.native-qualification > "$tmp/native.json"
"$GOPHER" --profile reasoned-thought open reasoned-thought.invalid-derivation > "$tmp/invalid.json"
"$GOPHER" --profile reasoned-thought search invalid --sphere reasoned-thought > "$tmp/invalid-search.json"
"$GOPHER" --profile reasoned-thought open reasoned-thought.admission-authority > "$tmp/admission.json"
"$GOPHER" --profile reasoned-thought search admission --sphere reasoned-thought > "$tmp/admission-search.json"
"$GOPHER" --profile reasoned-thought open reasoned-thought.warrant-lifecycle > "$tmp/lifecycle.json"
"$GOPHER" --profile reasoned-thought search "batch withdrawal" --sphere reasoned-thought > "$tmp/batch-search.json"
"$GOPHER" --profile reasoned-thought search lifecycle --sphere reasoned-thought > "$tmp/lifecycle-search.json"
"$GOPHER" --profile reasoned-thought search adjacency --sphere reasoned-thought > "$tmp/search.json"
python3 - "$tmp" <<'PY'
import json,pathlib,sys
p=pathlib.Path(sys.argv[1]); data={n:json.loads((p/(n+'.json')).read_text()) for n in ['context','open','native','search','invalid','invalid-search','admission','admission-search','lifecycle','lifecycle-search','batch-search']}
assert all(v['operation_status']['rc']==0 for v in data.values())
assert {x['id'] for x in data['context']['result']['articles']}=={'reasoned-thought.image-binding','reasoned-thought.native-qualification','reasoned-thought.invalid-derivation','reasoned-thought.admission-authority','reasoned-thought.warrant-lifecycle'}
assert data['search']['result']['count']>=1
assert data['invalid-search']['result']['count']>=1
assert data['admission-search']['result']['count']>=1
assert data['lifecycle-search']['result']['count']>=1
assert data['batch-search']['result']['count']>=1
print('GOPHER VALIDATE/LINT/ACTIVATE/CONTEXT/OPEN/SEARCH PASS')
PY
