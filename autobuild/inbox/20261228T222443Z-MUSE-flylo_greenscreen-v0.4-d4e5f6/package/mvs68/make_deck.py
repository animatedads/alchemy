#!/usr/bin/env python3
"""Build FLLOAD68 compile/link/run deck for TK5 r6.

Compiler: IKFCBL00 (IBM OS ANS COBOL), as in SYS2.PROCLIB
COBUCLG on TK5RES (no COB proc in SYS1.PROCLIB; SYS2.PROCLIB
has COBUC/COBUCL/COBUCLG/COBULG, compiler in SYS2.LINKLIB,
runtime SYS1.COBLIB). Steps here mirror COBUCLG with explicit
SYSPUNCH/SYSLIB DUMMY and a named load member.

Input cards: 3 cards per CSV record, col 1 = chunk 1/2/3,
cols 2-80 = 79 chars of the CSV line. Pound sign -> GBP,
n-acute -> n (same transliteration as the OS4 PF load).
Password is read from the existing TK5 harness, never stored
in this file; the saved .jcl template carries a placeholder.
"""
import os, re, sys

H = os.path.expanduser('~')
SRC = os.path.join(H, 'workspace/flylo-greenscreen-os4/mvs68/FLLOAD68.cbl')
CSV = os.path.join(H, 'workspace/flylo-greenscreen-os4/mvs/passengers-fl404.csv')
OUT = sys.argv[1] if len(sys.argv) > 1 else '/tmp/flylo68/FLLOAD68.jcl'
TEMPLATE = len(sys.argv) > 2 and sys.argv[2] == 'template'

if TEMPLATE:
    pw = '********'
else:
    pw = re.search(r"PASSWORD=([A-Za-z0-9]+)",
                   open(f'{H}/workspace/gddm-tk5/gddm/run_gddm.py').read()).group(1)

cobol = open(SRC).read().rstrip('\n')
rows = open(CSV, encoding='utf-8').read().replace('£', 'GBP').replace('ń', 'n').splitlines()
assert len(rows) == 181, len(rows)
cards = []
for row in rows:
    assert len(row) <= 237, len(row)
    padded = row.ljust(237)
    for i in range(3):
        cards.append(str(i + 1) + padded[i * 79:(i + 1) * 79])
assert all(len(c) == 80 for c in cards)

deck = f"""//FLLOAD68 JOB (ACCT),'FLYLO68',CLASS=A,MSGCLASS=A,USER=HERC01,
// PASSWORD={pw},MSGLEVEL=(1,1)
//DELSTEP EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN DD *
  DELETE HERC01.FLYLO.PAXOUT PURGE
/*
//COB EXEC PGM=IKFCBL00,
// PARM='LOAD,NODECK,SUPMAP,SIZE=2048K,BUF=1024K,XREF'
//SYSPRINT DD SYSOUT=*
//SYSPUNCH DD DUMMY
//SYSLIB DD DSN=SYS1.COBLIB,DISP=SHR
//SYSUT1 DD UNIT=SYSDA,SPACE=(460,(700,100))
//SYSUT2 DD UNIT=SYSDA,SPACE=(460,(700,100))
//SYSUT3 DD UNIT=SYSDA,SPACE=(460,(700,100))
//SYSUT4 DD UNIT=SYSDA,SPACE=(460,(700,100))
//SYSLIN DD DSN=&&LOADSET,DISP=(NEW,PASS),UNIT=SYSDA,
// SPACE=(80,(500,100))
//SYSIN DD *
{cobol}
/*
//LKED EXEC PGM=IEWL,PARM='LIST,XREF,LET',COND=(5,LT,COB)
//SYSLIN DD DSN=&&LOADSET,DISP=(OLD,DELETE)
// DD DDNAME=SYSIN
//SYSLMOD DD DSN=&&GODATA(FLLOAD68),DISP=(NEW,PASS),UNIT=SYSDA,
// SPACE=(1024,(50,20,1))
//SYSLIB DD DSN=SYS1.COBLIB,DISP=SHR
//SYSUT1 DD UNIT=SYSDA,SPACE=(1024,(50,20))
//SYSPRINT DD SYSOUT=*
//SYSIN DD *
 ENTRY FLLOAD68
 NAME FLLOAD68(R)
/*
//GO EXEC PGM=FLLOAD68,COND=((5,LT,COB),(5,LT,LKED))
//STEPLIB DD DSN=&&GODATA,DISP=SHR
//CSVIN DD *
""" + '\n'.join(cards) + """
/*
//PAXOUT DD DSN=HERC01.FLYLO.PAXOUT,DISP=(NEW,CATLG,DELETE),
// UNIT=SYSDA,SPACE=(TRK,(5,1)),
// DCB=(RECFM=FB,LRECL=240,BLKSIZE=2400)
//REPORT DD SYSOUT=*
//SYSOUT DD SYSOUT=*
//SYSUDUMP DD SYSOUT=*
//VERIFY EXEC PGM=IDCAMS,COND=((5,LT,COB),(5,LT,LKED))
//SYSPRINT DD SYSOUT=*
//SYSIN DD *
  LISTCAT ENTRIES(HERC01.FLYLO.PAXOUT) ALL
  PRINT IDS(HERC01.FLYLO.PAXOUT) CHARACTER COUNT(5)
/*
//
"""
open(OUT, 'w').write(deck)
print(OUT, 'cards', deck.count('\n'), 'csv cards', len(cards))
