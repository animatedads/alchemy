/* CageAccounts.cls -- the people and the processes of a virtual Linux machine: useradd, userdel, usermod, groupadd, groupdel, groupmod,
 * gpasswd, groups; sudo with its options, su; ps, pgrep, pkill.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-02.
 * Accounts after shadow-utils 4.13 and sudo 1.9.15, compared with the real programs (tests/fixtures/sh_accounts.txt); ps and pgrep after
 * procps-ng 4.0.4. An account is a line of /etc/passwd and of /etc/group, and nothing else: no password is asked, set or kept.
 */
::requires "ShellFiles.cls"
::requires "ShellCommands.cls"
::options digits 20

::class CageAccounts public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::method install class
  use strict arg world
  s = world~system~commandSet
  s["useradd"] = .CageUseradd; s["userdel"] = .CageUserdel; s["usermod"] = .CageUsermod; s["groupadd"] = .CageGroupadd; s["groupdel"] = .CageGroupdel; s["groupmod"] = .CageGroupmod; s["gpasswd"] = .CageGpasswd
  s["sudo"] = .CageSudo; s["su"] = .CageSu; s["ps"] = .CagePs; s["pgrep"] = .CagePgrep; s["pkill"] = .CagePgrep; s["kill"] = .CageKill
/* the lines of a file of accounts, each as an Array of its fields */
::method table class
  use strict arg w, path
  out = .array~new; n = w~node(path); if n == .nil then return out
  do l over n["data"]~makeArray("0a"x); if l \== "" then do; f = (l || ":$")~makeArray(":"); f~delete(f~items); out~append(f); end; end
  return out
::method keep class
  use strict arg w, path, rows
  t = .mutableBuffer~new; do r over rows; t~append(r~makeString("L", ":") || "0a"x); end
  w~node(path)["data"] = t~string
::method find class
  use strict arg rows, name
  do r over rows; if r[1] == name then return r; end
  return .nil
/* the home that /etc/passwd names, or "" */
::method homeOf class
  use strict arg w, user
  r = self~find(self~table(w, "/etc/passwd"), user); if r == .nil then return ""
  return r[6]
/* the groups of a user beside the first one */
::method listed class
  use strict arg row; if row~items < 4 then return .array~new
  return row[4]~makeArray(",")
/* may this user run sudo? Who is in the group sudo (Debian) or wheel; a machine without such a group asks nobody */
::method maySudo class
  use strict arg w, user
  if user == "root" then return .true
  rows = self~table(w, "/etc/group"); any = .false
  do r over rows; if r[1] == "sudo" | r[1] == "wheel" then do; any = .true; if self~listed(r)~hasItem(user) then return .true; end; end
  return \any

/* ------------------------------------------------------------------ the accounts */
::class AccountTool subclass FileTool
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::constant does "identity"
::attribute w
::attribute io
::attribute tool
::attribute people
::attribute groups
::method begin
  use strict arg exec, argv, io
  self~w = exec~world; self~io = io; self~tool = argv[1]; self~people = .CageAccounts~table(self~w, "/etc/passwd"); self~groups = .CageAccounts~table(self~w, "/etc/group")
::method no
  use strict arg text, code
  self~err(self~io, self~tool || ":" text); return code
::method locked          /* who is not root may look and not change */
  use strict arg file, code
  if self~w~user == "root" then return 0
  self~no("Permission denied.", 1); return self~no("cannot lock" file || "; try again later.", code)
::method usage
  use strict arg what; self~err(self~io, "Usage:" self~tool "[options]" what); return 2
::method keep
  .CageAccounts~keep(self~w, "/etc/passwd", self~people); .CageAccounts~keep(self~w, "/etc/group", self~groups)
::method badName
  use strict arg name
  return name == "" | name~left(1) == "-" | name~verify(":,/ " || "0a09"x, "M") > 0 | name == "." | name == ".."
::method person; use strict arg name; return .CageAccounts~find(self~people, name)
::method group          /* by its name or by its number */
  use strict arg name
  g = .CageAccounts~find(self~groups, name); if g == .nil, name~datatype("W") then do r over self~groups; if r[3] == name then return r; end
  return g
::method numberTaken
  use strict arg rows, n
  do r over rows; if r[3] == n then return .true; end; return .false
/* the next free number as useradd takes it: above the highest from 1000 on; for the system below the lowest, from 999 down */
::method nextNumber
  use strict arg all, system
  if system then do; n = 1000; do r over all; if r[3] < n, r[3] >= 100 then n = r[3]; end; return n - 1; end
  n = 999; do r over all; if r[3] >= 1000, r[3] <= 60000, r[3] > n then n = r[3]; end; return n + 1
::method member
  use strict arg g, name, yes
  do while g~items < 4; g~append(""); end
  list = .array~new; do x over .CageAccounts~listed(g); if x \== name, x \== "" then list~append(x); end; if yes then list~append(name); g[4] = list~makeString("L", ",")
