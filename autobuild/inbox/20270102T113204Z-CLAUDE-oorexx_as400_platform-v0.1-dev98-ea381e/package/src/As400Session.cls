/* As400Session.cls - a person at a display: sign on, menus, lists to work with, commands, and programs with display files.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The 5250 is the estate's: ScreenWorkstation of the screen designer
 * (Claude) over the Terminal Machine (ChatGPT).
 * Block mode: the platform shows a record and stops; what the person did comes as one text, NAME=value; NAME=value; KEY.
 * No thread waits.  A program at its screen is a machine that stands still; it goes on with the answer.
 * There are three frames, and everything is shown in one of them: MENU, WORK and SHOW.  Under what is shown lies what was
 * shown before it: lines over a list, a list over the list it was opened from, those over the menu.  F12 takes one away. */
::requires "As400System.cls"
::requires "ScreenWorkstation.cls"
::requires "Dspf5250Target.cls"
::requires "As400Graphics.cls"
::requires "As400Form.cls"

::class As400Session public inherit As400Module
::attribute job get                        /* .nil before the sign on */
::attribute state get                      /* SIGNON COMMAND PROGRAM REQUEST ENDED */
::attribute system get
::attribute authenticator                  /* of the host: check(user, password) -> .true or .false.  Without it no password is taken */
::attribute graphical                      /* can the display show pictures?  Ours is a 5292 Model 2; a server sets what its terminal says */
::attribute keyboard                       /* As400Display3270, when it is one: DSPKBDMAP and CHGKBDMAP */
::attribute port get                       /* As400GraphicsPort */
::constant FRAMES "SIGNON QDSIGNON MENU QMNFRAME WORK QWKFRAME SHOW QDSFRAME NOTE QOFNOTE TEXT QOFTEXT PROMPT QPRFRAME EDIT QSEFRAME LIBL QLLFRAME SHELL QTTFRAME SQL QSQFRAME"
::method init
  expose system device files target glass state job message format wrong port
  use strict arg system, device = "DSP01"
  terminal = screenTerminal("")
  if terminal~isA(.String) then call as400Escape "ALC0009", "The 5250 is not here:" terminal
  target = .Dspf5250Target~new; files = .directory~new; job = .nil; message = ""; format = ""; wrong = ""
  do i = 2 to self~FRAMES~words by 2
    n = self~FRAMES~word(i); s = .stream~new(filespec("location", .context~package~name)"../screens/"n".dspf"); files[n] = target~read(n, s~arrayIn); s~close
  end
  glass = self~newGlass(terminal, target, files); port = .As400GraphicsPort~new(terminal); self~graphical = .true; self~keyboard = .nil; self~woke = .false
  self~authenticator = .nil; state = "SIGNON"; self~fresh; self~showSignOn
::method newGlass                          /* a server gives one that keeps its bytes */
  use strict arg terminal, target, files
  return .ScreenWorkstation~new(terminal, target, files)
::method drawn
  expose glass
  return glass~drawn
::method inPicture                         /* does a program wait at its picture (ASREAD)? */
  expose job state
  if state \== "PROGRAM" | job == .nil then return .false
  if job~graphics == .nil then return .false
  return job~graphics~waiting
::method toSend                            /* for a terminal: .Array of .Array(TEXT, GRAPHIC or READ, bytes), in this order */
  expose port
  if self~inPicture then do; w = port~take; w~append(.array~of("READ", "04110008"x)); return w; end
  port~dark; w = port~take; w~append(.array~of("READ", self~drawn)); return w
::method fieldsShown                       /* place on the screen, 1 to 1920 -> name of the input field that stands there */
  expose glass
  out = .directory~new; r = glass~waiting; if r == .nil then return out
  do f over r~fields; if f~row > 0 & f~inputCapable then out[(f~row - 1) * 80 + f~column] = f~name; end
  return out
