/* Learned once, then jumped: the machine, its volumes and what it said must be the same as when it is stepped.
   rexx test_timeline.rex CONF FOLDER START RUN [DATABASE]      Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf dir start n db .; if db="" then db="/tmp/timeline."random(1,99999); call SysFileDelete db
call go .false,"steps, stored nowhere"; a=result; call go .true,"steps, learned"; b=result; call go .true,"jumps"; c=result
call SysFileDelete db; if a[1]\==b[1] | a[1]\==c[1] then do; say "FAIL: the states differ, at byte" a[1]~compare(b[1]) a[1]~compare(c[1]); exit 1; end
if a[2]\==c[2] | b[2]\==c[2] then do; say "FAIL: the console lines differ"; say a[2]; say "--"; say c[2]; exit 1; end
if c[3]\=0 then do; say "FAIL:" c[3] "instructions were stepped"; exit 1; end
say "PASS the same state," a[1]~length "bytes, and" a[4] "console lines, three ways"; exit 0
go: procedure expose conf dir start n db; use arg keep,what
  t=time("F"); x=.S370Timeline~new(.S370Configuration~read(conf)~in(dir),start,db); x~jumping=keep; x~learning=keep; l=.lines~new; x~listener=l
  x~run(n); x~say("D T"); x~run(n%2); x~say("D A,L"); x~run(n); t=time("F")-t; x~close
  f=db".s"; .S370State~save(x~machine,f); s=.stream~new(f); s~open("read binary"); y=s~charin(1,s~chars); s~close; call SysFileDelete f
  say what": at" x~machine~cpu~ic", stepped" x~stepped", jumped" x~jumped", seconds" format(t/1000000,,2); return .array~of(y,l~all~makestring("L","|"),x~stepped,l~all~items)
::class lines
::attribute all
::method init; self~all=.array~new
::method line; use arg s; self~all~append(s)
::requires "S370Timeline.cls"
