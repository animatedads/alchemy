/* job.rex -- one call: a job said in sentences in, a tested script out.
 *
 *   rexx job.rex EXPLANATION NEWFOLDER
 *
 * EXPLANATION is an essay: its lines that start with "- " are read, by the
 * shapes of docs/THE_JOB_LANGUAGE.md.  NEWFOLDER gets
 *   NEXT.md          what was built, what was decided for you, what was not read
 *   explanation.md   the essay, unchanged
 *   JOB_LANGUAGE.md  every sentence that is known
 *   job/             the script, its rules, its test
 * Return code: 0 built, its test passes; 2 nothing built; 3 its test fails.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 Jan 2027.
 */
args = .SysCArgs
if args~items \== 2 then do
  say "usage: rexx job.rex EXPLANATION NEWFOLDER"
  exit 1
end
essay = args[1]
outdir = args[2]~strip("T", "/")
if outdir~verify("'" || '"`$;&|<>()*?!\' || "0a0d00"x, "M") > 0 then do
  say "the name of the folder has a character that the shell would act on; nothing is done."
  exit 1
end
if stream(essay, "C", "QUERY EXISTS") == "" then do
  say "no such file:" essay
  exit 1
end
if SysFileExists(outdir) then do
  say outdir "is there already. Give a new folder: nothing of yours is written over."
  exit 1
end
parse source . . me
home = me~left(me~lastPos("/"))"../"
text = charin(essay, 1, chars(essay))
call stream essay, "C", "CLOSE"
lines = .array~new
do line over text~translate(" ", "0d09"x)~makeArray
  s = line~strip
  if s~left(2) == "- " | s~left(2) == "* " then lines~append(s~substr(3)~strip~changeStr("**", "")~changeStr("`", ""))
end
if lines~items == 0 then do line over text~translate(" ", "0d09"x)~makeArray
  s = line~strip
  if s \== "" & s~left(1) \== "#" & s~left(1) \== ">" then lines~append(s)
end
/* which kind of job is it?  One that names a library brings a new version of it to the projects */
kind = "releases"
do line over lines
  low = line~lower~space
  if low~abbrev("i cannot say") then iterate
  if low~pos("the library") > 0 | low~pos("the new library") > 0 then kind = "library"
  if low~pos("take my changes across") > 0 | low~abbrev("my version is in") then kind = "submit"
  if kind == "submit" then leave
end
if kind == "submit" then reader = .SubmitReader~new
else if kind == "library" then reader = .LibraryReader~new
else reader = .JobReader~new
reader~read(lines)
call SysMkDir outdir
call put outdir"/explanation.md", text
knew = reader~said~items
if kind == "library" then if reader~rules["library"] == "" then knew = 0
/* one sentence of that kind is enough: the rest is usual */
if kind == "submit" then knew = max(knew, 1)
/* nothing known: it may want either kind of job */
language = "THE_JOB_LANGUAGE.md"
if kind == "library" then language = "THE_JOB_LANGUAGE_LIBRARY.md"
if kind == "submit" then language = "THE_JOB_LANGUAGE_SUBMIT.md"
address system 'cp "'home'docs/'language'" "'outdir'/JOB_LANGUAGE.md"'
if knew == 0 & kind == "releases" then address system 'cp "'home'docs/THE_JOB_LANGUAGE_LIBRARY.md" "'home'docs/THE_JOB_LANGUAGE_SUBMIT.md" "'outdir'/"'
checks = 0
failed = ""
program = reader~name~space(1, "_")".rex"
if knew > 0 then do
  call SysMkDir outdir"/job"
  address system 'cp "'home'src/JobTools.cls" "'outdir'/job/"'
  if kind == "submit" then address system 'cp "'home'src/SubmitShelf.cls" "'home'src/SubmitJob.cls" "'home'src/LibraryShelf.cls" "'home'src/SmallJson.cls" "'outdir'/job/"'
  else if kind == "library" then address system 'cp "'home'src/LibraryShelf.cls" "'home'src/LibraryJob.cls" "'home'src/SmallJson.cls" "'outdir'/job/"'
  else address system 'cp "'home'src/ReleaseShelf.cls" "'home'src/ReleaseJob.cls" "'outdir'/job/"'
  call put outdir"/job/rules.cls", rulesText(reader)
  R = .array~new
  R~append("/*" program "-- the job '"reader~name"', made from explanation.md.")
  R~append("   rexx" program "plan      shows what it would do")
  R~append("   rexx" program "do        does it")
  if kind == "submit" then R~append("   rexx" program "why FILE, mine CHECKSUM, theirs CHECKSUM")
  else if kind == "library" then R~append("   rexx" program "why PROJECT")
  else R~append("   rexx" program "why PROJECT [VERSION]")
  R~append("   Its rules are in rules.cls. */")
  class = "ReleaseJob"
  if kind == "library" then class = "LibraryJob"
  if kind == "submit" then class = "SubmitJob"
  R~append('exit .'class'~new("'program'", jobRules())~run(.SysCArgs)')
  R~append("")
  R~append('::requires "'class'.cls"')
  R~append('::requires "rules.cls"')
  call put outdir"/job/"program, R~toString("L", "0a"x)
  made = home"made/test_job.rex"
  if kind == "library" then made = home"made/test_library.rex"
  if kind == "submit" then made = home"made/test_submit.rex"
  test = charin(made, 1, chars(made))
  call stream made, "C", "CLOSE"
  call put outdir"/job/test_job.rex", test~changeStr("@PROGRAM@", program)
  /* its own classes, and not those of this package */
  address system 'cd "'outdir'/job" && REXX_PATH= rexx test_job.rex' with output stem o. error stem e.
  code = rc
  last = ""
  if o.0 > 0 then last = o.[o.0]
  do i = 1 to o.0
    if o.i~abbrev("FAIL") then failed = o.i
  end
  if code \== 0 & failed == "" then failed = "the test did not end"
  if code == 0 then parse var last "rules: " checks " "
end

N = .array~new
call add "# What to do next"
call add ""
call add "You are the model (or the person) who wrote `explanation.md`. This package was made from it in one call."
call add ""
call add "## Where it stands"
call add ""
select
  when knew == 0 & kind == "library" then call add "**Nothing was built.** The essay names no library. Say: `The library is NAME.`"
  when knew == 0 then call add "**Nothing was built.** No sentence of the essay is a rule of a job in the shapes of `JOB_LANGUAGE.md` (a folder of packages put in order), `THE_JOB_LANGUAGE_LIBRARY.md` (a new version of a shared library) or `THE_JOB_LANGUAGE_SUBMIT.md` (changes of yours, ready to submit)."
  when failed \== "" then call add "**Built, and its test fails:**" failed
  otherwise call add "**Built.** The test makes a folder of its own and looks at each rule:" checks "checks, all pass. It has not seen your real folder: start with `plan`, which changes nothing."
end
call part "Not read", "These sentences are in no shape that is known, and nothing of them is in the job. Say them again in a shape of `JOB_LANGUAGE.md`, or agree to do without.", reader~notRead
call part "Wanted, and not in the language", "You said that these could not be said. They are not in the job.", reader~wishes
if knew > 0 then do
  call part "Decided for you", "You did not say, so the usual was taken. To change one, say it in the explanation.", reader~decided
  if kind == "submit" then call part "Always so", "", .array~of("**Nothing is sent.** A person submits what is ready.", "Neither your folder nor the folder of the others is changed. What is made stands in MINE.ready, beside your folder.", "A file that only one side changed is taken from that side. Changes of both in different places are brought together; the same lines are asked about.", "A file of yours that is an older version of itself is asked about: it would bring an old fault back.", "A change of yours that is in a later version already is not taken twice. A version number that differs is no change.", "What is tested is what comes out of the package, with no class of this machine in reach that is not declared.", "What you decide is kept by checksum, and asked again when the contents change.", "To run it again changes nothing.")
  else if kind == "library" then call part "Always so", "", .array~of("It shows what it would do before it does anything.", "The work is done in a copy. Only a copy whose tests pass becomes the project, and the one before stays.", "The tests run before the change too: what failed already is said to have failed already.", "A copy of the library is known by its contents. One that is no version the job knows was changed by somebody, and is asked about and not replaced.", "A file that the new version needs and the old one did not is put beside the copy.", "A report of a test, a proof of where something came from and a page about one old version are never changed. A list of checksums is made right.", "One project that fails is left as it was, and the others go on.", "To run it again changes nothing twice, and takes up what waited.")
  else call part "Always so", "", .array~of("It shows what it would do before it does anything.", "Nothing is deleted, and nothing is written over.", "The contents of a file are believed, and not its name.", "A project is done whole, or put back as it was; the others go on.", "To run it again moves nothing twice.", "What you decide is kept by checksum. Other contents are asked about again.")
  call add ""
  call add "## Run it"
  call add ""
  place = ""
  if reader~rules["folder"] == "" then place = " FOLDER"
  if kind == "submit" then do
    given = ""
    if reader~rules["mine"] == "" then given = given "mine=FOLDER"
    if reader~rules["there"] == "" then given = given "there=FOLDER"
    call add "It needs ooRexx, git, sha256sum, zip and unzip, and what the tests of the package need."
    call add ""
    call add "```"
    call add "cd job"
    call add "rexx" program "plan" || given
    call add 'rexx' program 'do' || given '"note=WHAT CHANGED"'
    call add "rexx" program "why FILE" || given
    call add "```"
    call add ""
    call add "`there=` holds one folder for each version, the one you started from among them. That is the version in your integration.json; if not, say `base=VERSION`. `repo=` is what `${REPO_ROOT}` means in an integration.json."
    call add ""
    call add "**`do` runs the tests of your package.** Read **FOR YOU** first: while something waits for your decision, nothing is made."
  end
  else if kind == "library" then do
    new = ""
    if reader~rules["new"] == "" then new = " new=FOLDER"
    call add "It needs ooRexx and sha256sum, zip for the packages, and what the tests of the projects need."
    call add ""
    call add "```"
    call add "cd job"
    call add "rexx" program "plan"place || new "known=FOLDER repo=FOLDER"
    call add "rexx" program "do"place || new "known=FOLDER repo=FOLDER"
    call add "rexx" program "why"place "PROJECT"new
    call add "```"
    call add ""
    call add "`known=` is a folder with the older versions of the library: an unchanged copy is known by them. Without it a copy of an older version that is nowhere in the projects folder is taken for a changed one, and asked about. `repo=` is what `${REPO_ROOT}` means in an integration.json."
    call add ""
    call add "**`do` runs the tests of every project that uses the library.** They are the projects' own programs, and the job cannot know what they do."
    call add ""
    call add "Read **FOR YOU** at the end of `plan` first. Beside the projects folder FOLDER come FOLDER.report, FOLDER.packages and FOLDER.work; nothing is sent anywhere."
  end
  else do
    call add "It needs ooRexx, unzip and sha256sum, and git for the tags."
    call add ""
    call add "```"
    call add "cd job"
    call add "rexx" program "plan"place "receipts=FOLDER repo=FOLDER"
    call add "rexx" program "do"place "receipts=FOLDER repo=FOLDER"
    call add "rexx" program "why"place "PROJECT"
    call add "```"
    call add ""
    call add "`receipts=` is the folder of the autobuilder's receipts, `repo=` the git repository with the release tags. Leave out what you have not got: then that evidence is missing, and the job says so and does not guess."
    call add ""
    call add "Read **FOR YOU** at the end of `plan` first. Those are the things that the job will not choose by itself."
  end
end
call add ""
call add "Made by plan42_jobs (job.rex). Architecture: Tom Dyer. Brief: 6.3 Astra. Engine: Claude."
call put outdir"/NEXT.md", N~toString("L", "0a"x)
say "NEXT:" outdir"/NEXT.md"
say "BUILT:" (knew > 0) "CHECKS:" checks "NOT READ:" reader~notRead~items "CANNOT SAY:" reader~wishes~items
if knew == 0 then exit 2
if failed \== "" then exit 3
exit 0

add:
  parse arg line
  N~append(line)
  return

part:
  use arg title, lead, things
  if things~items == 0 then return
  N~append("")
  N~append("##" title)
  N~append("")
  if lead \== "" then do
    N~append(lead)
    N~append("")
  end
  do one over things
    N~append("- "one)
  end
  return

::routine rulesText
  use arg reader
  rules = reader~rules
  R = .array~new
  R~append("/* rules.cls -- the rules of the job '"reader~name"', read from explanation.md. */")
  R~append("::routine jobRules public")
  R~append("  r = .directory~new")
  do key over rules~allIndexes~sort
    value = rules[key]
    if value~isA(.array) then do
      out = ""
      do one over value
        out = out', "'one'"'
      end
      if out == "" then out = ", "
      R~append('  r["'key'"] = .array~of('out~substr(3)')')
    end
    else R~append('  r["'key'"] = "'value'"')
  end
  R~append("  return r")
  return R~toString("L", "0a"x)

::routine put
  use arg path, text
  s = .stream~new(path)
  s~open("write replace")
  s~charOut(text)
  if \text~endsWith("0a"x) then s~charOut("0a"x)
  s~close

::requires "JobReader.cls"
::requires "LibraryReader.cls"
::requires "SubmitReader.cls"
