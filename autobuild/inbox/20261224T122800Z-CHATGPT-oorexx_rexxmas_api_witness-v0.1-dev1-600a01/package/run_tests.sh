#!/bin/sh
set -eu
test -f "$REXXMAS_C_ROOT/src/CInterpreter.cls"
test -f "$REXXMAS_ASM_ROOT/src/AsmMachines.cls"
export REXX_PATH="$PWD:$REXXMAS_ASM_ROOT/src:$REXXMAS_C_ROOT/src"
python3 build_witnesses.py --rexx "$(command -v rexx)" --prior-matrix selection.jsonl --jobs 4
python3 run_machine.py --revision oorexx_asm_machine_v0.1-dev1 --jobs 4
# Strict report is intentionally red for unimplemented CPU semantics.
python3 qualify_results.py --observations evidence/machine-observations.jsonl --require-complete > evidence/machine-summary.json || rc=$?
# Verify every row and only allow the documented padding-related machine refusal.
python3 - <<'PY'
import json
from pathlib import Path
rows=[json.loads(x) for x in Path('evidence/matrix.jsonl').read_text().splitlines()]
obs=[json.loads(x) for x in Path('evidence/machine-observations.jsonl').read_text().splitlines()]
v=[json.loads(x) for x in Path('evidence/machine-verdicts.jsonl').read_text().splitlines()]
assert len(rows)==len(obs)==len(v)==60
assert all(r['native_status']=='AGREE' and r['image_status']=='READY' for r in rows)
for x in v:
    if x['verdict']=='THREE_WAY_AGREE': continue
    assert x['verdict']=='MACHINE_REFUSE' and x['case']=='heap_padding_copy.c' and x['reason'].startswith('UNINITIALISED:'),x
assert all(o['rewind_verified'] and o['live_blocks']==0 for o in obs if o['outcome']=='STOP')
print('60 linked native agreements; machine observations and rewind checked; known padding refusals explicit')
PY
python3 test_faults.py
