/* As400Emulator.cls - a program object goes to the CPU emulator, with its files, and comes back.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The CPU is oorexx_asm_machine (Machine Interface, CL, RPG III, RPG IV), used as it is.  It has no libraries: it takes
 * one source with every program and file in it, and keeps records as named state (FILES, DBn, DBn.r).  So this class
 *   finds what a program mentions by the job's library list and puts it into one source,
 *   lays the rows of the database into that state before the first instruction,
 *   and takes what is different back into the database when the run is over. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Database.cls"
::requires "AsmMachines.cls"
::options digits 40

/* everything one call needs, found by the library list */
::class As400CallUnit public inherit As400Module
::attribute program get
::attribute programs get
::attribute files get                      /* .Array of .Array(the program's name for it, the physical file) */
::attribute screens get                    /* the same, of display files */
::attribute source get                     /* of the Machine Interface */
::method init
  expose program programs files screens source parts job
  use strict arg job, program
  programs = .array~new; files = .array~new; screens = .array~new; parts = .array~new; source = .nil
  known = .directory~new; todo = .queue~of(program); known["*PGM" program~name] = 1
  do while \todo~isEmpty
    p = todo~pull; programs~append(p)
    do w over p~mentions~allItems~sort
      if known["*PGM" w] == .nil then do
        q = job~search(w, "*PGM")
        if q~isA(.As400Program) then do; known["*PGM" w] = 1; todo~queue(q); end
      end
      if known["*FILE" w] == .nil then do
        q = job~fileFor(w)
        if q~isA(.As400PhysicalFile) then do; known["*FILE" w] = 1; files~append(.array~of(w, q)); end
        if q~isA(.As400DisplayFile) then do; known["*FILE" w] = 1; screens~append(.array~of(w, q)); end
      end
    end
  end
::method fileUnder                         /* the file that a program's name leads to, or .nil */
  expose files screens
  use strict arg name
  do l over .array~of(files, screens); do f over l; if f[1] == name then return f[2]; end; end
  return .nil
::method levelsOf                          /* for DSPPGMREF and the check: the program's files, their name and format identifiers now */
  use strict arg program
  out = .directory~new; d = as400FilesOf(program)
  do n over d~allIndexes; f = self~fileUnder(n); if f \== .nil then out[n] = f~levels; end
  return out
::method checkLevels                       /* each program was compiled for certain formats; CPF4131 when a file has another one now */
  expose programs job
  do p over programs
    if p~levels == "" then iterate
    now = self~levelsOf(p)
    do e over p~levels~makeArray("0A"x)
      parse var e name was; is = now[name]; if is == .nil | was == is then iterate
      f = self~fileUnder(name); if \f~levelCheck | \job~checksLevel(name) then iterate
      call as400Escape "CPF4131", "Level check on file" f~qualified":" p~qualified "was compiled for" was", and the file has" is". Compile the program again."
    end
  end
::method checkPaths                        /* two ways to one table: each has its own copy while the program runs, so only for reading */
  expose programs files
  seen = .identityTable~new
  do f over files
    used = .false; writes = .false
    do p over programs; t = as400FilesOf(p)[f[1]]; if t \== .nil then do; used = .true; if t \== "I" then writes = .true; end; end
    if \used then iterate
    base = f[2]~physical; x = seen[base]
    if x \== .nil then if writes | x[2] then call as400Escape "ALC0012", "The program uses" x[1] "and" f[2]~qualified", which have the same records, and writes to one of them; that is not modelled."
    seen[base] = .array~of(f[2]~qualified, writes)
  end
::method headOf private
  use strict arg language, name
  do l over .IbmLanguages~languages; if l[1] == language then return "/*" l[2] name "*/"; end
