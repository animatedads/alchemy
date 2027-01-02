/* CagePsTasks.cls -- what a Windows machine does by itself: scheduled tasks (the cmdlets and schtasks), and powershell.exe and pwsh.exe as programs,
 * which is what nearly every task starts. The clock belongs to the cage (CageMachines.cls: CLOCK and NEXTDUE).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-02.
 * The exit codes of pwsh -File and -Command are read from PowerShell 7.4.6. Scheduled tasks are Windows only: all of that is general knowledge.
 */
::requires "PsShell.cls"
::requires "ShellClock.cls"
::options digits 20

/* ------------------------------------------------------------------ powershell.exe and pwsh.exe */
::class CagePsProgram public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
/* -> Array of what it wrote, what it wrote to the error stream, its exit code. shell: who started it. system: the account SYSTEM */
::method run class
  use strict arg shell, exe, words, system = .false
  pc = shell~pc; if exe == "pwsh", pc~dialect == "ps51" then return .array~of("", "", "none")
  policy = shell~processPolicy; i = 1; kind = ""; rest = .array~new; wd = ""
  do while i <= words~items, kind == ""
    w = words[i]; low = w~lower; i = i + 1; if low~left(1) == "/" then low = "-" || low~substr(2)
    select
      when low == "-noprofile" | low == "-nop" | low == "-nologo" | low == "-noninteractive" | low == "-noni" | low == "-sta" | low == "-mta" then nop
      when low == "-executionpolicy" | low == "-ep" | low == "-ex" | low == "-exec" then do; policy = words~at(i); i = i + 1; if policy == .nil then return .array~of("", "The argument '-ExecutionPolicy' needs a value." || "0a"x, 1)
        known = "Bypass RemoteSigned AllSigned Restricted Unrestricted Undefined"; k = wordpos(policy~lower, known~lower); if k = 0 then shell~nm(exe "-ExecutionPolicy" policy); policy = known~word(k); if policy == "Undefined" then policy = ""; end
      when low == "-windowstyle" | low == "-w" then i = i + 1
      when low == "-workingdirectory" | low == "-wd" then do; wd = words~at(i); i = i + 1; end
      when low == "-file" | low == "-f" then kind = "file"
      when low == "-command" | low == "-c" then kind = "command"
      when wordpos(low, "-noexit -encodedcommand -e -ec -enc -inputformat -outputformat -version -v -psconsolefile -configurationname -help -? -h -login -l -interactive -i -custompipename -settingsfile") > 0 then shell~nm(exe w)
      otherwise do; i = i - 1; if exe == "pwsh" then kind = "file"; else kind = "command"; end
    end
  end
  do k = i to words~items; rest~append(words[k]); end
  if kind == "" then shell~nm(exe "without -File and -Command (a prompt of its own)")
  if rest~items = 0 then shell~nm(exe "-" || kind "without a value")
  if system then child = .CageSystemShell~new(pc); else child = .PsShell~new(pc); do m over shell~modules; child~addModule(m); end; child~processPolicy = policy; child~keep = .true
  env = pc~env; cwd = pc~cwd; dialect = pc~dialect; using = .local~psUsingShell; pc~env = env~copy; if exe == "powershell" then pc~dialect = "ps51"; if wd \== "", wd \== .nil then if pc~isDir(wd) then pc~cwd = pc~norm(wd)
  signal on syntax name stopped
  if kind == "command" then do
    r = child~run(rest~makeString("L", " ")); code = r~status; if code~isA(.PsN) then code = code~v
  end
  else do
    f = rest[1]; n = pc~node(f); full = pc~norm(f); bad = n == .nil; if \bad then bad = n["type"] == "d"
    if bad then do
      if exe == "pwsh" then r = .array~of("", "The argument '" || f || "' is not recognized as the name of a script file. Check the spelling of the name, or if a path was included, verify that the path is correct and try again." || "0a"x, 64)
      else r = .array~of("", "The argument '" || f || "' to the -File parameter does not exist. Provide the path to an existing '.ps1' file as an argument to the -File parameter." || "0a"x, 4294770688)
      call back; return r
    end
    if full~lower~right(4) \== ".ps1" then shell~nm(exe "-File with a file that is no .ps1")
    line = "& '" || full~changeStr("'", "''") || "'"
    do k = 2 to rest~items; a = rest[k]; if a~left(1) == "-", a~subChar(2)~datatype("M") then line = line a; else line = line "'" || a~changeStr("'", "''") || "'"; end
    child~scriptExit = "?"; r = child~run(line); code = child~scriptExit
    /* exit gives its number. A script that an error ended, or that the policy did not let in, gives 1; one that only reported errors 0 (7.4.6) */
    if code == .nil then code = 0; else if code == "?" then code = 1; else if code~isA(.PsN) then code = code~v
  end
  call back; return .array~of(r~out, r~err, code)
stopped: call back; raise propagate
back: pc~env = env; pc~cwd = cwd; pc~dialect = dialect; .local~psUsingShell = using; return

/* the account SYSTEM may change everything on its machine */
::class CageSystemShell subclass PsShell
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::method mayChange; use strict arg kind, name; return .true

