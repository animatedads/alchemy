/* RpgEngine.cls -- the plug for what checks, runs and steps a program.
   An engine is a class in a file of its own and one line in engines.txt:

     id title              its name
     real                  .true when IBM's own system gives the answer
     unavailable           "" or why it cannot be used here
     languages             the dialects it takes: "rpg rpgle clp"
     check(unit)           an RpgResult: is it right?
     run(unit, limit, workstation)
                           an RpgResult: with output, and a session to step in,
                           or .nil for an engine that cannot step.  A program
                           that shows a screen ends WAITING; when the workstation
                           has its answer, resume(result, limit) goes on

   A unit (RpgUnit) is one program with the others of the project it calls and
   the files they use; the engine sees one source, the person sees members and
   their own lines.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).                          */

::requires "RpgColumns.cls"
::requires "ExecLanguage.cls"

::class RpgEngine public
::method module_version class
  return "0.1-dev8"
::method module_lastChanged class
  return "2026-12-27"
::method module_version
  return "0.1-dev8"
::method module_lastChanged
  return "2026-12-27"
::attribute host                           -- the designer's plugin folder, for estate packages
::method init
  self~host = ""; self~owner = .nil
::method id abstract
::method title abstract
::method real
  return .false
::method unavailable
  return ""
::method languages
  return "rpg rpgle clp"
::method takes
  use strict arg dialect
  return self~languages~wordPos(dialect) > 0
::method check abstract
::method run abstract
::method resume
  use strict arg ran, limit
  return ran
::attribute owner                          -- the plugin, for its settings; or .nil
::attribute packages                       -- the estate packages it can use, the best first (engines.txt)

::class RpgResult public
::attribute status                         -- OK RAN WAITING LIMIT REFUSED UNAVAILABLE
::attribute code
::attribute message
::attribute hint
::attribute member                         -- where: the member's name and its own line (0: not known)
::attribute line
::attribute output                         -- .Array of lines
::attribute steps
::attribute unit
::attribute workstation
::attribute session                        -- an object with statement, forward, back, values; or .nil
::method init
  use strict arg status
  self~status = status; self~code = ""; self~message = ""; self~hint = ""; self~member = ""; self~line = 0
  self~output = .array~new; self~steps = 0; self~session = .nil; self~unit = .nil; self~workstation = .nil

/* One program and what it needs, as one source with a map back. */
::class RpgUnit public
::attribute name get
::attribute dialect get
::attribute lines get
::attribute members get                    -- .Array of .Array(name, dialect, text): the program first, then what it calls and uses
::attribute beside                         -- .Array of .Array(file, text): maps, .kicks, JCL and COBOL of the project, for a transaction
::attribute transaction                    -- what was typed at Run, or ""
::method init
  expose name dialect lines map members
  use strict arg name, dialect, text, others = (.array~new)      -- others: .Array of .Array(name, dialect, text)
  self~beside = .array~new; self~transaction = ""
  name = name~upper
  lines = .array~new; map = .array~new
  members = .array~of(.array~of(name, dialect, text))
  self~add(name, text)
  wanted = .array~of(text~upper); have = .set~of(name)
  do while wanted~items > 0
    t = wanted[1]; wanted~delete(1)
    do o over others
      n = o[1]~upper
      if have~hasItem(n) then iterate
      if (o[2] == "cob") \= (dialect == "cob") then iterate          -- (two machines: neither calls the other)
      if o[2] == "pli" | dialect == "pli" then iterate             -- (a PL/I member stands alone)
      if (o[2] == "exec") \= (dialect == "exec") then iterate        -- (an exec calls execs)
      if wordpos(o[2], "dds dspf") > 0 then uses = rpgUsesFile(t, n)
      else if dialect == "exec" then uses = execCalls(t, n)
      else uses = rpgCalls(t, n)
      if \uses then iterate
      have~put(n); members~append(o)
      self~mark(o[2], n)
      self~add(n, o[3])
      wanted~append(o[3]~upper)
    end
  end
::method mark private
  expose lines map
  use strict arg dialect, n
  verb = word("CRTRPGPGM CRTBNDRPG CRTCLPGM CRTPF CRTDSPF CRTCBLPGM CRTCBLPGM EXEC", wordpos(dialect, "rpg rpgle clp dds dspf cbl cob exec"))
  lines~append("/*" verb":" n "*/"); map~append(.array~of(n, 0))
::method add private
  expose lines map
  use strict arg n, text
  k = 0
  do l over text~changeStr("0d"x, "")~makeArray("0a"x)
    k += 1; lines~append(l); map~append(.array~of(n, k))
  end
::method text
  expose lines
  return lines~makeString("L", "0a"x)
::method whereIs                           -- .Array(member, its line) of a line of the one source
  expose map name
  use strict arg n
  if n~datatype("W") then if n >= 1 & n <= map~items then return map[n]
  return .array~of(name, 0)

::routine rpgCalls
  use strict arg text, n
  if text~pos("'"n"'") > 0 then return .true
  if text~pos('"'n'"') > 0 then return .true                          -- COBOL
  if text~pos("CALL PGM("n")") > 0 then return .true
  p = 1
  do forever
    p = text~pos("CALL "n, p); if p = 0 then return .false
    if text~substr(p + 5 + n~length, 1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$") > 0 | p + 5 + n~length > text~length then return .true
    p += 5
  end
::routine rpgUsesFile
  use strict arg text, n
  p = 1
  do forever
    p = text~pos(n, p); if p = 0 then return .false
    if text~substr(p + n~length, 1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$") > 0 | p + n~length > text~length then
      if p = 1 then return .true
      else if text~substr(p - 1, 1)~verify("ABCDEGHIJKLMNOPQRSTUVWXYZ0123456789_#@$") > 0 then return .true    -- (an F specification has its F right before the name)
    p += 1
  end

::class RpgEngines public
::method load class                        -- .Array of engines, in the order of engines.txt
  use strict arg folder, host = ""
  out = .array~new
  do l over rpgLines(folder"/engines.txt")
    if l~strip == "" | l~strip~left(2) == "--" then iterate
    parse var l id file cls packages
    c = .context~package~loadPackage(folder"/"file)~findClass(cls)
    if c == .nil then raise syntax 93.900 array("engines.txt names" cls", which" file "does not have.")
    e = c~new; e~host = host; e~packages = packages~space
    out~append(e)
  end
  return out
