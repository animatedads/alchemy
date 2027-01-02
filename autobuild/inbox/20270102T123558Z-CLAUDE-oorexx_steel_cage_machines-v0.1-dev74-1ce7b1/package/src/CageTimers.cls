/* CageTimers.cls -- what happens by the clock on a virtual Linux machine: crontab, /etc/cron.d, /etc/cron.daily and its sisters, and the
 * timers of systemd. The clock belongs to the cage; it calls CLOCK(aDateTime) and asks NEXTDUE (agreed with lane steel-cage, REQ-00019269).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-02.
 * The calendars of systemd are compared with systemd-analyze 255 (tests/fixtures/sh_calendar.txt); crontab is general knowledge of cron 3.0
 * in Debian 12, and so are the forms of list-timers and status.
 */
::requires "ShellClock.cls"
::requires "ShellFiles.cls"
::requires "ShellExec.cls"
::requires "ShellFind.cls"
::requires "CageAccounts.cls"
::options digits 20

/* ------------------------------------------------------------------ a calendar: which moments fit */
::class CageCalendar public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
::attribute wd          /* Arrays of the values that fit, or .nil for every one */
::attribute y
::attribute m
::attribute d
::attribute back        /* the days are counted from the end of the month */
::attribute h
::attribute mi
::attribute s
::attribute either      /* cron: the day of the month or the day of the week */
::method init; self~wd = .nil; self~y = .nil; self~m = .nil; self~d = .nil; self~back = .false; self~h = .array~of(0); self~mi = .array~of(0); self~s = .array~of(0); self~either = .false
/* "1,5..9,0/15" -> Array of numbers in their order, .nil for *, "" for an error */
::method values class
  use strict arg text, lo, hi, mark, names = ""
  if text == "*" then return .nil; seen = .set~new; if text == "" then return ""
  do part over text~makeArray(",")
    parse var part body "/" step; if part~pos("/") > 0 then do; if step == "" | step~verify("0123456789") > 0 then return ""; if step = 0 then return ""; end; else step = ""
    if body == "*" then do; a = lo; b = hi; end
    else do
      k = body~pos(mark); if k > 0 then do; a = body~left(k - 1); b = body~substr(k + mark~length); end; else do; a = body; b = ""; end
      a = self~number(a, names); if a == "" then return ""; if b \== "" then do; b = self~number(b, names); if b == "" then return ""; end; else if k > 0 then return ""
      if b == "" then if step \== "" then b = hi; else b = a
    end
    if a < lo | b > hi | a > hi | b < a then return ""; if step == "" then step = 1; do v = a to b by step; seen~put(v); end
  end
  out = .array~new; do v = lo to hi; if seen~hasIndex(v) then out~append(v); end; return out
::method number class private
  use strict arg t, names
  if t \== "", t~verify("0123456789") = 0 then return t + 0; if names == "" | t~length < 3 then return ""
  do k = 1 to names~words; n = names~word(k); parse var n word "=" v; if t~lower == word | t~lower == word~left(3) then return v; end; return ""