::method signedAt                          /* does a signed number stand at this place, keyboard shift S? */
  expose glass target
  use strict arg at
  r = glass~waiting; if r \== .nil then do f over r~fields; if f~row > 0 & f~inputCapable then if (f~row - 1) * 80 + f~column = at then return target~shiftOf(f) == "S"; end
  return .false
::method keepsBlanks                       /* is it text that is typed, where blanks before a word count? */
  expose form
  return form \== .nil
::method keepsData                         /* does this key bring what was typed? a CA key does not */
  expose glass target
  use strict arg key
  r = glass~waiting; if r == .nil then return .false
  return target~keyKind(glass~file, r, key) \== "CA"
::method printScreen                       /* the Print key: a spooled file of what stands there; what is hidden stays hidden */
  expose job system
  if job == .nil then return "Sign on first."
  a = .array~new; do l over self~screen; a~append(l~translate(" ", "00"x)~strip("T")); end
  f = system~library("QGPL")~find("QPRINT", "*OUTQ")~spool("QSYSPRT", job~string, a); return "The screen is spooled file" f~number"."
::method hangUp                            /* the terminal is gone: its job ends */
  expose job state
  state = "ENDED"; if job \== .nil then do; job~end; job = .nil; end
::method fresh private                     /* nothing is shown yet */
  expose lines title lists menu last keep form
  form = .nil; lines = .array~new; title = ""; lists = .array~new; menu = .nil; last = ""; keep = ""
::method screen                            /* .Array of the 24 lines */
  expose glass target port
  if self~inPicture then return port~lines
  out = glass~screen; r = glass~waiting; if r == .nil then return out
  do f over r~fields                       /* a field that is not to be displayed shows nothing, not even that something is in it */
    if f~row > 0 then if f~hasWord("DSPATR", "ND") then out[f~row] = out[f~row]~overlay(copies("_", target~cells(f)), f~column)
  end
  return out
::method marks                             /* .Array of .Array(row, column, cells, takes input, bright): how the DDS wants the fields shown */
  expose glass target
  out = .array~new; r = glass~waiting; if r == .nil then return out
  do f over r~fields; if f~row > 0 then out~append(.array~of(f~row, f~column, target~cells(f), f~inputCapable, f~hasWord("DSPATR", "HI"))); end
  return out
::method layout                            /* the fields of the screen, for who draws it himself: row, column, cells, takes input, bright, hidden, name, signed */
  expose glass target
  out = .array~new; r = glass~waiting; if r == .nil then return out
  do f over r~fields; if f~row > 0 then out~append(.array~of(f~row, f~column, target~cells(f), f~inputCapable, f~hasWord("DSPATR", "HI"), f~hasWord("DSPATR", "ND"), f~name, f~inputCapable & target~shiftOf(f) == "S")); end
  return out
::method text
  t = ""; do l over self~screen; t = t || l~translate(" ", "00"x)~strip("T") || "0A"x; end
  return t
/* one turn: what the person typed and the key.  "" when it was taken, else why not: then the screen is as it was */
::method send
  expose glass state job form
  use strict arg input
  if state == "ENDED" then return "The session is over."
  if input~word(1)~upper == "SYSREQ" then return self~systemRequest(input~subWord(2))
  if state == "REQUEST" then return self~requested(input)
  if state == "WAITS" then return "The program waits at data queue" job~queueWait~queue~qualified"; System Request 2 ends it."
  if state == "PROGRAM" then if job~run == .nil then do; self~cleanGlass; self~pictures; self~after(.As400Outcome~new("ESCAPE", job~log~lastItem, .array~new)); return ""; end      /* another job ended it */
  if self~inPicture then do                /* a picture has no fields: only the key counts */
    why = job~graphics~answer(input~substr(input~lastPos(";") + 1)~strip); if why \== "" then return why
    self~after(job~resume); return ""
  end
  why = glass~answer(input)
  if state == "SIGNON" then do; h = glass~history; if h~items > 0 then if h[h~items][1] == "send" then h[h~items] = .array~of("send", "(sign on)"); end    /* a password is kept nowhere */
  if input~upper~pos("PASSWORD") + input~upper~pos("SNMP") > 0 then do; h = glass~history; if h~items > 0 then if h[h~items][1] == "send" then h[h~items] = .array~of("send", as400Masked(input)); end
  if form \== .nil then if form~secret then do; h = glass~history; if h~items > 0 then if h[h~items][1] == "send" then h[h~items] = .array~of("send", "(not kept)"); end
  if why \== "" then return why
  if state == "PROGRAM" then do
    self~after(job~resume); return ""
  end
  a = self~wait; if a == .nil then return ""          /* the page was turned */
  if state == "SIGNON" then self~signOn(a); else self~command(a)
  return ""
