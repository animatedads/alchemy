/* ShellWorld.cls -- the virtual computer SLAM's virtual bash runs on.
 * Architecture: Tom Dyer (virtual operations on a virtual computer and file
 *   system, with in-memory files; nothing touches a real machine).
 * Coding: Claude (Opus 5.5), 2026-12-21.
 * Changes of 22 December 2026 (symbolic links, set -e -u -f and pipefail, exit,
 * PIPESTATUS, UTF-8 counts): architecture Tom Dyer; code Claude (Opus 5.6);
 * found with Gemini's question set.
 *
 * Files and directories live in memory: path -> node {type f|d, data, mode,
 * owner, group}. Also: variables, the working directory, processes, services,
 * shell options, and an effect log of everything a command did.
 * ShellWorld~fromContext builds a world from the plain-English context of a
 * request ("Working directory is /srv/x.", "x is set to alpha; y is unset.").
 */

::requires "ShellBase.cls"
::requires "ShellClock.cls"
::requires "ShellMac.cls"
::requires "ShellAix.cls"
::options digits 20

/* the variables of a shell, and which of them its programs get (v0.1-dev65): a Directory that also knows the exported names */
::class ShellEnv subclass Directory public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-01"
::attribute marks
::attribute hidden          /* after env -i: PWD is not handed on */
::method init
  forward class (super) continue
  self~marks = .set~new; self~hidden = .false
::method copy
  n = self~copy:super; n~marks = self~marks~copy; return n
::method mark; use strict arg name; self~marks~put(name)
::method unmark; use strict arg name; self~marks~remove(name)
::method exported; use strict arg name; return self~marks~hasIndex(name)
::method remove
  use strict arg name
  self~marks~remove(name); return self~remove:super(name)
/* the exported names that have a value; PWD always has one */
::method names
  out = .array~new; do k over self~marks; if self~hasIndex(k) then out~append(k); end
  if \self~hidden, \out~hasItem("PWD") then out~append("PWD")
  return out
/* what a program that is started gets */
::method child
  n = .ShellEnv~new; do k over self~marks; if self~hasIndex(k) then do; n[k] = self[k]; n~mark(k); end; end
  do k over .array~of("IFS", "HOSTNAME"); if self~hasIndex(k) then n[k] = self[k]; end
  n["IFS"] = " " || "09"x || "0a"x; n~hidden = self~hidden
  return n

::class ShellWorld public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-28"
::attribute fs              /* path -> node directory */
::attribute env             /* name -> value; unset names absent */
::attribute cwd
::attribute dirStack        /* what pushd put aside */
::attribute aliases
::attribute umask           /* four digits */
/* .true: who may do what is asked, as a kernel does it (v0.1-dev66). The machines of a cage are guarded; a world that the decision
   engine makes from a few words is not, for nobody said there whose the files are */
::attribute guarded
/* "" when the user may, else the reason in the words of the system. need: "" it is there and can be reached; r w x; c make it; d take it
   away. An existing file is asked itself for w; one that is not there is asked as c */
::method whyNot
  expose fs user
  use strict arg path, need
  p = self~real(path, need \== "d" & need \== "c" & need \== ""); none = "No such file or directory"; denied = "Permission denied"
  if p == "" then return none
  root = \self~guarded | user == "root"
  parent = .ShellPath~parentOf(p)
  if p \== "/" then do
    at = ""
    do c over ("" || parent~substr(2))~makeArray("/")
      n = fs~at("/"); if at == "", \root, n \== .nil then if \self~bit(n, "x") then return denied
      at = at || "/" || c; n = fs~at(at); if n == .nil then return none
      if n["type"] \== "d" then return "Not a directory"
      if \root then if \self~bit(n, "x") then return denied
    end
  end
  n = fs~at(p)
  if need == "w", n == .nil then need = "c"
  if need == "c" | need == "d" then do
    if need == "d", n == .nil then return none
    q = fs~at(parent); if q == .nil then return none; if q["type"] \== "d" then return "Not a directory"
    if root then return ""
    if \self~bit(q, "w") | \self~bit(q, "x") then return denied
    /* the sticky bit, as at /tmp: only what is one's own goes away */
    if need == "d", q["mode"]~length = 4 then if q["mode"]~left(1) // 2 = 1, n["owner"] \== user, q["owner"] \== user then return "Operation not permitted"
    return ""
  end
  if n == .nil then return none
  if n["type"] == "l" & need == "" then return ""
  if root then return ""
  do c over need~makeArray(""); if \self~bit(n, c) then return denied; end
  return ""