::constant dayNames "monday=1 tuesday=2 wednesday=3 thursday=4 friday=5 saturday=6 sunday=7"
/* OnCalendar= -> a calendar or .nil */
::method systemd class
  use strict arg text
  t = text~strip; k = wordpos(t~lower, "minutely hourly daily weekly monthly quarterly semiannually yearly annually"); first = t~word(1)~lower
  short = .array~of("*-*-* *:*:00", "*-*-* *:00:00", "*-*-* 00:00:00", "Mon *-*-* 00:00:00", "*-*-01 00:00:00", "*-01,04,07,10-01 00:00:00", "*-01,07-01 00:00:00", "*-01-01 00:00:00", "*-01-01 00:00:00")
  if t~words = 2 & wordpos(t~word(2), "UTC") > 0 then do; k = wordpos(first, "minutely hourly daily weekly monthly quarterly semiannually yearly annually"); if k > 0 then t = first; end; if k > 0 then t = short[k]
  if t~word(t~words) == "UTC" then t = t~subword(1, t~words - 1); if t == "" then return .nil
  c = self~new; w = t~word(1); n = 1
  if w~left(1)~datatype("M") then do; v = self~values(w, 1, 7, "..", self~dayNames); if v == "" then return .nil; c~wd = v; n = 2; end
  do while n <= t~words
    w = t~word(n); n = n + 1
    if w~pos(":") > 0 then do
      p = w~makeArray(":"); if p~items > 3 then return .nil; if p~items = 2 then p~append("00")
      v = self~values(p[1], 0, 23, ".."); if v == "" then return .nil; c~h = v; v = self~values(p[2], 0, 59, ".."); if v == "" then return .nil; c~mi = v; v = self~values(p[3], 0, 59, ".."); if v == "" then return .nil; c~s = v; iterate
    end
    if w~pos("-") = 0 then return .nil
    if w~pos("~") > 0 then do; c~back = .true; w = w~translate("-", "~"); end; p = w~makeArray("-"); if p~items = 2 then p~insert("*", .nil); if p~items \= 3 then return .nil
    v = self~values(p[1], 1970, 2199, ".."); if v == "" then return .nil; c~y = v; v = self~values(p[2], 1, 12, ".."); if v == "" then return .nil; c~m = v; v = self~values(p[3], 1, 31, ".."); if v == "" then return .nil; c~d = v
  end
  return c
/* the five fields of cron -> a calendar, or the name of the field that is wrong */
::method cron class
  use strict arg f
  c = self~new; v = self~values(f~word(1), 0, 59, "-"); if v == "" then return "minute"; c~mi = v; v = self~values(f~word(2), 0, 23, "-"); if v == "" then return "hour"; c~h = v; v = self~values(f~word(3), 1, 31, "-"); if v == "" then return "day-of-month"; c~d = v
  v = self~values(f~word(4), 1, 12, "-", "january=1 february=2 march=3 april=4 may=5 june=6 july=7 august=8 september=9 october=10 november=11 december=12"); if v == "" then return "month"; c~m = v
  v = self~values(f~word(5), 0, 7, "-", "monday=1 tuesday=2 wednesday=3 thursday=4 friday=5 saturday=6 sunday=0"); if v == "" then return "day-of-week"; if v \== .nil then if v~hasItem(0), \v~hasItem(7) then v~append(7); c~wd = v
  c~either = f~word(3)~left(1) \== "*" & f~word(5)~left(1) \== "*"; return c
/* the first moment after t that fits, or "" */
::method next
  use strict arg t
  p = .ShellTime~parts(t); z = p["days"]; from = t - z * 86400 + 1
  do 14700          /* forty years */
    a = .ShellTime~dateOf(z)
    if self~y \== .nil then if a[1] > self~y~lastItem then return ""
    if self~fits(a, z) then do; x = self~timeFrom(from); if x >= 0 then return z * 86400 + x; end
    /* a month that does not fit is passed over at once */
    if self~m \== .nil then if \self~m~hasItem(a[2] + 0) then do; if a[2] = 12 then z = .ShellTime~dayOf(a[1] + 1, 1, 1); else z = .ShellTime~dayOf(a[1], a[2] + 1, 1); from = 0; iterate; end
    z = z + 1; from = 0
  end
  return ""
::method fits private
  use strict arg a, z
  if self~y \== .nil then if \self~y~hasItem(a[1] + 0) then return .false; if self~m \== .nil then if \self~m~hasItem(a[2] + 0) then return .false
  day = a[3]; if self~back then do; if a[2] = 12 then e = .ShellTime~dayOf(a[1] + 1, 1, 1); else e = .ShellTime~dayOf(a[1], a[2] + 1, 1); day = e - z; end
  w = .ShellTime~weekday(z); if w = 0 then w = 7; byDay = self~d == .nil; if \byDay then byDay = self~d~hasItem(day + 0); byWeek = self~wd == .nil; if \byWeek then byWeek = self~wd~hasItem(w + 0)
  if self~either then return byDay | byWeek; return byDay & byWeek