::method groupList          /* -G a,b -> Array of the lines, or .nil when one is not there: that was said */
  use strict arg text
  out = .array~new; bad = .false
  do g over text~makeArray(","); if g == "" then iterate; r = self~group(g); if r == .nil then do; self~no("group '" || g || "' does not exist", 6); bad = .true; end; else out~append(r); end
  if bad then return .nil
  return out
::method shellOk          /* a path of its own, or nothing */
  use strict arg s; return s == "" | s~left(1) == "/" | s~left(1) == "*"
::method shellThere          /* a shell that is not there is a warning, and no more */
  use strict arg s; if s == "" then return
  b = s~substr(s~lastPos("/") + 1); if wordpos(s~left(s~length - b~length), "/bin/ /usr/bin/ /usr/sbin/ /sbin/") > 0, wordpos(b, "sh bash dash nologin false") > 0 | self~w~system~commands~hasIndex(b) then return
  if self~w~node(s) == .nil then self~no("Warning: missing or non-executable shell '" || s || "'", 0)
/* an option that the tool does not have: shadow's tools look at their words several times, and say it each time */
::method opts
  use strict arg argv, io, flags, valued, longs, real
  do i = 2 to argv~items
    a = argv[i]; if a == "--" then leave; if a~left(1) \== "-" | a~left(2) == "--" | a == "-" then iterate
    do c over a~substr(2)~makeArray("")
      if pos(c, valued) > 0 then leave
      if pos(c, flags || real) = 0 then do
        times = 3; if wordpos(argv[1], "ps pgrep pkill") > 0 then times = 1
        do times; self~err(io, argv[1] || ": invalid option -- '" || c || "'"); end
        what = "GROUP"; if wordpos(argv[1], "useradd userdel usermod") > 0 then what = "LOGIN"; if times = 1 then self~help(io, argv[1]); else self~err(io, "Usage:" argv[1] "[options]" what); return .nil
      end
    end
  end
  return self~read(argv, flags, valued, longs)

::class CageUseradd subclass AccountTool
::method run
  use strict arg exec, argv, io
  self~begin(exec, argv, io); w = self~w
  o = self~opts(argv, io, "mMUNr", "sdcugG", "--create-home=m --no-create-home=M --user-group=U --no-user-group=N --system=r --shell=s --home-dir=d --comment=c --uid=u --gid=g --groups=G", "beDfkKloRpPZ"); if o == .nil then return 2
  if o~hasIndex("s") then if \self~shellOk(o["s"]) then return self~no("invalid shell '" || o["s"] || "'", 3); else self~shellThere(o["s"])
  if o["ops"]~items \= 1 then return self~usage("LOGIN")
  name = o["ops"][1]; if self~badName(name) then return self~no("invalid user name '" || name || "': use --badname to ignore", 3)
  more = .array~new; if o~hasIndex("G") then do; more = self~groupList(o["G"]); if more == .nil then return 6; end
  own = .nil; if o~hasIndex("g") then do; own = self~group(o["g"]); if own == .nil then return self~no("group '" || o["g"] || "' does not exist", 6); end
  st = self~locked("/etc/passwd", 1); if st \= 0 then return st
  if self~person(name) \== .nil then return self~no("user '" || name || "' already exists", 9)
  if own == .nil, \o~hasIndex("N") then if self~group(name) \== .nil then return self~no("group" name "exists - if you want to add this user to that group, use -g.", 9)
  system = o~hasIndex("r")
  if o~hasIndex("u") then do
    uid = o["u"]; if uid == "" | uid~verify("0123456789") > 0 then return self~no("invalid user ID '" || uid || "'", 3)
    if self~numberTaken(self~people, uid) then return self~no("UID" uid "is not unique", 4)
  end
  else uid = self~nextNumber(self~people, system)
  if own \== .nil then gid = own[3]
  else if o~hasIndex("N") then gid = 100
  else do; gid = uid; if self~numberTaken(self~groups, gid) then gid = self~nextNumber(self~groups, system); self~groups~append(.array~of(name, "x", gid, "")); end
  home = "/home/" || name; if o~hasIndex("d") then home = o["d"]; about = ""; if o~hasIndex("c") then about = o["c"]; sh = "/bin/sh"; if o~hasIndex("s") then sh = o["s"]
  self~people~append(.array~of(name, "x", uid, gid, about, home, sh)); do g over more; self~member(g, name, .true); end
  self~keep
  if o~hasIndex("m"), \o~hasIndex("M") then do
    if w~isDir(home) then do; self~no("warning: the home directory" home "already exists.", 0); self~no("Not copying any file from skel directory into it.", 0); return 0; end
    w~mkdir(home); n = w~node(home); n["owner"] = name; n["group"] = name; if own \== .nil then n["group"] = own[1]; n["mode"] = "0700"; if w~system~name == "Ubuntu" then n["mode"] = "0750"
  end
  return 0

