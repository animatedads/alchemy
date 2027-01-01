/* S370Timeline.cls - the machine and what is already known about its way: states in SQLite, reached by a jump.
   Idea and architecture: Tom Dyer, 27 December 2026: learn step by step, store each state under an identification key, and when the same way
   comes again jump to the state at its end; the states lie in the database, where the interpreter's garbage collection never walks over them.
   Code: Claude (Opus 5.6). Database: SQLite by Rexx/SQL (Mark Hessling), package oorexx_rexxsql_backend.

     c=.S370Configuration~read("tk5.conf")~in(VOLUMES); t=.S370Timeline~new(c,"390","tk5.sqlite")
     t~run(135000000); t~say("D T"); t~run(2000000); t~deck("000C",cards); t~run(9000000); t~machine ...

   The key says how the machine came to where it is: configuration, contents of the reply list, volumes, start, and every input with the
   instruction it was given at. The machine without a clock on the wall depends on nothing else, so the same key and the same instruction are the
   same state. What nobody has done before is stepped and learned; what is known is jumped. What the machine said meanwhile is given again.
   Terminals, networks, services and card folders from outside come when they like, so they are taken off the configuration.
   A run is always a whole number of STEP instructions after the last input, because the places where the machine looks outside depend on it. */
::options digits 20
::class S370Timeline public
::constant module_version "0.4-dev25"
::constant module_lastChanged "2026-12-28"
::constant STEP 250000
::attribute machine get
::attribute every                                          /* a state is stored after so many steps, and at the end of each run */
::attribute learning                                       /* .false: go on by steps, but store nothing */
::attribute jumping
::attribute jumped get                                     /* instructions that were not carried out */
::attribute stepped get
::attribute listener                                       /* gets every line of the consoles as line(text), also after a jump */
::attribute key get
::attribute point get
::method init
  expose machine db key point out sizes was packed since jumped stepped begun why clean
  use arg configuration,start,path
  self~every=8; self~learning=.true; self~jumping=.true; self~listener=.nil; jumped=0; stepped=0; point=0; out=.array~new; sizes=.directory~new; since=0; why="LIMIT"
  c=configuration~offline("tn3270 vnet cards services")
  db=.RexxSqlSqliteSession~open(path); do s over .array~of("PRAGMA synchronous=OFF","PRAGMA journal_mode=MEMORY","PRAGMA cache_size=-65536", -
    "CREATE TABLE IF NOT EXISTS point (id INTEGER PRIMARY KEY, parent INTEGER, key TEXT, ic INTEGER, why TEXT)","CREATE INDEX IF NOT EXISTS way ON point(key,ic)", -
    "CREATE TABLE IF NOT EXISTS part (point INTEGER, name TEXT, data BLOB, PRIMARY KEY(point,name)) WITHOUT ROWID", -
    "CREATE TABLE IF NOT EXISTS said (point INTEGER, seq INTEGER, whom TEXT, data BLOB, PRIMARY KEY(point,seq)) WITHOUT ROWID"); self~sql(s); end
  machine=c~build; clean=.true; do o over machine~connections; if o~isA(.S370OperatorConnection) then o~listener=self; end
  do o over machine~connections; f=self~written(o); if f\=="" then do; n=.stream~new(f)~query("size"); if n="" then n=0; sizes[f]=n; end; end      /* what stood in the files before is not of this machine */
  key=self~hash(self~identity(c) start self~stamp(start)); begun=0; was=.nil; packed=.directory~new
  r=self~sql("SELECT id,ic FROM point WHERE key=? ORDER BY ic LIMIT 1",.array~of(.array~of("CHAR",key)))
  if r~rowCount>0 & self~jumping then do; self~restore(r~rows[1]["ID"],0); begun=machine~cpu~ic; end
  else do; if start~length>4 then .S370State~load(machine,start); else machine~load(start~right(4,0)); begun=machine~cpu~ic; self~learn("LIMIT"); end
/* ---- what a person does ---- */
::method say; expose machine; use arg text,unit=(self~console); self~input("say" unit text); machine~connection(unit)~say(text); return self
::method deck; expose machine; use arg unit,cards; s=.mutablebuffer~new; do x over cards; s~append(x~length||":"||x); end; self~input("deck" unit s~string); machine~channels~device(unit)~deck(cards); return self
::method switchOn; expose machine; use arg unit; self~input("on" unit); machine~connection(unit)~switchOn; return self
::method type; expose machine; use arg unit,text,row="",column=""; self~input("type" unit row column text); p=machine~channels~device(unit)~panel; if row="" then p~typeHere(text); else p~type(row,column,text); return self
::method press; expose machine; use arg unit,name; self~input("press" unit name); machine~channels~device(unit)~press(name); return self
::method input private                                     /* from here the way is another one. Its first state is stored when it is run */
  expose machine key begun
  use arg what
  key=self~hash(key machine~cpu~ic what); begun=machine~cpu~ic
