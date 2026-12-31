/* As400Modules.cls - *MODULE objects: CRTRPGMOD checks a source, CRTPGM binds modules to a program.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The CPU emulator takes one source and finds a procedure by its name in it.  So a module keeps its source, and binding is to put the
 * procedures of the others behind the module with the program entry.  What such a joining would change in meaning is refused. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Emulator.cls"
::requires "As400Ifs.cls"

/* a source of RPG IV that begins with **FREE, taken apart as far as binding needs it */
::class As400RpgParts public inherit As400Module
::attribute free get                       /* does it begin with **FREE? */
::attribute hasMain get                    /* calculations outside of procedures, or the interface of a program */
::attribute control get                    /* the words of CTL-OPT */
::attribute controlLine get
::attribute procedures get                 /* .Array of .Directory NAME EXPORT FIRST LAST */
::attribute prototypes get                 /* .Array of .Directory NAME PROC PGM TEXT FIRST LAST */
::attribute globals get                    /* .Array of .Array(name, line) of what is defined outside of procedures */
::method init
  expose free hasMain control controlLine procedures prototypes globals
  use strict arg lines
  free = .false; if lines~items > 0 then free = lines[1]~strip~upper == "**FREE"
  hasMain = .false; control = ""; controlLine = 0; procedures = .array~new; prototypes = .array~new; globals = .array~new
  if free then self~take(self~statements(lines))
::method statements private                /* -> .Array of .Array(text, first line, last line) */
  use strict arg lines
  out = .array~new; t = ""; first = 0
  do n = 2 to lines~items
    l = lines[n]; quote = .false
    do i = 1 to l~length
      c = l~substr(i, 1); if c == "'" then quote = \quote
      if \quote then do
        if c == "/" & l~substr(i + 1, 1) == "/" then leave
        if c == ";" then do; if t~strip \== "" then out~append(.array~of(t~strip, first, n)); t = ""; first = 0; iterate; end
      end
      if first = 0 & c \== " " then first = n
      t = t || c
    end
    if t \== "" then t = t || " "
  end
  return out
::method take private
  expose hasMain control controlLine procedures prototypes globals
  use strict arg statements
  where = ""; now = .nil
  do s over statements
    text = s[1]; u = text~upper; parse var u verb name .
    if where == "PROC" then do; if verb == "END-PROC" then do; now["LAST"] = s[3]; where = ""; end; iterate; end
    if where == "PR" then do; now["LAST"] = s[3]; if u~translate(" ", "0D"x)~wordPos("END-PR") > 0 then where = ""; else now["TEXT"] = now["TEXT"] || "0A"x || text; iterate; end
    if where == "INSIDE" then do; if u~word(1) == ending then where = ""; iterate; end
    select
      when verb == "CTL-OPT" then do; control = control u~subWord(2); controlLine = s[2]; end
      when verb == "DCL-PROC" then do; now = .directory~new; now["NAME"] = name; now["EXPORT"] = u~subWord(3)~pos("EXPORT") > 0; now["FIRST"] = s[2]; now["LAST"] = s[3]; procedures~append(now); where = "PROC"; end
      when verb == "DCL-PR" then do
        now = .directory~new; now["NAME"] = name; now["FIRST"] = s[2]; now["LAST"] = s[3]; now["TEXT"] = text; now["PGM"] = u~pos("EXTPGM") > 0; now["PROC"] = name
        at = u~pos("EXTPROC("); if at > 0 then do; q = text~pos("'", at); if q > 0 then now["PROC"] = text~substr(q + 1, max(0, text~pos("'", q + 1) - q - 1)); end
        prototypes~append(now); if u~wordPos("END-PR") = 0 then where = "PR"
      end
      when verb == "DCL-PI" then do; hasMain = .true; if u~wordPos("END-PI") = 0 then do; where = "INSIDE"; ending = "END-PI"; end; end
      when verb == "DCL-DS" then do; globals~append(.array~of(name, s[2])); if u~wordPos("END-DS") = 0 & u~pos("LIKEDS(") = 0 & u~pos("LIKEREC(") = 0 then do; where = "INSIDE"; ending = "END-DS"; end; end
      when wordPos(verb, "DCL-S DCL-C DCL-F") > 0 then globals~append(.array~of(name, s[2]))
      otherwise hasMain = .true
    end
  end
