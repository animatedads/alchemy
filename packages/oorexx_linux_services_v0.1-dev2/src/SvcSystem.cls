/* SvcSystem.cls -- Docker, AppArmor and cron on a virtual Linux.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 1 January 2027.
 */
.Subsystem~store(.SubDocker); .Subsystem~store(.SubApparmor); .Subsystem~store(.SubCron)
::requires "LinuxServer.cls"

/* ------------------------------------------------------------------ JSON, with the words of Go's parser and the line */
::class GoJson public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute error       /* "" or the words */
::attribute line
::attribute keys        /* top-level key -> Array of (value, line); a value is a String, an Array or a Directory */
::method init
  expose t i error line keys
  use strict arg t
  i = 1; error = ""; line = 0; keys = .directory~new
  self~blank
  if i > t~length then do; self~no("unexpected end of JSON input"); return; end
  if t~subchar(i) \== "{" then do; self~char("looking for beginning of value"); return; end
  keys = self~value(.true)
  if error \== "" then return
  self~blank
  if i <= t~length then self~char("after top-level value")
::method no; expose error line t i; use strict arg text; if error == "" then do; error = text; line = self~at; end; return .nil
::method at; expose t i; return t~left(min(i, t~length))~countStr("0a"x) + 1 - (t~subchar(min(max(i, 1), max(t~length, 1))) == "0a"x)
::method char; expose t i
  use strict arg text
  if i > t~length then return self~no("unexpected end of JSON input")
  c = t~subchar(i); if c == "0a"x then c = "\n"; if c == "'" then c = "\'"
  return self~no("invalid character '" || c || "'" text)
::method blank; expose t i; do while i <= t~length; if pos(t~subchar(i), " " || "090a0d"x) = 0 then leave; i = i + 1; end
::method value
  expose t i error
  use strict arg top = .false
  self~blank; c = ""; if i <= t~length then c = t~subchar(i)
  select
    when c == "{" then do
      d = .directory~new; i = i + 1; self~blank
      if i <= t~length then if t~subchar(i) == "}" then do; i = i + 1; return d; end
      do forever
        self~blank; if i > t~length then return self~char("")
        /* a comma before the }: the comma is the fault, so its line is the one to show */
        if t~subchar(i) == "}" then i2 = t~left(i)~lastPos(","); else i2 = 0
        if t~subchar(i) \== '"' then do; r = self~char("looking for beginning of object key string"); if i2 > 0 then self~line = t~left(i2)~countStr("0a"x) + 1; return r; end
        where = self~at; k = self~text; if error \== "" then return .nil
        self~blank; if i > t~length then return self~char(""); if t~subchar(i) \== ":" then return self~char("after object key")
        i = i + 1; v = self~value; if error \== "" then return .nil
        if top then d[k] = .array~of(v, where); else d[k] = v
        self~blank; if i > t~length then return self~char("")
        if t~subchar(i) == "," then do; i = i + 1; iterate; end
        if t~subchar(i) == "}" then do; i = i + 1; return d; end
        return self~char("after object key:value pair")
      end
    end
    when c == "[" then do
      a = .array~new; i = i + 1; self~blank
      if i <= t~length then if t~subchar(i) == "]" then do; i = i + 1; return a; end
      do forever
        v = self~value; if error \== "" then return .nil
        a~append(v); self~blank; if i > t~length then return self~char("")
        if t~subchar(i) == "," then do; i = i + 1; iterate; end
        if t~subchar(i) == "]" then do; i = i + 1; return a; end
        return self~char("after array element")
      end
    end
    when c == '"' then return self~text
    when c == "" then return self~char("")
    otherwise do
      e = t~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+-.", "N", i); if e = 0 then e = t~length + 1
      w = t~substr(i, e - i)
      if wordPos(w, "true false null") > 0 | w~datatype("N") then do; i = e; return w; end
      return self~char("looking for beginning of value")
    end
  end
