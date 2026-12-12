#!/bin/sh
set -eu
: "${ALCHEMY_REPO_ROOT:?estate checkout required}"
ROOT="$ALCHEMY_REPO_ROOT"
CLI="$ROOT/packages/oorexx_cli_ui_v0.1-dev16"
RECEIPT="$ROOT/autobuild/receipts/20261212T100700Z-CHATGPT-oorexx_cli_ui-v0.1-dev16-14da63.json"
python3 - "$ROOT" "$RECEIPT" <<'PY'
import json,pathlib,sys
root=pathlib.Path(sys.argv[1])
receipt=json.loads(pathlib.Path(sys.argv[2]).read_text())
assert receipt['status']=='PASS'
assert receipt['published_tree']=='packages/oorexx_cli_ui_v0.1-dev16'
assert receipt['source_commit']=='a2887a6271b79bad860e09f599c6391cd00cf384'
assert receipt['tree_sha256']=='2435f58128fb1d693e6f3608755131470192f5ebf795769814a482d2a1244694'
result=json.loads((root/receipt['result_path']).read_text())
assert result['status']=='PASS'
tests={t['name']:t for t in result['tests']}
for name in ('source-integrity','native-and-semantic-qualification','estate-source-editor-dev9-binding','estate-notnotes-dev19-ui','estate-notnotes-dev24-ui'):
    assert tests[name]['status']=='PASS' and tests[name]['returncode']==0
native=(root/tests['native-and-semantic-qualification']['stdout_path']).read_text()
assert '5.3.0 r13762' in native
assert native.count('PASS ANSI PTY / Headless cells, cursor, stable command trace')==6
assert 'PASS scalar editor movement, selection, cell projection and completion guards' in native
assert 'PASS bounded form focus, resize, UTF-8 prompt movement and draft history' in native
for name in ('estate-notnotes-dev19-ui','estate-notnotes-dev24-ui'):
    consumer=(root/tests[name]['stdout_path']).read_text()
    assert consumer.count('BOUNDED_CLI_CORPUS_PASS documents=1103 pages=23')==2
print('PASS exact dev16 accepted receipt, runtime, PTY, form/prompt/editor and NotNotes evidence')
PY
[ "$(cat "$CLI/VERSION")" = 0.1-dev16 ]
sh "$CLI/tests/test_notnotes_dev24.sh"
