/* test_lock.rex -- every file is the one that was fetched or recorded: its SHA-256 is that of configs/lock.txt or configs/made.lock, none
 * is missing, none is extra.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 January 2027. No network. */
parse source . . me
top = filespec("location", me) || "../configs"; want = .directory~new; packages = 0; unsigned = 0
s = .stream~new(top || "/lock.txt"); s~open("read")
do while s~lines("C") > 0
  parse value s~linein with kind distro p mode sha path
  if kind == "package" then packages = packages + 1
  if kind == "index", (mode sha path)~pos("signature good") = 0 then unsigned = unsigned + 1
  if kind == "file" then want["files/" || distro || "/" || p || path] = sha
  if kind == "names" then want["names/" || distro || ".txt"] = mode          /* names DISTRO COUNT SHA */
end
s~close
s = .stream~new(top || "/made.lock"); s~open("read"); made = 0
do while s~lines("C") > 0
  parse value s~linein with kind distro mode owner sha path
  if kind == "made" then do; want["made/" || distro || path] = sha; made = made + 1; end
  if kind == "asked" then do; want["asked/" || distro || "/" || mode || ".txt"] = owner; made = made + 1; end        /* asked DISTRO NAME SHA COMMAND */
end
s~close
got = .array~new; err = .array~new
address system "cd '" || top || "' && find files made asked names -type f -print0 | xargs -0 sha256sum" with output using (got) error using (err)
bad = 0; seen = .set~new
do l over got
  parse var l sha 65 3 . ; sha = l~left(64); path = l~substr(67)
  seen~put(path)
  if \want~hasIndex(path) then do; say "EXTRA  " path; bad = bad + 1; iterate; end
  if want[path] \== sha then do; say "CHANGED" path; bad = bad + 1; end
end
do p over want~allIndexes; if \seen~hasIndex(p) then do; say "MISSING" p; bad = bad + 1; end; end
if bad + unsigned = 0 & packages > 100 & made > 30 then do; say "PASS test_lock:" want~items "files of" packages "packages are those that were fetched and verified, or recorded"; exit 0; end
say "FAIL test_lock:" bad "files," unsigned "unsigned indexes"; exit 1
