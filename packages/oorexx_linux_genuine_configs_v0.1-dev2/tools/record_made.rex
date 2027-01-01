/* record_made.rex -- take out of a real root folder what the install scripts of the genuine packages made there, and ask the
 * genuine programs in it (list: configs/made.txt).
 * Architecture: Tom Dyer ("the config files must be genuine / create a script to obtain them"). Coding: Claude (Opus 5.6), 1 January 2027.
 *
 *   rexx tools/record_made.rex ROOT DISTRO
 *
 * ROOT is made by the package manager of the distribution, which checks the signature of each package, for example
 *   dnf --installroot=ROOT --releasever=9 install rocky-release httpd bind ...            (gpgcheck on, the keys of sources.txt)
 * THE INSTALL SCRIPTS RUN THERE. Do that in a throw-away container, as root, never on a machine that matters.
 * Writes configs/made/DISTRO/... , configs/asked/DISTRO/... and configs/made.lock. Kit: chroot, stat, sha256sum; for "policy"
 * setools-console in ROOT; oorexx_logging in REXX_PATH.
 */
parse arg root distro .
if distro == "" then do; say "usage: rexx tools/record_made.rex ROOT DISTRO"; exit 2; end
root = root~strip("T", "/"); if root == "" then root = "/"
exit .MadeRecorder~new(root, distro, filespec("location", .context~package~name) || "../configs")~run

::requires "rxunixsys" LIBRARY
::requires "LoggingCore.cls"

::class RecordScreen
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute enabled get
::attribute scope get
::constant name "screen"
::method init; expose enabled scope; enabled = .true; scope = "INTERNAL"
::method accept; use strict arg event; say event~occurredAt~substr(10, 8) event~levelName~left(5) event~payload; return .true

::class MadeRecorder
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose root distro home logger lock
  use strict arg root, distro, home
  lock = .array~new; service = .LogService~new("linux-configs"); screen = .RecordScreen~new; service~addTarget(screen)
  service~addRule(.LogRule~new("record-progress", "linux-configs", self~class~id, "RECORD", "INTERNAL", "INTERNAL", .Log~INFO, .nil, .array~of(screen~name)))
  logger = service~loggerFor(self, "RECORD")
::method log; expose logger; use strict arg text, bad = .false; level = .Log~INFO; if bad then level = .Log~ERROR; ignore = logger~log(level, text)
::method sh
  use strict arg command
  out = .array~new; err = .array~new; address system command with output using (out) error using (err)
  if rc = 0 then return out
  do e over err; self~log("   " e, .true); end
  return .nil
::method q class; use strict arg s; return "'" || s~changeStr("'", "'\''") || "'"
::method inside          /* a command in the root folder, with nothing of this machine's environment */
  expose root
  use strict arg command
  return self~sh("chroot" self~class~q(root) "/usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin LANG=C.UTF-8" command)
::method write
  use strict arg path, lines
  ignore = self~sh("mkdir -p" self~class~q(filespec("location", path))); s = .stream~new(path); s~open("write replace"); do l over lines; s~charOut(l || "0a"x); end; s~close

::method run
  expose root distro home lock
  s = .stream~new(home || "/made.txt"); todo = s~makeArray; s~close; bad = 0
  do l over todo
    if l~strip == "" | l~left(1) == "#" then iterate
    parse var l kind d rest; if d \== distro then iterate
    select
      when kind == "made" then do p over rest~space(1)~makeArray(" "); if \self~made(p) then bad = bad + 1; end
      when kind == "ask" then do
        parse var rest name command; r = self~inside(command); if r == .nil then do; bad = bad + 1; iterate; end
        f = "asked/" || distro || "/" || name || ".txt"; self~write(home || "/" || f, r); lock~append("asked" distro name self~sha(home || "/" || f) command); self~log("asked:" command "," r~items "lines")
      end
      when kind == "policy" then do; r = .array~new; do dom over rest~space(1)~makeArray(" "); self~policy(dom, r); end
        f = "asked/" || distro || "/policy.txt"; self~write(home || "/" || f, r); lock~append("asked" distro "policy" self~sha(home || "/" || f) "sesearch, seinfo:" rest~strip)
      end
      otherwise do; self~log("made.txt: I do not know" kind, .true); bad = bad + 1; end
    end
  end
  old = .array~new; p = home || "/made.lock"
  if stream(p, "c", "query exists") \== "" then do; s = .stream~new(p); old = s~makeArray; s~close; end
  all = .array~of("# configs/made.lock -- written by tools/record_made.rex; do not edit. made DISTRO MODE OWNER:GROUP SHA256 PATH | madelink DISTRO PATH -> TARGET | asked DISTRO NAME SHA256 COMMAND")
  do l over old; if l~left(1) \== "#", l~word(2) \== distro then all~append(l); end
  do l over lock; all~append(l); end
  self~write(p, all); self~log(distro || ":" lock~items "recorded," bad "missed")
  return bad > 0

