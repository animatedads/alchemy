/* plan42.rex -- Plan42 statements -> the intermediate -> code.
 *
 *   rexx plan42.rex STATEMENTS OUTDIR [LANGUAGES] [plan | execute | run]
 *
 * Plan, clarify, execute -- the states are the Intention Service's:
 *   UNKNOWN  a statement has no known shape
 *   CLARIFY  a point is open; each has numbered choices
 *   CONFIRM  every point is settled; the picture waits for "Yes."
 *   READY    confirmed; code may be derived
 *
 *   plan     read the statements, write OUTDIR/clarify.txt (the text for the
 *            second call to the model), derive nothing
 *   execute  derive and test, and only when the state is READY (rc 4 if not)
 *   run      the bench: take choice 1 of every open point without asking,
 *            derive and test.  Not for work that somebody will use.
 *   (none)   as run, without the tests
 *
 * The model's reply is added to the end of STATEMENTS:
 *   Clarify N: K.          choice K of point N
 *   Clarify N: STATEMENT.  a statement in a known shape, read into the plan
 *   Yes. / No.             the picture is right / is not
 *   Start over.            earlier replies are dropped
 *
 * LANGUAGES is a comma list of python3, java, c, oorexx, rpg3, rules, objc (default:
 * the first four; rpg3 is tested on AlchemyOS4 and rules on the estate's rules
 * engine, which REXX_PATH must reach).
 * Writes OUTDIR/intermediate.json, OUTDIR/report.txt and one folder per
 * language.  Return code: 0 done; 2 a statement was not known, nothing is
 * derived; 3 a derived test failed; 4 execute asked for and not READY.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), plan42-harvest chat,
 * 29 Dec 2026.
 */
signal on syntax
parse arg statements outdir languages mode briefFile
if wordpos(languages, "run plan execute") > 0 then do
  mode = languages
  languages = ""
end
if statements == "" | outdir == "" then do
  say "usage: rexx plan42.rex STATEMENTS OUTDIR [LANGUAGES] [plan | execute | run]"
  exit 1
