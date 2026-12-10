/* EstateKit.cls - the Estate Jobs framework: configuration, the kit
 * resolver, the dependency namespace and the kit check.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  7 Dec 2026.
 *
 * "Check your line and your parachute": before anything runs, every estate
 * package the framework uses is found, hashed, resolved through its
 * ::requires graph against the configured components only, materialised
 * into an exact dependency namespace by the estate's own deployment tool
 * (General ooRexx Deployment v0.1-dev5, materialize_dependency_namespace.sh)
 * and loaded in a clean child process under that namespace.  Ambient
 * REXX_PATH is never consulted.  Anything that does not resolve is an issue
 * with its candidates listed, not a guess.
 */

/* a shell command, its rc and both outputs */
::class EstateCommand public

::method run class
  use strict arg cmd
  out = .array~new
  err = .array~new
  trace off
  address system cmd with output using (out) error using (err)
  d = .directory~new
  d["rc"] = rc
  d["out"] = out
  d["err"] = err
  d["ok"] = (rc = 0)
  return d

::method quote class
  use strict arg s
  return "'" || s~changeStr("'", "'\''") || "'"

::method module_version class
  return "0.1-dev9"

/* ------------------------------------------------------------------ */
/* dev9: files and folders without a shell. An MI has none (standing    */
/* rules; Tom Dyer, 9 Dec 2026). ooRexx's own .File and SysFile*, and   */
/* its Unix extensions (rxunixsys: SysChmod, SysStat, SysUmask,         */
/* SysGetdirlist, SysKill, SysUname).                                   */
/* ------------------------------------------------------------------ */
::class EstateFs public

/* a folder and its parents; private = owner only (mode 700) */
::method mkdirs class
  use strict arg path, private = .false
  if SysIsFileDirectory(path) then do
    if private then ignore = SysChmod(path, "rwx------")
    return .true
  end
  if private then old = SysUmask(63)
  ignore = .File~new(path)~makeDirs
  if private then do
    ignore = SysUmask(old)
    ignore = SysChmod(path, "rwx------")
  end
  return SysIsFileDirectory(path)

/* the names in a folder, sorted, without . and .. */
::method list class
  use strict arg dir
  out = .array~new
  if \SysIsFileDirectory(dir) then return out
  names = SysGetdirlist(dir)
  do n over names
    if n \== "." & n \== ".." then out~append(n)
  end
  return out~sort

::method remove class
  use strict arg path
  if SysFileExists(path) then ignore = SysFileDelete(path)
  return \SysFileExists(path)

::method removeTree class
  use strict arg path
  if \SysIsFileDirectory(path) then return self~remove(path)
  do n over self~list(path)
    ignore = self~removeTree(path || "/" || n)
  end
  ignore = SysRmDir(path)
  return \SysFileExists(path)

/* tmp takes path's place. ooRexx cannot rename over an existing file, so
   path is deleted first: a reader may find it missing for that moment,
   never half written */
::method replace class
  use strict arg tmp, path
  if SysFileExists(path) then ignore = SysFileDelete(path)
  return SysFileMove(tmp, path) = 0

/* a byte-for-byte copy, 1 MiB at a time */
::method copy class
  use strict arg from, to
  i = .stream~new(from)
  if i~open("read") \= "READY:" then return .false
  o = .stream~new(to)
  if o~open("write replace") \= "READY:" then do
    i~close
    return .false
  end
  ok = .true
  do while i~chars > 0
    block = i~charIn(, 1048576)
    if o~charOut(block) \= 0 then do
      ok = .false
      leave
    end
  end
  i~close
  o~close
  return ok

/* n random bytes as lower-case hex, from /dev/urandom */
::method randomHex class
  use strict arg n
  /* not opened explicitly: open("read") answers ERROR:2 on a character
     device in ooRexx 5.3, while the implicit open reads it */
  u = .stream~new("/dev/urandom")
  b = u~charIn(, n)
  u~close
  if b~length \= n then raise syntax 88.900 array("short read from /dev/urandom")
  return c2x(b)~lower

/* a new owner-only file holding one line */
::method writePrivate class
  use strict arg path, line
  old = SysUmask(63)
  s = .stream~new(path)
  s~open("write replace")
  s~lineOut(line)
  s~close
  ignore = SysUmask(old)
  return SysChmod(path, "rw-------") = 0

/* "-rw-------" and so on */
::method mode class
  use strict arg path
  return SysStat(path, "P")

/* an atomic lock: creating a folder fails if it is there */
::method tryLock class
  use strict arg dir
  return SysMkDir(dir) = 0

