/* As400S36.cls - the System/36 environment of a job: procedures of OCL, run by the commands and objects that are here.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * It is no second machine.  A procedure is a member of a source file QS36PRC, a FILE statement is an override and a lock, LOAD
 * and RUN are a CALL, LOCAL is the *LDA.  Nobody meets it who does not type STRS36 or STRS36PRC.
 * The rules are those of IBM's System/36 Environment Reference, SC41-4731-00 ("Ref"), and Programming, SC41-4730-00 ("Prog");
 * the pages stand at the methods.  No text of the books is here, and nothing was compared with a real machine.
 * What is not modelled stops the procedure and is named.  A statement that is passed over could post to the wrong file.
 * No thread waits: when a program waits at its screen, the procedure stands still behind its RUN, and As400Job~goOn goes on with it. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Logical.cls"
::requires "As400Emulator.cls"
::requires "As400Types.cls"

::class As400S36Module public mixinclass As400Module
::method module_lastChanged class
  return "2026-12-28"
::method module_lastChanged
  return "2026-12-28"

/* ---- the commands ---- */
::class As400S36Commands public mixinclass Object
::method s36Of private                     /* the environment of a job, made at its first use */
  use strict arg job
  if job~run \== .nil then call as400Escape "ALC0366", "A program is under way in this job."
  if job~s36 == .nil then job~s36 = .As400S36~new(job)
  return job~s36
::method do_strs36
  use strict arg job, p
  e = self~s36Of(job); if e~active then call as400Escape "ALC0366", "The System/36 environment is started already."
  e~enter; job~localData~value = ""        /* Prog 2-2: blanked by STRS36 and by ENDS36, not by STRS36PRC */
  job~complete("The System/36 environment is started. Files library" e~filesLibrary~name"; ENDS36 ends it.")
::method do_ends36
  use strict arg job, p
  e = self~s36Of(job); if \e~active | e~busy then call as400Escape "ALC0366", "ENDS36 is for the command line, after STRS36."
  e~leave; job~localData~value = ""; job~complete("The System/36 environment is ended.")
::method do_strs36prc
  use strict arg job, p
  e = self~s36Of(job); if e~busy then call as400Escape "ALC0366", "In a procedure another one is called by its name, not by STRS36PRC."
  l = .nil; if p["CURLIB"] \== "*SAME" then do; l = job~libraryNamed(p["CURLIB"]); l~require(job, "*EXECUTE"); end
  e~startFrom(p["PRC"], p["PARM"], l)
::method do_dsps36
  use strict arg job, p
  e = job~s36; active = .false; if e \== .nil then active = e~active
  if \active then do; job~show("The System/36 environment is not started: STRS36."); return; end
  job~show(e~describe)

/* ---- a procedure under way ---- */
::class As400S36Procedure public inherit As400S36Module
::attribute name get
::attribute library get
::attribute at                             /* the statement that is done now, 0 before the first */
::attribute branch                         /* the last IF: T, F, or "" when an ELSE has none before it */
::attribute kept                           /* the libraries as they were when it began */
::method init
  expose name library statements values
  use strict arg name, library, lines, values
  self~at = 0; self~branch = ""; self~kept = .nil; statements = self~joined(lines)
/* Lines that belong together: + at the end (Ref 2-7), a comma behind the last keyword parameter (Ref 5-4) */
::method joined private
  use strict arg lines
  out = .array~new; i = 1; n = lines~items
  do while i <= n
    first = i; t = self~plus(lines, i); i = t[2]; t = t[1]
    do while i <= n
      if \s36GoesOn(t) then leave; if lines[i]~left(2) \== "//" then leave
      x = self~plus(lines, i); i = x[2]; t = s36UpTo(t) || x[1]~substr(3)~strip("L")
    end
    out~append(.array~of(first, t))
  end
  return out
::method plus private                      /* -> the text, and the line behind it */
  use strict arg lines, i
  t = lines[i]~strip("T"); i += 1; if t~left(1) == "*" then return .array~of(t, i)
  do while t~right(1) == "+" & i <= lines~items; t = t~left(t~length - 1) || lines[i]~strip; i += 1; end
  return .array~of(t, i)
::method next                              /* the next statement, or .nil at the end */
  expose statements
  self~at += 1; if self~at > statements~items then return .nil; return statements[self~at][2]
::method where
  expose statements name library
  if self~at < 1 | self~at > statements~items then return "procedure" name "of" library
  t = statements[self~at][2]~space(1); if t~length > 60 then t = t~left(57)"..."
  return "procedure" name "of" library", line" statements[self~at][1]":" t
::method goTo                              /* Ref 3-52: from the next statement to the end, then from the first; .false when there is no such TAG */
  expose statements
  use strict arg label
  n = statements~items
  do k = 1 to n
    i = (self~at + k - 1) // n + 1; t = statements[i][2]; if t~left(2) \== "//" then iterate
    parse upper value t~substr(3) with verb tag .; if verb == "TAG" & tag == label then do; self~at = i; return .true; end
  end
  return .false
::method value                             /* a parameter, "" when it has none */
  expose values
  use strict arg n
  v = values[n]; if v == .nil then return ""; return v
::method put                               /* "" takes the value away */
  expose values
  use strict arg n, v
  if v == "" then values~remove(n); else values[n] = v
::method values
  expose values
  return values~copy
::method "values="
  expose values
  use strict arg new
  values = new~copy

/* a job step between LOAD and the end of its program */
::class As400S36Step public inherit As400S36Module
::attribute program get
::attribute files get                      /* .Array of As400S36File */
::attribute overrides                      /* those that the job had */
::attribute before                         /* the programs that were active before it */
::method init
  expose program files
  use strict arg program
  files = .array~new; self~overrides = .nil; self~before = .array~new

/* a FILE statement: where its file is looked for is settled when it is read (Ref 5-44), the file is taken at the RUN, or at once without LOAD */
::class As400S36File public inherit As400S36Module
::attribute name get
::attribute label get
::attribute disposition get
::attribute library get
::attribute searches get                   /* by the library list, and not in the files library */
::attribute file                           /* once it is taken */
::attribute lock
::method init
  expose name label disposition library searches
  use strict arg name, label, disposition, library, searches
  self~file = .nil; self~lock = ""

