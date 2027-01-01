/* LinuxServer.cls -- a virtual Linux server with services that read their genuine configuration files.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 1 January 2027.
 *
 * LinuxServer    a ShellWorld of oorexx_steel_cage_machines with packages, units, accounts, a directory (LDAP) and the ledger
 * Subsystem      one service: what it reads, what is wrong with it, what it says when it starts. Each has a file of its own
 *                and registers itself; a new one needs no change here.
 * Finding        something wrong, the line that does it, what people will notice; the ledger adds the route
 *
 *   s = .LinuxServer~new("leap156"); s~add("apache"); s~begin
 *   r = s~run("bash /root/harden.sh")       r~out r~err r~status
 *   say s~report                             faults, each with its route
 */
::requires "ShellExec.cls"
::requires "ShellWorld.cls"
::requires "GenuineConfigs.cls"
::requires "ChangeLedger.cls"
::requires "SvcTools.cls"

::class Finding public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute id          /* stable words, e.g. pam.module-missing */
::attribute kind        /* broken, hole, inert, note */
::attribute subsystem
::attribute text        /* what is wrong, in the program's own words where it has some */
::attribute effect      /* what people will notice */
::attribute path        /* the file or unit */
::attribute line        /* line number, 0: the file as a whole */
::attribute sought      /* text that was there and is gone: the route asks who took it out */
::attribute fatal       /* a broken thing that keeps the service from starting; .false: it starts, and the thing is broken all the same */
::attribute when        /* now, or "at the next start of UNIT", "at the next boot" */
::attribute steps       /* Array of LedgerStep: for an inert command, the step itself */
::method init
  expose id kind text effect path line sought when steps subsystem
  use strict arg id, kind, text, effect = "", path = "", line = 0, sought = ""
  when = "now"; self~fatal = .true; steps = .array~new; subsystem = ""; parse var id subsystem "." .
::method string
  expose id kind text
  return kind id || ":" text

/* ------------------------------------------------------------------ the register of subsystems */
::class Subsystem public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant name ""
::constant about ""
::attribute server
/* the last lines of a subsystem's file: .Subsystem~store(.ItsClass) */
::method store class
  expose table order
  use strict arg cls
  if \var("TABLE") then do; table = .directory~new; order = .array~new; end
  if \table~hasIndex(cls~name~lower) then order~append(cls)
  table[cls~name] = cls
::method known class; expose table; use strict arg name; if \var("TABLE") then return .nil; return table~at(name)
::method all class; expose order; if \var("ORDER") then return .array~new; return order
::method init; use strict arg server; self~server = server
::method packages; return ""            /* the packages for server~distro, by blanks */
::method units; return ""               /* its units, the main one first */
::method reads; return .array~new       /* the paths it reads, for "services" */
::method commands; return .directory~new
::method setUp; return                  /* after its packages are on the machine */
::method ready; return                  /* the machine is ready: what a subsystem wants to remember of it */
::method check; return .array~new
/* unit starts: "" or the reason as the journal shows it */
::method start
  use strict arg unit
  do f over self~check
    if f~kind == "broken", f~fatal then return f~text
  end
  return ""

/* ------------------------------------------------------------------ the server */
::class LinuxServer public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute world
::attribute distro
::attribute configs
::attribute installed    /* package -> version */
::attribute holds        /* path of a program or module -> package */
::attribute origin       /* path -> the package, and version, it came with */
::attribute pristine     /* path -> Array of (data, mode) as shipped */
::attribute subsystems   /* name -> Subsystem */
::attribute ledger
::attribute journal      /* Array of (unit, text) */
::attribute passwords    /* local account -> password; "" is an empty one, absent: none set (locked) */
::attribute directories  /* LDAP servers that answer on the network: host -> Directory (base, users: name -> password) */
::attribute spec
::attribute watcher      /* .nil, or an object that answers unitsChanged: told when a unit starts or stops */
::attribute baseline     /* the faults that were there when the machine was ready */

::method of class
  expose table
  use strict arg world, server = .nil
  if \var("TABLE") then table = .identityTable~new
  if server \== .nil then table[world] = server
  return table~at(world)

::method distros class
  return .array~of("debian12", "ubuntu2404", "leap156", "rocky9")
::method contextOf class
  use strict arg distro
  select
    when distro == "debian12" then return "Debian 12 with bash."
    when distro == "ubuntu2404" then return "Ubuntu 24.04 with bash."
    when distro == "leap156" then return "openSUSE Leap 15.6 with bash."
    when distro == "rocky9" then return "Fedora 43 with bash."            /* the shell's Red Hat; the release files are Rocky's own */
    otherwise raise syntax 93.900 array("LinuxServer: no genuine files for" distro || "; there are:" .LinuxServer~distros~makeString("L", " "))
  end

/* the names of the subsystems that a system can have: one of AppArmor and SELinux */
::method offers class
  use strict arg distro
  out = .array~new; no = "selinux"; if self~family(distro) == "redhat" then no = "apparmor"
  do c over .Subsystem~all; if c~name \== no then out~append(c~name); end
  return out
::method family class          /* debian, suse or redhat */
  use strict arg distro
  select
    when distro~left(4) == "leap" then return "suse"
    when distro~left(5) == "rocky" then return "redhat"
    otherwise return "debian"
  end
::method family; return .LinuxServer~family(self~distro)
/* the group whose members may use sudo; openSUSE has none */
::method adminGroup
  select; when self~family == "debian" then return "sudo"; when self~family == "redhat" then return "wheel"; otherwise return ""; end

::method init
  expose world distro configs installed holds origin pristine subsystems ledger journal passwords directories running
  use strict arg distro, world = .nil
  if world == .nil then world = .ShellWorld~fromContext(.LinuxServer~contextOf(distro))
  .LinuxServer~of(world, self); ignore = .WorldServer~of(world, self)
  configs = .GenuineConfigs~for(distro)
  installed = .directory~new; holds = .directory~new; origin = .directory~new; pristine = .directory~new
  subsystems = .directory~new; journal = .array~new; passwords = .directory~new; directories = .directory~new; running = .directory~new
  self~spec = ""; self~watcher = .nil; self~baseline = .set~new
  if world~programs == .nil then world~programs = .ShellProgramDoor~new
  /* the commands are set per machine: a copy, so that another machine of the same kind is not changed */
  world~system = world~system~copy; world~system~commandSet = world~system~commandSet~copy
  do p over ("aaa_base netcfg base-files libc-bin glibc base-passwd login login_defs passwd shadow pam setup rocky-release openSUSE-release filesystem glibc-common shadow-utils util-linux util-linux-systemd crypto-policies systemd systemd-pam chkconfig authselect-libs authselect pam-config libpam-modules libpam-modules-bin libpam-runtime logrotate")~makeArray(" ")
    ignore = configs~install(self, p)
  end
  self~accounts
  ledger = .ChangeLedger~new(self)
  world~user = "root"; world~cwd = "/root"; world~env["HOME"] = "/root"; world~env["USER"] = "root"
  self~commandsOf(.Systemd~new(self))