::method unlock class
  use strict arg dir
  ignore = SysRmDir(dir)

::method chmod class
  use strict arg path, symbolic
  return SysChmod(path, symbolic) = 0

::method machine class
  return SysUname("M")~upper

/* processors, from /proc/cpuinfo read as a stream (its size is 0, so
   lines() is not used) */
::method cpus class
  s = .stream~new("/proc/cpuinfo")
  if s~open("read") \= "READY:" then return 1
  n = 0
  do forever
    l = s~lineIn
    if s~state \== "READY" & l == "" then leave
    if l~left(9) == "processor" then n += 1
  end
  s~close
  return max(1, n)

::class EstateFiles public

::method readJson class
  use strict arg path
  s = .stream~new(path)
  /* a writer replacing the file deletes it before renaming the new one
     in (EstateFs~replace): wait out that moment */
  do tries = 1 to 20 while \SysFileExists(path)
    call SysSleep 0.01
  end
  if s~open("read") \= "READY:" then raise syntax 88.900 array("cannot read" path)
  text = s~charIn(1, s~chars)
  s~close
  return .json~new~fromJSON(text)

/* JSON written whole to a temporary file, then renamed into place, so a
   reader never sees half a document */
::method writeJson class
  use strict arg path, value
  tmp = path || ".tmp-" || SysQueryProcess("PID")
  s = .stream~new(tmp)
  if s~open("write replace") \= "READY:" then raise syntax 88.900 array("cannot write" tmp)
  left = s~charOut(.json~new~toJSON(value))
  s~close
  if left \= 0 then raise syntax 88.900 array("short write to" tmp)
  if \.EstateFs~replace(tmp, path) then raise syntax 88.900 array("cannot place" path)

/* json.cls answers its own string and boolean subclasses, which cannot
   travel in a Queue Fabric payload or compare as plain strings: plain
   ooRexx strings, arrays and tables only */
::method plain class
  use strict arg v
  if v == .nil then return .nil
  if v~isA(.Array) then do
    a = .array~new
    do x over v
      a~append(self~plain(x))
    end
    return a
  end
  if v~isA(.MapCollection) then do
    t = .table~new
    do k over v~allIndexes
      t["" || k] = self~plain(v[k])
    end
    return t
  end
  if v == .true then return .true
  if v == .false then return .false
  return "" || v

::method writeLines class
  use strict arg path, lines
  tmp = path || ".tmp"
  s = .stream~new(tmp)
  s~open("write replace")
  do line over lines
    s~lineout(line)
  end
  s~close
  if \.EstateFs~replace(tmp, path) then raise syntax 88.900 array("cannot write" path)

::method readLines class
  use strict arg path
  s = .stream~new(path)
  if s~open("read") \= "READY:" then return .array~new
  lines = s~arrayIn
  s~close
  return lines

::method exists class
  use strict arg path
  return SysFileExists(path) & \SysIsFileDirectory(path)

::method isDir class
  use strict arg path
  return SysIsFileDirectory(path)

::method mkdirs class
  use strict arg path
  return .EstateFs~mkdirs(path)

::method join class
  use strict arg a, b
  if b~left(1) == "/" then return b
  return a~strip("T", "/") || "/" || b

::method sha256 class
  use strict arg path
  r = .EstateCommand~run("sha256sum" .EstateCommand~quote(path))
  if \r["ok"] | r["out"]~items = 0 then return ""
  return r["out"][1]~word(1)

/* content identity of a directory tree: the SHA-256 of its sorted
   per-file SHA-256 list (paths relative to the tree) */
::method treeHash class
  use strict arg dir
  r = .EstateCommand~run("cd" .EstateCommand~quote(dir) "&& find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum | sha256sum")
  if \r["ok"] | r["out"]~items = 0 then return ""
  return r["out"][1]~word(1)

/* ------------------------------------------------------------------ */

::class EstateConfig public
::attribute root get
::attribute repoRoot get
::attribute stateDir get
::attribute data get
::attribute components get
::attribute tools get

/* a top-level section of config/estate.json, or .nil */
::method setting
  expose data
  use strict arg name
  if data~hasIndex(name) then return data[name]
  return .nil

