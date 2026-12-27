#!/usr/bin/env python3
"""x75offl.asm as a job for TK5: assemble, link into SYS2.LINKLIB, put it in.  mkx75.py JOBCARD-FILE [UNIT]  (the first two lines of the file are the job card)
Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026."""
import sys,os
card=open(sys.argv[1]).read().split('\n')[:2]; unit=sys.argv[2] if len(sys.argv)>2 else '7C0'
name=card[0][2:].split()[0]; card[0]='//X75OFFL  '+card[0][2+len(name):].lstrip()
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'x75offl.asm')).read().rstrip('\n')
print('\n'.join(card)); print("//ASML     EXEC ASMFCL,PARM.ASM='LOAD,NODECK',PARM.LKED='LIST,MAP,LET,NCAL'\n//ASM.SYSIN DD *\n"+src+"\n/*\n//LKED.SYSLMOD DD DSN=SYS2.LINKLIB(X75OFFL),DISP=SHR,UNIT=,SPACE=")
print(f"//ON       EXEC PGM=X75OFFL,PARM='ON,{unit}',COND=(4,LT)\n//")