::method all private; use strict arg list, n; if list \== .nil then return list; out = .array~new; do k = 0 to n; out~append(k); end; return out
::method timeFrom private
  use strict arg from
  if from > 86399 then return -1; hs = self~all(self~h, 23); ms = self~all(self~mi, 59); ss = self~all(self~s, 59)
  do h over hs; if h * 3600 + 3599 < from then iterate; do m over ms; if h * 3600 + m * 60 + 59 < from then iterate; do s over ss; x = h * 3600 + m * 60 + s; if x >= from then return x; end; end; end
  return -1

/* ------------------------------------------------------------------ cron */
::class CageCron public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
::constant spool "/var/spool/cron/crontabs/"
::constant words "@yearly|0 0 1 1 *|@annually|0 0 1 1 *|@monthly|0 0 1 * *|@weekly|0 0 * * 0|@daily|0 0 * * *|@midnight|0 0 * * *|@hourly|0 * * * *"
::method install class
  use strict arg w, units
  w~system~commandSet["crontab"] = .CageCrontab; w~system~commandSet["run-parts"] = .CageRunParts; do d over .array~of("/etc/cron.d", "/etc/cron.hourly", "/etc/cron.daily", "/etc/cron.weekly", "/etc/cron.monthly"); w~mkdir(d, "0755"); end; w~mkdir(self~spool~strip("T", "/"), "1730")
  n = w~file("/etc/crontab", "# /etc/crontab: system-wide crontab. Unlike a crontab of a person it has a field with the user." || "0a"x || "SHELL=/bin/sh" || "0a"x || "PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin" || "0a0a"x || -
      "17 *   * * *   root    cd / && run-parts --report /etc/cron.hourly" || "0a"x || "25 6   * * *   root    test -x /usr/sbin/anacron || { cd / && run-parts --report /etc/cron.daily; }" || "0a"x || "47 6   * * 7   root    test -x /usr/sbin/anacron || { cd / && run-parts --report /etc/cron.weekly; }" || "0a"x || "52 6   1 * *   root    test -x /usr/sbin/anacron || { cd / && run-parts --report /etc/cron.monthly; }" || "0a"x, "0644"); n["owner"] = "root"; n["group"] = "root"
  units~bring(w, "cron.service", "[Unit]" || "0a"x || "Description=Regular background program processing daemon" || "0a"x || "After=remote-fs.target nss-user-lookup.target" || "0a0a"x || "[Service]" || "0a"x || "ExecStart=/usr/sbin/cron -f" || "0a"x || "Restart=on-failure" || "0a0a"x || "[Install]" || "0a"x || "WantedBy=multi-user.target" || "0a"x); units~start(w, "cron.service", w~services["cron.service"])
/* a table -> Array of (calendar or "@reboot", user, command, Directory of the variables), or a String: the line and the field that is wrong */
::method read class
  use strict arg text, who, withUser
  out = .array~new; vars = .directory~new; k = -1
  do l over text~makeArray("0a"x)
    k = k + 1; t = l~strip("L")~strip("L", "09"x)~strip; if t == "" | t~left(1) == "#" then iterate; e = t~pos("=")
    if e > 1 then do; n = t~left(e - 1)~strip; if n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_") = 0, \n~left(1)~datatype("W") then do; v = t~substr(e + 1)~strip; if v~length > 1, pos(v~left(1), "'""") > 0, v~right(1) == v~left(1) then v = v~substr(2, v~length - 2); vars = vars~copy; vars[n] = v; iterate; end; end
    t = t~translate(" ", "09"x)
    if t~left(1) == "@" then do
      a = t~word(1); rest = t~subword(2); if a == "@reboot" then c = a; else do; q = self~words~makeArray("|"); c = ""; do i = 1 to q~items by 2; if q[i] == a then c = .CageCalendar~cron(q[i + 1]); end; if c == "" then return k "time specifier"; end
    end
    else do; if t~words < 5 then return k "minute"; c = .CageCalendar~cron(t~subword(1, 5)); if c~isA(.String) then return k c; rest = t~subword(6); end
    user = who; if withUser then do; user = rest~word(1); rest = rest~subword(2); end; if rest == "" then return k "command"
    out~append(.array~of(c, user, rest, vars))
  end
  return out