/* ---- the environment ---- */
::class As400S36 public inherit As400S36Module
::constant STATEMENTS 100000               /* so many a procedure may do: one that never ends would keep everybody else out */
::constant DISPOSITIONS "SHR *SHRUPD SHRMM *SHRUPD SHRMR *EXCLRD SHRRM *SHRRD SHRRR *SHRNUP"     /* Ref 5-29; without DISP nobody else has the file */
::constant OTHERS "ABEND ALLOCATE ATTR CHANGE COMM COMPILE DATE DEALLOC DEBUG EVOKE FORMS IMAGE INFOMSG JOBQ LOG MEMBER MENU MSG NOHALT OFF POWER PRINTER PROMPT REGION RESERVE SESSION SETDEV START STOP SYSLIST TIMERSET VARY WAIT WORKSTN PAUSE **"
::constant NOCONDITIONS "ACTIVE BLOCKS CONSOLE DATAI1 DATAT DSPLY ENABLED INQUIRY LISTDONE MRTMAX SECURITY VOLID"
::attribute active get                     /* by STRS36, until ENDS36 */
::attribute filesLibrary get               /* As400Library */
::method init
  expose job active frames step running early jobFiles returnCode count filesLibrary sessionFiles searches sessionSearches sessionLibrary later added keyboard present
  use strict arg job
  active = .false; present = .false; frames = .array~new; added = .array~new; self~clear; later = .directory~new
  filesLibrary = .nil; sessionFiles = .nil; sessionLibrary = .nil; searches = .false; sessionSearches = .false      /* Prog 3-5: the library list is not searched for files, unless somebody says so */
  keyboard = .As400S36Procedure~new("", "", .array~new, .directory~new)
::method clear private
  expose step running early jobFiles returnCode count
  step = .nil; running = .nil; early = .array~new; jobFiles = .array~new; returnCode = "0000"; count = 0
::method busy                              /* does a procedure or a step stand there? */
  expose frames running
  return frames~items > 0 | running \== .nil
::method enter                             /* STRS36: the two libraries, on the library list behind the current one (Prog 6-8) */
  expose active
  active = .true; self~prepare
::method prepare private
  expose job present filesLibrary sessionFiles added searches sessionSearches
  if present then return; s = job~system; present = .true
  do n over .array~of("#LIBRARY", "QS36F")
    l = s~library(n); if l == .nil then l = s~createLibrary(n, word("System Files", 1 + (n == "QS36F")) "library of the System/36 environment")
    if n == "QS36F" then filesLibrary = l
    if \job~libraryList~hasItem(l) then do; job~userList~insert(l, .nil); added~append(l); end
  end
  sessionFiles = filesLibrary; searches = .false; sessionSearches = .false
::method leave                             /* ENDS36: what it put on the library list goes */
  expose active present job added keyboard
  do l over added; job~userList~removeItem(l); end; added~empty; active = .false; present = .false; self~clear
  keyboard = .As400S36Procedure~new("", "", .array~new, .directory~new)
::method describe
  expose job filesLibrary sessionFiles searches
  return .array~of("System/36 environment of job" job, "Current library . . . :" job~currentLibrary~name, "Files library . . . . :" filesLibrary~name, "Library list for files:" word("no yes", 1 + searches), "Switches 1 to 8 . . . :" job~switches,,
   "Procedures are members of QS36PRC in the current library, #LIBRARY and the library list.")
/* ---- how a procedure begins ---- */
::method startFrom                         /* STRS36PRC */
  expose job
  use strict arg name, parameters, library
  self~prepare; was = job~currentLibrary; signal on syntax name wrong
  if library \== .nil then job~currentLibrary = library
  self~first(name, "", self~parametersOf(parameters, .nil), was); signal off syntax; self~go; return
wrong:
  c = condition("O"); job~currentLibrary = was; self~settleJob; raise syntax 93.900 array(as400Caught(c))
::method first private                     /* a first-level procedure, from the keyboard */
  expose sessionLibrary job
  use strict arg name, library, values, session = (job~currentLibrary)
  p = self~procedureNamed(name, library); if p == .nil then call as400Escape "ALC0362", self~missing(name)
  sessionLibrary = session; self~push(p, values, session); self~note("*CMD", name)
::method push private
  expose frames job filesLibrary searches
  use strict arg p, values, back = (job~currentLibrary)
  if frames~items >= 255 then call as400Escape "ALC0368", "More than 255 levels of procedures."
  p = .As400S36Procedure~new(p[1], p[2], p[3], values); p~kept = .array~of(back, filesLibrary, searches); frames~append(p)
::method pop private                       /* Ref 5-43, 5-54: the libraries are again what they were when it began */
  expose frames job searches
  k = frames~lastItem~kept; frames~delete(frames~items); job~currentLibrary = k[1]; self~filesFrom(k[2]); searches = k[3]
::method missing private
  use strict arg name
  if name~left(1) == "$" then return "There is no" name": it has the name of a utility program of IBM's, and those are not here."
  return "There is no procedure" name": QS36PRC of the current library, #LIBRARY and the library list were looked at. The procedures that IBM supplied are not here."
::method procedureNamed                    /* Ref 5-50: the library that is given or the current one, #LIBRARY, the library list -> .Array(name, library, lines), or .nil */
  expose job
  use strict arg name, library = ""
  name = name~strip~upper; if name == "" | name~length > 10 then return .nil
  first = job~currentLibrary; if library \== "" then first = job~libraryNamed(library)
  list = .array~of(first); l = job~system~library("#LIBRARY"); if l \== .nil then list~append(l); list~appendAll(job~libraryList)
  do l over list
    f = l~find("QS36PRC", "*FILE"); if \f~isA(.As400SourceFile) then iterate; m = f~member(name); if m == .nil then iterate
    l~require(job, "*EXECUTE"); f~require(job, "*USE"); return .array~of(name, l~name, m)
  end
  return .nil
/* ---- what a person types, after STRS36 ---- */
::method typed
  expose job keyboard running
  use strict arg text, limited
  t = text~strip; ocl = t~left(2) == "//"; parse value t with name rest; parse var name name "," library
  p = .nil; if \ocl & name~pos("/") = 0 & name~pos(":") = 0 then p = self~procedureNamed(name, library)
  if \ocl & p == .nil then do; job~perform(text, limited); return; end
  if limited then call as400Escape "CPD0032", "Procedures and OCL are not for the command line of" job~userName "(limited capabilities)."
  if \ocl then do; self~first(name, library, self~parametersOf(self~substitute(rest, keyboard), .nil)); self~go; return; end
  self~first36; signal on syntax name wrong
  self~statement(t, keyboard); signal off syntax; self~go; return
wrong:
  c = condition("O"); m = as400Caught(c); if self~busy then m = self~failed(m); raise syntax 93.900 array(m)
::method first36 private
  expose sessionLibrary job frames
  if frames~items = 0 then sessionLibrary = job~currentLibrary
