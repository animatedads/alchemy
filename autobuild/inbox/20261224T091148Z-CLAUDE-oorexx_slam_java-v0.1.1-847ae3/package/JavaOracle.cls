/* JavaOracle.cls -- what is legal Java, asked of the Java compiler itself.
 *  Architecture: Tom Dyer ("we can actually check what is legal; think
 *    bsf4oorexx style").  Code: Claude (Opus 5.6), 2026-12-21.
 *  Bridge: BSF4ooRexx850 by Rony G. Flatscher (Apache 2.0). Judge: the
 *  JDK's own javac, in this process, through javax.tools.
 *
 *  JavaOracle~new([release [, classpath]])
 *    check(text [, name]) -> JavaReport (diagnostics, trees, elements)
 *    classes(simpleName)          -> JDK classes with that exact name
 *    classesCaseless(simpleName)  -> JDK classes with that name in any case
 *
 *  SAFETY. Submitted code is parsed and type-checked, never run:
 *    - JavacTask parse and analyze only: no class file is generated, so
 *      there is nothing to load;
 *    - annotation processing is off (-proc:none), so no processor runs;
 *    - the class path is an empty directory unless the caller gives one,
 *      so BSF4ooRexx's own jar is not visible to the submitted code.
 *  The source is written to a private temporary directory (owner only) and
 *  removed after each check.
 */
::requires "BSF.CLS"

::class JavaOracle public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"
::attribute release get
::attribute checks get
::attribute limit get

::method init
  expose compiler files release classpath dir locale checks limit options
  use strict arg release = "", classpath = ""
  checks = 0
  limit = 262144
  if release \== "" then if \release~datatype("W") | release < 8 then raise syntax 93.900 array("release must be a whole number from 8, found" release)
  compiler = bsf.loadClass("javax.tools.ToolProvider")~getSystemJavaCompiler
  if compiler == .nil then raise syntax 93.900 array("this Java has no compiler: a JDK is needed, not a JRE")
  locale = bsf.loadClass("java.util.Locale")~ENGLISH
  files = compiler~getStandardFileManager(.nil, locale, .nil)
  attrs = bsf.createJavaArray("java.nio.file.attribute.FileAttribute", 0)
  dir = bsf.loadClass("java.nio.file.Files")~createTempDirectory("slamjava", attrs)~toString
  empty = dir || "/empty"
  call SysMkDir empty
  options = .bsf~new("java.util.ArrayList")
  do o over .array~of("-proc:none", "-Xlint:all,-options,-processing,-path", "-encoding", "UTF-8", "-Xmaxerrs", "400", "-sourcepath", empty, "-implicit:none")
    options~add(o)
  end
  options~add("-classpath")
  if classpath == "" then options~add(empty)
  else options~add(classpath)
  if release \== "" then do
    options~add("--release"); options~add(release)
  end

/* is this JDK usable? "" or why not */
::method available class
  signal on syntax name no
  o = self~new
  o~close
  return ""
no:
  return condition("O")~message

/* where sources are written for the compiler, and removed after */
::method directory
  expose dir
  return dir

::method version
  return bsf.loadClass("java.lang.System")~getProperty("java.version")

::method close
  expose dir files
  if dir == "" then return
  files~close
  call SysRmDir dir || "/empty"
  call SysRmDir dir
  dir = ""

/* the public type's name is the file's name, as javac requires */
::method check
  expose compiler files dir locale checks options limit
  use strict arg text, name = "Snippet"
  if text~length > limit then raise syntax 93.900 array("source is over" limit "bytes")
  checks = checks + 1
  path = dir || "/" || name || ".java"
  s = .stream~new(path)
  s~open("write replace")
  s~charout(text)
  s~close
  signal on syntax name failed
  sink = .bsf~new("javax.tools.DiagnosticCollector")
  names = .bsf~new("java.util.ArrayList"); names~add(path)
  task = compiler~getTask(.nil, files, sink, options, .nil, files~getJavaFileObjectsFromStrings(names))
  units = task~parse
  parseErrors = 0
  do d over sink~getDiagnostics
    if d~getKind~toString == "ERROR" then parseErrors = parseErrors + 1
  end
  if parseErrors = 0 then task~analyze
  report = .JavaReport~new(text, sink~getDiagnostics, parseErrors, task, units, locale)
  call SysFileDelete path
  return report
failed:
  why = condition("O")
  call SysFileDelete path
  raise syntax 93.900 array("the Java compiler could not read this source:" why~message)

/* ---- the JDK's own class names ---- */
::method index private
  .JavaIndex~load
  return .JavaIndex

::method classes
  use strict arg name
  return self~index~exact(name)

/* java.lang and java.util names, for spelling slips */
::method common
  return self~index~common

::method classesCaseless
  use strict arg name
  return self~index~caseless(name)

/* One report: diagnostics with positions in the text, 1-based bytes */
::class JavaReport public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"
::attribute errors get
::attribute warnings get
::attribute parseErrors get
::attribute task get
::attribute units get
::attribute text get