::method translate                         /* -> the source; a refusal says the member and its line */
  expose programs files screens source parts
  whole = .array~new; host = self~forHost
  do p over programs; self~take(whole, p~name, p~language, p~lines); if host & p~language == "ibm-cl" then do; whole~append("/* HOSTCMD */"); host = .false; end; end
  do f over files; self~take(whole, f[1], "dds", f[2]~source); end
  do f over screens; self~take(whole, f[1], "dspf", f[2]~source); end
  signal on syntax name refused
  source = .IbmLanguages~translate(whole, programs[1]~language)
  if source~isA(.String) then source = source~makeArray
  signal off syntax
  return source
refused:
  c = condition("O"); m = as400Caught(c)
  if m~id \== "ALC0001" then raise syntax 93.900 array(m)
  raise syntax 93.900 array(as400Refusal(c~additional[1], self~whereIs(c~additional[1]~line)))
/* May CL hand on commands that the emulator does not know?  Only when each of them is a command of this platform: a wrong name is still
   refused when the program is made */
::method forHost private
  expose programs job
  found = .false
  do p over programs
    if p~language \== "ibm-cl" then iterate
    do w over as400ClVerbs(p~lines)
      if .ClTranslator~commandList~upper~translate(" ", ",.")~wordPos(w) > 0 then iterate
      if job~system~qsys~find(w, "*CMD") == .nil then return .false; found = .true
    end
  end
  return found
::method take private
  expose parts
  use strict arg whole, name, language, lines
  whole~append(self~headOf(language, name))
  parts~append(.array~of(name, whole~items, lines~items))
  whole~appendAll(lines)
::method whereIs                           /* a line of the whole -> "MEMBER 12" */
  expose parts
  use strict arg n
  if \n~datatype("W") then return ""
  found = ""; do p over parts; if n > p[2] then found = p[1] n - p[2]; end
  return found
::method origin                            /* a line of the translation -> the same: its comment has the line it came from */
  expose source
  use strict arg n
  if source == .nil | \n~datatype("W") then return ""
  do i = min(n, source~items) to 1 by -1
    l = source[i]; if l~pos("QPRCRTPG:") > 0 then return ""
    k = l~lastPos("/*"); if k = 0 then iterate
    w = l~substr(k + 2)~strip~word(1); if w~datatype("W") then return self~whereIs(w)
  end
  return ""
::method build                             /* -> the emulator's machine, before its first instruction */
  signal on syntax name refused
  s = self~translate
  return .AsmMachines~build("ibm-mi", s)
refused:
  c = condition("O"); m = as400Caught(c)
  if m~id == "ALC0001" then if c~additional[1]~hasMethod("HINT") then m = as400Refusal(c~additional[1], self~origin(c~additional[1]~line))
  raise syntax 93.900 array(m)

/* the commands of a CL source: the first word of each statement, and what stands in THEN(), CMD() and EXEC() */
::routine as400ClVerbs public
  use strict arg lines
  text = ""; do l over lines; do while l~pos("/*") > 0; e = l~pos("*/", l~pos("/*")); if e = 0 then e = l~length; l = l~left(l~pos("/*") - 1) l~substr(e + 2); end
    l = l~strip("T"); if l~right(1) == "+" | l~right(1) == "-" then text = text || l~left(l~length - 1)" "; else text = text || l || "0A"x; end
  plain = ""; quote = .false; do c over text~makeArray(""); if c == "'" then quote = \quote; else if quote then c = "."; if c == "'" then c = "."; plain = plain || c; end      /* what is quoted holds no command */
  out = .set~new
  do l over plain~upper~makeArray("0A"x)
    l = l~strip; if l == "" then iterate; if l~word(1)~right(1) == ":" then l = l~subWord(2)
    todo = .queue~of(l)
    do while \todo~isEmpty
      s = todo~pull~strip; w = s~word(1); if w~pos("(") > 0 then w = w~left(w~pos("(") - 1); if w~datatype("A") then out~put(w)
      do k over .array~of("THEN(", "CMD(", "EXEC("); at = s~pos(k); if at > 0 then todo~queue(s~substr(at + k~length)); end
    end
  end
  return out