/* ---- on and on, until a program waits or all is done ---- */
::method go
  expose job frames running count
  signal on syntax name wrong
  began = time("F"); numeric digits 20; seconds = job~system~callSeconds
  do forever
    if job~run \== .nil then return        /* it waits at its screen, at a data queue, or for the operator */
    self~settle
    if frames~items = 0 then leave
    if job~signedOff then do; do while frames~items > 0; self~pop; end; leave; end
    f = frames~lastItem; t = f~next; if t == .nil then do; self~pop; iterate; end
    count += 1; if count > self~STATEMENTS then call as400Escape "ALC0368", "More than" self~STATEMENTS "statements. Is there a loop that does not end?"
    if seconds > 0 then if (time("F") - began) / 1000000 > seconds then call as400Escape "ALC0003", "The procedure was ended after" seconds "seconds: that is all this machine gives one call."
    self~statement(t, f)
  end
  self~finish; return
wrong:
  c = condition("O"); raise syntax 93.900 array(self~failed(as400Caught(c)))
::method finish private                    /* the outermost procedure is over: what it had for the whole job goes, what it said for the session comes (Ref 5-43) */
  expose step active frames early jobFiles count job later filesLibrary sessionFiles searches sessionSearches keyboardStep
  if step \== .nil & keyboardStep \== .true then do; n = step~program~name; self~settleJob; call as400Escape "ALC0361", "The procedure ended between LOAD" n "and its RUN: the program did not run."; end
  if step == .nil & \(keyboardStep == .true) then do; do x over jobFiles; self~giveBack(x); end; jobFiles = .array~new; end
  count = 0
  if later["LIBRARY"] \== .nil then job~currentLibrary = later["LIBRARY"]
  if later["FILES"] \== .nil then do; self~filesFrom(later["FILES"]); sessionFiles = filesLibrary; end
  if later["SEARCHES"] \== .nil then do; searches = later["SEARCHES"]; sessionSearches = searches; end
  later~empty; if \active then self~leave
::method failed                            /* the message says where, and nothing is left half done */
  expose frames
  use strict arg m
  t = m~text; if frames~items > 0 then t = t "("frames~lastItem~where")"; self~settleJob
  return .As400Message~new(m~type, m~id, t, m~data)
::method settleJob                         /* everything is given up */
  expose frames early jobFiles active later step
  self~settle; do while frames~items > 0; self~pop; end
  all = early~section(1); all~appendAll(jobFiles); if step \== .nil then all~appendAll(step~files); do x over all; self~giveBack(x); end
  self~clear; later~empty; if \active then self~leave
::method note private                      /* the job log has the statements as they were done (Ref 2-9) */
  expose job
  use strict arg type, text
  job~log~append(.As400Message~new(type, "", as400Masked(text)))
/* ---- one statement ---- */
::method statement private
  expose job
  use strict arg text, f
  t = text~strip("T"); if t = "" | t~left(1) == "*" then return               /* a comment (Ref 3-7); an ELSE behind it still knows its IF: that is ours */
  ocl = t~left(2) == "//"; if ocl then t = t~substr(3); t = t~strip("L"); if t == "" then return
  parse value self~headOf(t, f) with verb "00"x rest; was = f~branch; f~branch = ""
  if ocl & verb~upper == "ELSE" then do                                       /* Ref 3-43: only right behind an IF that was not satisfied */
    self~inProcedure("ELSE", f); if was == "T" then f~branch = "T"; if was \== "F" then return
    parse value self~headOf(rest, f) with verb "00"x rest
  end
  self~carryOut(verb, rest, f, ocl, .false)
::method headOf private                    /* the first word with its values, before anybody asks what it is (Ref 2-20) -> word, 00, the rest as it is written */
  use strict arg t, f
  w = s36Cut(t~strip("L")); v = self~substitute(w[1], f); if v~pos(" ") = 0 then return v || "00"x || w[2]
  w2 = s36Cut(v~strip("L")); return w2[1] || "00"x || strip(w2[2] w[2])
::method carryOut private
  expose job
  use strict arg verb, rest, f, ocl, conditional
  u = verb~upper
  if ocl then do
    if wordPos(u, "IF IFT IFF") > 0 then do
      self~inProcedure(u, f); parse value self~headOf(rest, f) with condition "00"x rest
      if condition == "" then call as400Escape "ALC0361", u "has no condition."
      if self~holds(condition, f) = (u == "IFF") then do; f~branch = "F"; return; end
      f~branch = "T"; parse value self~headOf(rest, f) with verb "00"x rest; if verb == "" then call as400Escape "ALC0361", "There is no statement behind the condition" condition"."
      self~carryOut(verb, rest, f, .true, .true); return
    end
    if u == "EVALUATE" then do; self~evaluate(rest, f); return; end            /* each piece by itself: a later one sees what an earlier one did (Ref 3-46) */
    if u == "TAG" then do; self~inProcedure(u, f); return; end
    if u~left(1) == "*" & u~left(2) \== "**" then do; self~say(self~substitute(verb~substr(2) rest, f)~strip); return; end
    if u~left(2) == "**" then u = "**"
    if wordPos(u, self~OTHERS) > 0 then call as400Escape "ALC0360", "The statement //" u "is not modelled."
    known = wordPos(u, "GOTO RETURN CANCEL RESET LOAD RUN FILE LOCAL SWITCH LIBRARY FILELIB RUN400 INCLUDE") > 0
    if known then do; rest = self~substitute(rest, f); self~note("*CMD", "//" u rest); self~sendWith("OCL_"u, .array~of(rest, f)); return; end
  end
  rest = self~substitute(rest, f); parse var verb name "," library; self~note("*CMD", strip(copies("// ", ocl) || verb rest))
  if name~pos("/") = 0 & name~pos(":") = 0 then do
    p = self~procedureNamed(name, library); if p \== .nil then do; self~push(p, self~parametersOf(rest, f)); return; end
    if library \== "" | (ocl & \conditional) | (job~search(name~strip("L", "?"), "*CMD") == .nil & .As400Types~other(name) == .nil) then call as400Escape "ALC0362", self~missing(name~upper)
  end
  self~command(strip(verb rest))
::method inProcedure private
  expose keyboard
  use strict arg what, f
  if f == keyboard then call as400Escape "ALC0361", what "is for procedures, not for the command line."
::method command private                   /* a CL command (Ref 2-20) */
  expose job
  use strict arg text
  parse value text with w rest; if w~pos(":") > 1 & w~pos("(") = 0 then do; w = w~substr(w~pos(":") + 1); text = strip(w rest); w = text~word(1); end      /* A:CMD - a label says that it is no procedure */
  if w~left(1) == "?" then call as400Escape "ALC0364", w "asks for its parameters; in a procedure that is not modelled."
  n = w~substr(w~pos("/") + 1)~upper; if wordPos(n, "STRS36 ENDS36 STRS36PRC") > 0 then call as400Escape "ALC0366", n "is not for a procedure. A procedure is called by its name."
  job~perform(text)