/* ------------------------------------------------------------------ one task */
::class CageTask public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::constant dayNames "Sunday Monday Tuesday Wednesday Thursday Friday Saturday"
::attribute name
::attribute path
::attribute about
::attribute user
::attribute highest
::attribute actions     /* Directories: exe args wd */
::attribute triggers    /* Directories: kind (once daily weekly startup logon) start every days on repeat for */
::attribute enabled
::attribute late        /* StartWhenAvailable */
::attribute last
::attribute result
::attribute nextAt
::attribute missed
::attribute note        /* what the virtual machine could not do in the last run */
::method init; self~path = "\"; self~about = ""; self~user = "user"; self~highest = .false; self~actions = .array~new; self~triggers = .array~new; self~enabled = .true; self~late = .false; self~last = ""; self~result = 267011; self~nextAt = ""; self~missed = 0; self~note = ""
::method state; if self~enabled then return "Ready"; return "Disabled"
::method text
  t = self~path || self~name "user" self~user self~highest self~state "late" self~late "last" self~last "result" self~result "next" self~nextAt
  do a over self~actions; t = t "| runs" a["exe"] a["args"] "in" a["wd"]; end; do g over self~triggers; t = t "|" g["kind"] g["start"] g["every"] g["on"] g["repeat"] g["for"]; end; return t
/* the first moment after t, or "" */
::method after
  use strict arg t
  best = ""; if \self~enabled then return ""; do g over self~triggers; x = self~class~next(g, t); if x \== "" then if best == "" | x < best then best = x; end; return best
::method next class
  use strict arg g, t
  s = g["start"]; k = g["kind"]
  select
    when k == "once" then do
      if s > t then return s; r = g["repeat"]; if r == "" then return ""; x = s + ((t - s) % r + 1) * r; if g["for"] \== "" then if x >= s + g["for"] then return ""; return x
    end
    when k == "daily" then do; if s > t then return s; d = g["every"] * 86400; return s + ((t - s) % d + 1) * d; end
    when k == "weekly" then do
      z = .ShellTime~floor(s, 86400); clock = s - z * 86400; week = z - .ShellTime~weekday(z); d = max(z, .ShellTime~floor(t, 86400))
      do 7 * g["every"] + 8; w = .ShellTime~weekday(d); if wordpos(w, g["on"]) > 0, (d - w - week) % 7 // g["every"] = 0 then if d * 86400 + clock > t, d >= z then return d * 86400 + clock; d = d + 1; end; return ""
    end
    otherwise return ""          /* at a start of the machine, and at a logon */
  end

/* ------------------------------------------------------------------ the clock of a Windows machine */
::class CageTasks public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::method plan class; use strict arg pc, t; t~nextAt = ""; if pc~clock == .nil then return; t~nextAt = t~after(pc~clock~time)
::method ordered class          /* by the time that is due, then by name */
  use strict arg pc
  out = .array~new; do t over pc~tasks; k = out~items; do while k > 0; if out[k]~nextAt < t~nextAt | (out[k]~nextAt = t~nextAt & out[k]~name~caselessCompareTo(t~name) <= 0) then leave; k = k - 1; end; if k = 0 then out~insert(t, .nil); else out~insert(t, k); end; return out
::method tick class
  use strict arg machine, now
  pc = machine~world; c = pc~clock; was = c~now; c~set(now); if was == "" then do; do t over pc~tasks; self~plan(pc, t); end; return; end; if c~off then return
  do t over self~ordered(pc); if t~nextAt \== "" then if t~nextAt <= now then do; self~start(machine, t); self~plan(pc, t); end; end
::method due class
  use strict arg pc
  c = pc~clock; if c == .nil then return ""; if \c~hasMethod("OFF") then return ""; if c~now == "" | c~off then return ""; best = ""; do t over pc~tasks; if t~nextAt \== "" then if best == "" | t~nextAt < best then best = t~nextAt; end
  if best \== "" then if best <= c~now then best = c~now + 1; return best
/* the machine has power again: what was missed, then the tasks of the start. After a start the same person is logged on again */
::method started class
  use strict arg machine
  pc = machine~world; c = pc~clock; if c == .nil then return; if \c~hasMethod("OFF") then return; c~off = .false; if c~now == "" then return; c~boot = c~now
  do t over self~ordered(pc)
    if t~nextAt \== "" then if t~nextAt <= c~now then do; if t~late then self~start(machine, t); else do; x = t~nextAt; do 1000 while x \== ""; if x > c~now then leave; t~missed = t~missed + 1; x = t~after(x); end; end; end
    self~plan(pc, t)
  end
  do t over pc~tasks; if t~enabled then do g over t~triggers; if g["kind"] == "startup" | g["kind"] == "logon" then do; self~start(machine, t); leave; end; end; end
