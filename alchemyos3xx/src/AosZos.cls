/* AosZos.cls - how near is this system to z/OS for somebody at a 3270? Every line of zos/probe.txt is something a z/OS user types and what z/OS answers.
   It is typed here, at a 3270 terminal, at the console and as jobs, and the answer is put beside it:
     SAME     the answer of z/OS is there          DIFFERS  it works, the answer is another one          MISSING  refused, or it ends badly
   The report goes to WORK/zos.report.txt; the last line is the score.
   Architecture: Tom Dyer. Code: Claude (Fable 5.2), 29 December 2026. */
::options digits 20
::class AosZos public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-29"
::constant REFUSALS "IKJ56500I|INVALID KEYWORD|COMMAND INVALID|INVALID OPERAND|INVALID OPTION|INVALID PARAMETER|NOT FOUND|IEE305I|IEE535I|ABEND|JCL ERROR|NOT SUPPORTED|IKJ56712I|IKJ56701I|IST039I|NO READY"
::method init; expose build rows user word; use arg build; rows=.array~new; c=build~card~toString("L"," "); parse var c "USER=" user "," ; parse var c "PASSWORD=" word .; user=user~word(1); parse var word word ","
::method run                                               /* the table, the areas that are wanted (none: all). Answers how many are not the same */
  expose build rows user
  use arg table,areas=""; self~read(table); out=.array~new; detail=.array~new; count=.directory~new; t=.nil
  do r over rows; if areas\=="" then do; if areas~left(1)=="/" then do; if r[2]~upper~pos(areas~substr(2)~upper)=0 then iterate; end; else if areas~upper~wordpos(r[4]~word(1)~upper)=0 & areas~upper~wordpos(r[1])=0 then iterate; end
    select
      when r[1]=="O" then got=self~operator(r[2])
      when r[1]=="J" then got=self~job(r[2],r[5])
      otherwise do; if t==.nil then do; t=self~logon; end; if t==.nil then got=.array~of("NO LOGON AT THE TERMINAL"); else if r[1]=="I" then got=self~option(t,r[2]); else got=self~tso(t,r[2],r[1]=="F"); end
    end
    v=self~verdict(r[1],r[3],got); k=r[4]; if count[k]==.nil then count[k]=.array~of(0,0,0); count[k][wordpos(v,"SAME DIFFERS MISSING")]=count[k][wordpos(v,"SAME DIFFERS MISSING")]+1
    if v\=="SAME" then do; detail~append("==" v r[1] r[2]); do l over got; if l~strip\=="" then detail~append("     " l~strip("T")); end; end   /* the whole answer of what is not the same: zos.detail.txt */
    first=""; do l over got; if l~strip\=="" & l~strip\=="READY" & first=="" then first=l~strip~space; end; line=v~left(8) r[1] r[2]~left(44)~strip("T")~left(44) "| z/OS:" r[3]~left(24) "| here:" first~left(70)~strip; out~append(line); build~note(line)
  end
  if t\==.nil then self~logoff(t); s=0; d=0; m=0; out~append(""); do k over count~allIndexes~sort; c=count[k]; out~append(k~left(20) "same" c[1]~right(3) "  differs" c[2]~right(3) "  missing" c[3]~right(3)); s=s+c[1]; d=d+c[2]; m=m+c[3]; end
  score="z/OS at a 3270:" s "of" s+d+m "the same," d "work with another answer," m "missing"; out~append(score); build~write("zos.report.txt",out); build~write("zos.detail.txt",detail); do l over out~section(out~items-count~items); say l; end; return d+m
::method read private
  expose rows user
  use arg table; f=.stream~new(table); if f~query("exists")=="" then self~build~wrong("no" table); lines=f~arrayin; f~close; i=0
  do while i<lines~items; i=i+1; l=lines[i]~changestr("&U",user); if l~left(1)=="#" | l="" then iterate
    if l~left(2)=="J " then do; parse var l "J " name "|" want; cards=.array~new; do while i<lines~items; i=i+1; if lines[i]~strip=="/J" then leave; cards~append(lines[i]~changestr("&U",user)); end; rows~append(.array~of("J",name~strip,want~strip,"JCL",cards)); iterate; end
    parse var l kind " | " typed " | " rest; k=rest~lastPos(" | "); rows~append(.array~of(kind~strip,typed~strip,rest~left(k-1)~strip,rest~substr(k+3)~strip)); end       /* the answer of z/OS may hold || */