::method say private                       /* // * (Ref 3-44) */
  expose job
  use strict arg text
  if text~left(1) \== "'" then call as400Escape "ALC0360", "// *" text": messages by their number are not modelled; the text stands in apostrophes."
  t = s36Text(text); self~note("*INFO", t)
  if job~kind == "BATCH" then do; m = .As400Message~new("*INFO", "", t); m~from = job~string; job~system~operatorQueue~send(m); end; else job~show(t)
/* ---- control ---- */
::method ocl_goto private
  use strict arg rest, f
  self~inProcedure("GOTO", f); l = rest~word(1)~upper
  if l == "" then call as400Escape "ALC0361", "GOTO has no label."; if \f~goTo(l) then call as400Escape "ALC0361", "There is no // TAG" l "in this procedure."
::method ocl_return private                /* Ref 3-55 */
  expose frames
  use strict arg rest, f
  self~inProcedure("RETURN", f); w = rest~word(1)~upper; if w == "*ALL" & frames~items > 1 then frames[frames~items - 1]~values = f~values; self~pop
::method ocl_cancel private                /* Ref 3-46: an abnormal end */
  use strict arg rest, f
  self~inProcedure("CANCEL", f); call as400Escape "ALC0365", "The procedure was canceled by // CANCEL."
::method ocl_reset private                 /* Ref 3-54: the procedure becomes the first one, and nobody comes back */
  expose frames
  use strict arg rest, f
  self~inProcedure("RESET", f); parse var rest n rest; parse var n n "," library; p = self~procedureNamed(n, library); if p == .nil then call as400Escape "ALC0362", self~missing(n~upper)
  v = self~parametersOf(rest, f); do while frames~items > 0; self~pop; end; self~push(p, v)
::method ocl_include private               /* Ref 5-49 */
  use strict arg rest, f
  parse var rest n rest; parse var n n "," library; p = self~procedureNamed(n, library); if p == .nil then call as400Escape "ALC0362", self~missing(n~upper)
  self~first36; self~push(p, self~parametersOf(rest, f))
::method ocl_run400 private                /* Ref 5-83 */
  expose step
  use strict arg rest, f
  if step \== .nil then call as400Escape "ALC0361", "RUN400 does not stand between LOAD and RUN."
  k = self~keywords("RUN400", rest, "CMD"); if k["CMD"] == .nil then call as400Escape "ALC0361", "RUN400 needs CMD-'command'."; self~command(k["CMD"])
/* ---- the libraries ---- */
::method ocl_library private               /* Ref 5-54 */
  expose job step later keyboard
  use strict arg rest, f
  if step \== .nil then call as400Escape "ALC0361", "LIBRARY does not stand between LOAD and RUN."
  k = self~keywords("LIBRARY", rest, "NAME SESSION"); n = k["NAME"]; if n == .nil then call as400Escape "ALC0361", "LIBRARY needs NAME-."
  if n == "0" then n = "#LIBRARY"; l = job~libraryNamed(n); l~require(job, "*EXECUTE")
  if self~yes(k, "SESSION") & f \== keyboard then later["LIBRARY"] = l; else job~currentLibrary = l
::method ocl_filelib private               /* Ref 5-43 */
  expose job later keyboard searches sessionFiles sessionSearches filesLibrary
  use strict arg rest, f
  k = self~keywords("FILELIB", rest, "NAME LIBL SESSION"); n = k["NAME"]; if n == .nil & k["LIBL"] == .nil then call as400Escape "ALC0361", "FILELIB needs NAME- or LIBL-."
  l = .nil; if n \== .nil then do; if n == "0" then n = "QS36F"; l = job~libraryNamed(n); l~require(job, "*EXECUTE"); end; y = self~yes(k, "LIBL")
  if self~yes(k, "SESSION") & f \== keyboard then do; if l \== .nil then later["FILES"] = l; if k["LIBL"] \== .nil then later["SEARCHES"] = y; return; end
  if l \== .nil then self~filesFrom(l); if k["LIBL"] \== .nil then searches = y
  if f == keyboard then do; sessionFiles = filesLibrary; sessionSearches = searches; end
::method filesFrom private                 /* the new files library stands on the library list where the one before it stood (Ref 5-45) */
  expose filesLibrary added job
  use strict arg l
  if l == filesLibrary then return; list = job~userList; at = 0; k = added~index(filesLibrary)
  if k \== .nil then do; at = list~index(filesLibrary); if at \== .nil then list~delete(at); else at = 0; added~delete(k); end
  filesLibrary = l; if job~libraryList~hasItem(l) then return
  if at > 1 then list~insert(l, at - 1); else list~insert(l, .nil); added~append(l)
/* ---- the job step ---- */
::method ocl_load private                  /* Ref 5-55 */
  expose job step keyboard keyboardStep
  use strict arg rest, f
  if step \== .nil then call as400Escape "ALC0361", "LOAD" step~program~name "has no RUN yet."
  parse upper value rest~word(1) with n "," library; if n == "" then call as400Escape "ALC0361", "LOAD names no program."
  first = job~currentLibrary; if library \== "" then first = job~libraryNamed(library)
  o = first~find(n, "*PGM"); if o == .nil then o = job~system~library("#LIBRARY")~find(n, "*PGM"); if o == .nil then o = job~search(n, "*PGM")
  if o == .nil then do; t = "LOAD: there is no program" n "in" first~name", #LIBRARY and the library list."; if n~left(1) == "$" | n~left(1) == "#" then t = t "The utility programs of IBM's are not here."; call as400Escape "ALC0362", t; end
  if \o~isA(.As400Program) then call as400Escape "ALC0360", o~qualified "is a program of the platform itself: CALL it."
  o~library~require(job, "*EXECUTE"); o~require(job, "*OBJOPR *EXECUTE"); step = .As400S36Step~new(o); keyboardStep = f == keyboard
