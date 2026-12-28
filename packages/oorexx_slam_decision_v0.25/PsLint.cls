/* PsLint.cls -- PowerShell that is legal and does not do what it says.
 * Architecture: Tom Dyer (his test line has the fault).  Suggested by the
 * Java chat, REQ-00013779.  Code: Claude (Opus 5.6), 2026-12-22.
 *
 * PsLint~warnings(script) -> Array of texts. Nothing is run.
 * One rule so far: > and < are not comparisons in PowerShell. > writes a
 * file, so { $_.Length > 5 } is always empty output, the filter passes
 * nothing, and a file named 5 appears. -gt is meant.
 */
::requires "PsParse.cls"

::class PsLint public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-22"

::method warnings class
  use strict arg script
  out = .array~new
  signal on syntax name unread
  tree = .PsParser~new(script)~parseScript
  self~walk(tree, "", out)
unread:
  return out

/* where: "" or the place that wants a condition */
::method walk class private
  use strict arg node, where, out
  if \node~isA(.Array) then return
  if node~items = 0 then return
  kind = node[1]
  if \kind~isA(.String) then kind = ""
  select
    when kind == "pipe" & node~items >= 2 then do
      if where \== "" & node~hasIndex(3) then self~redirect(node[3], where, out)
      do e over node[2]
        self~walk(e, "", out)
      end
    end
    when kind == "cmd" then do
      inner = ""
      if node[2]~isA(.String) then if wordpos(node[2]~lower, "where-object where ?") > 0 then inner = "Where-Object"
      do a over node[3]
        v = a[a~items]
        if a[1] == "par" then if a~hasIndex(3) then v = a[3]; else v = .nil
        if v \== .nil then self~walk(v, inner, out)
      end
    end
    when kind == "block" then do
      do s over node[2]
        self~walk(s, where, out)
      end
    end
    when kind == "if" then do
      do c over node[2]
        self~all(c[1], "if", out)
        self~walk(c[2], "", out)
      end
      if node~hasIndex(3) then self~walk(node[3], "", out)
    end
    when kind == "while" then do
      self~all(node[2], "while", out)
      self~walk(node[3], "", out)
    end
    when kind == "for" then do
      if node~hasIndex(3) then self~walk(node[3], "for", out)
      self~walk(node[5], "", out)
    end
    otherwise do x over node
      self~walk(x, "", out)
    end
  end

::method all class private
  use strict arg stmts, where, out
  do s over stmts
    self~walk(s, where, out)
  end

::method redirect class private
  use strict arg redir, where, out
  if \redir~isA(.Array) then return
  if redir[1] \== ">" & redir[1] \== ">>" then return
  t = redir[2]
  shown = "a value"
  if t~isA(.Array) then select
    when t[1] == "var" then do
      if t[2]~lower == "null" then return
      shown = "$" || t[2]
    end
    when t[1] == "str" then do
      shown = t[2]
      /* a name with a folder or a letter extension was meant as a file */
      if shown~pos("\") > 0 | shown~pos("/") > 0 then return
      if shown~pos(".") > 0 then if \shown~dataType("N") then return
    end
    when t[1] == "num" then shown = t[2]~v
    otherwise nop
  end
  out~append("in" where "the" redir[1] "writes to a file ("shown") and compares nothing: use -gt")
