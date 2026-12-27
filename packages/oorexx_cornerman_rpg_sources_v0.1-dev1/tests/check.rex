/* check.rex - the sources are all there and as they were.  Claude (Opus 5.6) */
parse source . . me; root = me~left(me~lastPos("/") - 1)"/.."; bad = 0; n = 0
s = .stream~new(root"/SOURCES.sha256")
do l over s~arrayIn; parse var l sum name; name = name~strip; n += 1; f = .stream~new(root"/"name)
  if f~query("exists") == "" then do; say "FAILED" name "is not there"; bad += 1; iterate; end
  t = f~charIn(1, f~chars); f~close; q = .array~new; address system "sha256sum '"root"/"name"'" with output using (q)
  if q[1]~word(1) \== sum | t == "" then do; say "FAILED" name "is changed"; bad += 1; end
end
if n \= 84 then do; say "FAILED" n "sources, and not 84"; bad += 1; end
if bad = 0 then say "PASS" n "sources"; exit bad > 0