::method ocl_file private                  /* Ref 5-25 */
  expose job step early jobFiles filesLibrary searches
  use strict arg rest, f
  k = self~keywords("FILE", rest, "NAME UNIT LABEL RECORDS BLOCKS LOCATION RETAIN DATE DISP JOB WAIT EXTEND DFILE BYPASS DUPKEYS DBLOCK IBLOCK STORINDX")
  n = k["NAME"]; if n == .nil then call as400Escape "ALC0361", "FILE needs NAME-."; n = n~upper; label = n; if k["LABEL"] \== .nil then label = k["LABEL"]~upper
  if n~length > 8 | label~length > 8 then call as400Escape "ALC0361", "NAME and LABEL have up to 8 characters."
  if k["UNIT"] \== .nil then if k["UNIT"]~upper \== "F1" then call as400Escape "ALC0360", "UNIT-"k["UNIT"]": there is no diskette and no tape here."
  if k["RETAIN"] \== .nil then if k["RETAIN"]~upper \== "T" then call as400Escape "ALC0360", "RETAIN-"k["RETAIN"]": job files and scratch files are not modelled; the file" label "would stay."
  do x over .array~of("DATE", "WAIT"); if k[x] \== .nil then call as400Escape "ALC0360", x"-"k[x] "in a FILE statement is not modelled."; end
  do x over .array~of("BYPASS", "DUPKEYS"); if self~yes(k, x) then call as400Escape "ALC0360", x"-YES in a FILE statement is not modelled."; end
  do x over .array~of("RECORDS", "BLOCKS"); if k[x] \== .nil then if \k[x]~datatype("W") then call as400Escape "ALC0361", x"-"k[x]": a number."; end
  if k["RECORDS"] \== .nil & k["BLOCKS"] \== .nil then call as400Escape "ALC0361", "FILE has RECORDS or BLOCKS, not both."
  d = ""; if k["DISP"] \== .nil then d = k["DISP"]~upper; if wordPos(d, "NEW OLD") > 0 then call as400Escape "ALC0360", "DISP-"d": a file that is made or written over by a step is not modelled. CLRPFM empties one, CRTPF makes one."
  if d \== "" & self~DISPOSITIONS~wordPos(d) // 2 = 0 then call as400Escape "ALC0361", "DISP-"d": SHR, SHRMM, SHRMR, SHRRM or SHRRR."
  x = .As400S36File~new(n, label, d, filesLibrary, searches)
  if step \== .nil then do
    if k["JOB"] \== .nil then if self~yes(k, "JOB") then call as400Escape "ALC0361", "JOB-YES does not stand between LOAD and RUN."
    self~single(step~files, x); step~files~append(x); return
  end
  if self~yes(k, "JOB") then do; self~single(jobFiles, x); self~take(x); jobFiles~append(x); end; else do; self~single(early, x); self~take(x); early~append(x); end
::method single private
  use strict arg list, x
  do y over list; if y~name == x~name then call as400Escape "ALC0361", "There are two FILE statements for" x~name"."; end
::method ocl_run private                   /* Ref 5-83 */
  expose job step early jobFiles returnCode running keyboardStep
  use strict arg rest, f
  if step == .nil then call as400Escape "ALC0361", "RUN has no LOAD."
  job~forget(step~program)                 /* a step begins anew, also when somebody called the program before and it is still active */
  all = early~section(1); all~appendAll(step~files)
  do x over jobFiles
    y = .nil; do z over all; if z~name == x~name then y = z; end; if y == .nil then do; all~append(x); iterate; end
    if y~label \== x~label then call as400Escape "ALC0361", "FILE" x~name "has LABEL-" || x~label "for the whole job, and LABEL-"y~label "here."      /* Ref 5-30 */
  end
  do x over all; if x~file == .nil then self~take(x); end
  self~fits(step~program, all)
  s = step; step = .nil; keyboardStep = .false; s~files~empty; do x over all; if \jobFiles~hasItem(x) then s~files~append(x); end; early = .array~new
  s~overrides = job~overrides~copy; s~before = job~activePrograms; do x over all; job~override(x~name, x~file); end
  returnCode = "0000"; running = s; job~call(s~program, .array~new)
/* What a program does with its files, before it does it.  A program that writes from the beginning of a file that has records would write behind
   them here, and on the System/36 only DISP-OLD let it: so it is refused.  Every disk file has its FILE statement (Ref 5-25). */
::method fits private
  use strict arg program, all
  do u over s36DiskFiles(program)
    x = .nil; do y over all; if y~name == u[1] then x = y; end
    if x == .nil then call as400Escape "ALC0363", program~qualified "uses the file" u[1]", and there is no FILE statement for it."
    writes = u[2] \== "I" | u[3]
    if writes & wordPos(x~disposition, "SHRRM SHRRR") > 0 then call as400Escape "ALC0367", program~qualified "writes to" u[1]", and DISP-" || x~disposition "says that it only reads."
    if u[2] == "O" & \u[3] then if x~file~rows~items > 0 then call as400Escape "ALC0367", program~qualified "writes" u[1] "from its beginning, and" x~file~qualified "has records. CLRPFM empties it; ADD in the program's F line writes behind them."
  end
::method take private                      /* the file, and nobody else in the way */
  expose job
  use strict arg x
  if x~searches then o = job~search(x~label, "*FILE"); else o = x~library~find(x~label, "*FILE")
  where = "in the files library" x~library~name; if x~searches then where = "on the library list"
  if o == .nil then call as400Escape "ALC0363", "FILE" x~name": there is no file" x~label where". A step does not make one here: CRTPF FILE(" || x~library~name"/" || x~label") RCDLEN(length)."
  if \o~isA(.As400PhysicalFile) then call as400Escape "ALC0363", "FILE" x~name":" o~qualified "is no database file."
  o~library~require(job, "*EXECUTE"); o~require(job, "*OBJOPR"); s = "*EXCL"; if x~disposition \== "" then s = self~DISPOSITIONS~word(self~DISPOSITIONS~wordPos(x~disposition) + 1)
  job~system~locks~take(job, o, s, "ALCOBJ"); x~file = o; x~lock = s
::method giveBack private
  expose job
  use strict arg x
  if x~file \== .nil then ignore = job~system~locks~give(job, x~file, x~lock, "ALCOBJ"); x~file = .nil
::method settle private                    /* the step is over: its files, its overrides, and its programs that returned with LR off */
  expose job running
  if running == .nil then return; s = running; running = .nil
  o = job~overrides; o~empty; do n over s~overrides~allIndexes; o[n] = s~overrides[n]; end
  job~endStep(s~before); do x over s~files; self~giveBack(x); end
/* ---- *LDA and switches ---- */
::method ocl_local private                 /* Ref 5-56: 512 characters */
  expose job
  use strict arg rest, f
  k = self~keywords("LOCAL", rest, "OFFSET DATA BLANK AREA"); at = 1; if k["OFFSET"] \== .nil then at = k["OFFSET"]
  if k["AREA"] \== .nil then if k["AREA"]~upper \== "USER" then call as400Escape "ALC0360", "AREA-"k["AREA"]": only the user's local data area is here."
  if k["DATA"] == .nil & k["BLANK"] == .nil & k["AREA"] == .nil then call as400Escape "ALC0361", "LOCAL needs DATA or BLANK."
  if \at~datatype("W") then call as400Escape "ALC0361", "OFFSET-"at": 1 to 512."; if at < 1 | at > 512 then call as400Escape "ALC0361", "OFFSET-"at": 1 to 512."
  n = k["BLANK"]; if n \== .nil then do
    if n~upper == "*ALL" then n = 513 - at; if \n~datatype("W") then call as400Escape "ALC0361", "BLANK-"n": a number, or *ALL."
    if n < 1 | at + n > 513 then call as400Escape "ALC0361", "BLANK-"n "from" at": the local data area has 512 characters."
  end
  d = k["DATA"]; if d \== .nil then if at + d~length > 513 then call as400Escape "ALC0361", "DATA of" d~length "characters from" at": the local data area has 512."
  if n \== .nil then job~localData~change(at, n, ""); if d \== .nil then if d \== "" then job~localData~change(at, d~length, d)