/* all tables of the machine, in their order */
::method jobs class
  use strict arg w
  out = .array~new; n = w~node("/etc/crontab"); if n \== .nil then do; r = self~read(n["data"], "", .true); if r~isA(.Array) then out~appendAll(r); end
  do f over w~children("/etc/cron.d"); if self~badName(f) then iterate; n = w~node("/etc/cron.d/" || f); if n["type"] \== "f" | n["owner"] \== "root" then iterate; r = self~read(n["data"], "", .true); if r~isA(.Array) then out~appendAll(r); end
  do u over w~children(self~spool); r = self~read(w~node(self~spool || u)["data"], u, .false); if r~isA(.Array) then out~appendAll(r); end
  return out
/* run-parts and cron.d pass over a name with a dot: backup.sh is never run, and nobody says so */
::method badName class; use strict arg f; return f~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-") > 0
::method runs class; use strict arg w; u = w~services~at("cron.service"); if u == .nil then return .false; return u["active"] == "active"
::method due class
  use strict arg w, after
  if \self~runs(w) then return ""; best = ""; do j over self~jobs(w); if j[1]~isA(.String) then iterate; t = j[1]~next(after); if t \== "" then if best == "" | t < best then best = t; end; return best
::method tick class
  use strict arg w, from, now
  if \self~runs(w) then return; do j over self~jobs(w); if j[1]~isA(.String) then iterate; t = j[1]~next(from); if t \== "" then if t <= now then self~start(w, j); end
::method atBoot class; use strict arg w; if self~runs(w) then do j over self~jobs(w); if j[1]~isA(.String) then self~start(w, j); end
::method start class
  use strict arg w, j
  u = w~services["cron.service"]; keeper = u["keeper"]; pid = keeper~nextPid(w); u["lastpid"] = pid; me = "CRON[" || pid || "]"; user = j[2]; cmd = j[3]
  home = .CageAccounts~homeOf(w, user); if home == "" then do; keeper~say(u, "cron", "Error: bad username; while reading the system crontab"); return; end
  /* a percent sign is a new line, and what stands after the first one goes to the command */
  t = ""; input = .nil; i = 1; do while i <= cmd~length; c = cmd~subChar(i); if c == "\", cmd~subChar(i + 1) == "%" then do; c = "%"; i = i + 1; end; else if c == "%" then do; if input == .nil then do; input = ""; i = i + 1; iterate; end; c = "0a"x; end; if input == .nil then t = t || c; else input = input || c; i = i + 1; end
  keeper~say(u, me, "(" || user || ") CMD (" || cmd || ")")
  vars = .directory~new; vars["SHELL"] = "/bin/sh"; vars["PATH"] = "/usr/bin:/bin"; do k over j[4]; vars[k] = j[4][k]; end; vars["HOME"] = home; do k over j[4]; if k == "HOME" then vars[k] = j[4][k]; end; vars["LOGNAME"] = user
  said = .ShellSink~new("T1", "", w); in = ""; if input \== .nil then in = input || "0a"x
  code = self~run(w, user, home, vars, .array~of("sh", "-c", t), said, in)
  text = said~buf~string; if text == "" then return
  do l over text~makeArray("0a"x); if l~pos("not modelled") > 0 then keeper~say(u, "(virtual machine)", l); end
  mail = vars~at("MAILTO"); if mail \== .nil then if mail == "" then return; keeper~say(u, me, "(CRON) info (No MTA installed, discarding output)")
/* a command of another user in surroundings of its own; what the person at the machine has is not touched */
::method run class
  use strict arg w, who, dir, vars, argv, sink, input = ""
  env = w~env; cwd = w~cwd; opts = w~opts; was = w~user; status = w~status; w~opts = opts~copy; w~opts~empty; fresh = .ShellEnv~new; do k over vars; fresh[k] = vars[k]; fresh~mark(k); end
  w~env = fresh; w~user = who; w~cwd = "/"; if w~isDir(dir) then w~cwd = dir; rec = .directory~new
  signal on syntax name over
  code = .ShellExec~new(w)~service(argv, sink, rec, input); call back
  if rec~hasIndex("ender") then do; rec["ender"]~end; sink~write("virtual machine: a server that is started by cron is not modelled; it was ended" || "0a"x); end
  return code