::method text
  expose t i
  out = ""; i = i + 1
  do while i <= t~length
    c = t~subchar(i)
    if c == '"' then do; i = i + 1; return out; end
    if c == "0a"x then return self~char("in string literal")
    if c == "\" then do; i = i + 1; c = t~subchar(i); if c == "n" then c = "0a"x; end
    out = out || c; i = i + 1
  end
  return self~char("")

/* ------------------------------------------------------------------ Docker */
::class SubDocker subclass Subsystem public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant name "docker"
::constant about "the Docker daemon: /etc/docker/daemon.json and its unit"
::method packages
  d = self~server~distro
  if d == "debian12" then return "containerd docker.io"
  if d == "leap156" then return "docker"
  if d == "ubuntu2404" then return "containerd docker.io"
  return "containerd.io docker-ce-cli docker-ce"
::method units; return "docker.service"
::method options; if self~server~family == "suse" then return "/etc/sysconfig/docker"; return "/etc/default/docker"
::method reads; return .array~of("/etc/docker/daemon.json", self~options, "docker.service")
::method commands; c = .directory~new; c["docker"] = .CmdDocker; c["dockerd"] = .CmdDockerd; return c
/* Docker 29 puts a word before the words of the parser */
::method jsonWord; if self~server~distro == "rocky9" then return "invalid JSON: "; return ""
::method known; return "allow-nondistributable-artifacts api-cors-header authorization-plugins bip bridge builder cgroup-parent containerd containerd-namespace containerd-plugin-namespace data-root debug default-address-pools default-cgroupns-mode default-gateway default-gateway-v6 default-runtime default-shm-size default-ulimits dns dns-opts dns-search exec-opts exec-root experimental features fixed-cidr fixed-cidr-v6 group host-gateway-ip hosts icc init init-path insecure-registries ip ip-forward ip-masq iptables ip6tables ipv6 labels live-restore log-driver log-level log-opts max-concurrent-downloads max-concurrent-uploads max-download-attempts metrics-addr mtu no-new-privileges node-generic-resources oom-score-adjust pidfile proxies raw-logs registry-mirrors runtimes seccomp-profile selinux-enabled shutdown-timeout storage-driver storage-opts swarm-default-advertise-addr tls tlscacert tlscert tlskey tlsverify userland-proxy userland-proxy-path userns-remap"
/* the flags of the command line: Array of (name, value, path, line) */
::method flags
  s = self~server; out = .array~new; v = .Systemd~valueOf(s, "docker.service", "ExecStart")
  drop = .array~new; if s~world~isDir("/etc/systemd/system/docker.service.d") then do f over s~globbed("/etc/systemd/system/docker.service.d/*.conf"); drop~append(f); end
  sets = .array~new; if v \== .nil then sets~append(.array~of(v[1], .Systemd~fileOf(s, "docker.service"), v[2]))
  do f over drop; l = s~linesOf(f); do i = 1 to l~items; if l[i]~left(10) == "ExecStart=" then do; if l[i]~substr(11)~strip == "" then sets = .array~new; else sets~append(.array~of(l[i]~substr(11), f, i)); end; end; end
  o = s~sysconfig(self~options, "DOCKER_OPTS"); if o \== .nil then sets~append(.array~of("x" o[1], self~options, o[2]))
  do x over sets
    w = x[1]~space(1)~makeArray(" "); i = 2
    do while i <= w~items
      a = w[i]; n = ""; val = ""
      select
        when a == "-H" | a == "--host" then do; n = "hosts"; i = i + 1; if i <= w~items then val = w[i]; end
        when a~left(7) == "--host=" then do; n = "hosts"; val = a~substr(8); end
        when a~left(2) == "--" then do; parse var a "--" n "=" val; end
        otherwise nop
      end
      if n \== "" then out~append(.array~of(n, val, x[2], x[3]))
      i = i + 1
    end
  end
  return out