::method ocl_switch private                /* Ref 5-97 */
  expose job
  use strict arg rest, f
  w = self~eight(rest~word(1)~upper); t = ""; do i = 1 to 8; c = w~substr(i, 1); if c == "X" then c = job~switches~substr(i, 1); t = t || c; end; job~switches = t
::method eight private
  use strict arg w
  if w~length \= 8 | w~verify("01X") > 0 then call as400Escape "ALC0361", "'"w"': the switches are eight characters, each 0, 1 or X."; return w
/* ---- keyword parameters: KEY-value,KEY-value up to the first blank (Ref 5-3) ---- */
::method keywords private
  use strict arg verb, text, allowed
  out = .directory~new; t = s36Cut(text~strip("L"))[1]; if t~right(1) == "," then call as400Escape "ALC0361", verb "goes on behind its last comma, and the next line does not begin with //."
  do e over s36Pieces(t, ",")
    if e == "" then iterate; p = e~pos("-"); if p < 2 then call as400Escape "ALC0361", verb": '"e"' is no KEYWORD-value."
    k = e~left(p - 1)~upper; v = e~substr(p + 1); if wordPos(k, allowed) = 0 then call as400Escape "ALC0361", verb "has no parameter" k"."
    if v == "" then iterate                                                   /* a keyword without a value does not count */
    if out[k] \== .nil then call as400Escape "ALC0361", verb":" k "is given twice."
    if wordPos(k, "DATA CMD") > 0 & v~left(1) \== "'" then call as400Escape "ALC0361", verb":" k "stands in apostrophes."
    out[k] = s36Text(v)
  end
  return out
::method yes private
  use strict arg k, name
  v = k[name]; if v == .nil then return .false; v = v~upper; if wordPos(v, "YES NO") = 0 then call as400Escape "ALC0361", name"-"v": YES or NO."; return v == "YES"
::method parametersOf private              /* Ref 5-2: up to 64, at commas; one with blanks or commas in apostrophes; *ALL: those of this procedure */
  use strict arg text, f
  out = .directory~new; t = text~strip("L"); if t == "" then return out
  if t~word(1)~upper == "*ALL" & f \== .nil then if f~name \== "" then return f~values
  n = 1; i = 1; size = t~length
  do while i <= size
    if t~substr(i, 1) == "'" then do
      v = ""; i += 1; open = .true
      do while i <= size; c = t~substr(i, 1); if c == "'" then do; if t~substr(i + 1, 1) == "'" then i += 1; else do; open = .false; i += 1; leave; end; end; v = v || c; i += 1; end
      if open then call as400Escape "ALC0361", "Parameter" n "has no apostrophe at its end."
    end
    else do; e = t~verify(" ,", "M", i); if e = 0 then e = size + 1; v = t~substr(i, e - i); i = e; end
    if n > 64 then call as400Escape "ALC0361", "A procedure has up to 64 parameters."; if v~length > 128 then call as400Escape "ALC0361", "Parameter" n "has more than 128 characters."
    if v \== "" then out[n] = v; if t~substr(i, 1) \== "," then leave; i += 1; n += 1
  end
  return out
/* ---- values in a statement (Ref 3-7 to 3-25).  A value that comes in is not looked through again ---- */
::method substitute
  use strict arg text, f
  if text~pos("?") = 0 then return text; return self~through(text, 1, f, .false)[1]
::method through private                   /* -> the text and the place behind it; inside: up to '? */
  use strict arg t, i, f, inside
  out = ""; size = t~length
  do while i <= size
    c = t~substr(i, 1); if inside & c == "'" & t~substr(i + 1, 1) == "?" then return .array~of(out, i + 2)
    if c == "?" then do; e = self~expression(t, i + 1, f); if e \== .nil then do; out = out || e[1]; i = e[2]; iterate; end; end
    out = out || c; i += 1
  end
  if inside then call as400Escape "ALC0361", "A substitution expression has no '? at its end:" t
  return .array~of(out, i)
::method expression private                /* what stands behind a question mark -> its value and the place behind it, or .nil: it is only a question mark */
  expose job filesLibrary sessionFiles sessionLibrary later returnCode frames
  use strict arg t, i, f
  k = t~verify("0123456789", , i); if k = 0 then k = t~length + 1
  if k > i then do                                                            /* ?n? and its kin */
    n = t~substr(i, k - i); if n < 1 | n > 64 then call as400Escape "ALC0361", "?"n": a parameter is 1 to 64."; n = n~format; c = t~substr(k, 1)~upper; v = f~value(n)
    if c == "?" then return .array~of(v, k + 1)
    if c == "'" then do; x = self~through(t, k + 1, f, .true); if v == "" then do; v = x[1]; f~put(n, v); end; return .array~of(v, x[2]); end
    if wordPos(c, "T F") > 0 & t~substr(k + 1, 1) == "'" then do; x = self~through(t, k + 2, f, .true); if c == "F" then do; v = x[1]; f~put(n, v); end; else if v == "" then v = x[1]; return .array~of(v, x[2]); end
    if c == "R" & t~substr(k + 1, 1) == "?" then e = k + 2; else if c == "R" & t~substr(k + 1, 1) == "'" then e = self~through(t, k + 2, f, .true)[2]; else e = 0
    if e > 0 then do; if v \== "" then return .array~of(v, e); call as400Escape "ALC0364", "Parameter" n "is missing. The procedure cannot ask for it here: give it when you call the procedure."; end
    call as400Escape "ALC0361", "'?" || t~substr(i, min(12, t~length - i + 1)) || "' is no substitution expression."
  end
  u = t~substr(i)~upper
  do w over .array~of("CLIB", "DATEFMT", "DATE", "FLIB", "SFLIB", "PROC", "SLIB", "TIME", "USER", "CD")
    if \u~abbrev(w"?") then iterate; e = i + w~length + 1
    select case w
      when "CLIB" then v = job~currentLibrary~name
      when "DATEFMT" then v = job~system~value("QDATFMT")
      when "DATE" then do; parse value job~date with y 3 m 5 d; select case job~system~value("QDATFMT"); when "YMD" then v = y || m || d; when "DMY" then v = d || m || y; otherwise v = m || d || y; end; end
      when "FLIB" then v = filesLibrary~name
      when "SFLIB" then do; v = sessionFiles~name; if later["FILES"] \== .nil then v = later["FILES"]~name; end
      when "PROC" then do; v = ""; if frames~items > 0 then v = frames[1]~name; end
      when "SLIB" then do; v = job~currentLibrary~name; if frames~items > 0 then v = sessionLibrary~name; end
      when "TIME" then v = time("N")~changeStr(":", "")
      when "USER" then v = job~userName
      otherwise v = returnCode
    end
    return .array~of(v, e)
  end
  if u~left(1) == "C" then do                                                 /* ?Cn? ?C'value'? */
    if u~substr(2, 1) == "'" then do; x = self~through(t, i + 2, f, .true); return .array~of(x[1]~length~right(3, "0"), x[2]); end
    parse value u~substr(2) with n "?" +0 q +1; if q == "?" & n~datatype("W") then if n >= 1 & n <= 64 then return .array~of(f~value(n~format)~length~right(3, "0"), i + n~length + 2)
  end
  if u~left(2) == "L'" then do                                                /* ?L'position,length'? */
    x = self~through(t, i + 2, f, .true); parse value x[1] with a "," n; if \a~datatype("W") | \n~datatype("W") then call as400Escape "ALC0361", "?L'" || x[1]"'?: position and length."
    if a < 1 | n < 1 | a + n > 513 then call as400Escape "ALC0361", "?L'" || x[1]"'?: the local data area has 512 characters."; return .array~of(job~localData~value(a, n)~strip("T"), x[2])
  end
  if u~left(2) == "F'" then do                                                /* ?F'A,name'?: how many records; 0 when there is no such file */
    x = self~through(t, i + 2, f, .true); parse upper value x[1] with what "," n "," d; if what \== "A" | d \== "" then call as400Escape "ALC0360", "?F'" || x[1]"'?: only ?F'A,name'?, the number of records, is modelled."
    o = self~fileNamed(n); v = 0; if o~isA(.As400PhysicalFile) then do; o~require(job, "*OBJOPR"); v = min(o~rows~items, 16777215); end; return .array~of(v~right(8, "0"), x[2])
  end
  do w over .array~of("DEV", "MENU", "MSGID", "PRINTER", "SYSLIST", "VOLID", "WS", "R", "M")
    if u~abbrev(w"?") | u~abbrev(w"'") | (w == "M" & u~substr(2, 4)~datatype("W") & u~substr(2, 4)~verify("0123456789") = 0) then do
      if w == "R" then call as400Escape "ALC0364", "?R? asks the operator; a procedure cannot ask here. Give the value as a parameter."; call as400Escape "ALC0360", "The substitution expression ?"w "is not modelled."; end
  end
  return .nil
