/* SvcSelinux.cls -- SELinux on a virtual Red Hat system: modes, labels, ports and booleans, out of the genuine policy.
 * Architecture: Tom Dyer ("emulated lockdown controls"). Coding: Claude (Opus 5.6), 1 January 2027.
 *
 * Nothing here is a rule of thumb. Which label a path gets is read in the file_contexts of selinux-policy-targeted (the same answer
 * as matchpathcon for the 1240 paths of tests/real/matchpathcon.txt). Which service may read which label and bind which port was
 * asked of the compiled policy with sesearch and seinfo (configs/asked/rocky9/policy.txt).
 * No kernel with SELinux stood behind the tests: what the services write into the log when they are refused is from their
 * documentation and not measured.
 */
.Subsystem~store(.SubSelinux)
::requires "LinuxServer.cls"

::class SelinuxPolicy public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute booleans      /* name -> .true when on, as shipped */
::attribute about         /* name -> its description */
::method for class
  expose sets
  use strict arg configs
  if \var("SETS") then sets = .directory~new
  if \sets~hasIndex(configs~distro) then sets[configs~distro] = self~new(configs)
  return sets[configs~distro]
::method init
  expose exact fuzzy subs read bind switch ports booleans about count
  use strict arg configs
  exact = .directory~new; fuzzy = .directory~new; subs = .array~new; count = 0
  top = .GenuineConfigs~home || "/made/" || configs~distro || "/etc/selinux/targeted/contexts/files/"
  self~specs(.GenuineConfigs~read(top || "file_contexts"), exact, fuzzy); self~specs(.GenuineConfigs~read(top || "file_contexts.homedirs"), exact, fuzzy)
  do l over configs~dataOf("selinux-policy-targeted", "/etc/selinux/targeted/contexts/files/file_contexts.subs_dist")~makeArray("0a"x); if l~words = 2 then subs~append(.array~of(l~word(1), l~word(2))); end
  read = .directory~new; bind = .directory~new; switch = .array~new
  do l over configs~asked("policy")~makeArray("0a"x)
    parse var l kind dom rest
    if kind == "read" | kind == "bind" then do; t = .set~new; do x over rest~makeArray(" "); t~put(x); end; if kind == "read" then read[dom] = t; else bind[dom] = t; end
    if kind == "switch" then do; parse var rest bool what types; no = (bool == "!"); if no then parse var rest . bool what types; switch~append(.array~of(dom, bool, what, types, no)); end
  end
  ports = .array~new
  do l over configs~asked("semanage-port")~makeArray("0a"x)
    parse var l type proto list; if proto \== "tcp" & proto \== "udp" then iterate
    do r over list~changeStr(" ", "")~makeArray(","); parse var r a "-" b; if b == "" then b = a; ports~append(.array~of(a, b, proto, type)); end
  end
  booleans = .directory~new; about = .directory~new
  do l over configs~asked("semanage-boolean")~makeArray("0a"x); parse var l n "(" now "," . ")" text; if now == "" then iterate; booleans[n~strip] = (now~strip == "on"); about[n~strip] = text~strip; end