/* the files that an RPG program describes externally: name -> I, O, U, or C for a screen.  A name alone in another source opens nothing */
::routine as400FilesOf public
  use strict arg program
  out = .directory~new; four = program~language == "ibm-rpgle"
  if \four & program~language \== "ibm-rpg" then return out
  do l over program~lines
    l = l~upper; if l~substr(6, 1) \== "F" | l~substr(7, 1) == "*" then iterate
    if four then do; n = l~substr(7, 10)~strip; t = l~substr(17, 1); add = l~substr(20, 1); e = l~substr(22, 1); end
    else do; n = l~substr(7, 8)~strip; t = l~substr(15, 1); add = l~substr(66, 1); e = l~substr(19, 1); end
    if n == "" | e \== "E" then iterate
    if add == "A" & t == "I" then t = "U"
    out[n] = t
  end
  return out
/* one run of a program */
::class As400Run public inherit As400Module
::constant LIMIT 5000000                   /* instructions; then the platform ends it */
::attribute status get                     /* WAITING at a screen, or ENDED */
::attribute program get
::attribute escape get                     /* the message that ended it, or .nil */
::attribute output get                     /* .Array of lines */
::attribute results get                    /* the parameters afterwards, name = value */
::attribute prints get                     /* a printer file is in it */
::attribute screens get
::attribute steps get
::attribute machine get
::method init
  expose job unit program machine status escape output results prints screens steps before arguments
  use strict arg job, program, arguments
  status = "NEW"; escape = .nil; output = .array~new; results = .array~new; steps = 0; before = .directory~new
  unit = .As400CallUnit~new(job, program); unit~checkLevels; unit~checkPaths; self~open; machine = unit~build; screens = unit~screens
  prints = .false
  do p over unit~programs; do l over p~lines; if l~upper~substr(6, 1) == "F" & l~upper~pos("PRINTER") > 0 then prints = .true; end; end
  do p over unit~programs; p~require(job, "*OBJOPR *EXECUTE"); end
  self~seed; self~pass
/* What a run holds.  At its start: the program and the files that it opens.  Whenever it waits: exactly what is open then, by the control blocks
   of the emulator, also in the programs that it called.  Input is *SHRRD, others *SHRUPD, a logical file and the physical one under it.
   A program that is only mentioned holds nothing. */
::method open private
  expose job unit program
  d = as400FilesOf(program); list = .array~new; do n over d~allIndexes~sort; list~append(.array~of(program, n)); end
  self~hold(list)
::method hold private
  expose job unit program
  use strict arg list
  locks = job~system~locks; locks~leave(job, .true); locks~take(job, program, "*SHRRD", program~name); seen = .set~of(program~name)
  do x over list
    p = x[1]; f = unit~fileUnder(x[2]); if f == .nil then iterate
    if \seen~hasIndex(p~name) then do; seen~put(p~name); locks~take(job, p, "*SHRRD", p~name); end
    s = "*SHRUPD"; if as400FilesOf(p)[x[2]] == "I" | f~isA(.As400DisplayFile) then s = "*SHRRD"
    locks~take(job, f, s, p~name); if f~isA(.As400LogicalFile) then locks~take(job, f~physical, s, p~name)
  end
/* The control block of a file in a program, 64 bytes: its name, at 26 F1 when it is open, at 27 the locked record, at 37 E4 for update.
   -> .Array of .Array(program, file's name, block), those that are open in the programs that run.
   A display file has no such mark there: it counts as open while its program runs */
::method opened private
  expose machine unit
  cpu = machine~cpu; out = .array~new; bases = .array~of(cpu~at("PGM"))
  if cpu~at("CALLS") \== .nil then do c over cpu~at("CALLS")~makeArray(" "); b = c~makeArray(",")[3]; if b \== .nil then if \bases~hasItem(b) then bases~append(b); end
  do base over bases
    names = .array~new; do o over cpu~objects(base); if o~name~left(3) == ".F." & o~length = 64 then names~append(o); end
    p = .nil; do q over unit~programs; if p \== .nil then leave; d = as400FilesOf(q); if d~items < names~items then iterate; same = .true; do o over names; same = same & d~hasIndex(o~name~substr(4)); end; if same & names~items > 0 then p = q; end
    if p == .nil then iterate
    do o over names; b = cpu~memory~peek(o~place, 64); if b~substr(26, 1) == "F1"x | as400FilesOf(p)[o~name~substr(4)] == "C" then out~append(.array~of(p, o~name~substr(4), b)); end
  end
  return out