over: c = condition("O"); call back; sink~write(c["ADDITIONAL"]~makeString("L", " ") || "0a"x); return 126
back: w~env = env; w~cwd = cwd; w~opts = opts; w~user = was; w~status = status; return

/* crontab [-u USER] [-l | -r | FILE | -]. -e needs an editor, which is not modelled */
::class CageCrontab subclass FileTool
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
::constant does "identity"
::method run
  use strict arg exec, argv, io
  w = exec~world; if \w~clock~runs then return .UnmodelledCommand~new~run(exec, argv, io)
  o = self~opts(argv, io, "lre", "u", "", "iVns"); if o == .nil then return 1; who = w~user
  if o~hasIndex("u") then do; if w~user \== "root" then do; self~err(io, "must be privileged to use -u"); return 1; end; who = o["u"]; if .CageAccounts~homeOf(w, who) == "" then do; self~err(io, "crontab:  user `" || who || "' unknown"); return 1; end; end
  p = .CageCron~spool || who; n = w~node(p); if o~hasIndex("e") then self~nm("crontab", "-e (it opens an editor). crontab FILE, or: echo '0 3 * * * COMMAND' | crontab -, does it here;")
  if o~hasIndex("l") then do; if n == .nil then do; self~err(io, "no crontab for" who); return 1; end; self~out(io, n["data"]); return 0; end
  if o~hasIndex("r") then do; if n == .nil then do; self~err(io, "no crontab for" who); return 1; end; w~remove(p); return 0; end
  f = "-"; if o["ops"]~items > 0 then f = o["ops"][1]; if f == "-" then text = io["in"]; else do; q = w~node(f); why = w~whyNot(f, "r"); if q == .nil | why \== "" then do; self~err(io, f || ":" why); return 1; end; text = q["data"]; end
  r = .CageCron~read(text, who, .false); if r~isA(.String) then do; self~err(io, '"' || f || '":' || r~word(1) || ": bad" r~subword(2)); self~err(io, "errors in crontab file, can't install."); return 1; end
  if text \== "", text~right(1) \== "0a"x then do; self~err(io, "new crontab file is missing newline before EOF, can't install."); return 1; end
  n = w~file(p, text, "0600"); n["owner"] = who; n["group"] = "crontab"; return 0

/* run-parts [--test] [--report] [-v] FOLDER of Debian: the programs of a folder, in their order, if their names have no dot */
::class CageRunParts subclass FileTool
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
::constant does "identity"
::method run
  use strict arg exec, argv, io
  w = exec~world; if \w~clock~runs then return .UnmodelledCommand~new~run(exec, argv, io)
  o = self~opts(argv, io, "tRv", "", "--test=t --report=R --verbose=v", "aluh"); if o == .nil then return 1; if o["ops"]~items \= 1 then do; self~err(io, "run-parts: missing operand"); self~help(io, "run-parts"); return 1; end
  d = o["ops"][1]; if \w~isDir(d) then do; self~err(io, "run-parts: failed to open directory" d || ":" w~whyNot(d, "")); return 1; end; st = 0
  do f over w~children(d)
    p = d~strip("T", "/") || "/" || f; n = w~node(p); if .CageCron~badName(f) | n == .nil then iterate; if n["type"] \== "f" then iterate
    if n["mode"]~right(3)~verify("1357", "M") = 0 then iterate
    if o~hasIndex("t") then do; self~out(io, p || "0a"x); iterate; end; if o~hasIndex("v") then self~err(io, "run-parts: executing" p)
    if \o~hasIndex("R") then code = shellStart(exec, .array~of(p), io, "run-parts")
    else do
      box = .ShellSink~new("T1", "", w); own = io~copy; own[1] = box; own[2] = box; code = shellStart(exec, .array~of(p), own, "run-parts"); t = box~buf~string; if t \== "" then self~out(io, p || ":" || "0a"x || t); end
    if code \= 0 then do; self~err(io, "run-parts:" p "exited with return code" code); st = 1; end
  end
  return st

