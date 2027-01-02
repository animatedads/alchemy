/* As400Emulator.cls - a program object goes to the CPU emulator, with its files, and comes back.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The CPU is oorexx_asm_machine (Machine Interface, CL, RPG III, RPG IV), used as it is.  It has no libraries: it takes
 * one source with every program and file in it, and keeps records as named state (FILES, DBn, DBn.r).  So this class
 *   finds what a program mentions by the job's library list and puts it into one source,
 *   lays the rows of the database into that state before the first instruction,
 *   and takes what is different back into the database when the run is over. */
::requires "As400Characters.cls"
::requires "As400Core.cls"
::requires "As400Locks.cls"
::requires "As400Objects.cls"
::requires "As400Logical.cls"
::requires "As400Crypto.cls"
::requires "As400Printer.cls"
::requires "As400ClText.cls"
::requires "As400Apis.cls"
::requires "As400CicsText.cls"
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
  expose program programs files screens source parts job apis
  use strict arg job, program
  programs = .array~new; files = .array~new; screens = .array~new; parts = .array~new; source = .nil
  apis = .directory~new; known = .directory~new; todo = .queue~of(program); known["*PGM" program~name] = 1
  do while \todo~isEmpty
    p = todo~pull; programs~append(p)
    do w over p~mentions~allItems~sort
      if known["*PGM" w] == .nil then do
        q = job~search(w, "*PGM")
        if q~isA(.As400Program) then if q~language \== "ibm-pli" then do; known["*PGM" w] = 1; todo~queue(q); end
      end
      if known["*FILE" w] == .nil then do
        q = job~heldFile(p, w); if q == .nil then q = job~fileFor(w)
        if q~isA(.As400PhysicalFile) then do; known["*FILE" w] = 1; files~append(.array~of(w, q)); end
        if q~isA(.As400DisplayFile) then do; known["*FILE" w] = 1; screens~append(.array~of(w, q)); end
      end
    end
  end
  /* programs of QSYS that the platform carries out: a stand-in for each, and for each number of parameters (As400Apis.cls) */
  do p over programs~section(1); do c over .As400Apis~calls(p)
    q = job~search(c[2], "*PGM"); if \q~isA(.As400SystemProgram) | c[3] < .As400Apis~least(c[2]) | c[3] > .As400Apis~limit(c[2]) then iterate; if apis[c[2] c[3]] \== .nil then iterate
    n = c[2]; do o over apis; if o~word(1) == c[2] then n = .As400Apis~alias(c[2], c[3]); end; apis[c[2] c[3]] = n; programs~append(.As400Apis~program(c[2], job~system~qsys, c[3], n)); end; end
  stands = .set~new; do p over programs~section(1); if p~cics \== "" then do n over .As400CicsCall~learn(p~cics); if stands~hasIndex(n) then iterate; stands~put(n); programs~append(.As400Apis~program(n, job~system~qsys)); end; end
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
    do base over f[2]~physicals; x = seen[base]
    if x \== .nil then if writes | x[2] then call as400Escape "ALC0012", "The program uses" x[1] "and" f[2]~qualified", which have the same records, and writes to one of them; that is not modelled."
    seen[base] = .array~of(f[2]~qualified, writes); end
  end
::method headOf private
  use strict arg language, name
  do l over .IbmLanguages~languages; if l[1] == language then return "/*" l[2] name "*/"; end
::method translate                         /* -> the source; a refusal says the member and its line */
  expose programs files screens source parts
  whole = .array~new; host = self~forHost
  do p over programs; self~take(whole, p~name, p~language, self~adapted(p)); if host & p~language == "ibm-cl" then do; whole~append("/* HOSTCMD */"); host = .false; end; end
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
  m = as400Refusal(c~additional[1], self~whereIs(c~additional[1]~line))
  if m~text~pos("has no key") > 0 then do f over files; if m~text~pos("the file" f[1] "has K") > 0 & f[2]~odd \== "" then m = .As400Message~new(m~type, m~id, m~text "Its key has" f[2]~odd", and the programs of this machine know only keys by value, up or down (DESCEND); without K they read it in the order of arrival."); end
  raise syntax 93.900 array(m)
