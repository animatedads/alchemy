/* From a state file, show the way to the stop: branches taken and supervisor calls.  rexx last.rex CONF FOLDER STATE KEEP
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse arg conf dir unit keep .
m=.S370Configuration~read(conf)~in(dir)~offline~build; .S370State~load(m,unit); w=.way~new(keep); m~cpu~trace=w; why=m~run(20000000)
say why m~cpu~reason m~cpu~ic m~cpu~pswString~c2x; w~show
::options digits 20
::class way
::method init; expose ring calls keep was checks; checks=.queue~new; use arg keep; ring=.queue~new; calls=.queue~new; was=-1
::method note
  expose ring calls keep was
  use arg ia,d,r,cpu
  if ia\=was then do; ring~queue(d2x(ia,6) "R0="d2x(r[1],8) "R1="d2x(r[2],8) "R13="d2x(r[14],8) "R14="d2x(r[15],8) "R15="d2x(r[16],8)); if ring~items>keep then ring~pull; end
  was=ia+d[7]
  if d[1]=="OP_0A" then do; calls~queue("SVC" d[8] "at" d2x(ia,6) "R0="d2x(r[1],8) "R1="d2x(r[2],8) "R15="d2x(r[16],8) "ic" cpu~ic); if calls~items>40 then calls~pull; end
::method interrupt
  expose ring checks; use arg kind,code,ia,cpu; ring~queue("---" kind code "at" d2x(ia,6))
  if kind="PGM" then if code\=17 then do; x=""; do i=0 to 15; x=x d2x(cpu~gpr(i),8); end; checks~queue("CHECK" code "at" d2x(ia,6) cpu~peek(ia,6)~c2x "ic" cpu~ic x); if checks~items>12 then checks~pull; end
::method show; expose ring calls checks; do l over checks; say l; end; do l over calls; say l; end; do l over ring; say l; end
::requires "S370State.cls"
::requires "S370Configuration.cls"