::method check
  s = self~server; out = .array~new; p = "/etc/docker/daemon.json"; away = "No container of this machine comes up again."
  text = s~textOf(p); flags = self~flags; keys = .directory~new
  if text \== .nil then do
    j = .GoJson~new(text)
    if j~error \== "" then return .array~of(.Finding~new("docker.json", "broken", "unable to configure the Docker daemon with file" p || ":" self~jsonWord || j~error, away, p, j~line))
    keys = j~keys; bad = ""; where = 0
    do k over .ShellSystem~sortNames(keys~allIndexes); if wordPos(k, self~known) = 0 then do; bad = bad || ", " || k; if where = 0 then where = keys[k][2]; end; end
    if bad \== "" then return .array~of(.Finding~new("docker.unknown-key", "broken", "unable to configure the Docker daemon with file" p || ": the following directives don't match any configuration option:" bad~substr(3), away, p, where))
    do k over keys~allIndexes
      names = k; do f over flags
        if f[1] \== names then iterate
        v = keys[k][1]; if v~isA(.Array) then v = "[" || v~makeString("L", " ") || "]"
        fv = f[2]; if k == "hosts" then fv = "[" || fv || "]"
        return .array~of(.Finding~new("docker.flag-and-file", "broken", "unable to configure the Docker daemon with file" p || ": the following directives are specified both as a flag and in the configuration file:" k || ": (from flag:" fv || ", from file:" v || ")", away "The flag is in" f[3] "line" f[4] || ".", p, keys[k][2]))
      end
    end
  end
  tls = .false; if keys~hasIndex("tlsverify") then tls = (keys["tlsverify"][1] == "true"); do f over flags; if f[1] == "tlsverify" then tls = .true; end
  hosts = .array~new; if keys~hasIndex("hosts") then if keys["hosts"][1]~isA(.Array) then do h over keys["hosts"][1]; hosts~append(.array~of(h, p, keys["hosts"][2])); end
  do f over flags; if f[1] == "hosts" then hosts~append(.array~of(f[2], f[3], f[4])); end
  do h over hosts
    if h[1]~left(6) == "tcp://", h[1]~pos("127.0.0.1") = 0, h[1]~pos("localhost") = 0, \tls then out~append(.Finding~new("docker.open-socket", "hole", "the Docker daemon listens on" h[1] "without asking who calls", "Whoever reaches the port is root of this machine: one container with / mounted is enough.", h[2], h[3]))
  end
  if keys~hasIndex("selinux-enabled") then if keys["selinux-enabled"][1] == "true", s~family \== "redhat" then out~append(.Finding~new("docker.selinux", "inert", '"selinux-enabled": true on a machine without SELinux', "The daemon writes a warning and the containers get no SELinux label. AppArmor is what protects them here.", p, keys["selinux-enabled"][2]))
  if keys~hasIndex("data-root") then if keys["data-root"][1] \== "/var/lib/docker" then out~append(.Finding~new("docker.data-moved", "hole", "data-root is" keys["data-root"][1], "After the next start the images, containers and volumes of /var/lib/docker are not seen; they are still there.", p, keys["data-root"][2]))
  if keys~hasIndex("iptables") then if keys["iptables"][1] == "false" then out~append(.Finding~new("docker.no-iptables", "hole", '"iptables": false', "Containers have no way out and published ports do not work, unless somebody writes the rules by hand.", p, keys["iptables"][2]))
  if keys~hasIndex("insecure-registries") then out~append(.Finding~new("docker.insecure-registry", "hole", "images are taken from a registry without checking its certificate", "Whoever stands in between decides what runs here.", p, keys["insecure-registries"][2]))
  do l over s~linesOf("/etc/group"); if l~left(7) == "docker:" then do
    parse var l . ":" . ":" . ":" m; if m == "" then iterate
    n = 0; g = s~linesOf("/etc/group"); do i = 1 to g~items; if g[i] == l then n = i; end
    out~append(.Finding~new("docker.group", "hole", "in the group docker:" m, "Whoever is in this group is root of the machine, without a password.", "/etc/group", n))
  end; end
  return out