/* the lines of a file_contexts; the last one that fits counts, and a name without signs of a pattern before all patterns */
::method specs
  expose count
  use strict arg text, exact, fuzzy
  do l over text~makeArray("0a"x)
    l = l~translate(" ", "09"x)~space(1); if l == "" | l~left(1) == "#" then iterate
    re = l~word(1); type = ""; con = l~word(2); if l~words > 2 then do; type = con; con = l~word(3); end
    count = count + 1; meta = re~verify(".^$?*+|[({", "M"); do while meta > 1; if re~subchar(meta - 1) \== "\" then leave; meta = re~verify(".^$?*+|[({", "M", meta + 1); end
    plain = re; if meta > 0 then plain = re~left(meta - 1)
    plain = plain~changeStr("\", "")
    e = .array~of(count, type, con, re, plain, .nil)
    if meta = 0 then do; if \exact~hasIndex(plain) then exact[plain] = .array~new; exact[plain]~append(e); iterate; end
    /* what stands before a ? or * may be missing: it is no fixed part */
    if pos(re~subchar(meta), "?*{") > 0 then e[5] = plain~left(plain~length - 1)
    if re~pos("|") > 0, re~pos("(") = 0 then e[5] = ""
    k = e[5]~substr(2); if k~pos("/") = 0 then k = ""; else k = k~left(k~pos("/") - 1)
    if \fuzzy~hasIndex(k) then fuzzy[k] = .array~new; fuzzy[k]~append(e)
  end

/* the label of a path by the policy; what: f d l. own: the administrator's rules (Array of (pattern, label)), which come first. "" for <<none>> */
::method labelOf
  expose exact fuzzy subs
  use strict arg path, what = "f", own = .nil
  p = path; best = ""; do s over subs; if p == s[1] | p~left(s[1]~length + 1) == s[1] || "/" then if s[1]~length > best~length then do; best = s[1]; to = s[2]; end; end
  if best \== "" then p = to || p~substr(best~length + 1)
  kind = "--"; if what == "d" then kind = "-d"; if what == "l" then kind = "-l"
  if own \== .nil then do i = own~items to 1 by -1; if .GroupRegex~new("^(" || own[i][1] || ")$", .true)~find(p) \== .nil then return own[i][2]; end
  l = exact~at(p); if l \== .nil then do i = l~items to 1 by -1; if l[i][2] == "" | l[i][2] == kind | what == "any" then return self~none(l[i][3]); end
  k = p~substr(2); if k~pos("/") = 0 then k = ""; else k = k~left(k~pos("/") - 1)
  hit = .nil
  do b over .array~of(k, "")
    l = fuzzy~at(b); if l == .nil then iterate
    do i = l~items to 1 by -1
      e = l[i]; if hit \== .nil then if e[1] < hit[1] then leave
      if e[2] \== "", e[2] \== kind, what \== "any" then iterate
      if p~left(e[5]~length) \== e[5] then iterate
      if e[6] == .nil then e[6] = .GroupRegex~new("^(" || e[4] || ")$", .true)
      if e[6]~find(p) == .nil then iterate
      hit = e; leave
    end
    if k == "" then leave
  end
  if hit == .nil then return ""
  return self~none(hit[3])
::method none; use strict arg c; if c == "<<none>>" then return ""; return c

/* may a service open a file with this type; bools: name -> state of this machine. Returns "" or what would open it */
::method mayRead
  expose read switch
  use strict arg dom, type, bools
  if \read~hasIndex(dom) then return ""
  if read[dom]~hasIndex(type) then return ""
  return self~opener(dom, "read", type, bools)
::method mayBind
  expose bind
  use strict arg dom, type, bools
  if \bind~hasIndex(dom) then return ""
  if bind[dom]~hasIndex(type) then return ""
  return self~opener(dom, "name_bind", type, bools)
::method opener private
  expose switch
  use strict arg dom, what, type, bools
  names = ""
  do s over switch
    if s[1] \== dom | s[3] \== what then iterate
    if wordPos(type, s[4]) = 0 then iterate
    if (bools~at(s[2]) == .true) \= s[5] then return ""
    if \s[5] then names = names s[2]
  end
  if names == "" then return "no"
  return names~strip

/* the type of a port: the smallest range that holds it. own: Directory "tcp/8081" -> type */
::method portType
  expose ports
  use strict arg n, proto, own
  if own~hasIndex(proto || "/" || n) then return own[proto || "/" || n]
  best = .nil; do p over ports; if p[3] \== proto | n < p[1] | n > p[2] then iterate; if best == .nil then best = p; else if p[2] - p[1] < best[2] - best[1] then best = p; end
  if best == .nil then return "port_t"
  return best[4]
::method isPortType; expose ports; use strict arg t; do p over ports; if p[4] == t then return .true; end; return .false
::method isFileType
  expose exact fuzzy read
  use strict arg t
  do s over read~allItems; if s~hasIndex(t) then return .true; end
  do d over .array~of(exact, fuzzy); do a over d~allItems; do e over a; if e[3]~pos(":" || t || ":") > 0 then return .true; end; end; end
  return .false
::method portList; expose ports; return ports

/* ------------------------------------------------------------------ the subsystem */
::class SubSelinux subclass Subsystem public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant name "selinux"
::constant about "SELinux: /etc/selinux/config, labels of files, ports and booleans"
::attribute mode         /* enforcing, permissive, disabled: what the kernel does now */
::attribute policy
::attribute ownPorts     /* "tcp/8081" -> type */
::attribute ownBooleans  /* the booleans as they are now */
::attribute permissive   /* Set of domains */
::attribute modeStep     /* the step that changed the mode: no file shows it */
::constant local "/etc/selinux/targeted/contexts/files/file_contexts.local"
::method packages
  if self~server~family \== "redhat" then raise syntax 93.900 array("selinux:" self~server~distro "has AppArmor")
  return "selinux-policy selinux-policy-targeted policycoreutils policycoreutils-python-utils libselinux-utils"
::method reads; return .array~of("/etc/selinux")
::method setUp
  self~policy = .SelinuxPolicy~for(self~server~configs); self~ownPorts = .directory~new; self~ownBooleans = self~policy~booleans~copy; self~permissive = .set~new; self~modeStep = .nil
  self~mode = self~wanted[1]
::method boot; self~mode = self~wanted[1]; self~modeStep = .nil; if \self~server~world~isDir("/etc/selinux/" || self~wanted[2]) then self~mode = "disabled"
/* Array of (mode, policy, line of the mode, line of the policy) in the file */
::method wanted
  v = .array~of("disabled", "targeted", 0, 0); l = self~server~linesOf("/etc/selinux/config"); if l == .nil then return v
  do i = 1 to l~items
    parse value l[i]~strip with k "=" x; if k~strip == "SELINUX" then do; v[1] = x~strip~lower; v[3] = i; end; if k~strip == "SELINUXTYPE" then do; v[2] = x~strip; v[4] = i; end
  end
  return v
::method commands
  c = .directory~new
  do n over .array~of("getenforce", "setenforce", "sestatus", "restorecon", "chcon", "matchpathcon", "getsebool", "setsebool", "semanage"); c[n] = .CmdSelinux; end
  c["ls"] = .SvcLs
  return c
::method domainOf class
  use strict arg unit
  select
    when unit == "httpd.service" then return "httpd_t"; when unit == "sshd.service" then return "sshd_t"; when unit == "named.service" then return "named_t"
    when unit == "mariadb.service" then return "mysqld_t"; when unit == "crond.service" then return "crond_t"; when unit == "sssd.service" then return "sssd_t"
    otherwise return ""
  end

/* ---- labels. A file has the label of the policy, until something gave it another one */
::method ownRules
  out = .array~new; l = self~server~linesOf(self~local); if l == .nil then return out
  do x over l; if x~left(1) \== "#", x~words > 1 then out~append(.array~of(x~word(1), x~word(x~words))); end
  return out
::method byPolicy
  use strict arg path
  n = self~server~world~lnode(path); what = "any"; if n \== .nil then what = n["type"]          /* as matchpathcon: of what is not there the kind is not known */
  return self~policy~labelOf(path, what, self~ownRules)
::method labelOf
  use strict arg path
  n = self~server~world~lnode(path); if n \== .nil then if n~hasIndex("label") then return n["label"]
  what = "f"; if n \== .nil then what = n["type"]
  /* what was there before the administrator wrote rules has the label of the policy */
  return self~policy~labelOf(path, what)
::method typeOf; use strict arg label; return label~makeArray(":")[3]
/* something new was made: it gets the type of its folder; told by the ledger */
::method born
  use strict arg path
  w = self~server~world; n = w~lnode(path); if n == .nil then return
  if n~hasIndex("label") | self~mode == "disabled" then return
  dir = .ShellPath~parentOf(path); up = self~labelOf(dir); if up == "" then type = "default_t"; else type = self~typeOf(up)
  select
    when type == "root_t" then type = "default_t"; when type == "user_home_dir_t" then type = "user_home_t"; when type == "tmp_t" then type = "user_tmp_t"
    when type == "home_root_t" then type = "user_home_dir_t"; otherwise nop
  end
  n["label"] = "unconfined_u:object_r:" || type || ":s0"

/* ---- what is refused */
/* a service and a file: "" or the words of the audit log */
::method denied
  use strict arg dom, path
  lab = self~labelOf(path); if lab == "" then return ""
  why = self~policy~mayRead(dom, self~typeOf(lab), self~ownBooleans); if why == "" then return ""
  return 'avc:  denied  { read } for  comm="' || self~comm(dom) || '" name="' || .ShellPath~baseOf(path) || '" scontext=system_u:system_r:' || dom || ':s0 tcontext=' || lab "tclass=file permissive=0"
::method comm; use strict arg dom; if dom == "mysqld_t" then return "mariadbd"; return dom~left(dom~length - 2)
::method cure; use strict arg path; return "The label of this place would be" self~typeOf(self~byPolicy(path)) || "; 'restorecon -v" path || "' gives it."

::method check
  s = self~server; w = s~world; out = .array~new; want = self~wanted
  /* the switch itself */
  if wordPos(want[1], "enforcing permissive disabled") = 0 then out~append(.Finding~new("selinux.bad-word", "note", "SELINUX=" || want[1] "is none of enforcing, permissive and disabled", "The line counts for nothing.", "/etc/selinux/config", want[3]))
  else if want[1] \== "enforcing" then do
    e = "After the next boot no service is confined any more."; if want[1] == "disabled" then e = e "New files get no label; whoever switches SELinux on again has to have the whole disk labelled."
    f = .Finding~new("selinux.off-at-boot", "hole", "SELINUX=" || want[1], e, "/etc/selinux/config", want[3]); if self~mode == "enforcing" then f~when = "at the next boot"; out~append(f)
  end
  if want[1] \== "disabled", \w~isDir("/etc/selinux/" || want[2]) then do
    f = .Finding~new("selinux.no-policy", "broken", "systemd[1]: Failed to load SELinux policy. Freezing. (SELINUXTYPE=" || want[2] || ", and there is no /etc/selinux/" || want[2] || ")", "The machine does not come up after the next boot.", "/etc/selinux/config", want[4]); f~when = "at the next boot"; out~append(f)
  end
  if self~mode == "permissive", want[1] == "enforcing" then do
    f = .Finding~new("selinux.permissive", "hole", "SELinux is permissive: it writes down what it would forbid and lets it pass", "No service is confined until the next boot. Then it is enforcing again, and what 'works now' stops.", "/etc/selinux/config"); if self~modeStep \== .nil then f~steps~append(self~modeStep); out~append(f)
  end
  do d over self~permissive; f = .Finding~new("selinux.domain-permissive", "hole", "the domain" d "is permissive", "This one service is not confined.", ""); out~append(f); end
  if self~mode == "disabled" then return out
  held = (self~mode == "enforcing"); later = "now"; if \held then later = "as soon as SELinux enforces again (now it is" self~mode || ")"
  do sub over s~subsystems~allItems
    u = sub~units~word(1); if u == "" then iterate; dom = self~class~domainOf(u); if dom == "" | self~permissive~hasIndex(dom) then iterate
    /* files of its configuration that came with a label from elsewhere */
    do top over sub~reads
      if \w~exists(top) then iterate
      do p over w~walk(top)
        n = w~lnode(p); if n["type"] \== "f" | \n~hasIndex("label") then iterate
        why = self~denied(dom, p); if why == "" then iterate
        f = .Finding~new("selinux.label", "broken", self~words(dom, p) why, self~cure(p), p); f~when = later; if later == "now", s~unitRunning(u) then f~when = "at the next start of" u; f~fatal = held & dom \== "crond_t"; out~append(f); f~subsystem = u
      end
    end
    /* ports */
    do x over self~portsOf(sub)
      type = self~policy~portType(x[1], "tcp", self~ownPorts); why = self~policy~mayBind(dom, type, self~ownBooleans); if why == "" then iterate
      if dom == "httpd_t" then text = "(13)Permission denied: AH00072: make_sock: could not bind to address 0.0.0.0:" || x[1] || "0a"x || "no listening sockets available, shutting down" || "0a"x || "AH00015: Unable to open logs"
      else if dom == "sshd_t" then text = "error: Bind to port" x[1] "on 0.0.0.0 failed: Permission denied."; else text = "Can't start server: Bind on TCP/IP port. Got error: 13: Permission denied"
      own = word("http_port_t ssh_port_t mysqld_port_t", wordPos(dom, "httpd_t sshd_t mysqld_t"))
      f = .Finding~new("selinux.port", "broken", text, "Port" x[1] "is a" type "for the policy, and" dom "may not use it. 'semanage port -a -t" own "-p tcp" x[1] || "' allows it.", x[2], x[3]); f~when = later; if later == "now", s~unitRunning(u) then f~when = "at the next start of" u; f~fatal = held; f~subsystem = u; out~append(f)
    end
    if dom == "httpd_t" then self~web(sub, out, later)
    if dom == "named_t" then self~zones(sub, out, later)
  end
  return out
::method words
  use strict arg dom, p
  select
    when dom == "httpd_t" then return "httpd: Could not open configuration file" p || ": Permission denied."; when dom == "sshd_t" then return p || ": Permission denied."
    when dom == "named_t" then return "open:" p || ": permission denied."; when dom == "crond_t" then return "(system_u) Unauthorized SELinux context (" || p || ")."
    otherwise return p || ": Permission denied."
  end
::method portsOf          /* Array of (port, path, line) */
  use strict arg sub
  out = .array~new
  select
    when sub~name == "apache" then do; sub~load; do f over sub~found; if f[1] \== "listen" then iterate; p = f[2]~word(1); p = p~substr(p~lastPos(":") + 1); if p~datatype("W") then out~append(.array~of(p, f[3], f[4])); end; end
    when sub~name == "ssh" then do; sub~load; do a over sub~all; if a[1] == "port", a[2]~datatype("W") then out~append(.array~of(a[2], a[3], a[4])); end; end
    when sub~name == "mysql" then do; sub~load; do x over sub~settings; if x[1] == "port", x[2]~datatype("W") then out~append(.array~of(x[2], x[3], x[4])); end; end
    otherwise nop
  end
  return out
/* the pages: a folder that the web server may not read, and what it passes on to other programs */
::method web
  use strict arg a, out, later
  s = self~server; w = s~world
  do f over a~found
    if f[1] == "documentroot" then do
      d = f[2]~strip(, '"'); if \w~isDir(d) then iterate
      bad = .nil; if self~denied("httpd_t", d) \== "" then bad = d
      if bad == .nil then do q over w~walk(d); n = w~lnode(q); if \n~hasIndex("label") then iterate; if self~denied("httpd_t", q) \== "" then do; bad = q; leave; end; end
      if bad == .nil then iterate
      cure = self~cure(bad); if self~policy~mayRead("httpd_t", self~typeOf(self~byPolicy(bad)), self~ownBooleans) \== "" then cure = "The policy knows this place for nothing of the web: 'semanage fcontext -a -t httpd_sys_content_t " || '"' || d || '(/.*)?"' || "', then 'restorecon -Rv" d || "'."
      x = .Finding~new("selinux.content", "broken", "AH00035: access to / denied (filesystem path '" || bad || "') because search permissions are missing on a component of the path." self~denied("httpd_t", bad), "The server runs and answers 403 to everybody. The rights of the files look right: 'ls -Z' shows the label" self~typeOf(self~labelOf(bad)) || "." cure, f[3], f[4])
      /* who brought the files there is the news, when it was a later step than the line */
      c = s~ledger~lastChange(bad); l = s~ledger~stepOf(f[3], f[4]); if c \== .nil then if l == .nil then do; x~path = bad; x~line = 0; end
      x~fatal = .false; x~when = later; out~append(x)
    end
    if wordPos(f[1], "proxypass proxypassmatch proxypassreverse") = 1 | f[1] == "proxypass" then do
      parse value f[2] with "://" host; if host == "" then iterate
      if self~ownBooleans~at("httpd_can_network_connect") == .true then iterate
      x = .Finding~new("selinux.proxy", "broken", "(13)Permission denied: AH00957: HTTP: attempt to connect to" host~word(1)~strip("T", "/") "failed", "The server runs and answers 503 for these pages: the boolean httpd_can_network_connect is off. 'setsebool -P httpd_can_network_connect on' allows it.", f[3], f[4]); x~fatal = .false; x~when = later; out~append(x)
    end
  end
::method zones
  use strict arg b, out, later
  b~load
  do z over b~zones
    if wordPos(z["type"], "master primary") = 0 then iterate; p = b~zonePath(z["file"]); if self~server~textOf(p) == .nil then iterate
    done = .false; do r over b~reads; if p == r | p~left(r~length + 1) == r || "/" then done = .true; end; if done then iterate
    why = self~denied("named_t", p); if why == "" then iterate
    x = .Finding~new("selinux.zone", "broken", "zone" z["name"] || "/IN: loading from master file" z["file"] "failed: permission denied." why, "The server runs and answers SERVFAIL for" z["name"] || "." self~cure(p), z["path"], z["fileLine"]); x~fatal = .false; x~when = later; out~append(x)
  end
/* does SELinux keep a unit from starting: "" or the words */
::method refuses
  use strict arg unit
  if self~mode \== "enforcing" then return ""
  do f over self~check; if f~subsystem == unit, f~kind == "broken", f~fatal then return f~text; end
  return ""

/* ------------------------------------------------------------------ its commands */
::class CmdSelinux subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "security_config"
::method run
  use strict arg exec, argv, io
  s = .LinuxServer~of(exec~world); x = s~subsystems~at("selinux"); w = exec~world; nl = "0a"x; n = argv[1]; n = .ShellPath~baseOf(n)
  if x == .nil then return self~notModelled(exec, argv, io, "command")
  a1 = ""; if argv~items > 1 then a1 = argv[2]
  select
    when n == "getenforce" then do; self~out(io, x~mode~left(1)~upper || x~mode~substr(2) || nl); return 0; end
    when n == "sestatus" then do
      if x~mode == "disabled" then do; self~out(io, "SELinux status:                 disabled" || nl); return 0; end
      self~out(io, "SELinux status:                 enabled" || nl || "SELinuxfs mount:                /sys/fs/selinux" || nl || "SELinux root directory:         /etc/selinux" || nl || "Loaded policy name:             targeted" || nl || "Current mode:                  " x~mode || nl || "Mode from config file:         " x~wanted[1] || nl || "Policy MLS status:              enabled" || nl || "Policy deny_unknown status:     allowed" || nl || "Memory protection checking:     actual (secure)" || nl || "Max kernel policy version:      33" || nl); return 0
    end
    when n == "setenforce" then do
      if argv~items \= 2 then do; self~err(io, "usage:  setenforce [ Enforcing | Permissive | 1 | 0 ]"); return 1; end
      if x~mode == "disabled" then do; self~err(io, "setenforce: SELinux is disabled"); return 1; end
      to = ""; if wordPos(a1~lower, "1 enforcing") > 0 then to = "enforcing"; if wordPos(a1~lower, "0 permissive") > 0 then to = "permissive"
      if to == "" then do; self~err(io, "usage:  setenforce [ Enforcing | Permissive | 1 | 0 ]"); return 1; end
      if w~user \== "root" then do; self~err(io, "setenforce:  security_setenforce() failed:  Permission denied"); return 1; end
      if to \== x~mode then do; x~mode = to; x~modeStep = s~ledger~current; if x~modeStep \== .nil then x~modeStep~note = "the kernel is" to "now"; end
      return 0
    end
    when n == "getsebool" then do
      if x~mode == "disabled" then do; self~err(io, "getsebool:  SELinux is disabled"); return 1; end
      list = .array~of(a1); if a1 == "-a" then list = .ShellSystem~sortNames(x~ownBooleans~allIndexes)
      do b over list; if \x~ownBooleans~hasIndex(b) then do; self~err(io, "Error getting active value for" b); return 1; end; v = "off"; if x~ownBooleans[b] then v = "on"; self~out(io, b "-->" v || nl); end
      return 0
    end
    when n == "setsebool" then do
      if w~user \== "root" then do; self~err(io, "Could not change policy booleans"); return 1; end
      k = 2; if a1 == "-P" then k = 3; if argv~items < k then return self~notModelled(exec, argv, io, "command")
      if argv[k]~pos("=") > 0 then parse value argv[k] with b "=" v; else do; if argv~items < k + 1 then return self~notModelled(exec, argv, io, "command"); b = argv[k]; v = argv[k + 1]; end
      return self~boolean(io, s, x, b, v)
    end
    when n == "matchpathcon" then do; do i = 2 to argv~items; p = argv[i]; if p~left(1) == "-" then return self~notModelled(exec, argv, io, "command"); l = x~byPolicy(w~abs(p)); if l == "" then l = "<<none>>"; self~out(io, p || "09"x || l || nl); end; return 0; end
    when n == "restorecon" then do
      deep = .false; talk = .false; names = .array~new
      do i = 2 to argv~items; if argv[i]~left(1) == "-" then do; if argv[i]~verify("-RrvFin") > 0 then return self~notModelled(exec, argv, io, "command"); if argv[i]~verify("Rr", "M") > 0 then deep = .true; if argv[i]~pos("v") > 0 then talk = .true; end; else names~append(argv[i]); end
      if x~mode == "disabled" then return 0
      st = 0; count = 0
      do p over names
        q = w~abs(p); if \w~present(q) then do; self~err(io, "restorecon: SELinux: Could not get canonical path for" p "restorecon: No such file or directory."); st = 255; iterate; end
        if w~user \== "root" then do; self~err(io, "restorecon: Could not set context for" q || ":  Operation not permitted"); st = 255; iterate; end
        list = .array~of(q); if deep then list = w~walk(q)
        do f over list
          new = x~byPolicy(f); old = x~labelOf(f); if new == "" | new == old then iterate
          node = w~lnode(f); if old \== "" then do; if x~typeOf(new) == x~typeOf(old) then iterate; parse var old u ":" .; parse var new ":" rest; new = u || ":" || rest; end
          node["label"] = new; count = count + 1; if talk then self~out(io, "Relabeled" f "from" old "to" new || nl)
        end
      end
      if count > 0, s~ledger~current \== .nil then s~ledger~current~note = count "file(s) got the label of the policy"
      return st
    end
    when n == "chcon" then do
      type = ""; deep = .false; names = .array~new; i = 2
      do while i <= argv~items; select; when argv[i] == "-t" then do; i = i + 1; type = argv[i]; end; when argv[i] == "-R" then deep = .true; when argv[i] == "-Rt" then do; deep = .true; i = i + 1; type = argv[i]; end; when argv[i]~left(1) == "-" then return self~notModelled(exec, argv, io, "command"); otherwise names~append(argv[i]); end; i = i + 1; end
      if type == "" & names~items > 1 then do; parse value names[1] with . ":" . ":" type ":" .; names~delete(1); end
      if type == "" | names~items = 0 then return self~notModelled(exec, argv, io, "command")
      st = 0
      do p over names
        q = w~abs(p); if \w~exists(q) then do; self~err(io, "chcon: cannot access '" || p || "': No such file or directory"); st = 1; iterate; end
        if \.FileRights~owns(w, q) then do; self~err(io, "chcon: failed to change context of '" || p || "': Operation not permitted"); st = 1; iterate; end
        list = .array~of(q); if deep then list = w~walk(q)
        do f over list; old = x~labelOf(f); if old == "" then old = "unconfined_u:object_r:default_t:s0"; parse var old u ":" r ":" .; w~lnode(f)["label"] = u || ":" || r || ":" || type || ":s0"; end
      end
      if s~ledger~current \== .nil then s~ledger~current~note = "the label is" type "now; the policy does not know that, and the next restorecon takes it away"
      return st
    end
    otherwise return self~semanage(exec, argv, io, s, x)
  end
::method boolean
  use strict arg io, s, x, b, v
  if \x~ownBooleans~hasIndex(b) then do; self~err(io, "ValueError: Boolean" b "is not defined"); return 1; end
  on = (wordPos(v~lower, "1 on true") > 0); if x~ownBooleans[b] \= on then do; x~ownBooleans[b] = on; if s~ledger~current \== .nil then s~ledger~current~note = "the boolean" b "is" v "now"; end
  return 0
::method semanage
  use strict arg exec, argv, io, s, x
  w = exec~world; nl = "0a"x; sub = ""; if argv~items > 1 then sub = argv[2]
  act = ""; type = ""; proto = ""; rest = .array~new; only = .false; i = 3
  do while i <= argv~items
    a = argv[i]
    select
      when wordPos(a, "-a --add") > 0 then act = "add"; when wordPos(a, "-d --delete") > 0 then act = "delete"; when wordPos(a, "-m --modify") > 0 then act = "modify"; when wordPos(a, "-l --list") > 0 then act = "list"
      when a == "-C" then only = .true; when a == "-t" | a == "--type" then do; i = i + 1; if i <= argv~items then type = argv[i]; end
      when a == "-p" | a == "--proto" then do; i = i + 1; if i <= argv~items then proto = argv[i]; end
      when a == "--on" | a == "-1" then type = "on"; when a == "--off" | a == "-0" then type = "off"
      when a~left(1) == "-" then return self~notModelled(exec, argv, io, "command")
      otherwise rest~append(a)
    end
    i = i + 1
  end
  if sub == "" then do; self~err(io, "semanage: error: the following arguments are required: subcommand"); return 2; end
  if w~user \== "root" then do; self~err(io, "ValueError: SELinux policy is not managed or store cannot be accessed."); return 1; end
  what = ""; if rest~items > 0 then what = rest[1]
  select
    when sub == "port" & act == "list" then do
      self~out(io, "SELinux Port Type              Proto    Port Number" || nl || nl); own = .directory~new
      do k over .ShellSystem~sortNames(x~ownPorts~allIndexes); parse var k pr "/" n; q = x~ownPorts[k]~left(30) pr~left(8); if \own~hasIndex(q) then own[q] = n; else own[q] = own[q] || "," n; end
      if only then do; do q over .ShellSystem~sortNames(own~allIndexes); self~out(io, q own[q] || nl); end; return 0; end
      do l over s~configs~asked("semanage-port")~makeArray(nl); if l~word(2) \== "tcp" & l~word(2) \== "udp" & l~word(2) \== "sctp" then iterate; q = l~word(1)~left(30) l~word(2)~left(8); if own~hasIndex(q) then l = q own[q] || "," l~subWord(3); self~out(io, l || nl); end
      return 0
    end
    when sub == "port" then do
      if what == "" | act == "" then return self~notModelled(exec, argv, io, "command")
      if type == "", act \== "delete" then do; self~err(io, "type option is needed for" act); return 2; end
      if proto == "" then do; self~err(io, "Protocol has to be specified"); return 2; end
      if \what~datatype("W") then return self~notModelled(exec, argv, io, "command")          /* a range */
      k = proto || "/" || what; known = (wordPos(x~policy~portType(what, proto, .directory~new), "unreserved_port_t reserved_port_t hi_reserved_port_t ephemeral_port_t port_t") = 0)
      if act == "delete" then do
        if x~ownPorts~hasIndex(k) then do; x~ownPorts~remove(k); return 0; end
        if known then self~err(io, "ValueError: Port" k "is defined in policy, cannot be deleted"); else self~err(io, "ValueError: Port" k "is not defined"); return 1
      end
      if \x~policy~isPortType(type) then do; self~err(io, "ValueError: Type" type "is invalid, must be a port type"); return 1; end
      if act == "add", known | x~ownPorts~hasIndex(k) then self~out(io, "Port" k "already defined, modifying instead" || nl)
      x~ownPorts[k] = type; if s~ledger~current \== .nil then s~ledger~current~note = "port" what "is a" type "for the policy now"; return 0
    end
    when sub == "fcontext" & act == "list" then do
      self~out(io, "SELinux fcontext                                   type               Context" || nl || nl); if \only then return self~notModelled(exec, argv, io, "command")
      do r over x~ownRules; self~out(io, r[1]~left(50) "all files"~left(18) r[2] "" || nl); end; return 0
    end
    when sub == "fcontext" then do
      if what == "" | act == "" then return self~notModelled(exec, argv, io, "command")
      if type == "", act \== "delete" then do; self~err(io, "semanage: error: SELinux Type is required"); return 2; end
      rules = x~ownRules; at = 0; do i = 1 to rules~items; if rules[i][1] == what then at = i; end
      if act == "delete" then do; if at = 0 then do; self~err(io, "ValueError: File context for" what "is not defined"); return 1; end; rules~delete(at); end
      else do
        if \x~policy~isFileType(type) then do; self~err(io, "ValueError: Type" type "is invalid, must be a file or device type"); return 1; end
        if at > 0 then do; self~out(io, "File context for" what "already defined, modifying instead" || nl); rules~delete(at); end
        rules~append(.array~of(what, "system_u:object_r:" || type || ":s0"))
      end
      t = "# This file is auto-generated by libsemanage" || nl || "# Do not edit directly." || nl || nl; do r over rules; t = t || r[1] || "    " || r[2] || nl; end
      n = w~file(x~local, t); n["owner"] = "root"; n["group"] = "root"; n["mode"] = "0644"
      if s~ledger~current \== .nil then s~ledger~current~note = "a rule only: the files keep their label until restorecon runs"
      return 0
    end
    when sub == "boolean" & act == "modify" then return self~boolean(io, s, x, what, type)
    when sub == "boolean" & act == "list" then do; self~out(io, s~configs~asked("semanage-boolean")); return 0; end
    when sub == "permissive" & act == "add" then do; x~permissive~put(what); return 0; end
    when sub == "permissive" & act == "delete" then do; x~permissive~remove(what); return 0; end
    otherwise return self~notModelled(exec, argv, io, "command")
  end

/* ls -Z shows the labels; everything else is the ls of the shell */
::class SvcLs subclass CmdLs public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  z = .false; dir = .false; names = .array~new
  do i = 2 to argv~items; if argv[i]~left(1) == "-" then do; if argv[i]~pos("Z") > 0 then z = .true; if argv[i]~pos("d") > 0 then dir = .true; end; else names~append(argv[i]); end
  s = .LinuxServer~of(exec~world); x = .nil; if s \== .nil then x = s~subsystems~at("selinux")
  if \z | x == .nil then return self~run:super(exec, argv, io)
  w = exec~world; if names~items = 0 then names~append("."); st = 0
  do p over names
    q = w~abs(p); if \w~present(q) then do; self~err(io, "ls: cannot access '" || p || "': No such file or directory"); st = 2; iterate; end
    if w~isDir(q), \dir then do c over w~children(q); self~out(io, label(x, q~strip("T", "/") || "/" || c) c || "0a"x); end
    else self~out(io, label(x, q) p || "0a"x)
  end
  return st
label: procedure; use arg x, p; if x~mode == "disabled" then return "?"; l = x~labelOf(p); if l == "" then return "?"; return l