/* ---- accounts */
::method accounts
  expose world distro passwords
  /* openSUSE and Rocky: the tables of a real installation, recorded after the install scripts made the accounts of the services */
  ignore = self~configs~putMade(self, "/etc/passwd /etc/group /etc/subuid /etc/subgid", "the install scripts of the packages")
  self~addUser("tom", 1000, "correct horse")
  passwords["root"] = "battery staple"
  if self~family == "redhat" then self~addToGroup("wheel", "tom")
  do p over .array~of("/etc/passwd", "/etc/group"); n = world~node(p); n["owner"] = "root"; n["group"] = "root"; self~pristine~remove(p); end

::method addUser
  expose world passwords
  use strict arg name, uid, password
  n = world~node("/etc/passwd"); n["data"] = n["data"] || name || ":x:" || uid || ":" || uid || "::/home/" || name || ":/bin/bash" || "0a"x
  self~addGroup(name, uid); world~mkdir("/home/" || name); passwords[name] = password
::method addGroup
  expose world
  use strict arg name, gid = ""
  n = world~node("/etc/group")
  do l over n["data"]~makeArray("0a"x); if l~makeArray(":")[1] == name then return; end
  if gid == "" then gid = 900 + n["data"]~countStr("0a"x)
  n["data"] = n["data"] || name || ":x:" || gid || ":" || "0a"x
::method addToGroup
  expose world
  use strict arg group, user
  n = world~node("/etc/group"); g = n["data"]~makeArray("0a"x)
  do i = 1 to g~items
    parse value g[i] with k ":" p ":" id ":" m; if k \== group then iterate
    if wordPos(user, m~translate(" ", ",")) > 0 then return
    if m \== "" then m = m || ","
    g[i] = k || ":" || p || ":" || id || ":" || m || user
  end
  n["data"] = g~makeString("L", "0a"x) || "0a"x
::method userLine
  expose world
  use strict arg name
  n = world~node("/etc/passwd"); if n == .nil then return ""
  do l over n["data"]~makeArray("0a"x); if l~left(name~length + 1) == name || ":" then return l; end
  return ""
::method groupsOf
  expose world
  use strict arg name
  out = ""; n = world~node("/etc/group"); if n == .nil then return out
  do l over n["data"]~makeArray("0a"x)
    parse var l g ":" . ":" . ":" members
    if g == name | wordPos(name, members~translate(" ", ",")) > 0 then out = out g
  end
  return out~strip

/* ---- packages and subsystems */
::method add
  expose subsystems configs
  use strict arg name, start = .true
  cls = .Subsystem~known(name)
  if cls == .nil then raise syntax 93.900 array("LinuxServer: no subsystem" name)
  if subsystems~hasIndex(name) then return subsystems[name]
  s = cls~new(self)
  do p over s~packages~makeArray(" ")
    if p \== "", \configs~install(self, p) then raise syntax 93.900 array("LinuxServer: the package" p "of" name "was not fetched for" self~distro)
  end
  subsystems[name] = s
  s~setUp; self~commandsOf(s)
  do u over s~units~makeArray(" ")
    if u == "" then iterate
    .Systemd~generate(self, u)
    if .Systemd~fileOf(self, u) == "" then raise syntax 93.900 array("LinuxServer: no unit" u "came with the packages of" name)
    ignore = .Systemd~enable(self, u)
  end
  self~syncUnits
  if start then do u over s~units~makeArray(" "); if u \== "" then ignore = self~startUnit(u); end
  return s

::method commandsOf
  expose world
  use strict arg s
  c = s~commands
  do n over c~allIndexes; world~system~commandSet[n] = c[n]; end

/* the machine is ready; what happens from now on goes into the ledger */
::method begin
  expose world ledger holds
  /* a program of an installed package that this model does not do is there, and says so */
  do h over holds~allIndexes
    b = .ShellPath~baseOf(h)
    if h~pos("/bin/") = 0, h~pos("/sbin/") = 0 then iterate
    if world~system~commands~at(b) == .nil then world~system~commandSet[b] = .HeldProgram
  end
  self~syncUnits
  do s over self~subsystems~allItems; s~ready; end
  ledger~begin
  self~baseline = .set~new; do f over self~check; self~baseline~put(self~signature(f)); end

/* a fault by its kind, place and words, numbers left out: lines move when a file is edited */
::method signature
  use strict arg f
  return f~id f~path f~text~translate(, "0123456789", " ")~space(0)

::method has          /* a program or module that is there */
  expose world holds
  use strict arg path
  if holds~hasIndex(.GenuineConfigs~place(path)) then return .true
  return world~exists(path)
::method hasPamModule
  expose holds
  use strict arg name
  do h over holds~allIndexes; if h~right(name~length + 1) == "/" || name then return .true; end
  return .false
::method hasProgram
  expose holds world
  use strict arg name
  do d over .array~of("/usr/bin/", "/usr/sbin/", "/usr/local/bin/", "/usr/local/sbin/"); if self~has(d || name) then return .true; end
  return .false

/* ---- reading files */
::method textOf
  expose world
  use strict arg path
  n = world~node(path); if n == .nil then return .nil
  if n["type"] == "d" then return .nil
  return n["data"]
::method linesOf
  use strict arg path
  t = self~textOf(path); if t == .nil then return .nil
  return t~makeArray("0a"x)
/* the files a pattern names, sorted */
::method globbed
  expose world
  use strict arg pattern
  if \.ShellPath~hasGlob(pattern) then do; if world~isFile(pattern) then return .array~of(pattern); return .array~new; end
  dir = .ShellPath~parentOf(pattern); pat = .ShellPath~baseOf(pattern); out = .array~new
  if \world~isDir(dir) then return out
  do n over world~children(dir)
    if .ShellPath~match(pat, n), n~left(1) \== ".", world~exists(dir || "/" || n) then out~append(dir || "/" || n)
  end
  return out