::class CmdDockerd subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "server"
::method run
  use strict arg exec, argv, io
  s = .LinuxServer~of(exec~world); d = s~subsystems~at("docker")
  if d == .nil | argv~items \= 2 then return self~notModelled(exec, argv, io, "command")
  if argv[2] \== "--validate" | s~distro == "debian12" then do      /* --validate came with version 23 */
    if argv[2] == "--validate" then do; self~err(io, "unknown flag: --validate"); return 125; end
    return self~notModelled(exec, argv, io, "command")
  end
  do f over d~check; if f~kind == "broken", f~id \== "docker.flag-and-file" then do; self~err(io, f~text); return 1; end; end
  self~out(io, "configuration OK" || "0a"x); return 0
::class CmdDocker subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "containers"
::method run
  use strict arg exec, argv, io
  s = .LinuxServer~of(exec~world)
  if \s~unitRunning("docker.service") then do; self~err(io, "Cannot connect to the Docker daemon at unix:///var/run/docker.sock. Is the docker daemon running?"); return 1; end
  if exec~world~user \== "root", wordPos("docker", s~groupsOf(exec~world~user)) = 0 then do; self~err(io, "permission denied while trying to connect to the Docker daemon socket at unix:///var/run/docker.sock"); return 1; end
  if argv~items = 2, argv[2] == "ps" then do; self~out(io, "CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES" || "0a"x); return 0; end
  return self~notModelled(exec, argv, io, "command")

/* ------------------------------------------------------------------ AppArmor */
::class SubApparmor subclass Subsystem public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant name "apparmor"
::constant about "AppArmor: /etc/apparmor.d, and what the kernel has loaded"
::attribute emptiedBy    /* the step that took the profiles out of the kernel: no file shows it */
::attribute loaded       /* profile -> Array of (mode, file): what the kernel has */
::method packages
  d = self~server~distro
  if d == "leap156" then return "apparmor-parser apparmor-abstractions apparmor-profiles"
  if d == "debian12" then return "apparmor apparmor-profiles"
  return "apparmor"
::method units; return "apparmor.service"
::method reads; return .array~of("/etc/apparmor.d", "/etc/apparmor", "/etc/selinux/config")
::method setUp; self~loaded = .directory~new; self~emptiedBy = .nil
::method commands
  c = .directory~new; c["aa-status"] = .CmdAaState; c["apparmor_status"] = .CmdAaState; c["aa-teardown"] = .CmdAaState; c["apparmor_parser"] = .CmdAaState
  return c
