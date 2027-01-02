/* files.cls -- the files of a program from a disk, as one source text.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-25.
 *  gather(array of files and folders): a folder gives every .h .m .c and the
 *  like in it and below. Of a single file the headers that it imports are
 *  looked up beside it, and to each header its .m or .c. A single file that
 *  imports nothing of the kind stays as it is.
 */
::routine gather public
  use strict arg given
  l = .array~new; whole = .false
  do g over given
    g = g~changeStr("\", "/"); if SysIsFileDirectory(g) then do; whole = .true; do while g~right(1) == "/"; g = g~left(g~length - 1); end; call SysFileTree g || "/*", "t.", "FOS"; n = .array~new; do i = 1 to t.0; if kind(t.i) \== "" then n~append(t.i~changeStr("\", "/")); end; l~appendAll(n~sort); end
    else if SysFileExists(g) then l~append(g); else raise syntax 88.900 array("there is no" g)
  end
  if l~items = 0 then raise syntax 88.900 array("no source is there")
  if given~items = 1 & \whole then do
    i = 0
    do while i < l~items
      i = i + 1; dir = l[i]~left(l[i]~lastPos("/"))
      do x over text(l[i])~makeArray("0a"x)
        x = x~strip; if x~left(1) \== "#" then iterate; x = x~substr(2)~strip; if wordpos(x~word(1), "import include") = 0 then iterate
        parse var x '"' name '"'; if name == "" then iterate; f = dir || name; if \SysFileExists(f) then iterate
        if \l~hasItem(f) then l~append(f)
        b = f~left(f~lastPos(".")); do e over .array~of("m", "c"); if SysFileExists(b || e) & \l~hasItem(b || e) then l~append(b || e); end
      end
    end
    if l~items = 1 then return text(l[1])
  end
  /* names without what all have before them */
  cut = l[1]~lastPos("/"); do f over l; do while f~left(cut) \== l[1]~left(cut); cut = l[1]~left(cut - 1)~lastPos("/"); end; end
  p = .OcProject~new; do f over l; p~add(f~substr(cut + 1), text(f)); end
  return p~source
::routine kind
  use strict arg f
  e = f~substr(f~lastPos(".") + 1)~lower; if wordpos(e, "h m c pch def inc") = 0 | f~pos("/.") > 0 then return ""; return e
::routine text
  use strict arg f
  t = charin(f, 1, chars(f)); call stream f, "c", "close"; return t
::requires "OcProject.cls"
