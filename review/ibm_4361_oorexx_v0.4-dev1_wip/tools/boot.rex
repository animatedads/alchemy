/* Load a system and run it.  rexx boot.rex CONF FOLDER UNIT INSTRUCTIONS LOG [TRACE [FROM]]
   LOG gets progress and what the consoles say; TRACE every instruction with its registers, from address FROM on.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf folder unit limit logf tracef from hurry rest
/* UNIT may be the name of a state file; then the machine goes on from there. At every 10 million instructions LOG.state is written. */
replies=.array~new; r=.stream~new(conf".replies"); if r~query("exists")\=="" then do l over r~arrayin; if l~left(1)\="#" then if l\="" then replies~append(l); end
log=.logfile~new(logf); m=.S370Machine~new; m~configure(conf,folder)
do n over m~channels~numbers; d=m~channels~device(n); if d~isA(.S370Console) then d~listener=.speaker~new(log,n,d,replies); end
if hurry\="" then m~channels~hurry=hurry; if unit~length>4 then do; .S370State~load(m,unit); log~say("RESUMED" unit "AT" m~cpu~ic); end; else do; m~load(unit~right(4,0)); log~say("LOADED" unit "PSW" m~cpu~pswString~c2x); end
tr=.nil; if tracef\="" then do; tr=.tracer~new(tracef,x2d(from)); m~cpu~trace=tr; end
t=time("E"); done=m~cpu~ic; saved=done; limit=limit+done; step=1000000; if tr\==.nil then step=50000
do while done<limit
  k=min(step,limit-done); why=m~run(k); done=m~cpu~ic
  log~say("AT" done "SECONDS" format(time("E"),,1) "PSW" m~cpu~pswString~c2x "CLOCK" format(m~cpu~now/10000000,,2) "SIO" m~channels~counts["SIO 0"])
  if done-saved>=10000000 & why="LIMIT" then do; saved=done; call SysFileMove logf".state",logf".older"; .S370State~save(m,logf".state"); log~say("FROZEN AT" done); end
  if why="IDLE" | why="WAIT" | m~channels~work~items>0 then do                       /* is there something to answer? */
    do n over m~channels~numbers; d=m~channels~device(n); if d~isA(.S370Console) then if d~listener~answer(m) then why="LIMIT"; end
  end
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
::class speaker                                            /* writes what a console says and answers from the list of replies */
::method init; expose log n dev replies due; use arg log,n,dev,replies; due=.queue~new
::method line
  expose log n replies due
  use arg s
  log~say(n"|" s~strip("T"))
  do l over replies; parse var l id answer; if s~pos(id)>0 then due~queue(answer); end
::method answer
  expose log n dev due
  use arg m
  if due~items=0 then return .false
  a=due~pull; if a="(enter)" then a=""; log~say(n"<" a); dev~reply(a); m~channels~resume(n,m~cpu); return .true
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
