/* As400Emulator.cls - a program object goes to the CPU emulator, with its files, and comes back.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The CPU is oorexx_asm_machine (Machine Interface, CL, RPG III, RPG IV), used as it is.  It has no libraries: it takes
 * one source with every program and file in it, and keeps records as named state (FILES, DBn, DBn.r).  So this class
 *   finds what a program mentions by the job's library list and puts it into one source,
 *   lays the rows of the database into that state before the first instruction,
 *   and takes what is different back into the database when the run is over. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Logical.cls"
::requires "As400Crypto.cls"
::requires "As400Printer.cls"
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
        q = job~heldFile(p, w); if q == .nil then q = job~fileFor(w)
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
  if m~text~pos("has no key") > 0 then do f over files; if m~text~pos("the file" f[1] "has K") > 0 & f[2]~odd \== "" then m = .As400Message~new(m~type, m~id, m~text "Its key has" f[2]~odd", and the programs of this machine know only keys that go up; without K they read it in the order of arrival."); end
  raise syntax 93.900 array(m)
/* A printer file with DDS: the emulator gets its records as those of a display (As400Printer.cls) */
::method adapted private
  use strict arg program
  if \self~printsTo(program) then return program~lines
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
  return out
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

/* a CL source as statements, also those in THEN(), CMD() and EXEC(); and its variables -> .Array of (.Array of texts, .Directory &NAME -> length, 0 for a number) */
::routine as400ClStatements public
  use strict arg lines
  text = ""; open = .false; hides = .false
  do l over lines
    out = ""; i = 1
    do while i <= l~length
      c = l~substr(i, 1); if hides then do; if l~substr(i, 2) == "*/" then do; hides = .false; i += 1; end; i += 1; iterate; end
      if c == "'" then open = \open; if \open & l~substr(i, 2) == "/*" then do; hides = .true; i += 2; iterate; end; out = out || c; i += 1; end
    out = out~strip("T"); if out~right(1) == "+" then do; text = text || out~left(out~length - 1); joined = "+"; end; else if out~right(1) == "-" then do; text = text || out~left(out~length - 1); joined = "-"; end
    else do; text = text || out || "0A"x; joined = ""; end; if joined == "+" then text = text || "00"x
  end
  do while text~pos("00"x) > 0; at = text~pos("00"x); text = text~left(at - 1) || text~substr(at + 1)~strip("L"); end                     /* + takes the blanks before the next line away */
  todo = .queue~new; do l over text~makeArray("0A"x); if l~strip \== "" then todo~queue(l~strip); end; out = .array~new; vars = .directory~new
  do while \todo~isEmpty
    s = todo~pull; if s~word(1)~right(1) == ":" then s = s~subWord(2); if s == "" then iterate; out~append(s)
    if s~word(1)~upper == "DCL" then do; w = s~upper~translate("  ", "()")~space; n = ""; type = ""; long = ""; do x over w~makeArray(" "); if x~left(1) == "&" & n == "" then n = x; else if x~left(1) == "*" & type == "" then type = x; else if x~datatype("W") & type \== "" & long == "" then long = x; end
      if type == "*CHAR" then do; if long == "" then long = 32; vars[n] = long + 0; end; else vars[n] = 0; end
    do k over .array~of("THEN(", "CMD(", "EXEC("); at = as400Bare(s)~pos(k); if at = 0 then iterate; b = as400Bare(s); depth = 0; from = at + k~length; do i = from - 1 to b~length; c = b~substr(i, 1); if c == "(" then depth += 1; if c == ")" then depth -= 1; if depth = 0 then leave; end; todo~queue(s~substr(from, i - from)~strip); end
    if s~word(1)~upper == "ELSE" then todo~queue(s~subWord(2))
  end
  return .array~of(out, vars)
::routine as400Bare                        /* large letters, and what is in quotes made dots: the places stay */
  use strict arg s
  o = ""; q = .false; do c over s~upper~makeArray(""); if c == "'" then do; q = \q; o = o"."; end; else if q then o = o"."; else o = o || c; end; return o