/* NAME="value" of /etc/sysconfig and /etc/default; the last one counts. Returns Array of (value, line) or .nil */
::method sysconfig
  use strict arg path, name
  l = self~linesOf(path); if l == .nil then return .nil
  found = .nil
  do i = 1 to l~items
    parse value l[i]~strip with n "=" v
    if n == name then found = .array~of(v~strip~strip(, '"')~strip(, "'"), i)
  end
  return found

/* ------------------------------------------------------------------ units */
::method unitRunning; expose running; use strict arg u; return running~hasIndex(.Systemd~realName(self, u))
::method runningSince; expose running; use strict arg u; return running~at(.Systemd~realName(self, u))

::method subsystemOf
  expose subsystems
  use strict arg unit
  do s over subsystems~allItems; if wordPos(unit, s~units) > 0 then return s; end
  return .nil

/* returns "" or why not */
::method startUnit
  expose running ledger journal
  use strict arg u
  real = .Systemd~realName(self, u)
  why = .Systemd~blocked(self, real)
  if why == "" then do
    s = self~subsystemOf(real)
    if s \== .nil then why = s~start(real)
    lab = self~subsystems~at("selinux"); if why == "", lab \== .nil then why = lab~refuses(real)
  end
  self~setFailed(real, why)
  if why \== "" then do
    running~remove(real); self~log(real, why); self~log(real, real || ": Failed with result 'exit-code'."); self~log(real, "Failed to start" .Systemd~describe(self, real) || ".")
  end
  else do; running[real] = ledger~steps~items; self~log(real, "Started" .Systemd~describe(self, real) || "."); end
  self~syncUnits
  return why
::method stopUnit
  expose running
  use strict arg u
  real = .Systemd~realName(self, u)
  if running~hasIndex(real) then self~log(real, "Stopped" .Systemd~describe(self, real) || ".")
  running~remove(real); self~syncUnits
/* why a unit is in the state "failed", or "" */
::method failed
  expose running whyNot
  use strict arg u
  if \var("WHYNOT") then whyNot = .directory~new
  v = whyNot~at(.Systemd~realName(self, u)); if v == .nil then return ""
  return v
::method setFailed
  expose whyNot
  use strict arg u, why
  if \var("WHYNOT") then whyNot = .directory~new
  if why == "" then whyNot~remove(u); else whyNot[u] = why
::method log; expose journal; use strict arg unit, text; do l over text~makeArray("0a"x); journal~append(.array~of(unit, l)); end

/* the table of the shell's world shows what the units are */
::method syncUnits
  expose world running failed
  all = .Systemd~all(self); there = .set~new; do u over all; there~put(u); end
  do u over all
    d = .directory~new; d["active"] = "inactive"; if running~hasIndex(u) then d["active"] = "active"
    d["enabled"] = .Systemd~state(self, u)
    world~services[u] = d
  end
  do u over world~services~allIndexes
    if \there~hasIndex(u) then world~services~remove(u)
  end
  if self~watcher \== .nil then self~watcher~unitsChanged

/* everything stops and what is enabled starts again: what was hidden by a running service comes out. Returns Array of (unit, why not) */
::method reboot
  expose running subsystems world
  running = .directory~new; out = .array~new
  do s over subsystems~allItems; if s~hasMethod("BOOT") then s~boot; end
  do u over .Systemd~all(self)
    if .Systemd~state(self, u) \== "enabled" then iterate
    if u~right(8) \== ".service" then iterate
    if self~subsystemOf(u) == .nil then iterate
    why = self~startUnit(u); if why \== "" then out~append(.array~of(u, why))
  end
  self~syncUnits
  return out

/* ------------------------------------------------------------------ running */
::method run
  expose world
  use strict arg line, user = "root"
  world~user = user
  signal on syntax name refused
  return .RecordingExec~new(world)~run(line)
refused:
  co = condition("O"); msg = ""
  if co~hasIndex("ADDITIONAL") then if co["ADDITIONAL"]~items > 0 then msg = co["ADDITIONAL"][1]~string
  if msg~pos("EXIT:") = 1 then do; parse var msg "EXIT:" st ":" text; end
  else if msg~pos("is not modelled") > 0 | msg~pos("unexpected") > 0 | msg~pos("unclosed") > 0 then do; st = 2; text = msg || "; nothing was done"; end
  else do
    say "LinuxServer~run: unexpected condition rc" co~rc "sigl" co~position "condition" condition("C") "description" condition("D") "message" co~message msg
    raise propagate
  end
  r = .ShellResult~new; r~out = ""; r~err = text || "0a"x; r~status = st; r~effects = world~effects; r~world = world
  return r

/* put a script on the machine as somebody who logs on would (that is not a change to look for), and run it */
::method runScript
  expose world ledger
  use strict arg path, text, args = "", user = "root"
  n = world~file(path, text, "0755"); n["mode"] = "0755"; n["owner"] = user; n["group"] = user
  ledger~shadowOf(path)
  return self~run(path args, user)

/* does sudo say no? asked before every sudo of the shell */
::method sudoRefused
  expose subsystems
  use strict arg user
  if user == "root" then return ""
  s = subsystems~at("sudo"); if s == .nil then return ""
  return s~refuses(user)

/* ------------------------------------------------------------------ finding faults */
::method check
  expose subsystems ledger
  use strict arg only = ""
  out = .array~new
  do cls over .Subsystem~all
    s = subsystems~at(cls~name); if s == .nil then iterate
    if only \== "", cls~name \== only then iterate
    do f over s~check
      f~subsystem = cls~name
      /* the service runs with what it read at its start: the fault waits */
      if f~kind == "broken", f~fatal, f~when == "now", s~units \== "" then do
        u = s~units~word(1); since = self~runningSince(u)
        if since \== .nil then f~when = "at the next start of" u "(it still runs with what it read before)"
      end
      out~append(f)
    end
  end
  if only == "" | only == "commands" then do f over .CommandFaults~of(self); out~append(f); end
  order = "broken hole inert note"
  sorted = .array~new
  do k over order~makeArray(" "); do f over out; if f~kind == k then sorted~append(f); end; end
  return sorted

/* was it so when the machine was ready, or did a step do it */
::method isShipped
  expose ledger
  use strict arg f
  if f~steps~items > 0 then return .false
  return self~baseline~hasIndex(self~signature(f))

