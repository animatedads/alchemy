/* CageUnits.cls -- systemd as a person meets it on a virtual Linux machine of a cage: unit files that people write, systemctl, journalctl.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-02.
 * enable, disable, mask, cat and list-unit-files after systemd 255 (asked with --root); the rest from general knowledge of systemd 252
 * (Debian 12), as no running systemd was at hand. Modelled: services of Type simple, exec, oneshot; User, WorkingDirectory, Environment,
 * ExecStart, ExecStartPre, Restart, RestartSec, RemainAfterExit, WantedBy. Other words that change what a unit does are refused by name.
 * A program that ends is run to its end when the unit starts; a server (python3 -m http.server) stays.
 */
::requires "CageAccounts.cls"
::requires "ShellExec.cls"
::requires "VirtualHosts.cls"
::requires "CageTimers.cls"
::options digits 20

::class CageUnits public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
::constant own "/etc/systemd/system/"
::constant packaged "/lib/systemd/system/"
::method install class
  use strict arg world
  s = world~system~commandSet; s["systemctl"] = .CageSystemctl; s["journalctl"] = .CageJournalctl
  world~mkdir("/etc/systemd/system", "0755"); world~mkdir("/lib/systemd/system", "0755")
/* a unit that a package brings -> its record */
::method bring class
  use strict arg w, name, text, active = "active"
  n = w~file(self~packaged || name, text); n["owner"] = "root"; n["group"] = "root"
  d = self~load(w, name); d["active"] = active; if active == "active" then d["sub"] = "running"; d["enabled"] = "enabled"; self~link(w, name, "multi-user.target.wants"); w~services[name] = d; return d
::method take class          /* the package goes */
  use strict arg w, name
  if w~present(self~packaged || name) then w~remove(self~packaged || name); self~unlink(w, name); w~services~remove(name)
::method full class; use strict arg name; if name~pos(".") = 0 then return name || ".service"; return name
/* where the file of a unit is, or "" */
::method place class
  use strict arg w, name
  do p over .array~of(self~own, self~packaged); if w~present(p || name) then return p || name; end
  return ""
::method masked class; use strict arg w, name; n = w~lnode(self~own || name); if n == .nil then return .false; return n["type"] == "l" & n["data"] == "/dev/null"
::method links class
  use strict arg w, name
  out = .array~new; do d over w~children(self~own); if d~right(6) == ".wants", w~present(self~own || d || "/" || name) then out~append(self~own || d || "/" || name); end; return out
::method link class
  use strict arg w, name, folder
  w~mkdir(self~own || folder, "0755"); w~link(self~own || folder || "/" || name, self~place(w, name))
::method unlink class; use strict arg w, name; gone = self~links(w, name); do l over gone; w~remove(l); end; return gone
::method state class          /* enabled, disabled, static, masked, or "" */
  use strict arg w, name
  if self~masked(w, name) then return "masked"
  if self~place(w, name) == "" then do; u = w~services~at(name); if u == .nil then return ""; return u["enabled"]; end
  if self~links(w, name)~items > 0 then return "enabled"
  if self~read(w~node(self~place(w, name))["data"])~hasIndex("install.wantedby") then return "disabled"
  return "static"