::method sha; use strict arg path; r = self~sh("sha256sum --" self~class~q(path)); return r[1]~word(1)
::method made
  expose root distro home lock
  use strict arg p
  r = self~inside("stat -c '%F|%a|%U|%G|%N'" self~class~q(p)); if r == .nil then do; self~log("not there:" p, .true); return .false; end
  parse value r[1] with what "|" mode "|" owner "|" group "|" .
  if what == "symbolic link" then do; t = self~inside("readlink" self~class~q(p)); lock~append("madelink" distro p "->" t[1]); return .true; end
  to = home || "/made/" || distro || p
  if self~sh("mkdir -p" self~class~q(filespec("location", to)) "&& cp --" self~class~q(root || p) self~class~q(to) "&& chmod 644" self~class~q(to)) == .nil then return .false
  lock~append("made" distro mode~right(4, "0") owner || ":" || group self~sha(to) p)
  return .true

/* what a domain may read and bind, as the loaded policy of the distribution says with its booleans as shipped */
::method policy
  expose state
  use strict arg dom, out
  if \var("STATE") then do
    state = .directory~new; r = self~inside("semanage boolean -l")
    do l over r; parse var l n "(" now "," .; if now \== "" then state[n~strip] = (now~strip == "on"); end
  end
  file = self~inside("sh -c 'ls /etc/selinux/targeted/policy/policy.*'")[1]
  /* to open a file takes "open" and "read"; "read" alone is for a file that was handed over open */
  may = .set~new; do t over self~targets(dom, "file", "open", file)~makeArray(" "); may~put(t); end; both = ""
  do t over self~targets(dom, "file", "read", file)~makeArray(" "); if may~hasIndex(t) then both = both t; end
  out~append("read" dom both~strip); out~append("bind" dom self~targets(dom, "tcp_socket", "name_bind", file))
  /* types that a boolean would open */
  do x over self~switched(dom, file); out~append("switch" dom x); end
  self~log("policy of" dom)
::method rules
  use strict arg dom, class, perm, file
  out = .array~new
  do l over self~inside("sesearch -A -s" dom "-c" class "-p" perm file)
    parse var l "allow" from to ":" . perms ";" cond
    yes = .true; c = ""
    if cond~pos("[") > 0 then do; parse var cond "[" c "]:" branch; c = c~space(1); yes = (self~truth(c) == (branch~strip == "True")); if branch~strip \== "True" then c = "!" c; end
    out~append(.array~of(to, yes, c))
  end
  return out
::method targets
  use strict arg dom, class, perm, file
  seen = .set~new
  do r over self~rules(dom, class, perm, file); if r[2] then do t over self~types(r[1], file); seen~put(t); end; end
  return seen~makeArray~sort~makeString("L", " ")
::method switched
  use strict arg dom, file
  out = .array~new
  do kind over .array~of("file open", "tcp_socket name_bind")
    do r over self~rules(dom, kind~word(1), kind~word(2), file)
      if r[2] | r[3]~words \= 1 then iterate           /* one boolean alone opens it */
      out~append(r[3] kind~word(2)~changeStr("open", "read") self~types(r[1], file)~makeString("L", " "))
    end
  end
  return out
::method types            /* an attribute stands for all its types */
  expose known
  use strict arg n, file
  if \var("KNOWN") then known = .directory~new
  if known~hasIndex(n) then return known[n]
  a = .array~new
  if n~right(2) == "_t" then a~append(n)
  else do
    on = .false
    do l over self~inside("seinfo -a" n "-x" file); w = l~strip~strip("T", ";"); if w~left(9) == "attribute" then do; on = .true; iterate; end; if on, w \== "" then a~append(w); end
  end
  known[n] = a; return a
::method truth           /* a condition of booleans: a, ! a, and && || from the left, as the policy writes it */
  expose state
  use strict arg c
  val = .nil; op = ""; no = .false
  do w over c~changeStr("(", " ")~changeStr(")", " ")~space(1)~makeArray(" ")
    if w == "&&" | w == "||" then do; op = w; iterate; end
    if w == "!" then do; no = \no; iterate; end
    if w~left(1) == "!" then do; no = \no; w = w~substr(2); end
    v = (state~at(w) == .true); if no then v = \v; no = .false
    if val == .nil then val = v; else if op == "&&" then val = val & v; else val = val | v
  end
  return val
