/* ExecEngine.cls -- REXX for TSO without an MVS: Check only.  ooRexx, which is
   here anyway, reads the exec as classic REXX and runs nothing of it; what is
   ooRexx and not REXX for TSO is refused first.
   Run is not offered: a host command of an exec would go to this computer's
   shell.  Os3Engine.cls runs it where it belongs.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).                         */

::requires "RpgEngine.cls"
::requires "ExecLanguage.cls"

::class ExecEngine public subclass RpgEngine
::method id
  return "exec-check"
::method languages
  return "exec"
::method title
  return "REXX check without MVS"
::method unavailable
  return ""
::method run
  use strict arg unit, limit = 0, workstation = .nil
  r = self~check(unit); if r~status \== "OK" then return r
  r = .RpgResult~new("UNAVAILABLE"); r~message = "it only checks.  An exec runs on AlchemyOS3xx, as its commands are for TSO: set its folders, or Punch the deck."
  return r
::method check
  use strict arg unit
  r = execHabits(unit); if r \== .nil then return r
  do m over unit~members
    c = self~parsed(m[1], m[3])
    if c \== .nil then do
      line = 0; if c~position~datatype("W") then line = c~position
      words = c~message; if words == .nil then words = c~errorText
      return self~refused(m[1], line, "ERROR" c~code~word(1)~makeArray(".")[1], words)
    end
  end
  return .RpgResult~new("OK")
::method parsed private                    -- .nil, or what ooRexx says is wrong
  use strict arg name, text
  lines = .array~new; state = ""
  do l over execPlain(text)
    scan = execScan(l, state); state = scan[2]
    do t over scan[1]; if t[1] == "W" then l = l~overlay(l~substr(t[2], t[3])~translate("___", "#@$"), t[2]); end    -- (letters of a name here, not in ooRexx)
    lines~append(l)
  end
  signal on syntax name wrong
  r = .Routine~new(name, lines)
  return .nil
wrong:
  return condition("O")
::method refused private
  use strict arg member, line, code, message
  r = .RpgResult~new("REFUSED"); r~member = member; r~line = line; r~code = code; r~message = message
  return r

/* what REXX for TSO would take, but for something else than was meant: an RpgResult, or .nil */
::routine execHabits public
  use strict arg unit
  do m over unit~members
    do s over execSlips(m[3])
      if s[3]~left(3) \== "OO_" & wordpos(s[3], "TAB STRING COMMENT") = 0 then iterate
      r = .RpgResult~new("REFUSED"); r~member = m[1]; r~line = s[5]; r~code = s[3]; r~message = s[4]
      return r
    end
  end
  return .nil

/* the lines as they go to MVS: the not sign of a PC keyboard as \, outside strings and comments */
::routine execPlain public
  use strict arg text
  out = .array~new; state = ""
  do l over text~changeStr("0d"x, "")~makeArray("0a"x)
    plain = l~changeStr("c2ac"x, "\")~changeStr("ac"x, "\")
    if plain == l then do; state = execScan(l, state)[2]; out~append(l); iterate; end
    scan = execScan(l, state); new = ""; at = 1
    do t over scan[1]
      if t[1] \== "C" & t[1] \== "S" then iterate
      new = new || l~substr(at, t[2] - at)~changeStr("c2ac"x, "\")~changeStr("ac"x, "\") || l~substr(t[2], t[3]); at = t[2] + t[3]
    end
    state = scan[2]; out~append(new || l~substr(at)~changeStr("c2ac"x, "\")~changeStr("ac"x, "\"))
  end
  return out