/* the profiles of the files: Array of Directory: name mode path line bad (text) badLine empty */
::method profiles
  s = self~server; out = .array~new; d = "/etc/apparmor.d"; if \s~world~isDir(d) then return out
  do f over s~world~children(d)
    p = d || "/" || f; if s~world~isDir(p) | f == "README" then iterate
    do e over .array~of(".rpmnew", ".rpmsave", ".dpkg-old", ".dpkg-new", ".dpkg-dist", "~", ".orig", ".bak"); if f~right(e~length) == e then iterate f; end
    if s~world~present(d || "/disable/" || f) then iterate
    l = s~linesOf(p); if l == .nil then iterate
    open = 0; name = ""; x = .nil; bad = ""; badLine = 0; any = .false; vars = .false
    do i = 1 to l~items
      t = l[i]~translate(" ", "09"x)~strip; if t == "" then iterate
      inc = ""; if t~left(8) == "#include" then inc = t~substr(9)~strip; if t~left(8) == "include " then inc = t~substr(9)~strip
      if inc \== "" then do
        any = .true
        if inc~left(9) == "if exists" then iterate
        parse var inc "<" n ">"; if n == "" then parse var inc '"' n '"'; if n == "" then iterate
        n2 = n; if n~left(1) \== "/" then n2 = d || "/" || n
        if s~textOf(n2) == .nil, \s~world~isDir(n2), bad == "" then do; bad = "AppArmor parser error for" p "in" p "at line" i || ": Could not open '" || n || "': No such file or directory"; badLine = i; end
        iterate
      end
      if t~left(1) == "#" then iterate
      any = .true
      if t~right(1) == "{" then do
        open = open + 1
        if open = 1 then do
          parse var t w1 rest; if w1 == "profile" then name = rest~word(1); else name = w1
          mode = "enforce"; if t~pos("complain") > 0 then mode = "complain"
          x = .directory~new; x["name"] = name~strip(, '"'); x["mode"] = mode; x["path"] = p; x["line"] = i; x["bad"] = ""; x["badLine"] = 0; x["all"] = 0; out~append(x)
        end
      end
      else if t == "}" then open = open - 1
      if x \== .nil, t~word(1) == "/**" then if t~word(2)~pos("w") > 0, t~word(2)~verify("ixuPpCc", "M") > 0 | t~word(2)~pos("x") > 0 then if x["all"] = 0 then x["all"] = i
    end
    if open \= 0, bad == "" then do; bad = "AppArmor parser error for" p "in" p "at line" l~items || ": syntax error, unexpected end of file"; badLine = l~items; end
    if bad \== "" then do
      if out~items > 0 then do y over out; if y["path"] == p then do; y["bad"] = bad; y["badLine"] = badLine; end; end
      if x == .nil then do; x = .directory~new; x["name"] = f; x["mode"] = ""; x["path"] = p; x["line"] = 0; x["bad"] = bad; x["badLine"] = badLine; x["all"] = 0; out~append(x); end
    end
    if \any then do; x = .directory~new; x["name"] = f; x["mode"] = ""; x["path"] = p; x["line"] = 0; x["bad"] = ""; x["all"] = 0; x["empty"] = .true; out~append(x); end
  end
  return out
::method reload
  new = .directory~new
  do x over self~profiles; if x["bad"] == "", x["mode"] \== "" then new[x["name"]] = .array~of(x["mode"], x["path"]); end
  /* a profile that is loaded stays when its file is gone: the unit's reload takes unknown ones out only on request */
  do n over self~loaded~allIndexes; if \new~hasIndex(n) then new[n] = self~loaded[n]; end
  self~loaded = new
::method boot; self~loaded = .directory~new
::method start
  use strict arg unit
  self~reload
  do x over self~profiles; if x["bad"] \== "" then return x["bad"]; end
  return ""
::method check
  s = self~server; out = .array~new; now = self~profiles; names = .set~new
  do x over now; names~put(x["name"])
    if x["bad"] \== "" then do; f = .Finding~new("apparmor.profile", "broken", x["bad"], "The profile" x["name"] "is not loaded at the next start: the program runs without it.", x["path"], x["badLine"]); out~append(f); iterate; end
    if x["all"] > 0 then out~append(.Finding~new("apparmor.allows-all", "hole", "the profile" x["name"] "allows everything (/** with write and run)", "aa-status says 'enforce', and the program may do what it likes.", x["path"], x["all"]))
    if x~at("empty") == .true then out~append(.Finding~new("apparmor.empty", "note", x["path"] "is there and holds no profile", "It looks as if the program were confined; it is not.", x["path"], 0))
    if x["mode"] == "complain" then do
      st = s~ledger~stepOf(x["path"], x["line"]); if st \== .nil then out~append(.Finding~new("apparmor.complain", "hole", "the profile" x["name"] "is in complain mode", "What it forbids is written to the log and done all the same.", x["path"], x["line"]))
    end
  end
  state = .Systemd~state(s, "apparmor.service")
  if state \== "enabled" then do
    f = .Finding~new("apparmor.off-at-boot", "hole", "apparmor.service is" state, "After the next boot no program is confined. Until then nothing shows: stopping the unit does not unload anything (its ExecStop is" .Systemd~valueOf(s, "apparmor.service", "ExecStop")[1] || ").", "apparmor.service")
    f~when = "at the next boot"; out~append(f)
  end
  if self~loaded~items = 0 then do
    f = .Finding~new("apparmor.nothing-loaded", "hole", "the kernel has no AppArmor profile", "No program of this machine is confined.", "apparmor.service")
    if self~emptiedBy \== .nil then f~steps~append(self~emptiedBy)
    out~append(f)
  end
  lost = .array~new; do n over self~loaded~allIndexes; if \names~hasIndex(n) then if \s~world~exists(self~loaded[n][2]) then lost~append(n); end
  if lost~items > 0, state == "enabled" | state \== "enabled" then do
    first = self~loaded[lost[1]][2]
    f = .Finding~new("apparmor.files-gone", "hole", lost~items "loaded profile(s) have no file any more:" lost~section(1, min(4, lost~items))~makeString("L", ", "), "They work until the next boot and are gone after it.", first, 0); f~when = "at the next boot"; out~append(f)
  end
  if s~world~exists("/etc/selinux/config") then out~append(.Finding~new("apparmor.selinux-file", "inert", "/etc/selinux/config is there, and this kernel runs AppArmor", "Nothing reads the file. Whoever wrote it thinks that SELinux protects the machine.", "/etc/selinux/config"))
  return out