/* A printer file with DDS: the emulator gets its records as those of a display (As400Printer.cls) */
::method adapted private
  use strict arg program
  if \self~printsTo(program) then return self~renamed(program, program~lines)
  out = .array~new; four = program~language == "ibm-rpgle"; mine = .false; lines = program~lines
  do x over as400FreeFiles(program); if x[2] \== "PRINTER" | \self~fileUnder(x[1])~isA(.As400PrinterFile) then iterate                /* DCL-F: from PRINTER to WORKSTN, without OFLIND and USAGE */
    lines = lines~section(1); do i = x[4] to x[5]
      l = lines[i]; at = l~upper~pos("PRINTER"); if at > 0 then l = l~overlay("WORKSTN", at)
      do k over .array~of("OFLIND(", "USAGE("); at = l~upper~pos(k); if at > 0 then do; e = l~pos(")", at); if e > 0 then l = l~overlay(copies(" ", e - at + 1), at); end; end; lines[i] = l; end; end
  do l over lines
    u = l~upper; if u~substr(6, 1) \== "F" | u~substr(7, 1) == "*" then do; out~append(l); iterate; end
    if four then do
      if u~substr(7, 10) \= "" then mine = u~substr(22, 1) == "E" & u~substr(36, 7) == "PRINTER"; if mine then do
        if u~substr(7, 10) \= "" then l = l~overlay("CF", 17)~overlay("WORKSTN", 36); at = l~upper~pos("OFLIND("); if at > 0 then do; e = l~pos(")", at); if e > 0 then l = l~overlay(copies(" ", e - at + 1), at); end; end
    end
    else if u~substr(19, 1) == "E" & u~substr(40, 7) == "PRINTER" then l = l~overlay("CF", 15)~overlay("  ", 33)~overlay("WORKSTN", 40)
    out~append(l)
  end
  return self~renamed(program, out)
/* a second number of parameters for the same API: that call gets the other stand-in */
::method renamed private
  expose apis job
  use strict arg program, lines
  if .As400Apis~stands(program, job~system~qsys) then return lines; new = lines
  do c over .As400Apis~calls(program); n = apis[c[2] c[3]]; if n == .nil | n == c[2] then iterate; if new == lines then new = lines~section(1); at = new[c[1]]~upper~pos(c[2]); new[c[1]] = new[c[1]]~overlay(n, at); end
  return new
::method printsTo                          /* does it use printer files with DDS? */
  use strict arg program
  d = as400FilesOf(program); do n over d~allIndexes; if self~fileUnder(n)~isA(.As400PrinterFile) then return .true; end; return .false
/* the overflow indicator of a file in a program: 01 to 99, or "" */
::method overflowOf
  use strict arg program, name
  four = program~language == "ibm-rpgle"; mine = .false; found = ""
  do l over program~lines
    u = l~upper; if u~substr(6, 1) \== "F" | u~substr(7, 1) == "*" then iterate
    if four then do; if u~substr(7, 10) \= "" then mine = u~substr(7, 10)~strip == name~upper; if mine then do; at = u~pos("OFLIND(*IN"); if at > 0 then found = u~substr(at + 10, 2); end; end
    else if u~substr(7, 8)~strip == name~upper then found = u~substr(33, 2)~strip
  end
  do x over as400FreeFiles(program); if x[1] == name~upper then do; at = x[6]~pos("OFLIND(*IN"); if at > 0 then found = x[6]~substr(at + 10, 2); end; end
  if found \== "" & \found~datatype("W") then call as400Escape "ALC0065", program~qualified": the overflow indicator" found "of" name "is for files that the program describes; a printer file with DDS takes 01 to 99."
  return found
/* May CL hand on commands that the emulator does not know?  Only when each of them is a command of this platform: a wrong name is still
   refused when the program is made */