/* the step that is to blame for a finding, or .nil */
::method stepFor
  expose ledger
  use strict arg f
  if f~steps~items > 0 then return f~steps[1]
  if self~baseline~hasIndex(self~signature(f)) then return .nil
  /* under its own name, and under the name of the file that a link leads to: /etc/pam.d/system-auth is /etc/authselect/system-auth */
  do p over self~namesOf(f~path)
    if f~sought \== "" then do; c = ledger~lost(p, f~sought); if c \== .nil then return c~step; end
    if f~line > 0 then do; s = ledger~stepOf(p, f~line); if s \== .nil then return s; end
  end
  /* the line itself is an old one: what changed beside it made it wrong */
  do p over self~namesOf(f~path); c = ledger~lastChange(p); if c \== .nil then return c~step; end
  /* nothing in that file: the cause lies in another file or unit that the subsystem reads */
  s = self~subsystems~at(f~subsystem); if s == .nil then return .nil
  watch = s~reads~copy; do u over s~units~makeArray(" "); watch~append(u); end
  do i = ledger~steps~items to 1 by -1
    do c over ledger~steps[i]~changes
      do w over watch; if c~path == w | c~path~left(w~length + 1) == w || "/" then return c~step; end
    end
  end
  return .nil

::method namesOf
  expose world
  use strict arg path
  out = .array~of(path); if path~left(1) \== "/" then return out
  if world~exists(path) then do; r = world~real(path, .true); if r \== path then out~append(r); end
  return out

/* the route, as lines of text */
::method route
  expose ledger origin
  use strict arg f
  out = .array~new
  s = self~stepFor(f)
  if f~path \== "", f~line > 0 then do
    l = self~linesOf(f~path); if l \== .nil then if f~line <= l~items then out~append("the line:   " f~path "line" f~line || ":" l[f~line]~strip)
  end
  else if f~path \== "" then out~append("where:      " f~path)
  if s == .nil then do
    o = origin~at(f~path)
    if o \== .nil then out~append("came with:  " o || "; nobody changed it")
    else if f~path \== "" then out~append("came with:   the machine as it was set up")
    return out
  end
  out~append("done by:    " s~string "(as" s~user || ")")
  do c over s~callers; out~append("            " c); end
  if s~note \== "" then out~append("            " s~note)
  do c over s~changes
    if f~steps~items = 0, \self~namesOf(f~path)~hasItem(c~path) then iterate
    select
      when c~kind == "created" then out~append("what it did: made" c~path)
      when c~kind == "removed" then out~append("what it did: removed" c~path)
      when c~kind == "changed" then do
        out~append("what it did: changed" c~path || "," c~gone~items "line(s) out," c~came~items "in")
        shown = 0
        do g over c~gone
          if g[2]~strip == "" | g[2]~strip~left(1) == "#" then iterate
          if shown = 4 then do; out~append("             ..."); leave; end
          out~append("            -" g[2]~strip); shown = shown + 1
        end
        shown = 0
        do g over c~came
          if g[2]~strip == "" | g[2]~strip~left(1) == "#" then iterate
          if shown = 4 then do; out~append("             ..."); leave; end
          out~append("            +" g[2]~strip); shown = shown + 1
        end
      end
      otherwise out~append("what it did:" c~string)
    end
  end
  o = origin~at(f~path); if o \== .nil then out~append("before:      the file of" o)
  /* other steps that touched the same file */
  others = .array~new
  do p over self~namesOf(f~path); do c over ledger~changesOf(p); if c~step \== s, \others~hasItem(c~step) then others~append(c~step); end; end
  do x over others; out~append("also touched by" x~string); end
  return out

/* what happened to a file or unit, step by step */
::method history
  expose ledger
  use strict arg path
  out = ""; nl = "0a"x
  do p over self~namesOf(path); do c over ledger~changesOf(p)
    out = out || "step" c~step~seq || "," c~step~where || ":" c~step~text || nl || "  " || c || nl
    do g over c~gone; out = out || "   -" g[2] || nl; end
    do g over c~came; out = out || "   +" g[2] || nl; end
  end; end
  if out == "" then out = path || ": nobody changed it" || nl
  return out

::method report
  use strict arg only = "", shipped = .true
  nl = "0a"x; out = ""; n = 0
  do f over self~check(only)
    old = self~isShipped(f)
    if old, \shipped then iterate
    n = n + 1
    words = f~kind~upper; if old then words = words "(shipped like this)"
    out = out || n || "." words f~id || ":" f~text~translate(" ", nl) || nl
    if f~when \== "now" then out = out || "   when:        " || f~when || nl
    if f~effect \== "" then out = out || "   people see:  " || f~effect || nl
    do l over self~route(f); out = out || "   " || l || nl; end
  end
  if n = 0 then return "Nothing wrong was found." || nl
  return out

/* ------------------------------------------------------------------ commands that did nothing */
/* A command of another family of Linux, or one that failed while the script went on: the person who ran the script thinks it was done. */
::class CommandFaults public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
/* name | whose it is | what does that here: Debian and Ubuntu | openSUSE | Red Hat */
::method table class
  expose t
  if \var("T") then do
    t = .directory~new
    do l over .resources~foreign
      parse var l name "|" whose "|" deb "|" suse "|" red
      if name~strip == "" then iterate
      do n over name~strip~space(1)~makeArray(" "); t[n] = .array~of(whose~strip, deb~strip, suse~strip, red~strip); end
    end
  end
  return t
::method of class
  use strict arg server
  out = .array~new; t = self~table
  col = wordPos(server~family, "x debian suse redhat")
  do s over server~ledger~steps
    if s~status = 0 | s~frames[s~frames~items][1] == "" then iterate
    if s~argv~items = 0 & s~err == "" then iterate
    name = ""; if s~argv~items > 0 then name = s~argv[1]
    if name == "sudo", s~argv~items > 1 then name = s~argv[2]
    /* a question is no failure: test, grep -q, command -v */
    if wordPos(name, "test [ __case __cond grep command which false is-active") > 0 then iterate
    if s~err == "" then iterate
    first = s~err~makeArray("0a"x)[1]
    /* a script that failed because of a command in it: the inner step is the news */
    if s~argv~items > 0, wordPos(name, "bash sh") > 0 | name~pos("/") > 0, s~status \= 127 then iterate
    if s~status = 126, first~pos("not modelled") > 0 then do
      f = .Finding~new("commands.not-modelled", "note", "this model does not do:" s~text, "On a real machine it would have done something; the report cannot say what."); f~steps~append(s); out~append(f); iterate
    end
    if s~status = 127, t~hasIndex(name) then do
      e = t[name]; here = e[col]; if here == "" then here = "nothing here does that job"
      f = .Finding~new("commands.foreign", "inert", "'" || name || "' is not on this machine (it belongs to" e[1] || "):" first, "Nothing was done and the script went on. What does that job here:" here)
    end
    else f = .Finding~new("commands.failed", "inert", first, "The command failed (status" s~status || ") and the script went on as if it had worked.")
    f~steps~append(s); out~append(f)
  end
  return out