::method init
  expose root repoRoot stateDir data components tools
  use strict arg root
  data = .EstateFiles~readJson(.EstateFiles~join(root, "config/estate.json"))
  kit = .EstateFiles~readJson(.EstateFiles~join(root, "config/components.json"))
  components = kit["components"]
  tools = kit["tools"]
  repoRoot = data["repoRoot"]
  if repoRoot == "" then repoRoot = value("ESTATE_REPO", , "ENVIRONMENT")
  if repoRoot == "" then repoRoot = value("HOME", , "ENVIRONMENT") || "/alchemy-autobuild/repo"
  stateDir = .EstateFiles~join(root, data["stateDir"])
  ignore = .EstateFiles~mkdirs(stateDir)

::method component
  expose components
  use strict arg id
  do c over components
    if c["id"] == id then return c
  end
  return .nil

::method componentDir
  expose repoRoot root
  use strict arg c
  /* the framework itself ("self": true) is its own src folder */
  if c~hasIndex("self") then if c["self"] == .true then return root || "/src"
  return repoRoot || "/packages/" || c["package"]

::method tool
  expose tools
  use strict arg id
  do t over tools
    if t["id"] == id then return t
  end
  return .nil

::method toolDir
  expose repoRoot
  use strict arg t
  return repoRoot || "/packages/" || t["package"]

/* ------------------------------------------------------------------ */

/* Walks every entry's ::requires graph and writes a dependency lock in
   the format General ooRexx Deployment's materialiser consumes:
     artifact  <comp> <package> - - <tree sha256>
     component <comp> <package> - - - - - 1
     package   <consumer comp> <consumer file> <required> <provider comp> <provider file> 1 <reason>
     issue     <comp> <required 1|0> <text>
   This is the development-intake path; a sealed SSC deployment replaces it
   when the components are qualified in SSC. */
::class EstateResolver public
::attribute issues get
::attribute rows get
::attribute roots get
::attribute entries get
::attribute systemFiles get
::attribute natives get

::method init
  expose config issues rows roots entries seen systemFiles natives systemDirs used
  use strict arg config
  issues = .array~new
  rows = .array~new
  roots = .array~new
  entries = .array~new
  seen = .set~new
  systemFiles = .set~new
  natives = .set~new
  used = .array~new
  /* ooRexx's own class files (json.cls, socket.cls ...) live with the interpreter */
  systemDirs = .array~new
  r = .EstateCommand~run("command -v rexx")
  if r["ok"] & r["out"]~items > 0 then do
    bin = filespec("location", r["out"][1])~strip("T", "/")
    systemDirs~append(bin)
    systemDirs~append(bin~left(bin~lastPos("/") - 1) || "/share/ooRexx")
    systemDirs~append(bin~left(bin~lastPos("/") - 1) || "/lib/ooRexx")
  end

::method resolve
  expose config issues rows roots entries used
  do c over config~components
    dir = config~componentDir(c)
    if \.EstateFiles~isDir(dir) then do
      self~issue(c["id"], 1, "package" c["package"] "is not in the repository (" || dir || ")")
      iterate
    end
    do e over c["entries"]
      if \.EstateFiles~exists(.EstateFiles~join(dir, e)) then do
        self~issue(c["id"], 1, "entry" e "is missing from" c["package"])
        iterate
      end
      entries~append(c["id"] || ":" || e)
      self~walk(c, e)
    end
  end
  /* every component reached gets its artifact identity and root */
  do id over used
    c = config~component(id)
    dir = config~componentDir(c)
    h = .EstateFiles~treeHash(dir)
    rows~append("artifact" || "09"x || id || "09"x || c["package"] || "09"x || "-" || "09"x || "-" || "09"x || h)
    rows~append("component" || "09"x || id || "09"x || c["package"] || "09"x || "-" || "09"x || "-" || "09"x || "-" || "09"x || "-" || "09"x || "-" || "09"x || "1")
    roots~append(id || "09"x || dir || "09"x || h)
    if c~hasIndex("substitutes") then self~issue(id, 0, "substitute in use for" c["substitutes"])
  end
  return self~requiredIssues = 0

::method walk private
  expose config rows seen used systemFiles natives
  use strict arg c, rel
  key = c["id"] || ":" || rel
  if seen~hasIndex(key) then return
  seen~put(key)
  if used~index(c["id"]) == .nil then used~append(c["id"])
  path = .EstateFiles~join(config~componentDir(c), rel)
  do line over .EstateFiles~readLines(path)
    t = line~strip
    if t~caselessPos("::requires") \= 1 then iterate
    rest = t~substr(11)~strip
    if rest~left(1) == '"' | rest~left(1) == "'" then do
      q = rest~left(1)
      parse var rest (q) name (q) tail
    end
    else parse var rest name tail
    if tail~caselessPos("LIBRARY") > 0 then do
      natives~put(name)
      iterate
    end
    found = self~find(name, c, rel)
    if found == .nil then iterate
    if found[1] == "SYSTEM" then do
      systemFiles~put(name)
      iterate
    end
    pc = config~component(found[1])
    rows~append("package" || "09"x || c["id"] || "09"x || rel || "09"x || name || "09"x || found[1] || "09"x || found[2] || "09"x || "1" || "09"x || "resolved by ::requires")
    self~walk(pc, found[2])
  end