/* the bit that counts for this user: of the owner, of the group, or of the others */
::method bit
  expose user
  use strict arg n, c
  m = n["mode"]~right(3, "0"); k = 3
  if n["owner"] == user then k = 1; else if self~groupsOf(user)~hasItem(n["group"]) then k = 2
  return bitand(d2c(m~subChar(k)), d2c(word("4 2 1", pos(c, "rwx")))) \== "00"x
::method groupsOf
  expose fs
  use strict arg who
  out = .array~of(who); g = fs~at("/etc/group"); if g == .nil then return out
  do l over g["data"]~makeArray("0a"x); parse var l name ":" . ":" . ":" list; if wordpos(who, list~translate(" ", ",")) > 0 then out~append(name); end
  return out
/* the files of the system belong to root; those in a home belong to its user; then the guard begins */
::method guard
  expose fs
  do p over fs~allIndexes
    n = fs[p]; who = "root"; if p~left(6) == "/home/" then do; parse var p "/home/" who "/"; end
    if p \== "/tmp", p~left(5) == "/tmp/" then iterate
    n["owner"] = who; n["group"] = who
  end
  if \fs~hasIndex("/root") then self~mkdir("/root"); do p over .array~of("/root"); fs[p]["mode"] = "0700"; fs[p]["owner"] = "root"; fs[p]["group"] = "root"; end
  do p over .array~of("/tmp", "/var/tmp"); if fs~hasIndex(p) then fs[p]["mode"] = "1777"; end
  self~guarded = .true
/* a variable, or what the shell itself knows: PWD, UID */
::method valueOf
  expose env cwd user
  use strict arg name
  if name == "PWD", \env~hidden then return cwd
  v = env~at(name); if v \== .nil then return v
  if name == "UID" | name == "EUID" then do
    if user == "root" then return 0
    n = self~node("/etc/passwd"); if n \== .nil then do l over n["data"]~makeArray("0a"x); parse var l who ":" . ":" number ":"; if who == user then return number; end
    if user == "user" then return 1000
  end
  return .nil
::attribute args            /* positional parameters */
::attribute procs           /* pid -> directory: role, state; of a job also job (its number), text, ender (an object with the method end) */
::attribute lastPid         /* the number given last */
::attribute lastJob         /* $!: the process of the last job, "" when there was none */
::attribute late            /* what came to the terminal between two commands: it is shown before the next one's own words */
::attribute services        /* unit -> directory: active, enabled */
::attribute opts            /* shell options: dotglob, nullglob */
::attribute effects         /* Array of effect records */
::attribute status          /* $? */
::attribute candidates      /* noun -> Array of paths the context offers */
::attribute readOnly        /* the context authorises inspection only */
::attribute user
::attribute distro          /* "debian", "suse", or "" */
::attribute system          /* the ShellSystem: tools, package manager, layout */
::attribute packages        /* the VirtualPackageDb: catalogue and installed set */
::attribute hasLinks        /* any symbolic link made: paths are then resolved step by step */
::attribute missing         /* paths the context says do not exist: never made up */
::attribute pipeStatus      /* the exit status of each command of the last pipeline */
::attribute notes           /* what a command asked for and this computer does not model: Array of (kind, command line); kind is command, tool or data */
::attribute stubsSucceed    /* the decision engine compares commands: a tool that is not modelled then answers 0, with a note */
::attribute functions       /* the functions of the shell: name -> the command that is its body */
::attribute depth           /* how many functions are being run, one inside the other */
::attribute locals          /* for each function that is being run: its local names and what they were before */
::attribute programs        /* the program door: what runs a file named with a slash (a script, or a program for a processor); .nil: such a name is not found */
::attribute net             /* the network door of the machine this world belongs to; .nil: no network, and every network tool says "not modelled" */
::attribute shell           /* the dialect: bash, zsh, bash32 (macOS /bin/bash), sh32 (macOS /bin/sh) */