::method holdOpened                        /* when it waits; what another job has in the way is refused as at the start */
  list = .array~new; do x over self~opened; list~append(.array~of(x[1], x[2])); end; self~hold(list)
/* the records that it has for update now: .Array of .Array(physical file, its values, its number, the program) */
::method hasRecords
  expose unit before
  out = .array~new; numbers = .directory~new; do id over before~allIndexes; numbers[before[id][1]~qualified] = id; end
  do x over self~opened
    b = x[3]; n = b~substr(27, 4)~c2d; if b~substr(37, 1) \== "E4"x | n = 0 then iterate
    f = unit~fileUnder(x[2]); if f == .nil then iterate; if numbers[f~qualified] == .nil then iterate
    e = before[numbers[f~qualified]][2]; if e == .nil then iterate; if e[n] == .nil then iterate                          /* one that it wrote itself: nobody else knows it */
    out~append(.array~of(f~physical, e[n][2], e[n][3], x[1]~name))
  end
  return out
::method refuse                            /* it may not go on; what it wrote before stays */
  expose status escape
  use strict arg message
  status = "ENDED"; escape = message; self~keep
/* the rows of the database into the emulator's records */
::method seed private
  expose job unit machine before
  cpu = machine~cpu
  files = cpu~at("FILES"); if files == .nil then files = ""
  out = ""
  do w over files~makeArray(" ")
    if w == "" then iterate
    parse var w "/" name ":" length ":" id ":" rest
    f = .nil; do x over unit~files; if x[1] == name then f = x[2]; end
    f~require(job, "*OBJOPR *READ"); if f~physical \== f then f~physical~require(job, "*READ")
    n = 0; b = f~entries
    do e over b; n += 1; h = f~encode(e[1]); cpu~set("DB"id"."n, h); e~append(h); end
    cpu~set("DB"id, n)
    before[id] = .array~of(f, b)
    out = out self~shelf(f)"/"name":"length":"id":"rest
  end
  known = 0; if cpu~at("DBS") \== .nil then known = cpu~at("DBS")
  do lib over job~libraryList               /* the others only by name, for CHKOBJ and DLTF */
    do f over lib~objects("*FILE")
      if \f~isA(.As400PhysicalFile) then iterate
      if (out" ")~pos("/"f~name":") > 0 then iterate
      out = out self~shelf(f)"/"f~name":"f~definition~length":"known":-:N"; before[known] = .array~of(f, .nil); known += 1
    end
  end
  if out \== "" then do; cpu~set("FILES", out~strip); cpu~set("DBS", known); end
  cpu~set("DATE", job~date)
::method shelf private                     /* the emulator has two libraries */
  expose job
  use strict arg f
  if f~library == job~temporary then return "QTEMP"
  return "QGPL"
/* the arguments of CALL into the program's parameters */
::method pass private
  expose machine arguments parameters
  cpu = machine~cpu; places = .directory~new; count = 0
  do o over cpu~objects
    if o~kind \= 1 | o~based \= 1 then iterate
    b = cpu~object(o~base); if b~based \= 0 | b~place < .MiJob~pointers then iterate
    k = (b~place - .MiJob~pointers) % 16 + 1
    if places[k] == .nil then places[k] = o
    count = max(count, k)
  end
  parameters = places
  if arguments~items \= count then call as400Escape "MCH0802", "The call has" arguments~items "parameters, and the program takes" count"."
  do k = 1 to count
    o = places[k]; v = arguments[k]
    if o~type = 4 then cpu~setRegister(o~name, "X'"toEbcdic(v~text~left(o~length))~c2x"'")
    else do
      if \v~text~datatype("N") then call as400Escape "MCH1202", "Parameter" k "is '"v~text"', and the program takes a number there."
      cpu~setRegister(o~name, v~text)
    end
  end
