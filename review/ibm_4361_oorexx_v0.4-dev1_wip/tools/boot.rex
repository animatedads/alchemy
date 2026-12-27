/* Load a system and run it.  rexx boot.rex CONF FOLDER UNIT INSTRUCTIONS LOG [TRACE [FROM]]
   LOG gets progress and what the consoles say; TRACE every instruction with its registers, from address FROM on.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf folder unit limit logf tracef from hurry rest
/* UNIT may be the name of a state file; then the machine goes on from there. At every 10 million instructions LOG.state is written. */
log=.logfile~new(logf); c=.S370Configuration~read(conf)~in(folder); if tracef\="" then c~offline; do a over c~advice; log~say("NOTE" a); end; m=c~build
do o over m~connections; if o~isA(.S370OperatorConnection) then o~listener=.speaker~new(log,o~devices[1]~number); end
if hurry\="" then m~channels~hurry=hurry; if unit~length>4 then do; .S370State~load(m,unit,"changed"); log~say("RESUMED" unit "AT" m~cpu~ic); end; else do; m~load(unit~right(4,0)); log~say("LOADED" unit "PSW" m~cpu~pswString~c2x); end
tr=.nil; if tracef\="" then do; tr=.tracer~new(tracef,x2d(from)); m~cpu~trace=tr; end
t=time("E"); done=m~cpu~ic; saved=done; limit=limit+done; step=1000000; if tr\==.nil then step=50000
do while done<limit
  k=min(step,limit-done); why=m~run(k); done=m~cpu~ic
  log~say("AT" done "SECONDS" format(time("E"),,1) "PSW" m~cpu~pswString~c2x "CLOCK" format(m~cpu~now/10000000,,2) "SIO" m~channels~counts["SIO 0"])
  if done-saved>=10000000 & why="LIMIT" then do; saved=done; call SysFileMove logf".state",logf".older"; .S370State~save(m,logf".state"); log~say("MACHINE SAVED AT" done); end
  if why\="LIMIT" then leave
end
.S370State~save(m,logf".stop"); log~say("STOP" why m~cpu~reason "INSTRUCTIONS" m~cpu~ic "SECONDS" format(time("E"),,1) "PSW" m~cpu~pswString~c2x)
x=""; do i=0 to 15; x=x d2x(m~cpu~gpr(i),8); end; log~say("GPR"||x); x=""; do i=0 to 15; x=x d2x(m~cpu~cr(i),8); end; log~say("CR"||x)
do k over m~cpu~odd~allIndexes~sort; log~say("OPERATION EXCEPTION" k "times" m~cpu~odd[k]); end
if tr\==.nil then tr~close
::options digits 20
::class logfile
::method init; expose path; use arg path; call SysFileDelete path
::method say; expose path; use arg s; o=.stream~new(path); o~open("write append"); o~lineout(s); o~close
::class speaker                                            /* writes what a console says */
::method init; expose log n; use arg log,n
::method line; expose log n; use arg s; log~say(n"|" s~strip("T"))
::class tracer
::method init; expose f b on from k; use arg path,from; call SysFileDelete path; f=.stream~new(path); f~open("write replace"); b=.mutablebuffer~new; on=(from=0); k=0
::method note
  expose b on from k f
  use arg ia,d,r,cpu
  if \on then if ia=from then on=1; else return
  b~append(d2c(ia,4)); b~append(d[11]~left(2)); do i=1 to 16; b~append(d2c(r[i],4)); end; k=k+1
  if k//2000=0 then do; f~charout(b~string); b~setBufferSize(0); end
::method interrupt; use arg kind,code,ia,cpu
::method close; expose f b; f~charout(b~string); f~close
::requires "S370State.cls"
::requires "S370Configuration.cls"
