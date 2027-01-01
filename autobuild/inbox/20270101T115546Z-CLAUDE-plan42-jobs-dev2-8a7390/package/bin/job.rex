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
reader = .JobReader~new
reader~read(lines)
call SysMkDir outdir
call put outdir"/explanation.md", text
address system 'cp "'home'docs/THE_JOB_LANGUAGE.md" "'outdir'/JOB_LANGUAGE.md"'
knew = reader~said~items
checks = 0
failed = ""
program = reader~name~space(1, "_")".rex"
if knew > 0 then do
  call SysMkDir outdir"/job"
  address system 'cp "'home'src/ReleaseShelf.cls" "'home'src/ReleaseJob.cls" "'outdir'/job/"'
  call put outdir"/job/rules.cls", rulesText(reader)
  R = .array~new
  R~append("/*" program "-- the job '"reader~name"', made from explanation.md.")
  R~append("   rexx" program "plan      shows what it would do")
  R~append("   rexx" program "do        does it")
  R~append("   rexx" program "why PROJECT [VERSION]")
  R~append("   Its rules are in rules.cls. */")
  R~append('exit .ReleaseJob~new("'program'", jobRules())~run(.SysCArgs)')
  R~append("")
  R~append('::requires "ReleaseJob.cls"')
  R~append('::requires "rules.cls"')
  call put outdir"/job/"program, R~toString("L", "0a"x)
  test = charin(home"made/test_job.rex", 1, chars(home"made/test_job.rex"))
  call stream home"made/test_job.rex", "C", "CLOSE"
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
  when knew == 0 then call add "**Nothing was built.** No sentence of the essay is a rule of a job in the shapes of `JOB_LANGUAGE.md`."
  when failed \== "" then call add "**Built, and its test fails:**" failed
  otherwise call add "**Built.** The test makes a folder of its own and looks at each rule:" checks "checks, all pass. It has not seen your real folder: start with `plan`, which moves nothing."
end
call part "Not read", "These sentences are in no shape that is known, and nothing of them is in the job. Say them again in a shape of `JOB_LANGUAGE.md`, or agree to do without.", reader~notRead
call part "Wanted, and not in the language", "You said that these could not be said. They are not in the job.", reader~wishes
if knew > 0 then do
  call part "Decided for you", "You did not say, so the usual was taken. To change one, say it in the explanation.", reader~decided
  call part "Always so", "", .array~of("It shows what it would do before it does anything.", "Nothing is deleted, and nothing is written over.", "The contents of a file are believed, and not its name.", "A project is done whole, or put back as it was; the others go on.", "To run it again moves nothing twice.", "What you decide is kept by checksum. Other contents are asked about again.")
  call add ""
  call add "## Run it"
  call add ""
  place = ""
  if reader~rules["folder"] == "" then place = " FOLDER"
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
  do key over .array~of("folder", "spared", "manifest", "development", "releasedBy", "worksBy", "current", "released", "older", "newer", "index")
    value = rules[key]
    if value~isA(.array) then do
      out = ""
      do one over value
        out = out', "'one'"'
      end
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
