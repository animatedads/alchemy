/* desk3270.rex - a person with two 3270 terminals, one at each system of a sysplex, while one system loses its power.   Started by desk3270.sh, after aos.sh plex
   The terminals are TN3270LiveSession of oorexx_terminal_machine (code: ChatGPT), in a process of their own: only the wire joins them to the desk.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 December 2026 */
numeric digits 20
parse arg . volumes room orders; c=.stream~new(room"/jobcard.txt")~arrayin~makestring("L"," "); parse var c "USER=" user "," ; parse var c "PASSWORD=" word .; user=user~word(1); parse var word word ","
second="HERC02"; f=room"/user2.txt"; if .stream~new(f)~query("exists")\=="" then parse value .stream~new(f)~linein with second word2 .; if \var("word2") then word2=word        /* one user is at one system only: his ISPF profile is locked for all */
desk=.stream~new(orders); desk~open("write append"); bad=0
r=.Terminal3270~new(3270); s=.Terminal3270~new(3271)
call check logon(r,"TK5R",user,word),"TK5R: PLEXISH, logon, READY"; call check logon(s,"TK5S",second,word2),"TK5S: PLEXISH, logon, READY, another user"
x=.Terminal3270~new(3271); call check refused(x,user,word),"the same user cannot log on at TK5S while he is at TK5R:" why; x~close
call check slowest(r,20)<10,"TK5R answers TIME in" shown "s, both systems are up"
call tell "pull S"; do 100 until \s~pump; call SysSleep 0.1; end; call check \s~open,"the terminal at TK5S is cut off"
call check slowest(r,20)<10,"TK5R answers in" shown "s, TK5S is dead"
call SysSleep 8; y=.Terminal3270~new(3270); call check logon(y,"TK5R",second,word2),"the user of the dead system logs on at TK5R"; call bye y; call SysSleep 12; call tell "load S"; call SysSleep 3; call check slowest(r,40)<30,"TK5R answers in" shown "s, TK5S is being loaded"
r2=.nil; t=time("F"); do while time("F")-t<400000000; if r2~isNil then r2=.Terminal3270~new(3271); r~pump; r2~pump; if \r2~open then r2=.nil; else do; r2~press("CLEAR"); if r2~wait("P L E X I S H",8) then leave; end; end
call check \r2~isNil,"TK5S is back in the sysplex after" (time("F")-t)%1000000 "s"; if \r2~isNil then call check logon(r2,"TK5S",second,word2),"TK5S: logon after its return"
call check slowest(r,20)<10,"TK5R was never away:" shown "s"; if \r2~isNil then call bye r2; call bye r; call tell "end"; say word("PASS FAIL",1+(bad>0)); exit bad>0
tell: say time() "desk:" arg(1); desk~lineout(arg(1)); desk~flush; return
refused: procedure expose why; use arg t,user,word; do 5 until t~has("Logon ===>"); t~press("CLEAR"); call SysSleep 0.5; t~wait("Logon ===>",6); end; t~enter(user); if t~wait("PASSWORD",30) then t~enter(word); do 60 until t~has("IN USE") | t~has("ERROR") | t~has("IN PROGRESS") & t~has("***"); t~wait("IN USE",1); end; why=""
  do l over t~text~makearray("0a"x); if l~pos("IKJ")>0 | l~pos(user)>0 then why=why l~strip; end; why=why~strip~left(150); if t~has("IN USE") then return .true; t~show; return .false
check: use arg ok,text; say time() word("NOT-SO ok",1+ok) text; if \ok then bad=bad+1; return
logon: procedure; use arg t,name,user,word
  do 5 until t~has("Logon ===>"); t~press("CLEAR"); call SysSleep 0.5; t~wait("Logon ===>",6); end; if \t~has("P L E X I S H") | \t~has("this is" name) then do; t~show; return .false; end
  t~enter(user); if \t~wait("PASSWORD",60) then do; t~show; return .false; end; t~enter(word)
  /* ENTER at every ***, PF3 at a full screen, until READY stays */
  e=time("F")+180000000; do while time("F")<e; t~wait("nothing",2); x=t~last; if x=="READY" then do; t~wait("nothing",2); if t~last=="READY" then return .true; iterate; end; if x~right(3)=="***" then t~press("ENTER"); else if t~has("===>") | t~has("PF3") then do; was=t~text; t~press("PF3"); do 100 while t~text==was; t~wait("nothing",0.2); end; end; end; t~show; return .false
slowest: procedure expose shown; use arg t,n; a=.array~new; do n; b0=time("F"); t~press("CLEAR"); t~unlocked(60); clear=(time("F")-b0)%1000; b=time("F"); t~enter("TIME"); ok=t~wait("CPU",20); if \ok then do; say time() "NO ANSWER after 20 s"; t~show; t~press("ENTER"); say "after ENTER:" t~wait("CPU",10); t~show; end; a~append(max(clear,(time("F")-b)%1000)); t~wait("nothing",0.5); end; a=a~sortWith(.NumericComparator~new); shown=a[(n+1)%2]/1000 "(worst" a[n]/1000")"; return a[n]/1000
bye: use arg t; t~press("CLEAR"); t~wait("nothing",0.5); t~enter("LOGOFF"); t~wait("Logon ===>",20); t~close; return
::class Terminal3270
::attribute open get
::method init; expose t open; use arg port; t=.TN3270LiveSession~new(.TcpTerminalTransport~new("127.0.0.1",port),.TN3270Wire~new(,.TN3270TelnetProfile~new("IBM-3278-2-E"))); open=t~open~ok; do 10; self~pump; call SysSleep 0.05; end
::method pump; expose t open; do forever; if \open then return .false; r=t~pumpOnce(0); if \r~ok then do; open=.false; return .false; end; if \r~value~activity then return .true; end
::method text; expose t; return t~wire~model~text(t~wire~stream~codepage)~translate(" ","00"x)
::method has; use arg x; return self~text~pos(x)>0
::method last; o=""; do l over self~text~makearray("0a"x); if l\="" then o=l~strip; end; return o
::method wait; expose open; use arg x,seconds; e=time("F")+seconds*1000000; do until time("F")>e; if \self~pump then return .false; if self~has(x) then return .true; call SysSleep 0.02; end; return .false
::method press; expose t open; use arg key; if \open then return; open=t~transport~sendBytes(t~wire~frameInput(t~wire~stream~buildReadModified(.Aid3270~send(key))))~ok; if key=="CLEAR" then t~wire~model~clear; t~wire~model~keyboardLocked=.true
::method unlocked; expose t open; use arg seconds; e=time("F")+seconds*1000000; do while time("F")<e & open; self~pump; if \t~wire~model~keyboardLocked then return .true; call SysSleep 0.02; end; return .false
::method enter; expose t; use arg x; self~unlocked(60); t~setInputTextAtCursor(x); self~press("ENTER")
::method show; do l over self~text~makearray("0a"x); if l\="" then say "   |" l~strip("T"); end
::method close; expose t; t~transport~close
::options digits 20
::requires "TN3270LiveSession.cls"
::requires "TerminalTransport.cls"