::class CageUserdel subclass AccountTool
::method run
  use strict arg exec, argv, io
  self~begin(exec, argv, io); w = self~w
  o = self~opts(argv, io, "rf", "", "--remove=r --force=f", "RPZ"); if o == .nil then return 2
  if o["ops"]~items \= 1 then return self~usage("LOGIN")
  name = o["ops"][1]; p = self~person(name); if p == .nil then return self~no("user '" || name || "' does not exist", 6)
  st = self~locked("/etc/passwd", 1); if st \= 0 then return st
  if \o~hasIndex("f") then do q over .CageProcesses~list(w)
    if q["user"] == name then return self~no("user" name "is currently used by process" q["pid"], 8)
  end
  self~people~removeItem(p); keepIt = .array~new
  do g over self~groups
    if g[1] == name, g[3] == p[4] then do
      used = .false; do q over self~people; if q[4] == g[3] then used = .true; end
      if \used, .CageAccounts~listed(g)~items = 0 then iterate
    end
    if .CageAccounts~listed(g)~hasItem(name) then self~member(g, name, .false); keepIt~append(g)
  end
  self~groups = keepIt; self~keep
  if o~hasIndex("r") then do
    self~no(name "mail spool (/var/mail/" || name || ") not found", 0)
    if w~isDir(p[6]) then do; do q over w~walk(p[6]); w~fs~remove(q); end; end
    else self~no(name "home directory (" || p[6] || ") not found", 0)
  end
  return 0

::class CageUsermod subclass AccountTool
::method run
  use strict arg exec, argv, io
  self~begin(exec, argv, io); w = self~w
  o = self~opts(argv, io, "amLU", "GsdculgG", "--append=a --groups=G --shell=s --home=d --comment=c --uid=u --gid=g --login=l --move-home=m --lock=L --unlock=U", "befopPRvVwWZ"); if o == .nil then return 2
  do k over .array~of("L", "U"); if o~hasIndex(k) then self~nm("usermod", "-" || k "(it locks a password, and no password is kept here)"); end
  if o~hasIndex("s") then if \self~shellOk(o["s"]) then return self~no("invalid shell '" || o["s"] || "'", 3); else self~shellThere(o["s"])
  if o~hasIndex("a"), \o~hasIndex("G") then do; self~no("-a flag is only allowed with the -G flag", 2); return self~usage("LOGIN"); end
  if o["ops"]~items \= 1 then return self~usage("LOGIN")
  name = o["ops"][1]; p = self~person(name); if p == .nil then return self~no("user '" || name || "' does not exist", 6)
  more = .nil; if o~hasIndex("G") then do; more = self~groupList(o["G"]); if more == .nil then return 6; end
  if o~hasIndex("g") then do; g = self~group(o["g"]); if g == .nil then return self~no("group '" || o["g"] || "' does not exist", 6); end
  any = .false; do k over .array~of("G", "s", "d", "c", "u", "l", "g"); if o~hasIndex(k) then any = .true; end
  if o~hasIndex("m"), \o~hasIndex("d") then do; self~no("-m flag is only allowed with the -d flag", 2); return self~usage("LOGIN"); end
  if any, o~hasIndex("u") then if o["u"] \== p[3], self~numberTaken(self~people, o["u"]) then return self~no("UID '" || o["u"] || "' already exists", 4)
  if any, o~hasIndex("l") then if self~person(o["l"]) \== .nil then return self~no("user '" || o["l"] || "' already exists", 9)
  same = .true; do k over .array~of("s 7", "d 6", "c 5", "u 3", "l 1"); parse var k k at; if o~hasIndex(k) then if o[k] \== p[at] then same = .false; end
  if o~hasIndex("G") then same = .false; if o~hasIndex("g") then if g[3] \== p[4] then same = .false
  if same then do; self~no("no changes", 0); return 0; end
  st = self~locked("/etc/passwd", 1); if st \= 0 then return st
  if o~hasIndex("u") then do          /* the files in the home go with the person; the others keep the old number */
    do f over w~fs~allIndexes; if w~fs[f]["owner"] == name, \(f || "/")~abbrev(p[6] || "/") then w~fs[f]["owner"] = p[3]; end
    p[3] = o["u"]
  end
  if more \== .nil then do g2 over self~groups
    has = .CageAccounts~listed(g2)~hasItem(name); want = more~hasItem(g2)
    if want, \has then self~member(g2, name, .true); if has, \want, \o~hasIndex("a") then self~member(g2, name, .false)
  end
  if o~hasIndex("g") then p[4] = g[3]; if o~hasIndex("s") then p[7] = o["s"]; if o~hasIndex("c") then p[5] = o["c"]
  old = p[6]; if o~hasIndex("d") then p[6] = o["d"]
  if o~hasIndex("l") then do
    p[1] = o["l"]; do g2 over self~groups; if .CageAccounts~listed(g2)~hasItem(name) then do; self~member(g2, name, .false); self~member(g2, o["l"], .true); end; end
    do f over w~fs~allItems; if f["owner"] == name then f["owner"] = o["l"]; end
  end
  self~keep
  if o~hasIndex("m"), old \== p[6], w~isDir(old) then do
    if w~present(p[6]) then return self~no("directory" p[6] "exists", 12)
    do q over w~walk(old); w~fs[p[6] || q~substr(old~length + 1)] = w~fs[q]; w~fs~remove(q); end
  end
  return 0

