/* RepairSectors.cls -- one door for the repair sectors.
 *  Architecture: Tom Dyer (fixing what LLMs write badly is a decision point,
 *    not a generation job).  Code: Claude (Opus 5.5), 2026-12-21.
 *
 *  repair(format, text) -> Directory: text, edits (code, line, what),
 *  hang_on ("" | AMBIGUOUS | INCOMPLETE | REFUSED), valid (1 when the input
 *  was already right). Formats: json, xml, edi (X12 and EDIFACT), jcl (z/OS
 *  job control; architecture Tom Dyer, code Claude, Fable 5.2), java (judged
 *  by the JDK's compiler through oorexx_slam_java, when that package, a JDK
 *  and BSF4ooRexx are on the node; door by Claude, Opus 5.6, the Java chat), code (or a language name: python, c, java, js ...).
 */
::requires "RepairJson.cls"
::requires "RepairXml.cls"
::requires "RepairEdi.cls"
::requires "RepairCode.cls"
::requires "RepairJcl.cls"

::class RepairSectors public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"

::method formats class
  return "json xml edi jcl java code"

::method repair class
  use strict arg format, text
  select
    when format~lower == "json" then return .JsonRepair~repair(text)
    when format~lower == "xml" then return .XmlRepair~repair(text)
    when format~lower == "edi" then return .EdiRepair~repair(text)
    when format~lower == "jcl" then return .JclRepair~repair(text)
    when format~lower == "java" then do
      /* oorexx_slam_java asks the JDK's own compiler, through BSF4ooRexx.
         A node without a JDK still gets the layout repair, and is told so. */
      j = self~java
      if j \== .nil then return j~repair(text)
      r = .CodeRepair~repair(text, format)
      if \r~hasIndex("warnings") then r["warnings"] = .array~new
      r["warnings"]~append(.RepairEdit~make("JAVA_NOT_CHECKED", 1, "layout only: no JDK, BSF4ooRexx or oorexx_slam_java on this node"))
      /* not compiled is not "right": the caller must not read valid as checked */
      if r["hang_on"] == "" then r["hang_on"] = "UNCHECKED"
      r["valid"] = 0
      return r
    end
    when format~lower == "code" then return .CodeRepair~repair(text)
    when .CodeRepair~family(format) \== "" & .CodeRepair~family(format) \== "other" then return .CodeRepair~repair(text, format)
    otherwise raise syntax 93.900 array("unknown repair format:" format "(formats:" self~formats || ")")
  end

/* the Java checker, loaded when first asked for; .nil where it cannot run */
::method java class
  expose java
  if \var("java") then do
    java = .nil
    signal on any name none
    p = .context~package~loadPackage("RepairJava.cls")
    java = p~findClass("JAVAREPAIR")~new
  end
none:
  return java

/* is the text already right? "" or the first error */
::method check class
  use strict arg format, text
  select
    when format~lower == "json" then return .JsonStrict~check(text)
    when format~lower == "xml" then return .XmlStrict~check(text)
    when format~lower == "edi" then return .EdiRepair~check(text)
    when format~lower == "jcl" then return .JclRepair~check(text)
    when format~lower == "java" then do
      j = self~java
      if j == .nil then return "not checked: no JDK, BSF4ooRexx or oorexx_slam_java on this node"
      return j~check(text)
    end
    when format~lower == "code" then do
      r = .CodeRepair~repair(text)
      if r["edits"]~items = 0 then return ""
      return r["edits"][1]["what"]
    end
    otherwise raise syntax 93.900 array("unknown repair format:" format)
  end


/* two texts the same by meaning: JCL by statements, JSON by value, XML by markup with
   whitespace between tags ignored, EDI by segments, code by tokens */
::class RepairSame public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"

::method same class
  use strict arg format, a, b
  f = format~lower
  select
    when f == "json" then do
      ca = .JsonStrict~canonical(a)
      cb = .JsonStrict~canonical(b)
      return ca \== .nil & ca == cb
    end
    when f == "xml" then return self~xmlShape(a) == self~xmlShape(b) & .XmlStrict~check(a) == ""
    when f == "edi" then return self~segments(a) == self~segments(b) & .EdiRepair~check(a) == ""
    when f == "jcl" then return .JclRepair~shape(a) == .JclRepair~shape(b) & .JclRepair~check(a) == ""
    otherwise do
      fam = .CodeRepair~family(f)
      if fam == "" then fam = .CodeRepair~detect(a)
      return .CodeTokens~list(self~unfence(a), fam) == .CodeTokens~list(self~unfence(b), fam)
    end
  end

::method xmlShape class
  use strict arg t
  s = t~strip(, " " || "090a0d"x)
  out = ""
  do while s \== ""
    p = s~pos(">")
    if p = 0 then return out || s
    piece = s~left(p)
    s = s~substr(p + 1)
    q = s~pos("<")
    if q = 0 then do
      out = out || piece || s~strip(, " " || "090a0d"x)
      leave
    end
    between = s~left(q - 1)
    if between~verify(" " || "090a0d"x) = 0 then between = ""
    out = out || piece || between
    s = s~substr(q)
  end
  return out

::method segments class
  use strict arg t
  return t~changeStr("0d"x, "")~changeStr("0a"x, "")~strip

::method unfence class
  use strict arg t
  s = t~strip(, " " || "090a0d"x)
  if s~left(3) \== "```" then return t
  nl = s~pos("0a"x)
  e = s~lastPos("```")
  if nl = 0 | e <= nl then return t
  return s~substr(nl + 1, e - nl - 1)