/* ---- System Request: over whatever stands on the screen, also over a program that waits.  That stays as it is under a glass of its own.
   With a number, that option at once; without, the menu QSYS/SYSREQ.  "" or why not */
::method woken                             /* the wait at a data queue is over: what the program did since then */
  expose state later
  use strict arg o
  if state == "REQUEST" then do; later = o; return; end                         /* the System Request menu lies over it */
  self~after(o); self~woke = .true
::attribute woke                           /* the screen is a new one, and nobody pressed a key */
::method systemRequest
  expose glass state format out under target files
  use strict arg option = ""
  if wordPos(state, "COMMAND PROGRAM WAITS") = 0 then return "System Request does nothing here."
  if self~inPicture then return "Not over a picture: press Enter first."
  under = .array~of(glass, state, format, out); glass = self~newGlass(screenTerminal(""), target, files); state = "REQUEST"
  if option \== "" then return self~requestOption(option)
  self~requestMenu(""); return ""
::method requestMenu private
  expose system
  use strict arg text
  m = system~qsys~find("SYSREQ", "*MENU"); o = .directory~new; o["NAME"] = m~name; o["TITLE"] = m~title~center(40)~strip("T"); row = 0
  do x over m~options; row += 1; o["OPT"row~right(2, "0")] = x[1]~right(4)"." x[2]; end
  self~plain("MENU", o, text)
::method plain private
  expose format out system
  use strict arg format, out, text
  out["SYSNAME"] = system~name~left(8)~strip; out["MSG"] = text~left(78)~strip; out["CMDLINE"] = ""; ignore = as400Showable(out); ignore = self~wait
::method leaveRequest private
  expose glass state format out under later
  glass = under[1]; state = under[2]; format = under[3]; out = under[4]
  if var("LATER") then do; o = later; drop later; self~after(o); end
::method requested private
  expose glass format
  use strict arg input
  why = glass~answer(input); if why \== "" then return why
  a = self~wait; if a == .nil then return ""
  t = ""; if a["CMDLINE"] \== .nil then t = a["CMDLINE"]~strip
  if a["AID"] == "F3" then return self~requestOption(90)                         /* as the frames say it */
  if format \== "MENU" | a["AID"] \== "ENTER" | t == "" then do; self~leaveRequest; return ""; end
  return self~requestOption(t)
::method requestOption private
  expose job system
  use strict arg option
  c = ""; if option~datatype("W") then c = system~qsys~find("SYSREQ", "*MENU")~commandOf(option)
  select
    when c == "" then self~requestMenu("Option" option "is not here (1 and 80, a second job and disconnect: not modelled).")
    when c == "ENDRQS" then do
      if job~run == .nil then do; self~requestMenu("No program waits at its screen."); return ""; end
      self~leaveRequest; job~stop; self~cleanGlass; self~pictures; self~after(.As400Outcome~new("ESCAPE", job~log~lastItem, .array~new))
    end
    when c == "SIGNOFF" then do; self~leaveRequest; if job~run \== .nil then job~stop; self~cleanGlass; self~signOff; end
    otherwise do
      a = job~aside(c); o = .directory~new; o["TITLE"] = c~left(50)~strip~center(50)~strip("T"); r = .directory~new; n = 0
      do l over a~text~makeArray("0A"x); n += 1; d = .directory~new; d["LINE"] = l~left(78)~strip("T"); r[n] = d; end
      o["SUBFILE"] = r; self~plain("SHOW", o, "")
    end
  end
  return ""
