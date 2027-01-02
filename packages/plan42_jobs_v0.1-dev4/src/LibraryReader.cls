/* LibraryReader.cls -- the job "a new version of a shared library", said in sentences.
 * Each sentence has a known shape (docs/THE_JOB_LANGUAGE.md, part B).
 * Architecture: Tom Dyer.  Brief: 6.3 Astra.  Code: Claude (Opus 5.6), 2 Jan 2027.
 */
::class LibraryReader public inherit JobWords
::attribute rules get
::attribute name get
::attribute package get
::attribute notRead get
::attribute wishes get
::attribute decided get
::attribute said get

::method init
  expose rules name package notRead wishes decided said
  rules = .LibraryShelf~usualRules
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
    name = "new library"
    decided~append("The job has no name. It is called 'new library'.")
  end
  self~usual("uses", "When does a project use the library? Nobody said.", "when it has a copy of it, or when a file of it names it")
  self~usual("machine", "What of a project that takes the library from the machine? Nobody said.", "the version it asks for is changed, and nothing else")
  self~usual("history", "Which files are history? Nobody said.", "those that start with" self~listed(rules["history"]))
  self~usual("next", "Does a project that was changed get the next version? Nobody said.", "yes, and the one before stays beside it")
  self~usual("package", "Is a package made of each project that was changed? Nobody said.", "yes, one zip each; nobody sends it")
  self~usual("report", "What is in the report? Nobody said.", "the project, the version it was on, what was changed, what passed, what failed and what was not clear")
  if rules["folder"] == "" then decided~append("In which folder are the projects? Nobody said. **Give it each time you run the job.**")
  if rules["new"] == "" then decided~append("Where is the new library? Nobody said. **Give it each time, with new=FOLDER.**")

::method sentence
  expose rules name package wishes said
  use arg text
  s = text~lower~space
  if s~abbrev("i cannot say:") then do
    wishes~append(text~substr(text~pos(":") + 1)~strip)
    return .true
  end
  if s~abbrev("make me a job ") then do
    what = text~space~substr(15)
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
  do lead over .array~of("the job works in the folder ", "the projects are in the folder ")
    if s~abbrev(lead) then return self~place("folder", text~space~substr(lead~length + 1))
  end
  if s~abbrev("the library is ") then do
    what = text~space~substr(16)
    if \self~plain(what) | what~words \== 1 then return .false
    rules["library"] = what
    said~put("library")
    return .true
  end
  do lead over .array~of("the new one is in the folder ", "the new library is in the folder ")
    if s~abbrev(lead) then return self~place("new", text~space~substr(lead~length + 1))
  end
  if s~abbrev("a project uses the library when ") | s~abbrev("a project uses the library only when ") then do
    how = .array~new
    do one over s~substr(s~pos(" when ") + 6)~changeStr(", or when ", "|")~changeStr(" or when ", "|")~makeArray("|")
      one = one~strip
      if one == "it has a copy of it" then how~append("copy")
      else if one == "a file of it names it" | one == "a file names it" then how~append("name")
      else return .false
    end
    return self~set("uses", how)
  end
  if s == "for each project that has a copy, put the new one in the place of the old one" then return .true
  if s~abbrev("for each project that takes it from the machine, ") then do
    what = s~substr(50)
    if what == "change only the version it asks for" then rules["machine"] = "version"
    else if what == "leave it alone" | what == "change nothing" then rules["machine"] = "leave"
    else return .false
    said~put("machine")
    return .true
  end
  do lead over .array~of("leave alone the files that start with ", "leave alone the files ")
    if s~abbrev(lead) then return self~set("history", self~items(text~space~substr(lead~length + 1)))
  end
  if s == "give each project that was changed the next version" then return self~yes("next", "yes")
  if s == "leave the version of each project as it is" then return self~yes("next", "no")
  if s~abbrev("leave alone the projects with ") & s~pos(" in the name until there is a folder ") > 0 then do
    plain = text~space
    at = plain~lower~pos(" in the name until there is a folder ")
    words = self~items(plain~substr(31, at - 31))
    place = plain~substr(at + 37)~strip
    if words~items == 0 | \self~plain(self~bare(place), "/") then return .false
    do w over words
      if \self~plain(w) then return .false
    end
    rules["waits"] = words~~append(place)
    said~put("waits")
    return .true
  end
  if s == "run the tests of each project as its integration.json says" then return .true
  if s == "when the tests of a project fail, leave that project as it was and go on with the others" then return .true
  if s == "when somebody changed a copy, ask me" then return .true
  if s == "make a package of each project that was changed" then return self~yes("package", "yes")
  if s == "make no packages" then return self~yes("package", "no")
  if s~abbrev("write a report with ") then do
    known = .directory~new
    known["project"] = "project"
    known["version it was on"] = "was"
    known["version it is on"] = "library"
    known["what was changed"] = "changed"
    known["what passed"] = "passed"
    known["what failed"] = "failed"
    known["what was not clear"] = "unclear"
    columns = .array~new
    do one over self~items(s~substr(21))
      if one~word(1) == "the" then one = one~subword(2)
      if \known~hasIndex(one) then return .false
      columns~append(known[one])
    end
    return self~set("report", columns)
  end
  return .false

/* a place may be anywhere: ~/x, /x, x/y */
::method bare
  use arg place
  return place~strip("L", "/")~strip("L", "~")~strip("L", "/")

::method place
  expose rules said
  use arg key, place
  if \self~plain(self~bare(place), "/") then return .false
  rules[key] = place
  said~put(key)
  return .true

::method yes
  expose rules said
  use arg key, answer
  rules[key] = answer
  said~put(key)
  return .true

::requires "LibraryShelf.cls"
::requires "JobWords.cls"
