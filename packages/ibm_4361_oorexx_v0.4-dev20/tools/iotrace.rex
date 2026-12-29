/* From a state file, list channel programs, without the searches that did not match.  rexx iotrace.rex CONF FOLDER STATE INSTRUCTIONS KEEP
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse arg conf dir file n keep .
m=.S370Configuration~read(conf)~in(dir)~offline~build; .S370State~load(m,file); w=.iolog~new(keep,m~cpu); m~channels~log=w
why=m~run(n); say why m~cpu~reason m~cpu~ic m~cpu~pswString~c2x; w~show
::options digits 20
::class iolog
::method init; expose q keep cpu; use arg keep,cpu; q=.queue~new
::method io
  expose q keep cpu; use arg n,cmd,out,a,at,ccw
  if a=="WAIT" then t="WAIT"; else do; if (cmd//128)%16=3|(cmd//128)=41 then if a[1]=12 then return; t="unit" d2x(a[1],2) "len" a[3] a[2]~left(min(24,a[2]~length))~c2x; end
  q~queue(cpu~ic n d2x(at,6)":"ccw~c2x d2x(cmd,2) out~left(min(16,out~length))~c2x "->" t); if q~items>keep then q~pull
::method ended
::method show; expose q; do l over q; say l; end
::requires "S370State.cls"
::requires "S370Configuration.cls"
