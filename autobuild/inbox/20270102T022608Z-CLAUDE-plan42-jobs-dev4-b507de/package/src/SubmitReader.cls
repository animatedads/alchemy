/* SubmitReader.cls -- the job "my changes, ready to be submitted", said in sentences.
 * Each sentence has a known shape (docs/THE_JOB_LANGUAGE_SUBMIT.md).
 * Architecture: Tom Dyer.  Brief: 6.3 Astra.  Code: Claude (Opus 5.6), 2 Jan 2027.
 */
::class SubmitReader public inherit JobWords
::attribute rules get
::attribute name get
::attribute package get
::attribute notRead get
::attribute wishes get
::attribute decided get
::attribute said get

::method init
  expose rules name package notRead wishes decided said
  rules = .SubmitShelf~usualRules
  name = ""
  package = ""
  notRead = .array~new
  wishes = .array~new
  decided = .array~new
  said = .set~new

::method read
  expose rules name notRead decided
  use arg lines
  do line over lines
    rest = line~strip
    do while rest \== ""
      stop = rest~pos(". ")
      if stop == 0 then do
        s = rest
        rest = ""
      end
      else do
        s = rest~left(stop - 1)
        rest = rest~substr(stop + 2)~strip
      end
      s = s~strip~strip("T", ".")
      if s == "" then iterate
      if \self~sentence(s) then notRead~append(s)
    end
  end
  if name == "" then do
    name = "make ready"
    decided~append("The job has no name. It is called 'make ready'.")
  end
  self~usual("notes", "Which files are the release notes? Nobody said.", "those that start with CHANGELOG")
  self~usual("leftout", "Are files left out of the package? Nobody said.", "none: everything in it goes along")
  self~usual("cannot", "Are there tests that this machine cannot run? Nobody said.", "no: all of them run, and one that fails stops the job")
  self~usual("needs", "Must every class that is used be in the package? Nobody said.", "yes, or its integration.json names where it is")
  self~usual("report", "What is in the report? Nobody said.", "the version, what was mine, theirs and of both, what was left out, the tests and what is outstanding")
  if rules["mine"] == "" then decided~append("In which folder is your version? Nobody said. **Give it each time you run the job, with mine=FOLDER.**")
  if rules["there"] == "" then decided~append("In which folder are the versions that are there already? Nobody said. **Give it each time, with there=FOLDER.**")

::method sentence
  expose rules name package wishes said
  use arg text
  plain = text~space
  s = plain~lower
  if s~abbrev("i cannot say:") then do
    wishes~append(text~substr(text~pos(":") + 1)~strip)
    return .true
  end
  if s~abbrev("make me a job ") then do
    what = plain~substr(15)
    at = what~lower~pos(" in the package ")
    if at > 0 then do
      package = what~substr(at + 16)~strip
      what = what~left(at - 1)
      if \self~plain(package) then return .false
    end
    if \self~plain(what) then return .false
    name = what~lower~strip
    return .true
  end
  do pair over .array~of(.array~of("mine", "my version is in the folder "), .array~of("there", "the versions that are there are in the folder "))
    if \s~abbrev(pair[2]) then iterate
    place = plain~substr(pair[2]~length + 1)
    if \self~plain(place~strip("L", "/")~strip("L", "~")~strip("L", "/"), "/") then return .false
    rules[pair[1]] = place
    said~put(pair[1])
    return .true
  end
  if s == "take my changes across to the newest version that is there" then return .true
  if s == "when somebody else changed the same lines, ask me" then return .true
  if s == "when a file of mine is an older version of itself, ask me" then return .true
  if s == "when a test fails, make nothing ready" then return .true
  if s == "give it the next version" then return .true
  if s~abbrev("write the new version on top of the file ") then return self~set("notes", self~items(plain~substr(42)))
  if s~abbrev("leave out the files that end with ") then do
    words = .array~new
    do w over self~items(plain~substr(35))
      words~append(w~strip("L", "."))
    end
    return self~set("leftout", words)
  end
  do lead over .array~of("leave out the folders ", "leave out the folder ")
    if s~abbrev(lead) then return self~set("folders", self~items(plain~substr(lead~length + 1)))
  end
  if s == "run the tests as its integration.json says" then return .true
  if s~abbrev("do not run the tests with ") & s~pos(" in the name: they need ") > 0 then do
    at = s~pos(" in the name: they need ")
    words = self~items(plain~substr(27, at - 27))
    if words~items == 0 then return .false
    return self~set("cannot", words~~append(plain~substr(at + 24)~strip))
  end
  if s == "every class that it uses must be in it, or be named in its integration.json" then return self~yes("needs", "yes")
  if s == "make a package of it" then return self~yes("package", "yes")
  if s == "make no package" then return self~yes("package", "no")
  if s == "show me the command that submits it" then return self~yes("command", "yes")
  if s == "do not show the command that submits it" then return self~yes("command", "no")
  if s~abbrev("write a report with ") then do
    known = .directory~new
    known["version"] = "version"
    known["what was mine"] = "mine"
    known["what somebody else changed"] = "theirs"
    known["what both changed"] = "both"
    known["what was left out"] = "leftout"
    known["what passed"] = "passed"
    known["what was not run"] = "notrun"
    known["what is outstanding"] = "outstanding"
    columns = .array~new
    do one over self~items(s~substr(21))
      if one~word(1) == "the" then one = one~subword(2)
      if \known~hasIndex(one) then return .false
      columns~append(known[one])
    end
    return self~set("report", columns)
  end
  return .false

::method yes
  expose rules said
  use arg key, answer
  rules[key] = answer
  said~put(key)
  return .true

::requires "SubmitShelf.cls"
::requires "JobWords.cls"