::method fileNamed private                 /* as FILE looks for it, now */
  expose job searches filesLibrary
  use strict arg n
  if searches then return job~search(n, "*FILE"); return filesLibrary~find(n, "*FILE")
/* ---- conditions (Ref 3-25 to 3-42) ---- */
::method holds private
  expose job searches
  use strict arg c, f
  at = 0; quote = .false; do i = 1 to c~length; x = c~substr(i, 1); if x == "'" then quote = \quote; if \quote & "=/>"~pos(x) > 0 then do; at = i; leave; end; end
  p = c~pos("-"); k = ""; if p > 1 & (at = 0 | p < at) then k = c~left(p - 1)~upper; v = c~substr(p + 1)
  if k~left(6) == "SWITCH" & k~length = 7 then do
    n = k~right(1); if n~verify("12345678") > 0 | wordPos(v, "0 1") = 0 then call as400Escape "ALC0361", c": SWITCH1 to SWITCH8, 0 or 1."; return job~switches~substr(n, 1) == v
  end
  if wordPos(k, self~NOCONDITIONS) > 0 then call as400Escape "ALC0360", "The condition" k "is not modelled."
  select case k
    when "SWITCH" then do; w = self~eight(v~upper); do i = 1 to 8; x = w~substr(i, 1); if x \== "X" & x \== job~switches~substr(i, 1) then return .false; end; return .true; end
    when "JOBQ", "EVOKED", "FILELIBL" then do; v = v~upper; if wordPos(v, "YES NO") = 0 then call as400Escape "ALC0361", c": YES or NO."; is = .false; if k == "JOBQ" then is = job~kind == "BATCH"; if k == "FILELIBL" then is = searches; return is = (v == "YES"); end
    when "DATAF1" then do
      parse upper value s36Text(v) with n "," d "," x; if n == "" | x \== "" then call as400Escape "ALC0361", c": DATAF1-name or DATAF1-'name,ALL'."
      if d == "" then return self~fileNamed(n) \== .nil | job~system~library(n) \== .nil
      if d \== "ALL" then call as400Escape "ALC0360", c": files with several dates are not modelled."
      do l over job~system~libraries; if l~name~abbrev(n) then return .true; end
      list = .array~of(self~filesNow); if searches then list = job~libraryList; do l over list; do o over l~objects("*FILE"); if o~name~abbrev(n) then return .true; end; end; return .false
    end
    when "PROC", "SOURCE", "LOAD", "SUBR" then do                             /* the library that is named or #LIBRARY, and never the library list (Prog 6-9) */
      parse upper value s36Text(v) with n "," library; if n == "" then call as400Escape "ALC0361", c": it names nothing."; if library == "" then library = "#LIBRARY"; l = job~libraryNamed(library)
      if wordPos(k, "LOAD SUBR") > 0 then return l~find(n, "*PGM") \== .nil; o = l~find(word("QS36PRC QS36SRC", 1 + (k == "SOURCE")), "*FILE"); if \o~isA(.As400SourceFile) then return .false; return o~member(n) \== .nil
    end
    otherwise nop
  end
  if at = 0 then call as400Escape "ALC0361", "'"c"' is no condition that is known here."
  return self~compared(c~left(at - 1), c~substr(at, 1), c~substr(at + 1))
::method filesNow private
  expose filesLibrary
  return filesLibrary
::method compared private                  /* Ref 3-40: numbers when both are digits without apostrophes, else characters, in the order of EBCDIC */
  use strict arg a, op, b
  numeric digits 140; n = 0
  do x over .array~of(a, b); if x~left(1) == "'" | x == "" then iterate; y = x; signed = "+-"~pos(x~left(1)) > 0; if signed then y = x~substr(2)
    if y \== "" & y~verify("0123456789") = 0 then n += 1; else if signed then call as400Escape "ALC0361", x": a sign stands before digits; characters stand in apostrophes."; end
  if n = 2 then do; if op == ">" then return a > b; return a = b; end
  a = s36Text(a); b = s36Text(b); size = max(a~length, b~length); if op \== ">" then return a~left(size) == b~left(size)
  return toEbcdic(a~left(size))~compareTo(toEbcdic(b~left(size))) > 0