/* until the end, or until it waits for a person */
::method go
  expose job machine status escape output results steps unit
  if job~workstation \== .nil then machine~environment~workstation = job~workstation
  machine~environment~commander = .As400Commander~new(job, self)
  if job~graphics \== .nil then machine~environment~graphics = job~graphics
  if machine~status == "REFUSED" then ignore = machine~back    /* the refused step changed nothing: it is taken again */
  how = machine~run(self~LIMIT); steps = machine~steps
  if how == "REFUSED" & job~workstation \== .nil then if job~workstation~waiting \== .nil then do; status = "WAITING"; return self; end
  if how == "REFUSED" & job~graphics \== .nil then if job~graphics~waiting then do; status = "WAITING"; return self; end      /* ASREAD */
  status = "ENDED"
  select
    when how == "REFUSED" then escape = self~escapeOf(machine~fault)
    when how == "STEP_LIMIT" then escape = .As400Message~new("*ESCAPE", "ALC0003", "The program was ended after" steps "instructions.")
    otherwise results = machine~cpu~results
  end
  output = machine~environment~output~changeStr("0D"x, "")~makeArray("0A"x)
  self~keep
  return self
::method dump                              /* the variables where it stopped, for a person */
  expose machine program
  out = .array~of("Program" program~name "after" machine~steps "instructions"); out~appendAll(machine~cpu~people)
  return out
::method escapeOf private
  expose unit
  use strict arg f
  if f~code == "MESSAGE" then do
    parse value f~message with "escape message " id ": " t
    if id \== "" then do; id = id~word(1); if t~word(1) == id then t = t~subWord(2); return .As400Message~new("*ESCAPE", id, t); end
  end
  m = as400Refusal(f, unit~origin(f~line))
  p = f~hint~pos("The machine sends MCH")
  if p > 0 then return .As400Message~new("*ESCAPE", f~hint~substr(p + 18, 7), m~text)
  return m
/* What a program wrote goes to the database, also when it ended with an error; with commitment control ROLLBACK can take it
 * back.  All files of one library are changed together. */
::method keep private
  expose job machine before
  cpu = machine~cpu; files = cpu~at("FILES"); if files == .nil then files = ""
  work = .identityTable~new; there = .set~new; touched = .array~new; gone = .identityTable~new
  do w over files~makeArray(" ")
    if w == "" then iterate
    parse var w shelf "/" name ":" length ":" id ":" .
    there~put(id); b = before[id]
    if b == .nil then do                                    /* the program made it with CRTPF */
      lib = job~currentLibrary; if shelf == "QTEMP" then lib = job~temporary
      f = .As400PhysicalFile~fromLength(name, length); f~owner = job~user~ownerOfNew
      lib~add(f); f~createTable; b = .array~of(f, .array~new)
    end
    if b[2] == .nil then iterate
    f = b[1]; entries = b[2]; needs = ""; changes = .array~new; added = .array~new
    n = cpu~at("DB"id); if n == .nil then n = 0
    do r = 1 to n
      h = cpu~at("DB"id"."r); if h == .nil then iterate
      if r <= entries~items then do
        if h == entries[r][4] then iterate                  /* what was not touched keeps its value exactly */
        if h~left(1) == "-" then do; needs = needs "*DLT"; changes[r] = "D"; end
        else do; needs = needs "*UPD"; changes[r] = f~decode(h); end
      end
      else if h~left(1) \== "-" then do; needs = needs "*ADD"; added~append(f~decode(h)); end
    end
    if needs == "" then iterate
    f~require(job, "*OBJOPR" needs); p = f~physical; if p \== f then p~require(job, needs)
    job~system~locks~need(job, p, "*SHRUPD")
    do r over changes~allIndexes; job~system~locks~touches(job, p, entries[r][2]); end
    s = f~apply(entries, changes, added)
    if work[p~library] == .nil then work[p~library] = .array~new
    work[p~library]~appendAll(s); touched~append(p); if gone[p] == .nil then gone[p] = .array~new
    do r over changes~allIndexes; if changes[r]~isA(.String) then gone[p]~append(entries[r][2]); end
  end
  do id over before~allIndexes                              /* DLTF in the program */
    if there~hasIndex(id) then iterate
    f = before[id][1]; f~require(job, "*OBJEXIST"); job~system~locks~need(job, f, "*EXCL"); f~library~remove(f)
  end
  if touched~items = 0 then return
  journals = job~system~journals; token = journals~begin(job, touched, self~program~name); if token \== .nil then token["GONE"] = gone
  signal on syntax name undone; do lib over work~allIndexes; lib~database~commit(work[lib]); end; do p over touched; p~touched; end; signal off syntax
  journals~finish(token); return