::method start class
  use strict arg machine, t
  pc = machine~world; if pc~clock \== .nil then t~last = pc~clock~time; else t~last = ""; t~note = ""; t~result = 0; t~missed = 0
  env = pc~env; cwd = pc~cwd; home = pc~home; e = env~copy; system = t~user == "SYSTEM"
  if system then do; e["USERNAME"] = e["COMPUTERNAME"] || "$"; h = "C:\Windows\System32\config\systemprofile"; e["USERPROFILE"] = h; e["HOMEPATH"] = h~substr(3); e["APPDATA"] = h || "\AppData\Roaming"; e["LOCALAPPDATA"] = h || "\AppData\Local"; e["TEMP"] = "C:\Windows\Temp"; e["TMP"] = e["TEMP"]; pc~home = h; end
  pc~env = e
  do a over t~actions
    pc~cwd = "C:\Windows\System32"; if a["wd"] \== "" then do; if \pc~isDir(a["wd"]) then do; t~result = 2147942667; leave; end; pc~cwd = pc~norm(a["wd"]); end          /* 0x8007010B */
    t~result = self~do(machine, t, a, system); if t~result = 2147942402 then leave
  end
  pc~env = env; pc~cwd = cwd; pc~home = home
::method do class private          /* one action -> its code */
  use strict arg machine, t, a, system
  pc = machine~world; if system then shell = .CageSystemShell~new(pc); else shell = .PsShell~new(pc); do m over machine~powershell~modules; shell~addModule(m); end; shell~keep = .true
  name = a["exe"]~strip~strip("B", '"'); do k over pc~env~allIndexes; name = name~caselessChangeStr("%" || k || "%", pc~env[k]); end
  args = a["args"]; do k over pc~env~allIndexes; args = args~caselessChangeStr("%" || k || "%", pc~env[k]); end
  leaf = name~substr(name~lastPos("\") + 1)~lower; if leaf~right(4) == ".exe" then leaf = leaf~left(leaf~length - 4)
  signal on syntax name no
  select
    when leaf == "powershell" | leaf == "pwsh" then do
      r = .CagePsProgram~run(shell, leaf, self~words(args), system); if r[3] == "none" then return 2147942402; self~keepNote(t, r[2]); return r[3]; end
    when leaf == "cmd" then do; q = args~strip; if q~lower~left(2) \== "/c" then shell~nm("cmd.exe without /c in a task"); q = q~substr(3)~strip; if q~left(1) == '"', q~right(1) == '"', q~countStr('"') = 2 then q = q~substr(2, q~length - 2); line = "cmd /c '" || q~changeStr("'", "''") || "'"; end
    otherwise do
      n = pc~node(name); if name~pos("\") = 0 then do; f = shell~findInPath(name~lower); if f \== "" then do; n = pc~node(f); name = f; end; end
      if n == .nil then do
        if shell~nativeFor(leaf) == .nil, wordpos(leaf, shell~knownPrograms "whoami net sc tasklist") = 0 then return 2147942402          /* 0x80070002: the file is not there */
        name = leaf; end
      else do; if n["type"] == "d" then return 2147942405; if name~lower~right(4) == ".ps1" then return 2147942593; end          /* 0x800700C1: a script is no program */
      line = "& '" || name~changeStr("'", "''") || "'"; do w over self~words(args); line = line "'" || w~changeStr("'", "''") || "'"; end
    end
  end
  r = shell~run(line); self~keepNote(t, r~err); code = shell~exitSave[1]; if code == .nil then return 0; if code~isA(.PsN) then return code~v; return code
no: t~note = condition("O")["ADDITIONAL"]~makeString("L", " "); return 1
::method keepNote class private; use strict arg t, text; do l over text~makeArray("0a"x); if l~pos("not modelled") > 0 then t~note = l; end
::method words class          /* a line of arguments as Windows splits it */
  use strict arg line
  out = .array~new; w = ""; open = .false; any = .false; i = 1
  do while i <= line~length
    c = line~subChar(i); if c == "\", line~subChar(i + 1) == '"' then do; w = w || '"'; any = .true; i = i + 2; iterate; end
    if c == '"' then do; open = \open; any = .true; end; else if c == " ", \open then do; if any then out~append(w); w = ""; any = .false; end; else do; w = w || c; any = .true; end; i = i + 1
  end
  if any then out~append(w); return out

/* ------------------------------------------------------------------ the cmdlets */
::class CageTaskCmdlets public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::method init; expose machine; use strict arg machine
::method cmdlets
  expose t
  if \var("T") then do
    t = .directory~new; t["new-scheduledtasktrigger"] = "once! daily! weekly! atstartup! atlogon! at daysinterval weeksinterval daysofweek repetitioninterval repetitionduration randomdelay user"
    t["new-scheduledtaskaction"] = "execute argument workingdirectory id"; t["new-scheduledtaskprincipal"] = "userid logontype runlevel id groupid"
    t["new-scheduledtasksettingsset"] = "startwhenavailable! allowstartifonbatteries! dontstopifgoingonbatteries! runonlyifnetworkavailable! waketorun! hidden! disable! executiontimelimit restartcount restartinterval multipleinstances priority"
    t["register-scheduledtask"] = "taskname taskpath action trigger principal settings user runlevel description force! password xml inputobject"; t["get-scheduledtask"] = "taskname taskpath"; t["get-scheduledtaskinfo"] = "taskname taskpath inputobject"
    do v over .array~of("start", "stop", "enable", "disable", "unregister"); t[v || "-scheduledtask"] = "taskname taskpath inputobject"; end; t["set-scheduledtask"] = "taskname taskpath action trigger principal settings user password"; t["new-scheduledtask"] = "action trigger principal settings description"
  end
  return t
::method positionals; t = .directory~new; do k over self~cmdlets~allIndexes; t[k] = 1; end; t["new-scheduledtasktrigger"] = 0; t["new-scheduledtasksettingsset"] = 0; t["register-scheduledtask"] = 2; return t
::method yields; use strict arg low; return .true
::method text; use strict arg shell, v; if v~type == "scheduledtask" then return "MSFT_ScheduledTask (TaskName =" '"' || v~get("TaskName") || '", TaskPath = "' || v~get("TaskPath") || '")'; return .nil
::method natives; return "schtasks powershell pwsh"
::method now private; expose machine; use strict arg shell, what; c = machine~world~clock; if c == .nil then shell~nm(what "on a machine without a clock"); return c~time
::method moment private          /* -At: a date, or a text such as 3am and 03:00 */
  use strict arg shell, v, now
  if v~isA(.PsDate) then return v~seconds; t = .ShellTime~read(shell~str(v), now); if t == "" then shell~perr("New-ScheduledTaskTrigger: Cannot bind parameter 'At'. Cannot convert value" '"' || shell~str(v) || '"' "to type" '"System.DateTime".' "Error:" '"String' "'" || shell~str(v) || "' was not recognized as a valid DateTime." || '"'); return t
::method trigger private          /* a trigger that is there already in time goes to its next moment when it is registered */
  use strict arg kind, start, every = 1, on = "", repeat = "", for = ""
  d = .directory~new; d["kind"] = kind; d["start"] = start; d["every"] = every; d["on"] = on; d["repeat"] = repeat; d["for"] = for; return d
::method wrapTrigger private
  use strict arg g
  o = .PsObj~new("tasktrigger"); o~set("Enabled", .PsTrue); if g["start"] \== "" then o~set("StartBoundary", .ShellTime~format("%FT%TZ", g["start"])); if g["kind"] == "daily" then o~set("DaysInterval", .PsN~new(g["every"] + 0)); if g["kind"] == "weekly" then o~set("WeeksInterval", .PsN~new(g["every"] + 0)); o~set("_g", g); return o
::method run
  expose machine
  use strict arg shell, low, b
  n = b["named"]; out = .array~new; pc = machine~world
  select
    when low == "new-scheduledtasktrigger" then do
      kinds = .array~new; do k over .array~of("once", "daily", "weekly", "atstartup", "atlogon"); if shell~has(b, k) then kinds~append(k); end
      if kinds~items \= 1 then shell~perr("New-ScheduledTaskTrigger: Parameter set cannot be resolved using the specified named parameters. One or more parameters issued cannot be used together or an insufficient number of parameters were provided."); k = kinds[1]
      do x over .array~of("randomdelay", "user"); if n~hasIndex(x) then shell~nm("New-ScheduledTaskTrigger -" || x); end
      if k == "atstartup" | k == "atlogon" then do; out~append(self~wrapTrigger(self~trigger(k~substr(3), ""))); return out; end
      now = self~now(shell, "New-ScheduledTaskTrigger"); if \n~hasIndex("at") then shell~nm("asking at the keyboard for -At"); at = self~moment(shell, n["at"], now); every = 1; on = ""; rep = ""; for = ""
      if k == "daily", n~hasIndex("daysinterval") then every = shell~str(n["daysinterval"]); if k == "weekly", n~hasIndex("weeksinterval") then every = shell~str(n["weeksinterval"]); if \every~datatype("W") then shell~nm("this interval"); if every < 1 then shell~nm("an interval of" every)
      if k == "weekly" then do; if \n~hasIndex("daysofweek") then shell~nm("asking at the keyboard for -DaysOfWeek"); do v over shell~enum(n["daysofweek"]); do w over shell~str(v)~makeArray(","); w = w~strip; q = wordpos(w~lower, .CageTask~dayNames~lower); if q = 0 then if w~datatype("W") then q = w + 1; else shell~perr("New-ScheduledTaskTrigger: Cannot bind parameter 'DaysOfWeek'. Cannot convert value" '"' || w || '"' "to type" '"System.DayOfWeek".'); on = on q - 1; end; end; end
      if n~hasIndex("repetitioninterval") | n~hasIndex("repetitionduration") then do
        if k \== "once" then shell~perr("New-ScheduledTaskTrigger: Parameter set cannot be resolved using the specified named parameters. One or more parameters issued cannot be used together or an insufficient number of parameters were provided.")
        if n~hasIndex("repetitioninterval") then rep = shell~toSpan(n["repetitioninterval"])~seconds; if n~hasIndex("repetitionduration") then for = shell~toSpan(n["repetitionduration"])~seconds; if rep \== "" then if rep < 60 then shell~nm("a RepetitionInterval of less than a minute (Windows refuses it)"); end
      out~append(self~wrapTrigger(self~trigger(k, at, every, on~strip, rep, for))); return out
    end
    when low == "new-scheduledtaskaction" then do
      exe = shell~p(b, "execute", 1); if exe == .nil then shell~nm("asking at the keyboard for -Execute"); o = .PsObj~new("taskaction"); o~set("Id", ""); o~set("Arguments", ""); if n~hasIndex("argument") then o~set("Arguments", shell~str(n["argument"])); o~set("Execute", shell~str(exe)); o~set("WorkingDirectory", ""); if n~hasIndex("workingdirectory") then o~set("WorkingDirectory", shell~str(n["workingdirectory"])); out~append(o); return out
    end
    when low == "new-scheduledtaskprincipal" then do
      if n~hasIndex("groupid") then shell~nm("New-ScheduledTaskPrincipal -GroupId"); u = shell~p(b, "userid", 1); if u == .nil then shell~nm("asking at the keyboard for -UserId"); o = .PsObj~new("taskprincipal"); o~set("UserId", self~account(shell, u)); o~set("RunLevel", "Limited"); if n~hasIndex("runlevel") then o~set("RunLevel", self~level(shell, n["runlevel"])); out~append(o); return out
    end
    when low == "new-scheduledtasksettingsset" then do
      do x over .array~of("disable", "runonlyifnetworkavailable", "restartcount", "restartinterval"); if n~hasIndex(x) then shell~nm("New-ScheduledTaskSettingsSet -" || x); end; o = .PsObj~new("tasksettings"); o~set("StartWhenAvailable", psB(shell~has(b, "startwhenavailable"))); out~append(o); return out
    end
    when low == "new-scheduledtask" | low == "set-scheduledtask" then shell~nm(b["name"])
    when low == "register-scheduledtask" then do
      do x over .array~of("xml", "inputobject"); if n~hasIndex(x) then shell~nm("Register-ScheduledTask -" || x); end; if n~hasIndex("password") then shell~nm("Register-ScheduledTask -Password (no password is kept here)")
      v = shell~p(b, "taskname", 1); if v == .nil | \n~hasIndex("action") then shell~nm("asking at the keyboard for -TaskName or -Action"); t = .CageTask~new; t~name = shell~str(v); t~user = pc~env["USERNAME"]; if n~hasIndex("taskpath") then t~path = self~folder(shell~str(n["taskpath"])); k = t~name~lastPos("\"); if k > 0 then do; t~path = self~folder(t~name~left(k)); t~name = t~name~substr(k + 1); end
      do a over shell~enum(n["action"]); if \a~isA(.PsObj) then shell~perr("Register-ScheduledTask: Cannot process argument transformation on parameter 'Action'. Cannot convert the" '"' || shell~str(a) || '"' "value to type" '"Microsoft.Management.Infrastructure.CimInstance".'); d = .directory~new; d["exe"] = shell~str(a~get("Execute")); d["args"] = shell~str(a~get("Arguments")); d["wd"] = shell~str(a~get("WorkingDirectory")); t~actions~append(d); end
      if n~hasIndex("trigger") then do g over shell~enum(n["trigger"]); t~triggers~append(g~get("_g")); end
      if n~hasIndex("principal") then do; t~user = n["principal"]~get("UserId"); t~highest = n["principal"]~get("RunLevel") == "Highest"; end; if n~hasIndex("user") then t~user = self~account(shell, n["user"]); if n~hasIndex("runlevel") then t~highest = self~level(shell, n["runlevel"]) == "Highest"
      if n~hasIndex("settings") then t~late = psTruthy(n["settings"]~get("StartWhenAvailable")); if n~hasIndex("description") then t~about = shell~str(n["description"])
      if t~user \== "SYSTEM", \t~user~caselessEquals(pc~env["USERNAME"]) then shell~nm("a task for another person (" || t~user || ": Windows asks the password, or whether that person is logged on)")
      if (t~user == "SYSTEM" | t~highest), \shell~mayChange("file", "C:\Windows\System32\Tasks\" || t~name) then do; shell~cmdErr(b, "Access is denied."); return out; end
      old = self~named(t~path, t~name); if old \== .nil then do; if \shell~has(b, "force") then do; shell~cmdErr(b, "Cannot create a file when that file already exists."); return out; end; pc~tasks~delete(pc~tasks~index(old)); end
      pc~tasks~append(t); pc~effect("task" t~path || t~name); .CageTasks~plan(pc, t); return self~shown(.array~of(t))
    end
    otherwise do
      list = self~asked(shell, b, low); if list~items = 0 then return out
      select
        when low == "get-scheduledtask" then return self~shown(list)
        when low == "get-scheduledtaskinfo" then do t over list
          o = .PsObj~new("custom"); if t~last == "" then o~set("LastRunTime", .PsDate~of(1999, 11, 30)); else o~set("LastRunTime", .PsDate~new(t~last)); o~set("LastTaskResult", .PsN~new(t~result + 0)); o~set("NextRunTime", .PsNull); if t~nextAt \== "" then o~set("NextRunTime", .PsDate~new(t~nextAt)); o~set("NumberOfMissedRuns", .PsN~new(t~missed)); o~set("TaskName", t~name); o~set("TaskPath", t~path); o~set("PSComputerName", ""); out~append(o)
          if t~note \== "" then shell~said("virtual machine: in its last run the task" t~name "met this:" t~note || "0a"x)
        end
        when low == "stop-scheduledtask" then nop          /* a task here is at its end as soon as it began */
        otherwise do t over list
          if t~user == "SYSTEM" | t~highest then if \shell~mayChange("file", "C:\Windows\System32\Tasks\" || t~name) then do; shell~cmdErr(b, "Access is denied."); iterate; end
          if low == "start-scheduledtask" then do; if \t~enabled then do; shell~cmdErr(b, "The task is disabled."); iterate; end; .CageTasks~start(machine, t); .CageTasks~plan(pc, t); iterate; end
          if low == "unregister-scheduledtask" then do; c = n~at("confirm"); if c == .nil then shell~nm("the question of Unregister-ScheduledTask (give -Confirm:$false)"); if psTruthy(c) then shell~nm("the question of Unregister-ScheduledTask"); pc~tasks~delete(pc~tasks~index(t)); iterate; end
          t~enabled = low == "enable-scheduledtask"; .CageTasks~plan(pc, t); out~appendAll(self~shown(.array~of(t)))
        end
      end
      return out
    end
  end
::method account private; use strict arg shell, v; u = shell~str(v); k = u~lastPos("\"); leaf = u~substr(k + 1); if wordpos(leaf~upper, "SYSTEM S-1-5-18") > 0 then return "SYSTEM"; if wordpos(leaf~upper~translate("_", " "), "LOCAL_SERVICE NETWORK_SERVICE LOCALSERVICE NETWORKSERVICE") > 0 then shell~nm("a task of" u); return leaf
::method level private; use strict arg shell, v; t = shell~str(v)~lower; if t == "highest" then return "Highest"; if t == "limited" then return "Limited"; shell~perr("Cannot process argument transformation on parameter 'RunLevel'. Cannot convert value" '"' || shell~str(v) || '"' "to type" '"Microsoft.PowerShell.Cmdletization.GeneratedTypes.ScheduledTask.RunLevelEnum".')
::method folder private; use strict arg p; p = p~strip("B", "\"); if p == "" then return "\"; return "\" || p || "\"
::method named private; expose machine; use strict arg path, name; do t over machine~world~tasks; if t~name~caselessEquals(name), t~path~caselessEquals(path) then return t; end; return .nil
::method shown private
  use strict arg list
  out = .array~new; do t over list; o = .PsObj~new("scheduledtask"); o~set("TaskPath", t~path); o~set("TaskName", t~name); o~set("State", t~state); o~set("Description", t~about); o~set("Author", t~user); o~set("_t", t); out~append(o)
    a = .array~new; do d over t~actions; x = .PsObj~new("taskaction"); x~set("Id", ""); x~set("Arguments", d["args"]); x~set("Execute", d["exe"]); x~set("WorkingDirectory", d["wd"]); a~append(x); end; o~set("Actions", a); g = .array~new; do d over t~triggers; g~append(self~wrapTrigger(d)); end; o~set("Triggers", g); end
  if out~items > 0 then do; out[1]~set("_first", .PsTrue); out[out~items]~set("_last", .PsTrue); end; return out
::method asked private          /* the tasks that are named, or come down the pipe; each that is not there is an error */
  expose machine
  use strict arg shell, b, low
  n = b["named"]; out = .array~new; given = shell~p(b, "taskname", 1); from = .array~new; if n~hasIndex("inputobject") then from = shell~enum(n["inputobject"]); else if b["input"] \== .nil then from = shell~enum(b["input"])
  if given == .nil & from~items > 0 then do; do x over from; if x~isA(.PsObj), x~type == "scheduledtask" then do; if machine~world~tasks~hasItem(x~get("_t")) then out~append(x~get("_t")); end; else shell~nm("piping this into" b["name"]); end; return out; end
  if given == .nil & b["input"] \== .nil then return out
  path = ""; if n~hasIndex("taskpath") then path = shell~str(n["taskpath"])~lower; if given == .nil then do; if low \== "get-scheduledtask", low \== "unregister-scheduledtask" then shell~nm("asking at the keyboard for -TaskName"); given = "*"; end
  do v over shell~enum(given)
    name = shell~str(v); hit = .false; wild = name~verify("*?[", "M") > 0 & wordpos(low, "get-scheduledtask unregister-scheduledtask") > 0; k = name~lastPos("\"); want = path; if k > 0 then do; want = self~folder(name~left(k))~lower; name = name~substr(k + 1); end
    do t over self~sorted
      if want \== "" then if \psTruthy(shell~binop("like", t~path~lower, want, .false)) then iterate; if wild then ok = psTruthy(shell~binop("like", t~name~lower, name~lower, .false)); else ok = t~name~caselessEquals(name); if ok then do; out~append(t); hit = .true; end
    end
    if \hit, \wild then if wordpos(low, "start-scheduledtask get-scheduledtaskinfo stop-scheduledtask enable-scheduledtask disable-scheduledtask") > 0 then shell~cmdErr(b, "The system cannot find the file specified."); else shell~cmdErr(b, "No MSFT_ScheduledTask objects found with property 'TaskName' equal to '" || name || "'.  Verify the value of the property and retry.")
  end
  return out
::method sorted private; expose machine; a = .array~new; do t over machine~world~tasks; k = a~items; do while k > 0; if (a[k]~path || a[k]~name)~caselessCompareTo(t~path || t~name) <= 0 then leave; k = k - 1; end; if k = 0 then a~insert(t, .nil); else a~insert(t, k); end; return a
::method display
  use strict arg shell, o
  nl = "0a"x
  if o~type == "taskaction" then return nl || "Id               :" o~get("Id") || nl || "Arguments        :" o~get("Arguments") || nl || "Execute          :" o~get("Execute") || nl || "WorkingDirectory :" o~get("WorkingDirectory") || nl || "PSComputerName   : " || nl || nl
  if o~type == "tasktrigger" then do
    g = o~get("_g"); s = nl || "Enabled            : True" || nl || "EndBoundary        : " || nl || "ExecutionTimeLimit : " || nl || "Id                 : " || nl || "Repetition         : MSFT_TaskRepetitionPattern" || nl || "StartBoundary      : "; if o~has("StartBoundary") then s = s || o~get("StartBoundary"); s = s || nl
    if g["kind"] == "daily" then s = s || "DaysInterval       :" g["every"] || nl; if g["kind"] == "weekly" then do; k = 0; do w over g["on"]~makeArray(" "); k = k + 2 ** w; end; s = s || "DaysOfWeek         :" k || nl; end; s = s || "RandomDelay        : " || nl; if g["kind"] == "weekly" then s = s || "WeeksInterval      :" g["every"] || nl; return s || "PSComputerName     : " || nl || nl
  end
  if o~type \== "scheduledtask" then return .nil; s = ""
  if psTruthy(o~get("_first")) then s = nl || "TaskPath"~left(46) "TaskName"~left(33) "State" || nl || "--------"~left(46) "--------"~left(33) "-----" || nl
  s = s || shell~fmtCut(o~get("TaskPath"), 46)~left(46) shell~fmtCut(o~get("TaskName"), 33)~left(33) o~get("State") || nl; if psTruthy(o~get("_last")) then s = s || nl; return s

/* ------------------------------------------------------------------ the programs */
::method runNative
  use strict arg shell, exe, words
  if exe \== "schtasks" then do
    r = .CagePsProgram~run(shell, exe, words); if r[3] == "none" then shell~perr("The term '" || exe || "' is not recognized as the name of a cmdlet, function, script file, or operable program. Check the spelling of the name, or if a path was included, verify that the path is correct and try again.")
    if r[2] \== "" then shell~said(r[2]); shell~exitOf(r[3]); t = r[1]; if t == "" then return .array~new; return t~makeArray("0a"x)
  end
  return self~schtasks(shell, words)
::method schtasks private
  expose machine
  use strict arg shell, words
  pc = machine~world; o = .directory~new; verb = ""; i = 1
  do while i <= words~items
    w = words[i]~lower; if w~left(1) == "-" then w = "/" || w~substr(2); i = i + 1
    if wordpos(w, "/create /query /run /delete /change /end") > 0 then do; verb = w; iterate; end; if wordpos(w, "/f /v /nh /enable /disable") > 0 then do; o[w] = 1; iterate; end
    if wordpos(w, "/tn /tr /sc /st /mo /ru /rl /d /fo /sd") = 0 then shell~nm("schtasks" words[i - 1]); if i > words~items then return self~wrong(shell, "Invalid syntax. Value expected for '" || w || "'."); o[w] = words[i]; i = i + 1
  end
  if verb == "" then verb = "/query"; tn = o~at("/tn"); if tn == .nil, verb \== "/query" then return self~wrong(shell, "Invalid syntax. Mandatory option 'tn' is missing."); path = "\"; name = tn; if tn \== .nil then do; k = tn~lastPos("\"); if k > 0 then path = self~folder(tn~left(k)); name = tn~substr(k + 1); end
  t = .nil; if tn \== .nil then t = self~named(path, name); if tn \== .nil, t == .nil, verb \== "/create" then return self~wrong(shell, "The system cannot find the file specified.")
  if t \== .nil, verb \== "/query" then if (t~user == "SYSTEM" | t~highest), \shell~mayChange("file", "C:\Windows\System32\Tasks\" || name) then return self~wrong(shell, "Access is denied.")
  shell~exitOf(0)
  select
    when verb == "/create" then do
      if \o~hasIndex("/tr") | \o~hasIndex("/sc") then return self~wrong(shell, "Invalid syntax. /TR and /SC option is mandatory."); now = self~now(shell, "schtasks /create"); sc = o["/sc"]~lower; mo = o~at("/mo"); if mo == .nil then mo = 1; else if \mo~datatype("W") then shell~nm("schtasks /mo" mo); st = now - now // 60
      if o~hasIndex("/sd") then shell~nm("schtasks /sd"); if o~hasIndex("/st") then do; st = ""; if o["/st"]~translate("nnnnnnnnnn", "0123456789") == "nn:nn" then st = .ShellTime~read(o["/st"], now); if st == "" then return self~wrong(shell, "Invalid Starttime value."); end; else if sc == "once" then return self~wrong(shell, "Invalid syntax. Option '/ST' is mandatory with the schedule ONCE.")
      select
        when sc == "minute" then g = self~trigger("once", st, 1, "", mo * 60); when sc == "hourly" then g = self~trigger("once", st, 1, "", mo * 3600); when sc == "daily" then g = self~trigger("daily", st, mo); when sc == "once" then g = self~trigger("once", st); when sc == "onstart" then g = self~trigger("startup", ""); when sc == "onlogon" then g = self~trigger("logon", "")
        when sc == "weekly" then do; on = .ShellTime~weekday(.ShellTime~floor(st, 86400)); if o~hasIndex("/d") then do; on = ""; do d over o["/d"]~makeArray(","); k = wordpos(d~strip~lower, "sun mon tue wed thu fri sat"); if k = 0 then return self~wrong(shell, "Invalid value for /D option."); on = on k - 1; end; end; g = self~trigger("weekly", st, mo, on~strip); end
        when wordpos(sc, "monthly onidle onevent") > 0 then shell~nm("schtasks /sc" sc); otherwise return self~wrong(shell, "Invalid Schedule Type specified.")
      end
      u = .CageTask~new; u~name = name; u~path = path; u~user = pc~env["USERNAME"]; if o~hasIndex("/ru") then u~user = self~account(shell, o["/ru"]); if o~hasIndex("/rl") then u~highest = o["/rl"]~caselessEquals("highest"); if u~user \== "SYSTEM", \u~user~caselessEquals(pc~env["USERNAME"]) then shell~nm("a task for another person")
      if (u~user == "SYSTEM" | u~highest), \shell~mayChange("file", "C:\Windows\System32\Tasks\" || name) then return self~wrong(shell, "Access is denied."); if t \== .nil then do; if \o~hasIndex("/f") then shell~nm("the question of schtasks whether to replace the task (give /f)"); pc~tasks~delete(pc~tasks~index(t)); end
      d = .directory~new; line = o["/tr"]~strip; if line~left(1) == '"' then parse var line '"' e '"' rest; else parse var line e rest; d["exe"] = e; d["args"] = rest~strip; d["wd"] = ""; u~actions~append(d); u~triggers~append(g); pc~tasks~append(u); pc~effect("task" path || name); .CageTasks~plan(pc, u); return .array~of('SUCCESS: The scheduled task "' || tn || '" has successfully been created.')
    end
    when verb == "/run" then do; if \t~enabled then return self~wrong(shell, "The scheduled task" '"' || tn || '"' "could not run because it is disabled."); .CageTasks~start(machine, t); .CageTasks~plan(pc, t); return .array~of('SUCCESS: Attempted to run the scheduled task "' || tn || '".'); end
    when verb == "/end" then return .array~of('SUCCESS: The scheduled task "' || tn || '" has been terminated successfully.')
    when verb == "/delete" then do; if \o~hasIndex("/f") then shell~nm("the question of schtasks whether to delete the task (give /f)"); pc~tasks~delete(pc~tasks~index(t)); return .array~of('SUCCESS: The scheduled task "' || tn || '" was successfully deleted.'); end
    when verb == "/change" then do; if o~hasIndex("/enable") == o~hasIndex("/disable") | o~hasIndex("/tr") | o~hasIndex("/st") | o~hasIndex("/ru") then shell~nm("schtasks /change with anything but /enable or /disable"); t~enabled = o~hasIndex("/enable"); .CageTasks~plan(pc, t); return .array~of('SUCCESS: The parameters of scheduled task "' || tn || '" have been changed.'); end
    otherwise nop
  end
  if o~hasIndex("/v") | o~hasIndex("/nh") then shell~nm("schtasks /query /v or /nh"); form = "table"; if o~hasIndex("/fo") then form = o["/fo"]~lower; if wordpos(form, "table list") = 0 then shell~nm("schtasks /fo" form)
  out = .array~new; was = ""; list = self~sorted; if t \== .nil then list = .array~of(t); host = pc~env["COMPUTERNAME"]
  do t over list
    at = "N/A"; if t~nextAt \== "" then at = .PsDate~new(t~nextAt)~format("G"); if t~path \== was then do; out~append(""); p = t~path; if p \== "\" then p = p~strip("T", "\"); out~append("Folder:" p); if form == "table" then do; out~append("TaskName"~left(40) "Next Run Time"~left(22) "Status"~left(15)); out~append(copies("=", 40) copies("=", 22) copies("=", 15)); end; was = t~path; end; else if form == "list" then out~append("")
    if form == "table" then out~append(t~name~left(40) at~left(22) t~state~left(15)); else do; out~append("HostName:     " host); out~append("TaskName:     " t~path || t~name); out~append("Next Run Time:" at); out~append("Status:       " t~state); out~append("Logon Mode:    Interactive only"); end
  end
  if list~items = 0 then do; out~append(""); out~append("Folder: \"); out~append("INFO: There are no scheduled tasks presently available at your access level."); end; return out
::method wrong private; use strict arg shell, text; shell~said("ERROR:" text || "0a"x); shell~exitOf(1); return .array~new
