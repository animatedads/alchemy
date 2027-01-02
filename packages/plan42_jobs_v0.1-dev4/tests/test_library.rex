/* Test of the job "a new library": its engine on a made-up estate, and the job said in sentences. */
parse source . . me
root = me~left(me~lastPos("/"))".."
out = SysTempFileName("/tmp/p42lib-??????")
call SysMkDir out
checks = 0
/* ---- the engine with the usual rules */
address system "rexx" root"/tests/world.rex" out"/w" with output stem o.
opts = "library=numbers new="out"/w/new/numbers_v0.1-dev3 known="out"/w/old repo="out"/w"
before = state()
call job "plan"
call check state() == before & code == 1, "plan changes nothing"
call job "do"
call check code == 3, "a project that failed is in the return code"
call check has("till_v0.1-dev10/src/Digits.cls") & slurp(out"/w/projects/till_v0.1-dev10/README.md")~pos("till 0.1-dev10 holds numbers 0.1-dev3. Not to be mixed up with 0.1-dev90.") = 1, "a copy is replaced, its helper is put beside it, and dev90 is not dev9"
call check slurp(out"/w/projects/till_v0.1-dev10/CHANGELOG.md") == "0.1-dev9: numbers 0.1-dev1 taken in." & slurp(out"/w/projects/till_v0.1-dev10/VERSION.txt") == "0.1-dev10", "history stays, its own version is the next one"
call check slurp(out"/w/projects/scales_v1.1/integration.json")~pos("numbers_v0.1-dev3/src") > 0, "a version that is asked for is changed"
call check said("clock: lib/Numbers.cls is a copy of numbers that is no version I know") & said("lamp: left as it was: with numbers 0.1-dev3") & said("kettle: left as it was: it failed already") & said("till_v0.1-dev8: 0.1-dev9 is newer") & said("fan (on 0.1-dev3): nothing to do"), "asked, failed, failed already, older, and on it already"
call check slurp(out"/w/projects/till_v0.1-dev10/VALIDATION.txt") == "Tested with numbers 0.1-dev1: PASS." & slurp(out"/w/projects/till_v0.1-dev10/notes_v0.1.md") == "numbers 0.1-dev1 came in here.", "a report of a test, and a page about one old version, are never changed"
address system "cd" out"/w/projects/till_v0.1-dev10 && sha256sum -c --quiet MANIFEST.sha256 && grep -c Digits MANIFEST.sha256" with output stem t. error stem e.
call check rc == 0 & t.1 == 1, "its list of checksums fits again, with the new file in it"
call check said("crane: it is on 0.1-dev2, and 0.1-dev1 is named in README.md. That stays as it is.") & said("crane: SHA256SUMS had 1 checksum that did not fit before the change"), "another version in a page, and a checksum that was wrong before, are told and left"
call check said("raft: its files name 0.1-dev2 and 0.1-dev1, and its integration.json names none") & \has("raft_v1.1/a.txt"), "where nobody can tell the version, you are asked"
call check has("oven_v0.1-dev3/src/Digits.cls") & slurp(out"/w/projects/oven_v0.1-dev3/tests/works.rex")~pos('"0.1-dev2"') > 0 & said("oven: the number 0.1-dev2 stands alone in tests/works.rex"), "a number that is not its own is left where the tests say so, and told"
address system "cd" out"/w/projects && find . -name trace.txt" with output stem t.
call check t.0 == 0, "what a test leaves behind is no part of a project"
address system "cd" out"/w && find projects.work -type f" with output stem t.
call check t.0 == 0, "no work is left behind"
/* every file that was there is there, as it was */
lost = 0
now = state()
do line over before~makeArray
  if now~pos(line) == 0 then lost = lost + 1
end
call check lost == 0, "every file that was there is still there, with the same contents"
call job "do"
call check state() == now, "to run it again changes nothing"
call job "why", "clock"
call check said("its contents are no version that I know"), "why explains"
address system "sha256sum" out"/w/projects/clock_v2.3/lib/Numbers.cls" with output stem t.
call job "replace", t.1~word(1)
call job "do"
call check has("clock_v2.4/lib/Digits.cls"), "what a person said may be replaced is replaced"
/* an integration.json whose words the shell would act on */
mark = out"/MARK"
address system "mkdir -p" out"/w/projects/evil_v1.0/src"
address system "cp" out"/w/old/numbers_v0.1-dev1/src/Numbers.cls" out"/w/projects/evil_v1.0/src/"
call put out"/w/projects/evil_v1.0/integration.json", '{"package":{"name":"evil","version":"1.0"},"environment":{"set":{"A;touch 'mark'":"x","B":"$(touch 'mark')"}},"tests":[{"name":"x; touch 'mark'","argv":["true","; touch 'mark'","`touch 'mark'`"],"timeout_seconds":"5; touch 'mark'"}]}'
call put out"/w/projects/worse.json", "x"
address system "mkdir -p" out"/w/projects/worse"
call put out"/w/projects/worse/integration.json", '{"package":{"name":"../../x","version":"1.0"},"tests":[]}'
call job "do"
call check \SysFileExists(mark) & has("evil_v1.1/src/Digits.cls") & said("worse: no integration.json with a name and a version"), "no word of an integration.json runs in the shell, and a name that is a path is none"

