/* test_job.rex -- does the job keep each of its rules?  It makes a library and
   projects of its own, runs the job on them, and looks.  Your folder is not touched.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2 Jan 2027. */
rules = jobRules()
parse source . . me
root = me~left(me~lastPos("/"))
out = SysTempFileName("/tmp/job-??????")
call SysMkDir out
shelf = out"/Tom's projects"
call SysMkDir shelf
lib = rules["library"]
byCopy = rules["uses"]~hasItem("copy")
byName = rules["uses"]~hasItem("name")
machine = byName & rules["machine"] == "version"
next = rules["next"] == "yes"
history = rules["history"]
waits = rules["waits"]
checks = 0
dq = '"'
/* the library: 1 and 2 are old, 3 is new and needs a second file */
do n = 1 to 3
  base = out"/"word("old old new", n)"/"lib"_v0.1-dev"n
  call text base"/integration.json", '{"package":{"name":"'lib'","version":"0.1-dev'n'"},"tests":[]}'
  if n < 3 then call text base"/src/Zqa.cls", "::class Zqa public" || "0a"x || "::method number class" || "0a"x || "  return" n
  else do
    call text base"/src/Zqa.cls", "::class Zqa public" || "0a"x || "::method number class" || "0a"x || "  return .Zqb~number" || "0a"x || "::requires" dq"Zqb.cls"dq
    call text base"/src/Zqb.cls", "::class Zqb public" || "0a"x || "::method number class" || "0a"x || "  return 3"
  end
end
call SysMkDir out"/packages"
address system "cp -r" q(out"/old")"/* " q(out"/new")"/*" q(out"/packages/")
/* the projects */
call project "zq1", "0.1-dev9", "exit 0", 1
call text shelf"/zq1_v0.1-dev9/zqpage.txt", "It holds" lib "0.1-dev1."
do h over history
  call text shelf"/zq1_v0.1-dev9/"h, "It was" lib "0.1-dev1 then."
end
call project "zq1", "0.1-dev8", "exit 0", 1
call project "zq2", "1.0", "exit 0", 0
call project "zq3", "1.0", "exit 0", 2
call text shelf"/zq3_v1.0/src/Zqa.cls", old(2) || "0a"x || "/* somebody was here */"
call project "zq4", "1.0", "exit .Zqa~number \== 2", 2
call project "zq5", "1.0", "exit 1", 2
call project "zq6", "1.0", "exit 0", -1
if waits~items > 1 then call project waits[1]"_zq7", "1.0", "exit 0", 2
opts = q("new="out"/new/"lib"_v0.1-dev3") q("known="out"/old") q("repo="out)

before = state(shelf)
call run "plan" q(shelf) opts
call check state(shelf) == before, "plan changes nothing"
call run "do" q(shelf) opts
now = "zq1_v0.1-dev10"
if \next then now = "zq1_v0.1-dev9"
if byCopy then do
  call check same(now"/src/Zqa.cls", "Zqa.cls"), "a copy of an old version is replaced with the new one"
  call check same(now"/src/Zqb.cls", "Zqb.cls"), "a file that the new version needs is put beside it"
  call check slurp(shelf"/"now"/zqpage.txt")~pos("0.1-dev3") > 0 == byName, "where its version is named it is" word("changed left", 2 - byName)
  do h over history
    call check slurp(shelf"/"now"/"h)~pos("0.1-dev1 ") > 0, h "is history and stays"
  end
  call check there("zq1_v0.1-dev8/src/Zqb.cls") == .false, "an older version of a project is left alone"
  if next then call check slurp(shelf"/"now"/integration.json")~pos('"0.1-dev10"') > 0 & there("zq1_v0.1-dev9/src/Zqa.cls") & \there("zq1_v0.1-dev9/src/Zqb.cls"), "dev9 becomes dev10, and dev9 stays beside it as it was"
  else call check \there("zq1_v0.1-dev10/src/Zqa.cls") & SysFileExists(shelf".before/zq1_v0.1-dev9/src/Zqa.cls"), "the version stays, and the one before is kept aside"
  call check \there(now"/trace.txt"), "what a test leaves behind is no part of the project"
  call check said("zq3: src/Zqa.cls is a copy of") & slurp(shelf"/zq3_v1.0/src/Zqa.cls")~pos("somebody") > 0, "a copy that somebody changed is asked about, and not replaced"
  call check said("zq4: left as it was: with" lib "0.1-dev3") & \there("zq4_v1.1") & \there("zq4_v1.0/src/Zqb.cls"), "a project whose tests fail is left as it was, and the others go on"
  call check said("zq5: left as it was: it failed already"), "what failed already is said to have failed already"
