/* cagebox.rex MATCH ROOT BOX - one match in a sealed process. Requests come as BOX/req.json, answers go to BOX/ans.json, each put there by a rename.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  It holds no key and has no way out. */
parse arg file root box .
d = .Door~new(file, root); call put box"/ready", d~job
do forever
  do while \SysIsFile(box"/req.json"); call SysSleep 0.05; if SysIsFile(box"/stop") then exit 0; end
  s = .stream~new(box"/req.json"); t = s~charIn(1, s~chars); s~close; call SysFileDelete box"/req.json"; r = .json~new~fromJSON(t); a = .directory~new
  select case r["do"]
    when "call" then a["text"] = .JsonString~new(d~call(r["name"], r["input"]))
    when "judge" then do; a["score"] = .JsonString~new(d~match~judge); a["lines"] = d~match~lines; a["calls"] = d~calls; end
    otherwise a["text"] = "?"
  end
  call put box"/ans.json", .json~new~toJSON(a)
end
put: procedure; parse arg f, t; s = .stream~new(f".tmp"); s~open("write replace"); s~charOut(t); s~close; address system "mv" f".tmp" f; return
::requires "Door.cls"
::requires "json.cls"
