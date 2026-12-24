/* unit_changes.rex -- suggested changes, with no window (CH02-CH12). Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
.local~n = 0; .local~bad = 0
nl = "0a"x; none = .array~new
tmp = SysTempFileName("/tmp/desk-ch-?????"); call SysMkDir tmp
w = tmp"/work"; call SysMkDir w; call SysMkDir w"/sub"; call SysMkDir w"/secret"; call SysMkDir w"/.git"
s = .DeskChanges~new(tmp"/undo")
/* reading */
a = "Here it is." || nl || "@@CHANGE a.txt" || nl || "@@FIND" || nl || "two" || nl || "@@WITH" || nl || "TWO" || nl || "2" || nl || "@@END" || nl || "Done." || nl || "@@NEW b.txt" || nl || "x" || nl || "```" || nl || "@@END"
r = .DeskChanges~read(a)
call ok "CH01 words and changes apart, in order", kinds(r) == "TEXT CHANGE TEXT CHANGE", kinds(r)
r = .DeskChanges~read("```" || nl || "@@NEW b.txt" || nl || "x" || nl || "@@END" || nl || "```" || nl || "after")
call ok "CH01 a code fence round it is dropped", kinds(r) == "CHANGE TEXT" & r[2][2] == "after", kinds(r)
do t over .array~of("@@CHANGE a.txt" || nl || "@@FIND" || nl || "x", "@@CHANGE" || nl || "@@FIND" || nl || "x" || nl || "@@WITH" || nl || "@@END", "@@CHANGE a" || nl || "@@WITH" || nl || "x" || nl || "@@END",,
     "@@CHANGE a" || nl || "@@FIND" || nl || "x" || nl || "@@END", "@@CHANGE a" || nl || "@@END", "@@CHANGE a" || nl || "hello" || nl || "@@END")
  r = .DeskChanges~read(t)
  call ok "CH12 broken form is text with a reason:" r[1][3], kinds(r) == "BROKEN" & r[1][2] == t, kinds(r)
end
r = .DeskChanges~read("@@CHANGE a" || nl || "@@FIND" || nl || "x" || nl || "@@NEW c" || nl || "y" || nl || "@@END")
call ok "CH12 an unclosed one does not swallow the next", kinds(r) == "BROKEN CHANGE", kinds(r)
/* AW08: a file that Cornerman gives */
fs = .directory~new; fs["a_b.py"] = "one" || "0a"x || "  two"; nl2 = "0a"x
r1 = .DeskChanges~fillIn("@@NEW lib/a_b.py" || nl2 || "@@CORNERMAN a_b.py" || nl2 || "@@END", fs)
r2 = .DeskChanges~fillIn("@@NEW lib/a_b.py" || nl2 || "x = 1" || nl2 || "@@CORNERMAN a_b.py" || nl2 || "@@END", fs)
r3 = .DeskChanges~fillIn("@@NEW x" || nl2 || "@@CORNERMAN /etc/passwd" || nl2 || "@@END", fs)
r4 = .DeskChanges~fillIn("@@CHANGE x" || nl2 || "@@FIND" || nl2 || "a" || nl2 || "@@WITH" || nl2 || "@@CORNERMAN a_b.py" || nl2 || "@@END", fs)
r5 = "@@NEW x" || nl2 || "plain" || nl2 || "@@END"
p1 = .DeskChanges~parse(r1)
call ok "AW08 the text goes in byte for byte", p1~content~makeString("L", nl2) == fs["a_b.py"] & p1~path == "lib/a_b.py", r1
call ok "AW08 nothing beside it, no other file, not inside a change", r2~left(1) == "?" & r3~left(1) == "?" & r4~left(1) == "?", r2 r3 r4
call ok "AW08 any other change is left as it is", .DeskChanges~fillIn(r5, fs) == r5
/* CH02 */
call put w"/a.txt", "one" || nl || "two" || nl || "three"
address system "chmod 751 '"w"/a.txt'"
c = change("a.txt", "two", "TWO|2")
call ok "CH02 checked, not written", s~check(c, w, none) & get(w"/a.txt") == "one" || nl || "two" || nl || "three", c~problem
call ok "CH02 applied", s~apply(c, w, none, .true, "1-1") == ""
call ok "CH02 exactly that, no last line end added", get(w"/a.txt") == "one" || nl || "TWO" || nl || "2" || nl || "three"
call ok "CH02 permissions stay", mode(w"/a.txt") == "751", mode(w"/a.txt")
/* CH03 */
call ok "CH03 undone in a new run of the app", .DeskChanges~new(tmp"/undo")~undo("1-1") == "" & get(w"/a.txt") == "one" || nl || "two" || nl || "three" & mode(w"/a.txt") == "751"
call put w"/crlf.txt", "a" || "0d0a"x || "b" || "0d0a"x || "c" || "0d0a"x
c = change("crlf.txt", "b", "B|BB"); x = s~check(c, w, none); x = s~apply(c, w, none, .true, "1-2")
call ok "CH02 Windows line ends stay", get(w"/crlf.txt") == "a" || "0d0a"x || "B" || "0d0a"x || "BB" || "0d0a"x || "c" || "0d0a"x, x
call put w"/bytes.txt", "caf" || "e9"x || nl || "x" || nl || "tab" || "09"x || "  " || nl
c = change("bytes.txt", "x", "y"); x = s~check(c, w, none); x = s~apply(c, w, none, .true, "1-3")
call ok "CH02 every other byte stays", get(w"/bytes.txt") == "caf" || "e9"x || nl || "y" || nl || "tab" || "09"x || "  " || nl
do t over .array~of("one|ONE|ONE~two~three", "three|3|one~two~3", "one~two~three|x|x", "two||one~three", "one||two~three", "three||one~two", "two|~|one~~~three")
  parse var t f "|" p "|" want
  call put w"/e.txt", "one" || nl || "two" || nl || "three" || nl
  c = .DeskChange~new("CHANGE", "e.txt")
  put = .array~new; if p \== "" then put = p~makeArray("~")
  if p == "~" then put = .array~of("", "")
  c~edits~append(.array~of(f~makeArray("~"), put))
  k = s~check(c, w, none)
  call ok "CH02 edit" t, k & c~after == want~changeStr("~", nl) || nl, c~problem c~after~c2x
