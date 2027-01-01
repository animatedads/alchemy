/* JobReader.cls -- a job said in sentences becomes the rules of the job.
 *
 * Each sentence has a known shape (docs/THE_JOB_LANGUAGE.md).  One that has not
 * is not guessed at: it is given back.  What was not said is decided by the
 * developer's usual rules, and that is said too.
 *
 * Architecture: Tom Dyer.  Brief: 6.3 Astra.  Code: Claude (Opus 5.6), 1 Jan 2027.
 */
::class JobReader public
::attribute rules get
::attribute name get
::attribute package get
::attribute notRead get
::attribute wishes get
::attribute decided get
::attribute said get

::method init
  expose rules name package notRead wishes decided said
  rules = .ReleaseShelf~usualRules
  name = ""
  package = ""
  notRead = .array~new
  wishes = .array~new
  decided = .array~new
  said = .set~new

::method read
  expose rules name notRead decided said
  use arg lines
  /* what the essay says takes the place of the usual list as a whole */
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
    name = "tidy releases"
    decided~append("The job has no name. It is called 'tidy releases'.")
  end
  self~usual("spared", "Which folders are left alone? Nobody said.", "those that start with" self~listed(rules["spared"]))
  self~usual("manifest", "How is a package of yours known? Nobody said.", "by an" rules["manifest"] "with a name and a version")
  self~usual("development", "Which versions are development? Nobody said.", "those with" self~listed(rules["development"]) "in them")
  self~usual("releasedBy", "When is a version released? Nobody said.", "when git has a tag for it, or when you said so")
  self~usual("worksBy", "When does a version work? Nobody said.", "when the autobuilder passed it, or when its test report says PASS")
  self~usual("current", "Where does the newest version that works go? Nobody said.", rules["current"])
  self~usual("released", "Where does the last release go? Nobody said.", rules["released"])
  self~usual("older", "Where do older versions go? Nobody said.", rules["older"])
  self~usual("newer", "What about a newer version with no evidence? Nobody said.", "it is left where it is")
  self~usual("index", "What is in the index? Nobody said.", self~listed(rules["index"]))
  if rules["folder"] == "" then decided~append("In which folder does the job work? Nobody said. **Give it each time you run the job.**")
  places = .array~of(rules["current"]~lower, rules["released"]~lower, rules["older"]~lower)
  if .set~new~~putAll(places)~items < 3 then do
    notRead~append("Two of the places have the same name:" self~listed(places)". Give each its own.")
  end

::method usual
  expose decided said
  use arg key, question, took
  if \said~hasIndex(key) then decided~append(question "**"took"**")

::method listed
  use arg things
  out = ""
  do i = 1 to things~items
    if i == things~items & i > 1 then out = out "and" things[i]
    else if i > 1 then out = out"," things[i]
    else out = things[i]
  end
  return out

/* "x, y and z" or "x or y" */
::method items
  use arg text
  out = .array~new
  text = text~changeStr(",", " and ")~changeStr(" or ", " and ")~space
  do while text \== ""
    parse var text one " and " text
    one = one~strip
    if one~word(1) == "and" then one = one~subword(2)
    if one \== "" then out~append(one)
  end
  return out

/* letters, digits, blanks and - _ . only: it goes into the code and to the shell */
::method plain
  use arg word, more = ""
  return word \== "" & word~verify(xrange("A", "Z") || xrange("a", "z") || xrange("0", "9") || " -_." || more) == 0 & word~pos("..") == 0 & \word~abbrev(".") & \word~abbrev("-")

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
  if s~abbrev("the job works in the folder ") then do
    folder = text~space~substr(29)
    if \self~plain(folder~strip("L", "/")~strip("L", "~")~strip("L", "/"), "/") then return .false
    rules["folder"] = folder
    return .true
  end
  do lead over .array~of("leave alone the folders that start with ", "leave alone every folder that starts with ", "leave alone the folder ")
    if s~abbrev(lead) then return self~set("spared", self~items(text~space~substr(lead~length + 1)))
  end
  if s == "leave alone what is not ours" then return .true
  if s~abbrev("a package is ours when it has a") & s~right(26) == "with a name and a version" | s~right(26) == " with a name and a version" & s~abbrev("a package is ours when it has a") then do
    parse value text~space with . " it has " . file " with a name and a version"
    if \self~plain(file) | file~words \== 1 then return .false
    rules["manifest"] = file
    said~put("manifest")
    return .true
  end
  if s~abbrev("a version is development when it has ") then do
    words = text~space~substr(38)
    if words~lower~right(6) == " in it" then words = words~left(words~length - 6)
    return self~set("development", self~items(words))
  end
  if s~abbrev("a version is released when ") | s~abbrev("a version is released only when ") then do
    how = .array~new
    do one over s~substr(s~pos(" when ") + 6)~changeStr(", or when ", ",")~changeStr(" or when ", ",")~makeArray(",")
      one = one~strip
      if one == "git has a tag for it" then how~append("tag")
      else if one == "i said so" | one == "i say so" then how~append("said")
      else return .false
    end
    return self~set("releasedBy", how)
  end
  if s~abbrev("a version works when ") | s~abbrev("a version works only when ") then do
    how = .array~new
    do one over s~substr(s~pos(" when ") + 6)~changeStr(", or when ", ",")~changeStr(" or when ", ",")~makeArray(",")
      one = one~strip
      if one == "the autobuilder passed it" then how~append("autobuilder")
      else if one == "its test report says pass" then how~append("report")
      else return .false
    end
    return self~set("worksBy", how)
  end
  if s~abbrev("for each project, put ") | s~abbrev("for each project put ") then do
    what = text~space~substr(text~space~lower~pos(" put ") + 5)
    at = what~lower~lastPos(" in ")
    if at == 0 then return .false
    place = what~substr(at + 4)~strip
    what = what~left(at - 1)~lower~strip
    first = place~word(1)~lower
    if first == "the" & place~words > 1 then place = place~subword(2)
    if place~lower~abbrev("folder ") then place = place~subword(2)
    if \self~plain(place) then return .false
    key = ""
    if what == "the newest version that works" then key = "current"
    if what == "the newest version that is released" | what == "the last release" then key = "released"
    if what == "older versions" | what == "the older versions" | what == "older versions and versions that failed" then key = "older"
    if key == "" then return .false
    rules[key] = place
    said~put(key)
    return .true
  end
  if s == "when two packages have the same version and differ, ask me" then return .true
  if s == "when a newer version has no evidence, leave it alone" then do
    rules["newer"] = "leave"
    said~put("newer")
    return .true
  end
  if s == "when a newer version has no evidence, ask me" then do
    rules["newer"] = "ask"
    said~put("newer")
    return .true
  end
  if s~abbrev("write an index with ") then do
    known = .directory~new
    known["project"] = "project"
    known["version"] = "version"
    known["state"] = "status"
    known["status"] = "status"
    known["day it was built"] = "built"
    known["size"] = "size"
    known["checksum"] = "sha256"
    known["place"] = "where"
    columns = .array~new
    do one over self~items(s~substr(21))
      if one~word(1) == "the" then one = one~subword(2)
      if \known~hasIndex(one) then return .false
      columns~append(known[one])
    end
    rules["index"] = columns
    said~put("index")
    return .true
  end
  return .false

::method set
  expose rules said
  use arg key, words
  if words~items == 0 then return .false
  do w over words
    if \self~plain(w) then return .false
  end
  rules[key] = words
  said~put(key)
  return .true

::requires "ReleaseShelf.cls"
