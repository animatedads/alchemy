/* OcProject.cls -- several files as one source text, and back from a line of
 *  that text to the file and its own line. Nothing but texts in and out: a
 *  parent that hands work to a µMI can load this class alone.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-25.
 *
 *  p = .OcProject~new; p~add("Dog.h", text); p~add("Dog.m", text); p~source
 *  Before each file stands the line  #pragma rexxmas file NAME . Files that end
 *  in .h and its like are read where they are imported; every other one is
 *  compiled by itself, as a compiler does, and all are one program.
 *  .OcProject~line(source, name, line) is the way back.
 *  .OcProject~place(source, line) answers name, line; for one file "" and line.
 */
::options digits 60
::class OcProject public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-26"
::constant mark "#pragma rexxmas file "
::method init unguarded
  expose names texts
  names = .array~new; texts = .array~new
::method add unguarded
  expose names texts
  use strict arg name, text
  if name~strip == "" | name~pos("0a"x) > 0 then raise syntax 88.900 array("a file needs a name on one line")
  if names~hasItem(name) then raise syntax 88.900 array("two files are called" name)
  names~append(name); texts~append(text)
::method items unguarded
  expose names
  return names~items
::method source unguarded
  expose names texts
  b = .mutableBuffer~new
  do i = 1 to names~items
    t = texts[i]~changeStr("0d0a"x, "0a"x); if t~right(1) \== "0a"x then t = t || "0a"x
    b~append(self~mark || names[i] || "0a"x || t)
  end
  return b~string
/* arrays of name, the line of its mark, text; none for a text that is one file */
::method files class unguarded
  use strict arg source
  l = .array~new; mark = .OcProject~new~mark; nl = "0a"x
  if \source~startsWith(mark) then return l
  p = 1; line = 1
  do while p > 0
    q = source~pos(nl, p); name = source~substr(p + mark~length, q - p - mark~length)~strip
    next = source~pos(nl || mark, q); if next = 0 then t = source~substr(q + 1); else t = source~substr(q + 1, next - q)
    l~append(.array~of(name, line, t)); line = line + 1 + t~countStr(nl)
    if next = 0 then leave; p = next + 1
  end
  return l
::method place class unguarded
  use strict arg source, line
  a = .array~of("", line)
  do f over self~files(source); if f[2] >= line then leave; a = .array~of(f[1], line - f[2]); end
  return a
/* back: the line of the whole text for a line of one file; 0 when there is none */
::method line class unguarded
  use strict arg source, name, line
  do f over self~files(source)
    if f[1] == name | f[1]~right(name~length + 1) == "/" || name then if line <= f[3]~countStr("0a"x) then return f[2] + line
  end
  return 0
/* words of the interpreter that say "line 12", with the file named */
::method words class unguarded
  use strict arg source, text
  if \source~startsWith(.OcProject~new~mark) | text~pos("line") = 0 then return text
  w = text~makeArray(" ")
  do i = 2 to w~items
    if w[i - 1]~right(4) \== "line" & w[i - 1] \== "lines" & \(i > 3 & w[i - 1] == "and") then iterate
    n = w[i]; e = n~verify("0123456789"); if e = 0 then e = n~length + 1; if e = 1 then iterate
    if w[i - 1] == "and" then if w[i - 3] \== "lines" then iterate
    a = self~place(source, n~left(e - 1)); if a[1] \== "" then w[i] = a[2] "of" a[1] || n~substr(e)
  end
  return w~toString("L", " ")
