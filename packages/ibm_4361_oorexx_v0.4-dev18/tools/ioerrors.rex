/* From a state file, show every channel program that ended badly, with the commands before.  rexx ioerrors.rex CONF FOLDER STATE INSTRUCTIONS MOST
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse arg conf dir file n most .
m=.S370Configuration~read(conf)~in(dir)~offline~build; .S370State~load(m,file); m~channels~log=.w~new(m~cpu,most); m~run(n); say m~cpu~ic
::options digits 20
::class w
::method init; expose cpu most last; use arg cpu,most; last=.directory~new
::method io
  expose cpu most last; use arg n,cmd,out,a,at,ccw
  if last[n]==.nil then last[n]=.queue~new; q=last[n]
  if a=="WAIT" then return
  line=cpu~ic n d2x(at,6)":"ccw~c2x d2x(cmd,2) out~left(min(16,out~length))~c2x "-> unit" d2x(a[1],2) "used" a[3] a[2]~left(min(16,a[2]~length))~c2x
  if (cmd//128)=49 & a[1]=12 then return
  q~queue(line); if q~items>9 then q~pull
::method ended
  expose cpu most last; use arg n,unit,chan,rest,at
  if bitand(chan,"7F"x)=="00"x & unit\=14 then return; if last[n]==.nil then return
  do l over last[n]; .error~lineout(l~left(min(l~length,170))); end; .error~lineout("  ENDED" n "unit" d2x(unit,2) "channel" chan~c2x "left" rest "at" d2x(at,6)); last[n]~empty; most=most-1; if most<1 then exit
::requires "S370State.cls"
::requires "S370Configuration.cls"