/* same component first (beside the consumer, then its source folders),
   then the other configured components, then ooRexx's own files */
::method find private
  expose config systemDirs
  use strict arg name, c, rel
  here = filespec("location", rel)
  candidates = .array~new
  if here \== "" then candidates~append(here || name)
  do s over c["src"]
    candidates~append(s || "/" || name)
  end
  candidates~append(name)
  do rp over candidates
    if .EstateFiles~exists(.EstateFiles~join(config~componentDir(c), rp)) then return .array~of(c["id"], self~clean(rp))
  end
  do o over config~components
    if o["id"] == c["id"] then iterate
    do s over o["src"]
      if .EstateFiles~exists(.EstateFiles~join(config~componentDir(o), s || "/" || name)) then return .array~of(o["id"], s || "/" || name)
    end
  end
  do d over systemDirs
    if .EstateFiles~exists(d || "/" || name) then return .array~of("SYSTEM", d || "/" || name)
  end
  /* unresolved: name where the repository has it, so the configuration can choose */
  r = .EstateCommand~run("ls -d" .EstateCommand~quote(config~repoRoot || "/packages") || "/*/src/" || .EstateCommand~quote(name) "2>/dev/null | head -8")
  where = ""
  do f over r["out"]
    where = where f~substr(config~repoRoot~length + 11)~left(f~substr(config~repoRoot~length + 11)~pos("/") - 1)
  end
  if where == "" then where = " nowhere in the repository"
  self~issue(c["id"], 1, rel "requires" name "- not in any configured component; found in:" || where)
  return .nil

::method clean private
  use strict arg p
  do while p~left(2) == "./"
    p = p~substr(3)
  end
  return p

::method issue
  expose issues rows
  use strict arg comp, required, text
  d = .directory~new
  d["component"] = comp
  d["required"] = required
  d["text"] = text
  issues~append(d)
  rows~append("issue" || "09"x || comp || "09"x || required || "09"x || text)

::method requiredIssues
  expose issues
  n = 0
  do i over issues
    if i["required"] = 1 then n += 1
  end
  return n

/* ------------------------------------------------------------------ */

/* The exact load path, built and verified by the estate's deployment tool. */
::class EstateNamespace public
::attribute dir get
::attribute lastOutput get

::method init
  expose config dir
  use strict arg config
  dir = .EstateFiles~join(config~stateDir, "namespace")

::method build
  expose config dir lastOutput
  use strict arg resolver
  deps = .EstateFiles~join(config~stateDir, "deps")
  ignore = .EstateFiles~mkdirs(deps)
  lock = deps || "/dependency.lock.tsv"
  roots = deps || "/component-roots.tsv"
  .EstateFiles~writeLines(lock, resolver~rows)
  .EstateFiles~writeLines(roots, resolver~roots)
  tool = config~tool("deployment")
  script = config~toolDir(tool) || "/bin/materialize_dependency_namespace.sh"
  cmd = "sh" .EstateCommand~quote(script) "--lock" .EstateCommand~quote(lock) "--roots" .EstateCommand~quote(roots) "--output" .EstateCommand~quote(dir)
  do e over resolver~entries
    cmd = cmd "--entry" .EstateCommand~quote(e)
  end
  r = .EstateCommand~run(cmd)
  lastOutput = r["out"]~makeString("L", " ") r["err"]~makeString("L", " ")
  return r["ok"]

/* the shell command that runs a program under the namespace, through the
   deployment tool's launcher; an MI starts each unit process with it */
::method command
  expose config dir
  use strict arg program, args = "", wrapper = ""
  tool = config~tool("deployment")
  script = config~toolDir(tool) || "/bin/launch_oorexx_namespace.sh"
  rexxBin = .EstateCommand~run("command -v rexx")["out"]
  rexxPath = "rexx"
  if rexxBin~items > 0 then rexxPath = rexxBin[1]
  libs = .EstateNatives~new(config)~libDir
  ld = value("LD_LIBRARY_PATH", , "ENVIRONMENT")
  if ld \== "" then ld = libs || ":" || ld
  else ld = libs
  return "LD_LIBRARY_PATH=" || .EstateCommand~quote(ld) "OOREXX_REXX=" || .EstateCommand~quote(rexxPath) wrapper "sh" .EstateCommand~quote(script) .EstateCommand~quote(dir) .EstateCommand~quote(program) args