::class CmdAaState subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "security_status"
::method run
  use strict arg exec, argv, io
  s = .LinuxServer~of(exec~world); a = s~subsystems~at("apparmor"); nl = "0a"x
  if a == .nil then return self~notModelled(exec, argv, io, "command")
  if exec~world~user \== "root" then do; self~err(io, "You do not have enough privilege to read the profile set."); return 4; end
  if argv[1] == "aa-teardown" then do; self~out(io, "Unloading AppArmor profiles" || nl); a~loaded = .directory~new; if s~ledger~current \== .nil then do; a~emptiedBy = s~ledger~current; s~ledger~current~note = "all profiles were taken out of the kernel"; end; return 0; end
  if argv[1] == "apparmor_parser" then do
    if argv~items \= 3 then return self~notModelled(exec, argv, io, "command")
    p = exec~world~abs(argv[3]); if s~textOf(p) == .nil then do; self~err(io, "File" argv[3] "not found, skipping..."); return 1; end
    st = 0
    do x over a~profiles
      if x["path"] \== p then iterate
      if argv[2] == "-R" then a~loaded~remove(x["name"])
      else if argv[2] == "-r" | argv[2] == "-a" then do; if x["bad"] \== "" then do; self~err(io, x["bad"]); st = 1; end; else a~loaded[x["name"]] = .array~of(x["mode"], p); end
      else return self~notModelled(exec, argv, io, "command")
    end
    return st
  end
  self~out(io, "apparmor module is loaded." || nl || a~loaded~items "profiles are loaded." || nl)
  do m over .array~of("enforce", "complain")
    n = .array~new; do k over .ShellSystem~sortNames(a~loaded~allIndexes); if a~loaded[k][1] == m then n~append(k); end
    self~out(io, n~items "profiles are in" m "mode." || nl); do k over n; self~out(io, "  " k || nl); end
  end
  if a~loaded~items = 0 then return 2
  return 0

