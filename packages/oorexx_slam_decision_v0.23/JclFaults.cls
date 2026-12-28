/* JclFaults.cls -- put one fault into a right JCL deck, for the tests and
 *  for the JES oracle.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2;
 *  moved to its own file by Claude, Opus 5.6), 2026-12-21.
 *  jclDamage(fault, cards, roles, i) -> the cards with the fault at card i,
 *  or .nil when that fault does not apply there.
 */
::class JclFaults public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"
::method kinds class
  return "lower indent noslash col25 blank nocomma tab blankline catalog dquote fence endcomma ccomment name3"

/* one fault at card i, or .nil when the fault does not apply there */
::routine jclDamage public
  use strict arg fault, L, roles, i
  line = L[i]
  role = roles[i]
  nextRole = ""
  if i < L~items then nextRole = roles[i + 1]
  /* a card after in-stream data with no delimiter: a fault there is data */
  if i > 1 then if roles[i - 1] == "D" & wordpos(fault, "indent blankline") > 0 then return .nil
  new = .nil
  code = line~left(71)~strip("T")
  plain = (line~pos("'") = 0 & line~length <= 71)
  select
    when fault == "lower" then do
      if (role == "S" | role == "C") & plain & line~pos("PARM") = 0 & line~pos(" SET ") = 0 & line~pos(" IF ") = 0 & line~pos("PATH") = 0 then new = line~lower
      if new == line then new = .nil
    end
    when fault == "indent" then if pos(role, "SCK") > 0 & line~length <= 69 then new = "  " || line
    when fault == "noslash" then if role == "C" & line~length <= 71 then new = "  " || line~substr(3)
    when fault == "col25" then if role == "C" & line~length <= 71 then do
      t = line~substr(3)~strip("L")
      if t~length <= 47 then new = "//" || copies(" ", 22) || t
    end
    when fault == "blank" then if (role == "S" | role == "C") & plain & line~pos(" IF ") = 0 then do
      p = line~pos(",DISP=")
      if p = 0 then p = line~pos(",UNIT=")
      if p = 0 then p = line~pos(",SPACE=")
      if p > 0 & line~length <= 70 then new = line~left(p) || " " || line~substr(p + 1)
    end
    when fault == "nocomma" then if nextRole == "C" & line~length <= 71 & (role == "S" | role == "C") then do
      f = jclComma(line)
      if f > 0 then new = line~left(f - 1) || line~substr(f + 1)
    end
    when fault == "tab" then if role == "S" & plain & line~pos(" EXEC ") > 0 then new = line~left(line~pos(" EXEC ") - 1) || "09"x || line~substr(line~pos(" EXEC ") + 1)
    when fault == "blankline" then if role == "S" then do
      new = .array~new
      do k = 1 to L~items
        if k = i then new~append("")
        new~append(L[k])
      end
      return new
    end
    when fault == "catalog" then if (role == "S" | role == "C") & line~pos(",CATLG") > 0 & line~length <= 68 then new = line~changeStr(",CATLG", ",CATALOG")
    when fault == "dquote" then if (role == "S" | role == "C") & line~countStr("'") = 2 & line~pos('"') = 0 & line~length <= 71 then new = line~changeStr("'", '"')
    when fault == "fence" then do
      new = .array~of("Here is the job:", "", "```jcl")
      do x over L
        new~append(x)
      end
      new~append("```")
      new~append("It runs the steps in order.")
      return new
    end
    when fault == "endcomma" then if (role == "S" | role == "C") & nextRole == "S" & plain & line~right(1) \== "," & line~pos(" IF ") = 0 & line~pos(" ELSE") = 0 & line~pos(" ENDIF") = 0 & line~pos(" PEND") = 0 & line~words >= 3 & line~pos("DD *") = 0 & line~pos("DD DATA") = 0 then do
      if line~words = 3 | role == "C" then new = line || ","
    end
    when fault == "ccomment" then if role == "K" & line~length <= 60 & line~length > 4 then new = "/*" line~substr(4)~strip "*/"
    when fault == "name3" then if role == "S" & line~left(3) == "// " then do
      w = line~substr(3)~word(1)
      if wordpos(w, "IF ELSE ENDIF PEND SET INCLUDE JCLLIB") > 0 then new = "//" || line~substr(3)~strip("L")
    end
    otherwise nop
  end
  if new == .nil then return .nil
  out = .array~new
  do k = 1 to L~items
    if k = i then out~append(new)
    else out~append(L[k])
  end
  return out

/* the column of the comma that ends the operands on this card, or 0 */
::routine jclComma
  use strict arg line
  q = .false
  started = .false
  w = 0
  do k = 3 to line~length
    c = line~subChar(k)
    if c == "'" then q = \q
    if c == " " & \q then do
      if line~subChar(k - 1) == "," then return k - 1
    end
  end
  if line~right(1) == "," & \q then return line~length
  return 0