end
if languages == "" then languages = "python3,java,c,oorexx"
/* dev46: these go to the shell */
if (outdir languages)~verify("'"||'"`$;&|<>()*?!\' || "0a0d00"x, "M") > 0 then do
  say "a path or a language has a character that the shell would act on; nothing is done."
  exit 1
end

/* the running progress log goes through the estate's logging framework, to
   the error stream; the report on the output stream stays as it was */
tool = .P42Tool~new
.local~p42tool = tool
tool~progress("plan42_statements" .P42Reader~new~module_version": reading" statements)

report = .array~new
call note report, "Plan42 statements" .P42Reader~new~module_version", from" statements

if .stream~new(statements)~query("exists") == "" then do
  say "no such file:" statements
  exit 1
end
text = .stream~new(statements)~charin(1, .stream~new(statements)~chars)
reader = .P42Reader~new
model = reader~read(text)
call note report, "READ:" model~facts~items "facts"
tool~progress(model~facts~items "facts," model~questions~items "questions")

call SysMkDir outdir
call writeFile outdir"/intermediate.json", .array~of(.P42Json~text(model~facts))

if model~questions~items > 0 then do
  call note report, "STATUS: UNKNOWN"
  call note report, "QUESTIONS: these must be answered first; nothing is derived."
  do q over model~questions
    call note report, "  ?" q
  end
  call writeFile outdir"/report.txt", report
  exit 2
end

do f over model~facts
  if f~status == "replaced" then call note report, "CORRECTED: line" f~line "('"f~text"') was replaced by line" f~replacedBy"."
end
do n over model~notes
  call note report, "NOTE:" n
end

/* the numbers of the points are those of the plan without its replies, so a
   reply that adds a statement does not move them */
bare = .array~new
do line over text~makearray
  low = line~strip~lower
  if low~abbrev("clarify ") | low == "yes." | low == "no." | low == "start over." then iterate
  bare~append(line)
end
first = .P42Builder~new~build(.P42Reader~new~read(bare~makeString("L", "0a"x)))
numberOf = .directory~new
keyOf = .array~new
do pt over first~points
  keyOf~append(pt~key)
  numberOf[pt~key] = keyOf~items
end
builder = .P42Builder~new
builder~settled = .directory~new
do n over model~answers~allIndexes
  if n >= 1 & n <= keyOf~items then builder~settled[keyOf[n]] = model~answers[n]
  else call note report, "NOTE: there is no point" n"; the reply 'Clarify" n":" model~answers[n]"' is not used."
end
c = builder~build(model)
do line over c~remembered
  call note report, "REMEMBERED:" line
end
do line over c~placed
  call note report, "RULE PLACED:" line
end
do line over c~remarks
  call note report, "REMARK:" line
end
do pt over c~points
  if \numberOf~hasIndex(pt~key) then do
    keyOf~append(pt~key)
    numberOf[pt~key] = keyOf~items
  end
  n = numberOf[pt~key]
  if pt~settled then do
    took = pt~reply
    if pt~reply~datatype("W") then took = pt~choices[pt~reply]
    call note report, "SETTLED" n":" pt~text "->" took
  end
  else do
    call note report, "CLARIFY" n":" pt~text
    do k = 1 to pt~choices~items
      call note report, "    ["k"]" pt~choices[k]
    end
    if pt~why \== "" then call note report, "    the reply '"pt~reply"' was not taken:" pt~why
  end
end
do line over c~answers
  call note report, "ANSWER:" line
end
do line over c~follows
  call note report, "FOLLOWS:" line~substr(13)
end
/* a brief's own checks: rexx bin/plan42.rex STATEMENTS OUT LANGUAGES MODE CHECKS */
if briefFile~strip \== "" then do
  /* dev22: several files with a comma between: the brief, then a file of words */
  blines = .array~new
  rest = briefFile~strip
  missing = ""
  do while rest \== ""
    parse var rest one "," rest
    bf = .stream~new(one~strip)
    if bf~query("exists") == "" then missing = one~strip
    else do
      bf~open("read")
      do while bf~lines > 0
        blines~append(bf~lineIn)
      end
      bf~close
    end
  end
  if missing \== "" then call note report, "BRIEF: the file" missing "is not there"
  else do
    do line over .P42Builder~new~brief(c, c~ranges, blines)
      call note report, line
    end
  end
end
call note report, "STATUS:" c~status
tool~progress("state" c~status":" c~classes~items "classes," c~points~items "points to clarify," c~tests~items "test steps")
call writeFile outdir"/clarify.txt", clarifyText(c, numberOf)
if mode == "plan" then do
  call note report, "PLAN: the text for the second call is in" outdir"/clarify.txt"
  call writeFile outdir"/report.txt", report
  exit 0
end
if mode == "execute" & c~status \== "READY" then do
  call note report, "EXECUTE: refused. The state must be READY; it is" c~status". Nothing is derived."
  call writeFile outdir"/report.txt", report
  exit 4
end
if mode == "execute" then mode = "run"

failed = 0
do language over languages~makearray(",")
  if c~usesAutos & wordPos(language, "python3 oorexx rpg3") == 0 then do
    call note report, "DERIVE:" language": a change by itself ('When the X is ..., the Y becomes ...') is not derived in this language yet (it is in python3, oorexx and rpg3); nothing is written."
    iterate
  end
  if (c~usesDays | c~usesEmpty == .true) & wordPos(language, "python3 oorexx java") == 0 then do
    call note report, "DERIVE:" language": a day that the clock gives, or that may be empty, and 'must not be empty' in an action are not derived in this language yet (they are in python3, oorexx and java); nothing is written."
    iterate
  end
  if c~dates~items > 0 & wordPos(language, "python3 oorexx rpg3 java") == 0 then do
    call note report, "DERIVE:" language": a day that is typed and kept in a list is not derived in this language yet (it is in python3, oorexx and java); nothing is written."
    iterate
  end
  select
    when language == "python3" then emitter = .P42EmitPython~new
    when language == "java" then emitter = .P42EmitJava~new
    when language == "c" then emitter = .P42EmitC~new
    when language == "oorexx" then emitter = .P42EmitOoRexx~new
    when language == "rpg3" then emitter = .P42EmitRpg3~new
    when language == "rules" then emitter = .P42EmitRules~new
    when language == "objc" then emitter = .P42EmitObjC~new
    otherwise do
      call note report, "DERIVE:" language": there is no emitter for this language yet."
      iterate
    end
  end
  base = outdir"/"language
  call SysMkDir base
  tool~progress("deriving" language)
  count = 0
  do file over emitter~emit(c)
    parse value file~path~reverse with . "/" folder
    if folder \== "" then call SysMkDir base"/"folder~reverse
    if language \== "rpg3" then call articles file~lines, c      -- a line of RPG III and of DDS has no room
    call writeFile base"/"file~path, file~lines
    count = count + 1
  end
  call note report, "DERIVE:" language":" count "files in" base
  if c~lists~items > 0 & wordPos(language, "python3 oorexx rpg3 java") == 0 then call note report, "DERIVE:" language": the list and its storage are not derived in this language yet (they are in python3, oorexx, rpg3 and java)."
  if c~views~items > 0 & wordPos(language, "python3 oorexx") == 0 then call note report, "DERIVE:" language": the views are not derived in this language yet (they are in python3 and oorexx)."
  do line over emitter~notes
    call note report, "DERIVE:" language":" line
  end
  if mode == "run" then do
    do run over emitter~runs
      where = base
      if run~where \== "" then where = base"/"run~where
      tool~progress("testing" language":" run~command)
      started = time("E")
      address system "cd" where "&&" run~command with output stem out.
      code = rc
      took = (time("E") - started)~format(, 1)
      if code == 0 then tool~progress("passed in" took "s:" run~command)
      else tool~warn("FAILED rc" code "in" took "s:" run~command)
      last = ""
      if out.0 > 0 then last = out.[out.0]
      if code == 0 then call note report, "TEST:" language":" last
      else do
        failed = failed + 1
        call note report, "TEST:" language": FAILED rc" code":" last "("run~command")"
      end
    end
  end
end
call writeFile outdir"/report.txt", report
tool~progress("done:" failed "failed; report in" outdir"/report.txt")
if failed > 0 then exit 3
exit 0

syntax:
  if .local~hasEntry("p42tool") then .local~p42tool~warn("condition" rc "at line" sigl":" condition("C") condition("D"))
  say "plan42.rex: condition" rc "at line" sigl":" condition("C") condition("D")
  say condition("O")~message
  /* where it happened, for whoever repairs it */
  do frame over condition("O")~traceback
    say frame
  end
  exit 9

/* the text for the second call: every open point, the picture, and how to reply */
::routine clarifyText
  use arg c, numberOf
  T = .array~new
  open = 0
  do pt over c~points
    if \pt~settled then open = open + 1
  end
  T~append("Your statements were read. Before any code is made, check that the picture is right.")
  T~append("")
  if open > 0 then do
    T~append("POINTS TO CLARIFY")
    T~append("")
    do pt over c~points
      if pt~settled then iterate
      T~append(numberOf[pt~key]"." pt~text)
      do k = 1 to pt~choices~items
        T~append("    ["k"]" pt~choices[k])
      end
      if pt~statementToo then T~append("    or a statement in one of the shapes you were given")
      T~append("")
    end
  end
  T~append("THE PICTURE: what will be built from your statements")
  T~append("")
  do line over c~picture
    T~append("- "line)
  end
  T~append("")
  T~append("HOW TO REPLY")
  T~append("")
  T~append("Write one line for each point above. Use the number of the point and the number of the choice:")
  T~append("    Clarify 2: 1.")
  T~append("If a point lets you, you may give a statement in place of a choice:")
  T~append("    Clarify 3: The level must not go over 9000.")
  T~append("If the picture is wrong, write the statements that put it right, in the shapes you were given.")
  T~append("Then write one last line:")
  T~append("    Yes.      the picture is right, with your replies")
  T~append("    No.       the picture is still not right")
  T~append("Write nothing else.")
  return T

/* The tool as an object, so that the estate's logging framework has a class
   and a method to hang its rule on (oorexx_logging 0.7 selects by class and
   method).  ToolProgress of oorexx_logging_stream_target 0.1 gives one service,
   one stream target and one rule, and the logger.

   The framework is looked for, in this order:
     PLAN42_LOGGING            the folder that holds LogStreamTarget.cls
     ESTATE_PACKAGES           a folder of estate packages
     ../../                    this package's own packages folder, in the repository
   If it is not there the progress lines are plain text, and the first line
   says so.  PLAN42_QUIET=1 turns the progress log off. */
::class P42Tool public
::method init
  expose logger info warn plain quiet
  logger = .nil
  plain = .true
  quiet = (value("PLAN42_QUIET", , "ENVIRONMENT") == "1")
  if quiet then return
  parse source . . me
  here = filespec("location", me)
  name = "oorexx_logging_stream_target_v0.1/src/LogStreamTarget.cls"
  places = .array~new
  given = value("PLAN42_LOGGING", , "ENVIRONMENT")
  if given \== "" then places~append(given"/LogStreamTarget.cls")
  estate = value("ESTATE_PACKAGES", , "ENVIRONMENT")
  if estate \== "" then places~append(estate"/"name)
  places~append(here"../../"name)
  do path over places
    if \SysFileExists(path) then iterate
    signal on syntax name noFramework
    package = .Package~new(path)
    levels = package~findClass("Log")
    info = levels~info
    warn = levels~warn
    logger = package~findClass("ToolProgress")~new("plan42", self, "PROGRESS")~logger
    plain = .false
    return
  end
noFramework:
  logger = .nil
  plain = .true
  .error~lineOut("plan42: oorexx_logging_stream_target is not reachable (set ESTATE_PACKAGES); progress is plain text")

::method progress
  expose logger info plain quiet
  use arg text
  if quiet then return
  if plain then .error~lineOut("plan42:" text)
  else logger~log(info, text)

::method warn
  expose logger warn plain quiet
  use arg text
  if quiet then return
  if plain then .error~lineOut("plan42: WARN" text)
  else logger~log(warn, text)

/* .true when the progress log goes through oorexx_logging */
::method framework
  expose plain
  return \plain

::routine note
  use arg report, line
  say line
  report~append(line)

/* "a order" is not English: the name of a thing that begins with a vowel has "an" */
::routine articles
  use arg lines, c
  do cls over c~classes
    if "aeio"~pos(cls~name~left(1)~lower) == 0 then iterate
    do i = 1 to lines~items
      if lines[i]~pos("a "cls~name) == 0 & lines[i]~pos("A "cls~name) == 0 then iterate
      do before over .array~of(" ", '"', "'", "(", ">")
        lines[i] = lines[i]~changestr(before"a "cls~name, before"an "cls~name)~changestr(before"A "cls~name, before"An "cls~name)
      end
    end
  end

::routine writeFile
  use arg path, lines
  s = .stream~new(path)
  s~open("write replace")
  do line over lines
    s~lineout(line)
  end
  s~close

::requires "../src/Plan42Statements.cls"
::requires "../src/Plan42Emit.cls"
::requires "../src/Plan42EmitRpg3.cls"
::requires "../src/Plan42EmitRules.cls"
::requires "../src/Plan42EmitObjC.cls"