/* run a program under the namespace and wait for it */
::method launch
  use strict arg program, args = "", seconds = 0
  /* KILL, not TERM: a deadlocked interpreter does not act on TERM */
  limit = ""
  if seconds > 0 then limit = "timeout -s KILL" seconds
  return .EstateCommand~run(self~command(program, args, limit))

/* the same, in the foreground, with output going straight to the terminal:
   for a long-running node (estate.rex up) */
::method launchForeground
  expose config dir
  use strict arg program, args = ""
  tool = config~tool("deployment")
  script = config~toolDir(tool) || "/bin/launch_oorexx_namespace.sh"
  rexxBin = .EstateCommand~run("command -v rexx")["out"]
  rexxPath = "rexx"
  if rexxBin~items > 0 then rexxPath = rexxBin[1]
  libs = .EstateNatives~new(config)~libDir
  ld = value("LD_LIBRARY_PATH", , "ENVIRONMENT")
  if ld \== "" then ld = libs || ":" || ld
  else ld = libs
  cmd = "LD_LIBRARY_PATH=" || .EstateCommand~quote(ld) "OOREXX_REXX=" || .EstateCommand~quote(rexxPath) "exec sh" .EstateCommand~quote(script) .EstateCommand~quote(dir) .EstateCommand~quote(program) args
  address system cmd
  return rc

/* ------------------------------------------------------------------ */

/* Native libraries a component needs (::requires ... LIBRARY), built from
   that component's own source in a private copy, never in the repository.
   Reused while the component's tree hash is unchanged and the library is
   present; otherwise rebuilt. */
::class EstateNatives public
::attribute libDir get

::method init
  expose config base libDir
  use strict arg config
  base = .EstateFiles~join(config~stateDir, "native")
  libDir = base || "/lib"
  ignore = .EstateFiles~mkdirs(libDir)

::method prepare
  expose config base libDir
  stage = "NATIVE"
  ok = .true
  r = .EstateCommand~run("command -v rexx")
  prefix = "/usr/local"
  if r["ok"] & r["out"]~items > 0 then do
    bin = filespec("location", r["out"][1])~strip("T", "/")
    prefix = bin~left(bin~lastPos("/") - 1)
  end
  do c over config~components
    if \c~hasIndex("natives") then iterate
    dir = config~componentDir(c)
    h = .EstateFiles~treeHash(dir)
    do n over c["natives"]
      lib = libDir || "/" || filespec("name", n["output"])
      stamp = lib || ".source-sha256"
      /* stamp line 1: the component's source tree hash; line 2: the hash
         of the library as built. Both must match to reuse it, so a library
         that was replaced, truncated or damaged is rebuilt. */
      st = .EstateFiles~readLines(stamp)
      /* a logical list: ooRexx "&" evaluates every term, so st[2] would be
         read from an empty stamp; the comma list stops at the first false */
      if .EstateFiles~exists(lib), st~items = 2, st[1] == h, st[2] == .EstateFiles~sha256(lib) then do
        .EstateLog~progress(stage, n["library"] "reused (" || c["package"] "unchanged)")
        if \self~placeWith(c, n, dir) then ok = .false
        iterate
      end
      work = base || "/build/" || c["id"]
      r = .EstateCommand~run("rm -rf" .EstateCommand~quote(work) "&& mkdir -p" .EstateCommand~quote(work) "&& cp -r" .EstateCommand~quote(dir) || "/." .EstateCommand~quote(work))
      cmd = n["build"]~changeStr("${OOREXX_INCLUDE}", prefix || "/include")~changeStr("${OOREXX_ROOT}", prefix)
      .EstateLog~progress(stage, n["library"] "building from" c["package"] "source")
      r = .EstateCommand~run("cd" .EstateCommand~quote(work) "&&" cmd)
      if \r["ok"] then do
        .EstateLog~error(stage, n["library"] "build failed:" r["err"]~makeString("L", " | ")~left(400))
        ok = .false
        iterate
      end
      r = .EstateCommand~run("cp -f" .EstateCommand~quote(work || "/" || n["output"]) .EstateCommand~quote(lib))
      if \r["ok"] then do
        .EstateLog~error(stage, n["library"] "built but its output" n["output"] "is missing")
        ok = .false
        iterate
      end
      .EstateFiles~writeLines(stamp, .array~of(h, .EstateFiles~sha256(lib)))
      .EstateLog~progress(stage, n["library"] "built:" lib)
      if \self~placeWith(c, n, dir) then ok = .false
    end
  end
  return ok