::method forHost private
  expose programs job
  found = .false
  do p over programs
    if p~language \== "ibm-cl" then iterate; if .As400Apis~stands(p, job~system~qsys) then do; found = .true; iterate; end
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
  expose parts programs
  use strict arg n
  if \n~datatype("W") then return ""
  found = ""; do p over parts; if n > p[2] then do; k = n - p[2]; do q over programs; if q~name == p[1] & q~cicsLines \== "" then k = word(q~cicsLines k, min(k, q~cicsLines~words + 1)); end; found = p[1] k; end; end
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
  /* The same source gives the same program: it is assembled once and kept.  Assembling was nine tenths of a build, a second
     and more for a COBOL program in CICS, and every task of a transaction built its program again (REQ-00017133).
     Each run still gets a processor and a memory of its own. */
  key = s; if \key~isA(.String) then key = key~makeString("L", "0A"x)
  kept = .local~as400.assembled; if kept == .nil then do; kept = .directory~new; .local~as400.assembled = kept; .local~as400.assembledOrder = .queue~new; end
  cpu = .AsmMachines~newCpu("ibm-mi"); program = kept[key]
  if program == .nil then do
    program = .AsmMachines~newAssembler(cpu)~assemble(.IbmLanguages~translate(s, "ibm-mi"))
    kept[key] = program; order = .local~as400.assembledOrder; order~queue(key); if order~items > 24 then kept~remove(order~pull)
  end
  return .AsmMachines~machineFor(cpu, program)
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
  if program~language == "ibm-cobol" then do                                   /* SELECT ... ASSIGN TO DATABASE-NAME, and how OPEN opens it */
    t = ""; do l over program~lines; if pos(l~subchar(7), "*/") = 0 then t = t as400Bare(l~left(72)~substr(8))~translate(" ", ".,;"); end; t = t~space; names = .directory~new
    p = t~wordPos("SELECT"); do while p > 0; e = t~wordPos("ASSIGN", p); if e = 0 then leave; a = t~word(e + 1); if a == "TO" then a = t~word(e + 2); parse var a dev "-" file; if file \== "" then do; names[t~word(p + 1)] = file; out[file] = "I"; end; p = t~wordPos("SELECT", e); end
    mode = ""; inOpen = .false; do w over t~makeArray(" "); if w == "OPEN" then do; inOpen = .true; iterate; end; if \inOpen then iterate; if wordPos(w, "INPUT OUTPUT I-O EXTEND") > 0 then do; mode = w; iterate; end
      if names[w] == .nil then do; inOpen = .false; iterate; end; f = names[w]; if mode == "I-O" then out[f] = "U"; else if mode \== "INPUT" & out[f] \== "U" then out[f] = "O"; if mode == "OUTPUT" then out[f] = "U"; end
    return out
  end
  if \four & program~language \== "ibm-rpg" then return out
  do l over program~lines
    l = l~upper; if l~substr(6, 1) \== "F" | l~substr(7, 1) == "*" then iterate
    if four then do; n = l~substr(7, 10)~strip; t = l~substr(17, 1); add = l~substr(20, 1); e = l~substr(22, 1); if l~substr(36, 7) == "PRINTER" then t = "C"; end
    else do; n = l~substr(7, 8)~strip; t = l~substr(15, 1); add = l~substr(66, 1); e = l~substr(19, 1); if l~substr(40, 7) == "PRINTER" then t = "C"; end
    if n == "" | e \== "E" then iterate
    if add == "A" & t == "I" then t = "U"
    out[n] = t
  end
  do x over as400FreeFiles(program); out[x[1]] = x[3]; end
  return out
/* DCL-F of free-form RPG IV -> .Array of .Array(name, device, I O U or C, first line, last line, the statement) */
::routine as400FreeFiles public
  use strict arg program
  out = .array~new; if program~language \== "ibm-rpgle" then return out; n = 0; from = 0
  do l over program~lines
    n += 1; l = l~upper; at = l~pos("//"); if at > 0 then l = l~left(at - 1)
    if from = 0 then do; if l~word(1) \== "DCL-F" then iterate; from = n; t = ""; end
    t = t l~strip; if l~pos(";") = 0 then iterate
    parse var t . name rest ";"; name = name~strip; words = rest~translate(" ", ":")~space
    do while words~pos(" (") > 0; words = words~changeStr(" (", "("); end; device = "DISK"; do d over .array~of("WORKSTN", "PRINTER"); if words~wordPos(d) > 0 | (" "words)~pos(" "d"(") > 0 then device = d; end
    use = ""; at = words~pos("USAGE("); if at > 0 then use = words~substr(at + 6, max(0, words~pos(")", at) - at - 6))
    kind = "I"; if use~wordPos("*UPDATE") + use~wordPos("*DELETE") > 0 | (use~wordPos("*OUTPUT") > 0 & use~wordPos("*INPUT") > 0) then kind = "U"; else if use~wordPos("*OUTPUT") > 0 then kind = "O"
    if device \== "DISK" then kind = "C"; out~append(.array~of(name, device, kind, from, n, words)); from = 0
  end
  return out
::routine as400Prints public               /* does a program have a printer file that it describes itself? */
  use strict arg program; at = 19; if program~language == "ibm-rpgle" then at = 22; if \program~language~abbrev("ibm-rpg") then return .false
  do l over program~lines; l = l~upper; if l~substr(6, 1) == "F" & l~pos("PRINTER") > 0 & l~substr(at, 1) \== "E" then return .true; end; return .false
/* what a program that is active has between two calls */
::class As400Activation public inherit As400Module
::attribute program get
::attribute layout get
::attribute pieces get                     /* .Array of .Array(offset, bytes, which of them have a value) of its static storage */
::attribute files get                      /* name in the program -> the open file */
::attribute blocks get                     /* and its control block */
::attribute state get                      /* subfiles */
::method init
  expose program layout pieces files blocks state
  use strict arg program, layout
  pieces = .array~new; files = .directory~new; blocks = .directory~new; state = .directory~new
