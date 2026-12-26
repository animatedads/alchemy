#!/usr/bin/env bash
set -euo pipefail
D=$(cd "$(dirname "$0")/.." && pwd)
W=$(realpath "$1")
python3 - "$D" "$W" <<'PY'
import sys,pathlib,shlex,subprocess,tempfile
d,w=map(pathlib.Path,sys.argv[1:])
f=shlex.split((w/'host/flags.txt').read_text())
with tempfile.TemporaryDirectory() as td:
 exe=td+'/bank-unit'
 subprocess.run(['gcc',*f,'-I'+str(d),str(d/'tests/bank_unit.c'),str(d/'bank.c'),str(d/'service.c'),str(d/'task.c'),str(d/'task2.c'),str(d/'slots.c'),str(w/'host/librxlean.a'),'-lm','-o',exe],check=True)
 subprocess.run([exe,str(d/'fixtures/umitask.rxbin')],check=True)
PY