/* a program that a package has and this model does not do */
::class HeldProgram subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "program"
::method run
  use strict arg exec, argv, io
  return self~notModelled(exec, argv, io, "tool")

/* ------------------------------------------------------------------ systemd */
::class Systemd public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute server
::method init; use strict arg server; self~server = server
::method units; return ""
::method commands
  c = .directory~new
  c["systemctl"] = .SvcSystemctl; c["journalctl"] = .SvcJournalctl; c["service"] = .SvcService; c["chkconfig"] = .SvcChkconfig
  if self~server~family == "debian" then c~remove("chkconfig")
  c["dpkg"] = .SvcDpkg; c["rpm"] = .SvcRpm
  if self~server~family == "debian" then c~remove("rpm"); else c~remove("dpkg")
  c["__case"] = .CmdCaseWord; c["__cond"] = .CmdCond; c["__arith"] = .CmdArithWord
  c["sed"] = .SvcSed; c["tee"] = .SvcTee; c["date"] = .SvcDate
  c["cp"] = .SvcCp; c["mv"] = .SvcMv; c["rm"] = .SvcRm; c["mkdir"] = .SvcMkdir; c["touch"] = .SvcTouch; c["ln"] = .SvcLn
  c["chmod"] = .SvcChmod; c["chown"] = .SvcChown; c["chgrp"] = .SvcChgrp; c["cat"] = .SvcCat; c["grep"] = .SvcGrep; c["head"] = .SvcHead; c["tail"] = .SvcTail; c["wc"] = .SvcWc
  c["usermod"] = .SvcUsermod; c["reboot"] = .SvcReboot
  if self~server~family == "redhat" then do; c["dnf"] = .SvcDnf; c["yum"] = .SvcDnf; end
  return c

::method folders class; return .array~of("/etc/systemd/system", "/run/systemd/system", "/usr/lib/systemd/system", "/run/systemd/generator.late")

/* a service that has only a script in /etc/init.d: systemd makes a unit for it (systemd-sysv-generator) */
::method generate class
  use strict arg server, u
  parse var u name ".service"
  if self~fileOf(server, u) \== "" | \server~world~exists("/etc/init.d/" || name) then return
  desc = name
  do l over server~linesOf("/etc/init.d/" || name); if l~left(21) == "# Short-Description: " then desc = l~substr(22)~strip; end
  n = server~world~file("/run/systemd/generator.late/" || u, "# Automatically generated by systemd-sysv-generator" || "0a"x || "[Unit]" || "0a"x || "SourcePath=/etc/init.d/" || name || "0a"x || "Description=LSB:" desc || "0a"x || "[Service]" || "0a"x || "Type=forking" || "0a"x || "ExecStart=/etc/init.d/" || name "start" || "0a"x || "ExecStop=/etc/init.d/" || name "stop" || "0a"x)
  n["owner"] = "root"; n["group"] = "root"
::method sysv class
  use strict arg server, u
  return self~fileOf(server, u)~left(28) == "/run/systemd/generator.late/"

/* the file of a unit: the first folder that has it; a link is followed to another name or to /dev/null */
::method fileOf class
  use strict arg server, u
  w = server~world
  do d over self~folders; if w~present(d || "/" || u) then return d || "/" || u; end
  return ""
::method full class
  use strict arg u
  if u~pos(".") = 0 then return u || ".service"
  return u
::method realName class
  use strict arg server, u
  u = self~full(u); w = server~world
  do 5
    f = self~fileOf(server, u); if f == "" then return u
    n = w~lnode(f); if n["type"] \== "l" then return u
    if n["data"] == "/dev/null" then return u
    u = .ShellPath~baseOf(n["data"])
  end
  return u
::method all class
  use strict arg server
  out = .array~new; w = server~world; seen = .set~new
  do d over self~folders
    if \w~isDir(d) then iterate
    do n over w~children(d)
      if n~right(8) \== ".service" & n~right(7) \== ".socket" & n~right(7) \== ".target" & n~right(6) \== ".timer" then iterate
      if n~pos("@.") > 0 | seen~hasIndex(n) then iterate
      l = w~lnode(d || "/" || n); if l["type"] == "l", l["data"] \== "/dev/null" then iterate
      if l["type"] == "d" then iterate
      out~append(n); seen~put(n)
    end
  end
  return out
::method valueOf class          /* Array of (value, line) for KEY= in a unit file, the last; .nil */
  use strict arg server, u, key
  f = self~fileOf(server, u); if f == "" then return .nil
  l = server~linesOf(f); if l == .nil then return .nil
  found = .nil
  do i = 1 to l~items; if l[i]~left(key~length + 1) == key || "=" then found = .array~of(l[i]~substr(key~length + 2), i); end
  return found
::method describe class
  use strict arg server, u
  v = self~valueOf(server, u, "Description"); if v == .nil then return u
  return u "-" v[1]
::method masked class
  use strict arg server, u
  f = self~fileOf(server, u); if f == "" then return .false
  n = server~world~lnode(f); if n["type"] == "l" then return n["data"] == "/dev/null"
  return .false
::method state class
  use strict arg server, u
  if self~masked(server, u) then return "masked"
  w = server~world; any = .false
  if self~sysv(server, u) then do; parse var u name ".service"; if w~present("/etc/rc2.d/S01" || name) then return "enabled"; return "disabled"; end
  do k over .array~of("WantedBy", "RequiredBy", "Alias", "Also")
    v = self~valueOf(server, u, k); if v == .nil then iterate
    any = .true
    if k \== "WantedBy" & k \== "RequiredBy" then iterate
    ext = ".wants/"; if k == "RequiredBy" then ext = ".requires/"
    do t over v[1]~space(1)~makeArray(" "); if w~present("/etc/systemd/system/" || t || ext || u) then return "enabled"; end
  end
  if any then return "disabled"
  return "static"
::method enable class           /* the links that [Install] asks for; returns Array of (link, target) */
  use strict arg server, u
  w = server~world; out = .array~new; file = self~fileOf(server, u); if file == "" then return out
  if self~sysv(server, u) then do
    parse var u name ".service"; to = "/etc/rc2.d/S01" || name; if w~present(to) then return out
    w~link(to, "../init.d/" || name); n = w~lnode(to); n["owner"] = "root"; n["group"] = "root"; return .array~of(.array~of(to, "../init.d/" || name))
  end
  do k over .array~of("WantedBy", "RequiredBy", "Alias")
    v = self~valueOf(server, u, k); if v == .nil then iterate
    do t over v[1]~space(1)~makeArray(" ")
      select
        when k == "Alias" then to = "/etc/systemd/system/" || t
        when k == "RequiredBy" then to = "/etc/systemd/system/" || t || ".requires/" || u
        otherwise to = "/etc/systemd/system/" || t || ".wants/" || u
      end
      if w~present(to) then iterate
      w~link(to, file); n = w~lnode(to); n["owner"] = "root"; n["group"] = "root"; out~append(.array~of(to, file))
    end
  end
  return out
