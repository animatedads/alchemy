/* P42hCSupport.cls -- what a C target needs so that the parser can read it.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), plan42-harvest chat,
 * 23 Dec 2026 (0.1-dev4).
 *
 * Why: of the 707 C files in the 12 pinned C targets, 408 gave parse errors
 * (12,525 errors) when read with the default include path: headers outside
 * the harvested scope, and headers a target's build generates.  After an
 * error the parser guesses (an undeclared function is "int f()"), and
 * Plan42 0.1-dev21 keeps raw everything a guess touches.  This class reads
 * data/c_support.json and gives, per target: more paths to check out
 * (headers only; never harvested), the include path, defines, the C
 * standard, and generated headers.
 *
 * Nothing from a target is run.  A generated header is written here, by the
 * recipe its kind names:
 *   text           the lines given in the support file
 *   version        #define VERSION "<first line of the from file>"
 *   musl-alltypes  musl's tools/mkalltypes.sed, done here: TYPEDEF, STRUCT
 *                  and UNION lines of the .in files become guarded
 *                  declarations; every other line is copied
 *   musl-syscall   the .in file, then each of its lines that holds __NR_
 *                  again with the first __NR_ as SYS_ (musl's Makefile)
 */
::class P42hCSupport public

::method module_version class
  return "0.1-dev4"
::method module_lastChanged class
  return "2026-12-23"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::attribute source get

::method init
  expose targets profiles source
  use strict arg path = ""
  targets = .directory~new
  profiles = .directory~new
  source = "none"
  if path == "" then return
  if \SysFileExists(path) then return
  doc = .P42hJson~parseFile(path)
  if doc~hasIndex("targets") then targets = doc["targets"]
  if doc~hasIndex("profiles") then profiles = doc["profiles"]
  source = path

/* The support of one target: its profile (use) with the target's own
 * entries added after it.  Every list is present, possibly empty. */
::method forTarget public
  expose targets profiles
  use strict arg id
  answer = .directory~new
  do key over .array~of("checkout", "include", "define", "args", "generate")
    answer[key] = .array~new
  end
  answer["std"] = ""
  answer["listed"] = .false
  if \targets~hasIndex(id) then return answer
  answer["listed"] = .true
  own = targets[id]
  layers = .array~new
  if own~hasIndex("use") then do
    name = own["use"]~string
    if profiles~hasIndex(name) then layers~append(profiles[name])
  end
  layers~append(own)
  do layer over layers
    do key over .array~of("checkout", "include", "define", "args", "generate")
      if layer~hasIndex(key) then do
        do item over layer[key]
          answer[key]~append(item)
        end
      end
    end
    if layer~hasIndex("std") then answer["std"] = layer["std"]~string
  end
  return answer

/* Paths to check out beside the scope. */
::method checkoutPaths public
  use strict arg id
  return self~forTarget(id)["checkout"]

/* Write the generated headers of a target into its checkout.  Returns one
 * line per header: what was written, or why it was not. */
::method prepare public
  use strict arg id, dir
  notes = .array~new
  do g over self~forTarget(id)["generate"]
    kind = g["kind"]~string
    to = dir || "/" || g["to"]~string
    inputs = .array~new
    missing = ""
    if g~hasIndex("from") then do
      do f over g["from"]
        p = dir || "/" || f~string
        if SysFileExists(p) then inputs~append(p)
        else missing = missing f~string
      end
    end
    if missing \== "" then do
      notes~append(g["to"]~string "not written: missing" missing~strip)
      iterate
    end
    lines = .nil
    select
      when kind == "text" then lines = self~textLines(g["text"])
      when kind == "version" then lines = self~versionLines(inputs)
      when kind == "musl-alltypes" then lines = self~muslAlltypes(inputs)
      when kind == "musl-syscall" then lines = self~muslSyscall(inputs)
      otherwise nop
    end
    if lines == .nil then do
      notes~append(g["to"]~string "not written: unknown kind" kind)
      iterate
    end
    .P42hShell~run("mkdir -p" .P42hShell~q(filespec("location", to)))
    .P42hShell~writeText(to, lines~makeString("L", "0A"x) || "0A"x)
    notes~append(g["to"]~string "written (" || kind || "," lines~items "lines)")
  end
  return notes

/* Arguments for c2plan42.py: the standard, parser arguments, the include
 * path (searched before the default path) and the defines. */
::method frontEndArgs public
  use strict arg id, dir
  s = self~forTarget(id)
  text = ""
  if s["std"] \== "" then text = text "--std" .P42hShell~q(s["std"])
  do a over s["args"]
    text = text .P42hShell~q("--clang-arg=" || a~string)
  end
  do i over s["include"]
    text = text "-I" .P42hShell~q(dir || "/" || i~string)
  end
  do d over s["define"]
    text = text "-D" .P42hShell~q(d~string)
  end
  return text~strip

::method textLines private
  use strict arg given
  lines = .array~new
  do line over given
    lines~append(line~string)
  end
  return lines

::method versionLines private
  use strict arg inputs
  lines = .array~new
  version = ""
  if inputs~items > 0 then do
    read = .P42hShell~readLines(inputs[1])
    if read~items > 0 then version = read[1]~strip
  end
  lines~append('#define VERSION "' || version~changeStr('"', "") || '"')
  return lines

/* musl's tools/mkalltypes.sed:
 *   TYPEDEF <type> <name>;      -> a typedef guarded by __NEED_<name>
 *   STRUCT <name> <body>;       -> a struct guarded by __NEED_struct_<name>
 *   UNION <name> <body>;        -> a union guarded by __NEED_union_<name> */
::method muslAlltypes private
  use strict arg inputs
  lines = .array~new
  do path over inputs
    do line over .P42hShell~readLines(path)
      done = .false
      if line~left(8) == "TYPEDEF " then do
        if line~right(1) == ";" then do
          body = line~substr(9, line~length - 9)
          cut = body~lastPos(" ")
          if cut > 0 then do
            name = body~substr(cut + 1)
            self~guarded(lines, name, "typedef" body~left(cut - 1) name || ";")
            done = .true
          end
        end
      end
      if \done then do
        keyword = ""
        if line~left(7) == "STRUCT " then keyword = "struct"
        if line~left(6) == "UNION " then keyword = "union"
        if keyword \== "" then do
          if line~right(1) == ";" then do
            rest = line~substr(keyword~length + 1)~strip("L")
            rest = rest~left(rest~length - 1)
            cut = rest~pos(" ")
            if cut > 0 then do
              name = rest~left(cut - 1)
              self~guarded(lines, keyword || "_" || name, keyword name rest~substr(cut + 1) || ";")
              done = .true
            end
          end
        end
      end
      if \done then lines~append(line)
    end
  end
  return lines

::method guarded private
  use strict arg lines, need, declaration
  lines~append("#if defined(__NEED_" || need || ") && !defined(__DEFINED_" || need || ")")
  lines~append(declaration)
  lines~append("#define __DEFINED_" || need)
  lines~append("#endif")
  lines~append("")

::method muslSyscall private
  use strict arg inputs
  lines = .array~new
  more = .array~new
  do path over inputs
    do line over .P42hShell~readLines(path)
      lines~append(line)
      at = line~pos("__NR_")
      if at > 0 then more~append(line~left(at - 1) || "SYS_" || line~substr(at + 5))
    end
  end
  do line over more
    lines~append(line)
  end
  return lines

::requires "P42hSupport.cls"