/* ---- EVALUATE (Ref 3-46): what is no assignment is a comment ---- */
::method evaluate private
  expose returnCode
  use strict arg rest, f
  t = rest~strip("L")
  do while t \== ""
    x = s36Cut(t); t = x[2]~strip("L"); e = s36Cut(self~substitute(x[1], f))[1]; p = e~pos("="); if p < 2 then iterate
    left = e~left(p - 1)~upper; v = e~substr(p + 1)
    if left == "CD" then do; if v~length \= 4 | v~verify("0123456789") > 0 then call as400Escape "ALC0361", "CD="v": four digits."; returnCode = v; iterate; end
    parse var left "P" +0 c +1 n "," size; if c \== "P" | left~left(1) \== "P" then iterate; if \n~datatype("W") then iterate; if n < 1 | n > 64 then call as400Escape "ALC0361", left": a parameter is 1 to 64."
    if size \== "" then do; if \size~datatype("W") then call as400Escape "ALC0361", left": a length is 1 to 15."; if size < 1 | size > 15 then call as400Escape "ALC0361", left": a length is 1 to 15."; end
    isNumber = v \== "" & v~left(1) \== "'" & v~verify("0123456789+-*/()") = 0 & v~verify("0123456789", "M") > 0
    if isNumber then do; v = .As400S36Sum~new(v)~result; if size \== "" then do; d = v~abs; if d~length >= size then v = d~right(size); else if v < 0 then v = "-"d~right(size - 1, "0"); else v = d~right(size, "0"); end; end
    else do; v = s36Text(v); if v~length > 128 then call as400Escape "ALC0361", "A parameter has up to 128 characters."; end
    f~put(n~format, v)
  end

/* whole numbers with + - * / and brackets; a division drops its remainder */
::class As400S36Sum public inherit As400S36Module
::method init
  expose t at
  use strict arg t
  at = 1
::method result
  expose t at
  numeric digits 40; v = self~sum; if at <= t~length then self~wrong; return v % 1
::method wrong private
  expose t
  call as400Escape "ALC0361", "'"t"' cannot be reckoned."
::method sum private
  expose t at
  numeric digits 40; v = self~product; do forever; c = t~substr(at, 1); if c \== "+" & c \== "-" then return v; at += 1; w = self~product; if c == "+" then v = v + w; else v = v - w; v = self~small(v); end
::method product private
  expose t at
  numeric digits 40; v = self~number
  do forever; c = t~substr(at, 1); if c \== "*" & c \== "/" then return v; at += 1; w = self~number
    if c == "*" then v = v * w; else do; if w = 0 then call as400Escape "ALC0361", "'"t"' divides by zero."; v = v % w; end; v = self~small(v); end
::method number private
  expose t at
  numeric digits 40; c = t~substr(at, 1)
  if c == "-" | c == "+" then do; at += 1; v = self~number; if c == "-" then v = -v; return v; end
  if c == "(" then do; at += 1; v = self~sum; if t~substr(at, 1) \== ")" then self~wrong; at += 1; return v; end
  e = t~verify("0123456789", , at); if e = 0 then e = t~length + 1; if e <= at then self~wrong; v = t~substr(at, e - at); at = e; return self~small(v)
::method small private                     /* Ref 3-50: 15 digits.  IBM's result is not predictable beyond; here it is refused */
  expose t
  use strict arg v
  numeric digits 40; if v~abs >= 1E15 then call as400Escape "ALC0361", "'"t"' has more than 15 digits."; return v

/* ---- text ---- */
::routine s36Cut                           /* at the first blank outside of apostrophes -> .Array(what is before it, what is behind it) */
  use strict arg t
  quote = .false; do i = 1 to t~length; c = t~substr(i, 1); if c == "'" then quote = \quote; else if c == " " & \quote then return .array~of(t~left(i - 1), t~substr(i + 1)~strip("L")); end
  return .array~of(t, "")
::routine s36Pieces                        /* at a character outside of apostrophes */
  use strict arg t, at
  out = .array~new; quote = .false; x = ""; do c over t~makeArray(""); if c == "'" then quote = \quote; if c == at & \quote then do; out~append(x); x = ""; iterate; end; x = x || c; end
  if quote then call as400Escape "ALC0361", "An apostrophe is not closed:" t; out~append(x); return out
::routine s36Text                          /* without its apostrophes; behind the last one a blank and a comment may stand.  A value that brings an apostrophe of its own must not be cut off there */
  use strict arg t
  if t~left(1) \== "'" then return t; out = ""; i = 2
  do while i <= t~length; c = t~substr(i, 1); if c == "'" then do; if t~substr(i + 1, 1) \== "'" then do; if t~substr(i + 1, 1) == " " then return out; call as400Escape "ALC0361", "There is an apostrophe inside of" t": it is written twice."; end; i += 1; end; out = out || c; i += 1; end
  call as400Escape "ALC0361", "An apostrophe is not closed:" t
::routine s36Keyworded                     /* a statement with keyword parameters, also behind IF and ELSE -> the place where they begin, or 0 */
  use strict arg t
  if t~left(2) \== "//" then return 0; at = 3; skip = 0
  do forever
    at = t~verify(" ", , at); if at = 0 then return 0; w = s36Cut(t~substr(at))[1]; next = at + w~length
    if skip = 1 then do; skip = 0; at = next; iterate; end; u = w~upper
    if wordPos(u, "IF IFT IFF") > 0 then skip = 1; else if u \== "ELSE" then do; if wordPos(u, "FILE LOCAL LIBRARY FILELIB RUN400") = 0 then return 0; at = t~verify(" ", , next); return at; end
    at = next
  end
::routine s36GoesOn                        /* does a comma at the end of its parameters say so? */
  use strict arg t
  at = s36Keyworded(t); if at = 0 then return .false; return s36Cut(t~substr(at))[1]~right(1) == ","
::routine s36UpTo                          /* the statement without the comment behind that comma */
  use strict arg t
  at = s36Keyworded(t); return t~left(at - 1) || s36Cut(t~substr(at))[1]
/* The disk files in the F lines of an RPG program, also those that it describes itself -> .Array of .Array(name, I O or U, does it add) */
::routine s36DiskFiles
  use strict arg program
  out = .array~new; four = program~language == "ibm-rpgle"; if \four & program~language \== "ibm-rpg" then return out
  do l over program~lines
    l = l~upper; if l~substr(6, 1) \== "F" | l~substr(7, 1) == "*" then iterate
    if four then parse var l 7 n 17 t 18 . 20 a 21 . 36 device 43 .; else parse var l 7 n 15 t 16 . 40 device 47 . 66 a 67 .
    if n = "" | device~strip \== "DISK" then iterate; out~append(.array~of(n~strip, t, a == "A"))
  end
  do x over as400FreeFiles(program); if x[2] == "DISK" then out~append(.array~of(x[1], x[3], x[3] == "O")); end
  return out
