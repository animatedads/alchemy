/* test_job.rex -- does the job keep each of its rules?  It makes a folder of
   packages of its own, runs the job on it, and looks.  Your folder is not touched.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 Jan 2027. */
rules = jobRules()
parse source . . me
root = me~left(me~lastPos("/"))
out = SysTempFileName("/tmp/job-??????")
call SysMkDir out
shelf = out"/a folder of Tom's"
call SysMkDir shelf
call SysMkDir out"/receipts"
checks = 0
current = rules["current"]
released = rules["released"]
older = rules["older"]
byTag = rules["releasedBy"]~hasItem("tag")
bySaid = rules["releasedBy"]~hasItem("said")
byReport = rules["worksBy"]~hasItem("report")
byBuilder = rules["worksBy"]~hasItem("autobuilder")
/* one project for each word of development: 9 is older than 10 */
k = 0
do word over rules["development"]
  k = k + 1
  do n over .array~of(9, 10)
    call good "tool"k, "1.0-"word || n
  end
end
word = rules["development"][1]
/* not known to work, and newer; failed; twice and different; the same twice */
call good "widget", "1.0-"word"1"
call good "widget", "1.0-"word"2"
call pack "widget", "1.0-"word"3", "widget_3.zip", "3", ""
call pack "widget", "1.0-"word"4", "widget_4.zip", "4", "FAIL"
call receipt "widget", "1.0-"word"4", "FAIL"
call pack "twice", "1.0-"word"1", "twice_1.zip", "one way", ""
call pack "twice", "1.0-"word"1", "twice_1 (1).zip", "another way", ""
call good "double", "1.0-"word"1"
address system "cp -p" q(shelf"/double_1.0-"word"1.zip") q(shelf"/double_1.0-"word"1 (1).zip")
/* each kind of evidence alone */
call pack "reported", "1.0-"word"1", "reported.zip", "r", "PASS"
call pack "built", "1.0-"word"1", "built.zip", "b", ""
call receipt "built", "1.0-"word"1", "PASS"
/* a release with a tag, one without */
call pack "widget", "1.0", "widget_1.0.zip", "release", "PASS"
call pack "untagged", "2.0", "untagged_2.0.zip", "release", "PASS"
address system 'cd' q(out) '&& mkdir repo && cd repo && git init -q . && git -c user.name=t -c user.email=t@t commit -q --allow-empty -m x && git tag widget_v1.0'
/* not ours, and left alone */
address system "cd" q(out) "&& echo hello > hello.txt && zip -q" q(shelf"/strange.zip") "hello.txt"
do place over rules["spared"]
  call SysMkDir shelf"/"place" files"
  address system "cp -p" q(shelf"/widget_3.zip") q(shelf"/"place" files/theirs.zip")
end
opts = q("receipts="out"/receipts") q("repo="out"/repo")

before = state()
call run "plan" q(shelf) opts
call check state() == before, "plan moves nothing"
call check said("twice 1.0-"word"1: these claim the same version and differ"), "two packages with one version that differ: you are asked"
call check said("strange.zip: nothing in it says that it is one of our packages (no" rules["manifest"]")"), "what has no" rules["manifest"] "is not ours"
asked = said("widget 1.0-"word"3: it is newer than the newest")
call check asked == (rules["newer"] == "ask"), "a newer version with no evidence:" word("you_are_asked it_is_left", 2 - (rules["newer"] == "ask"))~translate(" ", "_")
call run "do" q(shelf) opts
do i = 1 to k
  w = rules["development"][i]
  call check there(current"/tool"i"_1.0-"w"10.zip") & there(older"/tool"i"/tool"i"_1.0-"w"9.zip"), w"10 is newer than" w"9, and goes to '"current"'; the older one goes to '"older"'"
end
call check there(current"/widget_1.0-"word"2.zip"), "the newest that works goes to '"current"'"
call check there("widget_3.zip"), "what is newer and has no evidence stays where it is"
call check there(older"/widget/widget_4.zip"), "what failed goes to '"older"'"
call check there("twice_1.zip") & there("twice_1 (1).zip"), "what is to be decided stays where it is"
call check there(older"/double/copies/double_1.0-"word"1 (1).zip"), "a second copy is put away, not deleted"
call check there(current"/reported.zip") == byReport, "a test report that says PASS" word("is is_not", 2 - byReport)~translate(" ", "_") "evidence"
call check there(current"/built.zip") == byBuilder, "a PASS of the autobuilder" word("is is_not", 2 - byBuilder)~translate(" ", "_") "evidence"
call check there(released"/widget_1.0.zip") == byTag, "a tag in git" word("makes does_not_make", 2 - byTag)~translate(" ", "_") "a release"
call check there("untagged_2.0.zip"), "a release that nobody tagged stays, and is asked about"
do place over rules["spared"]
  call check there(place" files/theirs.zip"), "the folders that start with" place "are left alone"