/* one run of a program */
::class As400Run public inherit As400Module
::constant PIECE 2000                      /* instructions between two looks at the clock */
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
  do p over unit~programs; prints = prints | as400Prints(p); end
  do p over unit~programs; p~require(job, "*OBJOPR *EXECUTE"); end
  self~seed; self~pass; self~awaken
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
    locks~take(job, f, s, p~name); if f~isA(.As400LogicalFile) then do; if s == "*SHRUPD" & f~readOnly then call as400Escape "ALC0062", p~name "writes to" f~qualified", a join logical file, which is only for reading."; do g over f~physicals; locks~take(job, g, s, p~name); end; end
  end
/* The control block of a file in a program, 64 bytes: its name, at 26 F1 when it is open, at 27 the locked record, at 37 E4 for update.
   -> .Array of .Array(program, file's name, block), those that are open in the programs that run.
   A display file has no such mark there: it counts as open while its program runs */
::method opened private
  expose machine unit
  out = .array~new; do p over unit~programs; out~appendAll(self~openedBy(p)); end
  return out
::method openedBy private
  expose machine
  use strict arg p
  out = .array~new; base = self~baseOf(p); if base == .nil then return out
  cpu = machine~cpu; d = as400FilesOf(p); lives = self~running~hasItem(base) | self~wayOf(p, base) == "R"
  do o over cpu~objects(base)
    if o~name~left(3) \== ".F." | o~length \= 64 then iterate; n = o~name~substr(4); if d[n] == .nil then iterate
    b = cpu~memory~peek(o~place, 64); if b~substr(26, 1) == "F1"x | d[n] == "C" & lives then out~append(.array~of(p, n, b))
  end
  return out
/* ---- One storage for each program of a job, whoever calls it.  Every CALL from the platform is a machine of its own; so what a program has
   between two calls goes from one machine to the next: its static storage by the names of its variables, its open files with their place, its
   subfiles.  An RPG program says itself how its last call ended (.STATE): R with LR off, E with LR on or an error, N never called. ---- */
::method baseOf private                    /* where a program stands in this machine, or .nil */
  expose machine bases
  use strict arg program
  if \var("BASES") then do; bases = .directory~new; do s over machine~program~segments; if s~name~abbrev("the object table") then do; b = s~base - .MiCpu~table; bases[machine~cpu~programName(b)] = b; end; end; end
  return bases[program~name]
::method running private                   /* the bases of the programs on the invocation stack */
  expose machine
  cpu = machine~cpu; out = .array~new; if machine~status == "RETURNED" then return out
  out~append(cpu~at("PGM")); if cpu~at("CALLS") \== .nil then do c over cpu~at("CALLS")~makeArray(" "); b = c~makeArray(",")[3]; if b \== .nil then if \out~hasItem(b) then out~append(b); end
  return out
::method wayOf private                     /* R, E or N of an RPG program; "" of another */
  expose machine
  use strict arg program, base
  if program~language~left(7) \== "ibm-rpg" then return ""
  do o over machine~cpu~objects(base); if o~name == ".STATE" then return fromEbcdic(machine~cpu~memory~peek(o~place, 1)~left(1)); end
  return ""
::method awaken private                    /* the programs that are active in the job get what they had */
  expose job unit machine active
  active = .array~new; cpu = machine~cpu
  do p over unit~programs
    a = job~activation(p); if a == .nil then iterate
    base = self~baseOf(p); if base == .nil then iterate; job~forget(p)
    if self~layout(base) \== a~layout then iterate                              /* another storage: a file that it uses was made anew.  It begins anew */
    b = base + .MiAssembler~static; do x over a~pieces; cpu~memory~poke(b + x[1], x[2], x[3]); end
    do k over a~state~allIndexes; cpu~set(k, a~state[k]); end; active~append(p)
  end