/* the platform's own records go the way of a program's: exchange, which refuses while nobody has answered */
::method wait private
  expose glass format out
  signal on syntax name waiting
  return as400Typed(glass~exchange(self~FRAMES~word(self~FRAMES~wordPos(format) + 1), format, "EXFMT", out))
waiting:
  c = condition("O"); if glass~waiting == .nil then raise syntax 93.900 array(c~message)
  return .nil
::method show private
  expose format out system message
  use strict arg format, out
  out["SYSNAME"] = system~name~left(8)~strip; out["MSG"] = message~left(78)~strip; ignore = as400Showable(out)
  ignore = self~wait
/* ---- sign on ---- */
::method showSignOn private
  expose device state wrong typed
  state = "SIGNON"; if var("TYPED") then o = typed; else o = .directory~new
  o["DEVNAME"] = device; o["SBSNAME"] = "QINTER"
  o~remove("IN31"); o~remove("IN32"); if wrong \== "" then o["IN"wrong] = 1
  self~show("SIGNON", o); wrong = ""
/* From V7R5M0 on a screen does not say which of the two is wrong, the user or the password: who guesses learns nothing (system value QEMURLS) */
::method vague private
  expose system
  return system~release >> "V7R4M0"
::method stranger private                  /* to the history log, and -> what the screen says.  A name that is none of ours may be a password: it is not written */
  expose system device
  use strict arg id, user, text
  if user == "" then t = "A user who is not known here tried to sign on at device" device"."; else t = "Password not correct for user profile" user "at device" device"."
  system~record("QINTER", .As400Message~new("*INFO", id, t)); if self~vague then return "The user does not exist, or the password is not correct."; return text
::method signOn private
  expose system device message state job wrong typed
  use strict arg a
  if a["AID"] == "F3" then do; state = "ENDED"; return; end
  was = .directory~new; if var("TYPED") then was = typed                                   /* a field that was shown filled and not touched does not come back: it still counts */
  typed = .directory~new; do n over .array~of("USER", "INLPGM", "INLMNU", "CURLIB"); typed[n] = ""; if a[n] \== .nil then typed[n] = a[n]~strip~upper; else if was[n] \== .nil then typed[n] = was[n]; end
  u = .nil; secret = ""; if a["PASSWD"] \== .nil then secret = a["PASSWD"]
  signal on syntax name refused
  wrong = "31"; n = typed["USER"]; if n == "" then call as400Escape "CPF1120", "Type a user."
  if system~qsys~find(n, "*USRPRF") == .nil then call as400Escape "CPF1120", self~stranger("CPF1120", "", "User" n "does not exist.")
  why = system~user(n)~noEntry; if why \== "" then call as400Escape why~word(1), why~subWord(2)          /* before its password goes anywhere */
  wrong = "32"
  if self~authenticator \== .nil then do; if \self~authenticator~check(n, secret) then do; if self~vague then wrong = "31"; call as400Escape word("CPF1107 CPF1120", 1 + self~vague), self~stranger("CPF2234", n, "The password is not correct for the user profile."); end; end
  else if secret \= "" then call as400Escape "ALC0014", "Nobody here can check a password: leave it blank. The host gives an authenticator."
  wrong = "31"; u = system~user(n); p = u~initialProgram; first = u~initialMenu
  if u~limited & typed["INLPGM"] || typed["INLMNU"] || typed["CURLIB"] \== "" then call as400Escape "ALC0013", "With limited capabilities, program, menu and current library cannot be chosen."
  wrong = ""
  if typed["INLMNU"] \== "" then first = typed["INLMNU"]
  if typed["CURLIB"] \== "" then if system~library(typed["CURLIB"]) == .nil then call as400Escape "CPF2110", "There is no library" typed["CURLIB"]"."
  job = system~newJob(device, u); job~menu = first; job~sitter = self; job~keyboard = self~keyboard
  if typed["CURLIB"] \== "" then do; l = system~library(typed["CURLIB"]); l~require(job, "*EXECUTE"); job~currentLibrary = l; end
  if typed["INLPGM"] \== "" then p = "*LIBL/"typed["INLPGM"]
  signal off syntax; message = ""; drop typed
  self~programs
  if p \== "" & p \== "*LIBL/*NONE" then self~after(job~initial(p)); else self~after(.nil)
  return