end
call check there("strange.zip"), "what is not ours was not touched"
call check sums(state()) == sums(before), "every file is still there, with the same contents"
f = .stream~new(shelf"/RELEASES.index.csv")
call check f~lineIn == rules["index"]~toString("L", ","), "the index has" rules["index"]~toString("L", ", ")
f~close
after = state()
call run "do" q(shelf) opts
call check state() == after, "to run it again moves nothing"
if bySaid then do
  call run "released" q(shelf) sumOf(shelf"/untagged_2.0.zip") opts
  call run "do" q(shelf) opts
  call check there(released"/untagged_2.0.zip"), "what you say was released goes to '"released"'"
end
call run "true" q(shelf) sumOf(shelf"/twice_1.zip") opts
call run "plan" q(shelf) opts
call check \said("twice 1.0-"word"1: these claim"), "what you decided is not asked again"
call run "why" q(shelf) "widget" opts
call check said("1.0-"word"4 failed its required tests") & said("1.0-"word"3 has no test evidence") & said("1.0-"word"2 is the highest verified"), "why explains the choice"
address system "rm -rf" q(out)
say "PASS the job keeps its rules:" checks "checks"
exit 0

/* a package with every kind of evidence that the rules know */
good: procedure expose out shelf rules
  use arg project, version
  call pack project, version, project"_"version".zip", project version, "PASS"
  call receipt project, version, "PASS"
  return
pack: procedure expose out shelf rules
  use arg project, version, file, content, report
  w = out"/w"
  address system "rm -rf" q(w) "&& mkdir -p" q(w"/"project"/reports")
  base = w"/"project
  call text base"/"rules["manifest"], '{ "package": { "kind": "oorexx", "name": "'project'", "version": "'version'" } }'
  call text base"/main.rex", "say '"content"'"
  if report \== "" then call text base"/reports/test.txt", project version || "0a"x || report "all"
  address system "cd" q(w) "&& zip -q -r" q(shelf"/"file) q(project)
  return
receipt: procedure expose out
  use arg project, version, status
  call text out"/receipts/"project"-"version".json", '{ "artifact_path": "x/abc.zip", "package": { "kind": "oorexx", "name": "'project'", "version": "'version'" }, "status": "'status'" }'
  return
text: procedure
  use arg path, content
  f = .stream~new(path)
  f~open("write replace")
  f~lineOut(content)
  f~close
  return
run: procedure expose root o. code
  parse arg what
  address system "cd" q(root) "&& rexx @PROGRAM@" what with output stem o. error stem e.
  code = rc
  if code == 2 | code > 3 then do
    say "FAIL the job did not run:" what
    do i = 1 to e.0
      say "   |" e.i
    end
    exit 1
  end
  return
said: procedure expose o.
  use arg part
  do i = 1 to o.0
    if o.i~pos(part) > 0 then return .true
  end
  return .false
there: procedure expose shelf
  use arg name
  return SysFileExists(shelf"/"name)
state: procedure expose shelf
  address system "cd" q(shelf) "&& find . -type f -not -name 'RELEASES.*' -exec sha256sum {} + | sort -k2" with output stem s.
  t = ""
  do i = 1 to s.0
    t = t || s.i || "0a"x
  end
  return t
sums: procedure
  use arg t
  a = .array~new
  do line over t~makeArray
    a~append(line~word(1))
  end
  return a~sort~toString
sumOf: procedure
  use arg path
  address system "sha256sum" q(path) with output stem s.
  return s.1~word(1)~strip("L", "\")
q: procedure
  use arg t
  return "'"t~changeStr("'", "'\''")"'"
check:
  use arg ok, what
  if \ok then do
    say "FAIL" what
    do i = 1 to o.0
      say "   |" o.i
    end
    exit 1
  end
  checks = checks + 1
  say "ok  " what
  return
::requires "rules.cls"
