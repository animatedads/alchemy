#!/bin/sh
# Tries AOSSORT (overlays/70-jcl/aossort.asm) on a running system: seven steps with statements of DFSORT, sortsteps.txt.
#   sh tests/jcl/sorttest.sh VOLUMES WORK OUT       needs aos.sh start first
here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/../.." && pwd); deck=${TMPDIR:-/tmp}/sorttest.jcl
{ echo "//SRT JOB"; echo "//A EXEC ASMFCL,PARM.ASM='OBJECT,NODECK,NOLIST',PARM.LKED='LIST'"; echo "//ASM.SYSIN DD *"; cat "$root/overlays/70-jcl/aossort.asm"; echo "/*"
  echo "//LKED.SYSLMOD DD DSN=&&L(AOSSORT),DISP=(NEW,PASS),UNIT=SYSDA,"; echo "//  SPACE=(TRK,(9,5,2))"; cat "$here/sortsteps.txt"; } > "$deck"
sh "$root/aos.sh" run "$1" "$2" "$3" "$deck" || exit 1
grep -q "T1=0000 T2=0000 T3=0000 T4=0000 T5=0000 T6=0000 T7=0016" "$3/sorttest.codes" || { echo "FAIL: the codes are"; cat "$3/sorttest.codes"; exit 1; }
p="$3/sorttest.SRT.prt"; for w in "ECHO      0005" "<0002>  BRAVO                00999*" "OUT        5" "OUT        3" "AOSS002E NOT UNDERSTOOD: OUTREC"; do
  grep -a -q -F -- "$w" "$p" || { echo "FAIL: not in the output: $w"; exit 1; }; done; echo PASS