/* ------------------------------------------------------------------ the timers of systemd */
::class CageTimer public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
::constant stamps "/var/lib/systemd/timers/stamp-"
/* "1h 30min", "90", "5 minutes" -> seconds, or "" */
::method span class
  use strict arg t
  t = t~lower~strip; if t == "" then return ""; sum = 0
  do while t \== ""
    k = t~verify("0123456789."); if k = 1 then return ""; if k = 0 then return sum + t; n = t~left(k - 1); t = t~substr(k)~strip("L"); k = t~verify("abcdefghijklmnopqrstuvwxyz"); if k = 0 then k = t~length + 1; unit = t~left(k - 1); t = t~substr(k)~strip
    select
      when wordpos(unit, "s sec second seconds") > 0 | unit == "" then f = 1; when wordpos(unit, "m min minute minutes") > 0 then f = 60; when wordpos(unit, "h hr hour hours") > 0 then f = 3600; when wordpos(unit, "d day days") > 0 then f = 86400
      when wordpos(unit, "w week weeks") > 0 then f = 604800; when wordpos(unit, "month months") > 0 then f = 2629800; when wordpos(unit, "y year years") > 0 then f = 31557600; otherwise return ""
    end
    sum = sum + n * f
  end
  return sum
::method target class; use strict arg u, name; t = u["keeper"]~one(u, "timer.unit"); if t \== "" then return t; return name~left(name~length - 6) || ".service"
/* start -> "" or "bad" */
::method start class
  use strict arg w, name, u
  known = "unit.description unit.documentation unit.requires unit.after unit.wants timer.oncalendar timer.onbootsec timer.onstartupsec timer.onactivesec timer.onunitactivesec timer.onunitinactivesec timer.persistent timer.unit timer.accuracysec timer.randomizeddelaysec install.wantedby"; any = .false; keeper = u["keeper"]
  do k over u["keys"]~allIndexes~sort
    if wordpos(k, known) = 0 then raise syntax 93.900 array("systemd: the key" k~substr(k~pos(".") + 1) "in" u["path"] "is not modelled")
    if k == "timer.oncalendar" then do v over u["keys"][k]; if .CageCalendar~systemd(v) == .nil then keeper~say(u, "systemd[1]", u["path"] || ": Failed to parse calendar specification, ignoring:" v); else any = .true; end
    else if k~left(8) == "timer.on" then do v over u["keys"][k]; if self~span(v) == "" then keeper~say(u, "systemd[1]", u["path"] || ": Failed to parse timer value, ignoring:" v); else any = .true; end
  end
  if \any then do; keeper~say(u, "systemd[1]", name || ": Timer unit lacks value setting. Refusing."); return "bad"; end
  if keeper~unit(w, self~target(u, name)) == .nil then do; keeper~say(u, "systemd[1]", name || ": Refusing to start, unit" self~target(u, name) "to trigger not loaded."); return "bad"; end
  if keeper~one(u, "timer.randomizeddelaysec", "0") \= "0" then keeper~say(u, "(virtual machine)", name || ": RandomizedDelaySec is not modelled; the timer is on time")
  u["startedAt"] = w~clock~now; u~remove("bootDone"); u["active"] = "active"; u["sub"] = "waiting"; keeper~say(u, "systemd[1]", "Started" keeper~title(u, name) || "."); self~plan(w, name, u, .true)
  if u~hasIndex("nextAt") then if u["nextAt"] <= w~clock~now then self~fire(w, name, u); return ""          /* Persistent=true: what was missed is done now */
::method stop class
  use strict arg w, name, u
  if u["active"] \== "active" then return; u["active"] = "inactive"; u["sub"] = "dead"; u~remove("nextAt"); u["keeper"]~say(u, "systemd[1]", name || ": Deactivated successfully."); u["keeper"]~say(u, "systemd[1]", "Stopped" u["keeper"]~title(u, name) || ".")
