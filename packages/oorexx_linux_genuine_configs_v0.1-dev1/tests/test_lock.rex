/* test_lock.rex -- every file is the one that was fetched: its SHA-256 is that of configs/lock.txt, none is missing, none is extra.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 January 2027. No network. */
parse source . . me
top = filespec("location", me) || "../configs"; want = .directory~new; packages = 0; unsigned = 0
s = .stream~new(top || "/lock.txt"); s~open("read")
do while s~lines("C") > 0
  parse value s~linein with kind distro p mode sha path
  if kind == "package" then packages = packages + 1
  if kind == "index", (mode sha path)~pos("signature good") = 0 then unsigned = unsigned + 1
  if kind == "file" then want[distro || "/" || p || path] = sha
end
s~close
got = .array~new; err = .array~new
address system "cd '" || top || "/files' && find . -type f -print0 | xargs -0 sha256sum" with output using (got) error using (err)
bad = 0; seen = .set~new
do l over got
  parse var l sha 65 3 . ; sha = l~left(64); path = l~substr(67)~substr(3)
  seen~put(path)
  if \want~hasIndex(path) then do; say "EXTRA  " path; bad = bad + 1; iterate; end
  if want[path] \== sha then do; say "CHANGED" path; bad = bad + 1; end
end
do p over want~allIndexes; if \seen~hasIndex(p) then do; say "MISSING" p; bad = bad + 1; end; end
if bad + unsigned = 0 & packages > 50 then do; say "PASS test_lock:" want~items "files of" packages "packages are those that were fetched and verified"; exit 0; end
say "FAIL test_lock:" bad "files," unsigned "unsigned indexes"; exit 1