::method disable class
  use strict arg server, u
  w = server~world; out = .array~new
  if self~sysv(server, u) then do; parse var u name ".service"; if w~present("/etc/rc2.d/S01" || name) then do; w~remove("/etc/rc2.d/S01" || name); out~append("/etc/rc2.d/S01" || name); end; return out; end
  do p over w~walk("/etc/systemd/system")
    n = w~lnode(p); if n == .nil then iterate
    if n["type"] \== "l" then iterate
    if .ShellPath~baseOf(p) == u | .ShellPath~baseOf(n["data"]) == u then do; if n["data"] == "/dev/null" then iterate; w~remove(p); out~append(p); end
  end
  return out
/* what systemd itself finds before it starts the program */
::method blocked class
  use strict arg server, u
  if self~masked(server, u) then return "Unit" u "is masked."
  if self~fileOf(server, u) == "" then return "Unit" u "not found."
  v = self~valueOf(server, u, "ExecStart")
  if v == .nil then do
    if u~right(8) == ".service" then return u || ": Service has no ExecStart=, ExecStop=, or SuccessAction=. Refusing."
    return ""
  end
  prog = v[1]~word(1)
  do while prog \== "", pos(prog~left(1), "-@:+!") > 0; prog = prog~substr(2); end
  if prog == "/bin/true" | prog == "/bin/sh" | prog == "/usr/bin/env" then return ""
  if prog~left(1) == "/", \server~has(prog) then do
    /* helper scripts of a package outside the program folders are not in the list of names: they are taken to be there */
    if prog~pos("/bin/") > 0 | prog~pos("/sbin/") > 0 then return u || ": Unable to locate executable '" || prog || "': No such file or directory"
  end
  return ""

::class SvcSystemctl subclass CmdSystemctl public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  server = .LinuxServer~of(exec~world); w = exec~world; verb = ""; names = .array~new; now = .false; quiet = .false; failedOnly = .false
  do i = 2 to argv~items
    a = argv[i]
    select
      when a == "--now" then now = .true
      when a == "-q" | a == "--quiet" then quiet = .true
      when a == "--failed" then failedOnly = .true
      when a~left(1) == "-" then nop
      when verb == "" then verb = a
      otherwise names~append(a)
    end
  end
  if failedOnly, verb == "" then verb = "list-units"
  d = .directory~new; d["tool"] = "systemctl"; d["verb"] = verb; d["class"] = "modify"; if wordPos(verb, "status is-active is-enabled is-failed show cat list-units list-unit-files") > 0 then d["class"] = "read"
  d["operands"] = names~makeString("L", " "); w~effect("service", d)
  if d["class"] == "modify", w~user \== "root" then do
    self~err(io, "Failed to" verb names~makeString("L", " ") || ": Interactive authentication required."); return 1
  end
  select
    when verb == "daemon-reload" | verb == "daemon-reexec" | verb == "reset-failed" then return 0
    when verb == "list-units" | verb == "list-unit-files" | verb == "" then do
      do u over .Systemd~all(server)
        bad = server~failed(u); act = "inactive"; if server~unitRunning(u) then act = "active"; if bad \== "" then act = "failed"
        if failedOnly, act \== "failed" then iterate
        if verb == "list-unit-files" then self~out(io, u~left(40) .Systemd~state(server, u) || "0a"x)
        else if act \== "inactive" then self~out(io, u~left(40) "loaded" act || "0a"x)
      end
      return 0
    end
    otherwise nop
  end
  st = 0
  do name over names
    u = .Systemd~full(name); real = .Systemd~realName(server, u); there = .Systemd~fileOf(server, u) \== ""
    if \there then do
      select
        when verb == "is-active" then do; if \quiet then self~out(io, "inactive" || "0a"x); st = 3; end
        when verb == "status" then do; self~err(io, "Unit" u "could not be found."); st = 4; end
        when verb == "is-enabled" then do; self~err(io, "Failed to get unit file state for" u || ": No such file or directory"); st = 1; end
        when wordPos(verb, "enable disable mask unmask") > 0 then do; self~err(io, "Failed to" verb "unit: Unit file" u "does not exist."); st = 1; end
        otherwise do; self~err(io, "Failed to" verb u || ": Unit" u "not found."); st = 5; end
      end
      iterate
    end
    select
      when verb == "status" then do
        act = "inactive (dead)"; if server~unitRunning(u) then act = "active (running)"; bad = server~failed(real); if bad \== "" then do; act = "failed (Result: exit-code)"; end
        if act \== "active (running)" then st = 3
        v = .Systemd~valueOf(server, real, "Description"); desc = real; if v \== .nil then desc = v[1]
        self~out(io, "*" real "-" desc || "0a"x || "     Loaded: loaded (" || .Systemd~fileOf(server, real) || ";" .Systemd~state(server, real) || ")" || "0a"x || "     Active:" act || "0a"x)
        log = .array~new; do j over server~journal; if j[1] == real then log~append(j[2]); end
        do k = max(1, log~items - 5) to log~items; if k = max(1, log~items - 5) then self~out(io, "0a"x); self~out(io, real || ":" log[k] || "0a"x); end
      end
      when verb == "is-active" then do
        if server~unitRunning(u) then act = "active"; else do; act = "inactive"; if server~failed(real) \== "" then act = "failed"; st = 3; end
        if \quiet then self~out(io, act || "0a"x)
      end
      when verb == "is-failed" then do; if server~failed(real) \== "" then self~out(io, "failed" || "0a"x); else do; self~out(io, "active" || "0a"x); st = 1; end; end
      when verb == "is-enabled" then do; s = .Systemd~state(server, real); if \quiet then self~out(io, s || "0a"x); if s \== "enabled" & s \== "static" then st = 1; end
      when verb == "cat" then self~out(io, "#" .Systemd~fileOf(server, real) || "0a"x || server~textOf(.Systemd~fileOf(server, real)))
      when wordPos(verb, "start restart reload reload-or-restart try-restart condrestart") > 0 then do
        if verb == "start", server~unitRunning(u), \.Systemd~masked(server, real) then iterate
        if verb == "reload", \server~unitRunning(u) then do; self~err(io, real || " is not active, cannot reload."); st = 1; iterate; end
        if verb == "try-restart" | verb == "condrestart" then if \server~unitRunning(u) then iterate
        why = server~startUnit(u)
        if why \== "" then do
          st = 1
          if why~pos("is masked") > 0 then self~err(io, "Failed to" verb real || ":" why)
          else do
            self~err(io, "Job for" real "failed because the control process exited with error code.")
            self~err(io, 'See "systemctl status' real || '" and "journalctl -xeu' real || '" for details.')
          end
          led = server~ledger; if led~current \== .nil then led~current~note = "the journal says:" why~translate(" ", "0a"x)
        end
      end
      when verb == "stop" | verb == "kill" then do
        /* a unit whose ExecStop does nothing and that remains after exit keeps its effect: that is the subsystem's to say */
        server~stopUnit(u)
      end
      when verb == "enable" | verb == "reenable" then do
        if .Systemd~masked(server, real) then do; self~err(io, "Failed to enable unit: Unit file" .Systemd~fileOf(server, real) "is masked."); st = 1; iterate; end
        do l over .Systemd~enable(server, real); self~err(io, "Created symlink" l[1] "->" l[2] || "."); end
        server~syncUnits
        if now then do; why = server~startUnit(u); if why \== "" then do; self~err(io, "Job for" real "failed because the control process exited with error code."); st = 1; end; end
      end
      when verb == "disable" then do
        do l over .Systemd~disable(server, real); self~err(io, "Removed" l || "."); end
        server~syncUnits; if now then server~stopUnit(u)
      end
      when verb == "mask" then do
        to = "/etc/systemd/system/" || real
        do l over .Systemd~disable(server, real); end
        w~link(to, "/dev/null"); n = w~lnode(to); n["owner"] = "root"; n["group"] = "root"; self~err(io, "Created symlink" to "-> /dev/null."); server~syncUnits; if now then server~stopUnit(u)
      end
      when verb == "unmask" then do; to = "/etc/systemd/system/" || real; if .Systemd~masked(server, real) then do; w~remove(to); self~err(io, "Removed" to || "."); end; server~syncUnits; end
      otherwise return self~notModelled(exec, argv, io, "command")
    end
  end
  return st

