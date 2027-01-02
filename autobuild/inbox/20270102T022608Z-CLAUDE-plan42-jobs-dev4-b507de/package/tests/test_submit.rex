/* Test of the job "ready to submit": said in sentences, other rules, hostile words, and the cases
   that the test of a made job does not have. */
parse source . . me
root = me~left(me~lastPos("/"))".."
out = SysTempFileName("/tmp/p42sub-??????")
call SysMkDir out
checks = 0
nl = "0a"x
lines = .array~new
do line over slurp(root"/docs/THE_JOB_LANGUAGE_SUBMIT.md")~makeArray
  if line~strip~left(2) == "> " then lines~append("- "line~strip~substr(3))
end
call essay "tour", lines
call check code == 0 & next~pos("## Not read") == 0 & next~pos("**Built.**") > 0 & lines~items == 18, "every example of THE_JOB_LANGUAGE_SUBMIT.md is read, and the job passes its test"
address system "rexx" root"/bin/job.rex" root"/examples/submit_essay.md" out"/reference" with output stem o.
call check rc == 0 & slurp(out"/reference/NEXT.md")~pos("## Not read") == 0, "the reference essay"
call essay "other", .array~of("- Make me a job friday push.", "- Take my changes across to the newest version that is there.", "- Write the new version on top of the file HISTORY and NEWS.", "- Do not run the tests with phone and camera in the name: they need a real phone.", "- Leave out the files that end with .mp4.", "- Make no package.", "- Do not show the command that submits it.", "- Write a report with the version and what is outstanding.")
rules = slurp(out"/other/job/rules.cls")
call check code == 0 & next~pos("## Not read") == 0 & rules~pos('"HISTORY", "NEWS"') > 0 & rules~pos('"phone", "camera", "a real phone"') > 0 & rules~pos('.array~of("mp4")') > 0 & rules~pos('r["package"] = "no"') > 0 & SysFileExists(out"/other/job/friday_push.rex"), "other rules give another job, and it passes its test"
call essay "bare", .array~of("- Take my changes across to the newest version that is there.")
call check code == 0 & next~pos("Are there tests that this machine cannot run? Nobody said.") > 0 & next~pos("mine=FOLDER there=FOLDER") > 0, "one sentence is enough; what nobody said is told"
call essay "odd", .array~of("- Take my changes across to the newest version that is there.", "- Submit it to the autobuilder.", "- Run the tests with make test.", "- When somebody else changed the same lines, take mine.")
call check code == 0 & next~pos("- Submit it to the autobuilder") > 0 & next~pos("- Run the tests with make test") > 0 & next~pos("take mine") > 0, "a sending, a command and a taking without asking are not read"
bad = 0
mark = out"/MARK"
do shape over .array~of("My version is in the folder @", "The versions that are there are in the folder @", "Write the new version on top of the file @", "Leave out the files that end with @", "Leave out the folder @", "Do not run the tests with @ in the name: they need a phone", "Do not run the tests with x in the name: they need @", "Make me a job @")
  do word over .array~of('x";call charout "'mark'","x";say"', "x';touch "mark";'", "$(touch "mark")", "`touch "mark"`", "../../outside", ".hidden/../x", "-rf", 'a"||charout("'mark'","x")||"')
    reader = .SubmitReader~new
    reader~read(.array~of(shape~changeStr("@", word)))
    if reader~notRead~items == 0 then do
      bad = bad + 1
      say "   taken:" shape~changeStr("@", word)
    end
  end
end
call check bad == 0, "eight hostile words in eight sentences: none is taken"

/* ---- the engine, on cases of its own */
do n = 1 to 4
  b = "p/box_v0.1-dev"n
  call put b"/integration.json", '{"package":{"name":"box","version":"0.1-dev'n'"},"tests":[{"name":"works","argv":["rexx","tests/w.rex"]}]}'
  call put b"/tests/w.rex", "exit 0"
  call put b"/README.md", "box 0.1-dev"n nl"the same line"nl
  call put b"/CHANGELOG.md", "# Changes"nl || nl"## 0.1-dev"n || nl || nl"text of" n || nl
  call put b"/taken.txt", word("one one mine later", n)
  call put b"/gone.txt", "x"
  call put b"/VALIDATION.txt", "Tested as 0.1-dev"n