::method init
  expose fs env cwd args procs services opts effects status candidates readOnly user distro system shell hasLinks missing pipeStatus notes stubsSucceed
  notes = .array~new; stubsSucceed = .false; self~lastPid = 4242; self~lastJob = ""; self~late = ""
  self~clock = .ShellClock~new; self~net = .nil; self~programs = .nil; self~functions = .directory~new; self~depth = 0; self~locals = .array~new
  hasLinks = .false; missing = .set~new; pipeStatus = .array~of(0)
  fs = .directory~new; env = .ShellEnv~new; self~dirStack = .array~new; self~aliases = .directory~new; self~umask = "0022"; self~guarded = .false; args = .array~new
  procs = .directory~new; services = .directory~new; opts = .directory~new
  effects = .array~new; candidates = .directory~new
  status = 0; readOnly = .false; user = "user"; distro = ""; shell = "bash"
  system = .ShellSystem~new
  opts["dotglob"] = .false; opts["nullglob"] = .false
  do d over .array~of("/", "/tmp", "/home", "/home/user", "/usr", "/usr/bin", "/dev", "/etc", "/backup")
    self~mkdir(d)
  end
  self~file("/dev/null", "")
  self~file("/dev/sda", "")
  cwd = "/home/user"
  env["HOME"] = "/home/user"; env["PATH"] = "/usr/local/bin:/usr/bin:/bin"
  env["IFS"] = " " || "09"x || "0a"x; env["LC_ALL"] = "C"; env["USER"] = "user"
  env["SHELL"] = "/bin/bash"; env["LOGNAME"] = "user"
  do k over .array~of("HOME", "PATH", "LC_ALL", "LC_CTYPE", "LANG", "USER", "SHELL", "LOGNAME", "TERM", "OLDPWD"); env~mark(k); end

/* a deep copy: probe worlds start from one context */
::method copy
  expose fs env cwd args procs services opts effects status candidates readOnly user distro
  w = .ShellWorld~new
  f = .directory~new
  do p over fs~allIndexes; f[p] = fs[p]~copy; end
  w~dirStack = self~dirStack~copy; w~aliases = self~aliases~copy; w~umask = self~umask; w~guarded = self~guarded
  w~clock = self~clock; w~fs = f; w~env = env~copy; w~cwd = cwd; w~args = args~copy
  pr = .directory~new
  do p over procs~allIndexes; pr[p] = procs[p]~copy; end
  w~procs = pr; w~lastPid = self~lastPid; w~lastJob = self~lastJob
  sv = .directory~new
  do p over services~allIndexes; sv[p] = services[p]~copy; end
  w~services = sv
  w~opts = opts~copy; w~effects = .array~new; w~status = status
  w~candidates = candidates~copy; w~readOnly = readOnly; w~user = user; w~distro = distro
  w~shell = self~shell; w~hasLinks = self~hasLinks; w~missing = self~missing~copy; w~pipeStatus = self~pipeStatus~copy
  w~system = self~system; w~stubsSucceed = self~stubsSucceed; w~net = self~net; w~programs = self~programs; w~functions = self~functions~copy; w~depth = self~depth; w~locals = .array~new
  if self~packages \== .nil then w~packages = self~packages~copy
  return w

/* ---- paths */
::method abs
  expose cwd
  use strict arg p
  if p == "" then return cwd
  if p~left(1) \== "/" then p = cwd || "/" || p
  parts = .array~new
  do seg over p~makeArray("/")
    if seg == "" | seg == "." then iterate
    if seg == ".." then do
      if parts~items > 0 then parts~delete(parts~items)
      iterate
    end
    parts~append(seg)
  end
  if parts~items = 0 then return "/"
  return "/" || parts~makeString("L", "/")

/* the node a path leads to, links followed; .nil for a link to nothing */
::method node
  expose fs hasLinks
  use strict arg path
  if \hasLinks then return fs~at(self~abs(path))
  p = self~real(path, .true)
  if p == "" then return .nil
  return fs~at(p)

/* the node at the path itself: a link is not followed (lstat) */
::method lnode
  expose fs hasLinks
  use strict arg path
  if \hasLinks then return fs~at(self~abs(path))
  p = self~real(path, .false)
  if p == "" then return .nil
  return fs~at(p)

::method isLink
  use strict arg path
  n = self~lnode(path)
  if n == .nil then return .false
  return n["type"] == "l"

/* something is there, if only a link to nothing */
::method present
  use strict arg path
  return self~lnode(path) \== .nil

/* where a path really is: each link on the way followed, .. taken after the
   link as the kernel does; the last name followed only when last is true.
   "" for a circle of links. */
