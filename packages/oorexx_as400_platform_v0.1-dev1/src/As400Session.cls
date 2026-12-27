/* As400Session.cls - a person at a display: sign on, menu, command line, and programs with display files.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The 5250 is the estate's: ScreenWorkstation of the screen designer
 * (Claude) over the Terminal Machine (ChatGPT).
 * Block mode: the platform shows a record and stops; what the person did comes as one text, NAME=value; NAME=value; KEY.
 * No thread waits.  A program at its screen is a machine that stands still; it goes on with the answer. */
::requires "As400System.cls"
::requires "ScreenWorkstation.cls"
::requires "Dspf5250Target.cls"

::class As400Session public inherit As400Module
::attribute job get                        /* .nil before the sign on */
::attribute state get                      /* SIGNON COMMAND PROGRAM ENDED */
::attribute system get
::method init
  expose system device files target glass state job lines message format
  use strict arg system, device = "DSP01"
  terminal = screenTerminal("")
  if terminal~isA(.String) then call as400Escape "ALC0009", "The 5250 is not here:" terminal
  target = .Dspf5250Target~new; files = .directory~new; job = .nil; message = ""; lines = .array~new; format = ""
  s = .stream~new(filespec("location", .context~package~name)"../screens/ALCMAIN.dspf"); files["ALCMAIN"] = target~read("ALCMAIN", s~arrayIn); s~close
  glass = .ScreenWorkstation~new(terminal, target, files)
  state = "SIGNON"; self~showSignOn
::method screen                            /* .Array of the 24 lines */
  expose glass
  return glass~screen
::method text
  t = ""; do l over self~screen; t = t || l~translate(" ", "00"x)~strip("T") || "0A"x; end
  return t
/* one turn: what the person typed and the key.  "" when it was taken, else why not: then the screen is as it was */
::method send
  expose glass state job lines message
  use strict arg input
  if state == "ENDED" then return "The session is over."
  why = glass~answer(input); if why \== "" then return why
  if state == "PROGRAM" then do; self~after(job~resume); return ""; end
  a = self~wait; if a == .nil then return ""          /* the page was turned */
  if state == "SIGNON" then self~signOn(a); else self~command(a)
  return ""
/* the platform's own records go the way of a program's: exchange, which refuses while nobody has answered */
::method wait private
  expose glass format out
  signal on syntax name waiting
  return glass~exchange("ALCMAIN", format, "EXFMT", out)
waiting:
  c = condition("O"); if glass~waiting == .nil then raise syntax 93.900 array(c~message)
  return .nil
::method show private
  expose format out
  use strict arg format, out
  ignore = self~wait
::method showSignOn private
  expose system device message state
  state = "SIGNON"; o = .directory~new; o["SYSTEM"] = system~name; o["DEVICE"] = device; o["MSG"] = message; o["USER"] = ""
  self~show("SIGNON", o)
::method signOn private
  expose system device message state job
  use strict arg a
  if a["AID"] == "F3" then do; state = "ENDED"; return; end
  signal on syntax name refused
  if a["USER"]~string~strip == "" then call as400Escape "CPF1120", "Type a user."
  job = system~newJob(device, a["USER"]~strip); message = ""
  signal off syntax
  self~programs; p = job~user~initialProgram
  if p \== "" then do; self~after(job~initial(p)); return; end
  self~menu; self~showMain; return
refused:
  message = as400Caught(condition("O"))~string; self~showSignOn
::method programs private                  /* display files of programs are shown on the same glass */
  expose glass job files target
  job~workstation = .As400Glass~new(glass, job, files, target)
::method menu private
  expose lines title job
  title = "Main menu"
  lines = .array~of("", "     1. The library list", "     2. Objects of the current library", "     3. My messages", "     4. Jobs", "     5. Printed output", "     6. Commands", "", "    90. Sign off", "", "", "     Any command can be typed, for instance:", "", "       CALL PGM(NAME)", "       RUNSQL SQL('SELECT * FROM FILE')", "       DSPCMD CMD(CRTPF)")
::method showMain private
  expose lines message state title system job
  state = "COMMAND"; o = .directory~new; o["TITLE"] = title; o["SYSTEM"] = system~name; o["USER"] = job~userName; o["MSG"] = message~left(78); o["CMD"] = ""
  r = .directory~new; n = 0
  do l over lines; do until l == ""; n += 1; d = .directory~new; d["LINE"] = l~left(78); r[n] = d; l = l~substr(79); end; end
  if n = 0 then do; d = .directory~new; d["LINE"] = ""; r[1] = d; end
  o["SUBFILE"] = r; self~show("MAIN", o)
::method command private
  expose job message title lines state
  use strict arg a
  t = ""; if a["CMD"] \== .nil then t = a["CMD"]~strip
  if a["AID"] == "F3" | t == "90" then do; self~signOff; return; end
  if a["AID"] == "F12" | t == "" then do; message = ""; self~menu; self~showMain; return; end
  options = .array~of("DSPLIBL", "DSPLIB", "DSPMSG", "WRKACTJOB", "WRKOUTQ", "WRKOBJ OBJ(QSYS/*ALL) OBJTYPE(*CMD)")
  if t~datatype("W") then if t >= 1 & t <= options~items then t = options[t]
  title = t~left(40); self~after(job~do(t))
::method after private                     /* a command or a program is done, or waits at its screen */
  expose job lines message state glass
  use strict arg o
  if o~status == "WAITING" then do; state = "PROGRAM"; return; end
  if job~signedOff then do; self~signOff; return; end
  lines = o~lines; message = ""
  if o~message \== .nil then message = o~message~string
  else if lines~items = 1 then do; if lines[1]~length <= 78 then do; message = lines[1]; lines = .array~new; end; end
  if lines~items = 0 then self~menu
  if message~length > 78 then do; lines = .array~of(message); message = message~word(1); end
  if job~user~initialMenu == "*SIGNOFF" then do; self~signOff; return; end      /* only the initial program */
  self~showMain
::method signOff private
  expose job message lines
  t = "Job" job "ended."; job~end; job = .nil; lines = .array~new; message = t; self~showSignOn
/* the workstation as a job knows it: it finds the program's display file by the library list */
::class As400Glass public inherit As400Module
::method init
  expose glass job files target
  use strict arg glass, job, files, target
::method exchange
  expose glass job files target
  use strict arg file, format, operation, out
  f = job~fileFor(file)
  if \f~isA(.As400DisplayFile) then raise syntax 93.900 array("There is no display file" file "on the library list.")
  f~require(job, "*USE"); files[file~upper] = target~read(file, f~dds)
  return glass~exchange(file, format, operation, out)
::method waiting
  expose glass
  return glass~waiting