refused:
  message = as400Caught(condition("O"))~string; if job \== .nil then do; job~end; job = .nil; end
  self~showSignOn
::method programs private                  /* display files of programs are shown on the same glass */
  expose glass job files target
  job~workstation = .As400Glass~new(glass, job, files, target); self~pictures
::method pictures private                  /* each command begins with a GDDM of its own */
  expose job port
  ignore = port~take                       /* what nobody fetched: a session without a terminal */
  job~graphics = .nil; if self~graphical then job~graphics = port~routines
::method signOff private
  expose job message
  t = "Job" job "ended."; job~end; job = .nil; self~fresh; message = t; self~showSignOn
/* ---- what is shown ---- */
::method mainMenu private
  expose system
  return system~qsys~find("MAIN", "*MENU")
::method back private                      /* F12 */
  expose lines lists menu
  if lines~items > 0 then do; lines = .array~new; if lists~items > 0 then self~again; return; end
  if lists~items > 0 then do; lists~delete(lists~items); if lists~items > 0 then self~again; return; end
  menu = self~mainMenu
::method again private                     /* the list as it is now */
  expose lists job message
  o = job~do(lists~lastItem~command, .false)
  if job~workList \== .nil then lists[lists~items] = job~workList
  else do; lists~delete(lists~items); if o~message \== .nil then message = o~message~string; end
::method showNow private
  expose lines title lists menu state keep shownCommand form message
  state = "COMMAND"
  if form \== .nil then do                 /* a screen to fill in lies over everything */
    if form~message \== "" then message = form~message
    o = form~values~copy; o["TITLE"] = form~title~left(50)~strip~center(50)~strip("T"); self~show(form~frame, o); return
  end
  o = .directory~new; o["CMDLINE"] = keep; shownCommand = keep; keep = ""
  select
    when lines~items > 0 then do
      o["TITLE"] = title~left(50)~strip~center(50)~strip("T"); r = .directory~new; n = 0
      do l over lines; do until l == ""; n += 1; d = .directory~new; d["LINE"] = l~left(78)~strip("T"); r[n] = d; l = l~substr(79); end; end
      o["CMDLINE"] = o["CMDLINE"]~left(74)~strip; o["SUBFILE"] = r; self~show("SHOW", o)
    end
    when lists~items > 0 then do
      w = lists~lastItem; o["TITLE"] = w~title~left(50)~strip~center(50)~strip("T"); o["STAMP"] = date("U") time("N"); k = ""; do x over w~keys~allIndexes~sortWith(.As400KeyOrder~new); k = k x"="w~keys[x][1] ""; end; o["KEYS"] = k~strip; o["LEG1"] = w~legend[1]; o["LEG2"] = w~legend[2]; o["HEAD"] = w~heading~left(74)~strip("T")
      r = .directory~new; n = 0; do x over w~rows; n += 1; d = .directory~new; d["OPT"] = ""; d["LINE"] = x[1]~left(74)~strip("T"); r[n] = d; end
      if n = 0 then do; d = .directory~new; d["OPT"] = ""; d["LINE"] = w~empty; r[1] = d; end
      o["CMDLINE"] = o["CMDLINE"]~left(74)~strip; o["SUBFILE"] = r; self~show("WORK", o)
    end
    otherwise do
      if menu == .nil then menu = self~mainMenu
      o["NAME"] = menu~name; o["TITLE"] = menu~title~left(40)~strip~center(40)~strip("T"); row = 0
      do x over menu~options; row += 1; o["OPT"row~right(2, "0")] = x[1]~right(4)"." x[2]~left(68)~strip; end
      self~show("MENU", o)
    end
  end
