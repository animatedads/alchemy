#!/bin/sh
# Tries the JCL converter outside JES2: cards.txt goes through overlays/70-jcl/aosjcl.asm by the harness aosjt.asm, on a running system.
#   sh tests/jcl/jclconv.sh VOLUMES WORK OUT        needs aos.sh start first; the cards that come out are in OUT/jclconv.JCLT.prt
here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/../.." && pwd); deck=${TMPDIR:-/tmp}/jclconv.jcl
{ echo "//JCLT JOB"; echo "//A1 EXEC ASMFC,PARM.ASM='OBJECT,NODECK,NOLIST'"; echo "//ASM.SYSGO DD DSN=&&O1,DISP=(NEW,PASS),UNIT=SYSDA,SPACE=(TRK,(9,9)),"; echo "//  DCB=(RECFM=FB,LRECL=80,BLKSIZE=800)"; echo "//ASM.SYSIN DD *"; cat "$root/overlays/70-jcl/aosjcl.asm"; echo "/*"
  echo "//A2 EXEC ASMFCLG,PARM.ASM='OBJECT,NODECK,NOLIST',PARM.LKED='LIST'"; echo "//ASM.SYSIN DD *"; cat "$here/aosjt.asm"; echo "/*"; echo "//LKED.O1 DD DSN=&&O1,DISP=(OLD,DELETE)"; echo "//LKED.SYSIN DD *"; echo " INCLUDE O1"; echo "/*"
  echo "//GO.SYSUT2 DD SYSOUT=*"; echo "//GO.PROC00 DD DSN=SYS2.PROCLIB,DISP=SHR"; echo "//GO.SYSUT1 DD DATA,DLM=ZZ"; cat "$here/cards.txt"; echo "ZZ"; } > "$deck"
sh "$root/aos.sh" run "$1" "$2" "$3" "$deck" || exit 1
p="$3/jclconv.JCLT.prt"; for w in "NOTIFY=HERC01," "PASSWORD=       ," "//STEP1 EXEC PGM=IEBGENER" "DCB=(RECFM=FB,LRECL=80,BLKSIZE=27920)" "DCB=(BUFNO=2,LRECL=133,RECFM=FBA)" "//SYSUT4   DD UNIT=SYSDA" "PARM='A B, HERC01'" "LRECL=80,BLKSIZE=09440)" "PARM='(STEP1.RC = 0 && STEP2.RC <= 4)'" "COND=((0,NE,AOSIF001),EVEN)," "COND=((1,NE,AOSIF001),ONLY)" "//STEP8    EXEC PGM=IEFBR14,COND=(0,NE)" "// INCLUDE MEMBER=NOSUCH" "//DEALLOC  PROC" "//LKED     PROC SOUT='*'" "// PEND" "//CALL4    EXEC NOSUCHPR" "//SRT1 EXEC PGM=AOSSORT" "//RX1 EXEC PGM=IRXJCL,PARM='HELLO A',REGION=8192K" "//RX2 EXEC PGM=IRXJCL,REGION=4M" "//SRT2 EXEC PGM=AOSSORT,REGION=4M" "//DEALLOC EXEC PGM=IEFBR14" "//PARMLIB  DD  DSN=SYS1.PARMLIB,DISP=SHR"; do
  grep -q -F -- "$w" "$p" || { echo "FAIL: not in the output: $w"; exit 1; }; done; echo PASS