end
address system "cd" out "&& rm p/box_v0.1-dev4/gone.txt && cp -r p/box_v0.1-dev2 m"
call put "m/taken.txt", "mine"
call put "m/README.md", "box 0.1-dev2-mine"nl"the same line"nl || "a line of mine"nl
call put "m/CHANGELOG.md", "# Changes"nl || nl"## 0.1-dev2-mine"nl || nl"mine"nl || nl"## 0.1-dev2"nl || nl"text of 2"nl
call put "m/integration.json", '{"package":{"name":"box","version":"0.1-dev2-mine"},"tests":[{"name":"works","argv":["rexx","tests/w.rex"]}]}'
call job "plan"
call check code == 2 & said("Say which version I started from: base=VERSION"), "a version that nobody knows: where did I start? It is asked"
call job "do", "base=0.1-dev2"
call check code == 1 & said("box 0.1-dev5 is ready") & said("taken.txt (mine is in 0.1-dev3 already, and was changed since)"), "a change of mine that somebody took already is not asked about, and not taken twice"
r = out"/m.ready/box_v0.1-dev5/"
call check slurp(r"README.md") == "box 0.1-dev5"nl"the same line"nl"a line of mine"nl, "a version number that differs is no change"
t = slurp(r"CHANGELOG.md")
call check t~pos("## 0.1-dev5") > 0 & t~pos("## 0.1-dev2-mine") > t~pos("## 0.1-dev5") & t~pos("text of 4") > 0, "the release notes have what both wrote"
call check slurp(r"VALIDATION.txt") == "Tested as 0.1-dev4" & \SysFileExists(r"gone.txt"), "a report of an old test stays, and what somebody took out does not come back"
/* made from something else: the one before is kept */
call put "m/new.txt", "new"
call job "do", "base=0.1-dev2"
call check SysFileExists(r"new.txt") & SysFileExists(out"/m.ready/box_v0.1-dev5 (2)/README.md") & SysFileExists(out"/m.ready/box_v0.1-dev5 (2).zip"), "one that was ready before, made from something else, is kept beside it"
/* a class that is only on this machine */
call put "m/src/Here.cls", "::requires 'Lent.cls'"
call put "lent/Lent.cls", "::routine lent public"
address system "cd" out "&& REXX_PATH=$REXX_PATH:"out"/lent rexx" root"/bin/submit.rex do mine=m there=p base=0.1-dev2" with output stem o. error stem e.
call check rc == 3 & said("src/Here.cls needs Lent.cls"), "a class that is only installed on this machine is missed"
call put "m/src/Here.cls", "::routine here public"
call put "m/tests/w.rex", "exit value('REXX_PATH', , 'ENVIRONMENT') \== ''"
address system "cd" out "&& REXX_PATH=$REXX_PATH:"out"/lent rexx" root"/bin/submit.rex do mine=m there=p base=0.1-dev2" with output stem o. error stem e.
call check rc == 1 & said("is ready"), "the tests run without the class path of this machine"
/* nothing of mine */
address system "cd" out "&& rm -rf m && cp -r p/box_v0.1-dev2 m"
call job "do"
call check code == 3 & said("there is no change of mine"), "a folder without a change of mine makes nothing"
/* taken out by me, and changed by somebody */
address system "cd" out "&& rm m/taken.txt && rm m/gone.txt"
call job "plan"
call check said("taken.txt: I took it out, and somebody else changed it") & code == 1, "what I took out and somebody changed is told"
address system "rm -rf" out
say "PASS plan42_jobs ready to submit:" checks "checks"
exit 0

job:
  use arg what, more = ""
  address system "cd" out "&& rexx" root"/bin/submit.rex" what "mine=m there=p" more with output stem o. error stem e.
  code = rc
  next = ""
  return
essay:
  use arg name, lines
  call put name".md", lines~toString("L", "0a"x)
  address system "rexx" root"/bin/job.rex" out"/"name".md" out"/"name with output stem o. error stem e.
  code = rc
  next = slurp(out"/"name"/NEXT.md")
  return
put:
  use arg path, text
  address system "mkdir -p" out"/"path~left(max(1, path~lastPos("/") - 1))
  f = .stream~new(out"/"path)
  f~open("write replace")
  f~charOut(text)
  f~close
  return
said:
  use arg part
  do i = 1 to o.0
    if o.i~pos(part) > 0 then return .true
  end
  return .false
check:
  use arg ok, what
  if \ok then do
    say "FAIL" what "(rc" code")"
    do i = 1 to o.0
      say "   |" o.i
    end
    if var("E.0") then do i = 1 to e.0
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
::requires "SubmitReader.cls"