/* when next? */
::method plan class
  use strict arg w, name, u, fresh = .false
  now = w~clock~now; keys = u["keys"]; best = ""; s = w~services~at(self~target(u, name)); persistent = wordpos(u["keeper"]~one(u, "timer.persistent", "no")~lower, "yes true on 1") > 0
  if keys~hasIndex("timer.oncalendar") then do v over keys["timer.oncalendar"]
    c = .CageCalendar~systemd(v); if c == .nil then iterate; base = now; if fresh, persistent then do; n = w~node(self~stamps || name); if n \== .nil then base = min(now, w~clock~of(n)); else w~file(self~stamps || name, ""); end
    t = c~next(base); if t \== "" then if t <= now, base < now then t = now; best = self~sooner(best, t)
  end
  if \u~hasIndex("bootDone") then do
    do k over .array~of("timer.onbootsec", "timer.onstartupsec"); if keys~hasIndex(k) then do v over keys[k]; x = self~span(v); if x \== "" then best = self~sooner(best, max(now, w~clock~boot + x)); end; end
    if keys~hasIndex("timer.onactivesec") then do v over keys["timer.onactivesec"]; x = self~span(v); if x \== "" then best = self~sooner(best, u["startedAt"] + x); end
  end
  if s \== .nil then do
    if keys~hasIndex("timer.onunitactivesec"), s~hasIndex("activeAt") then do v over keys["timer.onunitactivesec"]; x = self~span(v); if x \== "" then best = self~sooner(best, max(now, s["activeAt"] + x)); end
    if keys~hasIndex("timer.onunitinactivesec"), s~hasIndex("activeAt"), s["active"] \== "active" then do v over keys["timer.onunitinactivesec"]; x = self~span(v); if x \== "" then best = self~sooner(best, max(now, s["activeAt"] + x)); end
  end
  if best == "" then do; u~remove("nextAt"); u["sub"] = "elapsed"; end; else do; u["nextAt"] = best~trunc; u["sub"] = "waiting"; if u["nextAt"] < best then u["nextAt"] = u["nextAt"] + 1; end
::method sooner class private; use strict arg a, b; if b == "" then return a; if a == "" then return b; return min(a, b)
::method fire class
  use strict arg w, name, u
  keeper = u["keeper"]; u["lastAt"] = w~clock~now; u["bootDone"] = .true; if u["keys"]~hasIndex("timer.oncalendar"), wordpos(keeper~one(u, "timer.persistent", "no")~lower, "yes true on 1") > 0 then w~file(self~stamps || name, "")~touched
  t = self~target(u, name); s = keeper~unit(w, t); if s \== .nil then if s["active"] \== "active" then self~begin(w, t, s); self~plan(w, name, u)
  /* a moment that is now would come again and again */
  if u~hasIndex("nextAt") then if u["nextAt"] <= w~clock~now then u["nextAt"] = w~clock~now + 1
::method begin class private
  use strict arg w, name, s
  signal on syntax name no
  s["keeper"]~start(w, name, s); return
no: s["keeper"]~say(s, "(virtual machine)", condition("O")["ADDITIONAL"]~makeString("L", " "))

/* ------------------------------------------------------------------ the clock of a machine */
::class CageHours public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
/* seconds of a DateTime, and back */
::method seconds class; use strict arg d; return (d - .DateTime~new(1970, 1, 1))~totalSeconds~trunc
::method momentOf class; use strict arg s; p = .ShellTime~parts(s); return .DateTime~new(p["y"], p["m"], p["d"], p["H"], p["Min"], p["S"])
/* the clock says now: everything that is due until then is done, in the order of its time, then of its name */
::method tick class
  use strict arg w, now
  was = w~clock~now; if was \== "" then if now < was then raise syntax 93.900 array("the clock of a machine does not go back"); w~clock~set(now); if was == "" then do; w~system~commandSet["uptime"] = .CageUptime; units = .nil; do u over w~services~allItems; if u~hasIndex("keeper") then units = u["keeper"]; end; if units \== .nil, wordpos(w~distro, "debian ubuntu") > 0 then .CageCron~install(w, units); do u over w~services~allItems; if u["active"] == "active" then u["since"] = now; end; do name over self~timers(w); .CageTimer~start(w, name, w~services[name]); end; .CageProcesses~list(w); return; end
  if now = was | w~clock~off then return; .CageCron~tick(w, was, now)
  do name over w~services~allIndexes~sort
    u = w~services[name]; if u~hasIndex("nextAt") then if u["nextAt"] <= now then .CageTimer~fire(w, name, u)
    if u~hasIndex("restartAt") then if u["restartAt"] <= now then do; u~remove("restartAt"); u["keeper"]~again(w, name, u); end
  end