::method spans private                     /* the static storage without its pointers: .Array of .Array(offset, length) */
  expose machine
  use strict arg base, used = .nil         /* used: the pages of 256 bytes that were ever written, in order, when the memory can say so */
  size = 0; do s over machine~program~segments; if s~base = base + .MiAssembler~static then size = s~size; end
  holes = .array~new; do o over machine~cpu~objects(base); if o~kind = 2 & o~based = 0 then if o~place >= base + .MiAssembler~static then holes~append((o~place - base - .MiAssembler~static)~right(9)); end
  out = .array~new; at = 0; do h over holes~sort; h = h + 0; if h > at then out~append(.array~of(at, h - at)); at = h + 16; end; if size > at then out~append(.array~of(at, size - at))
  if used == .nil then return out
  /* only the pages that were ever written: the rest is as the loader left it, and the next machine has that too.
     A segment of 5 MB with 3 pages in use took half a second to read for each program and each stand-in of a CICS command */
  lo = base + .MiAssembler~static; mine = .array~new; do p over used; if p + 256 > lo then if p < lo + size then mine~append(p - lo); end
  kept = .array~new; i = 1; n = mine~items
  do x over out
    from = x[1]; to = x[1] + x[2]
    do while i <= n; if mine[i] + 256 <= from then i = i + 1; else leave; end
    k = i; start = .nil
    do while k <= n
      if mine[k] >= to then leave
      a = max(from, mine[k]); b = min(to, mine[k] + 256)
      if start == .nil then do; start = a; stop = b; end; else if a == stop then stop = b; else do; kept~append(.array~of(start, stop - start)); start = a; stop = b; end
      k = k + 1
    end
    if start \== .nil then kept~append(.array~of(start, stop - start))
  end
  return kept
::method layout private                    /* every name with its place: two machines agree when this text is the same */
  expose machine
  use strict arg base
  t = .mutableBuffer~new; do o over machine~cpu~objects(base); if (o~kind = 1 | o~kind = 2) & o~based = 0 then if o~place >= base + .MiAssembler~static & o~place < base + .MiJob~pointers then t~append(o~name o~type o~length o~place - base";"); end
  return t~string
::method leaveActive private               /* at the end of the run: what stays in the job */
  expose job unit machine before
  busy = self~running; cpu = machine~cpu; self~refresh(.false); used = .nil; if cpu~memory~hasMethod("pagesInUse") then used = cpu~memory~pagesInUse; numbers = .identityTable~new; do id over before~allIndexes; if before[id][2] \== .nil then numbers[before[id][1]] = id; end
  do p over unit~programs
    base = self~baseOf(p); if base == .nil then iterate; if busy~hasItem(base) then iterate                       /* it was ended where it stood */
    way = self~wayOf(p, base); if way == "E" | way == "N" then iterate
    s = self~spans(base, used); if s~items = 0 then iterate
    a = .As400Activation~new(p, self~layout(base)); do x over s; y = cpu~memory~peek(base + .MiAssembler~static + x[1], x[2]); a~pieces~append(.array~of(x[1], y~left(x[2]), y~substr(x[2] + 1))); end
    do x over self~openedBy(p)
      f = unit~fileUnder(x[2]); if f == .nil then iterate; a~files[x[2]] = f; a~blocks[x[2]] = x[3]
      if f~isA(.As400DisplayFile) then do k over cpu~stateKeys; if k~left(3) == "SFL" & k~pos(x[2]"/") > 0 then a~state[k] = cpu~at(k); end
    end
    job~keepActive(a)
  end
  do f over numbers~allIndexes                                                /* the record numbers of files that stay open */
    if \job~isOpen(f) then do; job~slots~remove(f); iterate; end
    t = .array~new; do e over before[numbers[f]][2]; t~append(e[4]); end; job~slots[f] = t
  end
::method printer                           /* the program that prints and stays active, or .nil */
  expose unit job
  do p over unit~programs; if as400Prints(p) then if job~activation(p) \== .nil then return p; end; return .nil
::method printing                          /* the program that prints, or .nil */
  expose unit
  do p over unit~programs; if as400Prints(p) then return p; end; return .nil
::method holdOpened                        /* when it waits; what another job has in the way is refused as at the start */
  list = .array~new; do x over self~opened; list~append(.array~of(x[1], x[2])); end; self~hold(list)
/* the records that it has for update now: .Array of .Array(physical file, its values, its number, the program) */
::method hasRecords
  expose job unit before
  out = .array~new; numbers = .directory~new; do id over before~allIndexes; numbers[before[id][1]~qualified] = id; end
  do x over self~opened
    b = x[3]; n = b~substr(27, 4)~c2d; if b~substr(37, 1) \== "E4"x | n = 0 then iterate
    f = unit~fileUnder(x[2]); if f == .nil then iterate; if numbers[f~qualified] == .nil then iterate
    e = before[numbers[f~qualified]][2]; if e == .nil then iterate; if e[n] == .nil then iterate                          /* one that it wrote itself: nobody else knows it */
    out~append(.array~of(f~physical, e[n][2], e[n][3], x[1]~name))
  end
  out~appendAll(job~activeRecords); return out
