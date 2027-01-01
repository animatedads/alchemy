/* FcDoor.cls -- the free-coder door: an essay in, a package or a plain answer out.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), free-coder chat, 1 Jan 2027.
 *
 * The user's LLM writes an essay whose working lines are Plan42 statements.  The door checks it,
 * calls bin/starter.rex of plan42_statements (the plan42-harvest chat's engine, used unchanged) in
 * a contained process, and answers with one result word, the reasons and the package.
 * Local only: it opens no port and knows no accounts.  A server would call FcDoor~take.
 *
 * Result words (sphere free-coder, article free-coder.mcp):
 *   DELIVERED               built, every derived test passed; package and sha256 given
 *   REQUIRES CLARIFICATION  the essay was not accepted, or nothing in it could be built; points say why
 *   FAIL                    built, a derived test failed: not delivered
 *   INCOMPLETE              stopped at the time limit
 *   NOT RUN                 the kit or the containment was not there, or the engine itself failed
 * REFUSED (effect flags) is not in this version: no effects are recorded yet.
 *
 * Uses: P42hLogging (oorexx_logging v0.7), P42hShell and P42hHasher of oorexx_plan42_harvest.
 */
::class FcDoorGate public
/* What the door lets through.  The lines that the engine reads may hold letters, digits and the marks
   in PLAIN, and nothing else: it is a list of what is allowed and not of what is forbidden.  Without
   brackets, =, ; # and \ a text that got into derived code could not call anything.  (Until dev4 it
   was a list of forbidden marks, and "Call it shut(self,q=...):#" went through it.) */
::constant maxBytes 65536
::constant maxLines 1200
::constant maxEngineLines 400
::constant maxLineBytes 600
::constant offered "python3 oorexx"
::constant plain (xrange("UPPER") || xrange("LOWER") || xrange("DIGIT") || " .,:-%&!?+'" || '"')

::method module_version class
  return "0.1-dev5"
::method module_lastChanged class
  return "2027-01-01"

/* the numbers of the lines that starter.rex reads: those with a list mark, or all when none has one */
::method engineLines
  use strict arg lines
  marked = .array~new
  do i = 1 to lines~items
    s = lines[i]~strip
    if s~left(2) == "- " | s~left(2) == "* " | s~left(4) == "e280a2"x || " " then marked~append(i)
  end
  if marked~items > 0 then return marked
  all = .array~new
  do i = 1 to lines~items
    if lines[i]~strip \== "" then all~append(i)
  end
  return all

/* an array of points; empty when the essay may go on */
::method check
  use strict arg essay, languages
  points = .array~new
  if languages~strip == "" then points~append("No language was asked for. Known here:" self~offered~changeStr(" ", ", ")".")
  do one over languages~translate(" ", ",")~makeArray(" ")
    if one == "" then iterate
    if self~offered~wordPos(one) = 0 then points~append("The language" self~shown(one) "is not offered. Known here:" self~offered~changeStr(" ", ", ")".")
  end
  if essay~strip == "" then do
    points~append("The essay is empty.")
    return points
  end
  if essay~length > self~maxBytes then do
    points~append("The essay has" essay~length "bytes; the limit is" self~maxBytes".")
    return points
  end
  allowed = "0a0d09"x
  bad = essay~verify(xrange("20"x, "7e"x) || xrange("80"x, "ff"x) || allowed)
  if bad > 0 then do
    points~append("The essay holds a control character (hexadecimal" essay~subChar(bad)~c2x") at byte" bad".")
    return points
  end
  if essay~changeStr("0d0a"x, "0a"x)~pos("0d"x) > 0 then do
    points~append("The essay holds a carriage return that does not end a line.")
    return points
  end
  lines = essay~changeStr("0d0a"x, "0a"x)~makeArray("0a"x)
  if lines~items > self~maxLines then do
    points~append("The essay has" lines~items "lines; the limit is" self~maxLines".")
    return points
  end
  read = self~engineLines(lines)
  if read~items > self~maxEngineLines then points~append("The essay has" read~items "statement lines; the limit is" self~maxEngineLines".")
  do n over read
    s = lines[n]
    if s~length > self~maxLineBytes then points~append("Line" n "has" s~length "bytes; the limit for a statement line is" self~maxLineBytes".")
    wrong = ""
    do i = 1 to s~length
      c = s~subChar(i)
      if self~plain~pos(c) = 0 & c << "80"x & wrong~pos(c) = 0 then wrong = wrong || c
    end
    if wrong \== "" then points~append("Line" n "holds" self~named(wrong)". Say it without, in the lines the engine reads. (Paragraphs for people may hold anything, when the lines for the engine start with a dash and a blank.)")
    if points~items >= 25 then do
      points~append("There are more points like these; the first 25 are shown.")
      leave
    end
  end
  return points