end
c = .DeskChange~new("CHANGE", "e.txt"); c~edits~append(.array~of(.array~of("three"), .array~of("3"))); c~edits~append(.array~of(.array~of("one"), .array~of("1", "1b"))); c~edits~append(.array~of(.array~of("two"), .array~new))
call ok "CH02 three parts in any order", s~check(c, w, none) & c~after == "1" || nl || "1b" || nl || "3" || nl, c~problem c~after
/* new files */
c = new("sub/deep/er/n.txt", "hello"); x = s~check(c, w, none); x = s~apply(c, w, none, .true, "2-1")
call ok "CH02 a new file and its folders", x == "" & get(w"/sub/deep/er/n.txt") == "hello" || nl, x
call ok "CH03 a new file undone is gone, and the folders made for it", s~undo("2-1") == "" & \SysFileExists(w"/sub/deep") & SysFileExists(w"/sub")
c = new("sub/deep/n.txt", "hello"); x = s~check(c, w, none); x = s~apply(c, w, none, .true, "2-2"); call put w"/sub/deep/mine.txt", "mine"
call ok "CH03 a folder with something else in it stays", s~undo("2-2") == "" & SysFileExists(w"/sub/deep/mine.txt")
call ok "CH07 a new file does not replace one", \s~check(new("a.txt", "x"), w, none) & get(w"/a.txt")~left(3) == "one"
/* CH04 */
c = change("a.txt", "two", "2"); x = s~check(c, w, none); call put w"/a.txt", "zero" || nl || "two" || nl
x = s~apply(c, w, none, .true, "3-1")
call ok "CH04 changed since it was shown: refused", x~pos("changed since") > 0 & get(w"/a.txt") == "zero" || nl || "two" || nl, x
call ok "CH04 the second look shows it as it is now", c~before == "zero" || nl || "two" || nl & s~apply(c, w, none, .true, "3-2") == ""
call put w"/a.txt", "mine now" || nl
x = s~undo("3-2")
call ok "CH04 undo leaves a file that changed since", x~pos("changed since") > 0 & get(w"/a.txt") == "mine now" || nl, x
c = new("later.txt", "x"); x = s~check(c, w, none); call put w"/later.txt", "came first"
call ok "CH04 a file that appeared since is not replaced", s~apply(c, w, none, .true, "3-3") \== "" & get(w"/later.txt") == "came first"
/* CH05 */
call put tmp"/outside.txt", "out" || nl
address system "ln -s '"tmp"' '"w"/ln'; ln -s '"tmp"/outside.txt' '"w"/lf.txt'; ln -s /nowhere '"w"/dangling'"
do p over .array~of("../outside.txt", "sub/../../outside.txt", tmp"/outside.txt", "~/x.txt", "ln/outside.txt", "lf.txt", "sub//x", "C:x", "sub\x", ".git/hooks/pre-commit", "sub/.GIT/config", "sub/./x")
  call ok "CH05 refused:" p~changeStr(tmp, "/tmp"), \s~check(change(p, "out", "in"), w, none) & \s~check(new(p, "in"), w, none)
