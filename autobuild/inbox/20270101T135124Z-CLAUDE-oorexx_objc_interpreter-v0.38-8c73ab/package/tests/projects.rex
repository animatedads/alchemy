/* projects.rex -- programs of several files: folders in tests/projects do what the
 *  compiled ones do; those in tests/projects_bad say what EXPECT holds: code, file, line.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-25. */
parse source . . me; here = me~left(me~lastPos("/")); good = 0; n = 0
call SysFileTree here"projects/*", "d.", "DO"
do i = 1 to d.0
  n = n + 1; name = d.i~substr(d.i~lastPos("/") + 1); r = .OcEngine~new~run(gather(.array~of(d.i)))
  out = r["output"]; do l over r["log"]; out = out || l || "0a"x; end
  f = here"projects/"name".expected"; want = charin(f, 1, chars(f)); call stream f, "c", "close"
  if out == want & r["outcome"] == "RETURN" then good = good + 1; else say "WRONG" name r["outcome"] r["what"]
end
call SysFileTree here"projects_bad/*", "d.", "DO"
do i = 1 to d.0
  n = n + 1; name = d.i~substr(d.i~lastPos("/") + 1); s = gather(.array~of(d.i)); r = .OcEngine~new~run(s)
  want = linein(d.i"/EXPECT"); call stream d.i"/EXPECT", "c", "close"; got = .array~new
  if r["outcome"] == "REFUSE" then do; p = .OcProject~place(s, r["line"]); got~append(r["code"] p[1] p[2]); end
  do x over r["notes"]; p = .OcProject~place(s, x[2]); got~append("NOTE" x[1] p[1] p[2]); end
  if got~hasItem(want) then good = good + 1; else say "WRONG" name "wanted" want "and got" got~toString("L", "; ") r["what"]
end
say good "of" n "projects right"; exit good \= n
::requires "OcEngine.cls"
::requires "../bin/files.cls"