::method noMain
  expose control
  return control~translate("  ", "()")~wordPos("NOMAIN") > 0
::method exports                           /* the names that other modules see */
  expose procedures
  out = .array~new; do p over procedures; if p["EXPORT"] then out~append(p["NAME"]); end; return out
::method imports                           /* what it takes from elsewhere */
  expose prototypes procedures
  out = .array~new
  do p over prototypes
    if p["PGM"] then iterate; here = .false; do q over procedures; if q["NAME"] == p["PROC"] then here = .true; end
    if \here then out~append(p)
  end
  return out

/* *MODULE */
::class As400CompiledModule public subclass As400Object
::constant TYPE "*MODULE"
::method init
  expose lines
  use strict arg name, text = "", lines = (.array~new)
  self~init:super(name, text); self~attribute = "RPGLE"
::method lines
  expose lines
  return lines
::method parts
  expose lines parts
  if \var("PARTS") then parts = .As400RpgParts~new(lines); return parts
::method describe
  out = self~describe:super; p = self~parts; out~append("Program entry :" word("*NO *YES", 1 + p~hasMain))
  out~append("Exports  . . :" p~exports~makeString("L", " ")); t = ""; do i over p~imports; t = t i["PROC"]; end; out~append("Imports  . . :" t~strip); return out
::method state
  expose lines
  d = self~state:super; d["LINES"] = lines~makeString("L", "0A"x); return d
::method restore
  expose lines parts
  use strict arg d
  lines = d["LINES"]~makeArray("0A"x); drop parts; self~restore:super(d)

/* the commands */
::class As400ModuleCommands public mixinclass Object
::method do_crtrpgmod
  use strict arg job, p
  q = p["MODULE"]; lines = self~sourceOf(job, p["SRCFILE"], p["SRCMBR"], q~name); m = .As400CompiledModule~new(q~name, "", lines); x = m~parts
  signal on syntax name listing
  if \x~free then call as400Escape "ALC0094", "A module is made here from a source that begins with **FREE. CRTBNDRPG takes the other forms."
  do w over .array~of("DFTACTGRP", "ACTGRP", "USRPRF"); if (" " || x~control)~translate(" ", ")")~pos(" "w"(") > 0 then call as400Escape "RNF1324", "Keywords DFTACTGRP, ACTGRP, or USRPRF are not allowed with CRTRPGMOD:" w "in line" x~controlLine". They belong to CRTPGM or to CRTBNDRPG."; end
  if x~noMain & x~hasMain then call as400Escape "ALC0094", "CTL-OPT NOMAIN, and there are calculations outside of the procedures."
  ignore = .As400CallUnit~new(job, .As400Program~new(q~name, "", "ibm-rpgle", self~trial(lines, x)))~build
  signal off syntax
  old = self~target(job, q)~find(q~name, "*MODULE"); if old \== .nil then do; old~require(job, "*OBJEXIST"); self~system~locks~need(job, old, "*EXCL"); old~library~remove(old); end
  self~place(job, q, m, p["TEXT"]); return
listing:
  c = condition("O"); m = as400Caught(c); raise syntax 93.900 array(self~moduleListing(job, q~name, lines, m))
::method moduleListing private
  use strict arg job, name, lines, m
  l = .array~of("Compiler ibm-rpgle for module" name, ""); n = 0; do x over lines; n += 1; l~append(n~right(6) x); end; l~append(""); l~append(m~string)
  f = self~system~library("QGPL")~find("QPRINT", "*OUTQ")~spool(name, job~string, l)
  return .As400Message~new("*ESCAPE", m~id, m~text "The listing is spooled file" f~number".")
/* The source as the emulator can judge it alone: with an end when it has no program entry, and with an empty procedure for each one that
   another module will bring.  A prototype with pointers gets none: then the emulator names it. */
