/* As400Terminal.cls - CALL QP2TERM: the console of PASE, a Korn shell at a 5250.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The keys are those of IBM's generic terminal (Qp0zRunTerminal, 7.4): F3 F6 F7 F8 F9 F11 F12 F13 F17 F18.  The look is ours.
 * The shell is that of QP2SHELL (As400Pase.cls); the console keeps its variables, its directory and its last status from one command to the next. */
::requires "As400Form.cls"

::class As400Terminal public subclass As400Form
::constant PAGE 17
::constant WIDTH 78
::constant KEPT 5000                       /* lines; the oldest go */
::constant ALIVE "_A4_SHELL_LIVES"         /* a variable that is set behind each command: when it is missing, the shell has ended */
::method init
  expose job pase state lines pages first open history back wrap
  use strict arg job, pase, title = "PASE: /QOpenSys/usr/bin/-sh", frame = "SHELL"
  self~init:super(frame, title); state = .directory~new; lines = .array~new; open = ""; history = .array~new; back = 0; wrap = .false; first = 1
  self~say(self~prompt); self~bottom
::method again                             /* CALL QP2TERM once more: as F12 left it */
  self~done = .false; self~message = ""; self~bottom
::method prompt                            /* PS1, or $, and # for the security officer */
  expose job state
  p = .nil; if state["ENV"] \== .nil then p = state["ENV"]["PS1"]; if p \== .nil then if p~isA(.String) then return p~strip("T"); return word("$ #", 1 + (job~userName == "QSECOFR"))
