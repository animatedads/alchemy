/* Work at a 3270 of the machine by a script, over TN3270.  rexx terminal.rex CONF FOLDER START TERMINAL SCRIPT [SAVE]
   START is a unit to load from or a state file, TERMINAL is TYPE@NUMBER:PORT. The terminal is TN3270LiveSession of
   oorexx_terminal_machine (code: ChatGPT): another program than the one that serves it, so each tests the other.
   Lines of the script:  wait TEXT | type TEXT | press KEY | operator TEXT | heard TEXT | run INSTRUCTIONS | ready UNIT | show
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf dir start terminal script keep .; parse var terminal type ":" port
c=.S370Configuration~read(conf)~in(dir); m=c~build; op=.nil; if m~channels~device("0009")\==.nil then op=m~connection("0009"); if op\==.nil then op~listener=.typed~new
if start~length>4 then .S370State~load(m,start,"changed")
t=.TN3270LiveSession~new(.TcpTerminalTransport~new("127.0.0.1",port),.TN3270Wire~new(,.TN3270TelnetProfile~new(type))); r=t~open; if \r~ok then do; say r~code r~detail; exit 1; end
do 20; m~poll; t~pumpOnce(0.02); end; call show t      /* it is switched on */
if start~length<=4 then m~load(start~right(4,0)); say "started at" m~cpu~ic; bad=0; most=60000000
do l over .stream~new(script)~arrayin
  parse var l verb rest; if verb="" | verb~left(1)="#" then iterate; say time() "ic" m~cpu~ic ":" l; ok=.true
  select case verb
    when "wait" then ok=go(m,t,op,rest,"",most)
    when "heard" then ok=go(m,t,op,"",rest,most)
    when "run" then call go m,t,op,"0"x,"",rest
    when "type" then do; r=t~setInputTextAtCursor(rest); ok=r~ok; if \ok then say r~code r~detail; end
    when "press" then do; r=t~transport~sendBytes(t~wire~frameInput(t~wire~stream~buildReadModified(.Aid3270~send(rest)))); if rest="CLEAR" then t~wire~model~clear; ok=r~ok; end
    when "operator" then op~say(rest)
    when "ready" then m~channels~device(rest)~signal("04"x)
    when "show" then call show t
    otherwise say "what is" verb"?"
  end
  if \ok then do; say "FAILED:" l; call show t; bad=1; leave; end
end
if keep\="" then .S370State~save(m,keep)
t~transport~close; m~close; say word("PASS FAIL",bad+1) "at" m~cpu~ic; exit bad
::routine go
  use arg m,t,op,text,heard,most
  n=0; if op\==.nil then n=op~lines~items; from=0; if text\=="" then nop
  do while from<most
    why=m~run(250000); from=from+250000
    do while .true; r=t~pumpOnce(0); if \r~ok then do; say r~code r~detail; return .false; end; if \r~value~activity then leave; end
    if text\=="" & text\=="0"x then if screen(t)~pos(text)>0 then return .true
    if heard\=="" then do i=n+1 to op~lines~items; if op~lines[i]~pos(heard)>0 then return .true; end
    if why="IDLE" | why="WAIT" then do; if text=="0"x then return .true; idle=0; if var("quiet") then idle=quiet; quiet=idle+1; if quiet>40 then return .false; end; else if why\="LIMIT" then do; say why m~cpu~reason; return .false; end
  end
  return .false
::routine screen; use arg t; return t~wire~model~text(t~wire~stream~codepage)~translate(" ","00"x)
::routine show; use arg t; do l over screen(t)~makearray("0a"x); if l\="" then say "   |" l~strip("T"); end
::class typed
::method line; use arg s; say "   0009:" s~strip("T")
::requires "S370State.cls"
::requires "S370Configuration.cls"
::requires "TN3270LiveSession.cls"
::requires "TerminalTransport.cls"