/* a statement and the command that was made of it -> the command with its values in quotes, or .nil when they do not belong together */
::routine as400ClValues public
  use strict arg job, statement, vars, text
  bare = as400Bare(statement); parts = .array~new; at = 1
  do forever
    n = bare~pos("&", at); if n = 0 then leave; parts~append(.array~of("L", statement~substr(at, n - at))); e = n + 1; do while e <= bare~length; if " /().'"~pos(bare~substr(e, 1)) > 0 then leave; e += 1; end
    v = bare~substr(n, e - n); if vars[v] == .nil then return .nil; before = bare~substr(max(1, n - 1), 1); alone = before == "(" & bare~substr(e, 1) == ")"; key = ""; if alone then do; k = bare~left(n - 2); key = k~substr(k~lastPos(" ") + 1); end
    parts~append(.array~of("V", vars[v], alone, key)); at = e
  end
  parts~append(.array~of("L", statement~substr(at))); r = as400ClMatch(text, 1, parts, 1); if r~items = 0 then return .nil
  if r~items > 1 then call as400Escape "ALC0077", "The values in" statement~word(1) "can be read in two ways. FORMAT(*HEX) avoids that."
  c = job~search(statement~word(1)~upper, "*CMD"); out = ""; i = 0
  do x over parts
    if x[1] == "L" then do; out = out || x[2]; iterate; end; i += 1; v = r[1][i]
    if \x[3] then do; out = out || v; iterate; end
    kind = "C"; if c \== .nil then do; d = .nil; if x[4] \== "" then d = c~parameter(x[4]); if d \== .nil then kind = d~kind; end
    if kind == "C" & x[2] > 0 | v~verify(" ()'", "M") > 0 | kind == "L" & x[2] > 10 then out = out"'"v~changeStr("'", "''")"'"; else out = out || v
  end
  return out
/* -> .Array of all ways to read it, each an .Array of values.  A blank of the source is one or more there */
::routine as400ClMatch
  use strict arg text, at, parts, i
  out = .array~new; if i > parts~items then do; if text~substr(at) = "" then out~append(.array~new); return out; end
  p = parts[i]
  if p[1] == "L" then do; e = as400ClLiteral(text, at, p[2]); if e = 0 then return out; return as400ClMatch(text, e, parts, i + 1); end
  long = p[3] & p[2] > 10; if long then do; if text~substr(at, 1) \== "'" then return out; at += 1; end; most = p[2]; if most = 0 then most = 32
  do n = 0 to min(most, text~length - at + 1)
    v = text~substr(at, n); if n > 0 & v~right(1) == " " then iterate                    /* the blanks at the end of a variable are gone already */
    e = at + n; if long then do; if text~substr(e, 1) \== "'" then iterate; e += 1; end
    if as400ClLiteral(text, e, parts[i + 1][2]) = 0 then iterate
    do r over as400ClMatch(text, e, parts, i + 1); a = .array~of(v); a~appendAll(r); out~append(a); end
  end
  return out
::routine as400ClLiteral                   /* -> the place behind it, or 0 */
  use strict arg text, at, literal
  i = 1; do while i <= literal~length
    c = literal~substr(i, 1); if c \== " " then do; if text~substr(at, 1)~upper \== c~upper then return 0; at += 1; i += 1; iterate; end
    i = literal~verify(" ", , i); if i = 0 then i = literal~length + 1; if at <= text~length then do; if text~substr(at, 1) \== " " then return 0; at = text~verify(" ", , at); if at = 0 then at = text~length + 1; end
  end
  return at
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
  use strict arg program; at = 19; if program~language == "ibm-rpgle" then at = 22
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
  use strict arg base
  size = 0; do s over machine~program~segments; if s~base = base + .MiAssembler~static then size = s~size; end
  holes = .array~new; do o over machine~cpu~objects(base); if o~kind = 2 & o~based = 0 then if o~place >= base + .MiAssembler~static then holes~append((o~place - base - .MiAssembler~static)~right(9)); end
  out = .array~new; at = 0; do h over holes~sort; h = h + 0; if h > at then out~append(.array~of(at, h - at)); at = h + 16; end; if size > at then out~append(.array~of(at, size - at))
  return out
