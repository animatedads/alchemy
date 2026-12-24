#!/bin/sh
set -eu
test -f "$REXXMAS_C_ROOT/src/CInterpreter.cls"
test -f "$REXXMAS_ASM_ROOT/src/AsmMachines.cls"
export REXX_PATH="$REXXMAS_ASM_ROOT/src"
python3 build_witnesses.py --rexx "$(command -v rexx)" --jobs 4
python3 test_contract.py
python3 run_machine.py --revision "oorexx_asm_machine_v0.1-dev1" --limit 1
python3 qualify_results.py --observations evidence/machine-observations.jsonl
python3 - <<'PY'
import json
from collections import Counter
from pathlib import Path
s=json.loads(Path('evidence/summary.json').read_text())
assert s['rows']==825 and s['native']=={'AGREE':825}
v=Counter(json.loads(x)['verdict'] for x in Path('evidence/machine-verdicts.jsonl').read_text().splitlines())
assert v['THREE_WAY_AGREE']==1
assert not any(v[k] for k in ('MACHINE_DIFFERS','MACHINE_REFUSE','MACHINE_ERROR','WRONG_STOP_PC','BASELINE_DISAGREES','MACHINE_LIMIT'))
print('825 native agreements; one actual emulator agreement; all other images pending or not built in this bounded gate')
PY
