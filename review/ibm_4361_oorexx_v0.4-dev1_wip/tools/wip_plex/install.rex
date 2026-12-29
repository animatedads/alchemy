numeric digits 20
parse arg from to
p=.MvsPlex~new("/home/claude/plex/x","/tmp/guide.kvC9/work/volumes","/home/claude/s370/new/ibm_4361_oorexx_v0.4-dev1",.array~of("TK5R","TK5S"))
p~restore(from); user=.stream~new("/tmp/guide.kvC9/work/jobcard.txt")~arrayin[2]; names=.array~of("TK5R","TK5S")
all=.array~new; do i=1 to 2; d=.array~of("//AOSX"i"   JOB (1),'AOSXCF',CLASS=A,MSGCLASS=A,MSGLEVEL=(1,1),",user,"/*JOBPARM SYSAFF="names[i],"//PROC EXEC PGM=IEBUPDTE,PARM=MOD","//SYSPRINT DD SYSOUT=*","//SYSUT1 DD DSN=SYS2.PROCLIB,DISP=SHR","//SYSUT2 DD DSN=SYS2.PROCLIB,DISP=SHR","//SYSIN DD DATA,DLM='@@'","./ ADD NAME=AOSXCF", -
  "//AOSXCF  PROC LOCKS=LOCAL,RULES=AOSGRS00","//AOSXCF  EXEC PGM=AOSXCF,DPRTY=(15,15),TIME=1440,PARM='&LOCKS'","//RULES    DD DSN=SYS1.PARMLIB(&RULES),DISP=SHR","@@", -
  "//RULES EXEC PGM=IEBUPDTE,PARM=MOD","//SYSPRINT DD SYSOUT=*","//SYSUT1 DD DSN=SYS1.PARMLIB,DISP=SHR","//SYSUT2 DD DSN=SYS1.PARMLIB,DISP=SHR","//SYSIN DD DATA,DLM='@@'","./ ADD NAME=AOSGRS00","* WHICH ENQ NAMES HOLD FOR ALL SYSTEMS. THE FIRST LINE THAT FITS","GLOBAL SYSDSN PLEX.*","GLOBAL SYSDSN HERC02.*","LOCAL SYSDSN *","@@", -
 "//S1 EXEC ASMFCL,PARM.ASM='OBJECT,NODECK',PARM.LKED='LIST,AC=1'","//ASM.SYSLIB DD","//           DD DSN=SYS1.AMODGEN,DISP=SHR","//ASM.SYSIN DD *")
  d~appendAll(.stream~new("/home/claude/s370/new/ibm_4361_oorexx_v0.4-dev1/guest/aosxcf.asm")~arrayin); d~append("/*"); d~append("//LKED.SYSLMOD DD DSN=SYS1.LINKLIB(AOSXCF),DISP=SHR"); d~append("//"); all~appendAll(d); end; p~job(1,all)
do 60; p~go(1); n=0; do s over p~said; do l over s~lines; if l~pos("$HASP250 AOSX")>0 then n=n+1; end; end; if n=2 then leave; end; p~note(n "jobs done")
do i=1 to 2; p~machines[i]~connection("000E")~page; do l over p~command(i,"S AOSXCF",6); say "   " l; end; end
p~go(5); do i=1 to 2; say names[i]; do l over p~said[i]~lines; if l~pos("AOSX")>0 then say "   " l; end; end; p~save(to)
::requires "MvsPlex.cls"
