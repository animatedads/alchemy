/* desk.rex TARGETFILE BOOK BOX - the writer's desk: product and tools in one process that needs no network and holds no key.
   Orders come as BOX/req.json, answers go to BOX/ans.json, each put there by a rename (as in Steel Cage).  Architecture: Tom Dyer.  Claude (Opus 5.6) */
parse arg tf bf box .
d = .RsTargets~read(tf); folder = SysTempFileName("/tmp/ringside.??????"); call SysMkDir folder; t = .RsTargets~make(d, folder)
if SysIsFile(bf) then book = .RsBook~load(bf); else book = .RsBook~new(d["name"], d["title"], d["reader"])
w = .RsWriter~new(t, book, bf".journal", d["secret"]); call put box"/ready", "ready"
do forever
  do while \SysIsFile(box"/req.json"); call SysSleep 0.05; if SysIsFile(box"/stop") then exit 0; end
  s = .stream~new(box"/req.json"); q = s~charIn(1, s~chars); s~close; call SysFileDelete box"/req.json"
  r = .json~new~fromJSON(q); a = .directory~new; a["text"] = .JsonString~new(order(w, r)); book~save(bf); call put box"/ans.json", .json~new~toJSON(a)
end
/* a fault of the product or of this program is an answer, never the end of the desk; the cause goes to the operator's log */
order: procedure; use arg w, r; signal on syntax; return w~call(r["name"], r["input"])
syntax: c = condition("O"); say date("I") time() "FAULT" c~code; if c~traceBack \== .nil then do l over c~traceBack; say l; end; return "REFUSED FAULT: this could not be done, and the operator has been told. Do it another way."
put: procedure; parse arg f, t; s = .stream~new(f".tmp"); s~open("write replace"); s~charOut(t); s~close; address system "mv" f".tmp" f; return
::requires "RsTargets.cls"
::requires "RsWriter.cls"
::requires "json.cls"