::method trial private
  use strict arg lines, x
  t = lines~section(1)
  if x~noMain then do
    t[x~controlLine] = ""; at = 0; if x~procedures~items > 0 then do i = x~procedures[1]["FIRST"] - 1 to 2 by -1; if t[i]~strip == "" | t[i]~strip~left(2) == "//" then do; at = i; leave; end; else leave; end
    if at = 0 then do; at = 2; if x~procedures~items > 0 then at = x~procedures[1]["FIRST"]; t~insert("RETURN;", at - 1); end; else t[at] = "RETURN;"
  end
  do p over x~imports
    if p["TEXT"]~upper~pos("POINTER") > 0 | p["NAME"] \== p["PROC"]~upper then iterate; parts = p["TEXT"]~makeArray("0A"x); r = parts[1]~subWord(3); at = r~upper~pos("EXTPROC("); if at > 0 then r = r~left(at - 1)
    r = r~strip; t~append("DCL-PROC" p["NAME"]";"); t~append("DCL-PI *N" r";"); do i = 2 to parts~items; t~append(parts[i]";"); end; t~append("END-PI;")
    if r \== "" then do; v = "0"; if wordPos(r~upper~left(4), "CHAR VARC") > 0 then v = "' '"; if r~upper~left(3) == "IND" then v = "*OFF"; t~append("RETURN" v";"); end; t~append("END-PROC;")
  end
  return t
::method do_crtpgm
  use strict arg job, p
  names = .array~new; do n over p["MODULE"]; if n~text~upper == "*PGM" then names~append(self~qualifiedOf(p["PGM"]~string)); else names~append(self~qualifiedOf(n~text)); end
  modules = .array~new; do n over names; m = self~find(job, n, "*MODULE"); if modules~hasItem(m) then call as400Escape "ALC0094", m~qualified "is named twice."; modules~append(m); end
  entry = .nil; want = p["ENTMOD"]~upper
  do m over modules; if want == "*FIRST" then do; if m~parts~hasMain then do; entry = m; leave; end; end; else if m~name == want then entry = m; end
  if entry == .nil then call as400Escape "CPF3CE4", "No module has a program entry: calculations outside of procedures."
  if \entry~parts~hasMain then call as400Escape "CPF3CE4", "Module" entry~qualified "has no program entry."
  brought = .directory~new; all = .directory~new
  do m over modules
    do x over m~parts~procedures
      n = x["NAME"]; if x["EXPORT"] then do; if brought[n] \== .nil then call as400Escape "CPD5D03", "Symbol" n "is exported by" brought[n]~qualified "and by" m~qualified"."; brought[n] = m; end
      if all[n] \== .nil then call as400Escape "ALC0094", "Procedure" n "is in" all[n]~qualified "and in" m~qualified". Two of one name in one program are not modelled, also when they are not exported."; all[n] = m
    end
  end
  do m over modules; do i over m~parts~imports
    n = i["PROC"]; if brought[n] == .nil then if .As400Descriptors~knows(n) then iterate          /* the system has it */
    if brought[n] == .nil then do; t = "Definition not found for symbol '"n"', which" m~qualified "takes."; if all[n~upper] \== .nil then t = t all[n~upper]~qualified "has a procedure" n~upper": it needs EXPORT, and names are compared letter by letter."; else if n \== n~upper then t = t "Of the C runtime library only open, read, write, lseek and close are here."; call as400Escape "CPD5D02", t; end
    if i["NAME"] \== n then call as400Escape "ALC0094", "Prototype" i["NAME"] "of" m~qualified "has another name than its procedure" n"; that is not modelled."
  end; end
  lines = entry~lines~section(1)
  do m over modules
    if m == entry then iterate; x = m~parts
    if x~hasMain then call as400Escape "ALC0094", m~qualified "has a program entry of its own, and is not the entry module; that is not modelled."
    if x~globals~items > 0 then call as400Escape "ALC0094", m~qualified "defines" x~globals[1][1] "outside of its procedures (line" x~globals[1][2]"). In a bound program that is its own; here it would be the same as in" entry~name", so it is refused."
    do r over x~prototypes; if r["PGM"] then call as400Escape "ALC0094", m~qualified "calls program prototype" r["NAME"]"; only the entry module can do that here."; end
    do r over x~procedures; lines~append("//" m~name); do i = r["FIRST"] to r["LAST"]; lines~append(m~lines[i]); end; end
  end
  self~compile(job, p["PGM"], "ibm-rpgle", lines, p["TEXT"], .true)
::method do_dltmod
  use strict arg job, p
  self~delete(job, p["MODULE"], "*MODULE")
::method do_dspmod
  use strict arg job, p
  job~show(self~find(job, p["MODULE"], "*MODULE")~describe)