::method say                               /* text of the shell: tabs become blanks, what is no letter is not shown */
  expose lines
  use strict arg text
  if text~isA(.String) then text = .array~of(text)
  do l over text; l = l~string; do while l~pos("09"x) > 0; k = l~pos("09"x); l = l~left(k - 1) || copies(" ", 8 - (k - 1) // 8) || l~substr(k + 1); end; lines~append(l~translate(copies(" ", 32), xrange("00"x, "1F"x))); end
  if lines~items > self~KEPT then lines = lines~section(lines~items - self~KEPT + 1)
::method clearLines                        /* an empty console */
  expose lines
  lines = .array~new
::method rows private                      /* the lines as they fit: cut, or with F11 going on in the next row */
  expose lines wrap
  if \wrap then return lines; out = .array~new; do l over lines; do until l == ""; out~append(l~left(self~WIDTH)~strip("T")); l = l~substr(self~WIDTH + 1); end; end; return out
::method bottom
  expose first
  n = self~rows~items; first = max(1, n - self~PAGE + 1); self~lay
::method lay private
  expose first
  r = self~rows; v = self~values; first = max(1, min(first, max(1, r~items))); do i = 1 to self~PAGE; l = r[first + i - 1]; if l == .nil then l = ""; v["L"i~right(2, "0")] = l~left(self~WIDTH)~strip("T"); end
  v["CMD1"] = ""; v["CMD2"] = ""
::method line private                      /* what is typed, in its two rows */
  v = self~values; if v["CMD2"]~strip == "" then return v["CMD1"]~strip("T"); if v["CMD1"]~strip == "" then return v["CMD2"]~strip("T"); return v["CMD1"]~left(73) || v["CMD2"]~strip("T")
::method turn
  expose job first history back wrap lines open
  use strict arg job, a
  self~message = ""; self~take(a); key = a["AID"]; t = self~line
  select case key
    when "F3", "F12" then do; if key == "F3" then if self~talking then do; self~interrupt; return .nil; end; self~leave(job, key); return .nil; end
    when "F16" then do; if self~talking then self~answer("", .false); else do; self~lay; self~type(t); self~message = "No program waits for input."; end; return .nil; end
    when "F6" then do; f = job~system~library("QGPL")~find("QPRINT", "*OUTQ")~spool("QPRINT", job~string, lines~section(1)); self~lay; self~type(t); self~message = "The output is spooled file QPRINT number" f~number"."; return .nil; end
    when "F7" then do; first = max(1, first - self~PAGE + 1); self~lay; self~type(t); return .nil; end
    when "F8" then do; first = min(max(1, self~rows~items - self~PAGE + 1), first + self~PAGE - 1); self~lay; self~type(t); return .nil; end
    when "F17" then do; first = 1; self~lay; self~type(t); return .nil; end
    when "F18" then do; self~bottom; self~type(t); return .nil; end
    when "F11" then do; wrap = \wrap; self~bottom; self~type(t); self~message = word("cut wrapped", 1 + wrap); self~message = "Long lines are now" self~message"."; return .nil; end
    when "F13" then do; lines = .array~new; self~say(self~prompt); self~bottom; self~type(t); return .nil; end
    when "F9" then do                      /* again and again: one further back */
      self~lay; if history~items = 0 then return .nil; if back = 0 then back = history~items; else back = max(1, back - 1); self~type(history[back]); return .nil
    end
    otherwise nop
  end
  back = 0; self~enter(t); return .nil
::method owner                             /* the job at this display */
  expose job
  return job
::method leave                             /* F3 ends the shell, F12 lets it wait */
  use strict arg job, key
  self~done = .true; if key == "F3" then do; self~forget(job); self~message = "The shell has ended."; end; else self~message = "The shell waits:" self~wayBack "goes back to it."
::method wayBack private
  return "CALL QP2TERM"
::method forget private                    /* the shell of the job has ended */
  use strict arg job
  job~console = .nil
::method running private                   /* around a line of the shell */
  return
::method remember                          /* for F9 */
  expose history
  use strict arg t
  if t \== "" then if history~items = 0 then history~append(t); else if history~lastItem \== t then history~append(t); if history~items > 100 then history~delete(1)
::method type private
  use strict arg t
  self~values["CMD1"] = t~left(73)~strip("T"); self~values["CMD2"] = t~substr(74)~left(78)~strip("T")
::method key                               /* turn does it all */
  return .nil
::method enter
  expose job pase state open history talks
  use strict arg t
  if \var("TALKS") then talks = .nil
  if talks \== .nil then do; if talks["OPEN"] == .true then self~sayOn(t); else self~say(t); self~answer(t || "0A"x, .true); return; end      /* a program waits for this line */
  self~remember(t); self~say("> "t)
  if open \== "" then do; if open~right(1) == "\" then text = open~left(open~length - 1) || t; else text = open || "0A"x || t; end; else text = t
  if text~strip == "" then do; self~say(self~prompt); self~bottom; return; end
  if text~length < 32000 then if pase~unfinished(text) then do; open = text; self~say(">"); self~bottom; return; end
  open = ""; signal on syntax name broke
  pase~waiting = .nil; pase~keyboard = (text~pos("|") = 0 & text~pos("<") = 0)      /* a line with a pipe or a file as input gives its programs no keyboard */
  self~running(.true); r = pase~shell(job, text"0A"x || self~ALIVE"=$?", "", state); signal off syntax; self~running(.false); pase~keyboard = .false; self~say(r[1])
  if pase~waiting \== .nil then do; talks = pase~waiting; pase~waiting = .nil; state["ENV"]~remove(self~ALIVE); self~bottom; self~message = "The program waits for a line. F16 is the end of its input, F3 ends it."; return; end
  s = state["ENV"][self~ALIVE]; state["ENV"]~remove(self~ALIVE)
  if s == .nil & r[2] \= 2 | s == .nil & \self~refused(r[1]) then do; self~done = .true; self~forget(job); self~message = "The shell has ended with status" r[2]"."; return; end
  if s == .nil then s = r[2]; state["STATUS"] = s; self~say(self~prompt); self~bottom; return
broke:                                     /* something of this machine, not of the shell: it is said, and the console stays */
  self~running(.false); pase~keyboard = .false; self~say(as400Caught(condition("O"))~string); self~say(self~prompt); self~bottom
::method answer                            /* a line, or the end of the input, for the program that waits */
  expose job pase state talks
  use strict arg text, more
  r = pase~feed(job, talks, text, state, more); self~say(r[1])
  if r[2] \== .nil then do; talks = .nil; state["STATUS"] = r[2]; self~say(self~prompt); end
  else self~message = "The program waits for a line. F16 is the end of its input, F3 ends it."
  self~bottom
::method sayOn                             /* what is typed stands behind what the program asked, on its line */
  expose lines
  use strict arg t
  if lines~items = 0 then lines~append(t); else lines[lines~items] = lines[lines~items] || t
::method talking                           /* does a program wait at this console? */
  expose talks
  if \var("TALKS") then return .false; return talks \== .nil
::method interrupt                         /* F3 while a program waits: the program ends, the shell stays */
  expose pase state talks
  pase~stop(talks); talks = .nil; state["STATUS"] = 130; self~say("^C"); self~say(self~prompt); self~bottom; self~message = "The program has ended."
::method refused private                   /* the shell did not take the command: that ends nothing at a terminal */
  use strict arg out
  do l over out; if l~abbrev("ksh: ") | l~abbrev("qsh: ") then return .true; end; return .false

/* STRQSH: Qshell.  The shell is the one above, with the name and the utilities of Qshell.  Code: Claude (Opus 5.6) */
::class As400QshTerminal public subclass As400Terminal
::method init
  expose pase
  use strict arg job, pase
  self~init:super(job, pase, "QSH Command Entry")
::method prompt                            /* PS1, or $ for everybody */
  p = self~prompt:super; if p == "#" then return "$"; return p
::method wayBack private
  return "STRQSH"
::method forget private
  use strict arg job
  job~qshell = .nil
::method running private
  expose pase
  use strict arg on
  pase~qshell = on

/* STRSQL: SQL statements typed at a display, one after the other.  Code: Claude (Fable 5.2).
 * The frame and its keys are those of the console above; the statement is run as RUNSQL runs it, so the rights, the journal,
 * commitment control and the refusals are the same.  What a SELECT gives is listed here; IBM's program shows it on a display of its own. */
::class As400SqlTerminal public subclass As400Terminal
::method init
  use strict arg job
  self~init:super(job, .nil, "Enter SQL Statements", "SQL")
::method prompt
  return "Type an SQL statement, press Enter."
::method leave
  use strict arg job, key
  self~done = .true; self~message = "Interactive SQL has ended."
::method enter
  use strict arg t
  t = t~strip; if t~right(1) == ";" then t = t~left(t~length - 1)~strip
  if t == "" then do; self~bottom; return; end
  self~remember(t); self~say("> "t); j = self~owner; self~message = ""
  o = j~aside("RUNSQL SQL('" || t~changeStr("'", "''") || "')"); j~system~harden
  if o~lines~items > 0 then self~say(o~lines)
  if \o~ok then self~say(o~message~string)
  self~say(""); self~bottom