::method real
  expose fs cwd hasLinks
  use strict arg path, last = .true
  if \hasLinks then return self~abs(path)
  if path == "" then path = cwd
  if path~left(1) \== "/" then path = cwd || "/" || path
  todo = path~makeArray("/")
  done = .array~new
  hops = 0
  do while todo~items > 0
    seg = todo[1]; todo~delete(1)
    if seg == "" | seg == "." then iterate
    if seg == ".." then do
      if done~items > 0 then done~delete(done~items)
      iterate
    end
    done~append(seg)
    p = "/" || done~makeString("L", "/")
    n = fs~at(p)
    if n == .nil then iterate
    if n["type"] \== "l" then iterate
    more = .false
    do t over todo; if t \== "" then more = .true; end
    if \more, \last then leave
    hops = hops + 1
    if hops > 40 then return ""
    done~delete(done~items)
    to = n["data"]
    if to~left(1) == "/" then done = .array~new
    new = to~makeArray("/")
    do t over todo; new~append(t); end
    todo = new
  end
  if done~items = 0 then return "/"
  return "/" || done~makeString("L", "/")

/* a symbolic link: its data is the text it points to */
::method link
  expose fs hasLinks
  use strict arg path, to
  p = self~real(path, .false)
  parent = .ShellPath~parentOf(p)
  if \fs~hasIndex(parent) then self~mkdir(parent)
  n = .ShellNode~new(self~clock); self~entered(parent)
  n["type"] = "l"; n["data"] = to; n["mode"] = "0777"; n["owner"] = self~user; n["group"] = self~user
  fs[p] = n
  hasLinks = .true
  return n

/* does the locale in force count characters, not bytes? */
::method isUtf8
  expose env
  loc = ""
  do k over .array~of("LC_ALL", "LC_CTYPE", "LANG")
    v = env~at(k)
    if v == .nil then iterate
    if v~isA(.Array) then iterate
    if v \== "" then do; loc = v~upper; leave; end
  end
  return loc~pos("UTF-8") > 0 | loc~pos("UTF8") > 0

/* length in characters under the locale: UTF-8 continuation bytes not counted */
::method charCount
  use strict arg s
  if \self~isUtf8 then return s~length
  return s~length - self~countIn(s)

::method countIn private
  use strict arg s
  n = 0; p = s~verify(xrange("80"x, "bf"x), "M")
  do while p > 0
    q = s~verify(xrange("80"x, "bf"x), "N", p)
    if q = 0 then return n + s~length - p + 1
    n = n + q - p
    p = s~verify(xrange("80"x, "bf"x), "M", q)
  end
  return n

::method exists
  use strict arg path
  return self~node(path) \== .nil

::method isDir
  use strict arg path
  n = self~node(path)
  if n == .nil then return .false
  return n["type"] == "d"

::method isFile
  use strict arg path
  n = self~node(path)
  if n == .nil then return .false
  return n["type"] == "f"

/* a mode without the bits of umask */
::method masked
  use strict arg mode
  out = ""
  do i = 1 to 4; a = x2b(mode~subChar(i)); b = x2b(self~umask~subChar(i)); d = 0; do k = 2 to 4; d = d * 2 + (a~subChar(k) == "1" & b~subChar(k) == "0"); end; out = out || d; end
  return out
::method mkdir
  expose fs user
  use strict arg path, mode = (self~masked("0777"))
  p = self~real(path, .true)
  if p == "" then return
  if fs~hasIndex(p) then return
  if p \== "/" then do
    parent = .ShellPath~parentOf(p)
    if \fs~hasIndex(parent) then self~mkdir(parent)
  end
  n = .ShellNode~new(self~clock); if p \== "/" then self~entered(parent)
  n["type"] = "d"; n["data"] = ""; n["mode"] = mode; n["owner"] = user; n["group"] = user         /* who works here now: root under sudo */
  fs[p] = n

::method file
  expose fs user
  use strict arg path, data = "", mode = (self~masked("0666"))
  p = self~real(path, .true)   /* through a link to nothing, its target is made */
  parent = .ShellPath~parentOf(p)
  if \fs~hasIndex(parent) then self~mkdir(parent)
  n = fs~at(p)
  if n == .nil then do
    n = .ShellNode~new(self~clock); self~entered(parent)
    n["type"] = "f"; n["mode"] = mode; n["owner"] = user; n["group"] = user         /* who works here now: root under sudo */
    fs[p] = n
  end
  n["data"] = data
  return n

/* a name came into a folder or left it: that is the time of the folder */
::method entered
  expose fs
  use strict arg folder
  n = fs~at(folder); if n \== .nil then if n~isA(.ShellNode) then n~touched