::method timers class private; use strict arg w; out = .array~new; do n over w~services~allIndexes~sort; if n~right(6) == ".timer", w~services[n]["active"] == "active" then out~append(n); end; return out
::method due class
  use strict arg w
  if \w~clock~runs | w~clock~off then return ""; now = w~clock~now; best = .CageCron~due(w, now)
  do u over w~services~allItems; do k over .array~of("nextAt", "restartAt"); if u~hasIndex(k) then if best == "" | u[k] < best then best = u[k]; end; end
  if best \== "" then if best <= now then best = now + 1; return best
/* how long ago, as systemd writes it: "2h 5min", "1 day 3h"; "" for now */
::method since class
  use strict arg d
  select
    when d >= 31557600 then do; a = d % 31557600; b = d // 31557600 % 2629800; t = a "year" || copies("s", a > 1); if b > 0 then t = t b "month" || copies("s", b > 1); end
    when d >= 2629800 then do; a = d % 2629800; b = d // 2629800 % 86400; t = a "month" || copies("s", a > 1); if b > 0 then t = t b "day" || copies("s", b > 1); end
    when d >= 604800 then do; a = d % 604800; b = d // 604800 % 86400; t = a "week" || copies("s", a > 1); if b > 0 then t = t b "day" || copies("s", b > 1); end
    when d >= 172800 then t = d % 86400 "days"; when d >= 90000 then t = "1 day" d // 86400 % 3600 || "h"; when d >= 21600 then t = d % 3600 || "h"; when d >= 3600 then t = d % 3600 || "h" d // 3600 % 60 || "min"; when d >= 300 then t = d % 60 || "min"
    when d >= 60 then t = d % 60 || "min" d // 60 || "s"; when d >= 1 then t = d || "s"; otherwise t = ""
  end
  return t
/* uptime [-p | -s] */
::class CageUptime subclass FileTool public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
::constant does "identity"
::method run
  use strict arg exec, argv, io
  w = exec~world; if \w~clock~runs then return .UnmodelledCommand~new~run(exec, argv, io); o = self~opts(argv, io, "ps", "", "--pretty=p --since=s", ""); if o == .nil then return 1; d = w~clock~now - w~clock~boot; days = d % 86400; h = d // 86400 % 3600; m = d // 3600 % 60
  if o~hasIndex("s") then do; self~out(io, .ShellTime~format("%F %T", w~clock~boot) || "0a"x); return 0; end
  if o~hasIndex("p") then do; t = ""; if days >= 7 then do; t = days % 7 "week" || copies("s", days >= 14); days = days // 7; end; do q over .array~of(.array~of(days, "day"), .array~of(h, "hour"), .array~of(m, "minute")); if q[1] > 0 | (q[2] == "minute" & t == "") then t = t || copies(", ", t \== "") || q[1] q[2] || copies("s", q[1] \= 1); end; self~out(io, "up" t || "0a"x); return 0; end
  t = " " || .ShellTime~format("%T", w~clock~now) "up "; if days > 0 then t = t || days "day" || copies("s", days > 1) || ", "; if h > 0 then t = t || h~right(2) || ":" || m~right(2, 0); else t = t || m "min"; self~out(io, t || ",  1 user,  load average: 0.00, 0.00, 0.00" || "0a"x); return 0