::class CageGroupadd subclass AccountTool
::method run
  use strict arg exec, argv, io
  self~begin(exec, argv, io)
  o = self~opts(argv, io, "fr", "g", "--force=f --system=r --gid=g", "KopPRU"); if o == .nil then return 2
  if o["ops"]~items \= 1 then return self~usage("GROUP")
  name = o["ops"][1]
  if .CageAccounts~find(self~groups, name) \== .nil then do; if o~hasIndex("f") then return 0; return self~no("group '" || name || "' already exists", 9); end
  if self~badName(name) then return self~no("'" || name || "' is not a valid group name", 3)
  if o~hasIndex("g") then do
    n = o["g"]; if n == "" | n~verify("0123456789") > 0 then return self~no("invalid group ID '" || n || "'", 3)
    if self~numberTaken(self~groups, n) then return self~no("GID '" || n || "' already exists", 4)
  end
  st = self~locked("/etc/group", 10); if st \= 0 then return st
  if \o~hasIndex("g") then n = self~nextNumber(self~groups, o~hasIndex("r"))
  self~groups~append(.array~of(name, "x", n, "")); self~keep; return 0

::class CageGroupdel subclass AccountTool
::method run
  use strict arg exec, argv, io
  self~begin(exec, argv, io)
  o = self~opts(argv, io, "f", "", "--force=f", "PR"); if o == .nil then return 2
  if o["ops"]~items \= 1 then return self~usage("GROUP")
  name = o["ops"][1]; g = .CageAccounts~find(self~groups, name); if g == .nil then return self~no("group '" || name || "' does not exist", 6)
  do p over self~people; if p[4] == g[3], \o~hasIndex("f") then return self~no("cannot remove the primary group of user '" || p[1] || "'", 8); end
  st = self~locked("/etc/group", 10); if st \= 0 then return st
  self~groups~removeItem(g); self~keep; return 0

::class CageGroupmod subclass AccountTool
::method run
  use strict arg exec, argv, io
  self~begin(exec, argv, io)
  o = self~opts(argv, io, "", "n", "--new-name=n", "agopPRU"); if o == .nil then return 2
  if o["ops"]~items \= 1 then return self~usage("GROUP")
  name = o["ops"][1]; g = .CageAccounts~find(self~groups, name); if g == .nil then return self~no("group '" || name || "' does not exist", 6)
  if \o~hasIndex("n") then return 0
  if o["n"] \== name then do; if .CageAccounts~find(self~groups, o["n"]) \== .nil then return self~no("group '" || o["n"] || "' already exists", 9); if self~badName(o["n"]) then return self~no("invalid group name '" || o["n"] || "'", 3); end
  st = self~locked("/etc/group", 10); if st \= 0 then return st
  do f over self~w~fs~allItems; if f["group"] == name then f["group"] = o["n"]; end
  if o["n"] \== name then do; self~groups~removeItem(g); self~groups~append(g); end; g[1] = o["n"]; self~keep; return 0

::class CageGpasswd subclass AccountTool
::method run
  use strict arg exec, argv, io
  self~begin(exec, argv, io)
  o = self~opts(argv, io, "", "ad", "--add=a --delete=d", "AMQrR"); if o == .nil then return 2
  if o["ops"]~items \= 1 then return self~usage("GROUP")
  if \o~hasIndex("a"), \o~hasIndex("d") then self~nm("gpasswd", "for a password (none of its options given)")
  name = o["ops"][1]; yes = o~hasIndex("a"); if yes then who = o["a"]; else who = o["d"]
  if yes, self~person(who) == .nil then return self~no("user '" || who || "' does not exist", 3)
  g = .CageAccounts~find(self~groups, name); if g == .nil then return self~no("group '" || name || "' does not exist in /etc/group", 3)
  if self~w~user \== "root" then return self~no("Permission denied.", 1)
  if \yes, \.CageAccounts~listed(g)~hasItem(who) then do; self~say(io, "Removing user" who "from group" name); return self~no("user '" || who || "' is not a member of '" || name || "'", 3); end
  if yes then self~say(io, "Adding user" who "to group" name); else self~say(io, "Removing user" who "from group" name)
  self~member(g, who, yes); self~keep; return 0