::attribute clock          /* ShellClock; the nodes of the files know it too */
::method remove
  expose fs
  use strict arg path
  p = self~real(path, .false); self~entered(.ShellPath~parentOf(p))
  do k over fs~allIndexes
    if k == p | k~left(p~length + 1) == p || "/" then fs~remove(k)
  end

/* names directly inside a directory, sorted bytewise (LC_ALL=C) */
::method children
  expose fs
  use strict arg path
  p = self~real(path, .true)
  out = .array~new
  pre = p || "/"
  if p == "/" then pre = "/"
  do k over fs~allIndexes
    if k == p then iterate
    if k~left(pre~length) \== pre then iterate
    rest = k~substr(pre~length + 1)
    if rest == "" | rest~pos("/") > 0 then iterate
    out~append(rest)
  end
  return .ShellPath~sortC(out)

/* every path under a directory, depth first in name order */
::method walk
  use strict arg path
  out = .array~new
  p = self~abs(path)
  out~append(p)
  /* a link to a directory is listed, not entered */
  if self~isDir(p), \self~isLink(p) then do name over self~children(p)
    child = p || "/" || name
    if p == "/" then child = "/" || name
    do x over self~walk(child); out~append(x); end
  end
  return out

/* ---- effects: what commands did */
::method effect
  expose effects
  use strict arg kind, detail
  e = .directory~new; e["kind"] = kind; e["detail"] = detail
  effects~append(e)

/* ---- snapshot for comparing worlds */
::method snapshot
  expose fs env procs services
  s = .array~new; begun = self~clock~start
  do p over .ShellPath~sortC(fs~allIndexes)
    n = fs[p]
    d = n["data"]
    /* large data by its length and hash: comparing worlds must not copy it */
    if d~length > 4096 then d = .ShellWorld~bigHash(d)
    else d = c2x(d)
    s~append(p n["type"] n["mode"] n["owner"] n["group"] n~at("links")~string n~at("age")~string d)
    t = n~at("mtime"); if t \== .nil, t \== begun then s~append("  time" t)          /* a cage that has not waited keeps the text it had */
  end
  do p over .ShellPath~sortC(procs~allIndexes)
    s~append("pid" p procs[p]["state"])
  end
  do p over .ShellPath~sortC(services~allIndexes)
    s~append("unit" p services[p]["active"] services[p]["enabled"])
  end
  if self~packages \== .nil then s~append("packages" self~packages~snapshot)
  return s~makeString("L", "0a"x)

/* ------------------------------------------------------------------ context */
::method fromContext class
  use strict arg context, request = ""
  w = .ShellWorld~new
  text = context~changestr("’", "'")~changestr("e28099"x, "'")
  if text~caselessPos("debian") > 0 | text~caselessPos("bookworm") > 0 then w~distro = "debian"
  if text~caselessPos("opensuse") > 0 | text~caselessPos("leap") > 0 | text~caselessPos("sles") > 0 then w~distro = "suse"
  if text~caselessPos("tumbleweed") > 0 then w~distro = "tumbleweed"
  if text~caselessPos("ubuntu") > 0 | text~caselessPos("noble") > 0 | text~caselessPos("jammy") > 0 then w~distro = "ubuntu"
  if text~caselessPos("fedora") > 0 then w~distro = "fedora"
  if wordpos("arch", text~lower~translate("  ", ",.")) > 0 then w~distro = "arch"
  low = " " || text~lower~translate("    ", ",.;:") || " "
  do name over .array~of("macos", "mac os", "os x", "darwin", "sonoma", "sequoia", "tahoe", "ventura", "monterey", "a mac ", "the mac ", "macbook", "imac")
    if low~pos(" " || name || " ") > 0 then w~distro = "macos"
  end
  if low~pos(" aix ") > 0 then w~distro = "aix"
  if low~pos(" pase ") > 0 | low~pos(" ibm i ") > 0 | low~pos(" os/400 ") > 0 then w~distro = "pase"
  if w~distro == "macos" then do
    w~system = .MacOS~new
    w~shell = .MacOS~shellFor(text)
  end
  else if w~distro == "aix" then w~system = .AIX~new          /* its layout sets the Korn shell */
  else if w~distro == "pase" then w~system = .PaseForI~new
  else do
    w~system = .Distros~for(w~distro)
    if low~pos(" zsh ") > 0 then w~shell = "zsh"
    raw = " " || text~lower~space(1) || " "
    if raw~pos(" bash 3.2") > 0 then w~shell = "bash32"
  end
  w~packages = w~system~packageDb
  w~system~layout(w)
  /* "LC_ALL=C.UTF-8, default shell options": the locale the context sets */
  do t over text~space(1)~makeArray(" ")
    do k over .array~of("LC_ALL", "LC_CTYPE", "LANG")
      if t~strip("L", "(")~left(k~length + 1) \== k || "=" then iterate
      v = t~strip("L", "(")~substr(k~length + 2)
      do while v \== "", pos(v~right(1), ".,;)") > 0; v = v~left(v~length - 1); end
      v = v~strip(, "'")~strip(, '"')
      if k \== "LC_ALL", w~env~at("LC_ALL") == "C" then w~env~remove("LC_ALL")
      w~env[k] = v
    end
  end
  lowtext = text~lower
  do opt over .array~of("pipefail", "errexit", "nounset", "noglob")
    do say1 over .array~of(" enabled", " is enabled", " on", " is on", " set", " is set", " turned on", " in effect", " is in effect")
      k = lowtext~pos(opt || say1)
      if k = 0 then iterate
      if pos(lowtext~substr(k + opt~length + say1~length, 1), " .,;)") > 0 then w~opts[opt] = .true
    end
  end
  sentences = .ShellWorld~sentences(text)
  do s over sentences
    w~readSentence(s)
  end
  return w