::method refuse                            /* it may not go on; what it wrote before stays */
  expose status escape
  use strict arg message
  status = "ENDED"; escape = message; self~keep; self~leaveActive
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
    f~require(job, "*OBJOPR *READ"); do g over f~physicals; if g \== f then g~require(job, "*READ"); end
    slots = job~slots[f]; if slots == .nil then slots = .array~new
    b = self~arrange(f, slots, .nil); n = 0; do e over b; n += 1; cpu~set("DB"id"."n, e[4]); end
    cpu~set("DB"id, n)
    before[id] = .array~of(f, b, self~versionOf(f))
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
::method values                            /* the parameters afterwards, as text */
  expose machine parameters
  out = .array~new; cpu = machine~cpu; if cpu~at("PGM") \= 0 then return out
  do k = 1 to parameters~items; o = parameters[k]; if o~type = 4 then out~append(fromEbcdic(self~bytesAt(o))); else do; t = ""; do x over cpu~results; parse var x n " = " v; if n == o~name then t = v~strip; end; if t~datatype("N") then out~append(t); else out~append(.nil); end; end; return out
::method finals                            /* the same for the world outside: characters are UTF-8, without the blanks behind them; an array is its bytes */
  expose machine parameters
  out = self~values; do k = 1 to out~items; if parameters[k]~type = 4 then if parameters[k]~name~left(1) == "." then out[k] = self~bytesAt(parameters[k]); else out[k] = as400From037(self~bytesAt(parameters[k]))~strip("T"); end; return out
::method bytesAt private                   /* of a parameter.  register() gives them as one number, and more than 29 bytes have too many digits for it */
  expose machine
  use strict arg o
  numeric digits 20; cpu = machine~cpu; m = cpu~memory; at = m~peek(cpu~object(o~base)~place + 8, 8)~left(8)~c2d + o~place; return m~peek(at, o~length)~left(o~length)
::method pass private
  expose machine arguments parameters
  cpu = machine~cpu; places = as400Places(cpu); count = places~last; if count == .nil then count = 0; parameters = places
  if arguments~items \= count then call as400Escape "MCH0802", "The call has" arguments~items "parameters, and the program takes" count"."
  do k = 1 to count
    o = places[k]; v = arguments[k]
    if o~type = 4 & v~bytes \== .nil then cpu~setRegister(o~name, "X'"v~bytes~left(o~length, "00"x)~c2x"'")
    else if o~type = 4 then cpu~setRegister(o~name, "X'"as400CharBytes(as400Left(v~text, o~length), o~length)~c2x"'")
    else do
      if v~bytes \== .nil then call as400Escape "MCH1202", "Parameter" k "is a communication area, and the program takes a number there."
      if \v~text~datatype("N") then call as400Escape "MCH1202", "Parameter" k "is '"v~text"', and the program takes a number there."
      cpu~setRegister(o~name, v~text)
    end
  end
/* until the end, or until it waits for a person */
::method go
  expose job machine status escape output results steps unit program
  if job~workstation \== .nil then machine~environment~workstation = job~workstation
  do p over unit~programs; if unit~printsTo(p) then do; do n over as400FilesOf(p)~allIndexes; if unit~fileUnder(n)~isA(.As400PrinterFile) then ignore = unit~overflowOf(p, n); end; machine~environment~workstation = .As400Stations~new(self, job, unit); end; end
  machine~environment~commander = .As400Commander~new(job, self); machine~environment~programs = job~hostPrograms(self)
  if job~graphics \== .nil then machine~environment~graphics = job~graphics
  self~markHeld; if machine~status == "REFUSED" then ignore = machine~back    /* the refused step changed nothing: it is taken again */
  most = job~system~callSteps; seconds = job~system~callSeconds; call time "R"; first = machine~steps; long = ""
  do forever                               /* what never ends is ended: by the host's limits, which nobody inside can change */
    how = machine~sprint(min(self~PIECE, most - (machine~steps - first))); if how \== "STEP_LIMIT" then leave
    if machine~steps - first >= most then do; long = most "instructions"; leave; end
    if seconds > 0 then if time("E") >= seconds then do; long = seconds "seconds"; leave; end
  end
  steps = machine~steps; job~instructions += steps - first
  own = how == "REFUSED"; if own then own = machine~fault~code \== "MESSAGE"          /* an escape message of its own ends it, also when a screen of before stands there */
  if own & job~queueWait == .nil & job~workstation \== .nil then if job~workstation~waiting \== .nil then do; status = "WAITING"; return self; end
  if own & job~queueWait \== .nil then do; status = "WAITING"; return self; end                /* QRCVDTAQ */
  if own & job~graphics \== .nil then if job~graphics~waiting then do; status = "WAITING"; return self; end      /* ASREAD */
  status = "ENDED"
  select
    when how == "REFUSED" then do
      escape = self~escapeOf(machine~fault); l = machine~cpu~at("LOG")                   /* RPG9001 alone says nothing: the message before it says why, and where */
      if escape~id == "RPG9001" & l \== .nil then do; l = l~makeArray("0A"x); do i = l~items to 1 by -1; if l[i]~pos("RPG9001") > 0 then iterate; job~send(.As400Message~new("*DIAG", l[i]~word(1), l[i]~subWord(2)~left(300)~strip)); leave; end; end
    end
    when how == "STEP_LIMIT" then escape = .As400Message~new("*ESCAPE", "ALC0003", "The program" program~name "was ended after" long": that is all this machine gives one call. Is there a loop that does not end?")
    otherwise results = machine~cpu~results
  end
  output = machine~environment~output~changeStr("0D"x, "")~makeArray("0A"x)
  self~keep; self~leaveActive
  return self
