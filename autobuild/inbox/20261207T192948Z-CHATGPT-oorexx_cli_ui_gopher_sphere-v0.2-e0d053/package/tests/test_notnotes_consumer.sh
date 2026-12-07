#!/bin/sh
set -eu
: "${ALCHEMY_REPO_ROOT:?estate checkout required}"
ROOT="$ALCHEMY_REPO_ROOT"
CLI="$ROOT/packages/oorexx_cli_ui_v0.1-dev14"
RECEIPT="$ROOT/autobuild/receipts/20261207T192754Z-CHATGPT-oorexx_cli_ui-v0.1-dev14-7b09ab.json"
python3 - "$ROOT" "$RECEIPT" <<'PY'
import json,pathlib,sys
root=pathlib.Path(sys.argv[1])
receipt=json.loads(pathlib.Path(sys.argv[2]).read_text())
assert receipt['status']=='PASS'
assert receipt['published_tree']=='packages/oorexx_cli_ui_v0.1-dev14'
assert receipt['source_commit']=='b61cc801549545f7837e80aa5e0462c1761d149b'
assert receipt['tree_sha256']=='2309cb9e6dd1f0cccf8ebf2c152d01c95ab032d64a8fa1bb6e8c33a1612213dd'
result=json.loads((root/receipt['result_path']).read_text())
assert result['status']=='PASS'
tests={t['name']:t for t in result['tests']}
for name in ('source-integrity','native-and-semantic-qualification','estate-source-editor-dev9-binding','estate-notnotes-dev19-ui'):
    assert tests[name]['status']=='PASS' and tests[name]['returncode']==0
native=(root/tests['native-and-semantic-qualification']['stdout_path']).read_text()
assert '5.3.0 r13762' in native
assert native.count('PASS ANSI PTY / Headless cells, cursor, stable command trace')==6
consumer=(root/tests['estate-notnotes-dev19-ui']['stdout_path']).read_text()
assert consumer.count('BOUNDED_CLI_CORPUS_PASS documents=1103 pages=23')==2
print('PASS exact dev14 accepted receipt, runtime, 6 PTY comparisons and NotNotes evidence')
PY
[ "$(cat "$CLI/VERSION")" = 0.1-dev14 ]
sh "$CLI/tests/test_notnotes_dev19.sh"