::class SvcJournalctl subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "log_viewer"
::method run
  use strict arg exec, argv, io
  server = .LinuxServer~of(exec~world); unit = ""; n = 0
  do i = 2 to argv~items
    a = argv[i]
    if a == "-u" | a~left(7) == "--unit=" | (a~left(1) == "-" & a~left(2) \== "--" & a~right(1) == "u") then do
      if a~left(7) == "--unit=" then unit = a~substr(8); else if i < argv~items then do; i = i + 1; unit = argv[i]; end
    end
    if a == "-n", i < argv~items then do; i = i + 1; n = argv[i]; end
  end
  if unit \== "" then unit = .Systemd~realName(server, unit)
  out = .array~new
  do j over server~journal; if unit == "" | j[1] == unit then out~append(j[1] || ":" j[2]); end
  from = 1; if n > 0 then from = max(1, out~items - n + 1)
  if out~items = 0 then self~out(io, "-- No entries --" || "0a"x)
  do i = from to out~items; self~out(io, out[i] || "0a"x); end
  return 0

::class SvcService subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "service_manager"
::method run
  use strict arg exec, argv, io
  if argv~items < 3 then return self~notModelled(exec, argv, io, "command")
  server = .LinuxServer~of(exec~world)
  if .Systemd~fileOf(server, .Systemd~full(argv[2])) == "" then do; self~err(io, argv[2] || ": unrecognized service"); return 1; end
  return .SvcSystemctl~new~run(exec, .array~of("systemctl", argv[3], argv[2]), io)

/* openSUSE still has chkconfig (package aaa_base) */
::class SvcChkconfig subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "service_manager"
::method run
  use strict arg exec, argv, io
  if argv~items \= 3 then return self~notModelled(exec, argv, io, "command")
  verb = ""; if argv[3] == "on" then verb = "enable"; if argv[3] == "off" then verb = "disable"
  if verb == "" then return self~notModelled(exec, argv, io, "command")
  return .SvcSystemctl~new~run(exec, .array~of("systemctl", verb, argv[2]), io)

/* dpkg -V and rpm -V: which configuration files are not as they were shipped. The rest goes to the machine's own command */
::class SvcVerify public
::method changed class
  use strict arg server, pkg
  out = .array~new; w = server~world
  do p over .ShellSystem~sortNames(server~pristine~allIndexes)
    o = server~origin~at(p); if o == .nil then iterate
    if o~pos("install script") > 0 then iterate
    if pkg \== "", o~word(1) \== pkg then iterate
    n = w~node(p); was = server~pristine[p]
    if n == .nil then do; out~append(.array~of(p, "missing")); iterate; end
    f = ""; if n["data"] \== was[1] then f = f || "S5T"; if n["mode"]~right(4, "0") \== was[2]~right(4, "0") then f = f || "M"; if n["owner"] \== "root" then f = f || "U"
    if f \== "" then out~append(.array~of(p, f))
  end
  return out
::class SvcDpkg subclass CmdDpkg public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  if argv~items < 2 then return self~run:super(exec, argv, io)
  if argv[2] \== "-V" & argv[2] \== "--verify" then return self~run:super(exec, argv, io)
  pkg = ""; if argv~items > 2 then pkg = argv[3]
  /* dpkg looks at the content only */
  do c over .SvcVerify~changed(.LinuxServer~of(exec~world), pkg)
    conf = " "; if c[1]~left(5) == "/etc/" then conf = "c"
    if c[2] == "missing" then self~out(io, "missing  " conf c[1] || "0a"x)
    else if c[2]~pos("5") > 0 then self~out(io, "??5??????" conf c[1] || "0a"x)
  end
  return 0
::class SvcRpm subclass CmdRpm public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  if argv~items < 2 then return self~run:super(exec, argv, io)
  if argv[2] \== "-V" & argv[2] \== "-Va" then return self~run:super(exec, argv, io)
  pkg = ""; if argv[2] == "-V" then do; if argv~items < 3 then do; self~err(io, "rpm: no arguments given for verify"); return 1; end; pkg = argv[3]; end
  st = 0
  do c over .SvcVerify~changed(.LinuxServer~of(exec~world), pkg)
    conf = " "; if c[1]~left(5) == "/etc/" then conf = "c"
    st = 1
    if c[2] == "missing" then do; self~out(io, "missing    " conf c[1] || "0a"x); iterate; end
    f = ""; do x over .array~of("S", "M", "5", "D", "L", "U", "G", "T", "P"); if c[2]~pos(x) > 0 then f = f || x; else f = f || "."; end
    self~out(io, f || " " conf c[1] || "0a"x)
  end
  return st