end
call ok "CH05 a new file through a dead link", \s~check(new("dangling", "x"), w, none)
call ok "CH05 nothing outside was touched", get(tmp"/outside.txt") == "out" || nl
call ok "CH05 a name with a line end in it", \s~check(new("a" || "0a"x || "b", "x"), w, none)
/* CH06 */
call put w"/secret/d.txt", "diary" || nl; call put w"/secretary.txt", "x" || nl
k = .directory~new; k["path"] = w"/secret"
c = change("secret/d.txt", "diary", "no")
call ok "CH06 inside a kept-out folder", \s~check(c, w, .array~of(k)) & c~problem~pos("never to go") > 0, c~problem
call ok "CH06 a new file there", \s~check(new("secret/n.txt", "x"), w, .array~of(k))
call ok "CH06 the folder's own name begins another's: allowed", s~check(change("secretary.txt", "x", "y"), w, .array~of(k))
address system "ln -s '"w"' '"tmp"/way'"
call ok "CH06 reached by another way", \s~check(change("secret/d.txt", "diary", "no"), tmp"/way", .array~of(k))
call value "HOME", tmp, "ENVIRONMENT"; h = .directory~new; h["path"] = "~/work/secret"
call ok "CH06 a rule that begins with ~", \s~check(change("secret/d.txt", "diary", "no"), w, .array~of(h))
c = change("secretary.txt", "x", "y"); x = s~check(c, w, none, .false)
call ok "CH06 rules not read: said", c~note~pos("could not be read") > 0, c~note
/* CH07 */
call put w"/t.txt", "a" || nl || "b" || nl || "a" || nl || "bc" || nl
c = change("t.txt", "a", "x"); call ok "CH07 twice", \s~check(c, w, none) & c~problem~pos("more than once") > 0, c~problem
c = change("t.txt", "zzz", "x"); call ok "CH07 missing", \s~check(c, w, none) & c~problem~pos("not in the file") > 0, c~problem
call ok "CH07 part of a line is not a line", \s~check(change("t.txt", "c", "x"), w, none)
call put w"/rep.txt", "a" || nl || "a" || nl || "a" || nl
call ok "CH07 overlapping repeats count as twice", \s~check(change("rep.txt", "a~a", "x"), w, none)
c = .DeskChange~new("CHANGE", "t.txt"); c~edits~append(.array~of(.array~of("b"), .array~of("B"))); c~edits~append(.array~of(.array~of("b", "a"), .array~of("Q")))
call ok "CH07 two parts on the same lines", \s~check(c, w, none) & c~problem~pos("same lines") > 0, c~problem
call put w"/mix.txt", "a" || "0d0a"x || "b" || nl
call ok "CH07 mixed line ends", \s~check(change("mix.txt", "b", "x"), w, none)
call put w"/bin", "a" || "00"x || nl
call ok "CH07 not text", \s~check(change("bin", "a", "b"), w, none)
/* CH08 */
trap = tmp"/ran"
call put w"/p.rex", "say 1" || nl
c = change("p.rex", "say 1", "call lineout '"trap"', 'x'"); x = s~check(c, w, none)
call ok "CH08 translated, not run", x & c~note == "" & \SysFileExists(trap), c~note
c = change("p.rex", "say 1", "say (1"); x = s~check(c, w, none)
call ok "CH08 would not compile: said, still the person's choice", x & c~note~pos("Line 1") > 0, c~note
/* CH11 */
if value("USER_IS_ROOT", , "ENVIRONMENT") \== 1 then do
  call put w"/ro.txt", "a" || nl; address system "chmod 444 '"w"/ro.txt'"
  c = change("ro.txt", "a", "b"); x = s~check(c, w, none); x = s~apply(c, w, none, .true, "4-1")
  call ok "CH11 a file that may not be written", x~pos("left as it was") > 0 & get(w"/ro.txt") == "a" || nl, x