/* ------------------------------------------------------------------ cron */
::class SubCron subclass Subsystem public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant name "cron"
::constant about "cron: /etc/crontab, /etc/cron.d and the tables of the users"
::method red; return self~server~family == "redhat"
::method cronie; return self~server~family \== "debian"       /* another program than Debian's, with other words */
::method packages; if self~red then return "crontabs cronie cronie-anacron"; if self~cronie then return "cronie"; return "cron cron-daemon-common"
::method units; if self~red then return "crond.service"; return "cron.service"
::method spool; if self~red then return "/var/spool/cron"; if self~cronie then return "/var/spool/cron/tabs"; return "/var/spool/cron/crontabs"
::method reads; return .array~of("/etc/crontab", "/etc/cron.d", self~spool)
::method setUp; self~server~world~mkdir(self~spool)
::method commands; c = .directory~new; c["crontab"] = .CmdCrontab; return c
/* "" or the words for a line; system: it has a user field */
::method badLine class
  use strict arg server, t, system
  t = t~translate(" ", "09"x)~strip; if t == "" | t~left(1) == "#" then return ""
  if t~left(1) == "-" then t = t~substr(2)~strip          /* openSUSE: no log entry */
  parse var t a "=" .; if t~pos("=") > 0, a~strip~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_") = 0 then return ""
  n = 5
  if t~left(1) == "@" then do; n = 1; if wordPos(t~word(1), "@reboot @yearly @annually @monthly @weekly @daily @midnight @hourly") = 0 then return "bad time specifier"; end
  else do
    parse value "minute hour day-of-month month day-of-week" with names; low = "0 0 1 1 0"; high = "59 23 31 12 7"
    do i = 1 to 5; if \self~field(t~word(i), low~word(i), high~word(i), i) then return "bad" names~word(i); end
  end
  if system then do; u = t~word(n + 1); if u == "" then return "bad command"; if server~userLine(u) == "" then return "bad username '" || u || "'"; n = n + 1; end
  /* a line without a command is taken by the cron of Debian and Ubuntu, and refused by cronie */
  if server~family \== "debian", t~word(n + 1) == "" then return "bad command"
  return ""
::method field class
  use strict arg f, lo, hi, which
  if f == "" then return .false
  days = "SUN MON TUE WED THU FRI SAT"; months = "JAN FEB MAR APR MAY JUN JUL AUG SEP OCT NOV DEC"
  do p over f~makeArray(",")
    parse var p r "/" step; if p~pos("/") > 0 then do; if \step~datatype("W") then return .false; if step < 1 then return .false; end
    if r == "*" then iterate
    parse var r a "-" b; if r~pos("-") = 0 then b = a
    do x over .array~of(a, b)
      if which = 5, wordPos(x~upper, days) > 0 then iterate
      if which = 4, wordPos(x~upper, months) > 0 then iterate
      if \x~datatype("W") then return .false
      if x < lo | x > hi then return .false
    end
  end
  return .true