::method build; expose build; return build
/* SAME when what z/OS answers is there and nothing was refused */
::method verdict
  use arg kind,want,got; text=got~toString("L","0a"x)~upper; refused=.false; do x over self~REFUSALS~makearray("|"); if text~pos(x)>0 then refused=.true; end
  if kind=="J" then do; mine=""; do w over text~subWords; if w~left(5)\=="AOSIF" then mine=mine w; end; if mine~strip==want~upper then return "SAME";   /* the helper steps of an IF are ours, not the job's */ if text~pos("NOT-RUN")>0 | text~pos("ABEND")>0 then return "MISSING"; return "DIFFERS"; end
  if want=="-" then do; n=0; do l over got; if l~strip\=="" & l~strip\=="READY" then n=n+1; end; if n=0 then return "SAME"; if refused then return "MISSING"; return "DIFFERS"; end
  if want=="*" then do; if refused then return "MISSING"; return "SAME"; end
  hit=.false; do alt over want~upper~makearray("||"); all=.true; do part over alt~makearray("&&"); if text~pos(part~strip)=0 then all=.false; end; if all then hit=.true; end
  if hit & \refused then return "SAME"; if hit & kind=="O" then return "SAME"   /* at the console other lines come in between: a job that is cancelled ends with ABEND, and that is the answer */
  if refused then return "MISSING"; if hit then return "SAME"; return "DIFFERS"
::method operator                                          /* what the console says in the next seconds */
  expose build
  use arg command; h=build~heard; n=h~items; build~say(command); build~go(30); o=.array~new; do i=n+1 to h~items; l=h[i]; if l~strip\=="" & l~pos(command)=0 then o~append(l~strip); end; return o
::method job
  expose build
  use arg name,cards; j="ZP"name~left(6)~strip; signal on syntax name STUCK; text=build~submit(j,cards,1500,"ANY"); c=.AosDeck~new(build)~codes(text); if c=="" then c="NOT-RUN JCL error"; return .array~of(c)
STUCK: w=condition("A"); if w==.nil then w=condition("D"); else w=w[1]                 /* a job that does not end (it waits for a data set that the terminal holds, say) is cancelled, and the table goes on */
  build~say("$C'"j"'"); build~go(20); build~say("$P'"j"'"); build~go(20); return .array~of("DOES-NOT-END" w)
/* ---- the terminal: a 3270 of the Terminal Machine at the TN3270 port of the machine, as an LLM or a person has it. Nothing is read from inside the emulator ---- */
::method logon
  expose build user word
  t=.ZosTerminal~new(build,build~port); if \t~open then return .nil; t~press("CLEAR"); if \t~see("Logon ===>") then return .nil
  t~type(user); t~press("ENTER"); if \t~see("PASSWORD") then return .nil; t~type(word); t~press("ENTER")
  do 40; if \t~see(.array~of("***","===>","READY"),90) then return .nil; if t~last=="***" then do; t~press("ENTER"); t~see("nothing",2); iterate; end; t~see("nothing",4); if t~last\=="***" then leave; end
  return t
::method logoff; use arg t; if self~toReady(t) then do; t~type("LOGOFF"); t~press("ENTER"); t~see("nothing",5); end; t~close
/* an option at the primary menu: what the next panel is; then back */
::method option
  use arg t,keys; if \t~menu then return .array~of("THE PRIMARY OPTION MENU IS NOT THERE"); t~type(keys); t~press("ENTER"); t~see("nothing",4); got=t~screen
  do 8 until t~menu & \t~has("INVALID OPTION"); t~press("PF3"); t~see("nothing",3); if t~last=="***" then t~press("ENTER"); end
  if got~toString("L"," ")~upper~pos("ISPF PRIMARY OPTION MENU")>0 then got=.array~of("INVALID OPTION, STILL AT THE MENU"); return got
::method toReady                                           /* out of ISPF or whatever has the screen */
  use arg t
  nudged=.false
  do 30; if \t~see(.array~of("READY","***","===>","REENTER","ENTER "),60) then do; if nudged then return .false; nudged=.true; t~press("ENTER"); iterate; end; last=t~last   /* a message alone on the screen (ISPF as it ends): ENTER once */
    select
      when last=="READY" then do; t~see("nothing",6); if t~last=="READY" then return .true; end
      when last=="***" then do; t~press("ENTER"); t~see("nothing",2); end
      when last~right(1)=="-" then do; t~press("PA1"); t~see("READY",20); end
      otherwise do; t~press("PF3"); t~see(.array~of("READY","***"),30); end
    end
  end; return .false
