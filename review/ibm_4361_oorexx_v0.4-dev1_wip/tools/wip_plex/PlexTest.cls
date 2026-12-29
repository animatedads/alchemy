/* what the experiments with two systems share. Architecture: Tom Dyer. Code: Claude (Opus 5.6) */
::options digits 20
::class PlexTest public subclass MvsPlex
::method init; expose names user; use arg work,from,layers=""; names=.array~of("TK5R","TK5S"); user=.stream~new("/tmp/guide.kvC9/work/jobcard.txt")~arrayin[2]; call SysMkDir work; self~init:super(work,"/tmp/guide.kvC9/work/volumes","/home/claude/s370/new/ibm_4361_oorexx_v0.4-dev1",names,layers); if from\=="" then self~restore(from)
::method card; expose user names; use arg job,sys; return .array~of("//"job~left(8) "JOB (1),'PLEX',CLASS=A,MSGCLASS=A,MSGLEVEL=(1,1),",user,"/*JOBPARM SYSAFF="names[sys]",RESTART=Y")
::method hold                                              /* a job that has a data set for so many hundredths of a second; ABEND: it ends badly then */
  use arg job,sys,dsn,disp,time,how=""
  d=self~card(job,sys); d~append("//S1 EXEC ASMFCLG,PARM.ASM='LOAD,NODECK'"); d~append("//ASM.SYSIN DD *")
  do l over .array~of("HOLD     CSECT","         STM   14,12,12(13)","         BALR  12,0","         USING *,12","         ST    13,SAVE+4","         LA    13,SAVE","         WTO   '"job~left(8) "HAS IT'","         STIMER WAIT,BINTVL==F'"time"'","         WTO   '"job~left(8) "IS DONE'", -
     word("         #         ABEND#123",1+(how="ABEND"))~changestr("#",""),"         L     13,SAVE+4","         LM    14,12,12(13)","         SR    15,15","         BR    14","SAVE     DC    18F'0'","         END"); if l\="" then do; if l~strip="ABEND123" then l="         ABEND 123"; d~append(l); end; end
  d~append("/*"); if dsn\="" then d~append("//GO.X DD DSN="dsn",DISP="disp); d~append("//"); return d
::method make; use arg job,sys,dsn; d=self~card(job,sys); d~append("//S1 EXEC PGM=IEFBR14"); d~append("//A DD DSN="dsn",DISP=(NEW,CATLG),UNIT=SYSDA,"); d~append("//  VOL=SER=TSO001,SPACE=(TRK,1)"); d~append("//"); return d
::method both; expose names; use arg texts,from1=1,from2=1; from=.array~of(from1,from2); a=.array~new; do i=1 to 2; do l over self~said[i]~lines~section(from[i]); do t over texts~makearray("|"); if l~pos(t)>0 then do; a~append(l~left(8)~translate("0","<") names[i] l); leave; end; end; end; end; do l over a~sort; say "   " l~substr(10); end
::method marks; return self~said[1]~lines~items+1 self~said[2]~lines~items+1
::requires "MvsPlex.cls"