::method init
  expose text errors warnings parseErrors task units map
  use strict arg text, list, parseErrors, task, units, locale
  errors = .array~new; warnings = .array~new
  map = .nil
  if text~verify(xrange("00"x, "7f"x)) > 0 then map = self~unitMap(text)
  do d over list
    r = .directory~new
    r["code"] = d~getCode~changeStr("compiler.", "")
    r["pos"] = self~at(d~getPosition)
    r["s"] = self~at(d~getStartPosition)
    r["e"] = self~at(d~getEndPosition)
    if r["e"] < r["s"] then r["e"] = r["s"]
    msg = d~getMessage(locale)~changeStr("0d"x, "")
    r["msg"] = msg
    r["lines"] = msg~makeArray("0a"x)
    if d~getKind~toString == "ERROR" then errors~append(r)
    else warnings~append(r)
  end

/* Java counts UTF-16 units from 0; ooRexx counts bytes from 1 */
::method at
  expose map text
  use strict arg p
  if p < 0 then return 0
  if map == .nil then return p + 1
  if p + 1 > map~items then return text~length + 1
  return map[p + 1]

::method unitMap private
  use strict arg t
  m = .array~new
  p = 1; n = t~length
  do while p <= n
    b = t~subchar(p)~c2d
    m~append(p)
    select
      when b >= 240 then do; m~append(p); p = p + 4; end
      when b >= 224 then p = p + 3
      when b >= 192 then p = p + 2
      otherwise p = p + 1
    end
  end
  m~append(n + 1)
  return m

/* the members javac sees on a type: array of directories (kind, name, sig,
   static); empty when the type is unknown or a primitive */
::method members
  expose task
  use strict arg typeName
  out = .array~new
  base = typeName
  p = base~pos("<")
  if p > 0 then base = base~left(p - 1)
  if base == "" | base~pos("[") > 0 | base~pos("(") > 0 | .JavaWords~primitive(base) then return out
  el = task~getElements
  te = el~getTypeElement(base)
  if te == .nil then return out
  do m over el~getAllMembers(te)
    kind = m~getKind~toString
    if wordpos(kind, "METHOD FIELD ENUM_CONSTANT") = 0 then iterate
    mods = m~getModifiers~toString
    /* the source's own classes may use their private members */
    if base~left(5) == "java." | base~left(6) == "javax." then if mods~pos("private") > 0 | mods~pos("protected") > 0 then iterate
    d = .directory~new
    d["kind"] = kind
    d["name"] = m~getSimpleName~toString
    d["sig"] = m~toString
    d["static"] = mods~pos("static") > 0
    out~append(d)
  end
  return out

/* The JDK's public class names, read once from the running Java's own module
   image (java.* and javax.* exported packages; names only, nothing loaded). */
::class JavaIndex
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"
::method init class
  expose byName byUpper loaded
  byName = .directory~new; byUpper = .directory~new
  loaded = .false
  forward class (super)

::method load class
  expose byName byUpper loaded common
  if loaded then return
  common = .array~new
  packs = .bsf~new("java.util.TreeSet")
  do m over bsf.loadClass("java.lang.ModuleLayer")~boot~modules
    d = m~getDescriptor
    do x over d~exports
      if x~isQualified then iterate
      pk = x~source
      if pk~left(5) == "java." | pk~left(6) == "javax." then packs~add(pk)
    end
  end
  tools = bsf.loadClass("javax.tools.StandardLocation")
  kinds = bsf.loadClass("java.util.EnumSet")~of(bsf.loadClass("javax.tools.JavaFileObject$Kind")~valueOf("CLASS"))   -- ~CLASS would be the ooRexx method
  fm = bsf.loadClass("javax.tools.ToolProvider")~getSystemJavaCompiler~getStandardFileManager(.nil, .nil, .nil)
  do pk over packs
    do f over fm~list(tools~PLATFORM_CLASS_PATH, pk, kinds, .false)
      n = f~getName
      n = n~substr(n~lastPos("/") + 1)
      n = n~left(n~length - 6)
      if n~pos("$") > 0 | n~pos("-") > 0 then iterate
      if pk == "java.lang" | pk == "java.util" then common~append(n)
      if \byName~hasIndex(n) then byName[n] = .array~new
      byName[n]~append(pk || "." || n)
      u = n~upper
      if \byUpper~hasIndex(u) then byUpper[u] = .array~new
      byUpper[u]~append(pk || "." || n)
    end
  end
  fm~close
  loaded = .true

::method common class
  expose common
  return common

::method exact class
  expose byName
  use strict arg n
  if byName~hasIndex(n) then return byName[n]
  return .array~new

::method caseless class
  expose byUpper
  use strict arg n
  if byUpper~hasIndex(n~upper) then return byUpper[n~upper]
  return .array~new

::method items class
  expose byName
  return byName~items

::requires "JavaLex.cls"
