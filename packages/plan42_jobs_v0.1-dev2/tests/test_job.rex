/* Test of bin/job.rex: a job said in sentences becomes a tested script. */
parse source . . me
root = me~left(me~lastPos("/"))".."
out = SysTempFileName("/tmp/p42job-??????")
call SysMkDir out
checks = 0
/* every example of the language is read, and their job keeps its rules */
lines = .array~new
f = .stream~new(root"/docs/THE_JOB_LANGUAGE.md")
do line over f~arrayIn
  if line~strip~left(2) == "> " then lines~append("- "line~strip~substr(3))
end
f~close
call essay "tour", lines
call check code == 0 & next~pos("## Not read") == 0 & next~pos("**Built.**") > 0 & lines~items == 14, "every example of THE_JOB_LANGUAGE.md is read, and the job passes its test"
address system "rexx" root"/bin/job.rex" root"/examples/tidy_releases_essay.md" out"/reference" with output stem o.
call check rc == 0, "the reference essay"
/* other rules give another job */
call essay "other", .array~of("- Make me a job friday sweep.", "- The job works in the folder downloads/builds.", "- Leave alone the folders that start with client, private and bank.", "- A package is ours when it has a package.json with a name and a version.", "- A version is development when it has snapshot or nightly in it.", "- A version is released only when git has a tag for it.", "- A version works when the autobuilder passed it.", "- For each project, put the newest version that works in the folder Use This.", "- For each project, put the last release in Shipped.", "- For each project, put the older versions in attic.", "- When a newer version has no evidence, ask me.", "- Write an index with the project, the version, the state and the place.")
call check code == 0 & next~pos("## Not read") == 0, "other words, places and evidence: the job passes its test"
rules = slurp(out"/other/job/rules.cls")
call check rules~pos('.array~of("snapshot", "nightly")') > 0 & rules~pos('"Use This"') > 0 & rules~pos('r["releasedBy"] = .array~of("tag")') > 0 & rules~pos('r["worksBy"] = .array~of("autobuilder")') > 0 & rules~pos('"package.json"') > 0 & rules~pos('r["folder"] = "downloads/builds"') > 0 & rules~pos('.array~of("project", "version", "status", "where")') > 0 & rules~pos('"client", "private", "bank"') > 0, "and its rules are what was said"
call check SysFileExists(out"/other/job/friday_sweep.rex"), "the script has the name of the job"
/* what is not known is not guessed at */
call essay "odd", .array~of("- Leave alone the folders that start with customer.", "- Delete the old ones.", "- A version works when Muse says so.", "- For each project, put older versions in older.")
call check code == 0 & next~pos("- Delete the old ones") > 0 & next~pos("- A version works when Muse says so") > 0 & next~pos("When does a version work? Nobody said.") > 0, "a sentence that is not known is given back, and what took its place is said"
call essay "nothing", .array~of("- Please sort it out.")
call check code == 2 & next~pos("**Nothing was built.**") > 0, "an essay without a rule builds nothing, and says so"
call essay "same", .array~of("- For each project, put the newest version that works in here.", "- For each project, put older versions in Here.")
call check next~pos("Two of the places have the same name") > 0, "two places with one name are seen"
/* a text of the essay never runs */
bad = 0
mark = out"/MARK"
do word over .array~of('x"; call charout "'mark'", "x"; say "', "x'; touch "mark"; '", "$(touch "mark")", "`touch "mark"`", "../../outside", "/tmp/outside", ".hidden", "-rf", 'a" || charout("'mark'","x") || "')
  /* a folder may be anywhere, and back quotes are only marks of Markdown */
  do shape over .array~of("- Leave alone the folders that start with @.", "- A package is ours when it has a @ with a name and a version.", "- A version is development when it has @ in it.", "- For each project, put older versions in @.", "- Make me a job @.", "- The job works in the folder @.")
    call essay "bad", .array~of(shape~changeStr("@", word), "- For each project, put the newest version that works in current.")
    if SysFileExists(mark) then bad = bad + 1
    folder = shape~pos("works in the folder") > 0
    if next~pos("## Not read") == 0 & \(folder & (word == "/tmp/outside" | word~left(1) == "`")) then do
      bad = bad + 1
      say "   taken:" shape~changeStr("@", word)
    end
    call SysFileDelete mark
    address system "rm -rf" out"/bad"
  end
end
call check bad == 0, "nine hostile words in six sentences: none is taken, and none runs"
address system "rm -rf" out
say "PASS plan42_jobs job from sentences:" checks "checks"
exit 0

essay:
  use arg name, lines
  f = .stream~new(out"/"name".md")
  f~open("write replace")
  f~arrayOut(lines)
  f~close
  address system "rexx" root"/bin/job.rex" out"/"name".md" out"/"name with output stem o. error stem e.
  code = rc
  next = slurp(out"/"name"/NEXT.md")
  return
check:
  use arg ok, what
  if \ok then do
    say "FAIL" what
    do i = 1 to o.0
      say "   |" o.i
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