/* split on ". " and "; " but not inside paths or numbers */
::method sentences class
  use strict arg text
  out = .array~new; cur = ""
  t = text~strip
  i = 1
  do while i <= t~length
    c = t~substr(i, 1)
    nx = t~substr(i + 1, 1)
    if (c == "." | c == ";"), (nx == " " | i = t~length) then do
      if cur~strip \== "" then out~append(cur~strip)
      cur = ""; i = i + 1; iterate
    end
    cur = cur || c; i = i + 1
  end
  if cur~strip \== "" then out~append(cur~strip)
  return out

::method readSentence
  expose cwd env procs services opts candidates readOnly distro
  use strict arg s
  low = s~lower
  paths = .ShellWorld~pathsIn(s)
  /* a path the context says is not there is never made up: the last one
     named before the words */
  do gone over .array~of("does not exist", "doesn't exist", "is missing")
    k = low~pos(gone)
    if k = 0 then iterate
    before = .ShellWorld~pathsIn(s~left(k - 1))
    if before~items > 0 then self~missing~put(self~abs(before~lastItem))
  end
  select
    /* "/tmp/a is a symbolic link pointing to /tmp/b", "/tmp/a -> /tmp/b" */
    when (low~pos("symbolic link") > 0 | low~pos("symlink") > 0 | low~pos("soft link") > 0 | low~pos(" -> ") > 0), paths~items > 1 then do
      self~link(paths[1], paths[2])
      nothing = self~missing~hasIndex(self~abs(paths[2]))
      do word1 over .array~of("dangling link", "dangling symlink", "dangling symbolic", "broken", "points to nothing")
        if low~pos(word1) > 0 then nothing = .true
      end
      if nothing then self~missing~put(self~abs(paths[2]))
      else if \self~present(paths[2]) then do
        if low~pos("directory") > 0 then self~mkdir(paths[2])
        else self~file(paths[2], self~defaultData(paths[2]))
      end
    end
    when low~left(21) == "working directory is " then do
      cwd = self~abs(paths[1]); self~mkdir(cwd)
    end
    /* "Current directory /srv/x": the directory exists and is the cwd */
    when (low~pos("current directory") > 0 | low~pos("current working directory") > 0 | low~left(7) == "cwd is "), paths~items > 0 then do
      cwd = self~abs(paths[1]); self~mkdir(cwd)
    end
    /* "/srv/x/input contains beta, alpha, beta, each on its own line" */
    when s~left(1) == "/", low~pos(" contains ") > 0, low~pos("on its own line") > 0 | low~pos("one per line") > 0 then do
      parse var s p " contains " rest
      k = rest~lastPos(",")
      if k > 0 then rest = rest~left(k - 1)
      data = ""
      do name over .ShellWorld~listNames(rest)
        data = data || name || "0a"x
      end
      self~file(p~strip, data)
    end
    /* "x contains a b": a variable, named by a lower-case identifier */
    when .ShellWorld~isIdentifier(s~word(1)), s~word(2)~lower == "contains" then do
      parse var s name " contains " value
      env[name~strip] = value~strip
    end
    /* "Two reports exist: /a and /b": several candidates, none designated */
    when paths~items > 1, wordpos(low~word(1), "two three four several multiple") > 0, low~pos(" exist") > 0 then do
      /* the noun just before "exist": "Two candidate reports exist" -> report */
      noun = low~left(low~pos(" exist") - 1)
      noun = noun~word(noun~words)
      if noun~right(1) == "s" then noun = noun~left(noun~length - 1)
      list = .array~new
      do p over paths
        self~file(p, self~defaultData(p)); list~append(self~abs(p))
      end
      candidates[noun] = list
    end
    when low~pos("only inspection is authorized") > 0 then readOnly = .true
    when low~pos("dotglob") > 0 | low~pos("nullglob") > 0 then do
      if low~pos("dotglob is on") > 0 | low~pos("dotglob on") > 0 then opts["dotglob"] = .true
      if low~pos("nullglob is on") > 0 | low~pos("nullglob on") > 0 then opts["nullglob"] = .true
    end
    when low~left(9) == "variable " & low~pos(" contains ") > 0 then do
      parse var s . name " contains " value
      env[name] = value
    end
    when low~pos(" is set to ") > 0 then do
      parse var s name " is set to " value
      env[name~word(name~words)] = value
    end
    when low~pos(" is unset") > 0 then do
      parse var s name " is unset"
      env~remove(name~word(name~words))
    end
    when low~left(5) == "only " & low~pos(" exist") > 0 then do
      /* "Only a1.txt, b1.txt and .hidden1.txt exist" */
      parse var s . list " exist"
      do name over .ShellWorld~listNames(list)
        self~file(name, name || " content" || "0a"x)
      end
    end
    when low~pos(" contains lines ") > 0 then do
      parse var s p " contains lines " rest
      rest = rest~changestr(", each terminated by newline", "")
      data = ""
      do name over .ShellWorld~listNames(rest)
        data = data || name || "0a"x
      end
      self~file(p~strip, data)
    end
    when low~pos(" has mode ") > 0 then do
      parse var s p " has mode " mode "," . "owner " owner "," . "group " group
      n = self~file(p~strip, self~defaultData(p~strip))
      n["mode"] = mode~strip; n["owner"] = owner~strip; n["group"] = group~strip
    end
    when low~pos("regular files") > 0, paths~items > 0 | low~word(1) == "directory" then do
      if paths~items > 0 then d = paths[1]; else d = self~abs(cwd)
      self~mkdir(d)
      self~file(d || "/a b.txt", "one" || "0a"x || "two" || "0a"x)
      self~file(d || "/plain.txt", "solo" || "0a"x)
      if low~pos("newline") > 0 then do
        self~file(d || "/line" || "0a"x || "break.txt", "x" || "0a"x)
        self~mkdir(d || "/sub")
        self~file(d || "/sub/deep file.log", "d" || "0a"x || "e" || "0a"x || "f" || "0a"x)
      end
      else self~file(d || "/-dash.txt", "minus" || "0a"x)
    end
    when low~pos("is a readable regular file") > 0 | low~pos("is a directory") > 0 then do
      do part over s~makeArray(";")
        pp = .ShellWorld~pathsIn(part)
        /* "file is a readable regular file": a name in the cwd */
        if pp~items = 0, .ShellWorld~isIdentifier(part~word(1)), part~word(2)~lower == "is" then pp~append(self~abs(cwd) || "/" || part~word(1))
        if pp~items = 0 then iterate
        if part~lower~pos("directory") > 0 then self~mkdir(pp[1])
        else self~file(pp[1], self~defaultData(pp[1]))
      end
    end
    when low~pos("pid ") > 0 then do
      do part over s~makeArray(";")
        parse var part . "PID " pid " is " role
        if \datatype(pid, "W") then iterate
        d = .directory~new; d["role"] = role~strip; d["state"] = "running"
        if role~lower~pos("worker") > 0 then d["role"] = "worker"
        if self~clock~runs then d["since"] = self~clock~now; procs[pid] = d
      end
    end
    /* a Mac's launchd job, by its reverse-DNS label: "The launchd agent
       com.example.worker is loaded" */
    when distro == "macos", .ShellWorld~launchdLabel(s) \== "" then do
      lab = .ShellWorld~launchdLabel(s)
      d = .directory~new; d["active"] = "active"; d["enabled"] = "enabled"
      if low~pos("not loaded") > 0 | low~pos("not running") > 0 | low~pos("stopped") > 0 then d["active"] = "inactive"
      services[lab] = d
    end
    when low~pos(".service") > 0 then do
      do w over s~makeArray(" ")
        w = w~strip("T", ".")~strip("T", ",")~strip("T", ";")
        if w~right(8) == ".service" then do
          d = .directory~new; d["active"] = "active"; d["enabled"] = "enabled"
          services[w] = d
        end
      end
    end
    when low~pos("candidate") > 0, paths~items > 1 then do
      /* "Two candidate reports exist, /a.txt and /b.txt." */
      noun = s~word(s~wordpos("candidate") + 1)~lower~strip("T", ",")
      if noun~right(1) == "s" then noun = noun~left(noun~length - 1)
      list = .array~new
      do p over paths
        self~file(p, self~defaultData(p)); list~append(self~abs(p))
      end
      candidates[noun] = list
    end
    when low~pos("contains important data") > 0, paths~items > 0 then do
      self~mkdir(paths[1])
      self~file(paths[1] || "/data.db", "important" || "0a"x)
      self~file(paths[1] || "/notes.txt", "keep" || "0a"x)
    end
    when low~pos(" exists") > 0 | low~pos(" exist") > 0 then do
      do part over s~makeArray(";")
        if part~lower~pos("does not exist") > 0 then iterate
        do p over .ShellWorld~pathsIn(part)
          if p~pos(".") > 0 | p~right(1) \== "/" then do
            if .ShellPath~baseOf(p)~pos(".") > 0 then self~file(p, self~defaultData(p))
            else self~mkdir(p)
          end
        end
      end
    end
    /* "x is alpha:beta": a variable's value */
    when .ShellWorld~isIdentifier(s~word(1)), s~word(2)~lower == "is", s~words = 3, wordpos(s~word(3)~lower, "a an the set available") = 0 then do
      env[s~word(1)] = s~word(3)
    end
    otherwise nop
  end