/* a unit file -> Directory "section.key" -> Array of the values */
::method read class
  use strict arg text
  d = .directory~new; part = ""; text = text~changeStr("\" || "0a"x, " ")
  do l over text~makeArray("0a"x)
    l = l~strip; if l == "" | l~left(1) == "#" | l~left(1) == ";" then iterate
    if l~left(1) == "[" then do; part = l~strip("B", "[")~strip("B", "]")~lower; iterate; end
    parse var l k "=" v; k = part || "." || k~strip~lower; v = v~strip
    if v == "" then do; d~remove(k); iterate; end
    if \d~hasIndex(k) then d[k] = .array~new; d[k]~append(v)
  end
  return d
/* the unit as systemd holds it: the text that was read, until daemon-reload reads it again */
::method load class
  use strict arg w, name
  p = self~place(w, name); if p == "" then return .nil
  d = .CageUnitRecord~new(w~clock); d["name"] = name; d["path"] = p; d["text"] = w~node(p)["data"]; d["keys"] = self~read(d["text"]); d["active"] = "inactive"; d["enabled"] = self~state(w, name); d["sub"] = "dead"; d["journal"] = .array~new; d["result"] = ""; d["keeper"] = self
  return d
::method unit class
  use strict arg w, name
  u = w~services~at(name); if u \== .nil then return u
  u = self~load(w, name); if u \== .nil then w~services[name] = u; return u
::method one class; use strict arg u, key, default = ""; if \u~hasIndex("keys") then return default; if \u["keys"]~hasIndex(key) then return default; return u["keys"][key]~at(u["keys"][key]~last)
::method title class          /* as the journal names it */
  use strict arg u, name; d = self~one(u, "unit.description"); if d == "" then return name; return name "-" d
::method stale class; use strict arg w, u; if \u~hasIndex("path") then return .false; n = w~node(u["path"]); if n == .nil then return .true; return n["data"] \== u["text"]
/* the lines of the journal of a unit */
::method say class
  use strict arg u, who, text
  now = ""; if u~hasMethod("MOMENT") then now = u~moment; if \u~hasIndex("journal") then u["journal"] = .array~new
  do l over text~makeArray("0a"x); u["journal"]~append(.array~of(who, l, now)); end
::method nextPid class
  use strict arg w; top = 580; do u over w~services~allItems; if u~hasIndex("lastpid") then top = max(top, u["lastpid"]); if u~hasIndex("pid") then top = max(top, u["pid"]); end; return top + 20
/* the words of a command line of a unit, or .nil for a quotation mark without its partner */
::method words class
  use strict arg u, text
  out = .array~new; cur = ""; q = ""; any = .false; i = 1
  do while i <= text~length
    c = text~subChar(i)
    select
      when q \== "" then if c == q then q = ""; else cur = cur || c
      when c == '"' | c == "'" then do; q = c; any = .true; end
      when c == " " | c == "09"x then do; if cur \== "" | any then out~append(cur); cur = ""; any = .false; end
      when c == "\" then do; i = i + 1; cur = cur || text~subChar(i); end
      when c == "%" then do
        i = i + 1; k = text~subChar(i); name = u["name"]
        select; when k == "%" then cur = cur || "%"; when k == "n" then cur = cur || name; when k == "N" then cur = cur || name~left(name~lastPos(".") - 1); otherwise raise syntax 93.900 array("systemd: the specifier %" || k "is not modelled"); end
      end
      otherwise cur = cur || c
    end
    i = i + 1
  end
  if q \== "" then return .nil
  if cur \== "" | any then out~append(cur); return out

/* ------------------------------------------------------------------ start and stop */
/* -> "" or "bad" (the file is wrong: why is in the journal) or "failed" (known at once: oneshot) */
::method start class
  use strict arg w, name, u, tries = 0
  if name~right(6) == ".timer" then return .CageTimer~start(w, name, u)
  if name == "cron.service", self~one(u, "service.execstart")~word(1) == "/usr/sbin/cron" then do          /* cron itself: CageTimers.cls does its work */
    u["active"] = "active"; u["sub"] = "running"; u["result"] = ""; u~remove("pid"); u["user"] = "root"; u["comm"] = "cron"; u["command"] = "/usr/sbin/cron -f"; self~say(u, "systemd[1]", "Started" self~title(u, name) || "."); return ""; end
  u~remove("restartAt"); if w~clock~runs then u["activeAt"] = w~clock~now
  known = "unit.description unit.documentation unit.after unit.before unit.wants unit.requires service.type service.execstart service.execstartpre service.user service.group service.workingdirectory service.environment service.restart" -
          "service.restartsec service.remainafterexit service.syslogidentifier service.killmode service.timeoutstartsec service.timeoutstopsec service.standardoutput service.standarderror install.wantedby service.execreload service.execstop service.killsignal unit.startlimitintervalsec unit.startlimitburst service.environmentfile"
  do k over u["keys"]~allIndexes~sort
    if wordpos(k, known) > 0 then iterate
    if k~left(2) == "x-" then iterate
    /* walls and limits around the program: the unit starts without them, and the journal says so */
    if wordpos(k~substr(k~pos(".") + 1), "privatetmp protectsystem protecthome nonewprivileges limitnofile limitnproc memorymax cpuquota tasksmax oomscoreadjust nice privatedevices protectkerneltunables protectkernelmodules protectcontrolgroups restrictsuiduidsgid") > 0 then do
      self~say(u, "(virtual machine)", name || ": the key" k~substr(k~pos(".") + 1) "is not modelled; the unit starts without it"); iterate
    end
    raise syntax 93.900 array("systemd: the key" k~substr(k~pos(".") + 1) "in" u["path"] "is not modelled")
  end
  type = self~one(u, "service.type", "simple")~lower; if wordpos(type, "simple exec oneshot") = 0 then raise syntax 93.900 array("systemd: Type=" || type "is not modelled")
  do k over .array~of("standardoutput", "standarderror"); v = self~one(u, "service." || k, "journal"); if wordpos(v, "journal syslog inherit") = 0 then raise syntax 93.900 array("systemd:" k || "=" || v "is not modelled"); end
  if \u["keys"]~hasIndex("service.execstart") then do; self~say(u, "systemd[1]", name || ": Service has no ExecStart=, ExecStop=, or SuccessAction=. Refusing."); return "bad"; end
  lines = u["keys"]["service.execstart"]
  if lines~items > 1, type \== "oneshot" then do; self~say(u, "systemd[1]", name || ": Service has more than one ExecStart= setting, which is only allowed for Type=oneshot services. Refusing."); return "bad"; end
  if type == "oneshot" then self~say(u, "systemd[1]", "Starting" self~title(u, name) || "...")
  limit = 1; again = self~one(u, "service.restart", "no")~lower; if again \== "no" then limit = 6
  u["sub"] = "dead"; u["active"] = "inactive"; u["result"] = ""; u["count"] = tries; if w~clock~runs then u["since"] = w~clock~now
  do round = 1 to limit
    code = 0
    if u["keys"]~hasIndex("service.execstartpre") then do l over u["keys"]["service.execstartpre"]; if code == 0 then code = self~program(w, name, u, l, "ExecStartPre"); end
    if code == 0 then do l over lines
      if type \== "oneshot" then self~say(u, "systemd[1]", "Started" self~title(u, name) || ".")
      code = self~program(w, name, u, l, "ExecStart"); if code == "stays" then return ""; if code \== 0 then leave
    end
    if code == 0 then do
      if type == "oneshot" then do
        self~say(u, "systemd[1]", "Finished" self~title(u, name) || ".")
        if wordpos(self~one(u, "service.remainafterexit", "no")~lower, "yes true on 1") > 0 then do; u["active"] = "active"; u["sub"] = "exited"; return ""; end
      end
      if wordpos(self~one(u, "service.remainafterexit", "no")~lower, "yes true on 1") > 0 then do; u["active"] = "active"; u["sub"] = "exited"; return ""; end
      self~say(u, "systemd[1]", name || ": Deactivated successfully."); u["active"] = "inactive"; u["sub"] = "dead"
      if again \== "always" & again \== "on-success" then return ""
    end
    else do
      self~say(u, "systemd[1]", name || ": Main process exited, code=exited, status=" || self~status(code)); self~say(u, "systemd[1]", name || ": Failed with result 'exit-code'.")
      if type == "oneshot" then self~say(u, "systemd[1]", "Failed to start" self~title(u, name) || ".")
      u["active"] = "failed"; u["sub"] = "failed"; u["result"] = "exit-code"
      if again == "no" | again == "on-success" then do; if type == "oneshot" then return "failed"; return ""; end
    end
    /* Restart=: after RestartSec (0.1 s) again, and five starts in ten seconds are the limit. With a longer pause it goes on for ever: between two tries */
    secs = self~one(u, "service.restartsec", "0.1")~strip; secs = .CageTimer~span(secs); if secs == "" then raise syntax 93.900 array("systemd: RestartSec=" || secs "is not modelled")
    if secs >= 2 then do; u["active"] = "activating"; u["sub"] = "auto-restart"; if w~clock~runs then u["restartAt"] = w~clock~now + secs~trunc; return ""; end
    u["count"] = round; self~say(u, "systemd[1]", name || ": Scheduled restart job, restart counter is at" round || ".")
    if round = 5 then do
      self~say(u, "systemd[1]", name || ": Start request repeated too quickly."); if code == 0 then code = 0; self~say(u, "systemd[1]", name || ": Failed with result '" || word("start-limit-hit exit-code", 1 + (code \== 0)) || "'.")
      self~say(u, "systemd[1]", "Failed to start" self~title(u, name) || "."); u["active"] = "failed"; u["sub"] = "failed"; if code == 0 then u["result"] = "start-limit-hit"; return ""
    end
  end
  return ""
/* after RestartSec, when the clock of the cage has come so far */
::method again class
  use strict arg w, name, u
  n = u["count"]; if n == .nil then n = 0; n = n + 1; self~say(u, "systemd[1]", name || ": Scheduled restart job, restart counter is at" n || "."); signal on syntax name no
  self~start(w, name, u, n); return
no: self~say(u, "(virtual machine)", condition("O")["ADDITIONAL"]~makeString("L", " "))
::method status class
  use strict arg code
  names = .directory~of(.array~of(1, "FAILURE"), .array~of(2, "INVALIDARGUMENT"), .array~of(3, "NOTIMPLEMENTED"), .array~of(4, "NOPERMISSION"), .array~of(5, "NOTINSTALLED"), .array~of(6, "NOTCONFIGURED"), .array~of(7, "NOTRUNNING"), .array~of(200, "CHDIR"), .array~of(203, "EXEC"), .array~of(217, "USER"), .array~of(0, "SUCCESS"))
  if code >= 64, code <= 78 then return code || "/" || word("USAGE DATAERR NOINPUT NOUSER NOHOST UNAVAILABLE SOFTWARE OSERR OSFILE CANTCREAT IOERR TEMPFAIL PROTOCOL NOPERM CONFIG", code - 63)
  if names~hasIndex(code) then return code || "/" || names[code]; return code || "/n/a"
/* one program of the unit -> its exit status, or "stays" */
::method program class private
  use strict arg w, name, u, line, which
  line = line~strip; soft = .false; do while pos(line~left(1), "-@:+!") > 0; if line~left(1) \== "-" then raise syntax 93.900 array("systemd:" which || "=" || line~left(1) || "... is not modelled"); soft = .true; line = line~substr(2); end
  argv = self~words(u, line); pid = self~nextPid(w); u["lastpid"] = pid; prog = argv[1]; u["command"] = line; u["line"] = line; me = "systemd[" || pid || "]"
  b = prog~substr(prog~lastPos("/") + 1); u["comm"] = b~left(min(15, b~length))
  who = self~one(u, "service.user", "root"); u["user"] = who
  if .CageAccounts~homeOf(w, who) == "" then do; self~say(u, me, name || ": Failed to determine user credentials: No such process"); self~say(u, me, name || ": Failed at step USER spawning" prog || ": No such process"); u["code"] = 217; return 217; end
  dir = self~one(u, "service.workingdirectory", "/"); if dir == "~" then dir = .CageAccounts~homeOf(w, who)
  was = w~user; w~user = who; why = ""; if \w~isDir(dir) then why = "No such file or directory"; else why = w~whyNot(dir, "x"); w~user = was
  if why \== "" then do; self~say(u, me, name || ": Changing to the requested working directory failed:" why); self~say(u, me, name || ": Failed at step CHDIR spawning" prog || ":" why); u["code"] = 200; return 200; end
  /* is there such a program, and may this user run it? */
  if prog~left(1) \== "/" then do; p = w~system~whereIs(prog); if p \== "", p \== "?" then prog = p; argv[1] = prog; end
  n = w~node(prog); why = ""; w~user = who
  if n == .nil then do; p = w~system~whereIs(b); if p~changeStr("/usr/bin/", "/bin/") \== prog~changeStr("/usr/bin/", "/bin/") then why = "No such file or directory"; end
  else do; why = w~whyNot(prog, "x"); if why == "", n["mode"]~right(3)~verify("1357", "M") = 0 then why = "Permission denied"; if n["type"] == "d" then why = "Permission denied"; end
  w~user = was
  if why == "", n \== .nil then if n["type"] == "f", n["data"]~left(2) \== "#!", n["data"]~left(4) \== "7f"x || "ELF" then why = "Exec format error"
  if why \== "" then do; if why \== "Permission denied" & why \== "Exec format error" then self~say(u, me, name || ": Failed to locate executable" prog || ":" why); else self~say(u, me, name || ": Failed to execute" prog || ":" why); self~say(u, me, name || ": Failed at step EXEC spawning" prog || ":" why); u["code"] = 203; return 203; end
  /* its surroundings: no variable of the person, the folder of the unit, the output into the journal */
  env = w~env; cwd = w~cwd; opts = w~opts; w~opts = opts~copy; w~opts~empty; fresh = env~class~new
  parts = .array~of("LANG=C.UTF-8", "PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"); if who \== "root" | u["keys"]~hasIndex("service.user") then parts~appendAll(.array~of("HOME=" || .CageAccounts~homeOf(w, who), "LOGNAME=" || who, "USER=" || who, "SHELL=/bin/sh"))
  if u["keys"]~hasIndex("service.environment") then do l over u["keys"]["service.environment"]; parts~appendAll(self~words(u, l)); end
  if u["keys"]~hasIndex("service.environmentfile") then do f over u["keys"]["service.environmentfile"]
    may = f~left(1) == "-"; if may then f = f~substr(2); if f~left(1) \== "/" then do; self~say(u, "systemd[1]", u["path"] || ": EnvironmentFile= path is not absolute, ignoring:" f); iterate; end; q = w~node(f); if q == .nil then do; if may then iterate; self~say(u, me, name || ": Failed to load environment files: No such file or directory"); self~say(u, me, name || ": Failed at step EXEC spawning" prog || ": No such file or directory"); w~opts = opts; u["code"] = 203; return 203; end
    do l over q["data"]~makeArray("0a"x); l = l~strip; if l == "" | l~left(1) == "#" | l~left(1) == ";" | l~pos("=") = 0 then iterate; parse var l k "=" v; v = v~strip; if v~length > 1, pos(v~left(1), "'""") > 0, v~right(1) == v~left(1) then v = v~substr(2, v~length - 2); parts~append(k~strip || "=" || v); end
  end
  do p over parts; parse var p k "=" v; fresh[k] = v; fresh~mark(k); end
  do i = 2 to argv~items; do while argv[i]~pos("${") > 0; parse value argv[i] with a "${" k "}" c; v = fresh~at(k); if v == .nil then v = ""; argv[i] = a || v || c; end; if argv[i]~left(1) == "$", argv[i]~length > 1 then do; v = fresh~at(argv[i]~substr(2)); if v == .nil then v = ""; argv[i] = v; end; end
  w~env = fresh; w~cwd = dir; w~user = who; rec = .directory~new; sink = .CageJournalSink~new(u, self~one(u, "service.syslogidentifier", u["comm"]) || "[" || pid || "]")
  signal on syntax name over
  code = .ShellExec~new(w)~service(argv, sink, rec)
  signal off syntax
  call back
  sink~flush; u["code"] = code; if soft then code = 0
  if rec~hasIndex("ender"), which == "ExecStart" then do
    /* what ps shows: the words as they are, a script with its interpreter, and after "exec" the program that the script became */
    t = argv~makeString("L", " "); if n \== .nil then if n["data"]~left(2) == "#!" then t = n["data"]~substr(3)~makeArray("0a"x)[1]~strip t
    if rec~at("became") == .true then do; t = rec["program"]; c1 = t~word(1); c1 = c1~substr(c1~lastPos("/") + 1); u["comm"] = c1~left(min(15, c1~length)); end
    u["command"] = t; u["pid"] = pid; u["ender"] = rec["ender"]; u["active"] = "active"; u["sub"] = "running"; return "stays"; end
  return code
back: w~env = env; w~cwd = cwd; w~user = was; w~opts = opts; return
over: c = condition("O"); call back; raise propagate
::method stop class
  use strict arg w, name, u, how = "stop"
  if name~right(6) == ".timer" then do; .CageTimer~stop(w, name, u); return; end; u~remove("restartAt"); if w~clock~runs then u["activeAt"] = w~clock~now
  if u~hasIndex("ender") then do; u["ender"]~end; u~remove("ender"); end
  u~remove("pid")
  if u["active"] \== "active" & u["active"] \== "activating" then return
  if how == "stop" then do
    self~say(u, "systemd[1]", "Stopping" self~title(u, name) || "..."); self~say(u, "systemd[1]", name || ": Deactivated successfully."); self~say(u, "systemd[1]", "Stopped" self~title(u, name) || "."); u["active"] = "inactive"; u["sub"] = "dead"
  end
/* a signal took its process: Restart= decides */
::method killed class
  use strict arg w, name, sig
  u = w~services[name]; u["ender"]~end; u~remove("ender"); u~remove("pid"); clean = wordpos(sig, "TERM HUP INT PIPE") > 0; again = self~one(u, "service.restart", "no")~lower
  if clean then do; self~say(u, "systemd[1]", name || ": Deactivated successfully."); u["active"] = "inactive"; u["sub"] = "dead"; end
  else do; self~say(u, "systemd[1]", name || ": Main process exited, code=killed, status=9/KILL"); self~say(u, "systemd[1]", name || ": Failed with result 'signal'."); u["active"] = "failed"; u["sub"] = "failed"; u["result"] = "signal"; u["code"] = "KILL"; end
  if again == "always" | (clean & again == "on-success") | (\clean & wordpos(again, "on-failure on-abnormal on-abort") > 0) then do
    secs = .CageTimer~span(self~one(u, "service.restartsec", "0.1")); if secs \== "", secs >= 2, w~clock~runs then do; u["restartAt"] = w~clock~now + secs~trunc; u["active"] = "activating"; u["sub"] = "auto-restart"; return; end
    n = u["count"]; if n == .nil then n = 0; n = n + 1; self~say(u, "systemd[1]", name || ": Scheduled restart job, restart counter is at" n || "."); self~start(w, name, u, n)
  end
/* the power goes: nothing runs, and the journal of Debian stays. It comes back: what is enabled starts */
::method powerLost class
  use strict arg w
  do name over w~services~allIndexes; u = w~services[name]; if u~hasIndex("ender") then do; u["ender"]~end; u~remove("ender"); end; if u~hasIndex("keys") then u~remove("pid"); u~remove("nextAt"); u~remove("restartAt"); end
::method powerBack class
  use strict arg w
  if w~clock~runs then w~clock~boot = w~clock~now
  do name over w~children("/tmp"); do q over w~walk("/tmp/" || name); w~fs~remove(q); end; end          /* Debian empties /tmp when it starts; /var/tmp stays */
  do name over w~services~allIndexes; if w~services[name]~hasIndex("keys"), name \== "nginx.service", name \== "ssh.service", name \== "sshd.service" then do; old = w~services[name]; u = self~load(w, name); w~services~remove(name); if u \== .nil then do; u["journal"] = old["journal"]; w~services[name] = u; end; end; end
  do p over .array~of(self~own, self~packaged); do name over w~children(p)
    if (name~right(8) \== ".service" & name~right(6) \== ".timer") | name == "nginx.service" | name == "ssh.service" | name == "sshd.service" then iterate
    if self~state(w, name) \== "enabled" then iterate
    u = self~unit(w, name); if u["active"] \== "active" then self~boot(w, name, u)
  end; end
  if w~clock~runs then do; do n over .array~of("ssh.service", "sshd.service", "nginx.service"); u = w~services~at(n); if u \== .nil then if u["active"] == "active" then u["since"] = w~clock~now; end; .CageProcesses~list(w); .CageCron~atBoot(w); end
/* at the start of the machine nobody is there to hear that something is not modelled: it goes into the journal */
::method boot class private
  use strict arg w, name, u
  signal on syntax name no
  self~start(w, name, u); return
no: self~say(u, "systemd[1]", condition("O")~message)

/* a unit as systemd holds it; it knows since when it is active or not */
::class CageUnitRecord subclass Directory public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
::attribute clock
::method init; use strict arg clock = .nil; forward class (super) continue arguments (.array~new); self~clock = clock
::method "[]="
  use strict arg value, name
  if name == "active", self~clock \== .nil then if self~clock~runs then if self~at("active") \== .nil, self~at("active") \== value then self~"[]=":super(self~clock~now, "since")
  self~"[]=":super(value, name)
::method moment; if self~clock == .nil then return ""; return self~clock~now

/* what a service writes, line by line into its journal. As it is no terminal, Python keeps its first line back */
::class CageJournalSink subclass ShellSink
::method init
  expose u who rest
  use strict arg u, who
  rest = ""; self~init:super("file", "the journal", .nil)
::method write
  expose u who rest
  use strict arg data
  rest = rest || data; k = rest~lastPos("0a"x); if k = 0 then return
  .CageUnits~say(u, who, rest~left(k - 1)); rest = rest~substr(k + 1)
::method flush
  expose u who rest
  if rest \== "" then .CageUnits~say(u, who, rest); rest = ""

/* who stands at port 22 of a Linux machine: sshd says its name to everybody who connects, and does not talk to who is no ssh. The ssh of
   this package does not go over the wire: it asks whether the port is open (CageMachine.cls) */
::class CageSshGate public subclass VirtualServiceHandler
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
::method stand class
  use strict arg w
  m = w~net~machine; l = m~host~listeners; h = l~at(22); if h == .nil then return
  if h~class == .VirtualServiceHandler then l[22] = self~new(m)
::method init
  expose machine
  use strict arg machine
  self~init:super("ssh")
::method banner
  expose machine
  w = machine~world; v = ""; if w~packages \== .nil then if w~packages~catalogue \== .nil then v = self~candidate(w~packages~catalogue)
  if v == "" then return "SSH-2.0-OpenSSH"
  parse var v "-" tail; v = v~substr(v~pos(":") + 1); parse var v v "-" tail; tail = word("Debian-" || tail "Ubuntu-" || tail, 1 + (w~system~name == "Ubuntu")); if wordpos(w~system~name, "Debian Ubuntu") = 0 then tail = ""
  return ("SSH-2.0-OpenSSH_" || v tail)~strip
::method candidate private
  use strict arg c
  signal on syntax name none
  return c~version("openssh-server")
none: return ""
::method give private
  expose machine
  use strict arg conn, text, last = .false
  if conn~hasMethod("BOX") then do; conn~box~onData(conn, text); if last then conn~box~onPeerClose; return; end
  ignore = machine~host~tcpSendData(conn, text); if last then ignore = machine~host~tcpClose(conn)
::method onConnect; use arg conn; self~onConnect:super(conn); self~give(conn, self~banner || "0d0a"x); return "accepted"
::method onData
  use arg conn, data
  conn~appData["bytes"] = conn~appData["bytes"] || data; t = conn~appData["bytes"]; if t~pos("0a"x) = 0 then return "waits"
  if t~abbrev("SSH-") then return "waits"          /* the exchange of keys is not modelled: silence */
  self~give(conn, "Invalid SSH identification string." || "0d0a"x, .true); return "closed"

/* ------------------------------------------------------------------ systemctl */
::class CageSystemctl subclass CmdSystemctl public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
::method run
  expose w io
  use strict arg exec, argv, io
  w = exec~world; verb = ""; names = .array~new; now = .false; quiet = .false; o = .directory~new; i = 2
  do while i <= argv~items
    a = argv[i]; i = i + 1
    select
      when a == "--now" then now = .true
      when a == "-q" | a == "--quiet" then quiet = .true
      when a == "--no-pager" | a == "-l" | a == "--full" | a == "--system" | a == "--no-ask-password" then nop
      when a == "-a" | a == "--all" then o["all"] = 1
      when a == "--failed" then o["failed"] = 1
      when a == "--no-legend" then o["nolegend"] = 1
      when a == "-t" | a == "--type" then do; o["type"] = argv~at(i); i = i + 1; end
      when a~abbrev("--type=") then o["type"] = a~substr(8)
      when a == "-p" | a == "--property" then do; o["p"] = argv~at(i); i = i + 1; end
      when a~abbrev("--property=") then o["p"] = a~substr(12)
      when a~abbrev("--state=") then o["state"] = a~substr(9)
      when a == "--value" then o["value"] = 1
      when a~left(1) == "-" then self~not(a)
      when verb == "" then verb = a
      otherwise names~append(.CageUnits~full(a))
    end
  end
  if o~hasIndex("type") then if wordpos(o["type"], "service timer") = 0 then self~not("--type=" || o["type"]~string)
  d = .directory~new; d["tool"] = "systemctl"; d["verb"] = verb; d["class"] = word("read modify", 1 + (wordpos(verb, "start stop restart reload enable disable mask unmask kill daemon-reload") > 0)); d["operands"] = names~makeString("L", " "); w~effect("service", d)
  do n over names; if n~right(8) \== ".service", n~right(6) \== ".timer" then self~not("a unit such as" n); if n~pos("@") > 0 | n~verify("*?[", "M") > 0 then self~not("a name such as" n); end
  if verb == "" then verb = "list-units"
  if wordpos(verb, "start stop restart try-restart reload reload-or-restart kill enable disable reenable mask unmask status is-active is-enabled is-failed cat show reset-failed") > 0 then if names~items = 0, verb \== "status", verb \== "show", verb \== "reset-failed" then do; self~err(io, "Too few arguments."); return 1; end
  select
    when wordpos(verb, "start stop restart try-restart reload reload-or-restart") > 0 then return self~jobs(verb, names)
    when wordpos(verb, "enable disable reenable mask unmask") > 0 then return self~files(verb, names, now)
    when verb == "daemon-reload" then do
      if w~user \== "root" then do; self~err(io, "Failed to reload daemon: Interactive authentication required."); return 1; end
      do n over w~services~allIndexes
        u = w~services[n]; if \u~hasIndex("keys") then iterate; new = .CageUnits~load(w, n)
        if new == .nil then do; if u["active"] \== "active" then w~services~remove(n); iterate; end
        do k over .array~of("text", "keys", "path", "enabled"); u[k] = new[k]; end
      end
      return 0
    end
    when verb == "status" then do; if names~items = 0 then self~not("status without a unit"); st = 0; do k = 1 to names~items; if k > 1 then self~out(io, "0a"x); st = max(st, self~look(names[k])); end; return st; end
    when verb == "is-active" | verb == "is-failed" then do
      st = 3; if verb == "is-failed" then st = 1
      do n over names; u = .CageUnits~unit(w, n); t = "inactive"; if u \== .nil then t = u["active"]; if \quiet then self~out(io, t || "0a"x); if verb == "is-active", t == "active" then st = 0; if verb == "is-failed", t == "failed" then st = 0; end
      return st
    end
    when verb == "is-enabled" then do
      st = 1
      do n over names; t = .CageUnits~state(w, n); if t == "" then do; self~err(io, "Failed to get unit file state for" n || ": No such file or directory"); iterate; end; if \quiet then self~out(io, t || "0a"x); if t == "enabled" | t == "static" then st = 0; end
      return st
    end
    when verb == "cat" then do
      st = 0; do k = 1 to names~items; p = .CageUnits~place(w, names[k]); if p == "" then do; self~err(io, "No files found for" names[k] || "."); st = 1; iterate; end
        if k > 1 then self~out(io, "0a"x); t = w~node(p)["data"]; if t~right(1) \== "0a"x then t = t || "0a"x; self~out(io, "#" p || "0a"x || t); end
      return st
    end
    when verb == "list-unit-files" then return self~unitFiles(names, o)
    when verb == "list-units" then return self~units(names, o)
    when verb == "list-timers" then return self~timers(names, o)
    when verb == "show" then return self~properties(names, o)
    when verb == "reset-failed" then do; if w~user \== "root" then do; self~err(io, "Failed to reset failed state of unit: Interactive authentication required."); return 1; end
      do n over w~services~allIndexes; if names~items > 0, \names~hasItem(n) then iterate; u = w~services[n]; if u["active"] == "failed" then do; u["active"] = "inactive"; u["sub"] = "dead"; end; end; return 0; end
    when wordpos(verb, "poweroff reboot halt isolate edit kill set-property list-sockets list-jobs list-dependencies get-default set-default suspend") > 0 then self~not(verb)
    otherwise do; self~err(io, "Unknown command verb" verb || "."); return 1; end
  end
::method not private; use strict arg what; raise syntax 93.900 array("virtual shell: systemctl" what "is not modelled")
::method jobs private
  expose w io
  use strict arg verb, names
  st = 0; word = verb; if verb == "try-restart" | verb == "reload-or-restart" then word = verb
  do n over names
    u = .CageUnits~unit(w, n)
    if .CageUnits~masked(w, n), verb \== "stop" then do; self~err(io, "Failed to" word n || ": Unit" n "is masked."); st = 1; iterate; end
    if u == .nil then do; if verb == "stop" | verb == "reload" | verb == "try-restart" then t = "not loaded."; else t = "not found."; self~err(io, "Failed to" word n || ": Unit" n t); st = 5; iterate; end
    if w~user \== "root" then do; self~err(io, "Failed to" word n || ": Interactive authentication required."); self~err(io, "See system logs and 'systemctl status" n || "' for details."); st = 1; iterate; end
    if .CageUnits~stale(w, u) then self~err(io, "Warning: The unit file, source configuration file or drop-ins of" n "changed on disk. Run 'systemctl daemon-reload' to reload units.")
    if \u~hasIndex("keys") | n == "nginx.service" then do
      /* a unit of a server of this package, or one that only has a state */
      v = verb; if v == "try-restart" then do; if u["active"] \== "active" then iterate; v = "restart"; end; if v == "reload-or-restart" then v = "reload"
      was = u["active"]; if v == "stop" then u["active"] = "inactive"; else if v \== "reload" then u["active"] = "active"
      if was \== u["active"] | v == "restart" then u~remove("pid")
      if w~net~hasMethod("UNITCHANGED") then st = max(st, w~net~unitChanged(.nil, io, n, v)); iterate
    end
    if n == "ssh.service" | n == "sshd.service" then do; st = max(st, self~ssh(verb, u)); iterate; end
    if verb == "try-restart" then if u["active"] \== "active" then iterate; else verb = "restart"
    if verb == "reload-or-restart" then if u["keys"]~hasIndex("service.execreload") then verb = "reload"; else verb = "restart"
    select
      when verb == "reload" then do
        if \u["keys"]~hasIndex("service.execreload") then do; self~err(io, "Failed to reload" n || ": Job type reload is not applicable for unit" n || "."); st = 1; iterate; end
        self~not("reload with ExecReload=")
      end
      when verb == "stop" then do; if u["active"] == "failed" then iterate; .CageUnits~stop(w, n, u); iterate; end
      when verb == "start" & u["active"] == "active" then iterate
      otherwise if verb == "restart" then .CageUnits~stop(w, n, u)
    end
    how = .CageUnits~start(w, n, u)
    if how == "bad" then do; self~err(io, "Failed to" word n || ": Unit" n "has a bad unit file setting."); self~err(io, "See system logs and 'systemctl status" n || "' for details."); st = 1; end
    if how == "failed" then do; self~err(io, "Job for" n "failed because the control process exited with error code."); self~err(io, 'See "systemctl status' n || '" and "journalctl -xeu' n || '" for details.'); st = 1; end
  end
  return st
/* the ssh server of the machine: its port closes and opens */
::method ssh private
  expose w
  use strict arg verb, u
  host = w~net~machine~host; on = wordpos(verb, "start restart reload-or-restart") > 0; if verb == "reload" | (verb == "try-restart") then return 0
  do s over host~services~allItems; if s["port"] = 22 then host~setServiceStatus(s["name"], word("stopped running", 1 + on)); end; if on then .CageSshGate~stand(w)
  if on then do; u["active"] = "active"; u["sub"] = "running"; u~remove("pid"); end; else do; u["active"] = "inactive"; u["sub"] = "dead"; u~remove("pid"); end
  return 0
::method files private
  expose w io
  use strict arg verb, names, now
  st = 0; if w~user \== "root" then do; self~err(io, "Failed to" verb "unit: Interactive authentication required."); return 1; end
  bare = .false; some = .false
  do n over names
    p = .CageUnits~place(w, n); state = .CageUnits~state(w, n); own = .CageUnits~own || n
    select
      when verb == "mask" then do
        if state == "masked" then iterate
        if w~present(own) then do; self~err(io, "Failed to mask unit: File" own "already exists."); st = 1; iterate; end
        if p == "" then self~err(io, "Unit" n "does not exist, proceeding anyway."); w~link(own, "/dev/null"); self~err(io, "Created symlink" own "→ /dev/null.")
      end
      when verb == "unmask" then if state == "masked" then do; w~remove(own); self~err(io, 'Removed "' || own || '".'); end
      when p == "" then do; self~err(io, "Failed to" verb~changeStr("reenable", "reenable") "unit: Unit file" n "does not exist."); st = 1; iterate; end
      when state == "masked" then do; self~err(io, "Failed to" verb "unit: Unit file" own "is masked."); st = 1; iterate; end
      otherwise do
        keys = .CageUnits~read(w~node(p)["data"])
        if \keys~hasIndex("install.wantedby") then do; bare = .true; iterate; end; some = .true
        if verb \== "enable" then do l over .CageUnits~unlink(w, n); self~err(io, 'Removed "' || l || '".'); end
        if verb \== "disable" then do f over keys["install.wantedby"]~makeString("L", " ")~makeArray(" ")
          if f == "" then iterate; f = f || ".wants"; if w~present(.CageUnits~own || f || "/" || n) then iterate
          .CageUnits~link(w, n, f); self~err(io, "Created symlink" .CageUnits~own || f || "/" || n "→" p || ".")
        end
      end
    end
    u = .CageUnits~unit(w, n); if u \== .nil then u["enabled"] = .CageUnits~state(w, n)
  end
  if bare, \some then do
    b = "•"; self~err(io, "The unit files have no installation config (WantedBy=, RequiredBy=, UpheldBy=," || "0a"x || "Also=, or Alias= settings in the [Install] section, and DefaultInstance= for" || "0a"x || "template units). This means they are not meant to be enabled or disabled using systemctl." || "0a"x || " ")
    self~err(io, "(The list of possible reasons that the real systemctl prints here is left out.)")
  end
  if now then st = max(st, self~jobs(word("start stop", 1 + (wordpos(verb, "disable mask") > 0)), names))
  return st
::method look private
  expose w io
  use strict arg n
  u = .CageUnits~unit(w, n); nl = "0a"x; utf = .true
  if u == .nil then do; if .CageUnits~masked(w, n) then do; self~out(io, "○" n || nl || "     Loaded: masked (Reason: Unit" n "is masked.)" || nl || "     Active: inactive (dead)" || nl); return 3; end; self~err(io, "Unit" n "could not be found."); return 4; end
  a = u["active"]; dot = "○"; if a == "active" then dot = "●"; if a == "failed" then dot = "×"; if a == "activating" then dot = "●"
  t = dot .CageUnits~title(u, n) || nl; path = u~at("path"); if path == .nil then path = .CageUnits~packaged || n; state = .CageUnits~state(w, n); preset = ""; if state \== "static" then preset = "; preset: enabled"
  if .CageUnits~masked(w, n) then t = t || "     Loaded: masked (Reason: Unit" n "is masked.)" || nl; else t = t || "     Loaded: loaded (" || path || ";" state || preset || ")" || nl
  sub = u~at("sub"); if n == "nginx.service" | sub == .nil then sub = word("dead running failed", 1 + (a == "active") + 2 * (a == "failed")); res = ""; if u~at("result") \== .nil, u~at("result") \== "", a \== "active" then res = " (Result:" u["result"] || ")"; if a == "failed" then sub = ""; else sub = " (" || sub || ")"
  if a == "failed", res == "" then res = " (Result: exit-code)"
  stamp = ""; if u~at("since") \== .nil, w~clock~runs then do; gone = .CageHours~since(w~clock~now - u["since"]); stamp = " since" .ShellTime~format("%a %F %T UTC", u["since"]) || "; "; if gone == "" then stamp = stamp || "now"; else stamp = stamp || gone "ago"; end
  t = t || "     Active:" a || sub || res || stamp || nl
  if n~right(6) == ".timer" then do; if u~hasIndex("nextAt") then t = t || "    Trigger:" .ShellTime~format("%a %F %T UTC", u["nextAt"]) || ";" self~left(u["nextAt"] - w~clock~now) || nl; else t = t || "    Trigger: n/a" || nl; x = .CageTimer~target(u, n); q = .CageUnits~unit(w, x); m = "○"; if q \== .nil then do; if q["active"] == "active" then m = "●"; if q["active"] == "failed" then m = "×"; end; t = t || "   Triggers:" m x || nl; end
  else do x over w~services~allIndexes~sort; if x~right(6) \== ".timer" then iterate; if .CageTimer~target(w~services[x], x) == n then do; m = "○"; if w~services[x]["active"] == "active" then m = "●"; t = t || "TriggeredBy:" m x || nl; end; end
  .CageProcesses~list(w); pid = u~at("pid")          /* who has no number yet gets one */
  if n~right(6) == ".timer" then nop
  else if a == "active", pid \== .nil then do
    parts = .array~new; do p over .CageProcesses~list(w); if p["pid"] = pid | p["ppid"] = pid then parts~append(p); end
    t = t || "   Main PID:" pid "(" || parts[1]["comm"] || ")" || nl || "      Tasks:" parts~items || nl || "     CGroup: /system.slice/" || n || nl
    do k = 1 to parts~items; mark = "├─"; if k = parts~items then mark = "└─"; args = parts[k]["args"]; if args~pos(" ") > 0, n == "nginx.service" then args = '"' || args || '"'; t = t || "             " || mark || parts[k]["pid"] args || nl; end
  end
  else if u~hasIndex("lastpid") then do
    c = u["code"]; if c == "KILL" then c = "code=killed, signal=KILL"; else c = "code=exited, status=" || .CageUnits~status(c)
    t = t || "    Process:" u["lastpid"] "ExecStart=" || u["line"] "(" || c || ")" || nl || "   Main PID:" u["lastpid"] "(" || c || ")" || nl
  end
  self~out(io, t)
  list = u~at("journal"); if list == .nil then list = .array~new
  if \.CageJournalctl~mayRead(w) then self~err(io, nl || "Warning: some journal files were not opened due to insufficient permissions.")
  else if list~items > 0 then do; self~out(io, nl); do k = max(1, list~items - 9) to list~items; self~out(io, .CageJournalctl~line(w, list[k]) || nl); end; end
  if .CageUnits~stale(w, u) then self~err(io, "Warning: The unit file, source configuration file or drop-ins of" n "changed on disk. Run 'systemctl daemon-reload' to reload units.")
  if a == "active" | a == "activating" then return 0
  return 3
::method left private; use strict arg d; t = .CageHours~since(d); if t == "" then return "now"; return t "left"
/* the form of systemd 252: general knowledge */
::method timers private
  expose w io
  use strict arg names, o
  nl = "0a"x; rows = .array~new; now = w~clock~now
  do n over w~services~allIndexes~sort
    if n~right(6) \== ".timer" then iterate; u = w~services[n]; if u["active"] \== "active", \o~hasIndex("all") then iterate; if names~items > 0, \names~hasItem(n) then iterate
    r = .array~of("n/a", "n/a", "n/a", "n/a", n, .CageTimer~target(u, n), 99999999999); if u~hasIndex("nextAt") then do; r[1] = .ShellTime~format("%a %F %T UTC", u["nextAt"]); r[2] = self~left(u["nextAt"] - now); r[7] = u["nextAt"]; end
    if u~hasIndex("lastAt") then do; r[3] = .ShellTime~format("%a %F %T UTC", u["lastAt"]); r[4] = .CageHours~since(now - u["lastAt"]); if r[4] == "" then r[4] = "now"; else r[4] = r[4] "ago"; end
    at = 1; do while at <= rows~items; if rows[at][7] > r[7] then leave; at = at + 1; end; if at > rows~items then rows~append(r); else if at = 1 then rows~insert(r, .nil); else rows~insert(r, at - 1)
  end
  head = .array~of("NEXT", "LEFT", "LAST", "PASSED", "UNIT", "ACTIVATES"); wide = .array~of(4, 4, 4, 6, 4); do r over rows; do k = 1 to 5; wide[k] = max(wide[k], r[k]~length); end; end; t = ""
  if \o~hasIndex("nolegend") then rows~insert(head, .nil); do r over rows; l = ""; do k = 1 to 5; l = l || r[k]~left(wide[k]) || " "; end; t = t || l || r[6] || nl; end
  if \o~hasIndex("nolegend") then do; t = t || nl || rows~items - 1 "timers listed." || nl; if \o~hasIndex("all") then t = t || "Pass --all to see loaded but inactive timers, too." || nl; end; self~out(io, t); return 0
::method rows private          /* the units that are loaded and not idle */
  expose w
  use strict arg names, o
  out = .array~new
  do n over w~services~allIndexes~sort
    u = w~services[n]; a = u["active"]; if names~items > 0, \names~hasItem(n) then iterate; if o~hasIndex("type") then if n~right(o["type"]~length + 1) \== "." || o["type"] then iterate; if o~hasIndex("failed"), a \== "failed" then iterate; if o~hasIndex("state") then if a \== o["state"], u~at("sub") \== o["state"] then iterate
    if a == "inactive", \o~hasIndex("all"), \o~hasIndex("state") then iterate
    sub = u~at("sub"); if sub == .nil | n == "nginx.service" then sub = word("dead running failed", 1 + (a == "active") + 2 * (a == "failed")); d = .CageUnits~one(u, "unit.description"); if d == "" then d = n; out~append(.array~of(n, "loaded", a, sub, d))
  end
  return out
::method units private
  expose w io
  use strict arg names, o
  rows = self~rows(names, o); nl = "0a"x; wide = .array~of(4, 4, 6, 3); do r over rows; do k = 1 to 4; wide[k] = max(wide[k], r[k]~length); end; end; any = .false; do r over rows; if r[3] == "failed" then any = .true; end
  legend = \o~hasIndex("nolegend"); if legend, rows~items > 0 then self~out(io, "  UNIT"~left(wide[1] + 2) "LOAD"~left(wide[2]) "ACTIVE"~left(wide[3]) "SUB"~left(wide[4]) "DESCRIPTION" || nl)
  do r over rows; m = " "; if r[3] == "failed" then m = "●"; self~out(io, m r[1]~left(wide[1]) r[2]~left(wide[2]) r[3]~left(wide[3]) r[4]~left(wide[4]) r[5] || nl); end
  if legend then do; if rows~items > 0 then self~out(io, nl || "LOAD   = Reflects whether the unit definition was properly loaded." || nl || "ACTIVE = The high-level unit activation state, i.e. generalization of SUB." || nl || "SUB    = The low-level unit activation state, values depend on unit type." || nl)
    self~out(io, rows~items "loaded units listed."); if \o~hasIndex("all"), \o~hasIndex("failed") then self~out(io, " Pass --all to see loaded but inactive units, too." || nl || "To show all installed unit files use 'systemctl list-unit-files'."); self~out(io, nl); end
  return 0
::method unitFiles private
  expose w io
  use strict arg names, o
  seen = .directory~new; do p over .array~of(.CageUnits~own, .CageUnits~packaged); do n over w~children(p); if n~right(8) == ".service" | n~right(6) == ".timer" then if o~hasIndex("type") & n~right(o~at("type")~string~length + 1) \== "." || o~at("type")~string then nop; else if names~items = 0 | names~hasItem(n) then seen[n] = .CageUnits~state(w, n); end; end
  if o~hasIndex("state") then do n over seen~allIndexes; if seen[n] \== o["state"] then seen~remove(n); end
  a = 9; b = 5; do n over seen~allIndexes; a = max(a, n~length); b = max(b, seen[n]~length); end; nl = "0a"x; legend = \o~hasIndex("nolegend")
  if legend then self~out(io, "UNIT FILE"~left(a) "STATE"~left(b) "PRESET" || nl)
  do n over seen~allIndexes~sort; pre = "enabled"; if seen[n] == "static" then pre = "-"; self~out(io, n~left(a) seen[n]~left(b) pre || nl); end
  if legend then self~out(io, nl || seen~items "unit files listed." || nl); return 0
::method properties private
  expose w io
  use strict arg names, o
  if \o~hasIndex("p") | names~items \= 1 then self~not("show without -p and one unit")
  u = .CageUnits~unit(w, names[1]); .CageProcesses~list(w)
  do p over o["p"]~makeArray(",")
    select
      when u == .nil then do; v = .directory~of(.array~of("ActiveState", "inactive"), .array~of("SubState", "dead"), .array~of("LoadState", "not-found"), .array~of("MainPID", 0))~at(p); if v == .nil then self~not("show -p" p); end
      when p == "ActiveState" then v = u["active"]
      when p == "SubState" then do; v = u~at("sub"); if v == .nil then v = word("dead running", 1 + (u["active"] == "active")); end
      when p == "LoadState" then v = "loaded"
      when p == "UnitFileState" then v = .CageUnits~state(w, names[1])
      when p == "MainPID" then do; v = u~at("pid"); if v == .nil then v = 0; end
      when p == "Description" then do; v = .CageUnits~one(u, "unit.description"); if v == "" then v = names[1]; end
      when p == "Restart" then v = .CageUnits~one(u, "service.restart", "no")
      when p == "Type" then v = .CageUnits~one(u, "service.type", "simple")
      when p == "User" then v = .CageUnits~one(u, "service.user")
      when p == "WorkingDirectory" then v = .CageUnits~one(u, "service.workingdirectory")
      when p == "Id" then v = names[1]
      when p == "NRestarts" then do; v = u~at("count"); if v == .nil then v = 0; end
      when p == "Result" then do; v = u~at("result"); if v == .nil then v = ""; if v == "" then v = "success"; end
      when p == "FragmentPath" then do; v = u~at("path"); if v == .nil then v = ""; end
      when p == "ExecMainStatus" then do; v = u~at("code"); if v == .nil then v = 0; end
      otherwise self~not("show -p" p)
    end
    if o~hasIndex("value") then self~out(io, v || "0a"x); else self~out(io, p || "=" || v || "0a"x)
  end
  return 0

/* journalctl -u UNIT [-n N] [-o cat] [--no-pager] [-e] [-x] [-r]. Every line has the same time: this machine has no clock */
::class CageJournalctl subclass CmdJournalctl
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
::method mayRead class
  use strict arg w
  if w~user == "root" then return .true
  do g over w~groupsOf(w~user); if g == "adm" | g == "systemd-journal" then return .true; end; return .false
::method line class; use strict arg w, l; t = "Dec 21 12:00:00"; if l~items > 2 then if l[3] \== "" then t = .ShellTime~format("%b %d %T", l[3]); return t w~net~machine~host~name~lower l[1] || ":" l[2]
::method run
  use strict arg exec, argv, io
  w = exec~world; n = ""; units = .array~new; bare = .false; turned = .false; i = 2; quiet = .false; first = ""; final = ""
  do while i <= argv~items
    a = argv[i]; i = i + 1
    select
      when a == "-u" | a == "--unit" | a == "-xeu" | a == "-xu" | a == "-eu" then do; v = argv~at(i); i = i + 1; if v == .nil then do; self~err(io, "journalctl: option requires an argument -- 'u'"); return 1; end; units~append(.CageUnits~full(v)); end
      when a~abbrev("--unit=") then units~append(.CageUnits~full(a~substr(8)))
      when a~abbrev("-u") then units~append(.CageUnits~full(a~substr(3)))
      when a == "-n" | a == "--lines" then do; n = 10; if i <= argv~items then if argv[i]~datatype("W") then do; n = argv[i]; i = i + 1; end; end
      when a~abbrev("-n") & a~substr(3)~datatype("W") then n = a~substr(3)
      when a~abbrev("--lines=") then n = a~substr(9)
      when a == "-o" then do; if argv~at(i) \== "cat" then self~not("-o" argv~at(i)); bare = .true; i = i + 1; end
      when a == "--no-pager" | a == "-e" | a == "-x" | a == "-xe" | a == "-l" then nop
      when a == "-b" then if w~clock~runs then first = w~clock~boot
      when a == "-S" | a == "--since" | a == "-U" | a == "--until" | a~abbrev("--since=") | a~abbrev("--until=") then do
        if \w~clock~runs then self~not(a "on a machine without a clock"); if a~pos("=") > 0 then parse var a a "=" v; else do; v = argv~at(i); i = i + 1; if v == .nil then do; self~err(io, "journalctl: option requires an argument -- '" || a~right(1) || "'"); return 1; end; end
        t = .ShellTime~read(v, w~clock~now); if wordpos(v, "today yesterday tomorrow") > 0 then t = t - t // 86400; if t == "" then do; self~err(io, "Failed to parse timestamp:" v); return 1; end
        if a == "-S" | a == "--since" then first = t; else final = t
      end
      when a == "-r" then turned = .true
      when a == "-q" then quiet = .true
      otherwise self~not(a)
    end
  end
  d = .directory~new; d["tool"] = "journalctl"; w~effect("journal", d)
  if \quiet, \self~class~mayRead(w) then do
    self~err(io, "Hint: You are currently not seeing messages from other users and the system." || "0a"x || "      Users in groups 'adm', 'systemd-journal' can see all messages." || "0a"x || "      Pass -q to turn off this notice.")
  end
  list = .array~new
  if self~class~mayRead(w) then do u over units; s = .CageUnits~unit(w, u); if s \== .nil then if s~at("journal") \== .nil then list~appendAll(s["journal"]); end
  if units~items = 0 then self~not("without -u UNIT")
  if first \== "" | final \== "" then do; t = .array~new; do l over list; if l~items < 3 then iterate; if l[3] == "" then iterate; if first \== "" then if l[3] < first then iterate; if final \== "" then if l[3] > final then iterate; t~append(l); end; list = t; end
  if n \== "", n < list~items then list = list~section(list~items - n + 1)
  if list~items = 0 then do; self~out(io, "-- No entries --" || "0a"x); return 0; end
  if turned then do; t = .array~new; do l over list; t~insert(l, .nil); end; list = t; end
  do l over list; if bare then self~out(io, l[2] || "0a"x); else self~out(io, self~class~line(w, l) || "0a"x); end
  return 0
::method not private; use strict arg what; raise syntax 93.900 array("virtual shell: journalctl" what "is not modelled")