/* Files a library is loaded through (a Foreign Runtime bridge definition,
   for one) are copied from the component beside the library, so they name
   it with the same relative path they use in the package. */
::method placeWith private
  expose libDir
  use strict arg c, n, dir
  if \n~hasIndex("with") then return .true
  do f over n["with"]
    r = .EstateCommand~run("cp -f" .EstateCommand~quote(dir || "/" || f) .EstateCommand~quote(libDir || "/" || filespec("name", f)))
    if \r["ok"] then do
      .EstateLog~error("NATIVE", n["library"] "needs" f "from" c["package"] "and it could not be copied")
      return .false
    end
  end
  return .true

/* ------------------------------------------------------------------ */

/* Check the line and the parachute: resolve, materialise, then load each
   component's entries in a clean child under the namespace. */
::class EstateCheck public
::attribute results get
::attribute transportOk get
::attribute transportDetail get

::method init
  expose config results transportOk transportDetail
  use strict arg config
  results = .array~new
  transportOk = .false
  transportDetail = "not probed"

/* One check at a time per state folder: two nodes started together on one
   machine share the namespace and the native libraries, and must not build
   them over each other. mkdir is atomic; a lock older than ten minutes is
   from a check that died, and is taken over. */
::method run
  expose config
  numeric digits 20
  lock = .EstateFiles~join(config~stateDir, "check.lock")
  limit = time("T") + 600
  do forever
    if .EstateCommand~run("mkdir" .EstateCommand~quote(lock))["ok"] then leave
    age = .EstateCommand~run("echo $(( $(date +%s) - $(stat -c %Y" .EstateCommand~quote(lock) ") ))")["out"]
    if age~items > 0 then if datatype(age[1], "W") then if age[1] > 600 then do
      .EstateLog~warn("CHECK", "taking over a check lock left for" age[1] "s")
      ignore = .EstateCommand~run("rmdir" .EstateCommand~quote(lock))
      iterate
    end
    if time("T") > limit then raise syntax 88.900 array("another check has held" lock "for ten minutes")
    call SysSleep 0.5
  end
  signal on syntax name released
  ok = self~runLocked
  ignore = .EstateCommand~run("rmdir" .EstateCommand~quote(lock))
  return ok
released:
  co = condition("O")
  ignore = .EstateCommand~run("rmdir" .EstateCommand~quote(lock))
  raise propagate

::method runLocked private
  expose config results
  stage = "CHECK"
  .EstateLog~progress(stage, "repository" config~repoRoot)
  if \.EstateFiles~isDir(config~repoRoot || "/packages") then do
    .EstateLog~error(stage, "no packages/ under" config~repoRoot "- set ESTATE_REPO or repoRoot in config/estate.json")
    return .false
  end
  res = .EstateResolver~new(config)
  ok = res~resolve
  do i over res~issues
    if i["required"] = 1 then .EstateLog~error(stage, i["component"] || ":" i["text"])
    else .EstateLog~warn(stage, i["component"] || ":" i["text"])
  end
  .EstateLog~progress(stage, res~entries~items "entry package(s);" res~rows~items "lock row(s);" res~requiredIssues "required issue(s); ooRexx system files:" self~list(res~systemFiles))
  if res~natives~items > 0 then .EstateLog~progress(stage, "native libraries required:" self~list(res~natives))
  if \ok then do
    .EstateLog~error(stage, "kit not complete; the namespace is not built")
    return .false
  end
  ns = .EstateNamespace~new(config)
  if \ns~build(res) then do
    .EstateLog~error(stage, "namespace refused by the deployment tool:" ns~lastOutput)
    return .false
  end
  .EstateLog~progress(stage, "namespace built and verified:" ns~lastOutput~strip)
  if \.EstateNatives~new(config)~prepare then do
    .EstateLog~error(stage, "native libraries could not be prepared; see the lines above")
    return .false
  end
  /* each component: its entries load together in a fresh process */
  probes = .EstateFiles~join(config~stateDir, "probes")
  ignore = .EstateFiles~mkdirs(probes)
  allOk = .true
  do c over config~components
    if c["entries"]~items = 0 then iterate
    p = probes || "/probe_" || c["id"] || ".rex"
    lines = .array~of("say 'LOADED'")
    lines~append("exit 0")
    do e over c["entries"]
      lines~append('::requires "' || filespec("name", e) || '"')
    end
    .EstateFiles~writeLines(p, lines)
    r = ns~launch(p)
    loaded = r["ok"] & r["out"]~makeString("L", " ")~pos("LOADED") > 0
    v = self~versionOf(c)
    d = .directory~new
    d["id"] = c["id"]
    d["package"] = c["package"]
    d["version"] = v
    d["loaded"] = loaded
    results~append(d)
    if loaded then .EstateLog~progress(stage, "PASS" c["id"]~left(26) c["package"] "(" || v || ")")
    else do
      allOk = .false
      why = r["err"]~makeString("L", " | ")
      .EstateLog~error(stage, "FAIL" c["id"]~left(26) c["package"] "-" why~left(min(400, why~length)))
    end
  end
  if \allOk then return .false
  if \self~boot(ns, probes) then return .false
  self~transport(ns)
  return .true

