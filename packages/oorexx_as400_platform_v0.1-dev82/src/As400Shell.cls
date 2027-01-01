/* As400Shell.cls - STRQSH, and the environment variables of a job.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), January 2027.
 * Qshell of IBM i is a shell of its own beside PASE; here both are the one shell of the estate (As400Pase.cls), and what is Qshell's own are the
 * name, the prompt, the utilities of As400QshTools.cls, the messages QSH0005 and the two environment variables that say what becomes of output and errors. */
::requires "As400Core.cls"
::requires "As400WorkList.cls"
::requires "As400Terminal.cls"

::class As400ShellCommands public mixinclass Object
::method do_qsh
  use strict arg job, p
  self~do_strqsh(job, p)
::method do_strqsh
  use strict arg job, p
  c = p["CMD"]; pase = self~system~pase
  if c~upper == "*NONE" then do            /* IBM: in a batch job this does nothing */
    if \job~canFill then do; job~complete("STRQSH CMD(*NONE) has nothing to do in a job without a display."); return; end
    t = job~qshell; if t == .nil then t = .As400QshTerminal~new(job, pase); job~fill(t); job~qshell = t; t~again; return
  end
  how = job~environment["QIBM_QSH_CMD_OUTPUT"]; if how == .nil then how = "STDOUT"; way = how~upper; file = ""
  if way~abbrev("FILE=") | way~abbrev("FILEAPPEND=") then do; parse var how . "=" file; way = way~left(way~pos("=") - 1); end
  else if wordPos(way, "STDOUT NONE") = 0 then call as400Escape "ALC0115", "QIBM_QSH_CMD_OUTPUT is STDOUT, NONE, FILE=path or FILEAPPEND=path, not" how"."
  pase~qshell = .true; signal on syntax name broke; r = pase~shell(job, c); signal off syntax; pase~qshell = .false
  if way == "STDOUT" then job~show(r[1]); else if file \== "" then self~qshFile(job, file, r[1], way == "FILEAPPEND")
  t = "Command ended normally with exit status" r[2]"."
  if r[2] \= 0 then if job~environment["QIBM_QSH_CMD_ESCAPE_MSG"] == "Y" then call as400Escape "QSH0005", t
  job~complete(t, "QSH0005"); return
broke: pase~qshell = .false; raise propagate
::method qshFile private
  use strict arg job, path, lines, append
  i = self~system~streams; h = i~find(path, job); old = ""; if h[2] then do; i~mine(h, job); if append then old = i~bytesOf(h); end; else i~makes(h, job)
  t = ""; if lines~items > 0 then t = lines~makeString("L", "0A"x)"0A"x; i~keep(h, old || t); if \h[2] then i~owned(h, job)
/* ---- environment variables: of the job, and of the system.  A job begins with a copy of those of the system ---- */
::method envName private                   /* as it was typed between quotes; large letters without them */
  use strict arg n
  if n == "" | n~pos("=") > 0 | n~length > 128 then call as400Escape "CPFA981", "'"n"' is no name of an environment variable."; return n
::method envLevel private                  /* -> .Directory of that level */
  use strict arg job, p, change = .true
  if p["LEVEL"] == "*JOB" then return job~environment; if change then if \job~has("*JOBCTL") then call as400Escape "CPF9802", "LEVEL(*SYS) needs *JOBCTL."; return self~system~environment
::method envSet private
  use strict arg job, p, n, v
  if p["LEVEL"] == "*SYS" then self~system~setEnvironment(n, v); else if v == .nil then job~environment~remove(n); else job~environment[n] = v
::method do_addenvvar
  use strict arg job, p
  n = self~envName(p["ENVVAR"]); if self~envLevel(job, p)~hasIndex(n) & p["REPLACE"] == "*NO" then call as400Escape "CPFA980", "Environment variable" n "exists already."
  self~envSet(job, p, n, p["VALUE"]); job~complete("Environment variable" n "is added.")
::method do_chgenvvar
  use strict arg job, p
  n = self~envName(p["ENVVAR"]); if \self~envLevel(job, p)~hasIndex(n) then call as400Escape "CPFA981", "There is no environment variable" n"."
  self~envSet(job, p, n, p["VALUE"]); job~complete("Environment variable" n "is changed.")
::method do_rmvenvvar
  use strict arg job, p
  n = self~envName(p["ENVVAR"]); e = self~envLevel(job, p); if n == "*ALL" then do; k = e~items; do x over e~allIndexes; self~envSet(job, p, x, .nil); end; job~complete(k "environment variables are removed."); return; end
  if \e~hasIndex(n) then call as400Escape "CPFA981", "There is no environment variable" n"."; self~envSet(job, p, n, .nil); job~complete("Environment variable" n "is removed.")
::method do_wrkenvvar
  use strict arg job, p
  e = self~envLevel(job, p, .false); l = "LEVEL("p["LEVEL"]")"; w = .As400WorkList~new("Work with Environment Variables ("p["LEVEL"]")", "Name                          Value", "(no environment variables)"); w~option(2, "Change, VALUE() below", "CHGENVVAR ENVVAR('&ENV')" l)~option(4, "Remove", "RMVENVVAR ENVVAR('&ENV')" l)
  do n over e~allIndexes~sort; w~row(n~left(max(29, n~length)) "'"e[n]"'", "ENV", n); end; job~work(w)