/* ---- what the person did ---- */
::method command private
  expose job message title lines last keep menu lists shownCommand form
  use strict arg a
  self~pictures
  if form \== .nil then do
    f = form; o = f~turn(job, a); message = ""
    if \f~done then do; self~showNow; return; end
    form = .nil; if o == .nil then do; message = f~message; if lists~items > 0 & lines~items = 0 then do; self~again; message = f~message; end; self~showNow; return; end
    title = f~title; if f~isA(.As400Prompt) then last = as400Masked(f~commandText); self~after(o); return
  end
  t = shownCommand; if a["CMDLINE"] \== .nil then t = a["CMDLINE"]~strip                    /* the same: a command that F9 brought back */
  key = a["AID"]; message = ""
  select case key
    when "F3" then do; self~signOff; return; end
    when "F9" then do; keep = last; self~showNow; return; end                               /* the last command, to change it */
    when "F12" then do; self~back; self~showNow; return; end
    when "F16" then do; self~clearAll; menu = self~mainMenu; self~showNow; return; end
    when "F6", "F11", "F15" then do                                                               /* another list, when this one names it */
      c = .nil; if lists~items > 0 then c = lists~lastItem~keys[key]
      if c == .nil then do; message = key "does nothing here."; self~showNow; return; end
      if c[2]~left(1) == "?" then do; form = self~promptFor(c[2]~substr(2)); self~showNow; return; end
      self~after(job~do(c[2], .false)); return
    end
    when "F5" then do; self~again; self~showNow; return; end
    when "F4" then do                                                                       /* its parameters, and what was typed stays */
      keep = t; if t == "" then do; message = "Type a command, then F4 shows its parameters."; self~showNow; return; end
      form = self~promptFor(t); if form == .nil then do; self~showNow; return; end
      keep = ""; self~showNow; return
    end
    otherwise nop
  end
  if a["CHANGED"] \== .nil then if self~options(a["CHANGED"], t) then return
  if t == "" then do; if lines~items > 0 then self~back; self~showNow; return; end
  if t~datatype("W") & lines~items = 0 & lists~items = 0 then do
    c = menu~commandOf(t)
    if c == "" then do; message = "There is no option" t "in the menu" menu~name"."; self~showNow; return; end
    c = c~changeStr("&USER", job~userName); title = c; if c~left(1) == "?" then do; form = self~promptFor(c~substr(2)); self~showNow; return; end; self~after(job~do(c, .false)); return               /* a menu's own command: limited capabilities do not count */
  end
  if t~left(1) == "?" then do; keep = t; form = self~promptFor(t~substr(2)); if form \== .nil then keep = ""; self~showNow; return; end      /* ?COMMAND asks for its parameters, as F4 does */
  last = as400Masked(t); title = last; self~after(job~do(t))
::method promptFor private                 /* the parameters of the command that is typed so far; .nil and a message when there is no such command */
  expose job message
  use strict arg t
  signal on syntax name wrong
  r = .As400CommandReader~raw(job, t); if job~user~limited & \r[1]~allowsLimited then call as400Escape "CPD0032", r[1]~name "is not for the command line of" job~userName "(limited capabilities)."
  return .As400Prompt~new(r[1], r[2])
wrong:
  message = as400Caught(condition("O"))~string; return .nil
::method clearAll private
  expose lines lists
  lines = .array~new; lists = .array~new