/* Can Queue Fabric's encrypted transport carry work between two brokers on
   this machine and this ooRexx build, one way and both ways at once? Run
   under a hard time limit, because the failure it exists to find is a
   deadlock. A failure does not fail the check (the kit is still sound);
   it stops "up", which needs the transport. */
::method transport private
  expose config transportOk transportDetail
  use strict arg ns
  stage = "TRANSPORT"
  libDir = .EstateNatives~new(config)~libDir
  probe = .EstateFiles~join(config~root, "bin/transport_probe.rex")
  /* Up to three attempts. The interpreter has been seen to crash in this
     probe about one run in twenty (SIGSEGV within the first second, with
     two socket activities in one process). A crash is not a Queue Fabric
     verdict, so it is retried and reported; a wrong answer or a deadlock
     is a verdict and is not retried. */
  numeric digits 20
  earlier = ""
  do attempt = 1 to 3
    started = time("T")
    r = ns~launch(probe, .EstateCommand~quote(libDir), 45)
    elapsed = time("T") - started
    out = r["out"]~makeString("L", " | ")
    err = r["err"]~makeString("L", " | ")
    oneway = out~pos("ONEWAY OK") > 0
    twoway = out~pos("TWOWAY OK") > 0
    transportOk = oneway & twoway
    /* A crash is known by the exit status: death by a signal is 128 plus
       the signal (139 for SIGSEGV), except 137, which is this probe's own
       KILL time limit. The text is no guide: where core dumps are on,
       timeout says "the monitored command dumped core" and no shell says
       "Segmentation fault" (dev4 matched the text, and missed it). */
    code = r["rc"]
    signalled = .false
    if datatype(code, "W") then signalled = code > 128 & code \= 137
    crashed = \transportOk & elapsed < 44 & (signalled | err~pos("Segmentation fault") > 0 | err~pos("dumped core") > 0 | (out == "" & err == ""))
    if \crashed then leave
    earlier = earlier "attempt" attempt "crashed (exit" code || ":" err~left(min(80, err~length)) || ");"
    .EstateLog~warn(stage, "probe attempt" attempt "crashed after" elapsed "s (exit" code || ":" err~left(min(80, err~length)) || "); trying again")
  end
  select
    when transportOk then transportDetail = "one way and both ways at once"
    when out == "" & elapsed >= 44 then transportDetail = "no answer within 45 s"
    when oneway & out~pos("TWOWAY") = 0 then transportDetail = "one way works; both ways at once never answered within 45 s: deadlock (Queue Fabric holds the channel guard across deliver)"
    when out == "" then transportDetail = "the probe failed after" elapsed "s:" err~left(min(400, err~length))
    otherwise transportDetail = out
  end
  if earlier \== "" then transportDetail = transportDetail "(after" earlier~strip || ")"
  .EstateFiles~writeLines(.EstateFiles~join(config~stateDir, "transport.txt"), .array~of(word("FAIL PASS", 1 + transportOk) transportDetail))
  if transportOk then .EstateLog~progress(stage, "PASS queue.transport/2 between two brokers here:" transportDetail)
  else do
    .EstateLog~warn(stage, "Queue Fabric transport does not work on this machine:" transportDetail)
    .EstateLog~warn(stage, "nodes will not start until it does (see docs/DESIGN.md, Queue Fabric defects)")
  end
  return transportOk