undone:
  c = condition("O"); journals~abandon(token); raise syntax 93.900 array(as400Caught(c))
/* In the middle of a run, for a command that is about records */
::method flush
  self~keep; self~refresh(.false)
/* The records of the database into the emulator again.  A record keeps its number, as an open file has to find it: it stays where its bytes
   stand; taking: after a rollback they are looked for as they were before.  What is gone is a deleted record, what is new comes behind */
::method refresh
  expose job machine before
  use strict arg taking
  cpu = machine~cpu
  do id over before~allIndexes
    f = before[id][1]; b = before[id][2]; if b == .nil then iterate
    free = .directory~new; order = .array~new
    do e over f~entries; h = f~encode(e[1]); e~append(h); if free[h] == .nil then free[h] = .array~new; free[h]~append(e); order~append(e); end
    n = cpu~at("DB"id); if n == .nil then n = 0; new = .array~new
    do r = 1 to n
      now = cpu~at("DB"id"."r); if now == .nil then now = "-"; tries = .array~of(now); if taking then if r <= b~items then tries~insert(b[r][4]~strip("L", "-"), .nil)
      e = .nil; do h over tries; if h == "" then iterate; if e == .nil then if free[h] \== .nil then if free[h]~items > 0 then do; e = free[h][1]; free[h]~delete(1); order~removeItem(e); end; end
      if e == .nil then do; h = "-"now~strip("L", "-"); e = .array~of(.nil, .nil, 0, h); end
      cpu~set("DB"id"."r, e[4]); new[r] = e
    end
    do e over order; n += 1; cpu~set("DB"id"."n, e[4]); new[n] = e; end
    cpu~set("DB"id, n); before[id] = .array~of(f, new)
  end

/* a command that a program gives: QCMDEXC, and in CL what the emulator does not know */
::class As400Commander public inherit As400Module
/* these see or change the records of files: the program's own changes go to the database before, and it gets the records as they are after */
::constant RECORDS "COMMIT ROLLBACK ENDCMTCTL RUNSQL RUNSQLSTM CPYF CLRPFM DSPPFM"
::method init
  expose job run
  use strict arg job, run = .nil
::method command                           /* -> .Directory ID TEXT DATA VALUES */
  expose job run
  use strict arg text
  a = .directory~new; signal on syntax name refused; v = text~strip~word(1)~upper; v = v~substr(v~pos("/") + 1); mine = self~RECORDS~wordPos(v) > 0 & run \== .nil
  if mine then run~flush
  a["VALUES"] = job~fromProgram(text); if mine then run~refresh(wordPos(v, "ROLLBACK ENDCMTCTL") > 0); return a
refused:
  m = as400Caught(condition("O")); id = m~id; t = m~text
  if id~length \= 7 | \id~right(4)~datatype("X") then do; t = m~string; id = "CPF0001"; end         /* our own ALC identifiers have this form; what has none is CPF0001 */
  a["ID"] = id; a["TEXT"] = t; a["DATA"] = m~data; return a

/* an argument of CALL: characters, or a number */
::class As400Argument public inherit As400Module
::attribute text get
::attribute isText get
::method init
  expose text isText
  use strict arg text, isText = .true
