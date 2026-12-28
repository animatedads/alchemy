/* pkg_import.rex -- real package indexes -> catalogues for SLAM's virtual package managers.
 *  Architecture: Tom Dyer (feed the virtual package managers the actual
 *    package names and dependency lists, so they can check them).
 *  Code: Claude (Opus 5.5), 2026-12-21.
 *
 *  Usage:  rexx bin/pkg_import.rex deb|rpm|pacman|brew INPUT OUTPUT.pkgdb DISTRO [LOGFILE]
 *    deb     a Debian/Ubuntu Packages file (decompressed)
 *    brew    Homebrew's formula index (formulae.brew.sh/api/formula.json):
 *            name, stable version, dependencies, aliases and old names as
 *            provides, desc as summary; no file lists (the index has none)
 *    rpm     an RPM repository primary.xml (decompressed): openSUSE, Fedora
 *    pacman  a directory of an extracted pacman .db (one folder per package)
 *  Output: "#pkgdb 1 DISTRO", then one line per package, fields split by TAB:
 *    name  version  depends  provides  summary  files
 *  depends and provides are comma-separated names (version constraints
 *  dropped; Debian alternatives kept as a|b); files are the program and /etc
 *  paths the index lists (RPM primary only). RPM: x86_64 and noarch only. The indexes are data: nothing
 *  in them is run.
 */
parse arg fmt input output distro logFile .
if distro = "" then do; say "usage: rexx bin/pkg_import.rex deb|rpm|pacman|brew INPUT OUTPUT.pkgdb DISTRO [LOGFILE]"; exit 2; end
logging = .SlamDecisionLogging~new(logFile, .true)
log = logging~loggerFor(.PkgImporter~new, "IMPORT")
imp = .PkgImporter~new
call SysFileDelete output
out = .stream~new(output); out~open("write replace")
out~lineout("#pkgdb 1" distro)
log~log(.Log~INFO, "start" fmt input)
select
  when fmt == "deb" then n = imp~deb(input, out, log)
  when fmt == "rpm" then n = imp~rpm(input, out, log)
  when fmt == "pacman" then n = imp~pacman(input, out, log)
  when fmt == "brew" then n = imp~brew(input, out, log)
  otherwise do; say "unknown format" fmt; exit 2; end
end
out~close
log~log(.Log~INFO, "done:" n "packages ->" output)
logging~close
exit 0

::requires "SlamDecisionRun.cls"

::class PkgImporter public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"

::method emit
  use strict arg out, name, version, depends, provides, summary, files
  tab = "09"x
  out~lineout(name || tab || version || tab || depends || tab || provides || tab || summary~translate(" ", tab) || tab || files)

/* "a (>= 1), b | c (<< 2)" -> "a,b|c" */
::method debNames
  use strict arg s
  out = ""
  do part over s~makeArray(",")
    alts = ""
    do alt over part~makeArray("|")
      nm = alt~strip~word(1)
      k = nm~pos(":"); if k > 0 then nm = nm~left(k - 1)
      if nm == "" then iterate
      if alts \== "" then alts = alts || "|"
      alts = alts || nm
    end
    if alts == "" then iterate
    if out \== "" then out = out || ","
    out = out || alts
  end
  return out

::method deb
  use strict arg input, out, log
  s = .stream~new(input)
  if s~open("read") \= "READY:" then raise syntax 93.900 array("cannot read" input)
  n = 0; f = .directory~new; last = ""
  do while s~lines > 0
    line = s~linein
    if line == "" then do
      if f~hasIndex("Package") then do
        dep = ""
        if f~hasIndex("Pre-Depends") then dep = f["Pre-Depends"]
        if f~hasIndex("Depends") then do
          if dep \== "" then dep = dep || ", "
          dep = dep || f["Depends"]
        end
        prov = ""; if f~hasIndex("Provides") then prov = self~debNames(f["Provides"])
        desc = ""; if f~hasIndex("Description") then desc = f["Description"]
        ver = ""; if f~hasIndex("Version") then ver = f["Version"]
        self~emit(out, f["Package"], ver, self~debNames(dep), prov, desc, "")
        n = n + 1
        if n // 10000 = 0 then log~log(.Log~INFO, n "packages")
      end
      f = .directory~new; last = ""; iterate
    end
    if line~left(1) == " " then iterate          /* continuation: long description */
    k = line~pos(":")
    if k = 0 then iterate
    key = line~left(k - 1); f[key] = line~substr(k + 1)~strip
  end
  if f~hasIndex("Package") then do
    dep = ""; if f~hasIndex("Depends") then dep = f["Depends"]
    ver = ""; if f~hasIndex("Version") then ver = f["Version"]
    desc = ""; if f~hasIndex("Description") then desc = f["Description"]
    self~emit(out, f["Package"], ver, self~debNames(dep), "", desc, "")
    n = n + 1
  end
  s~close
  return n

