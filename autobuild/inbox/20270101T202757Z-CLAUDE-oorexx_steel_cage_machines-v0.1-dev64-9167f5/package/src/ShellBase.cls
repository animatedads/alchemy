/* ShellBase.cls -- helpers every part of SLAM's virtual bash shares:
 * path parts, byte-order sorting (LC_ALL=C) and shell pattern matching.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 2026-12-21.
 * Kept in its own package so the shell packages require each other in one
 * direction only (ooRexx refuses circular ::requires).
 */

::class ShellPath public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-21"

::method parentOf class
  use strict arg p
  if p == "/" then return "/"
  k = p~lastPos("/")
  if k <= 1 then return "/"
  return p~left(k - 1)

::method baseOf class
  use strict arg p
  if p == "/" then return "/"
  return p~substr(p~lastPos("/") + 1)

::method sortC class
  use strict arg items
  a = items~copy
  /* insertion sort with byte comparison: LC_ALL=C order */
  do i = 2 to a~items
    v = a[i]; j = i - 1
    do while j >= 1
      if \(a[j] >> v) then leave
      a[j + 1] = a[j]; j = j - 1
    end
    a[j + 1] = v
  end
  return a

::method escapeGlob class
  use strict arg s
  out = ""
  do i = 1 to s~length
    c = s~substr(i, 1)
    if pos(c, "*?[]\") > 0 then out = out || "\"
    out = out || c
  end
  return out

::method hasGlob class
  use strict arg s
  i = 1
  do while i <= s~length
    c = s~substr(i, 1)
    if c == "\" then do; i = i + 2; iterate; end
    if pos(c, "*?[") > 0 then return .true
    i = i + 1
  end
  return .false

::method unescape class
  use strict arg s
  out = ""; i = 1
  do while i <= s~length
    c = s~substr(i, 1)
    if c == "\", i < s~length then do; out = out || s~substr(i + 1, 1); i = i + 2; iterate; end
    out = out || c; i = i + 1
  end
  return out

/* shell pattern match: * ? [set] [!set] and backslash escapes */
::method match class
  use strict arg pat, str
  return .ShellPath~matchAt(pat, 1, str, 1)

::method lettersOf class                  /* the letters of [:name:] */
  use strict arg name
  select
    when name == "alpha" then return xrange("A", "Z") || xrange("a", "z")
    when name == "digit" then return "0123456789"
    when name == "alnum" then return xrange("A", "Z") || xrange("a", "z") || "0123456789"
    when name == "upper" then return xrange("A", "Z")
    when name == "lower" then return xrange("a", "z")
    when name == "space" then return "20090a0b0c0d"x
    when name == "blank" then return "2009"x
    when name == "punct" then return xrange("21"x, "2f"x) || xrange("3a"x, "40"x) || xrange("5b"x, "60"x) || xrange("7b"x, "7e"x)
    when name == "xdigit" then return "0123456789ABCDEFabcdef"
    when name == "cntrl" then return xrange("00"x, "1f"x) || "7f"x
    when name == "print" then return xrange("20"x, "7e"x)
    when name == "graph" then return xrange("21"x, "7e"x)
    otherwise return .nil
  end

::method matchAt class
  use strict arg pat, pi, str, si
  do forever
    if pi > pat~length then return si > str~length
    c = pat~substr(pi, 1)
    select
      when c == "*" then do
        do while pat~substr(pi + 1, 1) == "*"; pi = pi + 1; end
        if pi = pat~length then return .true
        do k = si to str~length + 1
          if .ShellPath~matchAt(pat, pi + 1, str, k) then return .true
        end
        return .false
      end
      when c == "?" then do
        if si > str~length then return .false
        pi = pi + 1; si = si + 1
      end
      when c == "[" then do
        if si > str~length then return .false
        j = pi + 1
        neg = .false
        if pos(pat~substr(j, 1), "!^") > 0 then do; neg = .true; j = j + 1; end
        set = ""; first = .true
        do while j <= pat~length
          d = pat~substr(j, 1)
          if d == "]", \first then leave
          first = .false
          if pat~substr(j, 2) == "[:" then do
            e = pat~pos(":]", j + 2); w = .nil; if e > 0 then w = .ShellPath~lettersOf(pat~substr(j + 2, e - j - 2))
            if w \== .nil then do; set = set || w; j = e + 2; iterate; end
          end
          if d == "\", j < pat~length then do; set = set || pat~substr(j + 1, 1); j = j + 2; iterate; end
          if pat~substr(j + 1, 1) == "-", j + 2 <= pat~length, pat~substr(j + 2, 1) \== "]" then do
            lo = pat~substr(j, 1); hi = pat~substr(j + 2, 1)
            do x = c2d(lo) to c2d(hi); set = set || d2c(x); end
            j = j + 3; iterate
          end
          set = set || d; j = j + 1
        end
        if j > pat~length then do          /* no closing ]: a literal [ */
          if str~substr(si, 1) \== "[" then return .false
          pi = pi + 1; si = si + 1; iterate
        end
        hit = pos(str~substr(si, 1), set) > 0
        if hit == neg then return .false
        pi = j + 1; si = si + 1
      end
      when c == "\" then do
        if si > str~length then return .false
        if str~substr(si, 1) \== pat~substr(pi + 1, 1) then return .false
        pi = pi + 2; si = si + 1
      end
      otherwise do
        if si > str~length then return .false
        if str~substr(si, 1) \== c then return .false
        pi = pi + 1; si = si + 1
      end
    end
  end