::method statementsOf                      /* of a CL program, taken apart once */
  expose taken
  use strict arg program
  if \var("TAKEN") then taken = .identityTable~new; if taken[program] == .nil then taken[program] = as400ClStatements(program~lines); return taken[program]
::method sources                           /* the programs of this run */
  expose unit
  return unit~programs
::method writing                           /* the program that is at its turn now */
  expose machine unit
  b = machine~cpu~at("PGM"); do p over unit~programs; if self~baseOf(p) == b then return p; end; return unit~programs[1]
::method overflows                         /* a record of a printer file reached the overflow line: the indicator goes on, and the program puts it off */
  expose machine unit
  use strict arg program, name
  i = unit~overflowOf(program, name); if i == "" then return
  cpu = machine~cpu; do o over cpu~objects(self~baseOf(program)); if o~name == ".INS" then do; cpu~memory~poke(o~place + i - 1, "F1"x, "FF"x); return; end; end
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
        else do; needs = needs "*UPD"; changes[r] = f~decode(h, entries[r][4], entries[r][1]); end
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
    f = before[id][1]; b = before[id][2]; if b == .nil then iterate; v = self~versionOf(f); if \taking & v == before[id][3] then iterate
    n = cpu~at("DB"id); if n == .nil then n = 0; now = .array~new; do r = 1 to n; x = cpu~at("DB"id"."r); if x == .nil then x = "-"; now~append(x); end
    first = .nil; if taking then do; first = .array~new; do e over b; first~append(e[4]); end; end
    new = self~arrange(f, now, first); n = 0; do e over new; n += 1; if e[4] \== now[n] then cpu~set("DB"id"."n, e[4]); end
    if n \= now~items then cpu~set("DB"id, n); before[id] = .array~of(f, new, v)
  end
/* Which records other jobs hold: the emulator does not take them for update, and says so to the program: status 9D in COBOL, 1218 in RPG */
::method markHeld private
  expose job machine before
  cpu = machine~cpu
  do id over before~allIndexes
    b = before[id]; if b[2] == .nil then iterate; h = ""
    do r over job~system~locks~recordsOf(b[1]~physical, job); do n = 1 to b[2]~items; x = b[2][n][2]; if x \== .nil then if as400Same(x, r[3]) then h = h n; end; end
    k = "DB" || id || ".HELD"; if h \== "" then cpu~set(k, h~strip); else if cpu~at(k) \== .nil then cpu~set(k, .nil)
  end
::method versionOf private                 /* what it reads and what lies under it, as the databases count their changes */
  use strict arg f
  v = ""; do g over f~physicals; v = v g~library~identityHash g~library~database~changesOf(g~name); end; return v
/* The records of a file as they are in the database, each at the number it had.  slots: the records by number, in hexadecimal, a deleted one with
   a minus.  first: what they were before, looked for first.  A record that somebody changed stands between its neighbours and keeps its
   number too.  -> .Array of .Array(values, values of the table, place in the table, hexadecimal) */
::method arrange private
  use strict arg f, slots, first
  free = .directory~new; order = .array~new; slotOf = .identityTable~new; new = .array~new; n = slots~items
  do e over f~entries; h = f~encode(e[1]); e~append(h); if free[h] == .nil then free[h] = .queue~new; free[h]~queue(e); order~append(e); end
  if n = 0 then return order
  do turn = 1 to 2; do r = 1 to n                                             /* first what it was before, then what it is */
    if new[r] \== .nil then iterate; h = slots[r]; if turn = 1 then do; if first == .nil then leave; if r > first~items then leave; h = first[r]~strip("L", "-"); end
    if free[h] == .nil then iterate; e = free[h]~pull; if e == .nil then iterate; new[r] = e; slotOf[e] = r
  end; end
  last = 0; behind = .array~new
  do e over order
    if slotOf[e] \== .nil then do; last = slotOf[e]; iterate; end
    r = last + 1; do while r <= n; if new[r] \== .nil then do; r = n + 1; leave; end; if slots[r]~left(1) \== "-" then leave; r += 1; end
    if r <= n then do; new[r] = e; last = r; end; else behind~append(e)
  end
  do r = 1 to n; if new[r] == .nil then new[r] = .array~of(.nil, .nil, 0, "-"slots[r]~strip("L", "-")); end
  new~appendAll(behind); return new

