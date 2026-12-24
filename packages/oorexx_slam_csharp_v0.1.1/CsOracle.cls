/* CsOracle.cls -- what is legal C#, asked of Microsoft's own compiler.
 *  Architecture: Tom Dyer ("we can actually check what is legal; think
 *    bsf4oorexx style").  Code: Claude (Opus 5.6), 2026-12-24.
 *  Bridge: oorexx_dotnet_alchemy v0.2.15 (ChatGPT; architecture Tom Dyer),
 *  used unchanged. Judge: Roslyn from the installed .NET SDK, in this process.
 *
 *  CsOracle~new([language [, implicit]])
 *    language  a C# version ("7.3", "12", "latest"); default "latest"
 *    implicit  .true: a project's implicit usings are in force, as in every
 *              project made since .NET 6; default .true
 *    check(text) -> CsReport
 *    types(name), typesCaseless(name) -> array of "Namespace.Name"
 *
 *  SAFETY. See judge/Judge.cs: text is parsed and bound, never emitted, so
 *  submitted code cannot run. Nothing is written to disk.
 */
::requires "CsLex.cls"
::requires "AlchemyDotNetObject.cls"

::routine clrBoot external "LIBRARY slam_clr_boot clrBoot"

/* AlchemyDotNetObject~init (v0.2.14 and v0.2.15) sends initMethodInterposition,
   which no class shipped with it defines; the message then reaches UNKNOWN and
   native code before the object has its handle, and the process ends. Defined
   here, and does nothing: this object is never interposed. */
::class CsJudgeObject subclass AlchemyDotNetObject
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"
::method initMethodInterposition
  return

::class CsOracle public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"
::constant limit 262144
::attribute language get
::attribute implicit get
::attribute checks get

::method init class
  expose judge index
  judge = .nil; index = .nil
  forward class (super)

/* the runtime and the judge: one for the process, started when first needed */
::method judge class
  expose judge
  if judge \== .nil then return judge
  root = self~sdkRoot
  if root == "" then raise syntax 93.900 array("no .NET SDK was found: set DOTNET_ROOT")
  fxr = self~newest(root || "/host/fxr")
  ref = self~newest(root || "/packs/Microsoft.NETCore.App.Ref")
  if fxr == "" | ref == "" then raise syntax 93.900 array("the .NET in" root "is a runtime, not an SDK: an SDK is needed")
  call SysFileTree ref || "/ref/net*", "R.", "DO"
  if r.0 = 0 then raise syntax 93.900 array("no reference assemblies under" ref)
  build = filespec("location", .context~package~name) || "build"
  if \SysFileExists(build || "/Slam.CSharp.Judge.dll") then raise syntax 93.900 array("the judge is not built: run build.sh")
  h = clrBoot(fxr || "/libhostfxr.so", build || "/Slam.CSharp.Judge.runtimeconfig.json", build || "/Slam.CSharp.Judge.dll", "Slam.CSharp.CSharpJudge, Slam.CSharp.Judge", "Boot", r.1)
  judge = .CsJudgeObject~new(h)
  return judge

::method sdkRoot class
  home = value("HOME", , "ENVIRONMENT")
  do d over .array~of(value("DOTNET_ROOT", , "ENVIRONMENT"), "/usr/share/dotnet", "/usr/lib/dotnet", "/usr/lib64/dotnet", "/usr/local/share/dotnet", "/opt/dotnet", home || "/.dotnet")
    if d == "" then iterate
    if SysIsFileDirectory(d || "/sdk") & SysIsFileDirectory(d || "/packs") then return d
  end
  return ""

::method newest class
  use strict arg dir
  call SysFileTree dir || "/*", "V.", "DO"
  best = ""; high = -1
  do i = 1 to v.0
    parse value filespec("name", v.i) with a "." b "." c "-" .
    if \a~datatype("W") | \b~datatype("W") | \c~datatype("W") then iterate
    k = a * 1000000 + b * 10000 + c
    if k > high then do; high = k; best = v.i; end
  end
  return best

/* "" or why C# cannot be judged here */
::method available class
  signal on syntax name no
  self~judge
  return ""
no:
  c = condition("O")
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then return c["ADDITIONAL"][1]~string
  return c["MESSAGE"]~string

::method init
  expose language implicit checks
  use strict arg language = "latest", implicit = .true
  checks = 0
  .CsOracle~judge

::method version
  parse value .CsOracle~judge~judgeVersion with roslyn "|" net
  return "Roslyn" roslyn "on .NET" net

::method check
  expose language implicit checks
  use strict arg text, usings = (implicit)
  if text~length > self~limit then raise syntax 93.900 array("source is over" self~limit "bytes")
  if text~pos("00"x) > 0 then raise syntax 93.900 array("source holds a NUL character")
  checks = checks + 1
  return .CsReport~new(text, .CsOracle~judge~judgeText(text, language, usings), language, usings)