::method console private; expose machine; do n over machine~channels~numbers; if machine~channels~device(n)~connection~isA(.S370OperatorConnection) then return n; end; raise syntax 40.900 array("this machine has no console")
/* ---- going on ---- */
::method run
  expose machine db key point why jumped stepped begun since clean
  use arg count
  ic=machine~cpu~ic; goal=begun+((ic+count-begun)+self~STEP-1)%self~STEP*self~STEP
  if self~jumping then do
    r=self~sql("SELECT id,ic,why FROM point WHERE key=? AND ic>? AND ic<=? ORDER BY ic DESC LIMIT 1",.array~of(.array~of("CHAR",key),.array~of("INTEGER",ic),.array~of("INTEGER",goal)))
    if r~rowCount=0 then r=self~sql("SELECT id,ic,why FROM point WHERE key=? AND ic=? AND why<>'LIMIT' LIMIT 1",.array~of(.array~of("CHAR",key),.array~of("INTEGER",ic)))
    if r~rowCount>0 then do; x=r~rows[1]; if clean then self~restore(x["ID"],point); else self~restore(x["ID"],0); clean=.true; why=x["WHY"]; jumped=jumped+x["IC"]-ic; since=0; if why\="LIMIT" then return why; end
  end
  do while machine~cpu~ic<goal
    i=machine~cpu~ic; why=machine~run(min(self~STEP,goal-i)); stepped=stepped+machine~cpu~ic-i; clean=.false; since=since+1
    if why\="LIMIT" then do; self~learn(why); return why; end
    if since>=self~every then self~learn(why)
  end
  if since>0 then self~learn("LIMIT"); return "LIMIT"
/* ---- learning: what is different from the point before goes to the database ---- */
::method learn private
  expose machine db key point out was packed since clean
  use arg why
  since=0; if \self~learning then return; self~files; cpu=machine~cpu
  r=self~sql("SELECT id FROM point WHERE key=? AND ic=?",.array~of(.array~of("CHAR",key),.array~of("INTEGER",cpu~ic))); if r~rowCount>0 then do; self~discard(r~rows[1]["ID"]); return; end
  self~sql("BEGIN"); self~sql("INSERT INTO point(parent,key,ic,why) VALUES(?,?,?,?)",.array~of(.array~of("INTEGER",point),.array~of("CHAR",key),.array~of("INTEGER",cpu~ic),.array~of("CHAR",why)))
  id=self~sql("SELECT last_insert_rowid() AS id")~rows[1]["ID"]
  self~compare(id)
  self~part(id,"cpu",.S370State~pack(cpu~state)); self~part(id,"channels",.S370State~pack(machine~channels~state))
  do n over machine~channels~numbers
    d=machine~channels~device(n); s=.S370State~pack(d~state); if packed["d"n]\==s then do; self~part(id,"device."n,s); packed["d"n]=s; end
    if d~isA(.S370Disk) then do; v=d~volume; if point=0 then t=v~changed~allIndexes; else t=v~touched~allIndexes; do x over t; self~part(id,"track."n"."||x,.S370State~packTrack(v~changed[x])); end; v~touched~empty; end
  end
  i=0; do o over machine~connections; i=i+1; s=o~keep; if packed["c"i]\==s then do; self~part(id,"connection."i,s); packed["c"i]=s; end; end
  i=0; do x over out; i=i+1; self~sql("INSERT INTO said VALUES(?,?,?,?)",.array~of(.array~of("INTEGER",id),.array~of("INTEGER",i),.array~of("CHAR",x[1]),.array~of("BLOB",x[2]))); end; out~empty
  self~sql("COMMIT"); point=id; clean=.true
/* the storage as it was at the point before, in blocks of 2 KB. They are compared in place, and only a changed one is copied: a copy of all 16 MB at every
   point stays about until the interpreter collects, and the processor leaves little garbage now. */
::method compare private
  expose machine was
  use arg id=""; mem=machine~cpu~memory; if was==.nil then do; zero=copies("00"x,2048); was=.array~new(8192); do i=1 to 8192; was[i]=zero; end; end
  a=1; do i=1 to 8192; if \mem~match(a,was[i]) then do; was[i]=mem~substr(a,2048); if id\=="" then self~part(id,"mem."||(i-1),was[i]); end; a=a+2048; end
