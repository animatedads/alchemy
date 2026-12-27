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
::method headOf private
  use strict arg language, name
  do l over .IbmLanguages~languages; if l[1] == language then return "/*" l[2] name "*/"; end
::method translate                         /* -> the source; a refusal says the member and its line */
  expose programs files screens source parts
  whole = .array~new
  do p over programs; self~take(whole, p~name, p~language, p~lines); end
  do f over files; self~take(whole, f[1], "dds", f[2]~dds); end
  do f over screens; self~take(whole, f[1], "dspf", f[2]~dds); end
  signal on syntax name refused
  source = .IbmLanguages~translate(whole, programs[1]~language)
  if source~isA(.String) then source = source~makeArray
  signal off syntax
  return source
refused:
  c = condition("O"); m = as400Caught(c)
  if m~id \== "ALC0001" then raise syntax 93.900 array(m)
  raise syntax 93.900 array(as400Refusal(c~additional[1], self~whereIs(c~additional[1]~line)))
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
::method init
  expose job unit program machine status escape output results prints screens steps before arguments
  use strict arg job, program, arguments
  status = "NEW"; escape = .nil; output = .array~new; results = .array~new; steps = 0; before = .directory~new
  unit = .As400CallUnit~new(job, program); machine = unit~build; screens = unit~screens
  prints = .false
  do p over unit~programs; do l over p~lines; if l~upper~substr(6, 1) == "F" & l~upper~pos("PRINTER") > 0 then prints = .true; end; end
  do p over unit~programs; p~require(job, "*OBJOPR *EXECUTE"); end
  self~seed; self~pass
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
    f~require(job, "*OBJOPR *READ")
    n = 0; b = .array~new
    do r over f~rows; n += 1; h = f~encode(r); cpu~set("DB"id"."n, h); b~append(.array~of(h, r)); end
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
  if machine~status == "REFUSED" then ignore = machine~back    /* the refused step changed nothing: it is taken again */
  how = machine~run(self~LIMIT); steps = machine~steps
  if how == "REFUSED" & job~workstation \== .nil then if job~workstation~waiting \== .nil then do; status = "WAITING"; return self; end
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
/* What a program wrote stays, also when it ended with an error: there is no commitment control yet.  All files of one
 * library are changed together. */
::method keep private
  expose job machine before
  cpu = machine~cpu; files = cpu~at("FILES"); if files == .nil then files = ""
  work = .identityTable~new; there = .set~new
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
    f = b[1]; old = .array~new; needs = "*OBJOPR"; values = .directory~new
    do x over b[2]; old~append(x[2]); values[x[1]] = x[2]; end
    n = cpu~at("DB"id); if n == .nil then n = 0
    new = .array~new
    do r = 1 to n
      h = cpu~at("DB"id"."r); if h == .nil then iterate
      if h~left(1) == "-" then do; needs = needs "*DLT"; iterate; end
      if r > old~items then needs = needs "*ADD"; else if h \== b[2][r][1] then needs = needs "*UPD"
      v = values[h]; if v == .nil then v = f~decode(h)      /* what was not touched keeps its value exactly */
      new~append(v)
    end
    s = f~statements(old, new); if s~items = 0 then iterate
    f~require(job, needs)
    if work[f~library] == .nil then work[f~library] = .array~new
    work[f~library]~appendAll(s); f~touched
  end
  do id over before~allIndexes                              /* DLTF in the program */
    if there~hasIndex(id) then iterate
    f = before[id][1]; f~require(job, "*OBJEXIST"); f~library~remove(f)
  end
  do lib over work~allIndexes; lib~database~commit(work[lib]); end

/* an argument of CALL: characters, or a number */
::class As400Argument public inherit As400Module
::attribute text get
::attribute isText get
::method init
  expose text isText
  use strict arg text, isText = .true