::method tso                                               /* commands at READY; all that they write, screen by screen */
  expose build
  use arg t,commands,full; got=.array~new; if \self~toReady(t) then do; build~write("zos.lost.txt",t~rows); return .array~of("NO READY, the screen is in zos.lost.txt"); end
  do c over commands~makearray(";;"); c=c~strip; t~press("CLEAR"); t~see("nothing",1); t~type(c); t~press("ENTER")
    if full then do; t~see("nothing",5); do l over t~screen; got~append(l); end; if \self~toReady(t) then got~append("NO READY AFTERWARDS"); iterate; end
    do 40; if \t~see(.array~of("READY","***","REENTER","ENTER "),40) then do; do l over t~screen; got~append(l); end; got~append("NO READY AFTERWARDS"); build~write("zos.lost.txt",t~rows); self~toReady(t); leave; end; t~see("nothing",1); last=t~last
      do l over t~screen; if l~strip\==c & l~strip\=="***" then got~append(l); end
      if last=="***" then do; t~press("ENTER"); t~see("nothing",1); iterate; end; if last=="READY" then leave
      if last~right(1)=="-" then do; got~append("PROMPT:" last); t~press("PA1"); t~see("READY",20); leave; end; end      /* TSO asks for the operand again: attention, as a person would */
  end; return got

/* A session of the Terminal Machine (code: ChatGPT), and the machine that is given its turns in between: one process, and still only the wire joins them */
::class ZosTerminal
::method init; expose build port t; use arg build,port; t=.nil
::method open
  expose build port t
  t=.TN3270LiveSession~new(.TcpTerminalTransport~new("127.0.0.1",port),.TN3270Wire~new(,.TN3270TelnetProfile~new("IBM-3278-2-E"))); if \t~open~ok then return .false
  do 30; self~turn; end; return .true                      /* its catalog of known MVS states is not attached: with candidate23 the tracker did not know the ISPF menu of TK5 Update 6, and did not come back from one screen (reported to its lane) */
/* pumpOnce of the Terminal Machine makes a whole snapshot each time, a third of a second, also when nothing came: so ask the wire first */
::method turn private; expose build t; build~go(1); do 20; w=t~transport~waitReadable(0); if \w~ok then leave; if \w~value then leave; r=t~pumpOnce(0); if \r~ok then leave; end
::method text private; expose t seen at; g=t~wire~model~generation; if \var("AT") then at=-1; if g\==at then do; seen=t~wire~model~text(t~wire~stream~codepage)~translate(" ","00"x); at=g; end; return seen     /* made anew only when the screen changed: it takes milliseconds */
::method rows; return self~text~makearray("0a"x)
::method screen; o=.array~new; do l over self~rows; if l~strip\=="" then o~append(l~strip("T")); end; return o
::method has; use arg x; return self~text~upper~pos(x~upper)>0
::method last; x=""; do l over self~rows; if l~strip\=="" then x=l~strip; end; return x
::method menu; return self~has("ISPF PRIMARY OPTION MENU")
::method see                                               /* one of the texts; by the clock of MVS */
  expose build
  use arg texts,seconds=60; e=build~machine~cpu~now+seconds*10000000; if texts~isA(.string) then texts=.array~of(texts)
  c=build~machine~cpu; still=0                              /* a machine that waits for a person does not move its clock: 40 turns without an instruction, and nothing more will come */
  do 90000; do x over texts; if self~text~pos(x)>0 then return .true; end; if c~now>e then return .false; ic=c~ic; g=self~generation; self~turn; if c~ic==ic & self~generation==g then still=still+1; else still=0; if still>=40 then return .false; end; return .false
::method generation private; expose t; return t~wire~model~generation
::method type; expose t; use arg x; do 200 while t~wire~model~keyboardLocked; self~turn; end; t~setInputTextAtCursor(x)
::method press; expose t at; use arg key; t~transport~sendBytes(t~wire~frameInput(t~wire~stream~buildReadModified(.Aid3270~send(key)))); if key=="CLEAR" then do; t~wire~model~clear; drop at; end; t~wire~model~keyboardLocked=.true; do 3; self~turn; end
::method close; expose t; t~transport~close
::requires "AosBuild.cls"
::requires "AosDeck.cls"
::requires "TN3270LiveSession.cls"
::requires "TerminalTransport.cls"