end
where = "zq2_v1.1"
if \next then where = "zq2_v1.0"
if machine then call check slurp(shelf"/"where"/integration.json")~pos(lib"_v0.1-dev3/src") > 0, "a project that takes it from the machine asks for the new version"
else call check \there("zq2_v1.1") & slurp(shelf"/zq2_v1.0/integration.json")~pos(lib"_v0.1-dev2/src") > 0, "a project that takes it from the machine is left alone"
call check \there("zq6_v1.1") & said("zq6_v1.0: it does not use"), "a project that does not use it is left alone"
if byCopy then call check SysFileExists(shelf".packages/zq1_v"now~substr(6)".zip") == (rules["package"] == "yes"), word("a_package_is_made no_package_is_made", 2 - (rules["package"] == "yes"))~translate(" ", "_")
f = .stream~new(shelf".report/REPORT.csv")
call check f~lineIn == rules["report"]~toString("L", ","), "the report has" rules["report"]~toString("L", ", ")
f~close
after = state(shelf)
call run "do" q(shelf) opts
call check state(shelf) == after, "to run it again changes nothing"
if byCopy then do
  call run "why" q(shelf) "zq3" opts
  call check said("its contents are no version that I know"), "why explains it"
  call run "replace" q(shelf) sumOf(shelf"/zq3_v1.0/src/Zqa.cls") opts
  call run "do" q(shelf) opts
  where = "zq3_v1.1"
  if \next then where = "zq3_v1.0"
  call check same(where"/src/Zqa.cls", "Zqa.cls"), "what you said may be replaced is replaced"
end
if byCopy & waits~items > 1 then do
  place = waits[waits~items]
  where = waits[1]"_zq7_v1.1"
  if \next then where = waits[1]"_zq7_v1.0"
  call check \there(where"/src/Zqb.cls"), "a project with" waits[1] "in its name waits"
  /* a place that is not beside the projects is on your machine: nothing is made there */
  if \place~abbrev("/") & \place~abbrev("~") then do
    address system "mkdir -p" q(out"/"place)
    call run "do" q(shelf) opts
    call check there(where"/src/Zqb.cls"), "and is done when there is a folder" place
  end
end
address system "rm -rf" q(out)
say "PASS the job keeps its rules:" checks "checks"
exit 0

/* a project: with a copy of version 1 or 2; 0: from the machine; -1: does not use it */
project: procedure expose shelf lib dq out
  use arg name, version, body, uses
  base = shelf"/"name"_v"version
  path = "${PACKAGE_ROOT}/src"
  if uses == 0 then path = "${REPO_ROOT}/packages/"lib"_v0.1-dev2/src"
  call text base"/integration.json", '{"package":{"name":"'name'","version":"'version'"},"environment":{"rexx_path":{"mode":"replace","entries":["'path'"]}},"tests":[{"name":"works","argv":["rexx","works.rex"],"timeout_seconds":20}]}'
  call SysMkDir base"/src"
  if uses > 0 then call text base"/src/Zqa.cls", old(uses)
  t = "call lineOut" dq"trace.txt"dq"," dq"a test was here"dq || "0a"x
  if uses >= 0 then t = t || "if \.Zqa~number~datatype('W') then exit 1" || "0a"x
  t = t || body
  if uses >= 0 then t = t || "0a"x || "::requires" dq"Zqa.cls"dq
  call text base"/works.rex", t
  return
old: procedure expose out lib
  use arg n
  return slurp(out"/old/"lib"_v0.1-dev"n"/src/Zqa.cls")~strip("T", "0a"x)
same: procedure expose shelf out lib
  use arg path, file
  return slurp(shelf"/"path) == slurp(out"/new/"lib"_v0.1-dev3/src/"file)
text: procedure
  use arg path, content
  address system "mkdir -p" q(path~left(path~lastPos("/") - 1))
  f = .stream~new(path)
  f~open("write replace")
  f~lineOut(content)
  f~close
  return
slurp: procedure
  use arg path
  f = .stream~new(path)
  if f~query("exists") == "" then return ""
  t = f~charIn(1, f~chars)
  f~close
  return t
run: procedure expose root o. code
  parse arg what
  address system "cd" q(root) "&& rexx @PROGRAM@" what with output stem o. error stem e.
  code = rc
  if code == 2 | code > 3 then do
    say "FAIL the job did not run:" what
    do i = 1 to o.0
      say "   |" o.i
    end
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
state: procedure
  use arg where
  address system "cd" q(where) "&& find . -type f -exec sha256sum {} + | sort -k2" with output stem s.
  t = ""
  do i = 1 to s.0
    t = t || s.i || "0a"x
  end
  return t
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