/* ------------------------------------------------------------------ sudo and su: another user, for a command or until exit */
::class CageSudo subclass AccountTool
::method run
  use strict arg exec, argv, io
  self~begin(exec, argv, io); w = self~w; who = "root"; how = ""; i = 2; keepEnv = .false; sets = .array~new
  do while i <= argv~items
    a = argv[i]
    select
      when a == "--" then do; i = i + 1; leave; end
      when a == "-u" | a == "--user" then do; who = argv~at(i + 1); if who == .nil then self~nm("sudo", a "without a name"); i = i + 2; iterate; end
      when a~abbrev("--user=") then who = a~substr(8)
      when a~abbrev("-u") then who = a~substr(3)
      when a == "-i" | a == "--login" then how = "login"
      when a == "-s" | a == "--shell" then how = "shell"
      when a == "-H" | a == "-n" | a == "--non-interactive" | a == "--set-home" then nop          /* the home is always that of the target, and nothing is asked */
      when a == "-k" | a == "-K" then if i = argv~items then return 0
      when a == "-E" then keepEnv = .true
      when a~left(1) == "-" then self~nm("sudo", a)
      when a~pos("=") > 1, a~left(a~pos("=") - 1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_") = 0 then sets~append(a)
      otherwise leave
    end
    i = i + 1
  end
  if who~left(1) == "#" then self~nm("sudo", "-u with a number")
  if self~person(who) == .nil then do; self~err(io, "sudo: unknown user" who); self~err(io, "sudo: error initializing audit plugin sudoers_audit"); return 1; end
  if \.CageAccounts~maySudo(w, w~user) then do; self~err(io, w~user "is not in the sudoers file."); return 1; end
  rest = .array~new; do i = i to argv~items; rest~append(argv[i]); end
  if how \== "" then do
    if rest~items > 0 | sets~items > 0 then self~nm("sudo", "a shell with a command (sudo bash -c '...' does it)")
    return .CageSu~session(exec, who, how == "login", self)
  end
  if rest~items = 0 then return self~usageOfSudo
  w~effect("privilege", "sudo")
  /* sudo su, sudo bash: a shell to work in */
  if who == "root", rest~items = 1, rest[1] == "bash", exec~atPrompt then return .CageSu~session(exec, who, .false, self)
  before = w~env; if sets~items > 0 | keepEnv then self~nm("sudo", "with variables (-E, NAME=value)")
  return .ShellCommands~asRoot(exec, rest, io, who)
::method usageOfSudo
  self~err(self~io, "usage: sudo -h | -K | -k | -V"); return 1

/* su [-] [NAME] [-c COMMAND]: for root. From another user it asks for the password of the other one, and no password is kept here */
::class CageSu subclass AccountTool
::method run
  use strict arg exec, argv, io
  self~begin(exec, argv, io); w = self~w; login = .false; who = ""; cmd = .nil; i = 2
  do while i <= argv~items
    a = argv[i]
    select
      when a == "-" | a == "-l" | a == "--login" then login = .true
      when a == "-c" then do; i = i + 1; cmd = argv~at(i); if cmd == .nil then self~nm("su", "-c without a command"); end
      when a~left(1) == "-" then self~nm("su", a)
      when who == "" then who = a
      otherwise self~nm("su", "more than one name")
    end
    i = i + 1
  end
  if who == "" then who = "root"
  if self~person(who) == .nil then do; self~err(io, "su: user" who "does not exist or the user entry does not contain all the required fields"); return 1; end
  if w~user \== "root" then raise syntax 93.900 array("virtual shell: su: the password that su asks for is not modelled (sudo -i, or sudo su -" who || ", does not ask)")
  if cmd == .nil then return self~class~session(exec, who, login, self)
  cwd = w~cwd; if login then w~cwd = self~person(who)[6]
  st = .ShellCommands~asRoot(exec, .array~of("bash", "-c", cmd), io, who); w~cwd = cwd; return st
/* a shell of the other user, until exit. The session of lines takes it over, as it does after ssh */
::method session class
  use strict arg exec, who, login, tool
  w = exec~world; m = .nil; if w~net \== .nil then if w~net~hasMethod("MACHINE") then m = w~net~machine
  if m == .nil | \exec~atPrompt then tool~nm(tool~tool, "a shell to work in, started from a script,")
  m~login = .array~of(m, who); m~loginHow = "exit" w~cwd; if login then m~loginHow = "logout"
  return 0

/* ------------------------------------------------------------------ the processes */
/* What runs on a virtual machine, as far as the machine knows it: the first process, the units that run, the jobs that stay (a server
   started with &), and the shell itself. A real Debian has some eighty more, most of them parts of the kernel. */
::class CageProcesses public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::method list class
  use strict arg w
  out = .array~new; out~append(self~one(1, 0, "root", "?", "Ss", "systemd", "/sbin/init"))
  do u over w~services~allIndexes~sort
    s = w~services[u]; if s["active"] \== "active" | u~right(6) == ".timer" then iterate; if s~at("sub") == "exited" then iterate
    if \s~hasIndex("pid") then do; top = 600; do x over w~services~allItems; if x~hasIndex("pid") then top = max(top, x["pid"] + 20); if x~hasIndex("lastpid") then top = max(top, x["lastpid"] + 20); end; s["pid"] = top; end
    n = s["pid"]; before = out~items
    select
      when u == "nginx.service" then do
        out~append(self~one(n, 1, "root", "?", "Ss", "nginx", "nginx: master process /usr/sbin/nginx -g daemon on; master_process on;"))
        out~append(self~one(n + 1, n, "www-data", "?", "S", "nginx", "nginx: worker process"))
      end
      when u == "ssh.service" | u == "sshd.service" then out~append(self~one(n, 1, "root", "?", "Ss", "sshd", "sshd: /usr/sbin/sshd -D [listener] 0 of 10-100 startups"))
      when s~hasIndex("command") then out~append(self~one(n, 1, s["user"], "?", "Ss", s["comm"], s["command"]))
      otherwise do; name = u~left(u~lastPos(".") - 1); out~append(self~one(n, 1, "root", "?", "Ss", name~left(min(15, name~length)), name)); end
    end
    if s~hasIndex("since") then do k = before + 1 to out~items; out[k]["since"] = s["since"]; end
  end
  out~append(self~one(4242, 1, w~user, "pts/0", "Ss", "bash", "-bash"))
  do p over w~procs~allIndexes~sortWith(.NumericComparator~new)
    q = w~procs[p]; if q~at("state")~string~left(7) \== "running" | \q~hasIndex("text") then iterate
    t = q["text"]; k = t~verify("<>", "M"); if k > 0 then do; if k > 1, pos(t~subChar(k - 1), "12&") > 0 then k = k - 1; t = t~left(k - 1); end; t = t~strip; who = q~at("user"); if who == .nil then who = w~user
    if t~word(1) == "sudo" then do; who = "root"; t = t~subword(2); end
    c = t~word(1); c = c~substr(c~lastPos("/") + 1); out~append(self~one(p, 4242, who, "pts/0", "S", c~left(min(15, c~length)), t)); if q~hasIndex("since") then out~lastItem["since"] = q["since"]
  end
  return out
::method one class
  use strict arg pid, ppid, user, tty, stat, comm, args
  d = .directory~new; d["pid"] = pid; d["ppid"] = ppid; d["user"] = user; d["tty"] = tty; d["stat"] = stat; d["comm"] = comm; d["args"] = args; return d
::method uid class
  use strict arg w, user
  r = .CageAccounts~find(.CageAccounts~table(w, "/etc/passwd"), user); if r == .nil then return ""
  return r[3]

::class CagePs subclass AccountTool
::method began private          /* when it started: an hour of today, or a day */
  use strict arg p
  w = self~w; if \w~clock~runs then return "12:00"; t = p~at("since"); if t == .nil then t = w~clock~boot; if w~clock~now - t < 86400 then return .ShellTime~format("%H:%M", t); return .ShellTime~format("%b%d", t)
::method run
  use strict arg exec, argv, io
  self~begin(exec, argv, io); w = self~w; form = ""; every = .false; cols = .array~new; byPid = .nil; byUser = .nil; byComm = .nil; bare = .false; heads = .true; bsdA = .false; bsdX = .false; i = 2
  do while i <= argv~items
    a = argv[i]; i = i + 1; dash = a~left(1) == "-"; list = a; if dash then list = a~substr(2)
    if a == "--no-headers" | a == "--no-heading" then do; heads = .false; iterate; end
    if a~left(2) == "--" then self~nm("ps", a)
    if \dash, a~verify("0123456789,") = 0 then do; byPid = self~both(byPid, a); iterate; end
    do while list \== ""
      c = list~left(1); list = list~substr(2)
      if dash, pos(c, "opuUC") > 0 | (\dash & pos(c, "opU") > 0) then do
        v = list; list = ""; if v == "" then do; v = argv~at(i); i = i + 1; if v == .nil then do; self~err(io, "error: list of process IDs must follow -p"); return 1; end; end
        select
          when c == "o" then do x over v~changeStr(",", " ")~makeArray(" "); if x \== "" then cols~append(x); end
          when c == "p" then byPid = self~both(byPid, v)
          when c == "C" then byComm = v
          otherwise byUser = self~both(byUser, v)
        end
        iterate
      end
      if dash then select
        when c == "e" | c == "A" then every = .true
        when c == "f" then form = "full"
        when c == "w" then nop
        otherwise self~nm("ps", "-" || c)
      end
      else select
        when c == "a" then bsdA = .true; when c == "x" then bsdX = .true; when c == "u" then form = "user"; when c == "w" then nop
        when c == "f" then self~nm("ps", "f (the tree)")
        otherwise self~nm("ps", c)
      end
    end
  end
  me = .CageProcesses~one(w~lastPid + 1, 4242, w~user, "pts/0", "R+", "ps", argv~makeString("L", " ")); if w~clock~runs then me["since"] = w~clock~now; w~lastPid = w~lastPid + 1
  rows = .array~new
  do p over .CageProcesses~list(w)~~append(me)
    select
      when byPid \== .nil | byUser \== .nil | byComm \== .nil then do
        ok = .false; if byPid \== .nil then if wordpos(p["pid"], byPid) > 0 then ok = .true; if byUser \== .nil then if wordpos(p["user"], byUser) > 0 | wordpos(.CageProcesses~uid(w, p["user"]), byUser) > 0 then ok = .true
        if byComm \== .nil then if p["comm"] == byComm then ok = .true
      end
      when every | (bsdA & bsdX) then ok = .true
      when bsdA then ok = p["tty"] \== "?" & p["pid"] \= 4242
      when bsdX then ok = p["user"] == w~user
      otherwise ok = p["tty"] \== "?" & p["user"] == w~user
    end
    if ok then rows~append(p)
  end
  if byUser \== .nil then do u over byUser~makeArray(" "); if \u~datatype("W"), self~person(u) == .nil, u \== "www-data" then do; self~err(io, "error: user name does not exist"); return 1; end; end
  if cols~items > 0 then return self~columns(rows, cols, heads)
  select
    when form == "full" then do
      if heads then self~say(io, "UID          PID    PPID  C STIME TTY          TIME CMD")
      do p over rows; self~say(io, p["user"]~left(max(8, p["user"]~length)) p["pid"]~right(7) p["ppid"]~right(7) " 0" self~began(p) p["tty"]~left(8) "00:00:00" p["args"]); end
    end
    when form == "user" then do
      if heads then self~say(io, "USER         PID %CPU %MEM    VSZ   RSS TTY      STAT START   TIME COMMAND")
      do p over rows; self~say(io, p["user"]~left(max(8, p["user"]~length)) p["pid"]~right(7) " 0.0  0.0      0     0" p["tty"]~left(8) p["stat"]~left(4) self~began(p) "  0:00" p["args"]); end
    end
    when bsdA | bsdX then do
      if heads then self~say(io, "    PID TTY      STAT   TIME COMMAND")
      do p over rows; self~say(io, p["pid"]~right(7) p["tty"]~left(8) p["stat"]~left(4) "  0:00" p["args"]); end
    end
    otherwise do
      if heads then self~say(io, "    PID TTY          TIME CMD")
      do p over rows; self~say(io, p["pid"]~right(7) p["tty"]~left(8) "00:00:00" p["comm"]); end
    end
  end
  if rows~items = 0 then return 1
  return 0
::method both private; use strict arg old, more; if old == .nil then old = ""; return (old more~translate(" ", ","))~space
::method columns private
  use strict arg rows, cols, heads
  specs = .array~new; known = .directory~new
  known["pid"] = "pid PID 7 r"; known["ppid"] = "ppid PPID 7 r"; known["user"] = "user USER 8 l"; known["comm"] = "comm COMMAND 15 l"; known["ucmd"] = "comm CMD 15 l"; known["args"] = "args COMMAND 27 l"; known["cmd"] = "args CMD 27 l"; known["command"] = "args COMMAND 27 l"
  known["stat"] = "stat STAT 4 l"; known["tty"] = "tty TT 8 l"; known["tt"] = "tty TT 8 l"; known["euser"] = "user EUSER 8 l"; known["uid"] = "uid UID 5 r"
  empty = .true
  do c over cols
    parse var c name "=" title; own = c~pos("=") > 0; if \known~hasIndex(name) then self~nm("ps", "-o" name)
    parse value known[name] with key head wide side; if own then head = title; if head \== "" then empty = .false; specs~append(.array~of(key, head, max(wide, head~length), side))
  end
  if heads, \empty then do; t = ""; do k = 1 to specs~items; t = t self~cell(specs[k][2], specs[k], k = specs~items); end; self~say(self~io, t~substr(2)); end
  do p over rows
    t = ""; p["uid"] = .CageProcesses~uid(self~w, p["user"])
    do k = 1 to specs~items; t = t self~cell(p[specs[k][1]], specs[k], k = specs~items); end; self~say(self~io, t~substr(2))
  end
  if rows~items = 0 then return 1
  return 0
::method cell private
  use strict arg v, spec, last
  if spec[4] == "r" then return v~right(max(spec[3], v~length))
  if last then return v
  return v~left(max(spec[3], v~length))

/* pgrep and pkill: by the name of the program, or with -f by the whole line */
::class CagePgrep subclass AccountTool
::method run
  use strict arg exec, argv, io
  self~begin(exec, argv, io); w = self~w; tool = argv[1]; kill = tool == "pkill"; sig = "TERM"; words = argv~copy
  if kill then do i = 2 to words~items
    a = words[i]; if a == "--signal", i < words~items then do; sig = words[i + 1]; words~delete(i); words~delete(i); leave; end
    if a~left(1) == "-", a~length > 2 | a~substr(2)~datatype("W"), .CmdKill~signalName(a~substr(2)) \== "" then do; sig = a~substr(2); words~delete(i); leave; end
  end
  flags = "flaxcnoiv"; if kill then flags = "fxnoiev"
  o = self~opts(words, io, flags, "uU", "--full=f --list-name=l --list-full=a --exact=x --count=c --newest=n --oldest=o --ignore-case=i --euid=u --uid=U --echo=e", "dgGPstFLrAO"); if o == .nil then return 2
  if o~hasIndex("v") then self~nm(tool, "-v")
  if o["ops"]~items > 1 then do; self~err(io, tool || ": only one pattern can be provided"); self~help(io, tool); return 2; end
  if o["ops"]~items = 0, \o~hasIndex("u"), \o~hasIndex("U") then do; self~err(io, tool || ": no matching criteria specified"); self~help(io, tool); return 2; end
  pat = ""; if o["ops"]~items = 1 then pat = o["ops"][1]; if o~hasIndex("x") then pat = "^(" || pat || ")$"; rex = .ShellRex~for(pat, .true, o~hasIndex("i"))
  hits = .array~new; who = ""; if o~hasIndex("u") then who = o["u"]; if o~hasIndex("U") then who = o["U"]; who = who~translate(" ", ",")
  do x over who~makeArray(" "); if x \== "", \x~datatype("W"), self~person(x) == .nil, x \== "www-data" then do; self~err(io, tool || ": invalid user name:" x); return 2; end; end
  do p over .CageProcesses~list(w)
    if who \== "" then if wordpos(p["user"], who) = 0, wordpos(.CageProcesses~uid(w, p["user"]), who) = 0 then iterate
    text = p["comm"]; if o~hasIndex("f") then text = p["args"]; if pat \== "" then if rex~find(text) == .nil then iterate
    hits~append(p)
  end
  if hits~items > 1 then do; if o~hasIndex("n") then hits = .array~of(hits[hits~items]); if o~hasIndex("o") then hits = .array~of(hits[1]); end
  if \kill then do
    if o~hasIndex("c") then self~say(io, hits~items)
    else do p over hits; t = p["pid"]; if o~hasIndex("a") then t = t p["args"]; else if o~hasIndex("l") then t = t p["comm"]; self~say(io, t); end
    return hits~items = 0
  end
  done = 0; st = 1
  do p over hits
    why = .CageSignals~send(exec, io, p, sig); if why \== "" then do; self~err(io, "pkill: killing pid" p["pid"] "failed:" why); iterate; end
    if o~hasIndex("e") then self~say(io, p["comm"] "killed (pid" p["pid"] || ")"); st = 0
  end
  return st

/* kill, for the processes that are no jobs as well */
::class CageKill subclass CmdKill
::method run
  use strict arg exec, argv, io
  w = exec~world; sig = "TERM"; flags = .array~of("kill"); i = 2; st = 0; any = .false
  do while i <= argv~items
    a = argv[i]; if \any, a == "-s" | a == "-n" then do; sig = argv~at(i + 1); flags~append(a); if sig \== .nil then flags~append(sig); i = i + 2; iterate; end
    if \any, a~left(1) == "-", a \== "--" then do; sig = a~substr(2); flags~append(a); i = i + 1; iterate; end
    i = i + 1; if a == "--" then iterate
    any = .true; p = .nil; if a~datatype("W") then do q over .CageProcesses~list(w); if q["pid"] = a then p = q; end
    if p == .nil | w~procs~hasIndex(a) then do
      if p \== .nil then if w~user \== "root", p["user"] \== w~user then do; self~err(io, "bash: kill: (" || a || ") - Operation not permitted"); st = 1; iterate; end
      st = max(st, self~run:super(exec, flags~copy~~append(a), io)); iterate
    end
    if .CmdKill~signalName(sig) == "" then return self~run:super(exec, flags~copy~~append(a), io)
    if p["comm"] == "bash" then do; if .CmdKill~signalName(sig) == "TERM" | .CmdKill~signalName(sig) == "0" then iterate; raise syntax 93.900 array("virtual shell: the signal" sig "to the shell itself is not modelled"); end
    why = .CageSignals~send(exec, io, p, sig); if why \== "" then do; self~err(io, "bash: kill: (" || a || ") -" why); st = 1; end
  end
  if \any then return self~run:super(exec, flags, io)
  return st

/* a signal to a process of the list -> "" or the reason why not */
::class CageSignals public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::method send class
  use strict arg exec, io, p, sig
  w = exec~world; sig = .CmdKill~signalName(sig)
  if w~user \== "root", p["user"] \== w~user then return "Operation not permitted"
  if sig == "0" then return ""
  if w~procs~hasIndex(p["pid"]) then do; .CmdKill~new~run(exec, .array~of("kill", "-" || sig, p["pid"]), io); return ""; end
  if p["comm"] == "nginx" then do
    u = w~services["nginx.service"]; if u["active"] \== "active" then return ""          /* the worker ended with its master */
    if p["ppid"] \= 1 then return ""                                                       /* the master starts a new worker */
    if wordpos(sig, "TERM INT QUIT") > 0 then do; u["active"] = "inactive"; u~remove("pid"); w~net~unitChanged(exec, io, "nginx.service", "stop"); return ""; end
    if sig == "HUP" then do; w~net~unitChanged(exec, io, "nginx.service", "reload"); return ""; end
  end
  do name over w~services~allIndexes          /* the server of a unit */
    u = w~services[name]; if u~hasIndex("ender"), u~at("pid") == p["pid"] then do
      if wordpos(sig, "TERM INT KILL") = 0 then leave
      u["keeper"]~killed(w, name, sig); return ""
    end
  end
  raise syntax 93.900 array("virtual shell: what the process" p["pid"] "(" || p["comm"] || ") does on the signal" sig "is not modelled")