::method part private; use arg id,name,data; self~sql("INSERT INTO part VALUES(?,?,?)",.array~of(.array~of("INTEGER",id),.array~of("CHAR",name),.array~of("BLOB",data)))
::method discard private; expose point out machine was packed clean; use arg id; clean=.true; point=id; out~empty; self~compare; do n over machine~channels~numbers; d=machine~channels~device(n); if d~isA(.S370Disk) then d~volume~touched~empty; end
/* ---- the jump: from a point on the same way only what changed since; from 0 everything ---- */
::method restore private
  expose machine point was packed
  use arg id,from
  up="WITH RECURSIVE up(id,parent,depth) AS (SELECT id,parent,0 FROM point WHERE id="id" UNION ALL SELECT p.id,p.parent,depth+1 FROM point p JOIN up ON p.id=up.parent WHERE p.id<>"from") "
  cpu=machine~cpu; if from=0 then do; cpu~reset; cpu~load(0,copies("00"x,16777216)); end
  r=self~sql(up||"SELECT part.name AS name, part.data AS data, MIN(up.depth) AS depth FROM up JOIN part ON part.point=up.id GROUP BY part.name")
  rows=r~rows; if from\=0 then do; r=self~sql(up~changestr("<>"from")","<>0)")||"SELECT part.name AS name, part.data AS data, MIN(up.depth) AS depth FROM up JOIN part ON part.point=up.id WHERE part.name GLOB '[dc][eo]*' GROUP BY part.name")
    do x over r~rows; rows~append(x); end; end                                                       /* an input may have changed a device that later was as before */
  do x over rows; s=x["DATA"]; parse value x["NAME"] with kind "." a "." t
    select case kind
      when "mem" then cpu~load(a*2048,s)
      when "cpu" then image=.S370State~unpack(s)
      when "channels" then machine~channels~restore(.S370State~unpack(s))
      when "device" then do; machine~channels~device(a)~restore(.S370State~unpack(s)); packed["d"a]=s; end
      when "track" then machine~channels~device(a)~volume~changed[t]=.S370State~unpackTrack(s)
      when "connection" then do; machine~connections[a]~resume(s); packed["c"a]=s; end
    end
  end
  do n over machine~channels~numbers; d=machine~channels~device(n); d~settled; if d~isA(.S370Disk) then d~volume~touched~empty; end
  cpu~restore(image); self~compare; point=id
  r=self~sql(up||"SELECT said.whom AS whom, said.data AS data FROM up JOIN said ON said.point=up.id ORDER BY up.depth DESC, said.seq"); do x over r~rows; self~again(x["WHOM"],x["DATA"]); end
/* ---- what the machine said ---- */
::method line; expose out; use arg s; out~append(.array~of("line",s)); if self~listener\==.nil then self~listener~line(s)
::method files private                                     /* what the printers and punches have written since */
  expose machine out sizes
  i=0; do o over machine~connections; i=i+1; f=self~written(o); if f="" then iterate
    s=.stream~new(f); n=s~query("size"); if n="" then n=0; k=sizes[f]; if k==.nil then k=0
    if n>k then do; s~open("read binary"); out~append(.array~of("file."i,s~charin(k+1,n-k))); s~close; end; sizes[f]=n; end
::method written private; use arg o; if o~isA(.S370SpoolConnection) | o~isA(.S370OperatorConnection) then return o~rest; return ""
::method again private
  expose machine sizes
  use arg whom,data
  if whom="line" then do; if self~listener\==.nil then self~listener~line(data); return; end
  parse var whom "." i; f=self~written(machine~connections[i]); s=.stream~new(f); s~open("write append"); s~charout(data); s~close; sizes[f]=s~query("size")
/* ---- the key ---- */
::method identity private
  use arg c
  t=.S370Cpu~behaviour; do k over c~processor~allIndexes~sort; if k\="paths" then t=t k"="c~processor[k]; end; t=t "absent" c~absent
  do n over c~entries~allIndexes~sort; e=c~entries[n]; t=t";" n; do k over e~allIndexes~sort; v=e[k]
    select case k; when "connect" then v=v~makearray(":")[1]; when "replies" then v=self~stamp(c~path(v),1); when "changes" then v=self~stamp(c~path(v),1); when "volume" then v=v self~stamp(c~path(v,"dasd")); otherwise nop; end; t=t k"="v; end; end
  return t
::method stamp private                                     /* a file by its contents, or, when it is large, by size and date */
  use arg f,whole=0
  if f~length<5 then return ""; s=.stream~new(f); n=s~query("size"); if n="" then return "none"; if \whole then return n s~query("timestamp"); s~open("read binary"); x=s~charin(1,n); s~close; return x
::method hash private; use arg s; return .SHA256~new(s)~digest
::method sql private
  expose db
  use arg s,binds=.nil
  if binds==.nil then r=db~execute(s); else r=db~executeBound(s,binds)
  if r~status\=="SUCCESS" then raise syntax 40.900 array("the timeline cannot be kept:" r~message s~left(80)); return r
::method close; expose db machine; machine~close; db~close
::requires "S370State.cls"
::requires "S370Configuration.cls"
::requires "RexxSqlBackend.cls"
::requires "crypto.cls"