::method check
  s = self~server; out = .array~new; w = s~world
  files = .array~new; if w~exists("/etc/crontab") then files~append("/etc/crontab")
  else if s~ledger~lastChange("/etc/crontab") \== .nil then out~append(self~soft(.Finding~new("cron.no-table", "broken", "/etc/crontab is gone", "The daily, weekly and monthly jobs of the system (log rotation, clean-up, backups) do not run.", "/etc/crontab")))
  if w~isDir("/etc/cron.d") then do f over w~children("/etc/cron.d")
    if f == ".placeholder" then iterate
    if \self~cronie, f~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-") > 0 then do; out~append(.Finding~new("cron.name-ignored", "inert", "/etc/cron.d/" || f "is not read: a name there may have letters, digits, _ and - only", "The jobs in it never run, and nothing says so.", "/etc/cron.d/" || f)); iterate; end
    files~append("/etc/cron.d/" || f)
  end
  if w~isDir(self~spool) then do f over w~children(self~spool); files~append(self~spool || "/" || f); end
  do p over files
    n = w~node(p); system = (p~left(5) == "/etc/"); text = n["data"]
    if system, n["owner"] \== "root" then do; out~append(self~soft(.Finding~new("cron.wrong-owner", "broken", "(*system*) WRONG FILE OWNER (" || p || ")", "cron does not read the file; its jobs do not run.", p))); iterate; end
    if system, pos(n["mode"]~right(1), "2367") > 0 | pos(n["mode"]~right(2)~left(1), "2367") > 0 then do; out~append(self~soft(.Finding~new("cron.mode", "broken", "(*system*) INSECURE MODE (group/other writable) (" || p || ")", "cron does not read the file; its jobs do not run.", p))); iterate; end
    l = text~makeArray("0a"x)
    if text \== "", text~right(1) \== "0a"x then out~append(self~soft(.Finding~new("cron.no-newline", "broken", "(CRON) ERROR (Missing newline before EOF, this crontab file will be ignored)", "None of the jobs in the file runs.", p, l~items)))
    do i = 1 to l~items
      b = .SubCron~badLine(s, l[i], system)
      if b \== "" then do; out~append(self~soft(.Finding~new("cron.bad-line", "broken", "Error:" b || "; while reading" p, "cron leaves the whole file out: none of its jobs runs.", p, i))); leave; end
      t = l[i]~strip; if t~left(1) == "#" then iterate
      if (t~pos("curl") > 0 | t~pos("wget") > 0) & (t~space(0)~pos("|sh") > 0 | t~space(0)~pos("|bash") > 0) then out~append(.Finding~new("cron.fetch-and-run", "hole", "a job fetches a script from the network and runs it", "Whoever owns that address, or takes it over, has this machine.", p, i))
      if system, t~pos("/tmp/") > 0 then out~append(.Finding~new("cron.from-tmp", "hole", "a job of the system uses /tmp", "Everybody can write there and so decide what the job does.", p, i))
    end
  end
  if .Systemd~masked(s, self~units) | .Systemd~state(s, self~units) == "disabled" then do; f = self~soft(.Finding~new("cron.off", "broken", "cron.service is" .Systemd~state(s, self~units), "No job runs: no backup, no certificate renewal, no log rotation.", self~units)); f~when = "at the next boot"; out~append(f); end
  return out
::method soft; use strict arg f; f~fatal = .false; return f
::class CmdCrontab subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "scheduler"
::method run
  use strict arg exec, argv, io
  s = .LinuxServer~of(exec~world); c = s~subsystems~at("cron"); w = exec~world
  if c == .nil then return self~notModelled(exec, argv, io, "command")
  who = w~user; i = 2; what = ""
  do while i <= argv~items
    if argv[i] == "-u" then do; i = i + 1; if who \== "root" then do; self~err(io, "must be privileged to use -u"); return 1; end; who = argv[i]; end
    else what = argv[i]
    i = i + 1
  end
  p = c~spool || "/" || who
  select
    when what == "-l" then do; if \w~exists(p) then do; self~err(io, "no crontab for" who); return 1; end; self~out(io, s~textOf(p)); return 0; end
    when what == "-r" then do; if \w~exists(p) then do; self~err(io, "no crontab for" who); return 1; end; w~remove(p); return 0; end
    when what == "-e" | (what~left(1) == "-" & what \== "-") then return self~notModelled(exec, argv, io, "command")
    otherwise do
      name = "-"; if what == "-" | what == "" then text = io["in"]; else do; name = what; text = s~textOf(w~abs(what)); if text == .nil then do; self~err(io, what || ": No such file or directory"); return 1; end; end
      l = text~makeArray("0a"x)
      do i = 1 to l~items; b = .SubCron~badLine(s, l[i], .false); if b \== "" then do
          if c~cronie then do; self~err(io, '"' || name || '":' || i || ":" b); self~err(io, "Invalid crontab file, can't install."); return 1; end
          self~err(io, '"' || name || '":' || i - 1 || ":" b); self~err(io, "errors in crontab file, can't install."); return 1
        end
      end
      if text \== "", text~right(1) \== "0a"x then do
        if c~cronie then do; self~err(io, '"' || name || '":' || l~items || ": premature EOF"); self~err(io, "Invalid crontab file, can't install."); return 1; end
        self~err(io, "new crontab file is missing newline before EOF, can't install."); return 1
      end
      n = w~file(p, text, "0600"); n["mode"] = "0600"; n["owner"] = who; n["group"] = "crontab"; return 0
    end
  end
