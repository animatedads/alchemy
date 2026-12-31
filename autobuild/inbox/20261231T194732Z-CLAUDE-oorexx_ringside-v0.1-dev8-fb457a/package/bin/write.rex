/* write.rex TARGETFILE BOOK LINES [CHECK] - plays lines of tool calls (JSON, one a line) as a writer would send them.  Claude (Opus 5.6)
   With the word CHECK in place of LINES the book is only done again, for a new version of the product; with INORDER all tasks are done one after the other on one product (INORDER TITLE: the task by which a reader leaves the product, dev8). */
parse arg tf bf lines leave; leave = leave~strip
d = .RsTargets~read(tf); folder = SysTempFileName("/tmp/ringside.??????"); call SysMkDir folder; target = .RsTargets~make(d, folder)
if lines == "INORDER" then do; book = .RsBook~load(bf); w = .RsWriter~new(target, book, "", d["secret"]); o = w~call("inorder", .directory~of(.array~of("leave", leave))); say o; book~save(bf); exit o~pos("ONLY ON") > 0 | o~abbrev("REFUSED"); end
if lines == "CHECK" then do; book = .RsBook~load(bf); w = .RsWriter~new(target, book, "", d["secret"]); o = w~call("check", .directory~new); say o; book~save(bf); exit o~pos("FAILED") > 0; end
book = .RsBook~new(d["name"], d["title"], d["reader"]); w = .RsWriter~new(target, book, bf".journal", d["secret"])
s = .stream~new(lines); s~open("read"); show = value("RS_SHOW", , "ENVIRONMENT") \== ""
do while s~lines > 0
  l = s~lineIn; if l~strip == "" then iterate; a = .json~new~fromJSON(l); say "->" l~left(150)~strip; o = w~call(a["tool"], a)
  if show then say o; else do; o = o~makeArray("0a"x); if a["tool"] == "gaps" | a["tool"] == "check" | a["tool"] == "claims" then do x over o; say "  " x; end; else if o~items > 0 then say "  " o[1]~left(220)~strip; end
end
s~close; book~save(bf)
::requires "RsTargets.cls"
::requires "RsWriter.cls"
::requires "json.cls"