::method index class
  expose index
  if index \== .nil then return index
  index = .directory~new
  index["exact"] = .directory~new; index["upper"] = .directory~new; index["spaces"] = .set~new
  do r over self~judge~judgeTypes~makeArray("1e"x)
    parse var r name "1f"x space "1f"x arity
    full = space || "." || name
    index["spaces"]~put(space)
    do k over .array~of("exact", "upper")
      n = name; if k == "upper" then n = name~upper
      d = index[k]
      if \d~hasIndex(n) then d[n] = .array~new
      if \d[n]~hasItem(full) then d[n]~append(full)
    end
  end
  return index

::method types
  use strict arg name
  d = .CsOracle~index["exact"]
  if d~hasIndex(name) then return d[name]
  return .array~new

::method typesCaseless
  use strict arg name
  d = .CsOracle~index["upper"]
  if d~hasIndex(name~upper) then return d[name~upper]
  return .array~new

::method namespaces
  return .CsOracle~index["spaces"]

/* One report. Positions are 1-based bytes in the text. */
::class CsReport public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"
::attribute errors get
::attribute warnings get
::attribute parseErrors get
::attribute topLevel get
::attribute ticket get
::attribute text get

::method init
  expose text ticket errors warnings parseErrors topLevel map back language usings
  use strict arg text, answer, language, usings
  errors = .array~new; warnings = .array~new
  map = .nil; back = .nil
  rows = answer~makeArray("1e"x)
  parse value rows[1] with ticket "1f"x parseErrors "1f"x topLevel
  if ticket == "BAD" then raise syntax 93.900 array(parseErrors)
  if text~verify(xrange("00"x, "7f"x)) > 0 then self~unitMap
  do i = 2 to rows~items
    parse value rows[i] with sev "1f"x code "1f"x s "1f"x e "1f"x msg
    r = .directory~new
    r["code"] = code; r["s"] = self~at(s); r["e"] = max(self~at(e), r["s"]); r["pos"] = r["s"]; r["msg"] = msg
    if sev == "E" then errors~append(r)
    else warnings~append(r)
  end

::method unitMap private
  expose text map back
  map = .array~new; back = .array~new(text~length + 1)
  p = 1; n = text~length
  do while p <= n
    b = text~subchar(p)~c2d
    select
      when b >= 240 then step = 4
      when b >= 224 then step = 3
      when b >= 192 then step = 2
      otherwise step = 1
    end
    do k = p to p + step - 1; back[k] = map~items; end
    map~append(p)
    if step = 4 then map~append(p)
    p = p + step
  end
  back[n + 1] = map~items
  map~append(n + 1)

::method at                      /* UTF-16 unit from 0 -> byte from 1 */
  expose map text
  use strict arg p
  if map == .nil then return p + 1
  if p + 1 > map~items then return text~length + 1
  return map[p + 1]

::method unit                    /* byte from 1 -> UTF-16 unit from 0 */
  expose back
  use strict arg p
  if back == .nil then return p - 1
  return back[min(p, back~last)]

/* the judge keeps only its latest views; an older one is made again */
::method hold private
  expose ticket text language usings
  if .CsOracle~judge~judgeHolds(ticket) == 1 then return
  parse value .CsOracle~judge~judgeText(text, language, usings) with ticket "1f"x .

/* what stands round the name at a byte position: Directory kind, type,
   static, s, e (the receiver's span), called, members (Directories name,
   kind, least, ext) */
::method members
  expose ticket
  use strict arg pos
  self~hold
  rows = .CsOracle~judge~judgeMembers(ticket, self~unit(pos))~makeArray("1e"x)
  d = .directory~new
  parse value rows[1] with k "1f"x t "1f"x st "1f"x s "1f"x e "1f"x called
  d["kind"] = k; d["type"] = t; d["static"] = (st = 1); d["s"] = self~at(s); d["e"] = self~at(e); d["called"] = (called = 1)
  list = .array~new
  do i = 2 to rows~items
    parse value rows[i] with n "1f"x mk "1f"x least "1f"x x
    m = .directory~new; m["name"] = n; m["kind"] = mk; m["least"] = least; m["ext"] = (x == "ext")
    list~append(m)
  end
  d["members"] = list
  return d

/* the expression filling a span: Directory kind, type, wanted, s, e */
::method expression
  expose ticket
  use strict arg s, e
  self~hold
  parse value .CsOracle~judge~judgeExpression(ticket, self~unit(s), self~unit(e)) with k "1f"x t "1f"x w "1f"x a "1f"x b "1e"x
  d = .directory~new
  d["kind"] = k; d["type"] = t; d["wanted"] = w; d["s"] = self~at(a); d["e"] = self~at(b)
  return d

/* typed facts about code that compiles: arrays of fields, positions as sent */
::method facts
  expose ticket
  self~hold
  out = .array~new
  do r over .CsOracle~judge~judgeFacts(ticket)~makeArray("1e"x)
    f = r~makeArray("1f"x)
    do i = f~items + 1 to 17; f[i] = ""; end     /* makeArray drops an empty last field */
    out~append(f)
  end
  return out