/* dnf install, and yum, which is a link to it: the names of the real archives decide. A package whose files were fetched is installed */
::class SvcDnf subclass CmdDnf public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  s = .LinuxServer~of(exec~world); verb = ""; names = .array~new; nl = "0a"x
  do i = 2 to argv~items; if argv[i]~left(1) == "-" then iterate; if verb == "" then verb = argv[i]; else names~append(argv[i]); end
  if verb \== "install" then return self~notModelled(exec, argv, io, "command")
  if exec~world~user \== "root" then do; self~err(io, "Error: This command has to be run with superuser privileges (under the root user on most systems)."); return 1; end
  away = ""; far = ""; do n over names; if \s~configs~sold(n) then do; self~out(io, "No match for argument:" n || nl); away = away n; end; else if s~configs~packages~at(n) == .nil then far = far n; end
  if away \== "" then do; self~err(io, "Error: Unable to find a match:" || away); return 1; end
  if far \== "" then do; self~err(io, "dnf:" || far || ": the archive has it, and this model has not its files (is not modelled)"); return 126; end
  new = .array~new; do n over names; if \s~installed~hasIndex(n) then new~append(n); else self~out(io, "Package" n || "-" || s~installed[n] "is already installed." || nl); end
  if new~items = 0 then do; self~out(io, "Dependencies resolved." || nl || "Nothing to do." || nl || "Complete!" || nl); return 0; end
  do n over new; ignore = s~configs~install(s, n); self~out(io, "Installed:" n || "-" || s~installed[n] || nl); end
  s~syncUnits; self~out(io, "Complete!" || nl); return 0

/* usermod -aG GROUP[,GROUP] USER */
::class SvcUsermod subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "identity"
::method run
  use strict arg exec, argv, io
  w = exec~world
  if argv~items \= 4 then return self~notModelled(exec, argv, io, "command")
  if argv[2] \== "-aG" & argv[2] \== "-G" then return self~notModelled(exec, argv, io, "command")
  if w~user \== "root" then do; self~err(io, "usermod: Permission denied."); return 1; end
  if .LinuxServer~of(w)~userLine(argv[4]) == "" then do; self~err(io, "usermod: user '" || argv[4] || "' does not exist"); return 6; end
  n = w~node("/etc/group"); lines = n["data"]~makeArray("0a"x); want = argv[3]~translate(" ", ","); found = ""
  do i = 1 to lines~items
    parse value lines[i] with g ":" p ":" id ":" members
    if wordPos(g, want) = 0 then iterate
    found = found g
    if wordPos(argv[4], members~translate(" ", ",")) = 0 then do; if members \== "" then members = members || ","; lines[i] = g || ":" || p || ":" || id || ":" || members || argv[4]; end
  end
  do g over want~space(1)~makeArray(" "); if wordPos(g, found) = 0 then do; self~err(io, "usermod: group '" || g || "' does not exist"); return 6; end; end
  n["data"] = lines~makeString("L", "0a"x) || "0a"x
  return 0

::class SvcReboot subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "power"
::method run
  use strict arg exec, argv, io
  if exec~world~user \== "root" then do; self~err(io, "Failed to set wall message, ignoring: Interactive authentication required."); return 1; end
  ignore = .LinuxServer~of(exec~world)~reboot
  return 0

::resource foreign
setenforce getenforce semanage setsebool getsebool restorecon sestatus audit2allow|SELinux, which Red Hat systems use where this one has AppArmor|aa-status, aa-enforce, aa-complain|aa-status, aa-enforce, aa-complain|dnf install policycoreutils-python-utils
aa-status aa-enforce aa-complain aa-disable aa-teardown apparmor_parser|AppArmor, which Debian, Ubuntu and SUSE use where this one has SELinux|install apparmor and apparmor-utils|install apparmor-parser and apparmor-utils|getenforce, setenforce, semanage
authconfig|Red Hat up to version 7|pam-auth-update|pam-config|authselect (authconfig went away with version 8)
authselect|Red Hat|pam-auth-update|pam-config|authselect
pam-auth-update|Debian and Ubuntu|pam-auth-update (libpam-runtime)|pam-config|authselect
pam-config|SUSE|pam-auth-update|pam-config|authselect
yum dnf microdnf|Red Hat and Fedora|apt-get|zypper|dnf
zypper|SUSE|apt-get|zypper|dnf
apt apt-get dpkg apt-key debconf-set-selections add-apt-repository|Debian and Ubuntu|apt-get|zypper, rpm|dnf, rpm
rpm|Red Hat and SUSE|dpkg|rpm|rpm
chkconfig|Red Hat and SUSE|systemctl enable, systemctl disable|systemctl enable, systemctl disable|systemctl enable, systemctl disable
update-rc.d invoke-rc.d|Debian and Ubuntu|systemctl enable|systemctl enable, systemctl disable|systemctl enable, systemctl disable
firewall-cmd|firewalld, which Red Hat and SUSE use|nft, or ufw where it is installed|firewall-cmd (package firewalld)|firewall-cmd (package firewalld)
ufw|Ubuntu and Debian|ufw (package ufw)|firewall-cmd|firewall-cmd
a2enmod a2dismod|Debian, Ubuntu and SUSE|a2enmod|a2enmod|a LoadModule line in /etc/httpd/conf.modules.d
a2ensite a2dissite a2enconf a2disconf|Debian and Ubuntu|a2ensite|a file in /etc/apache2/vhosts.d or /etc/apache2/conf.d|a file in /etc/httpd/conf.d
httpd|Red Hat|apache2, apachectl|apachectl|httpd
apache2 apache2ctl|Debian and Ubuntu|apache2ctl|apachectl|httpd, apachectl
grub2-mkconfig|Red Hat and SUSE|update-grub|grub2-mkconfig|grub2-mkconfig
update-grub|Debian and Ubuntu|update-grub|grub2-mkconfig|grub2-mkconfig
update-ca-trust|Red Hat|update-ca-certificates|update-ca-certificates|update-ca-trust
update-ca-certificates|Debian, Ubuntu and SUSE|update-ca-certificates|update-ca-certificates|update-ca-trust
useradd adduser addgroup|Debian (adduser, addgroup)|adduser|useradd, groupadd|useradd, groupadd
::END