/* RPM primary.xml: one element per line, as createrepo writes it */
::method rpm
  use strict arg input, out, log
  s = .stream~new(input)
  if s~open("read") \= "READY:" then raise syntax 93.900 array("cannot read" input)
  n = 0; inPkg = .false; section = ""
  do while s~lines > 0
    line = s~linein~strip
    if line~left(20) == '<package type="rpm">' then do
      inPkg = .true; name = ""; arch = ""; ver = ""; summ = ""
      req = .array~new; prov = .array~new; files = .array~new; section = ""
      iterate
    end
    if \inPkg then iterate
    select
      when line~left(6) == "<name>" then parse var line "<name>" name "</name>"
      when line~left(6) == "<arch>" then parse var line "<arch>" arch "</arch>"
      when line~left(8) == "<version" then do
        parse var line . 'ver="' v '"' . 'rel="' r '"'
        ver = v || "-" || r
      end
      when line~left(9) == "<summary>" then parse var line "<summary>" summ "</summary>"
      when line~left(14) == "<rpm:provides>" then section = "prov"
      when line~left(14) == "<rpm:requires>" then section = "req"
      when line~left(10) == "</rpm:prov" | line~left(10) == "</rpm:requ" then section = ""
      when line~left(10) == "<rpm:entry" then do
        parse var line . 'name="' nm '"' .
        nm = self~unxml(nm)
        if section == "prov" then prov~append(nm)
        else if section == "req" then do
          if nm~left(7) \== "rpmlib(" then req~append(nm)
        end
      end
      when line~left(5) == "<file" then do
        parse var line "<file" . ">" path "</file>"
        files~append(path)
      end
      when line~left(10) == "</package>" then do
        inPkg = .false
        if arch \== "x86_64" & arch \== "noarch" then iterate
        self~emit(out, name, ver, self~join(req), self~join(prov), self~unxml(summ), self~join(files))
        n = n + 1
        if n // 10000 = 0 then log~log(.Log~INFO, n "packages")
      end
      otherwise nop
    end
  end
  s~close
  return n

/* linear: an Array joined once (appending to a growing string is quadratic,
   and Tumbleweed's Aeon-release alone carries 66,977 entries) */
/* Homebrew's formula.json: one formula object per line */
::method brew
  use strict arg input, out, log
  j = .json~new
  s = .stream~new(input)
  if s~open("read") \= "READY:" then raise syntax 93.900 array("cannot read" input)
  n = 0
  do while s~lines > 0
    line = s~linein~strip
    if line == "[" | line == "]" | line == "" then iterate
    if line~right(1) == "," then line = line~left(line~length - 1)
    f = j~fromJson(.JsonText~utf8(line))
    if \f~isA(.Directory) then iterate
    name = f~at("name")
    if name == .nil then iterate
    version = ""
    v = f~at("versions")
    if v~isA(.Directory) then if v~at("stable") \== .nil then version = v["stable"]
    deps = .array~new
    if f~at("dependencies")~isA(.Array) then do d over f["dependencies"]; deps~append(d); end
    prov = .array~new
    do key over .array~of("aliases", "oldnames")
      if f~at(key)~isA(.Array) then do a over f[key]; prov~append(a); end
    end
    desc = f~at("desc"); if desc == .nil then desc = ""
    self~emit(out, name, version, deps~makeString("L", ","), prov~makeString("L", ","), desc, "")
    n = n + 1
    if n // 1000 = 0 then log~log(.Log~INFO, n "formulae")
  end
  s~close
  return n

::method join
  use strict arg a
  seen = .set~new; parts = .array~new
  do x over a
    if seen~hasIndex(x) then iterate
    seen~put(x)
    parts~append(x~changestr(",", ";"))
  end
  return parts~makeString("L", ",")

::method unxml
  use strict arg s
  return s~changestr("&lt;", "<")~changestr("&gt;", ">")~changestr("&quot;", '"')~changestr("&apos;", "'")~changestr("&amp;", "&")

/* pacman .db: a folder per package, each with a desc file of %KEY% blocks */
::method pacman
  use strict arg dir, out, log
  call SysFileTree dir || "/*", "d.", "DO"
  n = 0
  do i = 1 to d.0
    f = d.i || "/desc"
    s = .stream~new(f)
    if s~open("read") \= "READY:" then iterate
    key = ""; vals = .directory~new
    do while s~lines > 0
      line = s~linein
      if line == "" then do; key = ""; iterate; end
      if line~left(1) == "%" & line~right(1) == "%" then do; key = line; vals[key] = .array~new; iterate; end
      if key \== "" then vals[key]~append(line)
    end
    s~close
    if \vals~hasIndex("%NAME%") then iterate
    deps = .array~new; prov = .array~new
    do x over self~list(vals~at("%DEPENDS%")); deps~append(self~bare(x)); end
    do x over self~list(vals~at("%PROVIDES%")); prov~append(self~bare(x)); end
    desc = ""; if vals~hasIndex("%DESC%") then desc = vals["%DESC%"][1]
    self~emit(out, vals["%NAME%"][1], vals["%VERSION%"][1], self~join(deps), self~join(prov), desc, "")
    n = n + 1
    if n // 5000 = 0 then log~log(.Log~INFO, n "packages")
  end
  return n

/* "glibc>=2.38" -> "glibc" */
::method bare
  use strict arg x
  k = x~verify("<>=", "M")
  if k > 0 then return x~left(k - 1)
  return x

::method list
  use strict arg x
  if x == .nil then return .array~new
  return x