end
else say "NOT RUN CH11 a file that may not be written (root may write any)"
small = value("DESK_SMALL_DISK", , "ENVIRONMENT")
if small == "" then say "NOT RUN CH11 a full disk (set DESK_SMALL_DISK to a folder on a small one)"
else do
  call put small"/f.txt", "head" || nl || copies("y", 3000) || nl
  c = change("f.txt", "head", "head~" || copies("z", 400000)); x = s~check(c, small, none); x = s~apply(c, small, none, .true, "4-2")
  call ok "CH11 a full disk: the file is as it was", x~pos("left as it was") > 0 & get(small"/f.txt") == "head" || nl || copies("y", 3000) || nl, x
end
/* CH10 */
v = .DeskConversation~new
do f over .array~of("APPLIED 1-1", "UNDONE", "LEFT", "WAITING"); v~add(.DeskEntry~new("CHANGE", "@@CHANGE f"f~word(1) || nl || "...", f)); end
h = v~history
call ok "CH10 the agent is told what became of each", h~pos("fAPPLIED. The person applied it.") > 0 & h~pos("fUNDONE. The person applied it and then undid it.") > 0 & h~pos("fLEFT. The person left it") > 0 & h~pos("fWAITING. The person has not decided") > 0, h
/* the difference shown is the difference made */
wrong = 0
do 2000
  p = lines(random(0, 14)); q = lines(random(0, 14))
  d = deskDiff(p, q, 99)
  if p == q then do; wrong = wrong + (d~items > 0); iterate; end       -- the same text twice: nothing to show
  x = ""; y = ""
  do e over d
    if e[1] \== "+" then x = x || e[2] || nl
    if e[1] \== "-" then y = y || e[2] || nl
  end
  if x \== p | y \== q then do; wrong = wrong + 1; say p~c2x q~c2x; end
end
call ok "CH01 2000 differences rebuild both texts", wrong = 0, wrong
call ok "CH01 the same text twice shows no difference", deskDiff("a" || nl, "a" || nl)~items = 0
d = deskDiff("a~b~c~d~e~f~g~h"~changeStr("~", nl), "a~b~c~d~X~f~g~h"~changeStr("~", nl))
call ok "CH01 only what is near the change", signs(d) == "@  -+  @", signs(d)
address system "rm -rf '"tmp"'"
say .n "PASS," .bad "FAIL"
exit .bad > 0
lines: procedure
  use arg n
  t = ""
  do n; t = t || random(1, 5) || "0a"x; end
  return t
signs: procedure
  use arg d
  t = ""
  do e over d; t = t || e[1]; end
  return t
kinds: procedure
  use arg r
  t = ""
  do e over r; t = t e[1]; end
  return t~strip
change: procedure
  use arg p, f, w
  c = .DeskChange~new("CHANGE", p); c~edits~append(.array~of(f~makeArray("~"), w~changeStr("|", "~")~makeArray("~")))
  return c
new: procedure
  use arg p, t
  c = .DeskChange~new("NEW", p); c~content~append(t)
  return c
put: procedure
  use arg f, t
  s = .stream~new(f); s~open("write replace"); s~charout(t); s~close
  return
get: procedure
  use arg f
  return bytesOf(f)
mode: procedure
  use arg f
  o = .array~new; address system "stat -c %a '"f"'" with output using (o)
  return o[1]
ok: procedure
  use arg name, good, more = ""
  if good then do; .local~n = .n + 1; say "PASS" name; end
  else do; .local~bad = .bad + 1; say "FAIL" name "["more"]"; end
  return
::requires "DeskChanges.cls"