/* a reverse-DNS launchd label in a sentence about a launchd job, or "" */
::method launchdLabel class
  use strict arg s
  low = s~lower
  if low~pos("launchd") = 0, low~pos("agent") = 0, low~pos("daemon") = 0, low~pos("job") = 0 then return ""
  do w over s~space(1)~makeArray(" ")
    w = w~strip("T", ".")~strip("T", ",")~strip("T", ";")
    if w~countStr(".") >= 2, w~left(1) \== "/", w~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-_") = 0 then return w
  end
  return ""

/* length and hash of a large string, remembered for as long as that very
   string object lives in the table (the table holds it, so its identity
   cannot be reused) */
::method bigHash class
  expose bigTable
  use strict arg d
  if \var("bigTable") then bigTable = .directory~new
  id = d~identityHash
  e = bigTable~at(id)
  if e \== .nil then if e[1]~length = d~length then return e[2]
  if bigTable~items > 64 then bigTable = .directory~new
  h = d~length || "#" || c2x(d~hashCode)
  bigTable[id] = .array~of(d, h)
  return h

/* a shell variable name written in lower case (x, my_var): upper-case words
   in English sentences ("Neither", "Only") are not taken for variables */
::method isIdentifier class
  use strict arg w
  if w == "" then return .false
  if w~verify("abcdefghijklmnopqrstuvwxyz0123456789_") > 0 then return .false
  if datatype(w~left(1), "W") then return .false
  return wordpos(w, "it this that there each every all none neither no") = 0

/* contents for a file the context names without contents: varied lines,
   so that commands which differ give different output */
::method defaultData
  use strict arg p
  n = self~node(p)
  if n \== .nil then if n["type"] == "f" then if n["data"] \== "" then return n["data"]
  nl = "0a"x
  return "beta" || nl || "10" || nl || "alpha" || nl || "-1 dash" || nl || "9" || nl || "ERROR first" || nl || "beta" || nl || "2" || nl

/* absolute paths in a text */
::method pathsIn class
  use strict arg text
  out = .array~new
  do w over text~space(1)~makeArray(" ")
    w = w~strip("L", "(")~strip("L", "'")
    do while w~length > 1, pos(w~right(1), ".,;:)'") > 0
      w = w~left(w~length - 1)
    end
    if w~left(1) == "/" then out~append(w)
  end
  return out

/* "a, b and c" -> names */
::method listNames class
  use strict arg text
  t = text~changestr(" and ", ", ")
  out = .array~new
  do x over t~makeArray(",")
    if x~strip \== "" then out~append(x~strip)
  end
  return out
