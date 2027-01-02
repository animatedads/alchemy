/* test_job.rex -- does the job keep each of its rules?  It makes a package in three
   versions and a changed copy of its own, runs the job on them, and looks.  Nothing
   of yours is touched, and nothing is sent.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2 Jan 2027. */
rules = jobRules()
parse source . . me
root = me~left(me~lastPos("/"))
out = SysTempFileName("/tmp/job-??????")
call SysMkDir out
there = out"/packages"
mine = out"/Tom's desk"
checks = 0
dq = '"'
nl = "0a"x
cannot = rules["cannot"]
notes = rules["notes"]
/* dev1 has a fault in Zqsock.cls, dev2 has not; dev3 is of somebody else */
do n = 1 to 3
  base = there"/zqdesk_v0.1-dev"n
  t = '{"name":"quick","argv":["rexx","tests/quick.rex"],"timeout_seconds":20}'
  do i = 1 to cannot~items - 1
    t = t',{"name":"'cannot[i]'-test","argv":["false"],"timeout_seconds":20}'
  end
  call text base"/integration.json", '{"package":{"name":"zqdesk","version":"0.1-dev'n'"},' || nl || '"environment":{"rexx_path":{"mode":"replace","entries":["${PACKAGE_ROOT}/src"]}},' || nl || '"tests":['t']}'
  call text base"/src/Zqsock.cls", "::routine zqsock public" || nl || "  return" word("fault good good", n)~changeStr("good", dq"good"dq)~changeStr("fault", dq"fault"dq)
  call text base"/src/Zqmany.cls", many("top", word("end end theirs", n))
  call text base"/Zqpage.txt", word("old plain theirs", n)
  do w over notes
    call text base"/"w".md", "# Notes" || nl || nl || "## 0.1-dev"n || nl || nl || "what was true then"
  end
  call text base"/tests/quick.rex", "if zqsock() \== 'good' | zqmany() \== 9 then exit 1" || nl || "call lineOut 'trace.txt', 'x'" || nl || "::requires 'Zqsock.cls'" || nl || "::requires 'Zqmany.cls'"
  if n == 3 then call text base"/src/Zqtheirs.cls", "::routine zqtheirs public"
  address system "cd" q(base) "&& find . -type f -not -name MANIFEST.sha256 | sort | sed 's,^./,,' | xargs sha256sum > MANIFEST.sha256"
end
address system "cp -r" q(there"/zqdesk_v0.1-dev2") q(mine)
call text mine"/src/Zqmany.cls", many("mine", "end")
call text mine"/src/Zqmine.cls", "::routine zqmine public"
call text mine"/src/Zqsock.cls", slurp(there"/zqdesk_v0.1-dev1/src/Zqsock.cls")~strip("T", nl)
call text mine"/Zqpage.txt", "mine"
do w over rules["leftout"]
  call text mine"/zqshot."w, "a picture"
end
do w over rules["folders"]
  call text mine"/"w"/zqfile.txt", "not for the package"
end
before = state(mine) state(there)
opts = q("mine="mine) q("there="there) q("note=The desk is greener.")
home = mine".ready/zqdesk_v0.1-dev4"

call run "plan" opts
call check said("mine started from 0.1-dev2, the newest there is 0.1-dev3"), "where I started and what is newest"
call run "do" opts
call check \SysFileExists(home) & said("wait for your decision"), "while something waits for you nothing is made"
call check said("src/Zqsock.cls: mine is exactly the one of 0.1-dev1"), "an old version of a file in my folder is seen, so that no old fault comes back"
call check said("Zqpage.txt: I and somebody else changed the same lines"), "the same lines changed by two: you are asked"
call run "theirs" sumOf(mine"/src/Zqsock.cls") opts
call run "mine" sumOf(mine"/Zqpage.txt") opts
call run "do" opts
call check SysFileExists(home"/src/Zqmine.cls") & SysFileExists(home"/src/Zqtheirs.cls"), "what I made and what somebody else made are both in it"
call check slurp(home"/src/Zqmany.cls") == slurp(mine"/src/Zqmany.cls")~changeStr("-- end", "-- theirs"), "one file changed in different places has both changes"
call check slurp(home"/src/Zqsock.cls")~pos("good") > 0 & slurp(home"/Zqpage.txt")~pos("mine") > 0, "what you decided is done"
call check slurp(home"/integration.json")~pos('"0.1-dev4"') > 0, "it has the next version after the newest"
do w over notes
  t = slurp(home"/"w".md")
  call check t~pos("## 0.1-dev4") > 0 & t~pos("## 0.1-dev4") < t~pos("The desk is greener.") & t~pos("The desk is greener.") < t~pos("## 0.1-dev3") & t~pos("what was true then") > 0, w "has the new version on top, with your words, and the old ones as they were"
end
do w over rules["leftout"]
  call check \SysFileExists(home"/zqshot."w), "files that end with" w "are left out"
end
do w over rules["folders"]
  call check \SysFileExists(home"/"w"/zqfile.txt"), "the folder" w "is left out"
end
do i = 1 to cannot~items - 1
  call check said("the test" cannot[i]"-test was not run: it needs" cannot~lastItem), "the test with" cannot[i] "in its name is not run, and that is told"
end
address system "cd" q(home) "&& sha256sum -c --quiet MANIFEST.sha256 && grep -c Zqmine MANIFEST.sha256" with output stem o. error stem e.
call check rc == 0 & o.1 == 1, "its list of checksums fits"
call check SysFileExists(home".zip") == (rules["package"] == "yes") & \SysFileExists(home"/trace.txt"), word("a_zip_is_made no_zip_is_made", 2 - (rules["package"] == "yes"))~translate(" ", "_")
report = slurp(mine".report/REPORT.md")
call check report~abbrev("# zqdesk 0.1-dev4") & report~makeArray~items > 3, "there is a report"
call check state(mine) state(there) == before, "my folder and the folder of the others are as they were"
after = state(mine".ready")
call run "do" opts
call check state(mine".ready") == after & said("it is ready already"), "to run it again changes nothing"
call check said("tools/alchemy_submit.py") == (rules["command"] == "yes"), "the command that submits it is" word("shown,_and_not_run not_shown", 2 - (rules["command"] == "yes"))~translate(" ", "_")
/* something is used that nobody packed */
call text mine"/src/Zqmine.cls", "::requires 'Zqghost.cls'"
call run "do" opts
if rules["needs"] == "yes" then call check said("src/Zqmine.cls needs Zqghost.cls") & code == 3, "a class that is used and is not in it stops the job"
else call check \said("nobody brings") & code < 3, "a class that is used and is not in it does not stop the job"
/* a test that fails */
call text mine"/src/Zqmine.cls", "::routine zqmine public"
call text mine"/tests/quick.rex", "say 'it broke'" || nl || "exit 1"
call run "do" opts
call check code == 3 & said("it broke"), "when a test fails nothing is ready"
call run "why" "Zqsock.cls" opts
call check said("you decided it"), "why explains it"
address system "rm -rf" q(out)
say "PASS the job keeps its rules:" checks "checks"
exit 0

many: procedure
  use arg top, end
  t = "/*" top "*/" || "0a"x || "::routine zqmany public" || "0a"x
  do i = 1 to 9
    t = t || "  x =" i || "0a"x
  end
  return t || "  return x   --" end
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
  parse arg what, x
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
state: procedure
  use arg where
  address system "cd" q(where) "&& find . -type f -exec sha256sum {} + | sort -k2 | sha256sum" with output stem s.
  return s.1
sumOf: procedure
  use arg path
  address system "sha256sum <" q(path) with output stem s.
  return s.1~word(1)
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