/* the numbers before the lines -> .true when there were any.  Each is a command; what they say is shown together */
::method options private
  expose lists job message lines title
  use strict arg changed, more
  w = lists~lastItem; all = .array~new; done = 0
  do n over changed~allIndexes~sortWith(.NumericComparator~new)
    x = changed[n]["OPT"]; if x == .nil then iterate; x = x~strip; if x == "" | w~rows~items < n then iterate
    done += 1; c = w~commandFor(x, n, more)
    if c == "" then do; message = "Option" x "is not one for this line."; leave; end
    o = job~do(c, .false)
    if o~status == "WAITING" | job~signedOff | job~goTo \== .nil | job~workList \== .nil | job~form \== .nil then do; title = c; self~after(o); return .true; end
    if o~message \== .nil then do; message = o~message~string; leave; end                   /* the rest is not done */
    if o~lines~items = 1 then message = o~lines[1]; else do; title = c; all~appendAll(o~lines); end
  end
  if done = 0 then return .false
  self~again; lines = all; self~showNow
  return .true
/* a command or a program is done, or waits at its screen; .nil: nothing was done yet */
::method cleanGlass private                /* a program is gone from its screen without an answer: a new one, and the job knows it */
  expose glass target files
  if glass~waiting == .nil then return
  glass = self~newGlass(screenTerminal(""), target, files); self~programs
::method after private
  expose job lines message state menu lists form
  use strict arg o
  if o \== .nil then if o~status \== "WAITING" then self~cleanGlass
  if o \== .nil then do
    if o~status == "WAITING" then do; state = "PROGRAM"; if job~queueWait \== .nil then state = "WAITS"; return; end
    if job~signedOff then do; self~signOff; return; end
    message = ""; lines = o~lines; if job~form \== .nil then do; form = job~form; job~form = .nil; end
    if o~message \== .nil then message = o~message~string
    else if lines~items = 1 & job~workList == .nil then if lines[1]~length <= 78 then do; message = lines[1]; lines = .array~new; end
    if message~length > 78 then do; lines = lines~section(1); lines~append(message); message = message~word(1); end
    if job~goTo \== .nil then do; self~clearAll; menu = job~goTo; job~goTo = .nil; end
    if job~workList \== .nil then do; lines = .array~new; if lists~items > 0 then if lists~lastItem~command == job~workList~command then lists~delete(lists~items); lists~append(job~workList); end
    else if lists~items > 0 & lines~items = 0 then do; m = message; self~again; message = m; end
  end
  if job~menu == "*SIGNOFF" then do; self~signOff; return; end                              /* only the initial program */
  if menu == .nil then do
    m = message; o = job~do("GO MENU("job~menu")", .false); if job~goTo \== .nil then menu = job~goTo; else m = o~message~string; job~goTo = .nil; message = m
  end
  self~showNow
/* Two characters stand for others on their way through the text of a turn: 1C for a semicolon, which divides that text, 1F for a blank at the
   beginning of a line, which it drops */
::routine as400Typed
  use strict arg a
  if a == .nil then return a
  do n over a~allIndexes; v = a[n]; if v~isA(.directory) then ignore = as400Typed(v); else if v~isA(.String) then if v~verify("1C1F"x, "M") > 0 then a[n] = v~translate("; ", "1C1F"x); end
  return a
/* What a 5250 cannot show becomes a dot: text comes from files, messages and mail, and none of it may stop a person's screen */
::routine as400Showable
  use strict arg o
  do n over o~allIndexes; v = o[n]; if v~isA(.directory) then ignore = as400Showable(v); else if v~isA(.String) then if v~verify(xrange("20"x, "7E"x)) > 0 then o[n] = v~translate(copies(".", 32) || xrange("20"x, "7E"x) || copies(".", 129)); end
  return o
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
  return as400Typed(glass~exchange(file, format, operation, out))
::method waiting
  expose glass
  return glass~waiting

::class As400KeyOrder inherit Comparator    /* F6 before F11 */
::method compare
  use strict arg a, b
  return (a~substr(2) - b~substr(2))~sign