::method layout private                    /* every name with its place: two machines agree when this text is the same */
  expose machine
  use strict arg base
  t = .mutableBuffer~new; do o over machine~cpu~objects(base); if (o~kind = 1 | o~kind = 2) & o~based = 0 then if o~place >= base + .MiAssembler~static & o~place < base + .MiJob~pointers then t~append(o~name o~type o~length o~place - base";"); end
  return t~string
::method leaveActive private               /* at the end of the run: what stays in the job */
  expose job unit machine before
  busy = self~running; cpu = machine~cpu; self~refresh(.false); numbers = .identityTable~new; do id over before~allIndexes; if before[id][2] \== .nil then numbers[before[id][1]] = id; end
  do p over unit~programs
    base = self~baseOf(p); if base == .nil then iterate; if busy~hasItem(base) then iterate                       /* it was ended where it stood */
    way = self~wayOf(p, base); if way == "E" | way == "N" then iterate
    s = self~spans(base); if s~items = 0 then iterate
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
  expose job machine status escape output results steps unit program
  if job~workstation \== .nil then machine~environment~workstation = job~workstation
  do p over unit~programs; if unit~printsTo(p) then do; do n over as400FilesOf(p)~allIndexes; if unit~fileUnder(n)~isA(.As400PrinterFile) then ignore = unit~overflowOf(p, n); end; machine~environment~workstation = .As400Stations~new(self, job, unit); end; end
  machine~environment~commander = .As400Commander~new(job, self)
  if job~graphics \== .nil then machine~environment~graphics = job~graphics
  if machine~status == "REFUSED" then ignore = machine~back    /* the refused step changed nothing: it is taken again */
  most = job~system~callSteps; seconds = job~system~callSeconds; call time "R"; first = machine~steps; long = ""
  do forever                               /* what never ends is ended: by the host's limits, which nobody inside can change */
    how = machine~run(min(self~PIECE, most - (machine~steps - first))); if how \== "STEP_LIMIT" then leave
    if machine~steps - first >= most then do; long = most "instructions"; leave; end
    if seconds > 0 then if time("E") >= seconds then do; long = seconds "seconds"; leave; end
  end
  steps = machine~steps
  own = how == "REFUSED"; if own then own = machine~fault~code \== "MESSAGE"          /* an escape message of its own ends it, also when a screen of before stands there */
  if own & job~workstation \== .nil then if job~workstation~waiting \== .nil then do; status = "WAITING"; return self; end
  if own & job~graphics \== .nil then if job~graphics~waiting then do; status = "WAITING"; return self; end      /* ASREAD */
  status = "ENDED"
  select
    when how == "REFUSED" then escape = self~escapeOf(machine~fault)
    when how == "STEP_LIMIT" then escape = .As400Message~new("*ESCAPE", "ALC0003", "The program" program~name "was ended after" long": that is all this machine gives one call. Is there a loop that does not end?")
    otherwise results = machine~cpu~results
  end
  output = machine~environment~output~changeStr("0D"x, "")~makeArray("0A"x)
  self~keep; self~leaveActive
  return self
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
    n = cpu~at("DB"id); if n == .nil then n = 0; now = .array~new; do r = 1 to n; x = cpu~at("DB"id"."r); if x == .nil then x = "-"; now~append(x); end
    first = .nil; if taking then do; first = .array~new; do e over b; first~append(e[4]); end; end
    new = self~arrange(f, now, first); n = 0; do e over new; n += 1; if e[4] \== now[n] then cpu~set("DB"id"."n, e[4]); end
    if n \= now~items then cpu~set("DB"id, n); before[id] = .array~of(f, new)
  end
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
  return self~command(self~cut(as400TextOf(bytes)), .true)
/* The emulator puts the values of variables into the command as they are: a value may hold a quote, a bracket, a blank, and one of up to 10
   characters stands without quotes.  The source says where each variable stands; so the values are cut out there and put back in quotes.
   What is no statement of the source (a text for QCMDEXC) stays as it is. */
::method cut private
  expose job run
  use strict arg text
  if run == .nil then return text; found = .nil
  do p over run~sources
    if p~language \== "ibm-cl" then iterate; s = as400ClStatements(p~lines)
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
::class As400Argument public inherit As400Module
::attribute text get
::attribute isText get
::method init
  expose text isText
  use strict arg text, isText = .true
