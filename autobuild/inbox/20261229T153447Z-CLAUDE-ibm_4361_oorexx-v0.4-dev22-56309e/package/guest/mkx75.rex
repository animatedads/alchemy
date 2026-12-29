/* The job that puts x75offl.asm into TK5.  rexx mkx75.rex JOBCARD OUT [UNIT]     JOBCARD: a file whose first two lines are your job card
   It assembles and links SYS2.LINKLIB(X75OFFL), writes the procedure SYS1.PROCLIB(X75OFFL) and the commands SYS1.PARMLIB(COMMND75), and starts nothing.
   Then answer IEA101A with  R 00,CMD=(00,75)  at an IPL; or  S X75OFFL  at any time.  No member TK5 brought is changed.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 December 2026. */
parse arg card out unit .; if unit="" then unit="7C0"; if out="" then do; say "rexx mkx75.rex JOBCARD OUT [UNIT]"; exit 2; end
here=.context~package~name; here=here~left(here~lastPos("/")); in=.stream~new(card); one=in~linein; two=in~linein; in~close; parse var one "//" . rest
o=.array~of("//X75OFFL  "rest~strip,two,"//ASML     EXEC ASMFCL,PARM.ASM='LOAD,NODECK',","//             PARM.LKED='LIST,MAP,LET,NCAL,AC=1'","//ASM.SYSIN DD *")
src=.stream~new(here"x75offl.asm"); if src~open("read")\=="READY:" then do; say "no" here"x75offl.asm"; exit 2; end; o~appendAll(src~arrayin); src~close
o~appendAll(.array~of("/*","//LKED.SYSLMOD DD DSN=SYS2.LINKLIB(X75OFFL),DISP=SHR,UNIT=,SPACE="))
o~appendAll(member("PROC","SYS1.PROCLIB","X75OFFL",.array~of("//X75OFFL  PROC U="unit,"//* X'75' OF HERCULES PROGRAMS TO THE IBM 3172 OFFLOAD AT UNIT U","//* ARCHITECTURE: TOM DYER. CODE: CLAUDE (OPUS 5.6)","//X75OFFL  EXEC PGM=X75OFFL,PARM='ON,&U',TIME=1440")))
o~appendAll(member("COMM","SYS1.PARMLIB","COMMND75",.array~of("COM='S X75OFFL'"))); o~append("//")
do l over o; if l~length>71 & l~left(3)\=="//*" then do; say "longer than 71:" l; exit 1; end; end
call SysFileDelete out; f=.stream~new(out); f~open("write replace"); f~arrayout(o); f~close; say out o~items "cards"; exit 0
::routine member; use arg step,library,name,text
  a=.array~of(left("//"step,11)"EXEC PGM=IEBGENER,COND=(4,LT)","//SYSPRINT DD SYSOUT=*","//SYSIN    DD DUMMY","//SYSUT2   DD DSN="library"("name"),DISP=SHR","//SYSUT1   DD DATA,DLM='@@'"); a~appendAll(text); a~append("@@"); return a