/* The decider's own composition: every entry in ONE process (one crypto.cls,
   one StorageZoning class, no duplicate class names across packages), then
   the Crypto Foreign Runtime provider installed as up installs it, and a
   published SHA-256 and SipHash-2-4-128 vector each answered by that
   provider, proven by the broker's own evidence, not by timing. */
::method boot private
  expose config results
  use strict arg ns, probes
  stage = "BOOT"
  crypto = config~setting("crypto")
  required = .true
  if crypto \== .nil then if crypto~hasIndex("requireAccelerated") then required = (crypto["requireAccelerated"] == .true)
  libDir = .EstateNatives~new(config)~libDir
  p = probes || "/probe_estate_boot.rex"
  lines = .array~new
  lines~append("parse arg libDir")
  lines~append("libDir = libDir~strip")
  lines~append("say 'LOADED'")
  lines~append("broker = .RuntimeImplementationBroker~new")
  lines~append("installed = .CryptoForeignRuntimeInstaller~install(libDir'/openssl_direct.bridge.json', broker, 1000, 'foreign.openssl.crypto', libDir'/openssl_compat.bridge.json')")
  lines~append("d = .SHA256~new('abc')~digest")
  lines~append("call evidence 'SHA256', d, 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad', 'crypto.sha256.digest/1', broker")
  lines~append("m = .SipHash128~new('boot', '000102030405060708090a0b0c0d0e0f')~mac('')")
  lines~append("call evidence 'SIPHASH', m, 'a3817f04ba25a8e66df67214c7550293', 'crypto.siphash128.mac/1', broker")
  lines~append("installed['target']~close")
  lines~append("exit 0")
  lines~append("evidence: procedure")
  lines~append("  use strict arg tag, got, want, op, broker")
  lines~append("  e = broker~lastEvidence")
  lines~append("  how = 'FALLBACK'")
  lines~append("  if e \== .nil then if e~providerId == 'foreign.openssl.crypto' & e~outcomeCode == 'COMPLETED' & e~operationId == op then how = 'ACCELERATED'")
  lines~append("  if got \== want then how = 'WRONG'")
  lines~append("  say tag how")
  lines~append("  return")
  do c over config~components
    do e over c["entries"]
      lines~append('::requires "' || filespec("name", e) || '"')
    end
  end
  .EstateFiles~writeLines(p, lines)
  r = ns~launch(p, .EstateCommand~quote(libDir))
  out = r["out"]~makeString("L", " ")
  d = .directory~new
  d["id"] = "estate"
  d["package"] = "all entries, one process"
  d["loaded"] = r["ok"] & out~pos("LOADED") > 0
  results~append(d)
  if \d["loaded"] then do
    why = r["err"]~makeString("L", " | ")
    .EstateLog~error(stage, "FAIL the components do not load together:" why~left(min(600, why~length)))
    return .false
  end
  .EstateLog~progress(stage, "PASS all" self~entryCount "entries load together in one process")
  ok = .true
  do vector over .array~of("SHA256", "SIPHASH")
    parse var out (vector) how .
    select
      when how == "ACCELERATED" then .EstateLog~progress(stage, "PASS" vector "answered by foreign.openssl.crypto (Crypto Foreign Runtime provider)")
      when how == "FALLBACK" & \required then .EstateLog~warn(stage, vector "answered by the native ooRexx fallback: correct, but about 200 times slower; crypto.requireAccelerated is false")
      when how == "FALLBACK" then do
        .EstateLog~error(stage, "FAIL" vector "answered by the native ooRexx fallback, and crypto.requireAccelerated is true. Look for the libraries in" libDir)
        ok = .false
      end
      otherwise do
        .EstateLog~error(stage, "FAIL" vector "gave a wrong answer (" || how || ")")
        ok = .false
      end
    end
  end
  return ok

::method entryCount private
  expose config
  n = 0
  do c over config~components
    n += c["entries"]~items
  end
  return n

/* the Build VERSION constant of a component's first entry, if it has one */
::method versionOf private
  expose config
  use strict arg c
  do e over c["entries"]
    do line over .EstateFiles~readLines(.EstateFiles~join(config~componentDir(c), e))
      t = line~strip
      if t~caselessPos("::constant VERSION") = 1 then return t~word(3)~strip("B", '"')
    end
  end
  return "no version constant"

::method list private
  use strict arg s
  out = ""
  do x over s~allIndexes~sort
    out = out x
  end
  if out == "" then return "none"
  return out~strip

::requires "EstateLog.cls"
::requires "rxunixsys" LIBRARY
::requires "json.cls"