/* a command that a program gives: QCMDEXC, and in CL what the emulator does not know */
::class As400Commander public inherit As400Module
/* these see or change the records of files: the program's own changes go to the database before, and it gets the records as they are after */
::constant RECORDS "COMMIT ROLLBACK ENDCMTCTL RUNSQL RUNSQLSTM CPYF CLRPFM DSPPFM"
::method init
  expose job run
  use strict arg job, run = .nil
/* The same for a command as the bytes of the machine, when the emulator can give them and take BYTES, parameter -> bytes, back.  dev38 does not yet:
   what is no letter, digit or sign comes as a dot */
::method commandBytes
  use strict arg bytes
  t = as400TextOf(bytes); if t~abbrev("QAPI OP(") then return self~api(t); return self~command(self~cut(t), .true)
::method api private                       /* a step of an API (As400Apis.cls) */
  expose job run
  use strict arg text
  p = run~writing; if \.As400Apis~stands(p, job~system~qsys) then return self~command(text, .true)
  signal on syntax name refused; return job~apiCall(p)~step(job, text)
refused:
  c = condition("O"); if job~queueWait \== .nil | job~cicsWaits then raise syntax 93.900 array("the program waits at a data queue")
  m = as400Caught(c); a = .directory~new; a["ID"] = m~id; a["TEXT"] = m~text; a["DATA"] = m~data; if m~id~length \= 7 then do; a["ID"] = "CPF0001"; a["TEXT"] = m~string; end; return a
/* The emulator puts the values of variables into the command as they are: a value may hold a quote, a bracket, a blank, and one of up to 10
   characters stands without quotes.  The source says where each variable stands; so the values are cut out there and put back in quotes.
   What is no statement of the source (a text for QCMDEXC) stays as it is. */
::method cut private
  expose job run
  use strict arg text
  if run == .nil then return text; found = .nil
  do p over run~sources
    if p~language \== "ibm-cl" | .As400Apis~stands(p, job~system~qsys) then iterate; s = run~statementsOf(p)
    do t over s[1]
      if t~word(1)~upper \== text~word(1)~upper | t~pos("&") = 0 then iterate; new = as400ClValues(job, t, s[2], text~strip("T")); if new == .nil then iterate
      if found \== .nil then if found \== new then call as400Escape "ALC0077", "The values in" text~word(1) "can be read in two ways. FORMAT(*HEX) avoids that."
      found = new
    end
  end
  if found == .nil then return text; return found
::method command                           /* -> .Directory ID TEXT DATA VALUES */
  expose job run
  use strict arg text, asBytes = .false
  a = .directory~new; signal on syntax name refused; v = text~strip~word(1)~upper; v = v~substr(v~pos("/") + 1); mine = self~RECORDS~wordPos(v) > 0 & run \== .nil
  if mine then run~flush
  a["VALUES"] = job~fromProgram(text, asBytes); if asBytes then a["BYTES"] = job~givenBytes; if mine then run~refresh(wordPos(v, "ROLLBACK ENDCMTCTL") > 0); return a
refused:
  m = as400Caught(condition("O")); id = m~id; t = m~text
  if id~length \= 7 | \id~right(4)~datatype("X") then do; t = m~string; id = "CPF0001"; end         /* our own ALC identifiers have this form; what has none is CPF0001 */
  a["ID"] = id; a["TEXT"] = t; a["DATA"] = m~data; return a

/* an argument of CALL: characters, or a number */
/* the parameters of a program in storage, the first one that stands at each pointer */
::routine as400Places public
  use strict arg cpu
  places = .array~new
  do o over cpu~objects
    if o~kind \= 1 | o~based \= 1 then iterate
    b = cpu~object(o~base); if b~based \= 0 | b~place < .MiJob~pointers then iterate
    k = (b~place - .MiJob~pointers) % 16 + 1
    if \places~hasIndex(k) then places[k] = o
  end
  return places
::class As400Argument public inherit As400Module
::attribute text get
::attribute isText get
::attribute bytes                          /* or .nil: a communication area, which no text can carry */
::method init
  expose text isText
  use strict arg text, isText = .true
  self~bytes = .nil