/* marks by name, for an answer that a model can act on */
::method named private
  use strict arg marks
  names = .directory~new
  names["("] = "a bracket"; names[")"] = "a bracket"; names["["] = "a bracket"; names["]"] = "a bracket"
  names["{"] = "a bracket"; names["}"] = "a bracket"; names["="] = "an equals sign"; names[";"] = "a semicolon"
  names["#"] = "a hash sign"; names["\"] = "a backslash"; names["/"] = "a slash"; names["`"] = "a backquote"
  names["*"] = "a star"; names["_"] = "an underscore"; names["<"] = "a less-than sign"; names[">"] = "a greater-than sign"
  names["$"] = "a dollar sign"; names["@"] = "an at sign"; names["|"] = "a bar"; names["~"] = "a tilde"; names["^"] = "a caret"
  names["09"x] = "a tab"
  said = ""
  do i = 1 to marks~length
    word = names[marks~subChar(i)]
    if word == .nil then word = "a mark that is not allowed"
    if said~pos(word) = 0 then said = said"," word
  end
  return said~substr(3)

/* a caller's word put into an answer: short and printable */
::method shown private
  use strict arg text
  return "<"text~left(min(text~length, 20))~translate("??", "<>")">"

/* ------------------------------------------------------------------------------------------- */
::class FcDoorAnswer public
/* outcome, not "result": ooRexx sets the variable RESULT itself after every message */
::attribute outcome
::attribute points get
::attribute packagePath
::attribute sha256
::attribute checks
::attribute containment
::attribute engine
::attribute seconds
::attribute nextText

::method module_version class
  return "0.1-dev5"
::method module_lastChanged class
  return "2027-01-01"

::method init
  expose outcome points packagePath sha256 checks containment engine seconds nextText
  outcome = "NOT RUN"
  points = .array~new
  packagePath = ""; sha256 = ""; checks = 0; containment = "none"; engine = ""; seconds = 0; nextText = ""

/* the text that goes back to the caller */
::method string
  expose outcome points packagePath sha256 checks containment engine seconds nextText
  out = .array~new
  out~append("RESULT:" outcome)
  if engine \== "" then out~append("ENGINE:" engine)
  out~append("CONTAINMENT:" containment)
  out~append("SECONDS:" seconds)
  if checks > 0 then out~append("CHECKS:" checks)
  if packagePath \== "" then do
    out~append("PACKAGE:" packagePath)
    out~append("SHA256:" sha256)
  end
  do p over points
    out~append("POINT:" p)
  end
  if nextText \== "" then do
    out~append("")
    out~append(nextText)
  end
  return out~makeString("LINE", "0a"x)

/* ------------------------------------------------------------------------------------------- */
::class FcDoor public
::constant VERSION "0.1-dev5"
::constant LASTCHANGED "2027-01-01"

::method module_version class
  return "0.1-dev5"
::method module_lastChanged class
  return "2027-01-01"

/* dev42 to dev45 and dev46 to dev53 of the engine each have a way for an essay to run as code */
::method oldestEngine class
  return 54

/* settings: packages (estate packages folder), home (this package), jobs (folder for job folders),
   seconds (time limit), contain (full | any), starter (optional: another starter, for the tests),
   passEnv (REXX_PATH and LD_LIBRARY_PATH come from the caller's environment) */
::method init
  expose settings logging gate
  use strict arg settings, logging
  gate = .FcDoorGate~new

/* the newest plan42_statements from OLDESTENGINE on that holds bin/starter.rex, devN compared as a number; "" if none */
::method latestEngine class
  use strict arg packages
  stem = "plan42_statements_v0.1-dev"
  best = -1; found = ""
  call SysFileTree packages"/"stem"*", "dirs.", "DO"
  do i = 1 to dirs.0
    n = dirs.i~substr(dirs.i~lastPos(stem) + stem~length)
    if \n~dataType("W") then iterate
    if n < self~oldestEngine then iterate
    if SysFileExists(dirs.i"/bin/starter.rex") & n > best then do
      best = n; found = dirs.i
    end
  end
  return found

::method take
  expose settings logging gate
  use strict arg essay, languages = "python3"
  dlog = logging~for(self, "TAKE")
  answer = .FcDoorAnswer~new
  languages = languages~space(0)
  call time "R"
  dlog~log(.Log~INFO, "essay" essay~length "bytes, languages" languages~left(min(40, languages~length)))

  points = gate~check(essay, languages)
  if points~items > 0 then do
    answer~outcome = "REQUIRES CLARIFICATION"
    do p over points; answer~points~append(p); end
    dlog~log(.Log~INFO, "not accepted:" points~items "point(s); nothing was started")
    return answer
  end

  if settings["starter"] \== .nil then starter = settings["starter"]
  else do
    engine = self~class~latestEngine(settings["packages"])
    if engine == "" then do
      answer~points~append("No plan42_statements 0.1-dev54 or later with bin/starter.rex was found.")
      dlog~log(.Log~ERROR, "no engine in" settings["packages"])
      return answer
    end
    starter = engine"/bin/starter.rex"
    answer~engine = engine~substr(engine~lastPos("/") + 1)
  end

  job = self~newJob
  if job == "" then do
    answer~points~append("The job folder could not be made.")
    return answer
  end
  contain = settings["home"]"/bin/contain.sh"
  q = .P42hShell
  home = value("HOME", , "ENVIRONMENT")
  prlimit = "prlimit --as=4294967296 --fsize=52428800 --nofile=256 --core=0"
  probe = q~run("env DOOR_HOME="q~q(home) prlimit "bash" q~q(contain) "probe" q~q(job))
  facts = ""
  do line over probe["out"]; facts = facts line; end
  facts = facts~space
  missing = ""
  do fact over .array~of("network=closed", "files=readonly", "memory=limited", "time=limited")
    if facts~wordPos(fact) = 0 then missing = missing"," fact
  end
  full = probe["rc"] = 0 & missing == ""
  if full then answer~containment = facts
  else answer~containment = ("not complete:" facts "(rc" probe["rc"]")")~space
  dlog~log(.Log~INFO, "containment" answer~containment)
  if \full & settings["contain"] \== "any" then do
    answer~points~append("Nothing was started: this machine does not hold the door's limits. Missing:" missing~substr(3)".")
    dlog~log(.Log~ERROR, "not contained; nothing was started")
    return answer
  end

  ignore = q~writeText(job"/essay.md", essay)
  seconds = settings["seconds"]
  env = "env -i PATH="q~q(value("PATH", , "ENVIRONMENT")) "HOME="q~q(job) "DOOR_HOME="q~q(home) "LANG=C.UTF-8"
  ignore = q~run("mkdir" q~q(job"/.tmp"))       /* ooRexx keeps its rxapi socket in TMPDIR */
  env = env "TMPDIR="q~q(job"/.tmp") "PLAN42_QUIET=1 PYTHONDONTWRITEBYTECODE=1 ESTATE_PACKAGES="q~q(settings["packages"])
  do name over .array~of("REXX_PATH", "LD_LIBRARY_PATH")
    env = env name"="q~q(value(name, , "ENVIRONMENT"))
  end
  limits = "timeout -k 5" seconds prlimit
  command = "rexx" q~q(starter) "essay.md out" q~q(languages)
  if full then command = "bash" q~q(contain) "run" q~q(job) command
  else command = "sh -c" q~q("cd" q~q(job) "&& exec" command)
  dlog~log(.Log~INFO, "engine starts, limit" seconds "s:" starter)
  r = q~run(env limits command)
  answer~seconds = time("E")~format(, 1)
  dlog~log(.Log~INFO, "engine ended rc" r["rc"] "after" answer~seconds "s")
  k = ""
  do line over r["out"]
    if line~abbrev("BUILT:") then parse var line "CHECKS:" k "FAILED:"
  end
  if k~strip~dataType("W") then answer~checks = k~strip

  nextText = q~readText(job"/out/NEXT.md")
  /* starter.rex does not pass on what its first step wrote to the error stream: ask that step again */
  if r["rc"] \= 0 & r["rc"] \= 3 & r["rc"] \= 4 & settings["starter"] == .nil then do
    first = starter~left(starter~lastPos("/"))"plan42.rex"
    command = "rexx" q~q(first) "out/built_from.p42 why" q~q(languages) "plan"
    if full then command = "bash" q~q(contain) "run" q~q(job) command
    else command = "sh -c" q~q("cd" q~q(job) "&& exec" command)
    w = q~run(env limits command)
    dlog~log(.Log~WARN, "the engine's first step alone: rc" w["rc"])
    do i = max(1, w["out"]~items - 7) to w["out"]~items; dlog~log(.Log~WARN, "engine out:" w["out"][i]~left(min(300, w["out"][i]~length))); end
    do i = 1 to min(12, w["err"]~items); dlog~log(.Log~WARN, "engine err:" w["err"][i]~left(min(300, w["err"][i]~length))); end
  end
  select
    when r["rc"] = 124 | r["rc"] = 137 then do
      answer~outcome = "INCOMPLETE"
      answer~points~append("The time limit of" seconds "seconds was reached. Say less in one call.")
    end
    when nextText == .nil then do
      answer~outcome = "NOT RUN"
      answer~points~append("The engine gave no answer (rc" r["rc"]").")
      do i = 1 to min(5, r["err"]~items); dlog~log(.Log~ERROR, "engine:" r["err"][i]); end
    end
    when r["rc"] = 2 then do
      answer~outcome = "REQUIRES CLARIFICATION"
      answer~nextText = nextText
    end
    when r["rc"] = 4 then do
      answer~outcome = "NOT RUN"
      answer~points~append("The engine itself failed. That is a fault of ours and not of the essay; job folder" job~substr(job~lastPos("/") + 1)".")
      answer~nextText = nextText
    end
    when r["rc"] = 3 then do
      answer~outcome = "FAIL"
      answer~points~append("A derived test failed. The package is not delivered.")
      answer~nextText = nextText
    end
    when r["rc"] = 0 then do
      odd = self~notPlain(job)
      if odd \== "" then do
        answer~outcome = "FAIL"
        answer~points~append("The package holds something that is not a plain file:" odd". It is not delivered.")
      end
      else do
        answer~outcome = "DELIVERED"
        answer~packagePath = job"/out.tar.gz"
        answer~sha256 = .P42hShell~run("sha256sum" q~q(job"/out.tar.gz"))["out"][1]~word(1)
        answer~nextText = nextText
      end
    end
    otherwise do
      answer~outcome = "FAIL"
      answer~points~append("The engine stopped with return code" r["rc"]".")
    end
  end
  dlog~log(.Log~INFO, "result" answer~outcome "checks" answer~checks)
  return answer

/* the first thing in the job that is no file and no folder, or that was put beside the package; "" if none */
::method notPlain private
  use strict arg job
  q = .P42hShell
  r = q~run("find" q~q(job) "-mindepth 1 -path" q~q(job"/.tmp") "-prune -o ! -type f ! -type d -print")
  if r["out"]~items > 0 then return r["out"][1]~substr(job~length + 2)
  r = q~run("find" q~q(job) "-mindepth 1 -maxdepth 1 ! -name out ! -name out.tar.gz ! -name essay.md ! -name .tmp")
  if r["out"]~items > 0 then return r["out"][1]~substr(job~length + 2)
  return ""

::method newJob private
  expose settings
  q = .P42hShell
  r = q~run("mkdir -p" q~q(settings["jobs"]) "&& mktemp -d" q~q(settings["jobs"]"/job-XXXXXXXX"))
  if r["rc"] \= 0 | r["out"]~items = 0 then return ""
  /* the real path: the containment compares it with the mount table */
  return q~run("realpath" q~q(r["out"][1]))["out"][1]

::requires "P42hSupport.cls"
