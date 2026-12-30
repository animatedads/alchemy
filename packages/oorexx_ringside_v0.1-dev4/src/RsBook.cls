/* RsBook.cls - the manual: what was done, what was seen, and what a reader needs to know. One neutral file; others make pages of it.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "json.cls"
::class RsBook public
::attribute title
::attribute product
::attribute reader
::attribute checked
::attribute topics get
::method init; expose topics; use strict arg product, title = "", reader = ""; self~product = product; self~title = title; self~reader = reader; self~checked = ""; topics = .array~new
::method topic; expose topics; use strict arg title; do t over topics; if t["title"]~caselessEquals(title) then return t; end; return .nil
::method put
  expose topics
  use strict arg t
  do i = 1 to topics~items; if topics[i]["title"]~caselessEquals(t["title"]) then do; topics[i] = t; return; end; end
  topics~append(t)
::method text
  expose topics
  d = .directory~new; d["schema"] = "ringside.book/1"; d["product"] = self~product; d["title"] = self~title; d["reader"] = self~reader; d["checked"] = self~checked; d["topics"] = topics
  return .json~new~toJSON(d)
::method save; use strict arg file; s = .stream~new(file".new"); s~open("write replace"); s~charOut(self~text); s~close; if .File~new(file)~exists then call SysFileDelete file; if SysFileMove(file".new", file) \= 0 then raise syntax 93.900 array("the book could not be written:" file)
::method load class
  use strict arg file; s = .stream~new(file); s~open("read"); d = .json~new~fromJSON(s~charIn(1, s~chars)); s~close
  b = self~new(d["product"], d["title"], d["reader"]); b~checked = d["checked"]; do t over d["topics"]; b~put(t); end; return b