/* ---- the job said in sentences */
lines = .array~new
do line over slurp(root"/docs/THE_JOB_LANGUAGE_LIBRARY.md")~makeArray
  if line~strip~left(2) == "> " then lines~append("- "line~strip~substr(3))
end
call essay "tour", lines
call check code == 0 & next~pos("## Not read") == 0 & next~pos("**Built.**") > 0 & lines~items == 16, "every example of THE_JOB_LANGUAGE_LIBRARY.md is read, and the job passes its test"
address system "rexx" root"/bin/job.rex" root"/examples/new_library_essay.md" out"/reference" with output stem o.
call check rc == 0 & slurp(out"/reference/NEXT.md")~pos("## Not read") == 0, "the reference essay"
call essay "other", .array~of("- Make me a job bump it.", "- The library is money.py-tools.", "- A project uses the library when it has a copy of it.", "- Leave the version of each project as it is.", "- Leave alone the files HISTORY.", "- Leave alone the projects with mac and phone in the name until there is a folder /builds/apple.", "- Make no packages.", "- Write a report with the project and what failed.")
rules = slurp(out"/other/job/rules.cls")
call check code == 0 & next~pos("## Not read") == 0 & rules~pos('r["next"] = "no"') > 0 & rules~pos('r["package"] = "no"') > 0 & rules~pos('"mac", "phone", "/builds/apple"') > 0 & rules~pos('.array~of("project", "failed")') > 0 & SysFileExists(out"/other/job/bump_it.rex"), "other rules give another job, and it passes its test"
call essay "machine", .array~of("- The library is numbers.", "- A project uses the library when a file of it names it.", "- For each project that takes it from the machine, change only the version it asks for.")
call check code == 0, "by name only"
call essay "leave", .array~of("- The library is numbers.", "- For each project that takes it from the machine, leave it alone.")
call check code == 0 & next~pos("In which folder are the projects? Nobody said.") > 0 & next~pos("Where is the new library? Nobody said.") > 0 & next~pos("new=FOLDER known=") > 0, "what nobody said is told"
call essay "odd", .array~of("- The library is numbers.", "- Run the tests of each project with rm -rf tests.", "- Send the packages to the autobuilder.", "- Replace a copy that somebody changed.")
call check code == 0 & next~pos("- Run the tests of each project with rm -rf tests") > 0 & next~pos("- Send the packages") > 0 & next~pos("- Replace a copy that somebody changed") > 0, "a command, a sending and a replacing without asking are not taken"
call essay "nameless", .array~of("- Bring the new library to every project.", "- Make no packages.")
call check code == 2 & next~pos("The essay names no library") > 0, "without the name of the library nothing is built"
bad = 0
do shape over .array~of("- The library is @.", "- The new one is in the folder @.", "- Leave alone the files @.", "- Leave alone the projects with @ in the name until there is a folder x.", "- Leave alone the projects with x in the name until there is a folder @.", "- Make me a job @.", "- The job works in the folder @.")
  do word over .array~of('x";call charout "'mark'","x";say"', "x';touch\t"mark";'", "$(touch\t"mark")", "`touch\t"mark"`x$", "../../outside", ".hidden", "-rf", 'a"||charout("'mark'","x")||"')
    call read shape~changeStr("@", word)
  end
end
call check bad == 0, "eight hostile words in seven sentences: none is taken"
address system "rm -rf" out
say "PASS plan42_jobs new library:" checks "checks"
exit 0

job:
  use arg what, more = ""
  address system "rexx" root"/bin/library.rex" what out"/w/projects" more opts with output stem o. error stem e.
  code = rc
  next = ""
  return
essay:
  use arg name, lines
  call put out"/"name".md", lines~toString("L", "0a"x)
  address system "rexx" root"/bin/job.rex" out"/"name".md" out"/"name with output stem o. error stem e.
  code = rc
  next = slurp(out"/"name"/NEXT.md")
  return
/* the reader alone: what it does not take cannot get into a job */
read:
  use arg line
  reader = .LibraryReader~new
  reader~read(.array~of(line~substr(3)~changeStr("`", "")))
  if reader~notRead~items == 0 then do
    bad = bad + 1
    say "   taken:" line
  end
  return
state:
  address system "cd" out"/w/projects && find . -type f -exec sha256sum {} + | sort -k2" with output stem s.
  t = ""
  do i = 1 to s.0
    t = t || s.i || "0a"x
  end
  return t
has:
  use arg name
  return SysFileExists(out"/w/projects/"name)
said:
  use arg part
  do i = 1 to o.0
    if o.i~pos(part) > 0 then return .true
  end
  return .false
check:
  use arg ok, what
  if \ok then do
    say "FAIL" what
    do i = 1 to o.0
      say "   |" o.i
    end
    do i = 1 to e.0
      say "   !" e.i
    end
    do line over next~makeArray
      say "   >" line
    end
    exit 1
  end
  checks = checks + 1
  say "ok  " what
  return
::routine slurp
  use arg path
  f = .stream~new(path)
  if f~query("exists") == "" then return ""
  text = f~charIn(1, f~chars)
  f~close
  return text
::routine put
  use arg path, text
  f = .stream~new(path)
  f~open("write replace")
  f~charOut(text)
  f~close
::requires "LibraryReader.cls"
