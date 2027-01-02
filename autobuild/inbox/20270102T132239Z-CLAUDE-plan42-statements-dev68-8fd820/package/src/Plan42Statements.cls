/* Plan42Statements.cls -- Plan42 as plain statements.
 *
 *   statements  ->  facts (the intermediate)  ->  a construction  ->  code
 *
 * P42Reader reads statements from a closed set of sentence shapes.  Each
 * statement adds facts to a P42Model.  A sentence outside the set gets a
 * question back, never a guess.  P42Builder turns the firm facts into a
 * construction: classes, fields, actions, where each rule is checked, what
 * is still open, and a test plan.  The emitters (Plan42Emit.cls) write the
 * construction in one language each.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), plan42-harvest chat,
 * 29 Dec 2026.
 */

::class P42Model public
::attribute facts
::attribute questions
::attribute notes
::attribute doubts
::attribute answers
::attribute confirm
::attribute cannot

::attribute defs
::attribute aliases

::method init
  expose facts questions notes doubts answers confirm cannot defs aliases
  defs = .directory~new
  aliases = .directory~new
  facts = .array~new
  questions = .array~new
  notes = .array~new
  doubts = .array~new
  answers = .directory~new
  confirm = ""
  cannot = .array~new

::method module_version
  return "0.1-dev68"

::method module_lastChanged
  return "2026-12-30"

::method add
  expose facts
  use arg kind, line, text, status
  f = .directory~new
  f~kind = kind
  f~line = line
  /* an action is known by its line.  Two actions on one line (an answer
     written all on one line) must not be one action: the second and later
     ones get a line of their own kind, 1.001, 1.002. */
  if kind == "action" then do
    same = 0
    do g over facts
      if g~kind == "action" then do
        if g~line % 1 == line then same = same + 1
      end
    end
    if same > 0 then f~line = line + same / 1000
  end
  f~text = self~inert(text)
  f~status = status
  f~remember = .false
  f~correction = .false
  facts~append(f)
  return f

/* dev46: a sentence is kept in comments and messages of the code of every
   language.  It must not be able to end one: no double quote, no backslash,
   no end or start of a comment.  Found by the free-coder chat, 1 Jan 2027. */
::method inert
  use arg text
  return text~translate("'/", '"\')~changestr("*/", "* /")~changestr("/*", "/ *")~changestr("??", "? ?")

/* the firm facts of one kind, in the order they were said */
::method firm
  expose facts
  use arg kind
  out = .array~new
  do f over facts
    if f~kind == kind then do
      if f~status == "firm" then out~append(f)
    end
  end
  return out

::method ask
  expose questions
  use arg line, text
  questions~append("line" line":" text)


::class P42Reader public
::attribute model

::method init
  expose model curClass curAction lastIdea curExtra curList curAsk
  model = .P42Model~new
  curClass = ""
  curAction = .nil
  curAsk = .nil
  curExtra = .nil
  curList = ""
  lastIdea = .array~new

::method module_version
  return "0.1-dev68"

::method module_lastChanged
  return "2026-12-30"

/* read a whole text: one or more statements on a line, each ended by "." */
::method read
  expose model promised later again curClass baskets
  use arg text
  /* dev46: a control character (a lone carriage return ends a comment in
     Python) is a blank; the ends of lines stay */
  text = text~changestr("0d0a"x, "0a"x)~translate(" "~copies(32), xrange("00"x, "09"x) || xrange("0b"x, "1f"x) || "7f"x)
  lineNo = 0
  later = .array~new
  baskets = .array~new
  again = .false
  /* dev43: a list may be spoken of before "I keep a list of" is said */
  promised = .array~new
  low = text~lower
  at = low~pos("i keep a list of ")
  do while at > 0
    parse value low~substr(at + 17) with many "."
    promised~append(many~strip)
    at = low~pos("i keep a list of ", at + 17)
  end
  do raw over text~makearray
    lineNo = lineNo + 1
    line = raw~strip
    if line == "" then iterate
    /* dev52: a question to an API is one sentence to the end of its line, with the marks it has */
    if line~lower~space~abbrev("the api question of ") then do
      self~statement(line, lineNo)
      iterate
    end
    if line~left(2) == "--" then iterate
    do while line \== ""
      /* a full stop ends a statement when a blank or the end of the line follows: 0.30 is a number */
      stop = line~pos(". ")
      ask = line~pos("? ")
      if ask > 0 & (stop == 0 | ask < stop) then do
        sentence = line~left(ask)~strip
        line = line~substr(ask + 2)~strip
      end
      else if stop == 0 then do
        sentence = line~strip~strip("T", ".")
        line = ""
      end
      else do
        sentence = line~left(stop - 1)~strip
        line = line~substr(stop + 2)~strip
      end
      if sentence \== "" then self~statement(sentence, lineNo)
    end
  end
  /* dev45: a quantity of which nothing was said */
  do b over baskets
    do f over model~facts~copy
      if f~kind \== "field" then iterate
      if f~cls \== b[1] then iterate
      known = .false
      do t over model~facts
        if t~kind == "type" then if t~name == f~name | t~name == b[1] f~name then known = .true
      end
      if known | wordPos(f~name~word(f~name~words), "quantity amount number count") == 0 then iterate
      curClass = b[1]
      self~statement("The" f~name "is a number from 1 to 999 with 0 decimal places", b[2])
      model~notes~append("line" b[2]": nobody said how large the" f~name "of a" b[1] "can be: from 1 to 999 was taken.")
    end
  end
  again = .true
  do item over later
    curClass = item[3]
    self~statement(item[1], item[2])
  end
  self~tables(lineNo)
  return model

/* a table of fees must say a fee for every value: no gap, and a last line "of N and more" */
::method tables
  expose model
  use arg lastLine
  lines = .array~new
  do f over model~firm("fee")
    if \lines~hasItem(f~action) then lines~append(f~action)
  end
  do line over lines
    bands = .array~new
    do f over model~firm("fee")
      if f~action == line then bands~append(f)
    end
    name = ""
    do a over model~facts
      if a~kind == "action" & a~line == line then name = a~name
    end
    edge = 0
    open = .false
    do while bands~items > 0
      next = .nil
      do b over bands
        if b~from = edge then next = b
      end
      if next == .nil then do
        model~ask(lastLine, "The table of fees of '"name"' has a gap: what does it cost from" edge "up?")
        leave
      end
      bands~removeItem(next)
      if next~upTo == "" then do
        open = .true
        leave
      end
      edge = next~upTo
    end
    if \open & bands~items == 0 then model~ask(lastLine, "The table of fees of '"name"' stops at" edge": what does it cost of" edge "and more?")
  end

::method statement
  expose model curClass curAction lastIdea curExtra
  use arg sentence, lineNo
  s = sentence~lower~space
  status = "firm"
  remember = .false
  correction = .false
  replyTo = ""
  /* the reply keywords of the clarify step (the Intention Service's forms):
       Clarify N: K.          choice K of point N
       Clarify N: STATEMENT.  a statement, folded back into the plan
       Yes. / No.             the picture is right / is not right
       Start over.            earlier replies are dropped */
  if s == "start over" then do
    model~answers~empty
    model~confirm = ""
    return
  end
  if s == "yes" | s == "y" | s == "correct" then do
    model~confirm = "YES"
    return
  end
  if s == "no" | s == "n" | s == "wrong" then do
    model~confirm = "NO"
    return
  end
  if s~abbrev("clarify ") then do
    parse var s "clarify " n ":" reply
    n = n~strip
    reply = reply~strip
    if \n~datatype("W") | reply == "" then do
      model~ask(lineNo, "A reply is 'Clarify N: K.' or 'Clarify N: STATEMENT.': '"sentence"'.")
      return
    end
    model~answers[n] = reply
    if reply~datatype("W") then return
    /* a statement: it is read as a statement of the plan */
    sentence = sentence~substr(sentence~pos(":") + 1)~strip
    s = reply
    replyTo = n
  end
  /* a doubt: the engine answers it from the facts, and derivation goes on */
  doubt = ""
  do lead over .array~of("not sure:", "but:", "hmm:")
    if doubt == "" & s~abbrev(lead) then doubt = s~substr(lead~length + 1)~strip
  end
  if doubt == "" & s~right(1) == "?" & \s~abbrev("the api question of ") then doubt = s
  if doubt \== "" then do
    d = .directory~new
    d~line = lineNo
    d~text = sentence
    d~asks = doubt~strip("T", "?")~strip
    model~doubts~append(d)
    return
  end
  /* the short leads a model uses in its own notes */
  if s == "good" | s == "ok" then do
    do f over lastIdea
      f~status = "firm"
    end
    return
  end
  if s~abbrev("need to ") then s = "i must remember to" s~substr(9)
  else if s~abbrev("need:") then s = "i must remember:" s~substr(6)
  else if s~abbrev("wait:") then s = "correction:" s~substr(6)
  else if s~abbrev("wait,") then s = "correction:" s~substr(6)
  else if s~abbrev("could:") then s = "idea:" s~substr(7)
  else if s~abbrev("maybe:") then s = "idea:" s~substr(7)
  if s~abbrev("i must remember to ") then do
    remember = .true
    s = s~substr(20)
  end
  else if s~abbrev("i must remember:") then do
    remember = .true
    s = s~substr(17)~strip
  end
  if s~abbrev("correction:") then do
    correction = .true
    s = s~substr(12)~strip
  end
  if s~abbrev("idea:") then do
    status = "tentative"
    s = s~substr(6)~strip
  end
  else if s~abbrev("try:") then do
    status = "tentative"
    s = s~substr(5)~strip
  end
  before = model~facts~items
  known = self~parse(s, lineNo, sentence, status)
  if \known then do
    /* a reply that is no choice and no known statement is not taken, and the
       point stays open: raw text is never accepted in silence */
    if replyTo \== "" then model~answers[replyTo] = "?" || sentence
    else model~ask(lineNo, "I do not know this statement: '"sentence"'. Say it in one of the known shapes.")
    return
  end
  fresh = .array~new
  count = 0
  do f over model~facts
    count = count + 1
    if count > before then fresh~append(f)
  end
  /* dev46: what becomes a name or a word in the code may hold letters, digits
     and blanks only.  Anything else could end a string in the code and run. */
  odd = ""
  do f over fresh
    if odd == "" then odd = self~oddWord(f)
  end
  if odd \== "" then do
    do f over fresh
      model~facts~removeItem(f)
    end
    if replyTo \== "" then model~answers[replyTo] = "?" || sentence
    model~ask(lineNo, "I cannot take this statement: '"sentence"'. Say it with plain words: a name or a word may hold letters, digits, blanks, '-' and '.' only, and '"odd"' does not.")
    return
  end
  do f over fresh
    f~remember = remember
    f~correction = correction
    if correction then self~replaceEarlier(f)
  end
  if status == "tentative" then lastIdea = fresh

/* dev47: who may see and do what.  Shapes:
     The app needs a log on.
     The accounts are kept in the database.   (or: in LDAP)
     A CUSTOMER logs on with the EMAIL.
     A CUSTOMER can sign up.
     Only STAFF can SHORT a NAME.   (also add, change, remove, close, see; several with "and")
     A CUSTOMER can SHORT a NAME.
     A CUSTOMER sees only the ORDERS of the CUSTOMER.   (or: only their own ORDERS)
     A CUSTOMER sees only the PRODUCTS where the STATE is WORD.
   What is said of a list that is not made yet is settled when the lists are. */
::method guardSentence
  expose model
  use arg s, lineNo, text, status
  t = s
  do from over .array~of("log in", "login", "logon", "sign in", "sign on", "sign-in", "log-in", "log-on")
    t = (" "t" ")~changestr(" "from" ", " log on ")~strip
  end
  do from over .array~of("logs in", "signs in", "signs on", "can log on", "must log on", "has to log on", "log on")
    if t~pos(" "from" with ") > 0 then t = t~changestr(" "from" with ", " logs on with ")
  end
  if t == "the app needs a log on" | t == "the app has a log on" | t == "people log on" | t == "people must log on" | t == "everybody must log on" | t == "everyone must log on" then do
    model~add("signin", lineNo, text, status)
    return .true
  end
  if t~abbrev("the accounts are kept in ") | t~abbrev("accounts are kept in ") then do
    where = t~substr(t~pos(" kept in ") + 9)
    f = model~add("signinwhere", lineNo, text, status)
    select
      when where~pos("ldap") > 0 | where~pos("directory") > 0 then f~where = "ldap"
      when where~pos("database") > 0 then f~where = "database"
      otherwise do
        model~facts~removeItem(f)
        model~ask(lineNo, "Where are the accounts kept? Known: in the database, in LDAP: '"text"'.")
      end
    end
    return .true
  end
  if t~pos(" logs on with ") > 0 then do
    parse var t who " logs on with " what
    who = self~whoSaid(who)
    what = what~changestr(" and the password", "")~changestr(" and a password", "")~strip
    first = what~word(1)
    if first == "the" | first == "a" | first == "an" | first == "their" | first == "his" | first == "her" | first == "its" then what = what~subword(2)
    if who == "" | what == "" then return .false
    f = model~add("signinclass", lineNo, text, status)
    f~role = who
    f~field = what
    return .true
  end
  if t~right(12) == " can sign up" | t~right(13) == " can register" | t~right(20) == " can make an account" | t~right(22) == " can create an account" then do
    who = self~whoSaid(t~left(t~pos(" can ") - 1))
    f = model~add("signinup", lineNo, text, status)
    f~role = who
    return .true
  end
  /* sees only */
  do how over .array~of(" sees only ", " see only ", " can see only ", " can only see ", " only sees ", " only see ", " may only see ", " may see only ")
    if t~pos(how) == 0 then iterate
    parse var t who (how) what
    who = self~whoSaid(who)
    first = what~word(1)
    /* A CUSTOMER sees only the PRODUCTS where the STATE is WORD. */
    if first == "the" & what~pos(" where the ") > 0 then do
      parse var what . what " where the " wField " is " wWord
      value = self~number(self~choiceIndex(wField~strip, wWord~strip))
      if who == "" | what == "" | value == .nil then do
        model~ask(lineNo, "I need 'where the X is WORD', with a choice word or a number that was said before: '"text"'.")
        return .true
      end
      f = model~add("signinwhen", lineNo, text, status)
      f~role = who
      f~things = what~strip
      f~field = wField~strip
      f~value = value
      f~word = wWord~strip
      return .true
    end
    if first == "the" then parse var what . what " of " .
    else if wordPos(first, "their his her its") > 0 & what~word(2) == "own" then what = what~subword(3)
    else if wordPos(first, "their his her its") > 0 then what = what~subword(2)
    else return .false
    what = what~strip
    if who == "" | what == "" then return .false
    f = model~add("signinscope", lineNo, text, status)
    f~role = who
    f~things = what
    return .true
  end
  only = t~abbrev("only ")
  rest = t
  if only then rest = t~substr(6)
  /* "A teacher may have several placements in the same week" is no permission */
  if rest~pos(" may have several ") > 0 then return .false
  if rest~pos(" can ") > 0 | rest~pos(" may ") > 0 then do
    if rest~pos(" can ") > 0 then parse var rest who " can " what
    else parse var rest who " may " what
    /* dev57: An EMPLOYER can change only the REPORT of a PLACEMENT. */
    values = .nil
    if what~abbrev("only change the ") then what = "change only the" what~substr(17)
    if what~abbrev("change only the ") & what~pos(" of ") > 0 then do
      at = what~lastPos(" of ")
      thing = what~substr(at + 4)
      if wordPos(thing~word(1), "a an the every any") == 0 then return .false
      values = .array~new
      do one over self~items(what~substr(17, at - 17))
        if one~abbrev("the ") then one = one~substr(5)
        values~append(one~strip)
      end
      what = "change" thing
    end
    /* "VERBS a NAME": the article, or "the", begins the thing */
    w = 0
    do k = 2 to what~words until w > 0
      if wordPos(what~word(k), "a an the every any") > 0 then w = k
    end
    things = what~subword(w + 1)
    /* "Only the owner can change products and prices.": no article; what
       stands after "and" must be a value of that kind */
    if w == 0 then do k = 2 to what~words until w > 0
      parse value what~subword(k) with one " and " more
      if self~oneOf(one) == "" then iterate
      do value over self~items(more)
        if \self~holds(self~oneOf(one), value) & \self~holds(self~oneOf(one), value~strip("T", "s")) then return .false
      end
      w = k - 1
      things = one
      what = what~subword(1, w) "the" one
      w = w + 1
    end
    if w == 0 then return .false
    roles = .array~new
    do one over self~items(who~changestr(" or ", " and "))
      r = self~whoSaid(one)
      if r \== "" then roles~append(r)
    end
    if roles~items == 0 then return .false
    /* "I can add a tank to the list" has its own shapes */
    if roles[1] == "i" | roles[1] == "nobody" | things == "" then return .false
    ops = .array~new
    do one over self~items(what~subword(1, w - 1)~changestr(" or ", " and "))
      if one == "edit" | one == "update" then one = "change"
      if one == "delete" then one = "remove"
      if one == "create" then one = "add"
      if one == "read" | one == "view" | one == "look at" then one = "see"
      /* "An order can contain several products" is no permission; "Only the owner
         can work out an order" is one, when that is the short name of an action or
         a question (dev62).  Kept for somebody and not known, it is told later */
      if one~words > 1 then do
        if one~words > 3 then return .false
        one = one~translate("_", " ")
        if \self~shortName(one) then if \(only & self~oneOf(things) \== "") then return .false
      end
      ops~append(one)
    end
    /* dev55: "Only the admin can add and change a room, a teacher and a snack" is
       one sentence for each of them, when each is a kind of thing */
    each = .array~of(things)
    if things~pos(",") > 0 | things~pos(" and ") > 0 then do
      several = self~items(things)
      good = several~items > 1
      do one over several
        if self~oneOf(one) == "" then good = .false
      end
      if good then each = several
    end
    do one over each
      f = model~add("signinrule", lineNo, text, status)
      f~only = only
      f~roles = roles
      f~ops = ops
      f~things = one
      f~every = (what~word(w) == "every")
      f~values = values
    end
    return .true
  end
  return .false

/* is this what an action or a question was called? */
::method shortName
  expose model
  use arg name
  do f over model~facts
    if f~hasIndex("NAME") then if f~name == name then return .true
    if f~hasIndex("SHORT") then if f~short~translate("_", " ") == name then return .true
  end
  return .false

::method plus
  use arg values
  if values == .nil then return ""
  return "."values~toString("L", "+")

/* "a customer", "customers", "the shop owner" -> customer, customer, shop owner */
::method whoSaid
  use arg who
  who = who~strip
  first = who~word(1)
  if wordPos(first, "a an the each every") > 0 then who = who~subword(2)
  one = self~oneOf(who)
  if one \== "" then return one
  return who

/* the first name or word of a fact that is not plain; "" when all are.  The
   texts for the screen are not looked at: each emitter writes those as a
   literal of its language. */
::method oddWord
  use arg f
  if "class field action"~wordPos(f~kind) > 0 then if f~name~isA(.string) then if self~noName(f~name) then return f~name
  do key over f~allIndexes
    if key == "TEXT" then iterate
    if key == "WORDS" then if f["KIND"] == "listsay" | f["KIND"] == "apiquestion" then iterate
    odd = self~oddIn(f[key], key == "NAME" & f["KIND"] == "package")
    if odd \== "" then return odd
  end
  return ""

/* dev54: .true when a text cannot be the name of a class, a value or an action:
   each word begins with a letter and holds letters and digits only */
::method noName
  use strict arg name
  if name~strip == "" then return .true
  letters = xrange("A", "Z") || xrange("a", "z")
  do w over name~translate(" ", "_")~makeArray(" ")
    if w == "" then iterate
    if w~verify(letters || xrange("0", "9")) > 0 then return .true
  end
  return letters~pos(name~left(1)) == 0

::method oddIn
  use arg value, aPackage = .false
  if value~isA(.string) then do
    /* letters of other alphabets are bytes from 80 up; a fact may hold a
       relation or a sum of its own making */
    plain = xrange("A", "Z") || xrange("a", "z") || xrange("0", "9") || " -_.,:%+*" || xrange("80"x, "ff"x)
    if aPackage then plain = xrange("A", "Z") || xrange("a", "z") || xrange("0", "9") || " -_." || xrange("80"x, "ff"x)
    if value~verify(plain) > 0 then return value
    if aPackage then if value~pos("..") > 0 | value~left(1) == "." then return value
    return ""
  end
  if value~isA(.array) then do one over value
    odd = self~oddIn(one)
    if odd \== "" then return odd
  end
  else if value~isA(.directory) then do key over value~allIndexes
    if key == "TEXT" then iterate
    odd = self~oddIn(value[key])
    if odd \== "" then return odd
  end
  return ""

/* The app uses the known API CODE.
   The app uses the known API llm from SUPPLIER with the model MODEL.
   I can ask the llm about a NAME. Call it SHORT.
   The API question of a SHORT is: QUESTION
   The API question of a SHORT sends the X and the Y.
   The API response to a SHORT is one of WORD, WORD and WORD.
   When the API response to a SHORT is WORD I DO the NAME.
   When I add a NAME I SHORT it.
   Nobody can SHORT a NAME by hand.
   The PLURAL have no page of their own.
   The app asks the known API at most NUMBER times a day. */
::method apiSentence
  expose model curAsk
  use arg s, lineNo, text, status
  s = s~strip("T", ".")~changestr(", charged", "")~changestr(" (charged)", "")
  select
    when s~abbrev("the app uses the known api ") | s~abbrev("i use the known api ") then do
      parse var s " known api " code
      supplier = ""
      name = ""
      parse var code code " from " supplier " with the model " name
      if code~strip == "llm" then do
        supplier = .P42KnownApis~llm(supplier)
        if supplier == "" | name~strip == "" | name~strip~words \== 1 then do
          model~ask(lineNo, "I need 'The app uses the known API llm from SUPPLIER with the model MODEL', the SUPPLIER one of xai, chatgpt, claude, google and deepseek: '"text"'.")
          return .true
        end
      end
      else do
        code = code~strip
        if \.P42KnownApis~table~hasIndex(code) then do
          model~ask(lineNo, "There is no known API with the code '"code"'. The codes are in docs/KNOWN_APIS.md: '"text"'.")
          return .true
        end
      end
      f = model~add("apiuse", lineNo, text, status)
      f~code = code~strip
      f~provider = supplier
      f~modelName = name~strip
      return .true
    end
    when s~abbrev("the app asks the known api at most ") | s~abbrev("the app asks the llm at most ") then do
      parse var s " at most " n " times a day"
      n = n~strip
      if \n~datatype("W") then return .false
      if n < 1 | n > 1000000 then return .false
      f = model~add("apimost", lineNo, text, status)
      f~most = n
      return .true
    end
    when (s~abbrev("i can ask the llm about a") | s~abbrev("i can ask the known api llm about a")) then do
      parse var s " llm about " art name
      if art \== "a" & art \== "an" then return .false
      f = model~add("apiask", lineNo, text, status)
      f~cls = name~strip
      f~short = ""
      curAsk = f
      return .true
    end
    /* dev63: I can ask rules.decide at ENDPOINT for the RESULT of a NAME. */
    when s~abbrev("i can ask rules.decide ") | s~abbrev("i can ask the known api rules.decide ") then do
      parse var s " rules.decide at " endpoint " for the " what
      at = max(what~lastPos(" of a "), what~lastPos(" of an "))
      if endpoint~words \== 1 | at == 0 | endpoint~verify(xrange("a", "z") || "0123456789_") > 0 then do
        model~ask(lineNo, "I need 'I can ask rules.decide at ENDPOINT for the RESULT of a NAME. Call it SHORT.' ENDPOINT is the name of your decision, in letters, digits and _: '"text"'.")
        curAsk = .nil
        return .true
      end
      f = model~add("apiask", lineNo, text, status)
      f~cls = what~substr(at + 1)~subword(3)
      f~short = ""
      /* the name of an endpoint has capitals that count */
      f~decides = text~substr(text~caselessPos(" at ") + 4)~word(1)
      f~result = what~left(at - 1)~strip
      curAsk = f
      return .true
    end
    /* dev61: I can ask vat.invoice for the VAT of an ORDER. */
    when s~abbrev("i can ask vat.invoice for the vat of a") | s~abbrev("i can ask the known api vat.invoice for the vat of a") then do
      parse var s " vat of " art name
      if art \== "a" & art \== "an" then return .false
      f = model~add("apiask", lineNo, text, status)
      f~cls = name~strip
      f~short = ""
      f~vat = .true
      curAsk = f
      return .true
    end
    /* The VAT of a SHORT is for GB at 20 percent, included in the price. */
    when s~abbrev("the vat of a") & s~pos(" is for ") > 0 & s~pos(" at ") > 0 then do
      parse var s "the vat of " art short " is for " country " at " rate "," how
      if art \== "a" & art \== "an" then return .false
      how = how~strip
      country = country~strip
      if country~abbrev("the ") then country = country~substr(5)
      if wordPos(country, "uk gb") > 0 | country == "united kingdom" | country == "great britain" then country = "gb"
      if country == "greece" | country == "gr" then country = "el"
      gross = .nil
      if how~pos("included in the price") > 0 then gross = .true
      if how~pos("on top of the price") > 0 then gross = .false
      rate = rate~strip
      if rate~right(8) == " percent" then rate = rate~left(rate~length - 8)
      else if rate~right(1) == "%" then rate = rate~left(rate~length - 1)
      field = ""
      if \rate~strip~datatype("N") then do
        if rate~abbrev("the ") then parse var rate "the " field
        if field~pos(" of ") > 0 then parse var field field " of "
      end
      if country~length \= 2 | gross == .nil | (field == "" & \rate~strip~datatype("N")) then do
        model~ask(lineNo, "I need 'The VAT of a SHORT is for COUNTRY at NUMBER percent, included in the price.' (or: at the RATE, ...; or: on top of the price), the COUNTRY in two letters: '"text"'.")
        return .true
      end
      f = model~add("apivat", lineNo, text, status)
      f~short = short~strip
      f~country = country~upper
      f~gross = gross
      f~field = field~strip
      f~rate = rate~strip
      return .true
    end
    when s~abbrev("the ") & s~pos(" becomes the vat of a") > 0 then do
      parse var s "the " field " becomes the vat of " art short
      if art \== "a" & art \== "an" | short == "" then return .false
      f = model~add("apikeep", lineNo, text, status)
      f~short = short~strip
      f~field = field~strip
      return .true
    end
    /* dev53: what another sentence sets off and no person presses */
    when (s~abbrev("nobody can ") | s~abbrev("no one can ")) & s~right(8) == " by hand" then do
      parse value s~left(s~length - 8) with " can " short
      art = 0
      do k = 2 to min(4, short~words) until art > 0
        if wordPos(short~word(k), "a an") > 0 then art = k
      end
      if art == 0 then return .false
      name = short~subword(art + 1)
      short = short~subword(1, art - 1)
      if name == "" then return .false
      f = model~add("byhand", lineNo, text, status)
      f~short = short
      f~cls = name~strip
      return .true
    end
    when s~abbrev("the ") & (s~right(26) == " have no page of their own" | s~right(21) == " have no page of its own") then do
      parse var s "the " name " have no page "
      f = model~add("nopage", lineNo, text, status)
      f~plural = name~strip
      return .true
    end
    when s~abbrev("when i add a") & s~right(3) == " it" then do
      parse var s "when i add " art rest
      if art \== "a" & art \== "an" then return .false
      at = rest~lastPos(" i ")
      if at == 0 then return .false
      f = model~add("apiadd", lineNo, text, status)
      f~cls = rest~left(at - 1)~strip
      f~short = rest~substr(at + 3)
      f~short = f~short~left(f~short~length - 3)~strip
      return .true
    end
    when s~abbrev("call it ") & curAsk \== .nil then do
      if curAsk~short \== "" then return .false
      if curAsk~line \== lineNo & lineNo - curAsk~line > 1 then return .false
      curAsk~short = s~substr(9)~strip
      return .true
    end
    when s~abbrev("the api question of a") then do
      parse var s "the api question of " art rest
      if art \== "a" & art \== "an" then return .false
      at = rest~pos(" is: ")
      if at > 0 then do
        f = model~add("apiquestion", lineNo, "the API question of a" rest~left(at - 1), status)
        f~short = rest~left(at - 1)~strip
        f~words = text~substr(text~caselessPos(" is: ") + 5)~strip
        if f~words~length > 2000 | f~words == "" then do
          model~facts~removeItem(f)
          model~ask(lineNo, "An API question has from 1 to 2000 letters: '"text"'.")
        end
        return .true
      end
      parse var rest short " sends " what
      if what == "" then return .false
      f = model~add("apisend", lineNo, text, status)
      f~short = short~strip
      f~sent = self~theWords(what)
      return .true
    end
    when s~abbrev("the api response to a") | s~abbrev("the api response of a") then do
      parse var s "the api response " . art short " is one of " what
      if what == "" then return .false
      f = model~add("apiresponse", lineNo, text, status)
      f~short = short~strip
      f~answers = self~theWords(what)
      return .true
    end
    /* dev60: the GRADE becomes the API response to a SHORT: a number or a text, in the limits of the GRADE */
    when s~abbrev("the ") & (s~pos(" becomes the api response to a") > 0 | s~pos(" becomes the api response of a") > 0) then do
      parse var s "the " field " becomes the api response " . art short
      if art \== "a" & art \== "an" | short == "" then return .false
      f = model~add("apikeep", lineNo, text, status)
      f~short = short~strip
      f~field = field~strip
      return .true
    end
    when s~abbrev("when the api response to a") | s~abbrev("when the api response of a") then do
      parse var s "when the api response " . art short " is " word " i " does
      if does == "" then return .false
      at = does~lastPos(" the ")
      if at == 0 then return .false
      f = model~add("apidecide", lineNo, text, status)
      f~short = short~strip
      f~answer = word~strip~strip("T", ",")
      f~does = does~left(at - 1)~strip
      f~cls = does~substr(at + 5)~strip
      return .true
    end
    otherwise nop
  end
  return .false

/* "the x, the y and the z" -> its names */
::method theWords
  use arg text
  out = .array~new
  text = text~changestr(",", " and ")~changestr(" or ", " and ")~space
  do while text \== ""
    parse var text one " and " text
    one = one~strip
    if one~word(1) == "and" then one = one~subword(2)
    if one~word(1) == "the" then one = one~subword(2)
    if one \== "" then if \out~hasItem(one) then out~append(one)
  end
  return out

/* one statement, already in lower case.  Returns .false when no shape fits. */
::method parse
  expose model curClass curAction lastIdea curExtra curList later again inChoice
  use arg s, lineNo, text, status

  /* i cannot say: RULE -- the author could not say a rule in the known shapes */
  if s~abbrev("i cannot say:") then do
    d = .directory~new
    d~line = lineNo
    d~text = text~substr(text~pos(":") + 1)~strip
    model~cannot~append(d)
    return .true
  end

  if s == "keep the idea" then do
    do f over lastIdea
      f~status = "firm"
    end
    return .true
  end

  /* dev68: views, each a question to the database with a name.  Asked for by Tom Dyer, 2 Jan 2027 */
  if .P42ViewReader~read(self, s, lineNo, text, status) then return .true

  /* dev52: the known APIs.  Asked for by Tom Dyer, 1 Jan 2027: a question, a
     response, and what is decided on it. */
  if self~apiSentence(s, lineNo, text, status) then return .true

  /* A sentence that carries a text for the screen (a label, a title, what
     the screen says) is read by its own shape only.  The words of the text
     are the author's: "Wear score from 0 to 10" is a label and no limit. */
  screenText = (s~abbrev("call the ") & s~right(14) == " on the screen") | s~abbrev("the title of the screen is ") | (s~abbrev("after i ") & s~pos(" the screen says ") > 0)

  /* dev21: one name, two meanings.  "The state is one of shelf, on loan and
     repair." for a tool and "The state is one of good and barred." for a
     member.  Every table of the engine is by the name of a value, so the
     second one took the place of the first in some of them.  The second is
     now kept under a name of its own, the class in front ("member state"),
     and every later sentence that means it is read with that name. */
  if \screenText then do
    def = self~definitionIn(s)
    /* dev53: a choice is kept as a number too; that second reading is no second
       meaning.  Two classes with the same department were told apart by it. */
    if def \== .nil then if inChoice == .true then def = .nil
    if def \== .nil & curClass \== "" then do
      nm = def[1]
      if \model~defs~hasIndex(nm) then model~defs[nm] = .array~of(def[2], curClass)
      else if model~defs[nm][1] \== def[2] & model~defs[nm][2] \== curClass & \model~aliases~hasIndex(curClass"."nm) then do
        alias = curClass nm
        model~aliases[curClass"."nm] = alias
        do f over model~facts
          if f~kind == "field" & f~cls == curClass & f~name == nm then f~name = alias
        end
        model~notes~append("line" lineNo": 'the" nm"' was said before for a" model~defs[nm][2]", with other limits or words. For a" curClass "it is kept under the name '"alias"' in the code and in the report; the sentences are read as they are.")
      end
    end
    s = self~aliased(s, self~spokenOf(s, curClass))
  end

  /* a list of things, said in sentences:
       I keep a list of NAMES.
       I can add a NAME to the list.  I can change a NAME in the list.
       I can remove a NAME from the list.   (or: I can add, change and remove a NAME in the list.)
       The newest NAME comes first.  The oldest NAME comes first.
       The list is in the order of the X.
       The list is kept.
       The screen shows the list of NAMES. */
  many = ""
  if s~abbrev("i keep a list of ") then many = s~substr(18)
  else if s~abbrev("i keep many ") then many = s~substr(13)
  else if s~abbrev("there is a list of ") then many = s~substr(20)
  if many \== "" then do
    one = self~oneOf(many~strip)
    if one == "" then do
      model~ask(lineNo, "A list of what? No class was made whose name fits '"many~strip"': '"text"'.")
      return .true
    end
    f = model~add("list", lineNo, text, status)
    f~cls = one
    f~plural = many~strip
    curList = one
    return .true
  end
  if s~right(9) == " the list" & s~abbrev("i can ") then do
    parse var s "i can " verbs " a " name
    if name == "" then parse var s "i can " verbs " an " name
    wn = name~words
    if wn < 3 then return .false
    name = name~subword(1, wn - 3)
    if \self~hasClass(name) then do
      model~ask(lineNo, "There is no class '"name"': '"text"'.")
      return .true
    end
    if \self~hasList(name) then do
      model~ask(lineNo, "There is no list of '"name"' yet. Say first: I keep a list of ... : '"text"'.")
      return .true
    end
    do verb over self~items(verbs)
      select
        when verb == "add" then op = "add"
        when verb == "change" | verb == "edit" | verb == "update" then op = "change"
        when verb == "remove" | verb == "delete" then op = "remove"
        when verb == "close" then op = "close"
        otherwise do
          model~ask(lineNo, "What is '"verb"' on a list? Known: add, change, remove, close: '"text"'.")
          return .true
        end
      end
      f = model~add("listop", lineNo, text, status)
      f~cls = name
      f~op = op
    end
    return .true
  end
  /* more than one list, and what the screen does with a list (dev11):
       A VISIT belongs to a CAT.
       I can find a NAME by the X.
       A NAME is marked on the screen when the X is over | under N.   (or: is N)
       The screen shows how many VISITS a CAT has. */
  /* dev18: what a thing of another list must be like before a new thing is added:
       In a new LOAN the STANDING of the MEMBER must be GOOD.
       (or: must not be WORD | must not be over N | must not be under N) */
  if s~abbrev("in a new ") & s~pos(" must ") > 0 & s~pos(" when the ") > s~pos(" must ") & \screenText then return self~whenSentence(s, lineNo, text, status)
  if s~abbrev("in a new ") & s~pos(" must ") > 0 & \screenText then do
    parse var s "in a new " nChild " the " nField " of the " nOwner " must " nRest
    nOp = ""
    nWord = ""
    select
      when nRest~abbrev("not be over ") then do
        nOp = "over"
        nWord = nRest~substr(13)
      end
      when nRest~abbrev("not be under ") then do
        nOp = "under"
        nWord = nRest~substr(14)
      end
      when nRest~abbrev("not be ") then do
        nOp = "not"
        nWord = nRest~substr(8)
      end
      when nRest~abbrev("be at least ") then do
        nOp = "under"
        nWord = nRest~substr(13)
      end
      when nRest~abbrev("be at most ") then do
        nOp = "over"
        nWord = nRest~substr(12)
      end
      when nRest~abbrev("be ") then do
        nOp = "is"
        nWord = nRest~substr(4)
      end
      otherwise nop
    end
    if nOp == "" then do
      model~ask(lineNo, "I need 'In a new NAME the X of the OTHER must be V' (or: must not be V, must not be over N, must not be under N): '"text"'.")
      return .true
    end
    nChild = nChild~strip
    nOwner = nOwner~strip
    nField = nField~strip
    if \self~hasList(nChild) | \self~hasList(nOwner) then do
      model~ask(lineNo, "Both need a list first: I keep a list of ... for '"nChild"' and for '"nOwner"': '"text"'.")
      return .true
    end
    nWord = nWord~strip
    /* dev54: the value of another thing that it belongs to:
         In a new LESSON the CAPACITY of the ROOM must not be under the SIZE of the COHORT. */
    if nWord~abbrev("the ") & nWord~pos(" of the ") > 0 then do
      parse var nWord "the " nField2 " of the " nOwner2
      nOwner2 = nOwner2~strip
      if \self~hasList(nOwner2) then do
        model~ask(lineNo, "A list is needed first: I keep a list of ... for '"nOwner2"': '"text"'.")
        return .true
      end
      f = model~add("newrule", lineNo, text, status)
      f~cls = nChild
      f~owner = nOwner
      f~field = nField
      f~op = nOp
      f~value = 0
      f~word = nWord
      f~owner2 = nOwner2
      f~field2 = nField2~strip
      f~plain = s
      return .true
    end
    /* dev54: one of several words: ... must be SPORTSHALL or FIELD.  It is kept as
       "must not be" for every other word of the choice. */
    if nWord~pos(" or ") > 0 & (nOp == "is" | nOp == "not") then do
      picked = .set~new
      do one over self~items(nWord~changestr(" or ", " and "))
        at = self~choiceIndex(nField, one)
        if \at~datatype("W") | self~choiceIndex(nField, one) == one then do
          model~ask(lineNo, "What is '"one"'? It is no choice of the" nField": '"text"'.")
          return .true
        end
        picked~put(at)
      end
      do w over model~facts
        if w~kind \== "choices" then iterate
        if w~name \== nField then iterate
        do n = 1 to w~options~items
          if (nOp == "not") \== picked~hasIndex(n) then iterate
          f = model~add("newrule", lineNo, text, status)
          f~cls = nChild
          f~owner = nOwner
          f~field = nField
          f~op = "not"
          f~value = n
          f~word = w~options[n]
          f~plain = s
        end
        leave
      end
      return .true
    end
    nValue = self~number(self~choiceIndex(nField, nWord~strip))
    if nValue == .nil then do
      model~ask(lineNo, "What is '"nWord~strip"'? I need a number, or one of the choices of the" nField": '"text"'.")
      return .true
    end
    f = model~add("newrule", lineNo, text, status)
    f~cls = nChild
    f~owner = nOwner
    f~field = nField
    f~op = nOp
    f~value = nValue
    f~word = nWord~strip
    f~plain = s
    return .true
  end
  /* dev54: and the answer to "do they count as well?":
       A TEACHER may have several PLACEMENTS in the same WEEK. */
  if (s~abbrev("a ") | s~abbrev("an ")) & s~pos(" may have several ") > 0 & s~pos(" in the same ") > 0 & \screenText then do
    parse var s . xWho " may have several " xMany " in the same " xSlot
    f = model~add("noclash", lineNo, text, status)
    f~who = xWho~strip
    f~slot = xSlot~strip
    f~kids = .array~new
    do one over self~items(xMany~changestr(" or ", " and "))
      f~kids~append(one)
    end
    f~cls = f~kids~toString("L", "+")
    return .true
  end
  /* dev54: nobody is in two places at once:
       A TEACHER cannot have two LESSONS in the same TIMESLOT.
       (or: two LESSONS, LABS or EXAMS in the same TIMESLOT) */
  if (s~abbrev("a ") | s~abbrev("an ")) & s~pos(" cannot have two ") > 0 & \screenText then do
    s = s~changestr(" with the same ", " in the same ")
    parse var s . xWho " cannot have two " xMany " in " xSame " " xSlot
    if xSame == "the" & xSlot~abbrev("same ") then xSlot = xSlot~substr(6)
    else if xSame \== "one" then xSlot = ""
    xWho = xWho~strip
    xSlot = xSlot~strip
    if xSlot == "" | \self~hasList(xWho) | \self~hasList(xSlot) then do
      model~ask(lineNo, "I need 'A NAME cannot have two OTHERS in the same SLOT', with a list for each of the three: '"text"'.")
      return .true
    end
    xLists = .array~new
    do one over self~items(xMany~changestr(" or ", " and "))
      kid = self~oneOf(one)
      if kid == "" then kid = one
      if \self~hasList(kid) then do
        model~ask(lineNo, "A list is needed first: I keep a list of" one": '"text"'.")
        return .true
      end
      xLists~append(kid)
    end
    f = model~add("clash", lineNo, text, status)
    f~who = xWho
    f~slot = xSlot
    f~kids = xLists
    f~cls = xLists~toString("L", "+")
    f~plain = s
    return .true
  end
  /* dev20: a day worked out from the day a thing was added:
       A LOAN is due the DURATION days after it was added.     (or: NUMBER days)
       A LOAN is marked on the screen when it is overdue.
       The screen shows the day a LOAN is due. */
  /* dev57: A PLACEMENT is due 21 days before the START.   (or: after the START) */
  if s~pos(" is due ") > 0 & (s~pos(" days before the ") > 0 | s~pos(" days after the ") > 0 | s~pos(" day before the ") > 0) & \screenText then do
    parse var s dLead dName " is due " dWhat " day" . dSide " the " dField
    n = self~number(dWhat~strip)
    if (dLead \== "a" & dLead \== "an") | n == .nil | \self~hasList(dName~strip) then do
      model~ask(lineNo, "I need 'A NAME is due NUMBER days before the X', with a list of the NAMES and a date X: '"text"'.")
      return .true
    end
    f = model~add("listdue", lineNo, text, status)
    f~cls = dName~strip
    f~how = dSide~strip
    f~field = dField~strip
    f~days = n
    return .true
  end
  /* dev57: The END must not be before the START. */
  if s~abbrev("the ") & (s~pos(" must not be before the ") > 0 | s~pos(" must not be after the ") > 0) & curClass \== "" & \screenText then do
    parse var s "the " dField " must not be " dSide " the " dOther
    f = model~add("dayorder", lineNo, text, status)
    f~cls = curClass
    f~field = dField~strip
    f~side = dSide~strip
    f~other = dOther~strip
    f~plain = s
    return .true
  end
  if s~pos(" is due ") > 0 & s~right(19) == " after it was added" & \screenText then do
    parse var s dLead dName " is due " dWhat " after it was added"
    if dWhat~word(dWhat~words) == "days" | dWhat~word(dWhat~words) == "day" then dWhat = dWhat~subword(1, dWhat~words - 1)
    else dWhat = ""
    dName = dName~strip
    if (dLead \== "a" & dLead \== "an") | dWhat == "" then do
      model~ask(lineNo, "I need 'A NAME is due the X days after it was added' (or: NUMBER days): '"text"'.")
      return .true
    end
    if \self~hasList(dName) then do
      model~ask(lineNo, "A list is needed first: I keep a list of ... for '"dName"': '"text"'.")
      return .true
    end
    f = model~add("listdue", lineNo, text, status)
    f~cls = dName
    if dWhat~abbrev("the ") then do
      f~how = "field"
      f~field = dWhat~substr(5)~strip
    end
    else do
      n = self~number(dWhat)
      if n == .nil then do
        model~facts~removeItem(f)
        model~ask(lineNo, "How many days? I need a number, or 'the X' for a value of the" dName": '"text"'.")
        return .true
      end
      f~how = "number"
      f~days = n
    end
    return .true
  end
  if s~right(43) == " is marked on the screen when it is overdue" & \screenText then do
    parse var s dLead dName " is marked on the screen when it is overdue"
    if (dLead == "a" | dLead == "an") & self~hasList(dName~strip) then do
      f = model~add("listduemark", lineNo, text, status)
      f~cls = dName~strip
      return .true
    end
  end
  if s~abbrev("the screen shows the day a ") | s~abbrev("the screen shows the day an ") then do
    parse var s "the screen shows the day " . dName " is due"
    if dName \== "" & self~hasList(dName~strip) then do
      f = model~add("listdueshown", lineNo, text, status)
      f~cls = dName~strip
      return .true
    end
  end
  /* dev19: an add that acts on the thing it belongs to:
       When I add a LOAN I LEND the TOOL.
       When I add a LOAN I RETURN the TOOL with NUMBER.
       When I add a LOAN I RETURN the TOOL with the X.     (a given value of the new thing) */
  /* dev25: When I add a NAME I tell the outside HOOK.
            When a NAME is overdue I tell the outside HOOK. */
  if s~abbrev("when ") & s~pos(" i tell the outside ") > 0 & \screenText then do
    parse var s "when " head " i tell the outside " hook
    hook = hook~strip
    kind = ""
    name = ""
    if head~word(1) == "i" & head~word(2) == "add" & (head~word(3) == "a" | head~word(3) == "an") then do
      kind = "listtelladd"
      name = head~subword(4)
    end
    else if (head~word(1) == "a" | head~word(1) == "an") & head~words > 3 & head~subword(head~words - 1) == "is overdue" then do
      kind = "listtelldue"
      name = head~subword(2, head~words - 3)
    end
    if kind == "" | hook == "" | hook~verify("abcdefghijklmnopqrstuvwxyz0123456789 -") > 0 then do
      model~ask(lineNo, "I need 'When I add a NAME I tell the outside HOOK' or 'When a NAME is overdue I tell the outside HOOK', the HOOK in plain words: '"text"'.")
      return .true
    end
    if \self~hasList(name) then do
      model~ask(lineNo, "A list is needed first: I keep a list of ... for '"name"': '"text"'.")
      return .true
    end
    f = model~add(kind, lineNo, text, status)
    f~cls = name
    f~short = hook
    return .true
  end
  /* dev51: an action that does another one for every thing that belongs to it:
       When I CANCEL an ORDER I RESTOCK the PRODUCT of each ORDER PRODUCT with the X. */
  if s~abbrev("when i ") & s~pos(" of each ") > 0 & \screenText then do
    parse var s "when i " wHead " i " wDo " of each " wPart
    wWith = ""
    at = wPart~lastPos(" with ")
    if at > 0 then do
      wWith = wPart~substr(at + 6)~strip
      wPart = wPart~left(at - 1)~strip
    end
    at = max(wHead~lastPos(" a "), wHead~lastPos(" an "))
    at2 = wDo~lastPos(" the ")
    if at == 0 | at2 == 0 | wPart == "" then do
      model~ask(lineNo, "I need 'When I SHORT a NAME I SHORT the OTHER of each PART with the X': '"text"'.")
      return .true
    end
    wOn = wHead~left(at - 1)~strip
    wOwner = wHead~substr(at + 1)~subword(2)
    wShort = wDo~left(at2 - 1)~strip
    wThing = wDo~substr(at2 + 5)~strip
    do wName over .array~of(wOwner, wThing, wPart)
      if self~hasList(wName) then iterate
      model~ask(lineNo, "A list is needed first: I keep a list of ... for '"wName"': '"text"'.")
      return .true
    end
    f = model~add("eachact", lineNo, text, status)
    f~on = wOn
    f~cls = wOwner
    f~short = wShort
    f~thing = wThing
    f~part = wPart
    f~withKind = ""
    f~with = ""
    f~plain = s
    if wWith \== "" then do
      if wWith~abbrev("the ") then do
        f~withKind = "field"
        f~with = wWith~substr(5)~strip
        if f~with~right(wPart~length + 8) == " of the" wPart then f~with = f~with~left(f~with~length - wPart~length - 8)
      end
      else do
        n = self~number(wWith)
        if n == .nil then do
          model~facts~removeItem(f)
          model~ask(lineNo, "After 'with' I need a number, or 'the X' for a value of the" wPart": '"text"'.")
          return .true
        end
        f~withKind = "number"
        f~with = n
      end
    end
    return .true
  end
  if (s~abbrev("when i add a ") | s~abbrev("when i add an ") | ((s~abbrev("when i close a ") | s~abbrev("when i close an ")) & s~pos(" i ", 12) > 0)) & \screenText then do
    wOn = s~word(3)
    parse var s "when i " . " " . wRest
    parse var wRest wChild " i " wDo
    wWith = ""
    if wDo~pos(" with ") > 0 then do
      at = wDo~lastPos(" with ")
      wWith = wDo~substr(at + 6)~strip
      wDo = wDo~left(at - 1)
    end
    at = wDo~lastPos(" the ")
    if at == 0 | wChild == "" then do
      model~ask(lineNo, "I need 'When I add a NAME I SHORT NAME the OTHER' (or: ... with NUMBER, ... with the X): '"text"'.")
      return .true
    end
    wShort = wDo~left(at - 1)~strip
    wOwner = wDo~substr(at + 5)~strip
    wChild = wChild~strip
    if \self~hasList(wChild) | \self~hasList(wOwner) then do
      model~ask(lineNo, "Both need a list first: I keep a list of ... for '"wChild"' and for '"wOwner"': '"text"'.")
      return .true
    end
    f = model~add("addact", lineNo, text, status)
    f~on = wOn
    f~cls = wChild
    f~owner = wOwner
    f~short = wShort
    f~withKind = ""
    f~with = ""
    if wWith \== "" then do
      if wWith~abbrev("the ") then do
        f~withKind = "field"
        f~with = wWith~substr(5)~strip
      end
      else do
        n = self~number(wWith)
        if n == .nil then do
          model~facts~removeItem(f)
          model~ask(lineNo, "After 'with' I need a number, or 'the X' for a value of the new" wChild": '"text"'.")
          return .true
        end
        f~withKind = "number"
        f~with = n
      end
    end
    f~plain = s
    return .true
  end
  /* dev18: a change that happens by itself:
       When the STRIKES is 3 the STANDING becomes BARRED.
       (or: is over N | is under N | is WORD; "the STRIKES of a MEMBER" names the class) */
  if s~abbrev("when the ") & s~pos(" becomes ") > 0 & \screenText then do
    parse var s "when the " aLeft " becomes " aWord
    at = aLeft~lastPos(" the ")
    aCond = ""
    aTarget = ""
    if at > 0 then do
      aCond = aLeft~left(at - 1)
      aTarget = aLeft~substr(at + 5)~strip
    end
    parse var aCond aField " is " aHow
    aCls = ""
    if aField~pos(" of a ") > 0 then parse var aField aField " of a " aCls
    else if aField~pos(" of an ") > 0 then parse var aField aField " of an " aCls
    aField = aField~strip
    aHow = aHow~strip
    aOp = "is"
    if aHow~word(1) == "over" | aHow~word(1) == "under" then do
      aOp = aHow~word(1)
      aHow = aHow~subword(2)
    end
    if aTarget == "" | aHow == "" | aWord~strip == "" then do
      model~ask(lineNo, "I need 'When the X is V the Y becomes W' (or: is over N, is under N): '"text"'.")
      return .true
    end
    aValue = self~number(self~choiceIndex(aField, aHow))
    if aValue == .nil then do
      model~ask(lineNo, "What is '"aHow"'? I need a number, or one of the choices of the" aField": '"text"'.")
      return .true
    end
    tValue = self~number(self~choiceIndex(aTarget, aWord~strip))
    if tValue == .nil then do
      model~ask(lineNo, "What is '"aWord~strip"'? I need a number, or one of the choices of the" aTarget": '"text"'.")
      return .true
    end
    f = model~add("auto", lineNo, text, status)
    f~cls = aCls~strip
    f~field = aField
    f~op = aOp
    f~value = aValue
    f~how = aHow
    f~target = aTarget
    f~tvalue = tValue
    f~tword = aWord~strip
    f~plain = s
    return .true
  end
  /* dev24: The screen shows the total of the X of the NAMES a OTHER has. */
  if s~abbrev("the screen shows the total of the ") & s~right(4) == " has" then do
    parse var s "the screen shows the total of the " tField " of " tRest
    tRest = tRest~strip
    if tRest~abbrev("the ") then tRest = tRest~substr(5)~strip
    n = tRest~words
    if n >= 4 & (tRest~word(n - 2) == "a" | tRest~word(n - 2) == "an") then do
      tOne = self~oneOf(tRest~subword(1, n - 3))
      owner = tRest~word(n - 1)
      if tField \== "" & tOne \== "" & self~hasList(tOne) & self~hasList(owner) then do
        f = model~add("listownertotal", lineNo, text, status)
        f~cls = tOne
        f~field = tField~strip
        f~owner = owner
        return .true
      end
    end
    model~ask(lineNo, "I need 'The screen shows the total of the X of the NAMES a OTHER has', with a list for both: '"text"'.")
    return .true
  end
  /* dev24: The screen shows only the NAMES where the X is WORD.
            I can show the NAMES where the X is WORD. */
  if s~abbrev("the screen shows only the ") | s~abbrev("i can show the ") then do
    kind = "listshow"
    if s~abbrev("the screen shows only the ") then do
      kind = "listonly"
      parse var s "the screen shows only the " wMany " where the " wField " is " wWord
    end
    else parse var s "i can show the " wMany " where the " wField " is " wWord
    wOne = self~oneOf(wMany~strip)
    wValue = .nil
    if wField \== "" then wValue = self~number(self~choiceIndex(wField~strip, wWord~strip))
    if wOne == "" | wValue == .nil then do
      model~ask(lineNo, "I need 'where the X is WORD', with a list of the NAMES and a choice word or a number: '"text"'.")
      return .true
    end
    if \self~hasList(wOne) then do
      model~ask(lineNo, "A list is needed first: I keep a list of" wMany~strip": '"text"'.")
      return .true
    end
    f = model~add(kind, lineNo, text, status)
    f~cls = wOne
    f~field = wField~strip
    f~value = wValue
    f~tword = wWord~strip
    return .true
  end
  /* dev18: a total over a list:
       The screen shows the total of the COST of the TOOLS.   (or: of all the TOOLS) */
  if s~abbrev("the screen shows the total of the ") then do
    parse var s "the screen shows the total of the " tField " of " tMany
    tMany = tMany~strip
    if tMany~abbrev("all ") then tMany = tMany~substr(5)~strip
    if tMany~abbrev("the ") then tMany = tMany~substr(5)~strip
    tOne = self~oneOf(tMany)
    if tField == "" | tOne == "" then do
      model~ask(lineNo, "I need 'The screen shows the total of the X of the NAMES', with a list of the NAMES: '"text"'.")
      return .true
    end
    if \self~hasList(tOne) then do
      model~ask(lineNo, "A list is needed first: I keep a list of" tMany": '"text"'.")
      return .true
    end
    f = model~add("listtotal", lineNo, text, status)
    f~cls = tOne
    f~field = tField~strip
    return .true
  end
  if s~pos(" belongs to ") > 0 & \screenText then do
    parse var s lead child " belongs to " art owner
    if (lead == "a" | lead == "an" | lead == "each" | lead == "every") & (art == "a" | art == "an") then do
      child = child~strip
      owner = owner~strip
      if \self~hasList(child) | \self~hasList(owner) then do
        model~ask(lineNo, "Both need a list first: I keep a list of ... for '"child"' and for '"owner"': '"text"'.")
        return .true
      end
      /* "A visit has a visitor, a duration and a cat." and then "A visit
         belongs to a cat.": the held cat and the owner are one thing, said
         twice.  The held value is taken out; the owner stays. */
      merged = .false
      do g over model~facts~copy
        if g~kind == "field" then do
          if g~cls == child & g~name == owner then do
            model~facts~removeItem(g)
            merged = .true
          end
        end
      end
      f = model~add("belongs", lineNo, text, status)
      f~cls = child
      f~owner = owner
      f~merged = (merged == .true)
      return .true
    end
  end
  if s~abbrev("i can find a ") | s~abbrev("i can find an ") then do
    parse var s "i can find " . name " by the " field
    if field \== "" & self~hasList(name~strip) then do
      f = model~add("listfind", lineNo, text, status)
      f~cls = name~strip
      f~field = field~strip
      self~needField(f~cls, f~field, lineNo, text, status)
      return .true
    end
  end
  if s~pos(" is marked on the screen when the ") > 0 & \screenText then do
    parse var s lead name " is marked on the screen when the " field " is " how
    op = "is"
    if how~word(1) == "over" | how~word(1) == "under" then do
      op = how~word(1)
      how = how~subword(2)
    end
    if how~word(1) == "not" then do
      op = "not"
      how = how~subword(2)
    end
    /* dev55: a mark that hangs on what it belongs to:
         A LESSON is marked on the screen when the STANDING of the TEACHER is LEAVE. */
    above = ""
    if field~pos(" of the ") > 0 then parse var field field " of the " above
    value = self~number(self~choiceIndex(field~strip, how~strip))
    if above \== "" & (lead == "a" | lead == "an") & self~hasList(name~strip) then do
      if value == .nil | \self~hasList(above~strip) then do
        model~ask(lineNo, "I need 'A NAME is marked on the screen when the X of the OTHER is WORD', with a list for both: '"text"'.")
        return .true
      end
      f = model~add("awaymark", lineNo, text, status)
      f~cls = name~strip
      f~owner = above~strip
      f~field = field~strip
      f~op = op
      f~value = value
      f~word = how~strip
      return .true
    end
    if (lead == "a" | lead == "an") & self~hasList(name~strip) then do
      if value == .nil then do
        model~ask(lineNo, "I need a number after 'is', 'is over' or 'is under': '"text"'.")
        return .true
      end
      f = model~add("listmark", lineNo, text, status)
      f~cls = name~strip
      f~field = field~strip
      f~op = op
      f~value = value
      self~needField(f~cls, f~field, lineNo, text, status)
      return .true
    end
  end
  /* dev23: The screen does not show a closed NAME. */
  if s~abbrev("the screen does not show a closed ") | s~abbrev("the screen does not show an closed ") then do
    parse var s "the screen does not show " . "closed " name
    name = name~strip
    if self~hasList(name) then do
      f = model~add("listhideclosed", lineNo, text, status)
      f~cls = name
      return .true
    end
    model~ask(lineNo, "A list is needed first: I keep a list of ... for '"name"': '"text"'.")
    return .true
  end
  if s~abbrev("the screen shows how many ") then do
    parse var s "the screen shows how many " many " a " owner " has"
    if owner == "" then parse var s "the screen shows how many " many " an " owner " has"
    kind = "listcount"
    many = many~strip
    if many~abbrev("open ") then do
      kind = "listopencount"
      many = many~substr(6)~strip
    end
    child = self~oneOf(many)
    if child \== "" & self~hasList(owner~strip) then do
      f = model~add(kind, lineNo, text, status)
      f~cls = child
      f~owner = owner~strip
      return .true
    end
  end
  /* After I add a NAME the screen says TEXT.   (add, change, remove) */
  if s~abbrev("after i ") & s~pos(" says ") > 0 then do
    /* dev43: word by word: the text may have an "a" of its own */
    parse var s "after i " front " the screen says " .
    parse var front verb art name
    if art \== "a" & art \== "an" then name = ""
    name = name~strip
    op = ""
    if verb == "add" then op = "add"
    else if verb == "change" then op = "change"
    else if verb == "remove" then op = "remove"
    else if verb == "close" then op = "close"
    if op \== "" & name \== "" then do
      if \self~hasList(name) then do
        model~ask(lineNo, "There is no list of '"name"' yet. Say first: I keep a list of ... : '"text"'.")
        return .true
      end
      words = text~substr(text~caselessPos(" says ") + 6)~strip~strip("T", ".")~strip
      if words~left(1) == '"' & words~right(1) == '"' & words~length > 1 then words = words~substr(2, words~length - 2)
      f = model~add("listsay", lineNo, text, status)
      f~cls = name
      f~op = op
      f~words = words~changestr('"', "'")
      return .true
    end
  end
  /* A NAME remembers the day and the time it was added. */
  if s~right(13) == " it was added" & s~pos(" remembers ") > 0 then do
    parse var s lead name " remembers " .
    if lead == "a" | lead == "an" | lead == "each" | lead == "every" then do
      if \self~hasClass(name~strip) then do
        model~ask(lineNo, "There is no class '"name~strip"': '"text"'.")
        return .true
      end
      f = model~add("liststamp", lineNo, text, status)
      f~cls = name~strip
      return .true
    end
  end
  if s~right(12) == " comes first" & \screenText then do
    parse var s "the " age name " comes first"
    if (age == "newest" | age == "oldest") & self~hasList(name~strip) then do
      f = model~add("listorder", lineNo, text, status)
      f~cls = name~strip
      f~order = age
      f~field = ""
      return .true
    end
  end
  if s~abbrev("the list ") | s~abbrev("the screen shows the list") then do
    which = curList
    rest = s
    if s~abbrev("the screen shows the list") then rest = ("the list" s~substr(26) "is shown")~space
    if rest~abbrev("the list of ") then do
      parse var rest "the list of " many " is " tail
      which = self~oneOf(many~strip)
      rest = "the list is" tail
    end
    if which == "" | \self~hasList(which) then do
      model~ask(lineNo, "Which list? Say first: I keep a list of ... : '"text"'.")
      return .true
    end
    select
      when rest == "the list is kept" | rest == "the list is stored" | rest == "the list is saved" then do
        f = model~add("listkept", lineNo, text, status)
        f~cls = which
        return .true
      end
      when rest~strip == "the list is shown" then do
        f = model~add("listshown", lineNo, text, status)
        f~cls = which
        return .true
      end
      when rest~abbrev("the list is in the order of the ") then do
        f = model~add("listorder", lineNo, text, status)
        f~cls = which
        f~order = "field"
        f~field = rest~substr(33)~strip
        self~needField(which, f~field, lineNo, text, status)
        return .true
      end
      otherwise nop
    end
  end

  if \screenText then if self~guardSentence(s, lineNo, text, status) then return .true

  /* make [me] a class NAME [in the package P] */
  if s~abbrev("make me a class ") | s~abbrev("make a class ") then do
    parse var s . "class " name " in the package " pkg .
    name = name~strip
    if name == "" then return .false
    f = model~add("class", lineNo, text, status)
    f~name = name
    curClass = name
    if pkg \== "" then do
      p = model~add("package", lineNo, text, status)
      p~cls = name
      p~name = pkg
    end
    return .true
  end

  /* use BASE to create a NAME: a kind of BASE */
  if s~abbrev("use ") then do
    parse var s "use " base " to create " name
    if name == "" then return .false
    first = name~word(1)
    if first == "a" | first == "an" then name = name~subword(2)
    if \self~hasClass(base) then do
      model~ask(lineNo, "There is no class '"base"' yet. Make it first.")
      return .true
    end
    f = model~add("class", lineNo, text, status)
    f~name = name
    f~base = base
    curClass = name
    return .true
  end

  /* [a] variable X will be added: the last thing holds X */
  added = ""
  if s~abbrev("variable ") then parse var s "variable " added " will be added" .
  else if s~abbrev("a variable ") then parse var s "a variable " added " will be added" .
  if added \== "" then do
    if curClass == "" then do
      model~ask(lineNo, "Which class? No class was made before '"text"'.")
      return .true
    end
    self~needField(curClass, added, lineNo, text, status)
    return .true
  end

  /* ACTIONS have the F deducted the value of X: more that the action does, in this kind.
     With "Before the D, " in front: only on a day before the date D. */
  early = ""
  rest = s
  if s~abbrev("before the ") then parse var s "before the " early ", " rest
  parse var rest who " have the " field " deducted the value of " operand
  if operand \== "" then do
    act = self~actionCalled(who)
    if act == .nil then do
      model~ask(lineNo, "I do not know the action '"who"'. Give an action that name with 'Call it NAME.'")
      return .true
    end
    x = model~add("extra", lineNo, text, status)
    x~cls = curClass
    x~action = act~line
    x~field = field
    x~dir = "down"
    x~operand = operand
    x~thing = ""
    x~when = early
    curExtra = x
    return .true
  end

  /* X will be added to the F of THING: the same action also changes another thing */
  parse var s operand " will be added to the " field " of " thing
  if thing \== "" then do
    if curExtra == .nil then do
      model~ask(lineNo, "In which action? Say first what the action does, as in 'Withdrawals have the balance deducted the value of X.'")
      return .true
    end
    x = model~add("extra", lineNo, text, status)
    x~cls = curExtra~cls
    x~action = curExtra~action
    x~field = field
    x~dir = "up"
    x~operand = operand
    x~thing = thing
    x~when = curExtra~when
    return .true
  end

  /* make the class part of the package P */
  pkg = ""
  if s~abbrev("make the class part of the package ") then parse var s "make the class part of the package " pkg .
  else if s~abbrev("the class is part of the package ") then parse var s "the class is part of the package " pkg .
  if pkg \== "" then do
    if curClass == "" then do
      model~ask(lineNo, "Which class? No class was made before '"text"'.")
      return .true
    end
    p = model~add("package", lineNo, text, status)
    p~cls = curClass
    p~name = pkg
    return .true
  end

  /* call it NAME: a shorter name for the action just described */
  if s~abbrev("call it ") then do
    if curAction == .nil then return .false
    /* dev54: the fact was made by the sentence before, so the check of a new fact
       does not see this word, and it becomes the name of a function */
    short = s~substr(9)~strip
    if self~noName(short) then do
      model~ask(lineNo, "I cannot take this statement: '"text"'. Say it with plain words: the short name of an action begins with a letter and holds letters, digits and blanks only.")
      return .true
    end
    curAction~name = short~translate("_", " ")
    return .true
  end

  /* i can PHRASE from one C to another: an action on two things */
  if s~abbrev("i can ") then do
    if s~pos(" from one ") > 0 then do
      parse var s "i can " phrase " from one " cls " to another" .
      if \self~hasClass(cls) then do
        model~ask(lineNo, "There is no class '"cls"' yet. Make it first.")
        return .true
      end
      a = model~add("action", lineNo, text, status)
      a~phrase = phrase
      a~name = phrase~translate("_", " ")
      a~cls = cls
      a~composite = .true
      a~steps = .array~new
      a~effects = .array~new
      a~args = .array~new
      curAction = a
      return .true
    end
    /* i can PHRASE a|an C */
    rest = s~substr(7)
    cls = self~classAtEnd(rest)
    if cls == "" then do
      /* the class inside the sentence: "I can send a cat to a foster family".
         It is taken only when one class, in one place, fits. */
      found = ""
      hits = 0
      do f over model~facts
        if f~kind \== "class" then iterate
        do art over .array~of("a", "an")
          at = (" "rest" ")~pos(" "art f~name" ")
          if at > 0 then do
            hits = hits + 1
            found = f~name
            before = rest~left(at - 1)~strip
            after = rest~substr(at + art~length + f~name~length + 1)~strip
          end
        end
      end
      if hits == 1 & before \== "" then do
        cls = found
        rest = (before after)~space "a" cls
      end
      /* dev21: words between "a" and the class: "I can let a barred member
         back in".  Taken only when one class is named, once, as a word, with
         "a" or "an" somewhere before it. */
      if cls == "" & hits == 0 then do
        found = ""
        do f over model~facts
          if f~kind \== "class" then iterate
          at = rest~wordPos(f~name)
          if at == 0 then iterate
          if rest~subword(at + f~name~words)~wordPos(f~name) > 0 then hits = hits + 9
          art = 0
          do w = 1 to at - 1
            if rest~word(w) == "a" | rest~word(w) == "an" then art = w
          end
          if art == 0 | art == 1 then iterate
          hits = hits + 1
          found = f~name
          before = rest~subword(1, art - 1) rest~subword(art + 1, at - art - 1)
          after = rest~subword(at + f~name~words)
        end
        if hits == 1 then do
          cls = found
          rest = (before after)~space "a" cls
        end
      end
    end
    if cls == "" then do
      /* dev21: what follows on the line (what it changes, "Call it") must not
         go to the action said before this one */
      curAction = .nil
      model~ask(lineNo, "Which thing is this action on? '"text"' names no class that was made, or more than one.")
      return .true
    end
    n = rest~words - cls~words
    if n < 2 then return .false
    art = rest~word(n)
    if art \== "a" then do
      if art \== "an" then return .false
    end
    n = n + 1
    a = model~add("action", lineNo, text, status)
    a~phrase = rest~subword(1, n - 2)
    a~name = a~phrase~translate("_", " ")
    a~cls = cls
    a~composite = .false
    a~steps = .array~new
    a~effects = .array~new
    a~args = .array~new
    curAction = a
    return .true
  end

  /* first PHRASE the first C, then PHRASE the second C */
  if s~abbrev("first ") then do
    if curAction == .nil then return .false
    if \curAction~composite then return .false
    parse var s "first " step1 ", then " step2
    do step over .array~of(step1, step2)
      parse var step phrase " the " which .
      target = .nil
      do other over model~facts
        if other~kind == "action" then do
          if other~phrase == phrase then target = other
        end
      end
      if target == .nil then do
        model~ask(lineNo, "I do not know the action '"phrase"'. Say 'I can "phrase" a ...' first.")
        iterate
      end
      st = .directory~new
      st~who = which
      st~action = target~line
      curAction~steps~append(st)
      do argName over target~args
        if \curAction~args~hasItem(argName) then curAction~args~append(argName)
      end
    end
    return .true
  end

  /* the F becomes V: the action sets a value (a choice word or a number) */
  parse var s "the " bField " becomes " bWord
  if bWord \== "" & curAction \== .nil & \screenText then do
    bValue = self~number(self~choiceIndex(bField~strip, bWord~strip))
    /* dev58: The RETURNED becomes today. */
    if bValue == .nil & (bWord~strip == "today" | bWord~strip == "empty") then do
      if curAction~days == .nil then curAction~days = .array~new
      d = .directory~new
      d~field = bField~strip
      d~word = bWord~strip
      d~line = lineNo
      curAction~days~append(d)
      return .true
    end
    if bValue == .nil then do
      model~ask(lineNo, "What is '"bWord~strip"'? I need a number, or one of the choices of the" bField~strip": '"text"'.")
      return .true
    end
    e = .directory~new
    e~field = bField~strip
    e~dir = "set"
    e~value = bValue
    e~word = bWord~strip
    e~arg = ""
    e~line = lineNo
    curAction~effects~append(e)
    return .true
  end

  /* dev43: the F goes up|down by N: the same with a number given to the action
     that can only be N */
  parse var s "the " field " goes " dir " by " howMuch
  if (dir == "up" | dir == "down") & howMuch \== "" & \howMuch~abbrev("the ") then do
    n = self~number(howMuch)
    if n \== .nil & curAction \== .nil then if n > 0 then do
      parse var n . "." decimals
      step = "step" n~changestr(".", " point ")
      ignore = self~parse("the" step "is a number from" n "to" n "with" decimals~length "decimal places", lineNo, text, status)
      return self~parse("the" field "goes" dir "by the" step, lineNo, text, status)
    end
  end

  /* the F goes up|down by the A */
  parse var s "the " field " goes " dir " by the " argName
  if argName \== "" then do
    if dir \== "up" then do
      if dir \== "down" then return .false
    end
    if curAction == .nil then do
      model~ask(lineNo, "Which action does this belong to? Say 'I can ...' first.")
      return .true
    end
    e = .directory~new
    e~field = field
    e~dir = dir
    e~arg = argName
    e~line = lineNo
    curAction~effects~append(e)
    if \curAction~args~hasItem(argName) then curAction~args~append(argName)
    return .true
  end

  /* ACTIONS under N cost F | ACTIONS of N and more cost F plus P percent of the A:
     one line of the table of fees of an action */
  who = ""
  parse var s who " under " least " cost " price
  from = 0
  upTo = least
  if price == "" then do
    parse var s who " of " least " and more cost " price
    from = least
    upTo = ""
  end
  if price \== "" then do
    act = self~actionCalled(who)
    if act == .nil then do
      model~ask(lineNo, "I do not know the action '"who"'.")
      return .true
    end
    fixed = 0
    percent = 0
    parse var price a " plus " b " percent of the " .
    if b \== "" then do
      fixed = a
      percent = b
    end
    else do
      parse var price b " percent of the " rest
      if rest \== "" then percent = b
      else fixed = price
    end
    if \least~datatype("N") | \fixed~datatype("N") | \percent~datatype("N") then do
      model~ask(lineNo, "I need numbers in the fee: '"text"'.")
      return .true
    end
    f = model~add("fee", lineNo, text, status)
    f~action = act~line
    f~from = from
    f~upTo = upTo
    f~fixed = fixed
    f~percent = percent
    return .true
  end

  /* the fee of a ACTION is paid to THING */
  parse var s "the fee of a " who " is paid to " thing
  if thing == "" then parse var s "the fees of " who " are paid to " thing
  if thing \== "" then do
    act = self~actionCalled(who)
    if act == .nil then do
      model~ask(lineNo, "I do not know the action '"who"'.")
      return .true
    end
    f = model~add("feeto", lineNo, text, status)
    f~action = act~line
    f~thing = thing
    return .true
  end

  /* in a ACTION the X must be V | must not be V | must not be over N | must not be under N:
     what a thing must be like before the action */
  parse var s "in a " sWho " the " sField " must " sRest
  if sRest == "" then parse var s "in an " sWho " the " sField " must " sRest
  if sRest \== "" & sRest~pos("more than the") == 0 & \screenText then do
    sOp = ""
    /* dev58: In a FINISH the REPORT must not be empty.   (a text or a day) */
    if (sRest == "not be empty" | sRest == "be empty") then if self~number(self~choiceIndex(sField~strip, "empty")) == .nil then do
      act = self~actionCalled(sWho~strip)
      if act == .nil then do
        model~ask(lineNo, "I do not know the action '"sWho~strip"'.")
        return .true
      end
      r = model~add("staterule", lineNo, text, status)
      r~action = act~line
      r~field = sField~strip
      r~op = "full"
      if sRest == "be empty" then r~op = "bare"
      r~value = ""
      r~word = "empty"
      r~plain = s
      return .true
    end
    select
      when sRest~abbrev("not be over ") then do
        sOp = "over"
        sWord = sRest~substr(13)
      end
      when sRest~abbrev("not be under ") then do
        sOp = "under"
        sWord = sRest~substr(14)
      end
      when sRest~abbrev("not be ") then do
        sOp = "not"
        sWord = sRest~substr(8)
      end
      when sRest~abbrev("be ") then do
        sOp = "is"
        sWord = sRest~substr(4)
      end
      otherwise nop
    end
    if sOp \== "" then do
      act = self~actionCalled(sWho~strip)
      if act == .nil then do
        model~ask(lineNo, "I do not know the action '"sWho~strip"'.")
        return .true
      end
      sValue = self~number(self~choiceIndex(sField~strip, sWord~strip))
      if sValue == .nil then do
        model~ask(lineNo, "What is '"sWord~strip"'? I need a number, or one of the choices of the" sField~strip": '"text"'.")
        return .true
      end
      r = model~add("staterule", lineNo, text, status)
      r~action = act~line
      r~field = sField~strip
      r~op = sOp
      r~value = sValue
      r~word = sWord~strip
      r~plain = s
      return .true
    end
  end

  /* in a ACTION the A must not be more than the F: a rule inside one action */
  parse var s "in a " who " the " argName " must not be more than the " field
  if field \== "" then do
    act = self~actionCalled(who)
    if act == .nil then do
      model~ask(lineNo, "I do not know the action '"who"'.")
      return .true
    end
    r = model~add("actrule", lineNo, text, status)
    r~action = act~line
    r~arg = argName
    r~field = field
    r~plain = s
    return .true
  end

  /* a|an C does not permit ACTIONS: this kind refuses the action */
  parse var s art cls " does not permit " who
  if who \== "" then do
    act = self~actionCalled(who)
    if act == .nil | \self~hasClass(cls) then do
      model~ask(lineNo, "I do not know the action '"who"' or the class '"cls"'.")
      return .true
    end
    r = model~add("forbid", lineNo, text, status)
    r~cls = cls
    r~action = act~line
    r~plain = s
    return .true
  end

  /* a|an NAME is a kind of ACTION: the same action under another name, for the last thing */
  parse var s art name " is a kind of " who
  if who \== "" then do
    base = self~actionCalled(who)
    if base == .nil then do
      model~ask(lineNo, "I do not know the action '"who"'.")
      return .true
    end
    a = model~add("action", lineNo, text, status)
    a~phrase = name
    a~name = name~translate("_", " ")
    a~cls = curClass
    a~composite = .false
    a~steps = .array~new
    a~effects = .array~new
    do e over base~effects
      a~effects~append(e)
    end
    a~args = .array~new
    do argName over base~args
      a~args~append(argName)
    end
    curAction = a
    return .true
  end

  /* the F must not go under|over N: a limit that is a number */
  parse var s "the " field " must not go " dir number
  if number \== "" & number~word(1) \== "the" then do
    if dir \== "under" then do
      if dir \== "over" then return .false
    end
    value = self~number(number~strip)
    if value == .nil then do
      model~ask(lineNo, "What number is '"number~strip"'?")
      return .true
    end
    r = model~add("rule", lineNo, text, status)
    r~field = field
    r~dir = dir
    r~bound = ""
    r~number = value
    r~cls = curClass
    r~plain = s
    return .true
  end

  /* the F must not go under|over the G */
  parse var s "the " field " must not go " dir " the " bound
  if bound \== "" then do
    if dir \== "under" then do
      if dir \== "over" then return .false
    end
    r = model~add("rule", lineNo, text, status)
    r~field = field
    r~dir = dir
    r~bound = bound
    r~cls = curClass
    r~plain = s
    return .true
  end

  /* a|an A must be more than N */
  parse var s art argName " must be more than " least
  if least \== "" then do
    value = self~number(least)
    if value == .nil then do
      model~ask(lineNo, "What number is '"least"'?")
      return .true
    end
    r = model~add("argrule", lineNo, text, status)
    r~arg = argName
    r~least = value
    r~plain = s
    return .true
  end

  /* a new C starts with a F of N */
  parse var s "a new " cls " starts with a " field " of " amount
  if amount == "" then parse var s "a new " cls " starts with an " field " of " amount
  if amount \== "" then do
    amount = self~choiceIndex(field, amount)
    value = self~number(amount)
    if value == .nil then do
      /* dev43: "starts with a standing of trusted" may be said before "the
         standing is one of": it is read again at the end */
      if \again then do
        later~append(.array~of(text, lineNo, curClass))
        return .true
      end
      /* dev58: a day starts as today, or empty */
      if amount == "today" | amount == "empty" then value = amount
      else do
        model~ask(lineNo, "What number is '"amount"'?")
        return .true
      end
    end
    /* saying what a new thing starts with says that it holds it */
    if self~hasClass(cls) then do
      if \self~holds(cls, field) then self~needField(cls, field, lineNo, text, status)
    end
    i = model~add("initial", lineNo, text, status)
    i~cls = cls
    i~field = field
    i~value = value
    return .true
  end

  /* put X in the C */
  parse var s "put " thing " in the " cls
  if cls \== "" then do
    if \self~hasClass(cls) then do
      model~ask(lineNo, "There is no class '"cls"' yet. Make it first.")
      return .true
    end
    f = model~add("field", lineNo, text, status)
    f~cls = cls
    f~name = thing
    return .true
  end

  /* the X, the Y and the Z are whole numbers | a C X is a number, the value
     range is a signed double | the X is text */
  kind = ""
  parse var s things ", the value range is " range
  range = range~strip
  /* ... from A to B [with N decimal places]: the limits of the value */
  low = ""
  high = ""
  places = 0
  /* the X is one of A, B and C: a choice. It is kept as a whole number from 1,
     in the order the choices are said, so every rule and limit works on it. */
  parse var s "the " cField " is one of " cOptions
  if cOptions \== "" & \screenText then do
    names = self~items(cOptions)
    if names~items < 2 then do
      model~ask(lineNo, "A choice needs two or more words: '"text"'.")
      return .true
    end
    ch = model~add("choices", lineNo, text, status)
    ch~name = cField~strip
    ch~options = names
    inChoice = .true
    known = self~parse("the" cField~strip "is a number from 1 to" names~items "with 0 decimal places", lineNo, text, status)
    inChoice = .false
    return known
  end
  /* the X is text from A to B letters: the limits of a text */
  minLen = ""
  maxLen = ""
  parse var things tBefore " from " tLow " to " tHigh " letter" tTail
  if things~pos(" letter") > 0 & tHigh \== "" & (tTail == "" | tTail == "s") & \screenText then do
    if \tLow~strip~datatype("W") | \tHigh~strip~datatype("W") then do
      model~ask(lineNo, "I need whole numbers in 'text from A to B letters': '"text"'.")
      return .true
    end
    minLen = tLow~strip
    maxLen = tHigh~strip
    things = tBefore
  end
  parse var things before " from " lowText " to " rest
  if rest \== "" & \screenText then do
    parse var rest highText " with " placesText " decimal place" .
    low = lowText~strip
    high = highText~strip
    if low == "zero" then low = 0
    if high == "zero" then high = 0
    if placesText \== "" then places = placesText~strip
    if \low~datatype("N") | \high~datatype("N") | \places~datatype("W") then do
      model~ask(lineNo, "I need numbers in 'from A to B with N decimal places': '"text"'.")
      return .true
    end
    things = before
  end
  /* dev58: The RETURNED is a date, or empty. */
  mayEmpty = .false
  do ending over .array~of(" is a date, or empty", " is a date or empty", " is a date, and may be empty", " is a date and may be empty", " is a date, and may be left empty", " is a date and may be left empty", " is a date, or left empty")
    if \mayEmpty & things~right(ending~length) == ending then do
      mayEmpty = .true
      things = things~left(things~length - ending~length) "is a date"
    end
  end
  do ending over .array~of(" are whole numbers", " is a whole number", " are numbers", " is a number", " are text", " is text", " are dates", " is a date")
    if kind == "" then do
      if things~right(ending~length) == ending then do
        kind = ending~word(ending~words)
        if kind == "numbers" then kind = "number"
        if kind == "dates" then kind = "date"
        if ending~pos("whole") > 0 then kind = "whole"
        things = things~left(things~length - ending~length)
      end
    end
  end
  if kind \== "" then do
    code = ""
    if range \== "" then do
      if range~word(1) == "a" then range = range~subword(2)
      select
        when range == "signed double" then code = "double"
        when range == "signed 32 bit whole number" then code = "int32"
        when range == "signed 64 bit whole number" then code = "int64"
        otherwise do
          model~ask(lineNo, "I do not know the value range '"range"'. Known: a signed double, a signed 32 bit whole number, a signed 64 bit whole number.")
          return .true
        end
      end
    end
    do thing over self~items(things)
      /* "bank account balance": the balance of a bank account */
      owner = self~classAtStart(thing)
      /* "loan period", when a loan was said to have a "loan period", is that
         value by its whole name, and not the "period" of a loan */
      if owner \== "" then do
        if self~holds(owner, thing) then owner = ""
        /* dev43: an order that has a "customer name" means that, and not the
           name of a customer */
        else if curClass \== "" & curClass \== owner then if self~holds(curClass, thing) then owner = ""
      end
      if owner \== "" then do
        thing = thing~subword(owner~words + 1)
        self~needField(owner, thing, lineNo, text, status)
      end
      t = model~add("type", lineNo, text, status)
      t~name = thing
      t~type = kind
      t~range = code
      t~low = low
      t~high = high
      t~places = places
      t~minLen = minLen
      t~maxLen = maxLen
      t~mayEmpty = mayEmpty
      if minLen \== "" & kind \== "text" then do
        model~ask(lineNo, "Only a text has a number of letters: '"text"'.")
        return .true
      end
    end
    return .true
  end

  /* the screen, said in sentences.  Texts keep the letters as they were written.
       The screen of a NAME shows the X, the Y and the Z.
       The title of the screen is TEXT.
       Put the X beside the Y.      Put the X under the Y.
       Call the X TEXT on the screen. */
  shows = ""
  if s~abbrev("the screen of ") then do
    parse var s "the screen of " who " shows " shows
    do lead over .array~of("a ", "an ", "the ")
      if who~abbrev(lead) then who = who~substr(lead~length + 1)
    end
    if shows \== "" then do
      if \self~hasClass(who) then do
        model~ask(lineNo, "I do not know the class '"who"'.")
        return .true
      end
      curClass = who
    end
  end
  else if s~abbrev("the screen shows ") then parse var s "the screen shows " shows
  if shows \== "" then do
    if curClass == "" then do
      model~ask(lineNo, "Which class? No class was made before '"text"'.")
      return .true
    end
    f = model~add("layout", lineNo, text, status)
    f~cls = curClass
    f~what = "order"
    f~names = self~items(shows)
    return .true
  end
  if s~abbrev("the title of the screen is ") then do
    f = model~add("layout", lineNo, text, status)
    f~cls = curClass
    /* dev53: after "An order contains products" the sentences are about the order
       product, and "The title of the screen is Orders" is still about the orders */
    title = s~substr(28)~strip~strip("T", ".")
    do one over model~facts
      if one~kind \== "list" then iterate
      if one~plural == title & one~cls \== curClass then f~cls = one~cls
    end
    f~what = "title"
    f~text = text~substr(text~lower~pos(" is ") + 4)~strip~strip("T", ".")~changestr('"', "'")
    return .true
  end
  if s~abbrev("put the ") then do
    how = ""
    do word over .array~of(" beside the ", " under the ")
      if how == "" & s~pos(word) > 0 then how = word
    end
    if how \== "" then do
      parse var s "put the " name (how) other
      f = model~add("layout", lineNo, text, status)
      f~cls = curClass
      f~what = how~strip~word(1)
      f~name = name~strip
      f~other = other~strip
      return .true
    end
  end
  if s~abbrev("call the ") & s~right(14) == " on the screen" then do
    rest = text~substr(10)
    rest = rest~left(rest~lower~lastPos(" on the screen") - 1)
    name = ""
    do f over model~facts
      if f~kind == "field" | f~kind == "computed" then do
        if rest~lower~abbrev(f~name" ") & f~name~length > name~length then name = f~name
      end
    end
    if name == "" then do
      parse var rest first .
      name = first~lower
    end
    f = model~add("layout", lineNo, text, status)
    f~cls = curClass
    f~what = "label"
    f~text = rest~substr(name~length + 2)~strip~changestr('"', "'")
    if model~aliases~hasIndex(curClass"."name) then name = model~aliases[curClass"."name]
    f~name = name
    return .true
  end

  /* the X is the A plus|minus|times|divided by the B ...: a value worked out
     from other values, in the order written.  An operand is "the Y", "the Y of
     the OTHER", a number, or "N percent of the Y". */
  if s~abbrev("the ") & s~pos(" is ") > 0 then do
    parse var s "the " name " is " formula
    first = formula~word(1)
    if (first == "the" | self~number(first) \== .nil) & curClass \== "" & name~pos(" must ") == 0 then do
      parts = .array~new
      rest = formula
      op = ""
      do forever
        at = 0
        found = ""
        do word over .array~of(" plus ", " minus ", " times ", " divided by ")
          pos = rest~pos(word)
          if pos > 0 & (at == 0 | pos < at) then do
            at = pos
            found = word
          end
        end
        piece = rest
        if at > 0 then piece = rest~left(at - 1)
        operand = self~operand(piece~strip)
        if operand == .nil then do
          model~ask(lineNo, "What is '"piece~strip"' in '"text"'? An operand is 'the Y', 'the Y of the OTHER', a number, or 'N percent of the Y'.")
          return .true
        end
        operand~op = op
        parts~append(operand)
        if at == 0 then leave
        op = found~strip
        rest = rest~substr(at + found~length)
      end
      f = model~add("computed", lineNo, text, status)
      f~cls = curClass
      f~name = name
      f~parts = parts
      f~plain = s
      return .true
    end
  end

  /* a NAME is backed by a OTHER (or "backed against"): a NAME holds one OTHER,
     given when the NAME is made; its rules may read "the X of the OTHER" */
  who = ""
  other = ""
  if s~pos(" is backed by ") > 0 then parse var s who " is backed by " other
  else if s~pos(" is backed against ") > 0 then parse var s who " is backed against " other
  if other \== "" then do
    do lead over .array~of("a ", "an ", "the ")
      if who~abbrev(lead) then who = who~substr(lead~length + 1)
      if other~abbrev(lead) then other = other~substr(lead~length + 1)
    end
    if \self~hasClass(who) then do
      model~ask(lineNo, "I do not know the class '"who"'. Make it first.")
      return .true
    end
    if \self~hasClass(other) then do
      model~ask(lineNo, "I do not know the class '"other"'. Make it before the class that it backs.")
      return .true
    end
    self~needField(who, other, lineNo, text, status)
    b = model~add("back", lineNo, text, status)
    b~cls = who
    b~other = other
    return .true
  end

  /* THING is a C: one named thing of a class */
  parse var s thing " is a " cls
  if cls == "" then parse var s thing " is an " cls
  if cls \== "" then do
    if self~hasClass(cls) then do
      t = model~add("thing", lineNo, text, status)
      t~name = thing
      t~cls = cls
      return .true
    end
  end

  /* dev45: an ORDER contains several PRODUCTS, each with a QUANTITY and a PRICE.
     Models say it so, and do not think of a third kind of thing by themselves.
     It makes the kind "order product", its list, and both "belongs to". */
  do verb over .array~of(" contains ", " can contain ", " holds ", " can hold ", " has ", " can have ", " is made of ")
    parse var s art whole (verb) how ", each with " things
    if things == "" then parse var s art whole (verb) how " each with " things
    if things == "" then iterate
    if art \== "a" & art \== "an" & art \== "each" & art \== "every" then iterate
    how = how~strip("T", ",")~strip
    parse var how first many
    if first == "one" then parse var how "one or more " many
    else if wordPos(first, "several many different various multiple") == 0 then many = how
    if many~word(1) == "different" then many = many~subword(2)
    return self~basket(whole~strip, many~strip, things, lineNo, text, status)
  end

  /* dev45: a NAME is not overdue when the X is WORD */
  if s~pos(" is not overdue when the ") > 0 & \screenText then do
    parse var s lead name " is not overdue when the " field " is " word
    if (lead == "a" | lead == "an") & word \== "" then do
      if \self~hasList(name~strip) then do
        model~ask(lineNo, "A list is needed first: I keep a list of ... for '"name~strip"': '"text"'.")
        return .true
      end
      value = self~number(self~choiceIndex(field~strip, word~strip))
      if value == .nil then do
        model~ask(lineNo, "'"word~strip"' is not one of the words of the" field~strip": '"text"'.")
        return .true
      end
      f = model~add("listnotdue", lineNo, text, status)
      f~cls = name~strip
      f~field = field~strip
      f~value = value
      f~word = word~strip
      return .true
    end
  end

  /* dev45: the X is copied from the Y of the OTHER */
  if s~abbrev("the ") & s~pos(" is copied from the ") > 0 & \screenText & curClass \== "" then do
    parse var s "the " field " is copied from the " from " of the " other
    if other \== "" then do
      self~needField(curClass, field~strip, lineNo, text, status)
      f = model~add("copied", lineNo, text, status)
      f~cls = curClass
      f~field = field~strip
      f~from = from~strip
      f~owner = other~strip
      return .true
    end
  end

  /* a|an C has a X, a Y and a Z */
  parse var s art cls " has " things
  if things \== "" then do
    if art \== "a" then do
      if art \== "an" then return .false
    end
    /* saying what a thing has makes the thing */
    if \self~hasClass(cls) then do
      f = model~add("class", lineNo, text, status)
      f~name = cls
      model~notes~append("line" lineNo": this made the class '"cls"'; it was not made before.")
    end
    curClass = cls
    do thing over self~items(things)
      self~needField(cls, thing, lineNo, text, status)
    end
    return .true
  end

  return .false

/* dev45: the kind of thing that stands between two others */
::method basket
  expose model curClass baskets
  use arg whole, many, things, lineNo, text, status
  part = self~oneOf(many)
  if part == "" | \self~hasList(whole) | \self~hasList(part) then do
    model~ask(lineNo, "Say both first, each with its list: I keep a list of ... for '"whole"' and for '"many"': '"text"'.")
    return .true
  end
  name = whole part
  if self~hasClass(name) then do
    model~ask(lineNo, "'"name"' was made before: '"text"'.")
    return .true
  end
  pack = ""
  do f over model~facts
    if f~kind == "package" then if f~cls == whole then pack = f~name
  end
  plural = whole many
  made = "make me a class" name
  if pack \== "" then made = made "in the package" pack
  lines = .array~of(made)
  do thing over self~items(things)
    /* "the price at the time of ordering", "the product price" */
    do cut over .array~of(" at the time", " when ", " on the day", " of the "part, " of that "part)
      if thing~pos(cut) > 0 then thing = thing~left(thing~pos(cut) - 1)~strip
    end
    do lead over .array~of("its own ", "its ", "own ")
      if thing~abbrev(lead) then thing = thing~substr(lead~length + 1)
    end
    /* a value with the name of one that the part has is that value as it was
       on the day: the price of the product, copied */
    source = thing
    if \self~holds(part, source) & source~abbrev(part" ") then source = source~substr(part~length + 2)
    do tail over .array~of(" charged", " paid")
      if \self~holds(part, source) & source~right(tail~length) == tail then source = source~left(source~length - tail~length)
    end
    self~needField(name, thing, lineNo, text, status)
    if self~holds(part, source) then do
      lines~append("the" thing "is copied from the" source "of the" part)
      if source \== thing then do t over model~facts~copy
        if t~kind \== "type" then iterate
        if t~name \== source then iterate
        u = t~copy
        u~name = thing
        model~facts~append(u)
        leave
      end
    end
  end
  lines~append("i keep a list of" plural)
  lines~append("i can add a" name "to the list")
  lines~append("the list is kept")
  lines~append("the oldest" name "comes first")
  lines~append("a" name "belongs to a" whole)
  lines~append("a" name "belongs to a" part)
  do line over lines
    if \self~parse(line, lineNo, line, status) then model~ask(lineNo, "I could not read" line)
  end
  self~parse("the title of the screen is" name, lineNo, "The title of the screen is" name~left(1)~upper || name~substr(2)"s", status)
  self~parse("the screen shows the list of" plural, lineNo, "the screen shows the list of" plural, status)
  curClass = name
  baskets~append(.array~of(name, lineNo))
  model~notes~append("line" lineNo": this makes a thing called '"name"', which belongs to a" whole "and to a" part". Speak of it by that name.")
  return .true

/* does the class, or a class it was made from, hold the field? */
::method holds
  expose model
  use arg cls, name
  do while cls \== .nil & cls \== ""
    base = ""
    do f over model~facts
      if f~kind == "field" & f~cls == cls & f~name == name then return .true
      if f~kind == "class" & f~name == cls then do
        if f~base \== .nil then base = f~base
      end
    end
    cls = base
  end
  return .false

/* the class a field belongs to gets the field once */
::method needField
  expose model
  use arg cls, name, lineNo, text, status
  do f over model~facts
    if f~kind == "field" then do
      if f~cls == cls then do
        if f~name == name then return
      end
    end
  end
  f = model~add("field", lineNo, text, status)
  f~cls = cls
  f~name = name

/* dev21: the name and the meaning in a sentence that says what a value is:
   "the X is one of ...", "the X is a number from ...", "the X is text from
   ...", also with "a" or "an" in front.  .nil for any other sentence. */
::method definitionIn
  use arg s
  lead = s~word(1)
  if lead \== "the" & lead \== "a" & lead \== "an" then return .nil
  at = s~pos(" is ", lead~length + 2)
  if at == 0 then return .nil
  name = s~substr(lead~length + 2, at - lead~length - 2)~strip
  meaning = s~substr(at + 4)~strip
  if name == "" | name~pos(" must ") > 0 then return .nil
  if meaning~abbrev("one of ") | meaning~abbrev("a number from ") | meaning~abbrev("text from ") then return .array~of(name, meaning)
  return .nil

/* dev53: whose values a sentence means when it names its things itself: "I can
   show the teams where the standing is active" is about a team, also after the
   sentences of what a team contains */
::method spokenOf
  use arg s, cls
  who = ""
  if s~pos(" where the ") > 0 then do
    parse var s who " where the "
    do k = min(4, who~words) to 1 by -1
      one = self~oneOf(who~subword(who~words - k + 1))
      if one \== "" then return one
    end
    return cls
  end
  if s~pos(" when the ") > 0 & (s~abbrev("a ") | s~abbrev("an ")) then do
    parse var s . who " is " .
    if self~hasClass(who~strip) then return who~strip
  end
  return cls

/* dev21: a sentence with the names that are kept for a class.  "the state
   of the member" and, in the sentences of a member, "the state". */
::method aliased
  expose model
  use arg s, cls
  if model~aliases~items == 0 then return s
  classes = .array~new
  do f over model~facts
    if f~kind == "class" then classes~append(f~name)
  end
  out = " "s" "
  /* said with its class: the X of the C, of a C, of its C */
  do key over model~aliases~allIndexes
    parse var key c "." nm
    alias = model~aliases[key]
    do q over .array~of("of the", "of a", "of an", "of its")
      do stop over .array~of(" ", ",")
        out = out~changeStr(" "nm q c || stop, " "alias q c || stop)
      end
    end
  end
  /* said in the sentences of the class, with "the", "a" or "an" in front,
     and not "of" another class */
  do key over model~aliases~allIndexes
    parse var key c "." nm
    if c \== cls then iterate
    alias = model~aliases[key]
    do art over .array~of("the", "a", "an")
      from = 1
      do forever
        at = out~pos(" "art nm, from)
        if at == 0 then leave
        after = out~substr(at + art~length + nm~length + 2)
        next = out~substr(at + art~length + nm~length + 2, 1)
        from = at + 1
        if next \== " " & next \== "," then iterate
        other = .false
        do q over .array~of("of the ", "of a ", "of an ", "of its ")
          if after~strip("L")~abbrev(q) then do
            who = after~strip("L")~substr(q~length + 1)
            do cn over classes
              if cn \== cls & (who" ")~abbrev(cn" ") then other = .true
              if cn \== cls & (who",")~abbrev(cn",") then other = .true
            end
          end
        end
        if other then iterate
        out = out~left(at) || art alias || out~substr(at + art~length + nm~length + 2)
        from = at + art~length + alias~length + 1
      end
    end
  end
  return out~strip

/* one operand of a formula, or .nil */
::method operand
  use arg piece
  o = .directory~new
  o~percent = ""
  o~via = ""
  if piece~pos(" percent of ") > 0 then do
    parse var piece n " percent of " piece
    if self~number(n~strip) == .nil then return .nil
    o~percent = self~number(n~strip)
    piece = piece~strip
  end
  value = self~number(piece)
  if value \== .nil & piece~words == 1 then do
    o~kind = "number"
    o~value = value
    return o
  end
  if \piece~abbrev("the ") then return .nil
  piece = piece~substr(5)
  if piece~pos(" of the ") > 0 then parse var piece piece " of the " via
  else via = ""
  o~kind = "value"
  o~name = piece~strip
  o~via = via~strip
  return o

/* the longest known class name that the words end with, or "" */
::method classAtEnd
  expose model
  use arg words
  best = ""
  do f over model~facts
    if f~kind == "class" then do
      n = f~name~words
      if words~words > n then do
        if words~subword(words~words - n + 1) == f~name then do
          if n > best~words then best = f~name
        end
      end
    end
  end
  return best

/* the longest known class name that the words start with, or "" */
::method classAtStart
  expose model
  use arg words
  best = ""
  do f over model~facts
    if f~kind == "class" then do
      n = f~name~words
      if words~words > n then do
        if words~subword(1, n) == f~name then do
          if n > best~words then best = f~name
        end
      end
    end
  end
  return best

/* the action a word names: its name, or its name with s */
::method actionCalled
  expose model curClass
  use arg word
  /* a short name of two words is kept with an underscore ("record_wear");
     it is said with a blank ("In a record wear ...") */
  joined = word~translate("_", " ")
  /* dev54: two kinds of camp both depart.  The one of the class that is spoken
     of is meant.  Until now the rule of the second was put on the first. */
  first = .nil
  do f over model~facts
    if f~kind \== "action" then iterate
    if \(f~name == word | f~name"s" == word | f~phrase == word | f~phrase"s" == word | f~name == joined | f~name"s" == joined) then iterate
    if f~cls == curClass then return f
    if first == .nil then first = f
  end
  return first

::method hasClass
  expose model
  use arg name
  do f over model~facts
    if f~kind == "class" then do
      if f~name == name then return .true
    end
  end
  return .false

/* the number of a choice word of a field, or the word itself when it is none */
::method choiceIndex
  expose model
  use arg field, word
  do f over model~facts
    if f~kind == "choices" then do
      if f~name == field then do
        at = f~options~index(word)
        if at \== .nil then return at
      end
    end
  end
  return word

::method hasList
  expose model promised
  use arg name
  do f over model~facts
    if f~kind == "list" then do
      if f~cls == name then return .true
    end
  end
  do many over promised
    if self~oneOf(many) == name then return .true
  end
  return .false

/* "cats" -> "cat": the class that a word for many of them names, or "" */
::method oneOf
  use arg many
  tries = .array~of(many)
  if many~right(3) == "ies" then tries~append(many~left(many~length - 3) || "y")
  if many~right(2) == "es" then tries~append(many~left(many~length - 2))
  if many~right(1) == "s" then tries~append(many~left(many~length - 1))
  do t over tries
    if self~hasClass(t) then return t
  end
  return ""

/* dev56: a rule that holds only when something else is so.  Wanted by Meta AI and
   by Gemini, each in its own words, 1 Jan 2027:
     In a new NAME the X of the OTHER must be WORD when the Y of the OTHER2 is WORD.
   Each OTHER may be the new NAME itself, and then "of the NAME" may be left out.
   Also: must not be, must be WORD or WORD, must be at least | at most NUMBER;
   when ... is not WORD, is over NUMBER, is under NUMBER. */
::method whenSentence
  expose model
  use arg s, lineNo, text, status
  at = s~pos(" when the ")
  head = s~left(at - 1)
  /* dev60: one condition or more: ... when the Y of the OTHER is WORD and the Z of the OTHER2 is WORD */
  asked = .array~new
  rest = " and the " || s~substr(at + 10)
  do while rest \== ""
    parse var rest " and the " part " and the " more
    asked~append(part~strip)
    if more == "" then rest = ""
    else rest = " and the " || more
  end
  parse var head "in a new " child " the " left " must " must
  child = child~strip
  sides = .array~new
  hows = .array~new
  lefts = .array~of(left)
  do part over asked
    parse var part what " is " how
    lefts~append(what)
    hows~append(how~strip)
  end
  do side over lefts
    whose = child
    if side~pos(" of the ") > 0 then parse var side side " of the " whose
    sides~append(.array~of(side~strip, whose~strip))
    if \self~hasList(whose~strip) then do
      model~ask(lineNo, "A list is needed first: I keep a list of ... for '"whose~strip"': '"text"'.")
      return .true
    end
  end
  f = .directory~new
  select
    when must~abbrev("not be over ") then f~op = "over"
    when must~abbrev("not be under ") then f~op = "under"
    when must~abbrev("be at most ") then f~op = "over"
    when must~abbrev("be at least ") then f~op = "under"
    when must~abbrev("not be ") then f~op = "not"
    when must~abbrev("be ") then f~op = "is"
    otherwise f~op = ""
  end
  word = ""
  do lead over .array~of("not be over ", "not be under ", "be at most ", "be at least ", "not be ", "be ") while word == ""
    if must~abbrev(lead) then word = must~substr(lead~length + 1)
  end
  conds = .array~new
  do i = 1 to hows~items
    how = hows[i]
    cop = "is"
    if "not over under"~wordPos(how~word(1)) > 0 then do
      cop = how~word(1)
      how = how~subword(2)
    end
    one = .directory~new
    one~owner = sides[i + 1][2]
    one~field = sides[i + 1][1]
    one~cop = cop
    one~cvalue = self~number(self~choiceIndex(one~field, how~strip))
    if one~cvalue == .nil then word = ""
    conds~append(one)
  end
  values = .array~new
  do one over self~items(word~changestr(" or ", " and "))
    v = self~number(self~choiceIndex(sides[1][1], one))
    if v \== .nil then values~append(v)
    else word = ""
  end
  if f~op == "" | word == "" | values~items == 0 | (values~items > 1 & "is not"~wordPos(f~op) == 0) then do
    model~ask(lineNo, "I need 'In a new NAME the X of the OTHER must be WORD when the Y of the OTHER2 is WORD', each WORD one of the choices or a number: '"text"'.")
    return .true
  end
  r = model~add("whenrule", lineNo, text, status)
  r~cls = child
  r~owner = sides[1][2]
  r~field = sides[1][1]
  r~op = f~op
  r~values = values
  r~conds = conds
  r~plain = s
  return .true

/* "a x, the y and a z" -> the names x, y, z */
::method items
  use arg things
  out = .array~new
  things = things~changestr(",", " and ")~space
  do while things \== ""
    parse var things one " and " things
    one = one~strip
    first = one~word(1)
    if first == "a" | first == "an" | first == "the" then one = one~subword(2)
    if one \== "" then out~append(one)
  end
  return out

::method number
  use arg word
  if word == "zero" then return 0
  if word~datatype("W") then return word
  /* a number with a decimal point: 3.75 */
  if word~datatype("N") & word~verify("0123456789.-") == 0 then return word
  return .nil

/* a correction replaces the earlier firm fact about the same thing */
::method replaceEarlier
  expose model
  use arg fresh
  key = self~keyOf(fresh)
  found = .false
  do old over model~facts
    if old == fresh then iterate
    if old~status \== "firm" then iterate
    if old~kind \== fresh~kind then iterate
    if self~keyOf(old) == key then do
      old~status = "replaced"
      old~replacedBy = fresh~line
      found = .true
    end
  end
  if \found then model~notes~append("line" fresh~line": the correction replaced nothing; it was added as a new fact.")

::method keyOf
  use arg f
  select
    when f~kind == "package" then return f~cls
    when f~kind == "signin" | f~kind == "signinwhere" then return f~kind
    when f~kind == "signinclass" | f~kind == "signinup" then return f~role
    when f~kind == "signinwhen" then return f~role"."f~things"."f~field
    when f~kind == "signinscope" then return f~role"."f~things
    when f~kind == "signinrule" then return f~only"."f~roles~toString("L", "+")"."f~ops~toString("L", "+")"."f~things || self~plus(f~values)
    when f~kind == "initial" then return f~cls"."f~field
    when f~kind == "rule" then return f~cls"."f~field"."f~dir
    when f~kind == "argrule" then return f~arg
    when f~kind == "fee" then return f~action"."f~from
    when f~kind == "back" then return f~cls"."f~other
    when f~kind == "computed" then return f~cls"."f~name
    when f~kind == "layout" then return f~cls"."f~what"."f~name
    when f~kind == "choices" then return f~name
    when f~kind == "staterule" then return f~action"."f~field"."f~op"."f~value
    when f~kind == "list" then return f~cls
    when f~kind == "listop" then return f~cls"."f~op
    when f~kind == "listorder" then return f~cls
    when f~kind == "listkept" then return f~cls
    when f~kind == "listshown" then return f~cls
    when f~kind == "listsay" then return f~cls"."f~op
    when f~kind == "liststamp" then return f~cls
    when f~kind == "belongs" then return f~cls"."f~owner
    when f~kind == "newrule" then return f~cls"."f~owner"."f~field"."f~op"."f~value"."f~word
    when f~kind == "whenrule" then return f~cls"."f~owner"."f~field"."f~plain
    when f~kind == "dayorder" then return f~cls"."f~field"."f~side"."f~other
    when f~kind == "noclash" then return f~who"."f~cls"."f~slot
    when f~kind == "clash" then return f~who"."f~cls"."f~slot
    when f~kind == "auto" then return f~cls"."f~field"."f~op"."f~value"."f~target
    when f~kind == "listtotal" then return f~cls"."f~field
    when f~kind == "listownertotal" then return f~cls"."f~field"."f~owner
    when f~kind == "listonly" then return f~cls
    when f~kind == "listshow" then return f~cls"."f~field"."f~value
    when f~kind == "apiuse" then return f~code
    when f~kind == "apimost" then return "one"
    when f~kind == "apiask" then return f~short
    when f~kind == "apiquestion" | f~kind == "apisend" | f~kind == "apiresponse" then return f~short
    when f~kind == "byhand" then return f~cls"."f~short
    when f~kind == "nopage" then return f~plural
    when f~kind == "apiadd" then return f~cls"."f~short
    when f~kind == "apikeep" | f~kind == "apivat" then return f~short
    when f~kind == "apidecide" then return f~short"."f~answer
    when f~kind == "eachact" then return f~cls"."f~on"."f~part"."f~thing"."f~short
    when f~kind == "addact" then return f~on"."f~cls"."f~owner"."f~short
    when f~kind == "listhideclosed" then return f~cls
    when f~kind == "listopencount" then return f~cls"."f~owner
    when f~kind == "listdue" then return f~cls
    when f~kind == "listtelladd" | f~kind == "listtelldue" then return f~cls"."f~short
    when f~kind == "listduemark" then return f~cls
    when f~kind == "listdueshown" then return f~cls
    when f~kind == "listfind" then return f~cls"."f~field
    when f~kind == "awaymark" then return f~cls"."f~owner"."f~field"."f~op"."f~value
    when f~kind == "listmark" then return f~cls"."f~field"."f~op"."f~value
    when f~kind == "listcount" then return f~cls"."f~owner
    when f~kind == "feeto" then return f~action
    when f~kind == "type" then return f~name
    when f~kind == "class" then return f~name
    when f~kind == "field" then return f~cls"."f~name
    otherwise return f~line
  end


/* facts -> construction */
::class P42Builder public

/* the replies of the clarify step, by the key of the point */
::attribute settled

::method init
  expose settled
  settled = .directory~new

::method module_version
  return "0.1-dev68"

::method module_lastChanged
  return "2026-12-30"

::method build
  use arg model
  c = .directory~new
  c~classes = .array~new
  c~points = .array~new
  /* an idea: the reply keeps it or leaves it out, before anything is built */
  do f over model~facts
    if f~status \== "tentative" then iterate
    pick = self~choice("idea line" f~line)
    if self~settled~hasIndex("idea line" f~line) then do
      if pick == 2 then f~status = "dropped"
      else f~status = "firm"
      f~wasIdea = .true
    end
  end
  c~open = .array~new
  c~placed = .array~new
  /* dev59: an enrolment that only ties a student to a club has nothing of its own.
     A page needs something to type or to show; a note that may stay empty hurts nobody. */
  do lf over model~firm("list")
    has = .false
    do f over model~firm("field")
      if f~cls == lf~cls then has = .true
    end
    ties = .array~new
    do b over model~firm("belongs")
      if b~cls == lf~cls & \ties~hasItem(b~owner) then ties~append(b~owner)
    end
    if has | ties~items == 0 then iterate
    do name over .array~of("note", "remark", "extra note")
      taken = .false
      do t over model~firm("type")
        if t~name == name then taken = .true
      end
      if \taken then leave
    end
    key = "what" lf~cls "holds"
    self~point(c, "A" lf~cls "ties a" ties~toString("L", " to a ")" and has nothing of its own. What does its page show of it?", key, .array~of("a" name", which may stay empty", "the day it was made"))
    day = (self~choice(key) == 2)
    if day then name = "since"
    f = model~add("field", lf~line, lf~text, "firm")
    f~cls = lf~cls
    f~name = name
    t = model~add("type", lf~line, lf~text, "firm")
    t~name = name
    t~range = ""
    t~low = ""
    t~high = ""
    t~places = ""
    t~minLen = 0
    t~maxLen = 200
    t~type = "text"
    if day then do
      t~type = "date"
      i = model~add("initial", lf~line, lf~text, "firm")
      i~cls = lf~cls
      i~field = name
      i~value = "today"
    end
  end
  once = self~onlyOnce(model)
  c~remembered = .array~new
  c~tests = .array~new
  c~remarks = .array~new
  c~placed~appendAll(once)

  c~values = .array~new
  ranges = .directory~new
  types = .directory~new
  lengths = .directory~new
  /* dev57: a day that somebody types, kept in a list: a text of ten characters,
     2027-01-31, and always a real day.  Texts of that form stand in the order of
     the days.  A date that is no value of a list stays what it was. */
  c~dates = .set~new
  do t over model~firm("type")
    if t~type \== "date" & t~isDay \== .true then iterate
    do f over model~firm("field")
      if f~name \== t~name then iterate
      do lf over model~firm("list")
        if lf~cls == f~cls then c~dates~put(t~name)
      end
    end
    /* the day of a "Before the D, ..." stays the number that it is reckoned with */
    do x over model~firm("extra")
      if x~when == t~name then c~dates~remove(t~name)
    end
    if \c~dates~hasIndex(t~name) then iterate
    t~type = "text"
    t~isDay = .true
    t~minLen = 10
    t~maxLen = 10
    /* dev58: a day that starts empty, or that an action empties, may be empty */
    if t~mayEmpty == .true then t~minLen = 0
    do i over model~firm("initial")
      if i~field == t~name & i~value == "empty" then t~minLen = 0
    end
    do a over model~firm("action")
      if a~days \== .nil then do d over a~days
        if d~field == t~name & d~word == "empty" then t~minLen = 0
      end
    end
  end
  /* dev58: only a day becomes today or empty */
  do i over model~firm("initial")
    /* dev60: a text that somebody else writes, such as an API, starts empty */
    plain = .false
    if i~value == "empty" then do t over model~firm("type")
      if t~name == i~field & t~type == "text" & t~minLen == 0 then plain = .true
    end
    if plain then do
      c~usesEmpty = .true
      iterate
    end
    if (i~value == "today" | i~value == "empty") & \c~dates~hasIndex(i~field) then do
      self~point(c, "Line" i~line": the" i~field "can only start as" i~value "when 'The" i~field "is a date.' is said, of a thing that has a list (a text can start as empty when it is text from 0 letters). The line is left out of the code.")
      i~status = "dropped"
    end
  end
  c~usesDays = .false
  do a over model~firm("action")
    if a~days == .nil then iterate
    kept = .array~new
    do d over a~days
      if c~dates~hasIndex(d~field) then kept~append(d)
      else self~point(c, "Line" d~line": the" d~field "can only become" d~word "when 'The" d~field "is a date.' is said, of a thing that has a list. The line is left out of the code.")
    end
    a~days = kept
    if kept~items > 0 then c~usesDays = .true
  end
  do t over model~firm("type")
    if t~minLen \== "" & t~minLen \== .nil then do
      tl = .directory~new
      tl~name = t~name
      tl~min = t~minLen
      tl~max = t~maxLen
      tl~line = t~line
      tl~said = t~text
      tl~text = "the" t~name "must be from" t~minLen "to" t~maxLen "letters"
      if c~dates~hasIndex(t~name) then tl~text = "the" t~name "must be a day, such as 2027-01-31"
      lengths[t~name] = tl
      c~placed~append("line" t~line "('"t~text"') gives: the width of the stored text, the width of the field on a screen, and the check when it is given.")
    end
  end
  c~lengths = lengths
  /* dev57: a limit that is a number says nothing about a text or a day */
  do kind over .array~of("rule", "listmark", "initial")
    do f over model~firm(kind)
      name = f~field
      if \lengths~hasIndex(name) then if kind == "rule" then if lengths~hasIndex(f~bound) then name = f~bound
      if \lengths~hasIndex(name) then iterate
      if kind == "initial" & \c~dates~hasIndex(name) then iterate
      if kind == "initial" then if f~value == "today" | f~value == "empty" then do
        c~usesDays = .true
        iterate
      end
      what = "a text"
      if c~dates~hasIndex(name) then what = "a day"
      why = "the" name "is" what", and no number. The line is left out of the code."
      if kind == "rule" & what == "a day" then why = why "For two days say 'The X must not be before the Y.'"
      if kind == "initial" then why = "the" name "is a day: it can start as today or as empty. It is typed when the thing is added."
      self~point(c, "Line" f~line":" why)
      f~status = "dropped"
    end
  end
  do t over model~firm("type")
    types[t~name] = t~type
    if t~range \== "" then types[t~name] = t~range
    else if t~type == "number" then do
      types[t~name] = "double"
      if t~low == "" then self~point(c, "What is the value range of '"t~name"'? None was said; a signed double is used.")
    end
    /* limits: one fact; it is storage, validation, input and display */
    if t~low \== "" then do
      v = .directory~new
      v~name = t~name
      v~low = t~low
      v~high = t~high
      v~places = t~places
      v~whole = (t~type == "whole")
      if v~whole then v~places = 0
      v~width = max(v~low~format(, v~places)~length, v~high~format(, v~places)~length)
      v~text = "the" t~name "must be from" v~low "to" v~high
      v~line = t~line
      v~said = t~text
      v~cases = .array~new
      v~cases~append(self~valueCase("read", v~high, v~high))
      v~cases~append(self~valueCase("refuse", v~high + 1, ""))
      v~cases~append(self~valueCase("refuse", "abc", ""))
      v~cases~append(self~valueCase("refuse", "1." || "1"~copies(v~places + 1), ""))
      v~cases~append(self~valueCase("show", v~high, v~high~format(, v~places)~right(v~width)))
      v~cases~append(self~valueCase("show", v~low, v~low~format(, v~places)~right(v~width)))
      /* dev53: two classes with the same year have one way to read a year; ooRexx
         does not load a file that has the routine twice */
      twice = .nil
      do w over c~values
        if w~name == v~name then twice = w
      end
      if twice \== .nil then c~values~removeItem(twice)
      c~values~append(v)
      ranges[t~name] = v
      c~placed~append("line" t~line "('"t~text"') gives: the stored kind, a read routine for typed text, a show routine" v~width "wide, and the checks listed below.")
    end
  end
  firstPackage = ""
  do p over model~firm("package")
    if firstPackage == "" then firstPackage = p~name
  end
  summed = .directory~new
  do a over model~firm("action")
    do e over a~effects
      summed[e~field] = .true
      summed[e~arg] = .true
    end
  end
  do r over model~firm("rule")
    summed[r~field] = .true
    summed[r~bound] = .true
  end

  built = .directory~new
  c~things = .array~new
  do cf over model~firm("class")
    cls = .directory~new
    cls~name = cf~name
    cls~base = ""
    cls~parent = .nil
    if cf~base \== .nil then do
      cls~base = cf~base
      cls~parent = built[cf~base]
    end
    built[cf~name] = cls
    cls~package = ""
    if cls~parent \== .nil then cls~package = cls~parent~package
    do p over model~firm("package")
      if p~cls == cf~name then cls~package = p~name
    end
    if cls~package == "" then do
      if firstPackage == "" then self~point(c, "Which package is the class '"cf~name"' part of? None was said; it is put at the top level.")
      else do
        cls~package = firstPackage
        self~point(c, "Which package is the class '"cf~name"' part of? None was said; it is put in '"firstPackage"'.")
      end
    end

    cls~fields = .array~new
    do ff over model~firm("field")
      if ff~cls \== cf~name then iterate
      fld = .directory~new
      fld~name = ff~name
      fld~type = self~typeOf(ff~name, types, summed, c~open)
      fld~initial = .nil
      do b over model~firm("back")
        if b~cls == cf~name & b~other == ff~name then do
          fld~type = "any"
          do known over c~classes
            if known~name == b~other then fld~ofCls = known
          end
          c~placed~append("line" b~line "('" || b~text || "'): a" cf~name "holds one" b~other", given when it is made.")
        end
      end
      do i over model~firm("initial")
        if i~cls == cf~name then do
          if i~field == ff~name then fld~initial = i~value
        end
      end
      /* dev58: a day that nobody types */
      if fld~initial == "today" | fld~initial == "empty" then do
        fld~isDate = c~dates~hasIndex(fld~name)
        fld~minLen = lengths[fld~name]~min
        fld~maxLen = lengths[fld~name]~max
        fld~mayEmpty = (fld~minLen = 0)
      end
      cls~fields~append(fld)
      if ff~remember then c~remembered~append("line" ff~line "('"ff~text"'): field '"ff~name"' of class '"cf~name"'.")
    end

    /* a limited value given when the thing is made is checked there */
    cls~givenChecks = .array~new
    do fld over cls~fields
      if fld~initial == .nil then do
        if ranges~hasIndex(fld~name) then do
          v = ranges[fld~name]
          chk = .directory~new
          chk~kind = "argrange"
          chk~arg = fld~name
          chk~low = v~low
          chk~high = v~high
          chk~text = v~text
          chk~line = v~line
          cls~givenChecks~append(chk)
          cls~givenChecks~append(self~placesCheck(fld~name, v))
          c~placed~append("line" v~line "('"v~said"') is checked when a '"cf~name"' is made.")
        end
        if lengths~hasIndex(fld~name) then do
          tl = lengths[fld~name]
          fld~minLen = tl~min
          fld~maxLen = tl~max
          fld~isDate = c~dates~hasIndex(fld~name)
          fld~mayEmpty = (fld~isDate & tl~min = 0)
          chk = .directory~new
          chk~kind = "textlen"
          chk~day = fld~isDate
          chk~mayEmpty = fld~mayEmpty
          chk~arg = fld~name
          chk~low = tl~min
          chk~high = tl~max
          chk~text = tl~text
          chk~line = tl~line
          cls~givenChecks~append(chk)
          c~placed~append("line" tl~line "('"tl~said"') is checked when a '"cf~name"' is made.")
        end
      end
    end
    do f over model~firm("dayorder")
      if f~cls \== cf~name then iterate
      both = 0
      empty = .array~new
      untyped = .false
      do g over cls~fields
        if (g~name == f~field | g~name == f~other) & g~isDate == .true then do
          both = both + 1
          if g~mayEmpty == .true then empty~append(g~name)
          if g~initial \== .nil then untyped = .true
        end
      end
      if both \= 2 then do
        self~point(c, "Line" f~line": a" f~cls "needs two dates for this, '"f~field"' and '"f~other"': 'The X is a date.' The rule is left out of the code.")
        iterate
      end
      chk = .directory~new
      chk~kind = "dayorder"
      chk~arg = f~field
      chk~other = f~other
      chk~side = f~side
      chk~text = f~plain
      chk~line = f~line
      chk~mayBlank = empty
      if cls~dayOrders == .nil then cls~dayOrders = .array~new
      cls~dayOrders~append(chk)
      if untyped then cls~dayOrderUntyped = .true
      else cls~givenChecks~append(chk)
      c~placed~append("line" f~line "('"f~text"') is checked when a" f~cls "is made or changed.")
    end
    /* dev58: for the tests: a typed day that must not be before one of the clock */
    if cls~dayOrders \== .nil then do cls~dayOrders~items
      do chk over cls~dayOrders
        low = chk~other
        high = chk~arg
        if chk~side == "after" then do; low = chk~arg; high = chk~other; end
        early = .nil
        do g over cls~fields
          if g~name == low then early = g
        end
        do g over cls~fields
          if g~name == high & g~initial == .nil & early \== .nil then if early~initial \== .nil | early~late == .true then g~late = .true
        end
      end
    end

    cls~actions = .array~new
    do af over model~firm("action")
      if af~cls \== cf~name then iterate
      act = .directory~new
      act~name = af~name
      act~phrase = af~phrase
      act~line = af~line
      act~composite = af~composite
      act~effects = .array~new
      act~days = .array~new
      if af~days \== .nil then act~days = af~days
      do e over af~effects
        act~effects~append(e)
      end
      act~args = .array~new
      do argName over af~args
        arg1 = .directory~new
        arg1~name = argName
        arg1~type = self~typeOf(argName, types, summed, c~open)
        act~args~append(arg1)
      end
      act~steps = .array~new
      do st over af~steps
        step = .directory~new
        step~who = st~who
        do other over model~firm("action")
          if other~line == st~action then step~name = other~name
        end
        act~steps~append(step)
      end
      if af~composite then do
        if act~steps~items == 0 then self~point(c, "What does '"af~phrase"' do? No steps were said.")
      end
      else if af~effects~items == 0 & act~days~items == 0 then self~point(c, "What does '"af~phrase"' change? No effect was said.")

      act~checks = .array~new
      self~fees(model, act, ranges, c)
      cls~actions~append(act)
    end

    /* what was said about the screen */
    cls~layout = .array~new
    do lf over model~firm("layout")
      if lf~cls == cf~name then cls~layout~append(lf)
    end

    /* the values worked out from other values */
    cls~computed = .array~new
    do cf2 over model~firm("computed")
      if cf2~cls \== cf~name then iterate
      comp = .directory~new
      comp~name = cf2~name
      comp~parts = cf2~parts
      comp~line = cf2~line
      comp~text = cf2~plain
      comp~places = 2
      if ranges~hasIndex(cf2~name) then comp~places = ranges[cf2~name]~places
      comp~round = "half up"
      scaled = .false
      do part over cf2~parts
        if part~op == "times" | part~op == "divided by" | part~percent \== "" then scaled = .true
      end
      if scaled then do
        if self~choice("rounding value" cf2~name "of" cf~name) == 2 then comp~round = "down"
        self~point(c, "How is '"cf2~name"' of '"cf~name"' rounded to" comp~places "decimal places? Nobody said.", "rounding value" cf2~name "of" cf~name, .array~of("a half goes up", "always down"))
      end
      cls~computed~append(comp)
      c~placed~append("line" cf2~line "('" || cf2~text || "'): '"cf2~name"' of '"cf~name"' is worked out each time it is read; it is not stored.")
    end
    cls~allComputed = .array~new
    if cls~parent \== .nil then do comp over cls~parent~allComputed
      cls~allComputed~append(comp)
    end
    do comp over cls~computed
      cls~allComputed~append(comp)
    end

    /* all the fields, the ones of the thing it was made from first */
    cls~allFields = .array~new
    if cls~parent \== .nil then do f over cls~parent~allFields
      cls~allFields~append(f)
    end
    do f over cls~fields
      cls~allFields~append(f)
    end

    /* a kind: the actions that do more in it, or are held by a rule of its own */
    if cls~parent \== .nil then self~kind(model, cls, ranges, types, summed, c)

    /* dev18: what changes by itself in a thing of this class */
    cls~autos = .array~new
    if cls~parent \== .nil then do a over cls~parent~autos
      cls~autos~append(a)
    end
    do af over model~firm("auto")
      if af~cls \== "" & af~cls \== cls~name then iterate
      hasField = .false
      hasTarget = .false
      do f over cls~fields
        if f~name == af~field & f~type \== "text" then hasField = .true
        if f~name == af~target & f~type \== "text" then hasTarget = .true
      end
      if cls~parent \== .nil then do f over cls~parent~allFields
        if f~name == af~field & f~type \== "text" then hasField = .true
        if f~name == af~target & f~type \== "text" then hasTarget = .true
      end
      if \(hasField & hasTarget) then iterate
      af~placedIn = .true
      if ranges~hasIndex(af~target) then do
        lim = ranges[af~target]
        if af~tvalue < lim~low | af~tvalue > lim~high then do
          self~point(c, "Line" af~line":" af~tvalue "is outside the limits of the" af~target "(from" lim~low "to" lim~high"). The change is left out of the code.")
          iterate
        end
      end
      a = .directory~new
      a~field = af~field
      a~op = af~op
      a~value = af~value
      a~how = af~how
      a~target = af~target
      a~tvalue = af~tvalue
      a~tword = af~tword
      a~text = af~plain
      a~line = af~line
      cls~autos~append(a)
      c~placed~append("line" af~line "('" || af~text || "') happens by itself in a" cls~name": when it is made, and after each action.")
    end

    /* a rule is stated once; it is checked in every action that could break it */
    do act over cls~actions
      self~recheck(model, cls, act, ranges, c)
      act~autos = cls~autos
    end

    /* a rule that no action can break yet is still held, and said */
    do r over model~firm("rule")
      if r~cls \== cf~name then iterate
      held = .false
      do line over c~placed
        if line~abbrev("line" r~line" ") then held = .true
      end
      if r~remember then do
        if held then c~remembered~append("line" r~line "('"r~text"'): a rule of class '"cf~name"', checked where the list below says.")
        else c~remembered~append("line" r~line "('"r~text"'): held, but no action can break it yet.")
      end
    end
    c~classes~append(cls)
  end

  do t over model~firm("thing")
    if built~hasIndex(t~cls) then do
      th = .directory~new
      th~name = t~name
      th~cls = built[t~cls]
      c~things~append(th)
    end
  end
  do cls over c~classes
    do act over cls~actions
      do e over act~effects
        if e~thing \== .nil then do
          if e~thing \== "" then do
            known = .false
            do th over c~things
              if th~name == e~thing then known = .true
            end
            if \known then self~point(c, "What is '"e~thing"'? Say '"e~thing "is a NAME.' It is used in '"act~name"' of '"cls~name"'.")
          end
        end
      end
    end
  end

  /* the lists: what is kept, what can be done to it, its order, its storage */
  c~lists = .array~new
  do lf over model~firm("list")
    cls = self~classNamed(c, lf~cls)
    if cls == .nil then iterate
    lst = .directory~new
    lst~cls = cls
    lst~plural = lf~plural
    lst~line = lf~line
    lst~ops = .array~new
    do of over model~firm("listop")
      if of~cls == lf~cls & \lst~ops~hasItem(of~op) then lst~ops~append(of~op)
    end
    if lst~ops~items == 0 then do
      lst~ops~append("add")
      self~point(c, "What can be done to the list of" lf~plural"? Nothing was said; a" lf~cls "can be added, and no more.")
    end
    /* dev57: what cannot come into a list cannot be changed or closed in it */
    else if \lst~ops~hasItem("add") then do
      lst~ops~insert("add", .nil)
      self~point(c, "How does a" lf~cls "come into the list of" lf~plural"? Nobody said. It was taken that one can be added: 'I can add a" lf~cls "to the list.'")
    end
    lst~order = ""
    lst~orderField = ""
    do of over model~firm("listorder")
      if of~cls == lf~cls then do
        lst~order = of~order
        lst~orderField = of~field
      end
    end
    if lst~order == "" then do
      key = "list order" lf~cls
      self~point(c, "In what order is the list of" lf~plural "shown? Nobody said.", key, .array~of("the oldest" lf~cls "first", "the newest" lf~cls "first"))
      lst~order = "oldest"
      if self~choice(key) == 2 then lst~order = "newest"
    end
    lst~kept = .false
    said = .false
    do of over model~firm("listkept")
      if of~cls == lf~cls then said = .true
    end
    if said then lst~kept = .true
    /* dev68: a view joins lists, so they are in one database */
    else if model~firm("view")~items > 0 then do
      lst~kept = .true
      c~placed~append("The list of" lf~plural "is kept, though nobody said so: a view looks at the lists in one database.")
    end
    else do
      key = "list kept" lf~cls
      self~point(c, "Is the list of" lf~plural "kept when the program stops? Nobody said.", key, .array~of("no: it lasts while the program runs", "yes: it is kept"))
      if self~choice(key) == 2 then lst~kept = .true
    end
    lst~shown = .false
    do of over model~firm("listshown")
      if of~cls == lf~cls then lst~shown = .true
    end
    lst~owner = .nil
    lst~owners = .array~new
    lst~newRules = .array~new
    lst~clashes = .array~new
    lst~awayMarks = .array~new
    lst~whenRules = .array~new
    lst~asked = .false
    lst~ownerSets = .array~new
    lst~totals = .array~new
    lst~addActs = .array~new
    lst~closeActs = .array~new
    lst~eachActs = .array~new
    lst~closable = lst~ops~hasItem("close")
    lst~hideClosed = .false
    lst~openCounts = .array~new
    lst~ownerTotals = .array~new
    lst~tellsAdd = .array~new
    lst~tellsDue = .array~new
    lst~shows = .array~new
    lst~only = .nil
    do of over model~firm("listhideclosed")
      if of~cls \== lf~cls then iterate
      if lst~closable then lst~hideClosed = .true
      else self~point(c, "Line" of~line": can a" lf~cls "be closed? Say 'I can close a" lf~cls "in the list.' first. The line is left out of the code.")
    end
    lst~fresh = .array~new
    lst~due = .nil
    lst~dueMark = .false
    lst~dueShown = .false
    lst~owned = .array~new
    lst~counts = .array~new
    lst~finds = .array~new
    do of over model~firm("listfind")
      if of~cls == lf~cls then lst~finds~append(of~field)
    end
    /* every "is marked when": a thing is marked when one of them holds.
       (Before dev16 the last one said took the place of the others.) */
    lst~mark = .nil
    lst~marks = .array~new
    do of over model~firm("listmark")
      if of~cls == lf~cls then do
        lst~marks~append(of)
        if lst~mark == .nil then lst~mark = of
      end
    end
    lst~says = .directory~new
    do of over model~firm("listsay")
      if of~cls == lf~cls then lst~says[of~op] = of~words
    end
    lst~stamp = .false
    do of over model~firm("liststamp")
      if of~cls == lf~cls then do
        lst~stamp = .true
        c~placed~append("line" of~line "('"of~text"') gives: a value 'added' that the list sets from the clock when a" lf~cls "is added; nobody gives it and a change leaves it.")
      end
    end
    /* the actions that can be done to a thing of the list: those of its class
       on one thing with one value or none */
    lst~actions = .array~new
    k = cls
    do while k \== .nil
      do act over k~actions
        if act~composite | act~override == .true then iterate
        if act~args~items > 1 then iterate
        lst~actions~append(act)
      end
      k = k~parent
    end
    /* what a stored thing holds: every field that is a number or a text */
    lst~columns = .array~new
    lst~given = .array~new
    lst~copies = .array~new
    lst~copied = .array~new
    lst~notDue = .array~new
    do nd over model~firm("listnotdue")
      if nd~cls == lf~cls then lst~notDue~append(nd)
    end
    lst~ok = .true
    /* dev57: an honest writer can forget what a thing has (found by the free-coder chat) */
    if cls~allFields~items == 0 then do
      lst~ok = .false
      self~point(c, "What does a" lf~cls "have? Nobody said. Say 'A" lf~cls "has a NAME and a ...' and what each of them is; one value is enough. The list of" lf~plural "is left out of the code.")
    end
    do f over cls~allFields
      if f~ofCls \== .nil | f~type == "any" | f~type == "date" then do
        lst~ok = .false
        self~point(c, "The list of" lf~plural "cannot hold '"f~name"' yet: a stored value is a number or a text. The list is left out of the code.")
        iterate
      end
      if f~type == "text" & f~maxLen == .nil then do
        key = "text width" f~name
        self~point(c, "How long can the text '"f~name"' be? Nobody said, and a stored text needs a width.", key, .array~of("from 0 to 50 letters"), .true)
        f~minLen = 0
        f~maxLen = 50
      end
      lst~columns~append(f)
      /* dev45: a copied value is not typed */
      from = .nil
      do cf3 over model~firm("copied")
        if cf3~cls == lf~cls & cf3~field == f~name then from = cf3
      end
      if from \== .nil then lst~copies~append(.array~of(f, from))
      else if f~initial == .nil then lst~given~append(f)
    end
    /* dev43: nothing is typed, so there is nothing to change by hand */
    if lst~given~items == 0 & lst~ops~hasItem("change") then do
      lst~ops~removeItem("change")
      self~point(c, "I can change a" lf~cls": everything a" lf~cls "holds has a start, so nothing of it is typed. It is changed by its actions only, and the page has no form to change it.")
    end
    /* dev43: a value with a start that no action changes stays as it started */
    do f over lst~columns
      if f~initial == .nil then iterate
      if self~everChanges(cls, f~name) | f~initial == "today" then iterate
      byApi = .false
      do q over model~firm("apikeep")
        if q~field == f~name then byApi = .true
      end
      if byApi then iterate
      /* dev54: a number from 1 to 1 is meant to stay */
      if ranges~hasIndex(f~name) then if ranges[f~name]~low = ranges[f~name]~high then iterate
      self~point(c, "Nothing changes the" f~name "of a" lf~cls": it starts with a value and stays so. Take its start away, and it is typed when a" lf~cls "is added; or give it an action.")
    end
    /* rows for the tests: three that are accepted, one that changes a row, and
       one that a rule refuses */
    lst~rows = .array~new
    do n = 1 to 4
      row = .array~new
      do f over lst~given
        row~append(self~sample(f, n, ranges))
      end
      lst~rows~append(row)
    end
    lst~bad = .nil
    lst~badText = ""
    idx = 0
    do f over lst~given
      idx = idx + 1
      if lst~bad \== .nil then iterate
      wrong = ""
      why = ""
      if f~type == "text" then do
        if f~maxLen \== .nil then do
          wrong = "x"~copies(f~maxLen + 1)
          why = "the" f~name "must be from" f~minLen "to" f~maxLen "letters"
          if f~isDate == .true then do
            wrong = "2027-02-30"
            why = "the" f~name "must be a day, such as 2027-01-31"
          end
        end
      end
      else if ranges~hasIndex(f~name) then do
        wrong = ranges[f~name]~high + 1
        why = ranges[f~name]~text
      end
      if why \== "" then do
        row = lst~rows[1]~copy
        row[idx] = wrong
        lst~bad = row
        lst~badText = why
      end
    end
    /* dev57: what a day may be and what not, for the tests: row, held or refused, words */
    lst~dayTries = .array~new
    idx = 0
    do f over lst~given
      idx = idx + 1
      if f~isDate \== .true then iterate
      do try over .array~of(.array~of("2027-02-29", .false, "a day that is not there"), .array~of("2027-2-1", .false, "a day written another way"), .array~of("0001-01-01", .false, "a year before 1000"), .array~of("2028-02-29", .true, "the last day of February in a leap year"))
        row = .array~new
        k = 0
        do g over lst~given
          k = k + 1
          if g~isDate == .true & try[2] then row~append(try[1])
          else if k = idx then row~append(try[1])
          else row~append(lst~rows[1][k])
        end
        lst~dayTries~append(.array~of(row, try[2], "the" f~name || ":" try[3]))
      end
      row = lst~rows[1]~copy
      row[idx] = ""
      if f~mayEmpty == .true then lst~dayTries~append(.array~of(row, .true, "the" f~name "may be empty"))
      else lst~dayTries~append(.array~of(row, .false, "the" f~name "may not be empty"))
    end
    do cls3 over c~classes
      if cls3~name \== lf~cls | cls3~givenChecks == .nil then iterate
      do chk over cls3~givenChecks
        if chk~kind \== "dayorder" then iterate
        typed = 0
        do g over lst~given
          if g~name == chk~arg | g~name == chk~other then typed = typed + 1
        end
        if typed < 2 then iterate
        low = "2027-06-01"
        high = "2027-06-02"
        if chk~side == "after" then parse value high low with low high
        do try over .array~of(.array~of(low, high, .false, chk~text), .array~of(high, low, .true, "the other way round it is taken"), .array~of(low, low, .true, "on the same day it is taken"))
          row = .array~new
          k = 0
          do g over lst~given
            k = k + 1
            if g~name == chk~arg then row~append(try[1])
            else if g~name == chk~other then row~append(try[2])
            else row~append(lst~rows[1][k])
          end
          /* a third day can forbid what these two would allow */
          good = .true
          if try[3] then do chk2 over cls3~givenChecks
            if chk2~kind \== "dayorder" then iterate
            k = 0
            do g over lst~given
              k = k + 1
              if g~name == chk2~arg then one = row[k]
              if g~name == chk2~other then two = row[k]
            end
            if chk2~side == "after" then parse value one two with two one
            if one << two then good = .false
          end
          if good then lst~dayTries~append(.array~of(row, try[3], try[4]))
        end
      end
    end
    words = ""
    do op over lst~ops
      words = words op
    end
    store = "it lasts while the program runs"
    if lst~kept then store = "it is kept: a database table, a file or records, by the language"
    orderWords = "the" lst~order "first"
    if lst~order == "field" then orderWords = "in the order of the" lst~orderField
    c~placed~append("line" lf~line "('"lf~text"') gives: a list of" lf~plural "("words~strip")," orderWords";" store".")
    if lst~ok then c~lists~append(lst)
  end

  choicesOf = .directory~new
  do ch over model~firm("choices")
    choicesOf[ch~name] = ch~options
  end
  c~choicesEarly = choicesOf
  /* a thing of one list that belongs to a thing of another */
  do bf over model~firm("belongs")
    child = .nil
    owner = .nil
    do lst over c~lists
      if lst~cls~name == bf~cls then child = lst
      if lst~cls~name == bf~owner then owner = lst
    end
    if child \== .nil & owner == .nil then self~point(c, "Line" bf~line": a" bf~cls "belongs to a" bf~owner", and there is no list of it in the code. That is left out.")
    if child == .nil | owner == .nil then iterate
    /* dev18: a thing can belong to more than one other thing (a loan to a
       tool and to a member).  The first one said is "the owner"; each one
       is a number of its own in the thing.  Up to dev17 the second was a
       point and was left out of the code. */
    if child == owner then do
      self~point(c, "Line" bf~line": a" bf~cls "cannot belong to a" bf~cls". It is left out of the code.")
      iterate
    end
    if child~owners~hasItem(owner) then iterate
    /* a ring (A belongs to B, B belongs to A) cannot be made: neither could be added first */
    if owner~owners~hasItem(child) then do
      self~point(c, "Line" bf~line": a" bf~owner "already belongs to a" bf~cls", so a" bf~cls "cannot belong to a" bf~owner". It is left out of the code.")
      iterate
    end
    child~owners~append(owner)
    if child~owner == .nil then child~owner = owner
    owner~owned~append(child)
    c~placed~append("line" bf~line "('" || bf~text || "') gives: a" bf~cls "is added with the number of its" bf~owner", which must be in its list; a" bf~owner "that still has" child~plural "cannot be removed.")
    if bf~merged == .true then c~placed~append("line" bf~line": a" bf~cls "was also said to hold a" bf~owner". The held" bf~owner "and the owner are one thing; it is kept once, as the owner.")
  end
  /* dev45: where a copied value comes from */
  do lst over c~lists
    do pair over lst~copies
      from = pair[2]
      one = .directory~new
      one~field = pair[1]
      one~slot = 0
      k = 0
      do own over lst~owners
        k = k + 1
        if own~cls~name == from~owner then do f over own~columns
          if f~name == from~from & (f~type == "text") == (pair[1]~type == "text") then do
            one~slot = k
            one~from = f
            one~owner = own
          end
        end
      end
      if one~slot == 0 then do
        self~point(c, "Line" from~line": a" lst~cls~name "belongs to no" from~owner "that has a" from~from", so the" pair[1]~name "cannot be copied. The list is left out of the code.")
        lst~ok = .false
        iterate
      end
      lst~copied~append(one)
      c~placed~append("line" from~line "('" || from~text || "') gives: when a" lst~cls~name "is added, its" pair[1]~name "is the" from~from "of its" from~owner "at that moment; nobody types it, and it stays when the" from~owner "changes.")
    end
    do nd over lst~notDue
      c~placed~append("line" nd~line "('" || nd~text || "') gives: no mark and no message for it.")
    end
  end
  /* dev18: what the other thing must be like before a new thing is added */
  do nf over model~firm("newrule")
    child = .nil
    do lst over c~lists
      if lst~cls~name == nf~cls then child = lst
    end
    if child == .nil then iterate
    k = 0
    at = 0
    do own over child~owners
      k = k + 1
      if own~cls~name == nf~owner then at = k
    end
    if at == 0 then do
      self~point(c, "Line" nf~line": a" nf~cls "does not belong to a" nf~owner". Say 'A" nf~cls "belongs to a" nf~owner".' first. The rule is left out of the code.")
      iterate
    end
    held = .nil
    do f over child~owners[at]~columns
      if f~name == nf~field & f~type \== "text" then held = f
    end
    if held == .nil then do
      self~point(c, "Line" nf~line": a" nf~owner "of the list has no number or choice called '"nf~field"'. The rule is left out of the code.")
      iterate
    end
    r = .directory~new
    r~slot = at
    r~owner = child~owners[at]
    r~field = nf~field
    r~op = nf~op
    r~value = nf~value
    r~text = nf~plain
    r~line = nf~line
    if nf~field2 \== .nil then if \self~partner(c, child, r, nf) then iterate
    child~newRules~append(r)
    c~placed~append("line" nf~line "('" || nf~text || "') is checked when a" nf~cls "is added, on the" nf~owner "it is added to, before anything is kept.")
  end
  /* dev55: what was right when it was added can be made wrong from the other
     side: the cohort grows past its lab.  Asked by Meta AI, 1 Jan 2027. */
  self~whenRules(c, model)
  do lst over c~lists
    lst~compares = .array~new
    lst~stillFits = .false
    names = .array~new
    do r over lst~whenRules
      do side over self~whenSides(r)
        if side[1] == 0 then iterate
        own = lst~owners[side[1]]
        if \own~ops~hasItem("change") | names~hasItem(own~cls~name) then iterate
        do g over own~given
          if g~name == side[2] & \names~hasItem(own~cls~name) then names~append(own~cls~name)
        end
      end
    end
    do r over lst~newRules
      if r~partner == .nil then iterate
      lst~compares~append(r)
      do own over .array~of(r~owner)
        if own \== .nil then if own~ops~hasItem("change") & \names~hasItem(own~cls~name) then names~append(own~cls~name)
      end
      if r~partner > 0 then do
        own = lst~owners[r~partner]
        if own~ops~hasItem("change") & \names~hasItem(own~cls~name) then names~append(own~cls~name)
      end
    end
    if names~items == 0 then iterate
    key = "kept fitting" lst~cls~name
    self~point(c, "A change of a" names~toString("L", " or a ") "can break what was asked of a" lst~cls~name "that is there already. What then? Nobody said.", key, .array~of("the change is refused, and the" lst~cls~name "is named", "the change is done, and nothing is said"))
    if self~choice(key) \== 2 then lst~stillFits = .true
  end
  self~awayMarks(c, model)
  self~clashes(c, model)
  self~freeSlots(c, model)
  /* dev53: a basket (an order that contains products) goes on from word to word:
     ordered, paid, posted.  When nobody said until when something can be put in
     it, that is asked, and the safe answer is taken: while it is new.  Up to
     dev52 a customer could add a candle to a parcel that was in the post; no
     essay had said it and nobody was asked. */
  do child over c~lists
    do at = 1 to child~owners~items
      own = child~owners[at]
      basket = .false
      do other over child~owners
        if other \== own & child~cls~name == own~cls~name other~cls~name then basket = .true
      end
      if \basket | \child~ops~hasItem("add") then iterate
      ruled = .false
      do r over child~newRules
        if r~slot == at then ruled = .true
      end
      if ruled then iterate
      held = .nil
      do f over own~columns
        if f~initial == .nil | \c~choicesEarly~hasIndex(f~name) then iterate
        do act over own~actions
          do e over act~effects
            if e~dir == "set" & e~field == f~name & e~value \= f~initial & held == .nil then held = f
          end
        end
      end
      if held == .nil then iterate
      word = c~choicesEarly[held~name][held~initial]
      key = "until when a" child~cls~name "is added"
      self~point(c, "Until when can a" child~cls~name "be added to a" own~cls~name"? Nobody said.", key, .array~of("only while the" held~name "is" word, "always"))
      if self~choice(key) == 2 then iterate
      r = .directory~new
      r~slot = at
      r~owner = own
      r~field = held~name
      r~op = "is"
      r~value = held~initial
      r~text = "in a new" child~cls~name "the" held~name "of the" own~cls~name "must be" word
      r~line = child~line
      child~newRules~append(r)
      c~placed~append("line" child~line "gives:" r~text". Nobody said it.")
    end
  end
  /* for the tests: a value of each read field that every rule accepts, and
     for each rule a value that it refuses */
  do lst over c~lists
    do k = 1 to lst~owners~items
      lst~ownerSets[k] = .directory~new
    end
    seen = .array~new
    do r over lst~newRules
      if r~partner \== .nil then iterate
      r~breaks = .nil
      tries = self~valuesOf(c, ranges, r~field)
      /* dev66: the value next to the edge, when there is one */
      if \c~choicesEarly~hasIndex(r~field) & ranges~hasIndex(r~field) then do v over .array~of(r~value - 1, r~value + 1)
        if v < ranges[r~field]~low | v > ranges[r~field]~high | r~breaks \== .nil then iterate
        if \self~accepts(r, v) then r~breaks = v
      end
      do v over tries
        if \self~accepts(r, v) & r~breaks == .nil then r~breaks = v
      end
      key = r~slot r~field
      if seen~hasItem(key) then iterate
      seen~append(key)
      good = .nil
      do v over tries
        fits = .true
        do other over lst~newRules
          if other~slot == r~slot & other~field == r~field & other~partner == .nil then do
            if \self~accepts(other, v) then fits = .false
          end
        end
        if fits & good == .nil then good = v
      end
      if good == .nil then do
        self~point(c, "Line" r~line": no" r~field "of a" r~owner~cls~name "fits every rule of a new" lst~cls~name", so no" lst~cls~name "can ever be added.")
        lst~ok = .false
      end
      else lst~ownerSets[r~slot][r~field] = good
    end
    do r over lst~newRules
      if r~partner \== .nil then self~pair(c, lst, ranges, r)
    end
    if lst~whenRules~items > 0 then self~whenValues(c, lst, ranges)
  end
  /* dev19: an add that acts on the thing it belongs to */
  twice = .array~new
  do wf over model~firm("addact")
    /* dev68: the same sentence twice is one sentence; before, the stock went back twice */
    if twice~hasItem(wf~plain) then do
      self~point(c, "Line" wf~line": '"wf~text"' was said before. It is done once.")
      iterate
    end
    twice~append(wf~plain)
    child = .nil
    do lst over c~lists
      if lst~cls~name == wf~cls then child = lst
    end
    if child == .nil then iterate
    if wf~on == "close" & \child~closable then do
      self~point(c, "Line" wf~line": can a" wf~cls "be closed? Say 'I can close a" wf~cls "in the list.' first. The line is left out of the code.")
      iterate
    end
    slot = 0
    k = 0
    do own over child~owners
      k = k + 1
      if own~cls~name == wf~owner then slot = k
    end
    if slot == 0 then do
      self~point(c, "Line" wf~line": a" wf~cls "does not belong to a" wf~owner". Say 'A" wf~cls "belongs to a" wf~owner".' first. The line is left out of the code.")
      iterate
    end
    owner = child~owners[slot]
    act = .nil
    do a over owner~actions
      if a~name == wf~short~translate("_", " ") | a~phrase == wf~short then act = a
    end
    if act == .nil then do
      self~point(c, "Line" wf~line": a" wf~owner "has no action called '"wf~short"' that the list can do. The line is left out of the code.")
      iterate
    end
    w = .directory~new
    w~slot = slot
    w~owner = owner
    w~act = act
    w~kind = "none"
    w~value = ""
    w~field = .nil
    w~text = wf~plain
    w~line = wf~line
    if act~args~items == 0 then do
      if wf~withKind \== "" then do
        self~point(c, "Line" wf~line": '"act~name"' is given nothing, so 'with" wf~with"' is left out.")
      end
    end
    else do
      an = act~args[1]
      if \an~isA(.String) then an = an~name
      select
        when wf~withKind == "number" then do
          w~kind = "number"
          w~value = wf~with
        end
        when wf~withKind == "field" then do
          do g over child~given
            if g~name == wf~with & g~type \== "text" then w~field = g
          end
          if w~field == .nil then do
            self~point(c, "Line" wf~line": a" wf~cls "is not given a number called '"wf~with"'. The line is left out of the code.")
            iterate
          end
          w~kind = "field"
        end
        otherwise do
          one = .nil
          if ranges~hasIndex(an) then do
            if ranges[an]~low = ranges[an]~high then one = ranges[an]~low
          end
          if one == .nil then do
            self~point(c, "Line" wf~line": '"act~name"' is given a" an". Say it: '... the" wf~owner "with NUMBER' or '... with the X'. The line is left out of the code.")
            iterate
          end
          w~kind = "number"
          w~value = one
        end
      end
    end
    if wf~on == "close" then do
      child~closeActs~append(w)
      c~placed~append("line" wf~line "('" || wf~text || "') gives: to close a" wf~cls "does '"act~name"' on its" wf~owner "first, with the rules of that action; when it is refused, the" wf~cls "stays open.")
    end
    else do
      child~addActs~append(w)
      c~placed~append("line" wf~line "('" || wf~text || "') gives: to add a" wf~cls "does '"act~name"' on its" wf~owner "first, with the rules of that action; when it is refused, no" wf~cls "is added.")
    end
    if \child~fresh~hasItem(slot) then child~fresh~append(slot)
  end
  /* the test adds to a new thing of the other list each time, as it stands
     when it is made (with the values the rules of a new thing ask for).  If
     the action refuses that, no derived test could add anything: a point. */
  do lst over c~lists
    do w over lst~addActs
      self~enoughFor(lst, w, ranges, c)
      do n = 1 to 4
        state = self~startOf(w~owner~cls, ranges, .directory~new)
        g = 0
        do f over w~owner~given
          g = g + 1
          if f~type \== "text" then state[f~name] = w~owner~rows[1][g]
        end
        do name over lst~ownerSets[w~slot]~allIndexes
          state[name] = lst~ownerSets[w~slot][name]
        end
        value = w~value
        if w~kind == "field" then do
          g = 0
          do f over lst~given
            g = g + 1
            if f == w~field then value = lst~rows[n][g]
          end
        end
        if w~kind == "none" then value = 1
        if self~happens(w~act, state, value) & lst~ok then do
          self~point(c, "Line" w~line": '"w~act~name"' refuses a new" w~owner~cls~name "(with" value"), so the derived tests could add no" lst~cls~name". Look at the rules of '"w~act~name"' and of a new" lst~cls~name". The list is left out of the code.")
          lst~ok = .false
        end
        /* for the test: what the other thing holds after the first add, and
           whether a second add to the same one is refused */
        if n == 1 then do
          w~expect = .directory~new
          do e over w~act~effects
            if e~thing \== .nil & e~thing \== "" then iterate
            if state~hasIndex(e~field) then w~expect[e~field] = state[e~field]
          end
          w~twice = self~happens(w~act, state, value)
        end
      end
    end
  end
  /* dev23: what the other thing holds after a thing was added and then
     closed, and whether it can be added to again */
  do lst over c~lists
    do w over lst~closeActs
      state = self~startOf(w~owner~cls, ranges, .directory~new)
      g = 0
      do f over w~owner~given
        g = g + 1
        if f~type \== "text" then state[f~name] = w~owner~rows[1][g]
      end
      do name over lst~ownerSets[w~slot]~allIndexes
        state[name] = lst~ownerSets[w~slot][name]
      end
      do a over lst~addActs
        if a~slot == w~slot then self~happens(a~act, state, self~actValue(lst, a))
      end
      if self~happens(w~act, state, self~actValue(lst, w)) & lst~ok then do
        self~point(c, "Line" w~line": '"w~act~name"' is refused when a" lst~cls~name "that was just added is closed, so the derived tests could close none. Look at the rules of '"w~act~name"'. The list is left out of the code.")
        lst~ok = .false
      end
      w~expect = .directory~new
      do e over w~act~effects
        if e~thing \== .nil & e~thing \== "" then iterate
        if state~hasIndex(e~field) then w~expect[e~field] = state[e~field]
      end
      w~again = .true
      do a over lst~addActs
        if a~slot == w~slot then do
          if self~happens(a~act, state, self~actValue(lst, a)) then w~again = .false
        end
      end
    end
  end
  twice = .array~new
  do wf over model~firm("eachact")
    /* dev68: the same sentence twice is one sentence; before, the stock went back twice */
    if twice~hasItem(wf~plain) then do
      self~point(c, "Line" wf~line": '"wf~text"' was said before. It is done once.")
      iterate
    end
    twice~append(wf~plain)
    self~eachAct(c, wf, ranges)
  end
  kept = .array~new
  do lst over c~lists
    if lst~ok then kept~append(lst)
  end
  c~lists = kept
  /* dev20: the day a thing is due */
  do df over model~firm("listdue")
    do lst over c~lists
      if lst~cls~name \== df~cls then iterate
      d = .directory~new
      d~how = df~how
      d~text = df~text
      d~line = df~line
      d~field = .nil
      d~days = 0
      if df~how == "number" then do
        if \df~days~datatype("W") | df~days < 0 then do
          self~point(c, "Line" df~line": the days must be a whole number, 0 or more. The line is left out of the code.")
          iterate
        end
        d~days = df~days
        d~sample = df~days
      end
      else if df~how == "before" | df~how == "after" then do
        do f over lst~columns
          if f~name == df~field & f~isDate == .true then d~field = f
        end
        if d~field == .nil | \df~days~datatype("W") | df~days < 0 then do
          self~point(c, "Line" df~line": I need a whole number of days, and a date called '"df~field"' of a" df~cls": 'The" df~field "is a date.' The line is left out of the code.")
          iterate
        end
        if d~field~initial == "empty" then do
          self~point(c, "Line" df~line": the" df~field "of a" df~cls "is empty at first, and a day worked out from it is not derived yet. The line is left out of the code.")
          iterate
        end
        d~days = df~days
        d~sample = df~days
      end
      else do
        g = 0
        do f over lst~columns
          if f~name == df~field & f~type \== "text" then d~field = f
        end
        whole = .true
        if ranges~hasIndex(df~field) then do
          if ranges[df~field]~places > 0 | ranges[df~field]~low < 0 then whole = .false
        end
        if d~field == .nil | \whole then do
          self~point(c, "Line" df~line": a" df~cls "of the list has no whole number, 0 or more, called '"df~field"'. The line is left out of the code.")
          iterate
        end
        /* the value of the first row of the tests */
        d~sample = d~field~initial
        g = 0
        do f over lst~given
          g = g + 1
          if f == d~field then d~sample = lst~rows[1][g]
        end
      end
      if \lst~stamp then do
        lst~stamp = .true
        c~placed~append("line" df~line "('" || df~text || "') needs the day a" df~cls "was added: the list remembers the day and the time, though nobody said so.")
      end
      /* for the tests: the due day of a thing added on two days, one of them at the end of a year */
      d~addedOn = .array~of("2027-01-02", "2027-12-31")
      d~dueOn = .array~of(self~dayPlus("2027-01-02", d~sample), self~dayPlus("2027-12-31", d~sample))
      if d~field \== .nil then if d~field~isDate == .true & d~field~initial == "today" then do
        if d~how == "before" then do i = 1 to 2
          d~dueOn[i] = self~dayPlus(d~addedOn[i], -d~days)
        end
      end
      else if d~how == "before" | d~how == "after" then do
        g = 0
        do f over lst~given
          g = g + 1
          if f == d~field then from = lst~rows[1][g]
        end
        sign = 1
        if d~how == "before" then sign = -1
        d~dueOn = .array~of(self~dayPlus(from, sign * d~days), self~dayPlus(from, sign * d~days))
      end
      d~after = self~dayPlus(d~dueOn[1], 1)
      d~from = "day of adding"
      if d~how == "before" | d~how == "after" then d~from = d~field~name
      lst~due = d
      c~placed~append("line" df~line "('" || df~text || "') gives: the day a" df~cls "is due, worked out from its" d~from "each time it is read; it is not stored.")
    end
  end
  do mf over model~firm("listduemark")
    do lst over c~lists
      if lst~cls~name \== mf~cls then iterate
      if lst~due == .nil then self~point(c, "Line" mf~line": when is a" mf~cls "due? Say 'A" mf~cls "is due the X days after it was added.' first. The line is left out of the code.")
      else do
        lst~dueMark = .true
        c~placed~append("line" mf~line "('" || mf~text || "') gives: a" mf~cls "stands out on the screen from the day after the day it is due.")
      end
    end
  end
  do sf over model~firm("listdueshown")
    do lst over c~lists
      if lst~cls~name \== sf~cls then iterate
      if lst~due == .nil then self~point(c, "Line" sf~line": when is a" sf~cls "due? Say 'A" sf~cls "is due the X days after it was added.' first. The line is left out of the code.")
      else lst~dueShown = .true
    end
  end
  /* dev18: a total over a list */
  do tf over model~firm("listtotal")
    do lst over c~lists
      if lst~cls~name \== tf~cls then iterate
      held = .nil
      do f over lst~columns
        if f~name == tf~field & f~type \== "text" then held = f
      end
      /* dev42: a value that is worked out is added up as it is read */
      do f over lst~cls~allComputed
        if f~name == tf~field then held = f
      end
      if held == .nil | choicesOf~hasIndex(tf~field) then do
        self~point(c, "Line" tf~line": a" tf~cls "of the list has no number called '"tf~field"' to add up. The total is left out of the code.")
        iterate
      end
      tot = .directory~new
      tot~field = held
      tot~places = 0
      if ranges~hasIndex(tf~field) then tot~places = ranges[tf~field]~places
      else if lst~cls~allComputed~hasItem(held) then tot~places = held~places
      tot~line = tf~line
      tot~text = tf~text
      given = .false
      do g over lst~given
        if g == held then given = .true
      end
      tot~given = given
      lst~totals~append(tot)
      c~placed~append("line" tf~line "('" || tf~text || "') gives: the total of the" tf~field "of every" tf~cls "of the list; the screen shows it.")
    end
  end
  /* dev25: the outside is told; after the due day of a list is known */
  do kind over .array~of("listtelladd", "listtelldue")
    do hf over model~firm(kind)
      do lst over c~lists
        if lst~cls~name \== hf~cls then iterate
        h = .directory~new
        h~hook = hf~short
        h~line = hf~line
        h~text = hf~text
        if kind == "listtelladd" then do
          if \lst~ops~hasItem("add") then do
            self~point(c, "Line" hf~line": can a" hf~cls "be added? Say 'I can add a" hf~cls "to the list.' first. The line is left out of the code.")
            iterate
          end
          lst~tellsAdd~append(h)
          c~placed~append("line" hf~line "('" || hf~text || "') gives: after a" hf~cls "is added, the outside is told '"hf~short"'; nothing is sent until a routine is given.")
        end
        else do
          if lst~due == .nil then do
            self~point(c, "Line" hf~line": when is a" hf~cls "due? Say 'A" hf~cls "is due the X days after it was added.' first. The line is left out of the code.")
            iterate
          end
          lst~tellsDue~append(h)
          c~placed~append("line" hf~line "('" || hf~text || "') gives: tell_overdue() tells the outside '"hf~short"' once for each overdue" hf~cls"; nothing is sent until a routine is given.")
        end
      end
    end
  end
  /* dev24: a total for each owner, and a list shown by a value */
  do tf over model~firm("listownertotal")
    do lst over c~lists
      if lst~cls~name \== tf~owner then iterate
      do kid over lst~owned
        if kid~cls~name \== tf~cls then iterate
        held = .nil
        do f over kid~columns
          if f~name == tf~field & f~type \== "text" then held = f
        end
        /* dev42: a value that is worked out is added up as it is read */
        do f over kid~cls~allComputed
          if f~name == tf~field then held = f
        end
        if held == .nil | choicesOf~hasIndex(tf~field) then do
          self~point(c, "Line" tf~line": a" tf~cls "of the list has no number called '"tf~field"' to add up. The total is left out of the code.")
          iterate
        end
        tot = .directory~new
        tot~kid = kid
        tot~field = held
        tot~places = 0
        if ranges~hasIndex(tf~field) then tot~places = ranges[tf~field]~places
        else if kid~cls~allComputed~hasItem(held) then tot~places = held~places
        tot~line = tf~line
        tot~text = tf~text
        lst~ownerTotals~append(tot)
        c~placed~append("line" tf~line "('" || tf~text || "') gives: the total of the" tf~field "of the" kid~plural "of each" tf~owner"; the screen shows it beside the" tf~owner".")
      end
    end
  end
  do kind over .array~of("listonly", "listshow")
    do wf over model~firm(kind)
      do lst over c~lists
        if lst~cls~name \== wf~cls then iterate
        held = .nil
        do f over lst~columns
          if f~name == wf~field & f~type \== "text" then held = f
        end
        if held == .nil then do
          self~point(c, "Line" wf~line": a" wf~cls "of the list has no number or choice called '"wf~field"'. The line is left out of the code.")
          iterate
        end
        w = .directory~new
        w~field = held
        w~value = wf~value
        w~word = wf~tword
        w~line = wf~line
        w~text = wf~text
        if kind == "listshow" then lst~shows~append(w)
        else if lst~only \== .nil then do
          self~point(c, "Line" wf~line": the screen already shows only the" lst~plural "where the" lst~only~field~name "is" lst~only~word". This line is left out of the code.")
          iterate
        end
        else lst~only = w
        c~placed~append("line" wf~line "('" || wf~text || "') gives: the list can be asked for the" lst~plural "where the" wf~field "is" wf~tword".")
      end
    end
  end
  do cf over model~firm("listopencount")
    do lst over c~lists
      if lst~cls~name \== cf~owner then iterate
      do kid over lst~owned
        if kid~cls~name \== cf~cls then iterate
        if kid~closable then lst~openCounts~append(kid)
        else self~point(c, "Line" cf~line": can a" cf~cls "be closed? Say 'I can close a" cf~cls "in the list.' first. The line is left out of the code.")
      end
    end
  end
  do cf over model~firm("listcount")
    do lst over c~lists
      if lst~cls~name \== cf~owner then iterate
      do kid over lst~owned
        if kid~cls~name == cf~cls then lst~counts~append(kid)
      end
    end
  end

  /* the tests, when every class and named thing is known */
  do cls over c~classes
    feed = .false
    do act over cls~actions
      if act~fee \== .nil then feed = .true
    end
    /* the fixed plan is kept only for a class with an action on two things,
       which running the facts does not do yet.  It makes a thing with 0 for
       every given value, and a value whose limits do not hold 0 (a weight from
       0.5 to 15) then refuses to be made. */
    both = .false
    do act over cls~actions
      if act~composite then both = .true
    end
    if cls~parent == .nil & \feed & both then self~plan(cls, c~tests)
    else do
      /* every test of a kind comes from running the facts. The fixed plan that
         was here (planKind) took for granted that a new thing accepts its first
         action, which a kind with a rule of its own may refuse. */
      self~planRun(cls, c, ranges)
    end
  end
  c~valuesPackage = firstPackage
  do f over model~facts
    if f~status == "tentative" | f~wasIdea == .true then self~point(c, "Line" f~line "is an idea: '" || f~text || "'.", "idea line" f~line, .array~of("keep it: it goes into the code", "leave it out of the code"))
  end
  /* two of them can stand on one line: each is a point of its own */
  seenAt = .directory~new
  do d over model~cannot
    key = "cannot line" d~line
    if seenAt~hasIndex(d~line) then do
      seenAt[d~line] = seenAt[d~line] + 1
      key = key "number" seenAt[d~line]
    end
    else seenAt[d~line] = 1
    self~point(c, "Line" d~line "could not be said, and it is not in the code: '" || d~text || "'.", key, .array~of("leave it out of the code"), .true)
  end
  /* choices: a whole number with a word for each value */
  c~choices = .directory~new
  do ch over model~firm("choices")
    c~choices[ch~name] = ch~options
    words = ""
    do n = 1 to ch~options~items
      words = words n "=" ch~options[n]","
    end
    c~placed~append("line" ch~line "('" || ch~text || "') gives: a whole number," words~strip("T", ",")"; the limit, the check and the field on a screen come from it.")
  end
  c~aliases = model~aliases
  do cls over c~classes
    cls~ownNames = .set~new
    do key over c~aliases~allIndexes
      if key~abbrev(cls~name".") then cls~ownNames~put(c~aliases[key])
    end
  end
  c~usesState = (model~firm("staterule")~items > 0 | c~usesDays)
  c~usesAutos = .false
  do af over model~firm("auto")
    if af~placedIn == .true then do
      c~usesState = .true
      c~usesAutos = .true
    end
    else self~point(c, "Line" af~line": no class holds both a number or choice called '"af~field"' and one called '"af~target"'. The change is left out of the code.")
  end
  do a over model~firm("action")
    do e over a~effects
      if e~dir == "set" then c~usesState = .true
    end
  end
  /* remarks: statements that are read and derived, and that guard nothing or
     say a thing twice.  They change no code and open no point. */
  /* (made with the tests: a test plan may add a remark) */
  do r over model~firm("rule")
    if r~bound \== "" then iterate
    want = "down"
    if r~dir == "over" then want = "up"
    moved = .false
    do a over model~firm("action")
      do e over a~effects
        if e~field == r~field & (e~dir == want | e~dir == "set") then moved = .true
      end
    end
    if \moved then c~remarks~append("line" r~line "('" || r~text || "'): no action makes the" r~field "go" want", so this rule can never refuse anything.")
  end
  do r over model~firm("argrule")
    if \ranges~hasIndex(r~arg) then iterate
    if ranges[r~arg]~low > r~least then c~remarks~append("line" r~line "('" || r~text || "'): the limits of the" r~arg "(from" ranges[r~arg]~low "to" ranges[r~arg]~high") already say so.")
  end
  c~ranges = ranges
  c~types = types
  /* where the plan stands, in the Intention Service's words */
  c~status = "CONFIRM"
  do pt over c~points
    if \pt~settled then c~status = "CLARIFY"
  end
  if c~status == "CONFIRM" & model~confirm == "YES" then c~status = "READY"
  self~asks(c, model)
  self~addAsks(c, model)
  self~guards(c, model)
  self~byHand(c, model)
  c~picture = .array~new
  c~ranges = ranges
  do cls over c~classes
    c~picture~append(self~answer("what does a" cls~name "hold", c))
    do comp over cls~computed
      c~picture~append("In a" cls~name", '"comp~name"' is" self~formulaText(comp)", rounded to" comp~places "decimal places ("comp~round"). It is worked out each time it is read.")
    end
    do act over cls~actions
      if act~override \== .true & cls~parent \== .nil & act~line \== .nil then do
        if self~findAction(cls~parent, act~line) \== .nil then iterate
      end
      c~picture~append(self~describe(act, cls))
    end
  end
  do lst over c~lists
    words = ""
    sep = ""
    do op over lst~ops
      words = words || sep || op
      sep = ", "
    end
    store = "It lasts while the program runs."
    if lst~kept then store = "It is kept when the program stops."
    orderWords = "The" lst~order lst~cls~name "comes first."
    if lst~order == "field" then orderWords = "It is in the order of the" lst~orderField"."
    c~picture~append("There is a list of" lst~plural". I can:" words"." orderWords store)
    if lst~stamp then c~picture~append("Each" lst~cls~name "of the list remembers the day and the time it was added.")
    do own over lst~owners
      c~picture~append("Each" lst~cls~name "belongs to one" own~cls~name "of the list of" own~plural". A" own~cls~name "that still has" lst~plural "cannot be removed.")
    end
    do r over lst~newRules
      c~picture~append("A" lst~cls~name "is added only when this holds of its" r~owner~cls~name":" r~text~substr(r~text~pos(" the ") + 1)".")
    end
    do r over lst~whenRules
      c~picture~append("A" lst~cls~name "is added only when this holds:" r~text~substr(r~text~pos(" the ") + 1)".")
    end
    do clash over lst~clashes
      c~picture~append("No" clash~who~cls~name "has two in one" clash~slot~cls~name", counted over the" clash~names"."copies(" What is closed does not count.", lst~closable))
    end
    do w over lst~addActs
      c~picture~append("To add a" lst~cls~name "does '"w~act~name"' on its" w~owner~cls~name "first; when that is refused, no" lst~cls~name "is added.")
    end
    if lst~closable then do
      c~picture~append("A closed" lst~cls~name "stays in the list, with the day and the time it was closed. It cannot be changed, closed again or acted on.")
      do own over lst~owners
        c~picture~append("A" own~cls~name "can be closed only when all its" lst~plural "are closed, where a" own~cls~name "can be closed.")
      end
    end
    do own over lst~owners
      if own~closable then c~picture~append("No" lst~cls~name "is added to a closed" own~cls~name".")
    end
    do w over lst~closeActs
      c~picture~append("To close a" lst~cls~name "does '"w~act~name"' on its" w~owner~cls~name "first; when that is refused, it stays open.")
    end
    do w over lst~eachActs
      c~picture~append("'"w~on~name"' of a" lst~cls~name "does '"w~act~name"' on the" w~owner~cls~name "of each of its" w~kid~plural"; when one is refused, nothing is done.")
    end
    do a over lst~asks
      if a~vat \== .nil then do
        c~picture~append("I can ask for the VAT of one" lst~cls~name "('"a~name"'): it" a~vat~says".")
        iterate
      end
      names = ""
      do g over a~sent
        names = names"," g~name
      end
      if a~endpoint \== "" then c~picture~append("I can ask my own rules" a~endpoint "about one" lst~cls~name "('"a~name"'). It sends the" names~substr(3)". The response is" self~responseWords(a)".")
      else c~picture~append("I can ask a language model about one" lst~cls~name "('"a~name"'):" a~question "It sends the" names~substr(3)". The response is" self~responseWords(a)".")
      do d over a~decides
        c~picture~append("When the response to '"a~name"' is" d[1]", '"d[2]~name"' is done, by its rules.")
      end
    end
    if lst~hideClosed then c~picture~append("The screen does not show a closed" lst~cls~name".")
    if lst~due \== .nil then do
      days = lst~due~days
      if lst~due~how == "field" then days = "as many days as its" lst~due~field~name
      else days = days "days"
      line = "A" lst~cls~name "is due" days "after the day it was added."
      if lst~dueMark then line = line "It is marked on the screen from the day after that."
      if lst~dueShown then line = line "The screen shows the day."
      c~picture~append(line)
    end
    do tot over lst~totals
      c~picture~append("The screen shows the total of the" tot~field~name "of all the" lst~plural".")
    end
    do field over lst~finds
      c~picture~append("I can find a" lst~cls~name "by a part of its" field".")
    end
    do tot over lst~ownerTotals
      c~picture~append("The screen shows, beside each" lst~cls~name", the total of the" tot~field~name "of its" tot~kid~plural".")
    end
    if lst~only \== .nil then c~picture~append("The screen shows only the" lst~plural "where the" lst~only~field~name "is" lst~only~word".")
    do h over lst~tellsAdd
      c~picture~append("After a" lst~cls~name "is added the outside is told '"h~hook"'.")
    end
    do h over lst~tellsDue
      c~picture~append("When a" lst~cls~name "is overdue the outside is told '"h~hook"', once for each day it was due.")
    end
    do w over lst~shows
      c~picture~append("I can show the" lst~plural "where the" w~field~name "is" w~word".")
    end
    if lst~mark \== .nil then c~picture~append("A" lst~cls~name "is marked on the screen when the" lst~mark~field "is" lst~mark~op~changestr("is", "")~strip lst~mark~value".")
    do op over lst~says~allIndexes~sort
      c~picture~append("After I" op "a" lst~cls~name "the screen says '" || lst~says[op] || "'.")
    end
    do act over lst~actions
      c~picture~append("I can '" || act~name || "' a" lst~cls~name "that is in the list; the list keeps what it changed.")
    end
  end
  .P42ViewBuilder~new(self, c, ranges)~build(model)
  do line over self~guardPicture(c)
    c~picture~append(line)
  end
  /* what follows from the statements: for each word of a choice, what can
     and cannot be done.  Nobody said these lines; they are worked out by
     running the facts, so an author can see a rule that is missing. */
  c~follows = self~consequences(c, ranges)
  do line over c~follows
    c~picture~append(line)
  end
  c~answers = .array~new
  do d over model~doubts
    c~answers~append("line" d~line "('" || d~text || "'):" self~answer(d~asks, c))
  end
  return c

/* dev47: who may see and do what.  c~guard is .nil when nobody logs on.
     where    "database" or "ldap"
     roles    the named roles, "user" when there is none
     people   the classes whose things are people who log on: role, list, field, signUp
   and for each list
     guardOnly[op]    the roles that an action is kept for
     guardMay[role]   what people of a class may do; what is not here is refused
     guardWhose[role] what ties a thing to the person: self | owner k | parent k */
/* dev52: the known APIs of the app, and what each list asks a language model */
::method asks
  use arg c, model
  c~apis = .array~new
  c~llm = .nil
  c~apiMost = 100
  do lst over c~lists
    lst~asks = .array~new
  end
  do f over model~firm("apimost")
    c~apiMost = f~most
  end
  do f over model~firm("apiuse")
    if f~code == "llm" then do
      c~llm = f
      c~placed~append("line" f~line "('"f~text"') gives: questions to" f~provider", model" f~modelName". It is charged, on the key of who runs the app; the key is not in the code.")
      iterate
    end
    a = .P42KnownApis~table[f~code]
    select
      when a["state"] == "PLANNED" then self~point(c, "Line" f~line": the known API" f~code "("a["what"]") is planned and has no address yet. It is not in the code.")
      when a["state"] == "AGENT" then self~point(c, "Line" f~line": the known API" f~code "("a["what"]") is a tool for an LLM, and an app has no address for it. It is not in the code.")
      otherwise do
        c~apis~append(a)
        c~placed~append("line" f~line "('"f~text"') gives: the call" a["method"] a["path"] "of Rasen Falcon in known_api.py:" a["what"]". It is charged.")
      end
    end
  end
  done = .set~new
  do f over model~firm("apiask")
    name = f~short
    if name == "" then do
      self~point(c, "Line" f~line": how is the question about a" f~cls "called? Say 'Call it SHORT.' behind it. The line is left out of the code.")
      iterate
    end
    if done~hasIndex(name) then iterate
    done~put(name)
    lst = .nil
    do one over c~lists
      if one~cls~name == f~cls then lst = one
    end
    if f~vat == .true then do
      self~vatAsk(c, model, f, lst)
      iterate
    end
    a = .directory~new
    a~name = name
    a~line = f~line
    a~question = ""
    a~sent = .array~new
    a~answers = .array~new
    a~decides = .array~new
    why = ""
    if lst == .nil then why = "there is no list of '"f~cls"'"
    a~endpoint = ""
    a~result = ""
    if f~decides \== .nil then do
      a~endpoint = f~decides
      a~result = self~together(f~result)
    end
    if c~llm == .nil & why == "" & a~endpoint == "" then why = "which model answers? Say 'The app uses the known API llm from SUPPLIER with the model MODEL.'"
    if why == "" then do act over lst~actions
      if act~name == name~translate("_", " ") then why = "there is an action '"name"' already; call the question by another name"
    end
    do q over model~firm("apiquestion")
      if q~short == name then a~question = q~words
    end
    do q over model~firm("apiresponse")
      if q~short == name then a~answers = q~answers
    end
    if a~endpoint \== "" then do
      if a~question \== "" then self~point(c, "Line" f~line": the rules at" a~endpoint "are asked, and they read no question. 'The API question of a" name "is: ...' is left out. What they are told is said with 'The API question of a" name "sends the X.'")
      a~question = a~endpoint a~result
    end
    if a~question == "" & why == "" then why = "what is asked? Say 'The API question of a" name "is: ...'"
    a~target = .nil
    do q over model~firm("apikeep")
      if q~short \== name | lst == .nil then iterate
      do g over lst~columns
        if g~name == q~field then a~target = g
      end
      select
        when a~target == .nil then reason = "a" f~cls "has no" q~field
        when a~target~isDate == .true then reason = "a day cannot be a response yet"
        when c~choicesEarly~hasIndex(q~field) then reason = "the" q~field "is a choice: say 'The API response to a" name "is one of ...' and what each of them does"
        when a~target~type \== "text" & \c~ranges~hasIndex(q~field) then reason = "say the limits first: 'The" q~field "is a number from LOW to HIGH with NUMBER decimal places.'"
        when a~answers~items > 0 then reason = "it has words already: 'The API response to a" name "is one of ...'"
        otherwise reason = ""
      end
      if reason \== "" & why == "" then why = reason
    end
    if a~answers~items < 2 & a~target == .nil & why == "" then why = "what can the response be? Say 'The API response to a" name "is one of WORD and WORD.' (two or more), or 'The X becomes the API response to a" name".'"
    sent = .nil
    do q over model~firm("apisend")
      if q~short == name then sent = q
    end
    if sent == .nil & why == "" then why = "what may leave the app? Say 'The API question of a" name "sends the X.'"
    if why == "" then do x over sent~sent
      hit = .nil
      do g over lst~columns
        if g~name == x then hit = g
      end
      if hit == .nil then why = "a" f~cls "has no" x "that could be sent"
      else a~sent~append(hit)
    end
    if why \== "" then do
      self~point(c, "Line" f~line": the question '"name"' is left out of the code:" why".")
      iterate
    end
    do d over model~firm("apidecide")
      if d~short \== name then iterate
      act = .nil
      do x over lst~actions
        if x~name == d~does~translate("_", " ") | x~phrase == d~does then act = x
      end
      select
        when \a~answers~hasItem(d~answer) then self~point(c, "Line" d~line": '"d~answer"' is no response of '"name"'. The line is left out of the code.")
        when act == .nil | d~cls \== f~cls then self~point(c, "Line" d~line": a" f~cls "has no action '"d~does"'. The line is left out of the code.")
        when act~args~items > 0 then self~point(c, "Line" d~line": '"d~does"' is given a number, and a response gives none. The line is left out of the code.")
        otherwise a~decides~append(.array~of(d~answer, act))
      end
    end
    a~byAdd = .false
    a~vat = .nil
    do d over model~firm("apiadd")
      if d~short \== name | d~cls \== f~cls then iterate
      a~byAdd = .true
      c~placed~append("line" d~line "('"d~text"') gives: '"name"' is asked by itself after a" f~cls "is added, and is charged each time. Without an answer the" f~cls "stays as it was added.")
    end
    lst~asks~append(a)
    what = .array~new
    do g over a~sent
      what~append(g~name)
    end
    to = ""
    if c~llm \== .nil then to = c~llm~provider
    if a~endpoint \== "" then do
      to = "your own rules" a~endpoint "at Rasen Falcon (rules.decide), with the names" self~sentNames(a)~toString("L", ", ")", and reads" a~result "of the decision. It is charged. A case that the rules do not settle changes nothing"
      have = .false
      do one over c~apis
        if one["code"] == "rules.decide" then have = .true
      end
      if \have then c~apis~append(.P42KnownApis~table["rules.decide"])
    end
    c~placed~append("line" f~line "('"f~text"') gives: '"name"' sends the" what~toString("L", ", ") "of one" f~cls "to" to". The response must be" self~responseWords(a)"; anything else is refused and changes nothing.")
    nothing = .array~new
    do w over a~answers
      hit = .false
      do d over a~decides
        if d[1] == w then hit = .true
      end
      if \hit then nothing~append(w)
    end
    if a~target \== .nil then c~placed~append("line" f~line "gives: the response to '"name"' becomes the" a~target~name "of the" f~cls", when it is in the limits of the" a~target~name".")
    if a~decides~items == 0 & a~target == .nil then self~point(c, "Line" f~line": nothing is decided on the response to '"name"'. It is only shown. Say 'When the API response to a" name "is WORD I DO the" f~cls".'")
    else if nothing~items > 0 then c~placed~append("line" f~line": when the response to '"name"' is" nothing~toString("L", " or ")", nothing is changed: nobody said what to do.")
  end

/* "vat rate" -> vatRate: how a value is called at a decision endpoint */
::method together
  use strict arg name
  out = name~word(1)
  do i = 2 to name~words
    out = out || name~word(i)~left(1)~upper || name~word(i)~substr(2)
  end
  return out

::method sentNames
  use strict arg a
  out = .array~new
  do g over a~sent
    out~append(self~together(g~name))
  end
  return out

/* dev61: the VAT of an order, worked out by vat.invoice from the things in it */
::method vatAsk
  use strict arg c, model, f, lst
  name = f~short
  a = .directory~new
  a~name = name
  a~line = f~line
  a~question = ""
  a~sent = .array~new
  a~answers = .array~new
  a~decides = .array~new
  a~byAdd = .false
  a~target = .nil
  v = .nil
  do q over model~firm("apivat")
    if q~short == name then v = q
  end
  keep = .nil
  do q over model~firm("apikeep")
    if q~short == name then keep = q
  end
  kid = .nil
  why = ""
  select
    when lst == .nil then why = "there is no list of '"f~cls"'"
    when v == .nil then why = "for which country, and at which rate? Say 'The VAT of a" name "is for GB at 20 percent, included in the price.'"
    when wordPos(v~country, "GB AT BE BG HR CY CZ DK EE FI FR DE EL HU IE IT LV LT LU MT NL PL PT RO SK SI ES SE") == 0 then why = "vat.invoice knows the UK and the states of the EU, and not" v~country
    when keep == .nil then why = "where does it go? Say 'The X becomes the VAT of a" name".'"
    otherwise do one over c~lists
      if one~owners~items > 0 then if one~owners~hasItem(lst) & one~cls~name~abbrev(lst~cls~name" ") then kid = one
    end
  end
  if why == "" & kid == .nil then why = "nothing is in a" lst~cls~name": 'A" lst~cls~name "contains several PRODUCTS, each with a quantity and a price.'"
  if why == "" then do act over lst~actions
    if act~name == name~translate("_", " ") then why = "there is an action '"name"' already; call the question by another name"
  end
  if why == "" then do
    v~price = .nil
    v~quantity = .nil
    v~rateField = .nil
    do g over kid~columns
      if g~type == "text" then iterate
      last = g~name~word(g~name~words)
      if last == "price" then v~price = g
      if wordPos(last, "quantity amount number count pieces") > 0 then v~quantity = g
      if v~field \== "" & g~name == v~field then v~rateField = g
    end
    do g over lst~columns
      if g~name == keep~field then a~target = g
    end
    select
      when v~price == .nil | v~quantity == .nil then why = "each" kid~cls~name "needs a quantity and a price"
      when v~field \== "" & v~rateField == .nil then why = "a" kid~cls~name "has no number called" v~field
      when a~target == .nil then why = "a" lst~cls~name "has no" keep~field
      when a~target~type == "text" | \c~ranges~hasIndex(keep~field) then why = "the" keep~field "must be a number with limits: 'The" keep~field "is a number from 0 to 9999 with 2 decimal places.'"
      otherwise nop
    end
  end
  if why \== "" then do
    self~point(c, "Line" f~line": the question '"name"' is left out of the code:" why".")
    return
  end
  if v~rateField == .nil & (v~rate < 0 | v~rate > 100) then do
    self~point(c, "Line" v~line": a rate of" v~rate "percent is no rate of VAT. The question '"name"' is left out of the code.")
    return
  end
  a~vat = v
  v~kid = kid
  v~slot = kid~owners~index(lst)
  v~kidClosable = kid~closable
  v~prices = "NET"
  v~seller = ""
  v~method = ""
  if v~gross then v~prices = "GROSS"
  if v~country == "GB" then do
    /* who sets prices with the VAT in them is a retailer, and never rounds always down (Notice 700, 17.6) */
    v~seller = "INVOICE_TRADER"
    if v~gross then v~seller = "RETAILER"
    v~method = "TOTAL_NEAREST"
    if \v~gross then do
      key = "VAT rounding" name
      self~point(c, "How is the VAT of a" lst~cls~name "rounded? The UK permits more than one way, and a shop keeps to one. Nobody said.", key, .array~of("once over the whole" lst~cls~name", to the nearest penny", "once over the whole" lst~cls~name", down to a whole penny"))
      if self~choice(key) == 2 then v~method = "TOTAL_DOWN"
    end
  end
  have = .false
  do one over c~apis
    if one["code"] == "vat.invoice" then have = .true
  end
  if \have then c~apis~append(.P42KnownApis~table["vat.invoice"])
  lst~asks~append(a)
  how = "once for each rate, by the rule of" v~country
  if v~country == "GB" then how = "once over the whole" lst~cls~name", to the nearest penny (VAT Notice 700, method TOTAL_NEAREST)"
  if v~method == "TOTAL_DOWN" then how = "once over the whole" lst~cls~name", down to a whole penny (VAT Notice 700, method TOTAL_DOWN)"
  v~says = "sends the quantity, the price and the rate of each of the" kid~plural "of one" lst~cls~name "to vat.invoice of Rasen Falcon, with" v~country "and the day, and nothing else. The VAT is rounded" how", and becomes the" a~target~name
  c~placed~append("line" f~line "('"f~text"') gives: '"name"'" v~says". It is charged.")
  c~placed~append("line" f~line "('"f~text"') gives: the" a~target~name "stays as it is when one of the" kid~plural "is added or changed afterwards: '"name"' is charged, so a person asks again.")

/* dev53: an action that only another sentence sets off, and a list that is
   seen and filled inside another one.  Both are still there: the action with
   its rules, the list with its page, which is reached from what it belongs to. */
::method byHand
  use arg c, model
  do lst over c~lists
    lst~noHand = .array~new
    lst~inside = .nil
  end
  do f over model~firm("byhand")
    hit = .nil
    do lst over c~lists
      if lst~cls~name \== f~cls then iterate
      do act over lst~actions
        if act~name == f~short~translate("_", " ") then hit = lst
      end
    end
    if hit == .nil then do
      self~point(c, "Line" f~line": there is no action '"f~short"' on a" f~cls" of a list. Say it first: 'I can" f~short "a" f~cls". ...'. The line is left out of the code.")
      iterate
    end
    used = .false
    do kind over .array~of("addact", "eachact")
      do d over model~firm(kind)
        owner = d~cls
        if kind == "addact" then owner = d~owner
        if kind == "eachact" then owner = d~thing
        if d~short == f~short & owner == f~cls then used = .true
      end
    end
    if \used then self~point(c, "Line" f~line": nobody can" f~short "a" f~cls "by hand, and no sentence does it: what does?")
    hand = f~short~translate("_", " ")
    hit~noHand~append(hand)
    /* kept for no role at all: also a request that no button made is refused */
    hit~guardOnly[hand] = .array~new
    c~placed~append("line" f~line "('"f~text"') gives: no button for '"f~short"', and the page refuses it; the sentences that do it still do.")
  end
  do f over model~firm("nopage")
    hit = .nil
    do lst over c~lists
      if lst~plural == f~plural then hit = lst
    end
    above = .nil
    if hit \== .nil then if hit~owners~items == 2 then do o over hit~owners
      if hit~cls~name~word(1) == o~cls~name~word(o~cls~name~words) & o~shown then above = o
    end
    if above == .nil then do
      self~point(c, "Line" f~line": where are the" f~plural "seen then? Only the things in a thing of shape 27, such as the order products of an order, can do without a page. They keep their page.")
      iterate
    end
    hit~inside = above
    c~placed~append("line" f~line "('"f~text"') gives: the" f~plural "are seen in their" above~cls~name "and added from there; they are not in the menu.")
  end

/* dev53: 'When I add a NAME I SHORT it' where SHORT is no question */
::method addAsks
  use arg c, model
  do d over model~firm("apiadd")
    hit = .false
    do lst over c~lists
      do a over lst~asks
        if a~name == d~short & lst~cls~name == d~cls then hit = .true
      end
    end
    if \hit then self~point(c, "Line" d~line": there is no question '"d~short"' about a" d~cls". Say first: 'I can ask the llm about a" d~cls". Call it" d~short".' The line is left out of the code.")
  end

::method guards
  use arg c, model
  c~guard = .nil
  any = .false
  do kind over .array~of("signin", "signinwhere", "signinclass", "signinup", "signinscope", "signinwhen", "signinrule")
    if model~firm(kind)~items > 0 then any = .true
  end
  do lst over c~lists
    lst~guardOnly = .directory~new
    lst~guardMay = .directory~new
    lst~guardWhose = .directory~new
    lst~guardWhen = .directory~new
    lst~guardValues = .directory~new     -- role -> the only values that these people change
  end
  if \any then return
  if c~lists~items == 0 then do
    self~point(c, "People log on to lists, and there is no list. Say 'I keep a list of ...'. The log on is left out of the code.")
    return
  end
  do lst over c~lists
    if lst~cls~package == c~lists[1]~cls~package then iterate
    self~point(c, "The log on and the permissions are not in the code: the lists are in more than one package ("c~lists[1]~cls~package"," lst~cls~package"). Put every kind in one package. Do not let other people use the app yet.")
    return
  end
  g = .directory~new
  g~where = ""
  g~roles = .array~new
  g~people = .array~new
  do f over model~firm("signinwhere")
    g~where = f~where
  end
  if g~where == "" then do
    key = "accounts kept"
    self~point(c, "Where are the accounts kept? Nobody said.", key, .array~of("in the database of the app", "in an LDAP directory, which checks the password"))
    g~where = .array~of("database", "ldap")[self~choice(key)]
  end
  do f over model~firm("signinclass")
    lst = self~guardList(c, f~role)
    field = .nil
    if lst \== .nil then do col over lst~given
      if col~name == f~field & col~type == "text" then field = col
    end
    if field == .nil then do
      self~point(c, "Line" f~line": '"f~role"' must be a kind of thing with a list, and its '"f~field"' a text that is typed. Nobody logs on as a" f~role", and that line is left out of the code.")
      iterate
    end
    who = .directory~new
    who~role = f~role
    who~list = lst
    who~field = field
    who~signUp = .false
    g~people~append(who)
  end
  do f over model~firm("signinup")
    done = .false
    do who over g~people
      if who~role == f~role & who~list~owners~items == 0 & who~list~shown & who~list~ops~hasItem("add") & g~where == "database" then do
        who~signUp = .true
        done = .true
      end
    end
    if \done then self~point(c, "Line" f~line": a" f~role "cannot sign up. It needs 'A" f~role "logs on with the X.', 'I can add a" f~role "to the list.', a" f~role "that belongs to nothing else, and accounts in the database. The line is left out of the code.")
  end
  isPerson = .directory~new
  do who over g~people
    isPerson[who~role] = who
    do lst over c~lists
      tie = self~guardTie(lst, who~list, 0)
      if tie \== .nil then lst~guardWhose[who~role] = tie
    end
  end
  said = .directory~new
  do f over model~firm("signinscope")
    lst = self~guardList(c, f~things)
    good = .false
    if lst \== .nil then if isPerson~hasIndex(f~role) then if lst~guardWhose~hasIndex(f~role) then good = .true
    if \good then do
      self~point(c, "Line" f~line": the limit '"f~text"' is not in the code. It needs 'A" f~role "logs on with the X.' and a list of" f~things "that belong to a" f~role". Do not let other people use the app yet.")
      iterate
    end
    self~guardGrant(lst, f~role, "see")
    said[f~role"/"lst~plural] = .true
  end
  do f over model~firm("signinwhen")
    lst = self~guardList(c, f~things)
    col = .nil
    if lst \== .nil & isPerson~hasIndex(f~role) then do one over lst~columns
      if one~name == f~field & one~type \== "text" then col = one
    end
    if col == .nil then do
      self~point(c, "Line" f~line": the limit '"f~text"' is not in the code. It needs 'A" f~role "logs on with the X.' and a list of" f~things "with a choice or a number called" f~field". Do not let other people use the app yet.")
      iterate
    end
    self~guardGrant(lst, f~role, "see")
    if \lst~guardWhen~hasIndex(f~role) then lst~guardWhen[f~role] = .array~new
    lst~guardWhen[f~role]~append(.array~of(col, f~value, f~word))
    said[f~role"/"lst~plural] = .true
  end
  do f over model~firm("signinrule")
    lst = self~guardList(c, f~things)
    if lst == .nil then do
      self~point(c, "Line" f~line": the permission '"f~text"' is not in the code: there is no list of" f~things". Do not let other people use the app yet.")
      iterate
    end
    do r over f~roles
      if \isPerson~hasIndex(r) then do
        if self~guardList(c, r) \== .nil then self~point(c, "Line" f~line": a" r "does not log on. Say 'A" r "logs on with the X.' Here '"r"' is taken as the name of a role.")
        if \g~roles~hasItem(r) then g~roles~append(r)
      end
      else said[r"/"lst~plural] = .true
    end
    /* dev57: a change of some values only */
    if f~values \== .nil then do
      wrong = ""
      free = .array~new
      do name over f~values
        col = .nil
        do one over lst~given
          if one~name == name then col = one
        end
        if col == .nil then wrong = name
        else if \free~hasItem(name) then free~append(name)
      end
      if f~only then wrong = "only"
      do r over f~roles
        if \isPerson~hasIndex(r) then wrong = r
      end
      if wrong \== "" then do
        why = "nothing called '"wrong"' of a" lst~cls~name "is typed"
        if f~only then why = "say who changes what without the 'Only' in front"
        else if f~roles~hasItem(wrong) then why = "a role is kept from a whole change only; people who log on, 'A" wrong "logs on with the X.', can have one of some values"
        self~point(c, "Line" f~line": the permission '"f~text"' is not in the code:" why". Do not let other people use the app yet.")
        iterate
      end
      if lst~ops~hasItem("change") then do r over f~roles
        /* two such sentences: both lists of values */
        if \lst~guardValues~hasIndex(r) then lst~guardValues[r] = .array~new
        do name over free
          if \lst~guardValues[r]~hasItem(name) then lst~guardValues[r]~append(name)
        end
      end
    end
    ops = .array~new
    do op over f~ops
      /* to manage is everything but to see */
      if op == "manage" then do one over self~guardOps(lst)
        if one \== "see" then ops~append(one)
      end
      else if (op == "retire" | op == "archive") & lst~closable then ops~append("close")
      else ops~append(op)
    end
    do op over ops
      name = op
      known = wordPos(op, "see") > 0
      if wordPos(op, "add change remove close") > 0 then do
        known = lst~ops~hasItem(op)
      end
      do act over lst~actions
        if act~name == op then known = .true
      end
      do a over lst~asks
        if a~name~translate("_", " ") == op then do
          known = .true
          name = a~name
        end
      end
      if \known then do
        self~point(c, "Line" f~line": the permission '"f~text"' is not in the code: nobody can '"op~translate(" ", "_")"' a" lst~cls~name". Do not let other people use the app yet.")
        iterate
      end
      if f~only then do
        /* two sentences about one action: both groups may */
        if \lst~guardOnly~hasIndex(name) then lst~guardOnly[name] = .array~new
        do r over f~roles
          if \lst~guardOnly[name]~hasItem(r) then lst~guardOnly[name]~append(r)
        end
      end
      do r over f~roles
        if isPerson~hasIndex(r) then do
          self~guardGrant(lst, r, name)
          if f~every then lst~guardWhose~remove(r)
        end
      end
    end
  end
  if g~roles~items == 0 then g~roles~append("user")
  /* what was said of a thing holds for its parts; what was said of nothing is
     refused, and asked */
  do who over g~people
    do lst over c~lists
      r = who~role
      if said~hasIndex(r"/"lst~plural) then iterate
      above = .nil
      if lst~guardWhose~hasIndex(r) then if lst~guardWhose[r][1] == "parent" then above = lst~owners[lst~guardWhose[r][2]]
      if above \== .nil then if said~hasIndex(r"/"above~plural) then do
        if above~guardMay~hasIndex(r) then do
          self~guardGrant(lst, r, "see")
          if above~guardMay[r]~hasItem("add") & lst~ops~hasItem("add") then self~guardGrant(lst, r, "add")
        end
        said[r"/"lst~plural] = .true
        iterate
      end
      key = "what a" r "sees of" lst~plural
      what = "the" lst~plural
      if lst~guardWhose~hasIndex(r) then do
        what = "only the" lst~plural "of the" r
        if lst~guardWhose[r][1] == "self" then what = "only what is kept of the" r
      end
      self~point(c, "What may a" r "see of the list of" lst~plural"? Nobody said.", key, .array~of("nothing", what))
      if self~choice(key) == 2 then self~guardGrant(lst, r, "see")
    end
  end
  c~guard = g

::method guardGrant
  use arg lst, role, op
  if \lst~guardMay~hasIndex(role) then lst~guardMay[role] = .array~of("see")
  if \lst~guardMay[role]~hasItem(op) then lst~guardMay[role]~append(op)

/* the list that a word for its things names */
::method guardList
  use arg c, word
  do lst over c~lists
    if word == lst~cls~name | word == lst~plural | word == lst~cls~name"s" then return lst
  end
  return .nil

/* how a thing of a list is tied to a person of another list */
::method guardTie
  use arg lst, people, depth
  if lst~cls~name == people~cls~name then return .array~of("self", 0)
  if depth > 8 then return .nil
  do k = 1 to lst~owners~items
    if lst~owners[k]~cls~name == people~cls~name then return .array~of("owner", k)
  end
  do k = 1 to lst~owners~items
    if self~guardTie(lst~owners[k], people, depth + 1) \== .nil then return .array~of("parent", k)
  end
  return .nil

/* dev60: what a question may bring back, in words */
::method responseWords
  use strict arg a
  if a~target \== .nil then return "a value for the" a~target~name "in its limits, and it becomes that"
  return "one of" a~answers~toString("L", ", ")

/* every operation that a list has */
::method guardOps
  use arg lst
  out = .array~of("see")
  do op over .array~of("add", "change", "close", "remove")
    if lst~ops~hasItem(op) then out~append(op)
  end
  do act over lst~actions
    out~append(act~name)
  end
  do a over lst~asks
    out~append(a~name)
  end
  return out

::method guardPicture
  use arg c
  out = .array~new
  g = c~guard
  if g == .nil then return out
  where = "The passwords are kept as slow hashes in the database of the app."
  if g~where == "ldap" then where = "An LDAP directory checks the password; the app keeps the name and the role."
  out~append("Nobody sees or does anything before the log on." where)
  do r over g~roles
    line = ""
    do lst over c~lists
      cannot = ""
      do op over self~guardOps(lst)
        if lst~guardOnly~hasIndex(op) then if \lst~guardOnly[op]~hasItem(r) then cannot = cannot"," op
      end
      if cannot \== "" then line = line";" cannot~substr(3) "the" lst~plural
    end
    if line == "" then out~append("The role '"r"' may see and do everything.")
    else out~append("The role '"r"' may see and do everything, but not" line~substr(3)".")
  end
  do who over g~people
    line = "A" who~role "logs on with the" who~field~name"."
    if who~list~closable then line = line "A closed" who~role "cannot."
    out~append(line)
    if who~signUp then out~append("A new" who~role "can sign up: that makes the" who~role "and the account.")
    do lst over c~lists
      r = who~role
      if \lst~guardMay~hasIndex(r) then do
        out~append("A" r "sees nothing of the list of" lst~plural".")
        iterate
      end
      what = "the" lst~plural
      if lst~guardWhose~hasIndex(r) then do
        what = "only the" lst~plural "of the" r
        if lst~guardWhose[r][1] == "self" then what = "only what is kept of the" r
      end
      if lst~guardWhen~hasIndex(r) then do w over lst~guardWhen[r]
        what = what "where the" w[1]~name "is" w[3]
      end
      more = ""
      no = ""
      do op over self~guardOps(lst)
        if op == "see" then iterate
        if lst~guardMay[r]~hasItem(op) then do
          more = more"," op
          if op == "change" & lst~guardValues~hasIndex(r) then more = more "(only the" lst~guardValues[r]~toString("L", " and the ")")"
        end
        else no = no"," op
      end
      line = "A" r "sees" what"."
      if more \== "" then line = line "May:" more~substr(3)"."
      if no \== "" then line = line "May not:" no~substr(3)"."
      out~append(line)
    end
  end
  return out

/* ---- what follows, and the check of an answer against a brief */

/* the actions on one thing of a class and its kinds' parents */
::method actionsOf
  use arg cls
  out = .array~new
  do k over self~chain(cls)
    do act over k~actions
      if act~composite | act~override == .true | act~args~items > 1 then iterate
      plain = .true
      do e over act~effects
        if e~thing \== .nil then do
          if e~thing \== "" then plain = .false
        end
      end
      if plain then out~append(act)
    end
  end
  return out

/* .true when some thing of the class, with the fixed values, lets the action
   be done.  Every other value with limits is tried low, middle and high, and
   the value the action is given is tried over its limits. */
::method canDo
  use arg cls, act, fixed, ranges
  start = self~startOf(cls, ranges, .directory~new)
  vary = .array~new
  do name over start~allIndexes~sort
    if fixed~hasIndex(name) then iterate
    if ranges~hasIndex(name) & vary~items < 5 then vary~append(name)
  end
  values = .array~of(1)
  if act~args~items == 1 then do
    an = act~args[1]
    if \an~isA(.String) then an = an~name
    if ranges~hasIndex(an) then do
      lim = ranges[an]
      values = .array~of(lim~low, min(lim~high, lim~low + 1), (lim~low + lim~high) % 2, lim~high)
    end
  end
  /* the values each other value is tried with.  A whole number with few
     values is tried with every one of them: with low, middle and high only,
     a strike count from 0 to 3 was never 2, and "a third strike when the
     count is 2" was said to be impossible (dev15, dev16). */
  tries = .array~new
  combos = 1
  do name over vary
    lim = ranges[name]
    list = .array~new
    if lim~places == 0 & lim~high - lim~low <= 10 & combos * (lim~high - lim~low + 1) <= 4000 then do
      do v = lim~low to lim~high
        list~append(v)
      end
    end
    else do
      list~append(lim~low)
      list~append((lim~low + lim~high) % 2)
      list~append(lim~high)
    end
    tries~append(list)
    combos = combos * list~items
  end
  do n = 0 to combos - 1
    state = .directory~new
    do key over start~allIndexes
      state[key] = start[key]
    end
    do key over fixed~allIndexes
      state[key] = fixed[key]
    end
    rest = n
    do k = 1 to vary~items
      list = tries[k]
      state[vary[k]] = list[rest // list~items + 1]
      rest = rest % list~items
    end
    do value over values
      trial = .directory~new
      do key over state~allIndexes
        trial[key] = state[key]
      end
      if \self~happens(act, trial, value) then return .true
    end
  end
  return .false

::method consequences
  use arg c, ranges
  out = .array~new
  do cls over c~classes
    acts = self~actionsOf(cls)
    if acts~items == 0 then iterate
    do f over cls~allFields
      if \c~choices~hasIndex(f~name) then iterate
      words = c~choices[f~name]
      do n = 1 to words~items
        fixed = .directory~new
        fixed[f~name] = n
        can = ""
        cannot = ""
        do act over acts
          if self~canDo(cls, act, fixed, ranges) then can = can", "act~phrase
          else cannot = cannot", "act~phrase
        end
        if can == "" then can = ", nothing"
        if cannot == "" then cannot = ", nothing"
        out~append("It follows: when the" f~name "of a" cls~name "is" words[n]", I can:" can~substr(3)". I cannot:" cannot~substr(3)".")
      end
    end
  end
  return out

/* the action of a class that a word of a brief means: its short name, its
   phrase, or the first word of its phrase */
::method actionMeant
  use arg cls, word
  do act over self~actionsOf(cls)
    if act~name == word~translate("_", " ") | act~phrase == word then return act
  end
  do act over self~actionsOf(cls)
    if act~phrase~word(1) == word~word(1) then return act
  end
  return .nil

/* the value of a class that has the word among its choices: field and number */
::method wordMeant
  use arg c, cls, word
  do f over cls~allFields
    if \c~choices~hasIndex(f~name) then iterate
    at = c~choices[f~name]~index(word)
    if at \== .nil then return .array~of(f~name, at)
  end
  return .nil

/* Checks of a brief.  The owner of a brief writes what must be true of any
   answer, in sentences; each is run against the facts of the answer.
     A new NAME is WORD.
     When a NAME is WORD I can SHORT it.
     When a NAME is WORD I cannot SHORT it.
     When the X of a NAME is over | under N I cannot SHORT it.    (or: I can)
     There is a list of NAMES.       The list of NAMES is kept.
     I can add | change | remove a NAME.      I cannot remove a NAME.
     A NAME belongs to a OTHER.
   The result of each: met, NOT MET, or cannot be checked (with the reason). */
::method brief
  use arg c, ranges, lines
  out = .array~new
  met = 0
  all = 0
  lineNo = 0
  /* dev22: the words of the answer are read first, from anywhere in the file:
     By "out" I mean "on loan". */
  words = .directory~new
  do raw over lines
    s = raw~strip~lower~strip("T", ".")~space
    if \s~abbrev('by "') then iterate
    parse var s 'by "' mine '" i mean "' theirs '"' rest
    mine = mine~space
    if mine == "" | theirs~space == "" | rest \== "" then iterate
    words[mine] = theirs~space
  end
  used = .set~new
  do raw over lines
    lineNo = lineNo + 1
    text = raw~strip
    if text == "" | text~abbrev("--") then iterate
    s = text~lower~strip("T", ".")~space
    if s~abbrev('by "') then do
      parse var s 'by "' mine '" i mean "' theirs '"' rest
      if mine~space \== "" & theirs~space \== "" & rest == "" then iterate
      all = all + 1
      out~append("BRIEF check" lineNo": cannot be checked (a word line is: By "'"'"a"'"'" I mean "'"'"b"'"'".) -" text)
      iterate
    end
    all = all + 1
    s = self~inTheirWords(s, words, used)
    verdict = self~briefOne(c, ranges, s)
    if verdict == "met" then met = met + 1
    out~append("BRIEF check" lineNo":" verdict "-" text)
  end
  do mine over words~allIndexes
    if \used~hasIndex(mine) then out~append("BRIEF note: the word" "'"mine"'" "is in no check")
  end
  out~append("BRIEF:" met "of" all "checks met")
  c~briefMet = met
  c~briefAll = all
  return out

/* dev22: a check with the brief's words, said in the answer's words.  One
   pass from the left, the longest phrase first, and what is put in is not
   read again: "in repair" may become "repair" while "repair" becomes
   "send for repair". */
::method inTheirWords
  use arg s, words, used
  if words~items == 0 then return s
  out = ""
  i = 1
  n = s~words
  do while i <= n
    best = ""
    len = 0
    do mine over words~allIndexes
      k = mine~words
      if k > len & i + k - 1 <= n then
        if s~subword(i, k) == mine then do
          best = mine
          len = k
        end
    end
    if len == 0 then do
      out = out s~word(i)
      i = i + 1
    end
    else do
      out = out words[best]
      used~put(best)
      i = i + len
    end
  end
  return out~strip

/* dev23: the value an action of an add or a close is given, for the first row */
::method actValue
  use arg lst, w
  if w~kind == "none" then return 1
  if w~kind == "field" then do
    g = 0
    do f over lst~given
      g = g + 1
      if f == w~field then return lst~rows[1][g]
    end
  end
  return w~value

::method listOf
  use arg c, name
  do lst over c~lists
    if lst~cls~name == name | lst~plural == name then return lst
  end
  return .nil

::method briefOne
  use arg c, ranges, s
  /* dev21: a name that is kept under a name of its own for a class */
  if c~aliases \== .nil then do key over c~aliases~allIndexes
    parse var key cn "." nm
    do q over .array~of("of the", "of a", "of an", "of its")
      s = (s" ")~changeStr(" "nm q cn" ", " "c~aliases[key] q cn" ")~strip
    end
  end
  /* lists */
  if s~abbrev("there is a list of ") then do
    if self~listOf(c, s~substr(20)) == .nil then return "NOT MET (no such list)"
    return "met"
  end
  parse var s "the list of " many " is kept"
  if many \== "" then do
    lst = self~listOf(c, many)
    if lst == .nil then return "NOT MET (no such list)"
    if lst~kept then return "met"
    return "NOT MET (the list is not kept)"
  end
  /* dev23: a closed NAME cannot be changed */
  parse var s "a closed " name " cannot be changed"
  if name \== "" & s~right(18) == " cannot be changed" then do
    lst = self~listOf(c, name~strip)
    if lst == .nil then return "NOT MET (no list of '"name~strip"')"
    if lst~closable then return "met"
    return "NOT MET (a" name~strip "cannot be closed)"
  end
  do verb over .array~of("add", "change", "remove", "close")
    do art over .array~of("a", "an")
      if s == "i can" verb art s~subword(5) | s == "i cannot" verb art s~subword(5) then do
        lst = self~listOf(c, s~subword(5))
        if lst == .nil then return "NOT MET (no list of '"s~subword(5)"')"
        has = lst~ops~hasItem(verb)
        if s~word(2) == "can" then do
          if has then return "met"
          return "NOT MET (the list has no '"verb"')"
        end
        if has then return "NOT MET (the list has '"verb"')"
        return "met"
      end
    end
  end
  if s~pos(" belongs to ") > 0 then do
    parse var s . child " belongs to " . owner
    lst = self~listOf(c, child~strip)
    if lst == .nil then return "NOT MET (no list of '"child~strip"')"
    if lst~owner == .nil then return "NOT MET (it belongs to nothing)"
    names = ""
    do own over lst~owners
      if own~cls~name == owner~strip then return "met"
      names = names "a" own~cls~name "and"
    end
    return "NOT MET (it belongs to" names~strip~left(names~strip~length - 4)")"
  end
  /* dev25 */
  if s~abbrev("when ") & s~pos(" i tell the outside ") > 0 then do
    parse var s "when " head " i tell the outside " hook
    onAdd = head~word(2) == "add"
    if onAdd then name = head~subword(4)
    else name = head~subword(2, max(0, head~words - 3))
    lst = self~listOf(c, name~strip)
    if lst == .nil then return "NOT MET (no list of '"name~strip"')"
    if onAdd then told = lst~tellsAdd
    else told = lst~tellsDue
    do h over told
      if h~hook == hook~strip then return "met"
    end
    return "NOT MET (no sentence tells the outside '"hook~strip"' then)"
  end
  /* dev24 */
  if s~abbrev("the screen shows the total of the ") & s~right(4) == " has" then do
    parse var s "the screen shows the total of the " field " of " rest
    rest = rest~strip
    if rest~abbrev("the ") then rest = rest~substr(5)~strip
    n = rest~words
    if n < 4 then return "NOT MET (not a shape I know)"
    lst = self~listOf(c, rest~word(n - 1))
    if lst == .nil then return "NOT MET (no list of '"rest~word(n - 1)"')"
    do tot over lst~ownerTotals
      if tot~field~name == field~strip & (tot~kid~plural == rest~subword(1, n - 3) | tot~kid~cls~name == rest~subword(1, n - 3)) then return "met"
    end
    return "NOT MET (no total of the" field~strip "beside each" lst~cls~name")"
  end
  if s~abbrev("the screen shows only the ") | s~abbrev("i can show the ") then do
    if s~abbrev("i can show the ") then parse var s "i can show the " many " where the " field " is " word
    else parse var s "the screen shows only the " many " where the " field " is " word
    lst = self~listOf(c, many~strip)
    if lst == .nil then return "NOT MET (no list of '"many~strip"')"
    if s~abbrev("i can show the ") then do
      do w over lst~shows
        if w~field~name == field~strip & w~word == word~strip then return "met"
      end
    end
    else if lst~only \== .nil then do
      if lst~only~field~name == field~strip & lst~only~word == word~strip then return "met"
    end
    return "NOT MET (the list of" lst~plural "does not show by the" field~strip word~strip")"
  end
  /* dev18: the screen shows the total of the X of the NAMES */
  if s~abbrev("the screen shows the total of the ") then do
    parse var s "the screen shows the total of the " field " of " many
    many = many~strip
    if many~abbrev("all ") then many = many~substr(5)~strip
    if many~abbrev("the ") then many = many~substr(5)~strip
    lst = self~listOf(c, many)
    if lst == .nil then return "NOT MET (no list of '"many"')"
    do tot over lst~totals
      if tot~field~name == field~strip then return "met"
    end
    return "NOT MET (the list of" lst~plural "has no total of the" field~strip")"
  end
  /* dev20: a NAME is due | a NAME is marked when it is overdue */
  if s~word(1) == "a" | s~word(1) == "an" then do
    if s~subword(3) == "is due" | s~subword(3) == "is marked when it is overdue" | s~subword(3) == "is marked on the screen when it is overdue" then do
      lst = self~listOf(c, s~word(2))
      if lst == .nil then return "NOT MET (no list of '"s~word(2)"')"
      if lst~due == .nil then return "NOT MET (nobody said when a" s~word(2) "is due)"
      if s~subword(3) == "is due" | lst~dueMark then return "met"
      return "NOT MET (a" s~word(2) "that is overdue is not marked)"
    end
  end
  /* dev19: when I add a NAME its OTHER becomes WORD */
  /* dev23: when I close a NAME its OTHER becomes WORD */
  parse var s "when i close " . name " its " other " becomes " word
  if word \== "" then do
    lst = self~listOf(c, name~strip)
    if lst == .nil then return "NOT MET (no list of '"name~strip"')"
    slot = 0
    k = 0
    do own over lst~owners
      k = k + 1
      if own~cls~name == other~strip then slot = k
    end
    if slot == 0 then return "NOT MET (a" name~strip "does not belong to a" other~strip")"
    to = self~wordMeant(c, lst~owners[slot]~cls, word~strip)
    if to == .nil then return "cannot be checked (no choice has the word '"word~strip"')"
    if lst~closeActs~items == 0 then return "NOT MET (closing a" name~strip "does nothing to its" other~strip")"
    state = self~startOf(lst~owners[slot]~cls, ranges, .directory~new)
    do key over lst~ownerSets[slot]~allIndexes
      state[key] = lst~ownerSets[slot][key]
    end
    do w over lst~addActs
      if w~slot == slot then self~happens(w~act, state, self~actValue(lst, w))
    end
    do w over lst~closeActs
      if w~slot == slot then self~happens(w~act, state, self~actValue(lst, w))
    end
    if state[to[1]] = to[2] then return "met"
    return "NOT MET (the" to[1] "of the" other~strip "does not become" word~strip")"
  end
  parse var s "when i add " . name " its " other " becomes " word
  if word \== "" then do
    lst = self~listOf(c, name~strip)
    if lst == .nil then return "NOT MET (no list of '"name~strip"')"
    slot = 0
    k = 0
    do own over lst~owners
      k = k + 1
      if own~cls~name == other~strip then slot = k
    end
    if slot == 0 then return "NOT MET (a" name~strip "does not belong to a" other~strip")"
    to = self~wordMeant(c, lst~owners[slot]~cls, word~strip)
    if to == .nil then return "cannot be checked (no choice has the word '"word~strip"')"
    state = self~startOf(lst~owners[slot]~cls, ranges, .directory~new)
    do key over lst~ownerSets[slot]~allIndexes
      state[key] = lst~ownerSets[slot][key]
    end
    do w over lst~addActs
      if w~slot \== slot then iterate
      value = w~value
      if w~kind == "none" then value = 1
      if w~kind == "field" then do
        g = 0
        do f over lst~given
          g = g + 1
          if f == w~field then value = lst~rows[1][g]
        end
      end
      self~happens(w~act, state, value)
    end
    if state[to[1]] = to[2] then return "met"
    return "NOT MET (the" to[1] "of the" other~strip "does not become" word~strip")"
  end
  /* dev18: a new NAME is refused when the X of its OTHER is WORD | is over N | is under N */
  parse var s "a new " name " is refused when the " field " of its " other " is " how
  if how \== "" then do
    lst = self~listOf(c, name~strip)
    if lst == .nil then return "NOT MET (no list of '"name~strip"')"
    slot = 0
    k = 0
    do own over lst~owners
      k = k + 1
      if own~cls~name == other~strip then slot = k
    end
    if slot == 0 then return "NOT MET (a" name~strip "does not belong to a" other~strip")"
    field = field~strip
    how = how~strip
    select
      when how~word(1) == "over" & how~word(2)~datatype("N") then value = how~word(2) + 1
      when how~word(1) == "under" & how~word(2)~datatype("N") then value = how~word(2) - 1
      when how~datatype("N") then value = how
      otherwise do
        at = self~wordMeant(c, lst~owners[slot]~cls, how)
        if at == .nil then return "cannot be checked (no choice has the word '"how"')"
        if at[1] \== field then return "cannot be checked ('"how"' is a word of the" at[1]", not of the" field")"
        value = at[2]
      end
    end
    do r over lst~newRules
      if r~slot == slot & r~field == field & r~partner == .nil then do
        if \self~accepts(r, value) then return "met"
      end
    end
    /* dev19: or the action that an add does on the other thing refuses it */
    do w over lst~addActs
      if w~slot \== slot then iterate
      state = self~startOf(w~owner~cls, ranges, .directory~new)
      do key over lst~ownerSets[slot]~allIndexes
        state[key] = lst~ownerSets[slot][key]
      end
      if \state~hasIndex(field) then iterate
      state[field] = value
      given = w~value
      if w~kind == "none" then given = 1
      if w~kind == "field" then do
        g = 0
        do f over lst~given
          g = g + 1
          if f == w~field then given = lst~rows[1][g]
        end
      end
      if self~happens(w~act, state, given) then return "met"
    end
    return "NOT MET (a" name~strip "is added then)"
  end
  /* dev18: when the X of a NAME is N the NAME is WORD: a change by itself */
  if s~abbrev("when the ") & s~pos(" i can ") == 0 & s~pos(" i cannot ") == 0 then do
    parse var s "when the " field " of " . name " is " rest
    at = rest~lastPos(" is ")
    if name \== "" & at > 0 then do
      value = rest~left(at - 1)~strip
      word = rest~substr(at + 4)~strip
      if value~wordPos("the") > 0 then value = value~subword(1, value~wordPos("the") - 1)
      cls = self~classNamed(c, name~strip)
      if cls == .nil then return "cannot be checked (no class '"name~strip"')"
      to = self~wordMeant(c, cls, word)
      if to == .nil then return "cannot be checked (no choice has the word '"word"')"
      field = field~strip
      op = "is"
      if value~word(1) == "over" | value~word(1) == "under" then do
        op = value~word(1)
        value = value~subword(2)
      end
      if \value~datatype("N") then do
        from = self~wordMeant(c, cls, value)
        if from == .nil then return "cannot be checked (I need a number or a choice word after 'is')"
        value = from[2]
      end
      if op == "over" then value = value + 1
      if op == "under" then value = value - 1
      state = self~startOf(cls, ranges, .directory~new)
      if \state~hasIndex(field) then return "cannot be checked (a" cls~name "has no number or choice called '"field"')"
      state[field] = value
      self~settle(cls~autos, state)
      if state[to[1]] = to[2] then return "met"
      return "NOT MET (the" to[1] "does not become" word "by itself)"
    end
  end
  /* a new NAME is WORD */
  parse var s "a new " name " is " word
  if word \== "" then do
    cls = self~classNamed(c, name~strip)
    if cls == .nil then return "cannot be checked (no class '"name~strip"')"
    at = self~wordMeant(c, cls, word~strip)
    if at == .nil then return "cannot be checked (no choice has the word '"word~strip"')"
    start = self~startOf(cls, ranges, .directory~new)
    if start~hasIndex(at[1]) then do
      if start[at[1]] = at[2] then return "met"
    end
    return "NOT MET (a new" cls~name "does not start with that)"
  end
  /* when ... i can | cannot SHORT it */
  if s~abbrev("when ") then do
    may = .true
    parse var s "when " cond " i can " short " it"
    if short == "" then do
      may = .false
      parse var s "when " cond " i cannot " short " it"
    end
    if short == "" then return "cannot be checked (I do not know this check)"
    fixed = .directory~new
    cond = cond~strip
    if cond~abbrev("the ") then do
      parse var cond "the " field " of " . name " is " how limit
      limit = limit~strip
      cls = self~classNamed(c, name~strip)
      if cls == .nil then return "cannot be checked (no class '"name~strip"')"
      if \ranges~hasIndex(field) | \limit~datatype("N") then return "cannot be checked (no value '"field"' with limits)"
      if how == "over" then fixed[field] = min(ranges[field]~high, limit + 1)
      else if how == "under" then fixed[field] = max(ranges[field]~low, limit - 1)
      else return "cannot be checked (I know 'is over' and 'is under')"
    end
    else do
      parse var cond . name " is " word
      cls = self~classNamed(c, name~strip)
      if cls == .nil then return "cannot be checked (no class '"name~strip"')"
      at = self~wordMeant(c, cls, word~strip)
      if at == .nil then return "cannot be checked (no choice has the word '"word~strip"')"
      fixed[at[1]] = at[2]
    end
    act = self~actionMeant(cls, short~strip)
    if act == .nil then return "cannot be checked (no action '"short~strip"')"
    can = self~canDo(cls, act, fixed, ranges)
    if can == may then return "met"
    if may then return "NOT MET ('"act~name"' is refused then)"
    return "NOT MET ('"act~name"' is allowed then)"
  end
  return "cannot be checked (I do not know this check)"

/* a value for row N of a test that the limits of the field accept */
::method sample
  use arg f, n, ranges
  if f~isDate == .true & n~datatype("W") then do
    /* dev58: a day that must not be before one that the clock gives */
    if f~late == .true then return "2999-06-0"n
    return "2026-06-0"n
  end
  if f~type == "text" then do
    value = f~name n
    low = 0
    high = 50
    if f~maxLen \== .nil then do
      low = f~minLen
      high = f~maxLen
    end
    if value~length > high then value = n~left(high, "a")
    if value~length < low then value = value~left(low, "a")
    return value
  end
  if ranges~hasIndex(f~name) then do
    v = ranges[f~name]
    value = v~low + n
    if value > v~high then value = v~high
    return value
  end
  return n

/* ---- values worked out from other values */

/* the formula in words, with brackets that show the order */
::method formulaText
  use arg comp
  out = ""
  do part over comp~parts
    one = ""
    if part~kind == "number" then one = part~value
    else do
      one = "the" part~name
      if part~via \== "" then one = one "of the" part~via
    end
    if part~percent \== "" then one = part~percent "percent of" one
    if part~op == "" then out = one
    else out = "("out part~op one")"
  end
  return out

/* the value of one operand in a state, or .nil when the state does not hold it */
::method operandValue
  use arg part, state, cls
  numeric digits 20
  if part~kind == "number" then value = part~value
  else do
    key = part~name
    if part~via \== "" then key = part~name "of the" part~via
    if state~hasIndex(key) then value = state[key]
    else do
      value = .nil
      do comp over cls~allComputed
        if comp~name == part~name & part~via == "" then value = self~evaluate(comp, state, cls)
      end
      if value == .nil then return .nil
    end
  end
  if part~percent \== "" then value = value * part~percent / 100
  return value

/* the value of a worked-out value in a state, or .nil */
::method evaluate
  use arg comp, state, cls
  numeric digits 20
  total = 0
  do part over comp~parts
    value = self~operandValue(part, state, cls)
    if value == .nil then return .nil
    select
      when part~op == "" then total = value
      when part~op == "plus" then total = total + value
      when part~op == "minus" then total = total - value
      when part~op == "times" then total = total * value
      otherwise do
        if value = 0 then return .nil
        total = total / value
      end
    end
  end
  if comp~round == "down" then return total~trunc(comp~places)
  return total~format(, comp~places)

/* ---- the clarify step */

/* the choice the reply gave for a point: 1 when there is no reply */
::method choice
  use arg key
  if \self~settled~hasIndex(key) then return 1
  reply = self~settled[key]
  if reply~datatype("W") then return reply
  return 1

/* one open point: a question, numbered choices, and the reply when there is one.
   Choice 1 is always what the engine does when nobody replies. */
::method point
  use arg c, text, key = "", choices = .nil, statementToo = .false
  if key == "" then do
    key = text
    choices = .array~of("accept this")
    statementToo = .true
  end
  pt = .directory~new
  pt~key = key
  pt~text = text
  pt~choices = choices
  pt~statementToo = statementToo
  pt~settled = .false
  pt~reply = ""
  pt~why = ""
  if self~settled~hasIndex(key) then do
    reply = self~settled[key]
    pt~reply = reply
    if reply~left(1) == "?" then do
      pt~reply = reply~substr(2)
      pt~why = "it is not the number of a choice, and not a statement in a known shape"
    end
    else if reply~datatype("W") then do
      if reply >= 1 & reply <= choices~items then pt~settled = .true
      else pt~why = "there is no choice" reply
    end
    else if statementToo then pt~settled = .true
    else pt~why = "the reply must be the number of a choice"
  end
  c~points~append(pt)
  c~open~append(text)

/* ---- answers to doubts, from the facts */
::method classNamed
  use arg c, name
  name = name~strip
  do lead over .array~of("a ", "an ", "the ")
    if name~abbrev(lead) then name = name~substr(lead~length + 1)
  end
  do cls over c~classes
    if cls~name == name then return cls
  end
  return .nil

/* the action a name means in a class: its short name, with or without the s of the plural */
::method actionOf
  use arg cls, name
  name = name~strip
  do lead over .array~of("a ", "an ", "the ")
    if name~abbrev(lead) then name = name~substr(lead~length + 1)
  end
  do k over self~chain(cls)
    do act over k~actions
      known = act~name~translate(" ", "_")
      if known == name | known"s" == name then return act
    end
  end
  return .nil

::method answer
  use arg asks, c
  can = "I can answer: 'Does a NAME permit ACTIONS?', 'What does a ACTION do in a NAME?', 'What does a NAME hold?'"
  /* does a NAME permit ACTIONS */
  parse var asks "does " who " permit " what
  if what \== "" then do
    cls = self~classNamed(c, who)
    if cls == .nil then return "I do not know the class '"who"'."
    act = self~actionOf(cls, what)
    if act == .nil then return "No. A" cls~name "has no action called '"what"'."
    if act~forbidden \== .nil then return "No. Line" act~forbidden~line "says: '" || act~forbidden~text || "'."
    return "Yes."
  end
  /* what does a NAME hold */
  who = ""
  if asks~right(5) == " hold" then parse var asks "what does " who " hold"
  if who \== "" then do
    cls = self~classNamed(c, who)
    if cls == .nil then return "I do not know the class '"who"'."
    out = "A" cls~name "holds:"
    sep = ""
    do f over cls~allFields
      out = out || sep f~name "("f~type
      if f~initial \== .nil then out = out", starts at" f~initial
      else out = out", given when it is made"
      out = out")"
      sep = ","
    end
    return out"."
  end
  /* what does a ACTION do [in a NAME] */
  parse var asks "what does " what " do" rest
  if what \== "" then do
    parse var rest " in " who
    found = .nil
    cls = .nil
    if who \== "" then do
      cls = self~classNamed(c, who)
      if cls == .nil then return "I do not know the class '"who"'."
      found = self~actionOf(cls, what)
    end
    else do k over c~classes
      if found == .nil then do
        found = self~actionOf(k, what)
        if found \== .nil then cls = k
      end
    end
    if found == .nil then return "I do not know the action '"what"'."
    return self~describe(found, cls)
  end
  return "I cannot answer this." can

/* one action in words: what it changes, in order, and every rule it is checked against */
::method describe
  use arg act, cls
  if act~forbidden \== .nil then return "In a" cls~name", '"act~name~translate(" ", "_")"' is always refused. Line" act~forbidden~line "says: '" || act~forbidden~text || "'."
  out = "In a" cls~name", '"act~name~translate(" ", "_")"'"
  if act~composite then return out "is an action on two things."
  sep = ":"
  do e over act~effects
    by = e~arg
    if e~arg == "due" then by = act~cond~operand "(only on a day before the" act~cond~date")"
    if e~arg == "fee" then by = "fee from its table of fees"
    if e~thing \== .nil & e~thing \== "" then out = out || sep "the" e~field "of" e~thing "goes up by the" by
    else if e~dir == "set" then out = out || sep "the" e~field "becomes" e~word
    else out = out || sep "the" e~field "goes" e~dir "by the" by
    sep = ";"
  end
  out = out"."
  if act~checks~items > 0 then do
    out = out "It is refused when a rule would be broken:"
    sep = ""
    do chk over act~checks
      out = out || sep chk~text
      sep = ";"
    end
    out = out"."
  end
  return out

/* the table of fees of an action: the action takes the fee as well, and pays it on */
::method fees
  use arg model, act, ranges, c
  bands = .array~new
  do f over model~firm("fee")
    if f~action == act~line then bands~append(f)
  end
  if bands~items == 0 then return
  field = ""
  do e over act~effects
    if field == "" & e~dir == "down" then field = e~field
  end
  if field == "" | act~args~items == 0 then do
    self~point(c, "The fee of '"act~name"' is not in the code: the action takes nothing from a value.")
    return
  end
  fee = .directory~new
  fee~arg = act~args[1]~name
  fee~field = field
  fee~places = 2
  if ranges~hasIndex(field) then fee~places = ranges[field]~places
  fee~bands = .array~new
  edge = 0
  do while bands~items > 0
    next = .nil
    do b over bands
      if b~from = edge then next = b
    end
    if next == .nil then leave
    bands~removeItem(next)
    band = .directory~new
    band~from = next~from
    band~fixed = next~fixed
    band~rate = next~percent / 100
    fee~bands~append(band)
    c~placed~append("line" next~line "('" || next~text || "') is in the fee of '"act~name"'.")
    if next~upTo == "" then leave
    edge = next~upTo
  end
  fee~to = ""
  do f over model~firm("feeto")
    if f~action == act~line then fee~to = f~thing
  end
  act~fee = fee
  e = .directory~new
  e~field = field
  e~dir = "down"
  e~arg = "fee"
  e~isField = .false
  e~thing = ""
  act~effects~append(e)
  if fee~to \== "" then do
    e = .directory~new
    e~field = field
    e~dir = "up"
    e~arg = "fee"
    e~isField = .false
    e~thing = fee~to
    act~effects~append(e)
  end
  else self~point(c, "Who gets the fee of '"act~name"'? Nobody said; it is taken and paid to nobody.")
  fee~round = "half up"
  if self~choice("rounding" act~name) == 2 then fee~round = "down"
  self~point(c, "How is the fee of '"act~name"' rounded to" fee~places "decimal places? Nobody said.", "rounding" act~name, .array~of("a half goes up: 1.655 is 1.66", "always down: 1.655 is 1.65"))

/* the fee for a value, from the table */
::method feeOf
  use arg fee, value
  chosen = fee~bands[1]
  do band over fee~bands
    if value >= band~from then chosen = band
  end
  if fee~round == "down" then return (chosen~fixed + value * chosen~rate)~trunc(fee~places)
  return (chosen~fixed + value * chosen~rate)~format(, fee~places)

/* the class and the classes it was made from, nearest first */
::method chain
  use arg cls
  out = .array~new
  do while cls \== .nil
    out~append(cls)
    cls = cls~parent
  end
  return out

::method findAction
  use arg cls, line
  do k over self~chain(cls)
    do act over k~actions
      if act~line == line then return act
    end
  end
  return .nil

/* the actions of a kind that are written again: they do more in it, a rule
   of the kind holds them, or the kind does not permit them */
::method kind
  use arg model, cls, ranges, types, summed, c
  lines = .array~new
  own = .array~new
  do act over cls~actions
    own~append(act~line)
  end
  do x over model~firm("extra")
    if x~cls == cls~name then do
      if \lines~hasItem(x~action) then lines~append(x~action)
    end
  end
  do x over model~firm("forbid")
    if x~cls == cls~name then do
      if \lines~hasItem(x~action) then lines~append(x~action)
    end
  end
  do r over model~firm("rule")
    if r~cls \== cls~name then iterate
    do k over self~chain(cls~parent)
      do from over k~actions
        if from~composite then iterate
        do e over from~effects
          if e~field == r~field then do
            if \lines~hasItem(from~line) then lines~append(from~line)
          end
        end
      end
    end
  end
  do line over lines
    if own~hasItem(line) then iterate
    from = self~findAction(cls~parent, line)
    if from == .nil then iterate
    act = .directory~new
    act~name = from~name
    act~phrase = from~phrase
    act~line = from~line
    act~composite = .false
    act~override = .true
    act~args = from~args
    act~fee = from~fee
    act~steps = .array~new
    act~effects = .array~new
    act~days = .array~new
    act~checks = .array~new
    do x over model~firm("forbid")
      if x~cls == cls~name & x~action == line then do
        act~forbidden = x
        c~placed~append("line" x~line "('" || x~text || "'): '"act~name"' of '"cls~name"' is always refused.")
      end
    end
    if act~forbidden == .nil then do
      do e over from~effects
        act~effects~append(e)
      end
      do x over model~firm("extra")
        if x~cls \== cls~name | x~action \== line then iterate
        e = .directory~new
        e~field = x~field
        e~dir = x~dir
        e~arg = x~operand
        e~isField = .true
        e~thing = x~thing
        /* only before a date: the action works out what is due, then takes that */
        if x~when \== .nil & x~when \== "" then do
          if act~cond == .nil then do
            act~cond = .directory~new
            act~cond~date = x~when
            act~cond~operand = x~operand
            act~cond~given = (self~choice("day" act~name "of" cls~name) == 2)
            self~point(c, "What day is it in '"act~name"' of '"cls~name"'? Nobody said. A date is kept as a number, year month day: 20270630.", "day" act~name "of" cls~name, .array~of("the day of the clock, unless the caller gives a day", "the caller must always give the day"))
            if types[x~when] \== "date" then self~point(c, "Is '" || x~when || "' a date? Nobody said so; it is compared as one.")
          end
          if act~cond~date == x~when & act~cond~operand == x~operand then do
            e~arg = "due"
            e~isField = .false
            e~cond = .true
          end
          else self~point(c, "line" x~line || ": one action can have one 'before the DATE' value; this one is taken every day.")
        end
        e~via = ""
        e~line = x~line
        act~effects~append(e)
        c~placed~append("line" x~line "('" || x~text || "') is in '"act~name"' of '"cls~name"'.")
      end
    end
    cls~actions~append(act)
  end

/* all the checks of one action, from the facts */
::method recheck
  use arg model, cls, act, ranges, c
  checks = .array~new
  act~checks = checks
  if act~composite then do
    do r over model~firm("argrule")
      do arg1 over act~args
        if arg1~name == r~arg then checks~append(self~check("least", r, cls, act, c))
      end
    end
    return
  end
  if act~forbidden \== .nil then do
    chk = .directory~new
    chk~kind = "never"
    chk~text = act~forbidden~plain
    chk~line = act~forbidden~line
    checks~append(chk)
    return
  end
  do r over model~firm("argrule")
    do arg1 over act~args
      if arg1~name == r~arg then checks~append(self~check("least", r, cls, act, c))
    end
  end
  do arg1 over act~args
    if ranges~hasIndex(arg1~name) then do
      v = ranges[arg1~name]
      chk = .directory~new
      chk~kind = "argrange"
      chk~arg = arg1~name
      chk~low = v~low
      chk~high = v~high
      chk~text = v~text
      chk~line = v~line
      checks~append(chk)
      checks~append(self~placesCheck(arg1~name, v))
      c~placed~append("line" v~line "('" || v~said || "') is checked in '"act~name"' of '"cls~name"'.")
    end
  end
  do r over model~firm("actrule")
    if r~action \== act~line then iterate
    chk = .directory~new
    chk~kind = "argfield"
    chk~arg = r~arg
    chk~field = r~field
    chk~text = r~plain
    chk~line = r~line
    checks~append(chk)
    c~placed~append("line" r~line "('" || r~text || "') is checked in '"act~name"' of '"cls~name"'.")
  end
  fields = .array~new
  do e over act~effects
    if e~dir == "set" then iterate
    if e~thing \== .nil then do
      if e~thing \== "" then iterate
    end
    if \fields~hasItem(e~field"."e~dir) then fields~append(e~field"."e~dir)
  end
  do key over fields
    parse var key field "." dir
    terms = .array~new
    do e over act~effects
    if e~dir == "set" then iterate
      if e~thing \== .nil then do
        if e~thing \== "" then iterate
      end
      if e~field == field & e~dir == dir then do
        t = .directory~new
        t~name = e~arg
        t~isField = (e~isField == .true)
        terms~append(t)
      end
    end
    if ranges~hasIndex(field) then do
      v = ranges[field]
      chk = .directory~new
      chk~kind = "limit"
      chk~field = field
      chk~dir = dir
      chk~terms = terms
      chk~arg = terms[1]~name
      chk~limit = v~high
      if dir == "down" then chk~limit = v~low
      chk~places = v~places
      chk~text = v~text
      chk~line = v~line
      checks~append(chk)
      c~placed~append("line" v~line "('" || v~said || "') is checked in '"act~name"' of '"cls~name"'.")
    end
    do k over self~chain(cls)
      do r over model~firm("rule")
        if r~cls \== k~name | r~field \== field then iterate
        if (r~dir == "under" & dir == "down") | (r~dir == "over" & dir == "up") then do
          chk = .directory~new
          chk~field = field
          chk~terms = terms
          chk~arg = terms[1]~name
          chk~text = r~plain
          chk~line = r~line
          if r~number \== .nil then do
            chk~kind = "limit"
            chk~dir = dir
            chk~limit = r~number
            if ranges~hasIndex(field) then chk~places = ranges[field]~places
          end
          else do
            chk~kind = "bound"
            chk~dir = r~dir
            chk~bound = r~bound
            /* "the X of the OTHER": the X of the thing that backs this one */
            if r~bound~pos(" of the ") > 0 then do
              parse value r~bound with far " of the " via
              holder = .nil
              do kk over self~chain(cls)
                do f over kk~fields
                  if f~name == via & f~ofCls \== .nil then holder = f
                end
              end
              if holder == .nil then self~point(c, "Line" r~line": what is '"via"' in '"r~bound"'? Say 'A" cls~name "is backed by a" via".' first.")
              else do
                chk~via = via
                chk~far = far
              end
            end
          end
          checks~append(chk)
          c~placed~append("line" r~line "('" || r~text || "') is checked in '"act~name"' of '"cls~name"'.")
        end
      end
    end
  end

  /* what the thing must be like before the action */
  do r over model~firm("staterule")
    if r~action \== act~line then iterate
    chk = .directory~new
    chk~kind = "state"
    chk~field = r~field
    chk~op = r~op
    chk~value = r~value
    chk~text = r~plain
    chk~line = r~line
    chk~terms = .array~new
    if r~op == "full" | r~op == "bare" then do
      fits = .false
      do f over cls~allFields
        if f~name == r~field & f~type == "text" then fits = .true
      end
      if \fits then do
        self~point(c, "Line" r~line": the" r~field "of a" cls~name "is no text and no day, so it is never empty. The line is left out of the code.")
        iterate
      end
      checks~insert(chk, .nil)
      c~usesEmpty = .true
    end
    else checks~append(chk)
    c~placed~append("line" r~line "('" || r~text || "') is checked in '"act~name"' of '"cls~name"', before anything changes.")
  end

/* dev28: "with N decimal places" is a rule too: a value with more is refused */
::method placesCheck
  use arg name, v
  chk = .directory~new
  chk~kind = "places"
  chk~arg = name
  chk~places = v~places
  unit = "places"
  if v~places == 1 then unit = "place"
  chk~text = "the" name "must be a number with at most" v~places "decimal" unit
  chk~line = v~line
  return chk

::method check
  use arg kind, r, cls, act, c
  chk = .directory~new
  chk~kind = kind
  chk~arg = r~arg
  chk~least = r~least
  chk~text = r~plain
  chk~line = r~line
  c~placed~append("line" r~line "('" || r~text || "') is checked in '"act~name"' of '"cls~name"'.")
  return chk

/* dev51: what an action does for every thing of a thing must be done once.  When
   nothing refuses the action a second time, the word it gives does: an order
   that is cancelled cannot be cancelled. */
::method onlyOnce
  use arg model
  out = .array~new
  do wf over model~firm("eachact")
    do a over model~firm("action")
      if a~cls \== wf~cls | (a~name \== wf~on~translate("_", " ") & a~phrase \== wf~on) then iterate
      done = .false
      set = .nil
      do e over a~effects
        if e~dir \== "set" then iterate
        if e~thing \== .nil then if e~thing \== "" then iterate
        set = e
        do r over model~firm("staterule")
          if r~action \== a~line | r~field \== e~field then iterate
          if r~op == "not" & r~value = e~value then done = .true
          if r~op == "is" & r~value \= e~value then done = .true
        end
      end
      if done | set == .nil then iterate
      r = model~add("staterule", wf~line, wf~text, "firm")
      r~action = a~line
      r~field = set~field
      r~op = "not"
      r~value = set~value
      r~word = set~word
      r~plain = "in a" wf~on "the" set~field "must not be" set~word
      out~append("line" wf~line "('"wf~text"') gives: a" wf~on "is refused when the" set~field "is" set~word "already, so that it happens once. Nobody said it.")
    end
  end
  return out

/* dev51: an action of a thing that does an action on what each of its parts
   belongs to too: a cancelled order puts its products back */
::method eachAct
  use arg c, wf, ranges
  owner = .nil
  kid = .nil
  do lst over c~lists
    if lst~cls~name == wf~cls then owner = lst
    if lst~cls~name == wf~part then kid = lst
  end
  if owner == .nil | kid == .nil then return
  ownSlot = 0
  slot = 0
  do k = 1 to kid~owners~items
    if kid~owners[k] == owner then ownSlot = k
    if kid~owners[k]~cls~name == wf~thing then slot = k
  end
  if ownSlot == 0 | slot == 0 | slot == ownSlot then do
    self~point(c, "Line" wf~line": a" wf~part "must belong to a" wf~cls "and to a" wf~thing". The line is left out of the code.")
    return
  end
  w = .directory~new
  w~kid = kid
  w~ownSlot = ownSlot
  w~slot = slot
  w~owner = kid~owners[slot]
  w~on = .nil
  w~act = .nil
  do a over owner~actions
    if a~name == wf~on~translate("_", " ") | a~phrase == wf~on then w~on = a
  end
  do a over w~owner~actions
    if a~name == wf~short~translate("_", " ") | a~phrase == wf~short then w~act = a
  end
  do pair over .array~of(.array~of(w~on, wf~cls, wf~on), .array~of(w~act, wf~thing, wf~short))
    if pair[1] \== .nil then iterate
    self~point(c, "Line" wf~line": a" pair[2] "has no action called '"pair[3]"' that the list can do. The line is left out of the code.")
    return
  end
  w~kind = "none"
  w~value = ""
  w~field = .nil
  w~text = wf~plain
  w~line = wf~line
  if w~act~args~items > 0 then do
    w~kind = wf~withKind
    if w~kind == "number" then w~value = wf~with
    if w~kind == "field" then do f over kid~given
      if f~name == wf~with & f~type \== "text" then w~field = f
    end
    if w~kind == "" | (w~kind == "field" & w~field == .nil) then do
      self~point(c, "Line" wf~line": '"wf~short"' is given a number. Say '... of each" wf~part "with the X', the X a number of the" wf~part", or '... with NUMBER'. The line is left out of the code.")
      return
    end
  end
  else if wf~withKind \== "" then self~point(c, "Line" wf~line": '"w~act~name"' is given nothing, so 'with" wf~with"' is left out.")
  if \kid~fresh~hasItem(slot) then kid~fresh~append(slot)
  /* for the test: how the thing must stand so that the action is done, and what
     the other thing holds after a part was added and the action was done */
  w~sets = .directory~new
  state = self~startOf(owner~cls, ranges, .directory~new)
  g = 0
  do f over owner~given
    g = g + 1
    if f~type \== "text" then state[f~name] = owner~rows[1][g]
  end
  do name over kid~ownerSets[ownSlot]~allIndexes
    state[name] = kid~ownerSets[ownSlot][name]
  end
  do chk over w~on~checks
    if chk~kind \== "state" then iterate
    if state~hasIndex(chk~field) then if self~accepts(chk, state[chk~field]) then iterate
    do v over self~valuesOf(c, ranges, chk~field)
      fits = .true
      do other over w~on~checks
        if other~kind == "state" & other~field == chk~field then if \self~accepts(other, v) then fits = .false
      end
      if \fits | \self~canBecome(owner~cls, chk~field, v) then iterate
      w~sets[chk~field] = v
      state[chk~field] = v
      leave
    end
  end
  value = 1
  if w~on~args~items == 1 then do
    an = w~on~args[1]
    if \an~isA(.String) then an = an~name
    if ranges~hasIndex(an) then value = max(1, ranges[an]~low)
  end
  w~given = value
  if self~happens(w~on, state, value) then do
    self~point(c, "Line" w~line": no" wf~cls "can come to '"w~on~name"', so nothing would be done. The line is left out of the code.")
    return
  end
  w~twice = self~happens(w~on, state~copy, value)
  if \w~twice then self~point(c, "Line" w~line": nothing refuses a second '"w~on~name"', so '"w~act~name"' would be done twice. Say what the" wf~cls "must be like: 'In a" w~on~name "the X must not be ...'.")
  state = self~startOf(w~owner~cls, ranges, .directory~new)
  g = 0
  do f over w~owner~given
    g = g + 1
    if f~type \== "text" then state[f~name] = w~owner~rows[1][g]
  end
  do name over kid~ownerSets[slot]~allIndexes
    state[name] = kid~ownerSets[slot][name]
  end
  do a over kid~addActs
    if a~slot == slot then self~happens(a~act, state, self~actValue(kid, a))
  end
  if self~happens(w~act, state, self~actValue(kid, w)) then do
    self~point(c, "Line" w~line": '"w~act~name"' is refused for a" wf~part "that was just added. Look at the rules of '"w~act~name"'. The line is left out of the code.")
    return
  end
  w~expect = .directory~new
  w~top = .nil
  do e over w~act~effects
    if e~thing \== .nil & e~thing \== "" then iterate
    if state~hasIndex(e~field) then w~expect[e~field] = state[e~field]
    if e~dir == "up" & ranges~hasIndex(e~field) then w~top = .array~of(e~field, ranges[e~field]~high)
  end
  owner~eachActs~append(w)
  c~placed~append("line" wf~line "('" || wf~text || "') gives: '"w~on~name"' of a" wf~cls "does '"w~act~name"' for each of its" kid~plural", with the rules of that action; when one is refused, nothing is done and the" wf~cls "stays as it was.")

/* what the facts say one call does: .true when it is refused; else the state is changed */
::method happens
  use arg act, state, value, world = .nil, today = 0
  fee = 0
  due = 0
  if act~cond \== .nil then do
    if today < state[act~cond~date] then due = state[act~cond~operand]
  end
  if act~fee \== .nil then fee = self~feeOf(act~fee, value)
  do chk over act~checks
    select
      when chk~kind == "never" then return .true
      when chk~kind == "least" then do
        if value <= chk~least then return .true
      end
      when chk~kind == "argrange" then do
        if value < chk~low | value > chk~high then return .true
      end
      when chk~kind == "places" then do
        if value~trunc(chk~places) \= value then return .true
      end
      when chk~kind == "argfield" then do
        if value > state[chk~field] then return .true
      end
      when chk~kind == "state" then do
        if chk~op == "full" | chk~op == "bare" then do
          now = "typed"
          if state~hasIndex(chk~field) then now = state[chk~field]
          if (chk~op == "full") == (now == "empty") then return .true
          iterate
        end
        if \state~hasIndex(chk~field) then iterate
        now = state[chk~field]
        if chk~op == "is" & now \= chk~value then return .true
        if chk~op == "not" & now = chk~value then return .true
        if chk~op == "over" & now > chk~value then return .true
        if chk~op == "under" & now < chk~value then return .true
      end
      otherwise do
        total = 0
        do t over chk~terms
          if t~isField then total = total + state[t~name]
          else if t~name == "fee" then total = total + fee
          else if t~name == "due" then total = total + due
          else total = total + value
        end
        most = chk~limit
        if chk~kind == "bound" then most = state[chk~bound]
        if chk~dir == "down" | chk~dir == "under" then do
          if state[chk~field] - total < most then return .true
        end
        else if state[chk~field] + total > most then return .true
      end
    end
  end
  /* another thing first: if it refuses, nothing here has changed */
  do e over act~effects
    if e~thing == .nil | e~thing == "" then iterate
    if world == .nil then iterate
    if \world~hasIndex(e~thing) then iterate
    operand = value
    if e~isField == .true then operand = state[e~arg]
    else if e~arg == "fee" then operand = fee
    else if e~arg == "due" then operand = due
    /* nothing due: nothing is paid */
    if e~cond == .true & operand = 0 then iterate
    other = world[e~thing]
    if self~happens(other~via, other~state, operand) then return .true
  end
  do e over act~effects
    if e~thing \== .nil & e~thing \== "" then iterate
    operand = value
    if e~isField == .true then operand = state[e~arg]
    else if e~arg == "fee" then operand = fee
    else if e~arg == "due" then operand = due
    if e~dir == "set" then state[e~field] = e~value
    else if e~dir == "down" then state[e~field] = state[e~field] - operand
    else state[e~field] = state[e~field] + operand
  end
  if act~days \== .nil then do d over act~days
    state[d~field] = d~word
  end
  if act~autos \== .nil then self~settle(act~autos, state)
  return .false

/* dev18: what changes by itself, in the order it was said; once more for
   each change, so that one change can set off the next */
::method settle
  use arg autos, state
  fired = .false
  do autos~items
    moved = .false
    do a over autos
      if \state~hasIndex(a~field) | \state~hasIndex(a~target) then iterate
      now = state[a~field]
      hit = (a~op == "is" & now = a~value) | (a~op == "over" & now > a~value) | (a~op == "under" & now < a~value)
      if hit & state[a~target] \= a~tvalue then do
        state[a~target] = a~tvalue
        moved = .true
        fired = .true
      end
    end
    if \moved then leave
  end
  return fired

/* dev20: a day (2027-01-02) and a number of days later, by the calendar */
::method dayPlus
  use arg day, days
  return .DateTime~fromIsoDate(day"T00:00:00.000000")~addDays(days)~isoDate~left(10)

/* .true when the value passes a rule of a new thing */
::method accepts
  use arg r, v
  if r~op == "full" | r~op == "bare" then return .true
  if r~op == "is" then return v = r~value
  if r~op == "not" then return v \= r~value
  if r~op == "over" then return v <= r~value
  return v >= r~value

/* dev54: a rule that compares two of the things that a new thing belongs to */
::method partner
  use arg c, child, r, nf
  k = 0
  r~partner = .nil
  do own over child~owners
    k = k + 1
    if own~cls~name == nf~owner2 then r~partner = k
  end
  /* dev55: or the new thing itself: the kind of the room must be the room need of the session */
  if nf~owner2 == child~cls~name then r~partner = 0
  if r~partner == .nil | r~partner == r~slot then do
    self~point(c, "Line" nf~line": a" nf~cls "must belong to a" nf~owner "and to a" nf~owner2 "for this rule. The rule is left out of the code.")
    return .false
  end
  held = .nil
  if r~partner > 0 then do f over child~owners[r~partner]~columns
    if f~name == nf~field2 & f~type \== "text" then held = f
  end
  else do f over child~given
    if f~name == nf~field2 & f~type \== "text" then held = f
  end
  if held == .nil & r~partner == 0 then do
    self~point(c, "Line" nf~line": a" nf~owner2 "is given no number or choice called '"nf~field2"' when it is added. The rule is left out of the code.")
    return .false
  end
  if held == .nil then do
    self~point(c, "Line" nf~line": a" nf~owner2 "of the list has no number or choice called '"nf~field2"'. The rule is left out of the code.")
    return .false
  end
  early = c~choicesEarly
  words = ""
  if early~hasIndex(r~field) then words = early[r~field]~toString("L", "/")
  words2 = ""
  if early~hasIndex(nf~field2) then words2 = early[nf~field2]~toString("L", "/")
  if words \== words2 then do
    self~point(c, "Line" nf~line": the" r~field "and the" nf~field2 "do not have the same words in the same order, so they cannot be compared. The rule is left out of the code.")
    return .false
  end
  r~partnerField = nf~field2
  return .true

/* for a test: a value of each that the rule accepts, and one that it refuses */
::method pair
  use arg c, lst, ranges, r
  sets = lst~ownerSets
  tries = self~valuesOf(c, ranges, r~field)
  others = self~valuesOf(c, ranges, r~partnerField)
  if r~partner > 0 then if sets[r~partner]~hasIndex(r~partnerField) then others = .array~of(sets[r~partner][r~partnerField])
  r~breaks = .nil
  do strict over .array~of(.true, .false)
    do p over others
      r~value = p
      near = tries~copy
      if \c~choicesEarly~hasIndex(r~field) & ranges~hasIndex(r~field) then do v over .array~of(p, p - 1, p + 1)
        if v >= ranges[r~field]~low & v <= ranges[r~field]~high then near~append(v)
      end
      good = .nil
      breaks = .nil
      do v over near
        if self~accepts(r, v) & self~fitsOthers(lst, r, v) & good == .nil then good = v
        if \self~accepts(r, v) & (\strict | self~fitsOthers(lst, r, v)) & breaks == .nil then breaks = v
      end
      if good == .nil | breaks == .nil then iterate
      sets[r~slot][r~field] = good
      if r~partner > 0 then sets[r~partner][r~partnerField] = p
      else do
        /* every thing of the test needs the same, so that one room will do */
        g = 0
        do f over lst~given
          g = g + 1
          if f~name == r~partnerField then do row over lst~rows
            row[g] = p
          end
        end
      end
      r~breaks = breaks
      /* dev66: and a value of the thing itself that breaks it, for a change */
      r~mine = .nil
      if r~partner == 0 then do q over self~valuesOf(c, ranges, r~partnerField)
        r~value = q
        if \self~accepts(r, good) & r~mine == .nil then r~mine = q
      end
      r~value = p
      return
    end
  end
  self~point(c, "Line" r~line": no pair of values fits this rule and the others of a new" lst~cls~name", so no test of it was made.")

::method fitsOthers
  use arg lst, r, v
  do other over lst~newRules
    if other~slot \== r~slot | other~field \== r~field | other~partner \== .nil then iterate
    if \self~accepts(other, v) then return .false
  end
  return .true

/* dev56: the rules with a condition, each with its two values found */
::method whenRules
  use arg c, model
  do f over model~firm("whenrule")
    lst = .nil
    do one over c~lists
      if one~cls~name == f~cls then lst = one
    end
    if lst == .nil then iterate
    r = .directory~new
    bad = ""
    r~conds = .array~new
    do n = 0 to f~conds~items
      whose = f~owner
      field = f~field
      if n > 0 then do
        whose = f~conds[n]~owner
        field = f~conds[n]~field
      end
      slot = -1
      if whose == f~cls then slot = 0
      else do k = 1 to lst~owners~items
        if lst~owners[k]~cls~name == whose then slot = k
      end
      if slot < 0 then do
        bad = "a" f~cls "does not belong to a" whose". Say 'A" f~cls "belongs to a" whose".' first."
        leave
      end
      columns = lst~columns
      if slot > 0 then columns = lst~owners[slot]~columns
      held = .false
      do g over columns
        if g~name == field & g~type \== "text" then held = .true
      end
      if \held then do
        bad = "a" whose "of the list has no number or choice called '"field"'."
        leave
      end
      if n == 0 then do
        r~slot = slot
        r~field = field
      end
      else do
        one = .directory~new
        one~slot = slot
        one~field = field
        one~cop = f~conds[n]~cop
        one~cvalue = f~conds[n]~cvalue
        r~conds~append(one)
      end
    end
    if bad \== "" then do
      self~point(c, "Line" f~line":" bad "The rule is left out of the code.")
      iterate
    end
    same = .false
    do one over r~conds
      if r~slot == one~slot & r~field == one~field then same = .true
    end
    if same then do
      self~point(c, "Line" f~line": the rule and its condition are about the same value. The rule is left out of the code.")
      iterate
    end
    r~op = f~op
    r~values = f~values
    r~text = f~plain
    r~line = f~line
    lst~whenRules~append(r)
    c~placed~append("line" f~line "('"f~text"') is checked when a" f~cls "is added, before anything is kept.")
  end

/* does a rule with a condition hold for these values? */
::method whenHolds
  use strict arg r, left, condition
  if \self~whenAsked(r, condition) then return .true
  select case r~op
    when "is" then return self~among(r~values, left)
    when "not" then return \self~among(r~values, left)
    when "over" then return left <= r~values[1]
    otherwise return left >= r~values[1]
  end

::method whenAsked
  use strict arg r, conditions
  do i = 1 to r~conds~items
    one = r~conds[i]
    value = conditions[i]
    select case one~cop
      when "is" then yes = (value = one~cvalue)
      when "not" then yes = (value \= one~cvalue)
      when "over" then yes = (value > one~cvalue)
      otherwise yes = (value < one~cvalue)
    end
    if \yes then return .false
  end
  return .true

/* the value a rule is about, and those that its conditions read: (slot, field) */
::method whenSides
  use strict arg r
  out = .array~of(.array~of(r~slot, r~field))
  do one over r~conds
    out~append(.array~of(one~slot, one~field))
  end
  return out

::method among
  use strict arg values, one
  do v over values
    if v = one then return .true
  end
  return .false

/* for the tests: values for which every rule holds, and for each rule values for
   which it alone is asked and kept, and asked and broken */
::method whenValues
  use arg c, lst, ranges
  keys = .array~new
  do r over lst~whenRules
    do side over self~whenSides(r)
      new = .true
      do k over keys
        if k[1] == side[1] & k[2] == side[2] then new = .false
      end
      if new then keys~append(side)
    end
  end
  domains = .array~new
  freer = .array~new
  do k over keys
    tries = self~valuesOf(c, ranges, k[2])~copy
    do r over lst~whenRules
      near = .array~new
      do one over r~conds
        if one~slot == k[1] & one~field == k[2] then near~appendAll(.array~of(one~cvalue - 1, one~cvalue, one~cvalue + 1))
      end
      if r~slot == k[1] & r~field == k[2] then near~appendAll(.array~of(r~values[1] - 1, r~values[1], r~values[1] + 1))
      if \c~choicesEarly~hasIndex(k[2]) & ranges~hasIndex(k[2]) then do v over near
        if v >= ranges[k[2]]~low & v <= ranges[k[2]]~high & \self~among(tries, v) then tries~append(v)
      end
    end
    fixed = .nil
    if k[1] > 0 then do
      if lst~ownerSets[k[1]]~hasIndex(k[2]) then fixed = lst~ownerSets[k[1]][k[2]]
    end
    else do
      g = 0
      typed = .false
      do f over lst~given
        g = g + 1
        if f~name == k[2] then do
          typed = .true
          do nr over lst~newRules
            if nr~partner == 0 & nr~partnerField == k[2] then fixed = lst~rows[1][g]
          end
        end
      end
      if \typed then do f over lst~columns
        if f~name == k[2] then fixed = f~initial
      end
    end
    good = .array~new
    do v over tries
      if k[1] > 0 then do
        probe = .directory~new
        probe~slot = k[1]
        probe~field = k[2]
        if \self~fitsOthers(lst, probe, v) then iterate
      end
      good~append(v)
    end
    /* dev66: a value that the test of another rule settled can be another one in the
       test of this rule, when every other rule still accepts it */
    free = .array~new
    do v over good
      if self~fitsPairs(lst, k, v) then free~append(v)
    end
    /* what a new thing starts with is not typed, so a test cannot give another */
    if k[1] == 0 then if \typed then free = .array~of(fixed)
    freer~append(free)
    if fixed \== .nil then do
      k~append(.true)
      good = .array~of(fixed)
    end
    else k~append(.false)
    domains~append(good)
  end
  plain = self~whenSearch(lst, keys, domains, .nil, .true)
  if plain == .nil then do
    self~point(c, "No" lst~cls~name "can ever be added: the rules with a condition cannot all hold at once with the others. The list is left out of the code.")
    lst~ok = .false
    return
  end
  do r over lst~whenRules
    r~keys = keys
    /* a value that another rule of the list needs may differ in this one test */
    r~kept = self~whenSearch(lst, keys, domains, r, .true)
    r~broken = self~whenSearch(lst, keys, domains, r, .false)
    if r~kept == .nil then r~kept = self~whenSearch(lst, keys, freer, r, .true)
    if r~broken == .nil then r~broken = self~whenSearch(lst, keys, freer, r, .false)
    if r~kept == .nil | r~broken == .nil then self~point(c, "Line" r~line": with the other rules this one never comes into play, so no test of it was made.")
  end
  do i = 1 to keys~items
    if keys[i][3] then iterate
    if keys[i][1] > 0 then lst~ownerSets[keys[i][1]][keys[i][2]] = plain[i]
    else do
      g = 0
      do f over lst~given
        g = g + 1
        if f~name == keys[i][2] then do row over lst~rows
          row[g] = plain[i]
        end
      end
    end
  end

/* dev66: does a value fit the rules that compare it with another, as the tests have that other? */
::method fitsPairs
  use strict arg lst, k, v
  do nr over lst~newRules
    if nr~partner == .nil then iterate
    if nr~breaks == .nil then iterate
    if nr~slot == k[1] & nr~field == k[2] then if \self~accepts(nr, v) then return .false
    if nr~partner == k[1] & nr~partnerField == k[2] then do
      if \lst~ownerSets[nr~slot]~hasIndex(nr~field) then iterate
      was = nr~value
      nr~value = v
      fits = self~accepts(nr, lst~ownerSets[nr~slot][nr~field])
      nr~value = was
      if \fits then return .false
    end
  end
  return .true

/* the first values for which all rules hold; with one: it is asked, and holds or not */
::method whenSearch
  use strict arg lst, keys, domains, one, holds
  at = .array~new(keys~items)
  do i = 1 to keys~items
    if domains[i]~items == 0 then return .nil
    at[i] = 1
  end
  do 20000
    values = .array~new(keys~items)
    do i = 1 to keys~items
      values[i] = domains[i][at[i]]
    end
    fits = .true
    do r over lst~whenRules while fits
      left = .nil
      condition = .array~new(r~conds~items)
      do i = 1 to keys~items
        if keys[i][1] == r~slot & keys[i][2] == r~field then left = values[i]
        do j = 1 to r~conds~items
          if keys[i][1] == r~conds[j]~slot & keys[i][2] == r~conds[j]~field then condition[j] = values[i]
        end
      end
      now = self~whenHolds(r, left, condition)
      if r == one then fits = (self~whenAsked(r, condition) & now == holds)
      else fits = now
    end
    if fits then return values
    i = 1
    do while i <= keys~items
      at[i] = at[i] + 1
      if at[i] <= domains[i]~items then leave
      at[i] = 1
      i = i + 1
    end
    if i > keys~items then return .nil
  end
  return .nil

/* dev55: a lesson whose teacher went on leave is marked; asked for by Meta AI */
::method awayMarks
  use arg c, model
  do f over model~firm("awaymark")
    do lst over c~lists
      if lst~cls~name \== f~cls then iterate
      slot = 0
      k = 0
      do own over lst~owners
        k = k + 1
        if own~cls~name == f~owner then slot = k
      end
      if slot == 0 then do
        self~point(c, "Line" f~line": a" f~cls "does not belong to a" f~owner". Say 'A" f~cls "belongs to a" f~owner".' first. The line is left out of the code.")
        iterate
      end
      held = .nil
      do g over lst~owners[slot]~columns
        if g~name == f~field & g~type \== "text" then held = g
      end
      if held == .nil then do
        self~point(c, "Line" f~line": a" f~owner "of the list has no number or choice called '"f~field"'. The line is left out of the code.")
        iterate
      end
      m = .directory~new
      m~slot = slot
      m~field = f~field
      m~op = f~op
      m~value = f~value
      m~text = f~text
      m~words = f~owner~left(1)~upper || f~owner~substr(2)":" f~op~changestr("is", "")~strip f~word
      m~words = m~words~space
      lst~awayMarks~append(m)
      c~placed~append("line" f~line "('"f~text"') gives: a mark with the words '"m~words"' beside each" f~cls "that is not closed.")
    end
  end

/* dev54: "may have several" about what no rule counts */
::method freeSlots
  use arg c, model
  do n over model~firm("noclash")
    do name over n~kids
      hit = .false
      said = .false
      do lst over c~lists
        if lst~plural \== name then iterate
        do own over lst~owners
          if own~cls~name == n~who then hit = .true
        end
        do clash over lst~clashes
          if clash~who~cls~name == n~who & clash~slot~cls~name == n~slot then said = .true
        end
      end
      if \hit then self~point(c, "Line" n~line": there is no list of" name "that belongs to a" n~who". The line changes nothing.")
      else if said then self~point(c, "Line" n~line": another sentence says that a" n~who "cannot have two" name "in the same" n~slot". That one is kept.")
      else c~placed~append("line" n~line "('"n~text"') gives:" name "do not count when two in the same" n~slot "are looked for.")
    end
  end

/* dev54: nobody is in two places at once.  The rule is for every list that is
   named, and it counts over all of them; a list of the same people and the same
   slots that is not named is asked about, and counted until somebody says no. */
::method clashes
  use arg c, model
  do f over model~firm("clash")
    kids = .array~new
    who = .nil
    slot = .nil
    rest = .array~new
    bad = ""
    do lst over c~lists
      if lst~cls~name == f~who then who = lst
      if lst~cls~name == f~slot then slot = lst
    end
    if who == .nil | slot == .nil then iterate
    do lst over c~lists
      both = lst~owners~hasItem(who) & lst~owners~hasItem(slot)
      if f~kids~hasItem(lst~cls~name) then do
        if both then kids~append(lst)
        else bad = lst~cls~name
      end
      else if both then do
        free = .false
        do n over model~firm("noclash")
          if n~who == f~who & n~slot == f~slot & n~kids~hasItem(lst~plural) then free = .true
        end
        if \free then rest~append(lst)
      end
    end
    if bad \== "" then do
      /* dev55: said the wrong way round: a session cannot have two slots in the same room */
      hint = ""
      do lst over c~lists
        if lst~cls~name \== bad then iterate
        if who~owners~hasItem(lst) & who~owners~hasItem(slot) then hint = "Did you mean 'A" slot~cls~name "cannot have two" who~plural "in the same" bad".'? "
      end
      self~point(c, "Line" f~line": a" bad "must belong to a" f~who "and to a" f~slot "for this rule." hint"The line is left out of the code.")
      iterate
    end
    if rest~items > 0 then do
      names = .array~new
      do lst over rest
        names~append(lst~plural)
      end
      key = "clash" f~who f~slot f~line
      said = "the" names~toString("L", ", the ")
      self~point(c, "A" f~who "cannot have two" f~kids[1]"s in the same" f~slot":" said "have a" f~who "and a" f~slot "too. Do they count as well? Nobody said.", key, .array~of("yes: one of all of them", "no: only what was named"))
      if self~choice(key) \== 2 then kids~appendAll(rest)
    end
    names = .array~new
    do lst over kids
      names~append(lst~plural)
    end
    do lst over kids
      clash = .directory~new
      clash~who = who
      clash~slot = slot
      clash~whoAt = lst~owners~index(who)
      clash~slotAt = lst~owners~index(slot)
      clash~kids = kids
      clash~names = names~toString("L", ", ")
      clash~text = f~plain
      clash~line = f~line
      lst~clashes~append(clash)
      lst~asked = .true
      do at over .array~of(clash~whoAt, clash~slotAt)
        if \lst~fresh~hasItem(at) then lst~fresh~append(at)
      end
    end
    c~placed~append("line" f~line "('"f~text"') is checked when one of these is added, over all of them:" names~toString("L", ", ")". What is closed does not count.")
  end

/* the values a number or choice can take, for a test: each one when they
   are few, else the ends and their neighbours */
::method valuesOf
  use arg c, ranges, name
  out = .array~new
  if c~choicesEarly~hasIndex(name) then do
    do n = 1 to c~choicesEarly[name]~items
      out~append(n)
    end
    return out
  end
  if ranges~hasIndex(name) then do
    lim = ranges[name]
    if lim~high - lim~low <= 50 then do v = lim~low to lim~high
      out~append(v)
    end
    else do v over .array~of(lim~low, lim~low + 1, (lim~low + lim~high) % 2, lim~high - 1, lim~high)
      out~append(v)
    end
    return out
  end
  do v = 0 to 10
    out~append(v)
  end
  return out

/* the starting state of a thing of a class, and the values a test gives it */
/* dev42: an action that a new thing does on the thing it belongs to (a line of
   an order sells its product) can need more than the first test value holds.
   One number of that other thing is then given a larger value in the tests:
   the middle of its range, or its top. */
::method enoughFor
  use arg lst, w, ranges, c
  self~enoughForOne(lst, w, ranges, c)
  /* dev54: the test of a clash gives one teacher several lessons, so a teacher
     with a maximum of 1 will not do: a number that is given is taken from the
     middle of its range, when the action can still be done then */
  twice = .false
  do clash over lst~clashes
    if clash~whoAt == w~slot | clash~slotAt == w~slot then twice = .true
  end
  if \twice then return
  g = 0
  do f over w~owner~given
    g = g + 1
    if f~type == "text" | \ranges~hasIndex(f~name) | c~choicesEarly~hasIndex(f~name) then iterate
    was = w~owner~rows[1][g]
    v = ranges[f~name]
    middle = (v~low + v~high) % 2
    if was >= middle then iterate
    w~owner~rows[1][g] = middle
    if \self~actsOnAll(lst, w, ranges) then w~owner~rows[1][g] = was
  end

::method enoughForOne
  use arg lst, w, ranges, c
  if self~actsOnAll(lst, w, ranges) then return
  /* a product starts as a draft and is sold when it is on show: the tests give
     it the word or number the action asks for, when something can give it that */
  do chk over w~act~checks
    if chk~kind \== "state" then iterate
    if lst~ownerSets[w~slot]~hasIndex(chk~field) then iterate
    start = .nil
    given = .false
    do f over w~owner~cls~allFields
      if f~name == chk~field then start = f~initial
    end
    do v over self~valuesOf(c, ranges, chk~field)
      fits = .true
      do other over w~act~checks
        if other~kind \== "state" then iterate
        if other~field \== chk~field then iterate
        if \self~accepts(other, v) then fits = .false
      end
      if fits & self~canBecome(w~owner~cls, chk~field, v) then do
        if start \== .nil then if start = v then leave
        lst~ownerSets[w~slot][chk~field] = v
        leave
      end
    end
  end
  if self~actsOnAll(lst, w, ranges) then return
  g = 0
  do f over w~owner~given
    g = g + 1
    if f~type == "text" | \ranges~hasIndex(f~name) then iterate
    was = w~owner~rows[1][g]
    v = ranges[f~name]
    do try over .array~of((v~low + v~high) % 2, v~high)
      w~owner~rows[1][g] = try
      if self~actsOnAll(lst, w, ranges) then return
    end
    w~owner~rows[1][g] = was
  end
  /* dev43: a stock that starts at 0 and is filled by an action */
  do f over w~owner~columns
    if f~type == "text" | f~initial == .nil | \ranges~hasIndex(f~name) then iterate
    if c~choicesEarly~hasIndex(f~name) | lst~ownerSets[w~slot]~hasIndex(f~name) then iterate
    v = ranges[f~name]
    do try over .array~of((v~low + v~high) % 2, v~high)
      if \self~canBecome(w~owner~cls, f~name, try) then iterate
      lst~ownerSets[w~slot][f~name] = try
      if self~actsOnAll(lst, w, ranges) then return
    end
    lst~ownerSets[w~slot]~remove(f~name)
  end

/* .true when an action, or a change by itself, gives the value another one */
::method everChanges
  use arg cls, field
  k = cls
  do while k \== .nil
    do act over k~actions
      do e over act~effects
        if e~field == field then return .true
      end
      if act~days \== .nil then do e over act~days
        if e~field == field then return .true
      end
      if act~autos \== .nil then do au over act~autos
        if au~target == field then return .true
      end
    end
    do au over k~autos
      if au~target == field then return .true
    end
    k = k~parent
  end
  return .false

/* .true when a value of a thing starts as v, is typed, or can be made v */
::method canBecome
  use arg cls, field, v
  do f over cls~allFields
    if f~name \== field then iterate
    if f~initial == .nil then return .true
    if f~initial = v then return .true
  end
  k = cls
  do while k \== .nil
    do act over k~actions
      do e over act~effects
        if e~field \== field then iterate
        if e~dir \== "set" then return .true
        if e~value = v then return .true
      end
      if act~autos \== .nil then do au over act~autos
        if au~target == field then return .true
      end
    end
    k = k~parent
  end
  return .false

/* .true when the action of an add succeeds for each of the four test rows */
::method actsOnAll
  use arg lst, w, ranges
  do n = 1 to 4
    state = self~startOf(w~owner~cls, ranges, .directory~new)
    g = 0
    do f over w~owner~given
      g = g + 1
      if f~type \== "text" then state[f~name] = w~owner~rows[1][g]
    end
    do name over lst~ownerSets[w~slot]~allIndexes
      state[name] = lst~ownerSets[w~slot][name]
    end
    value = w~value
    if w~kind == "field" then do
      g = 0
      do f over lst~given
        g = g + 1
        if f == w~field then value = lst~rows[n][g]
      end
    end
    if w~kind == "none" then value = 1
    if self~happens(w~act, state, value) then return .false
  end
  return .true

::method startOf
  use arg cls, ranges, givens
  state = .directory~new
  do f over cls~allFields
    if f~initial \== .nil then state[f~name] = f~initial
    else if f~type == "date" then do
      state[f~name] = 20270701
      givens[f~name] = 20270701
    end
    else if f~ofCls \== .nil then do
      /* the thing that backs this one: its values, under "X of the NAME" */
      inner = .directory~new
      far = self~startOf(f~ofCls, ranges, inner)
      /* a test value of its own (-60, where the holder's values are -100), so a
         test shows which of the two limits refused */
      do key over far~allIndexes
        value = far[key]
        if inner~hasIndex(key) & value = -100 then value = -60
        state[key "of the" f~name] = value
        if inner~hasIndex(key) then givens[key "of the" f~name] = value
      end
    end
    else if f~type \== "text" & f~type \== "any" then do
      value = 0
      if ranges~hasIndex(f~name) then do
        v = ranges[f~name]
        if v~low <= -100 & v~high >= -100 then value = -100
        else if v~low > 0 | v~high < 0 then value = v~low
      end
      state[f~name] = value
      givens[f~name] = value
    end
  end
  if cls~autos \== .nil then self~settle(cls~autos, state)
  return state

/* tests of a kind, by running the facts: every action it has, with small
   values, a zero and a value that is too large */
::method planRun
  use arg cls, c, ranges
  givens = .directory~new
  state = self~startOf(cls, ranges, givens)
  /* the named things an action here can change, each with the action that adds to it */
  world = .directory~new
  do th over c~things
    do k over self~chain(th~cls)
      do via over k~actions
        if world~hasIndex(th~name) | via~composite | via~override == .true | via~fee \== .nil then iterate
        if via~effects~items == 1 & via~args~items == 1 then do
          if via~effects[1]~dir == "up" then do
            other = .directory~new
            other~via = via
            other~state = self~startOf(th~cls, ranges, .directory~new)
            /* a named thing is made with 0 for each number, as the emitters make it */
            do f over th~cls~allFields
              if f~initial == .nil & other~state~hasIndex(f~name) then other~state[f~name] = 0
            end
            world[th~name] = other
          end
        end
      end
    end
  end
  acts = .array~new
  seen = .array~new
  do k over self~chain(cls)
    do act over k~actions
      if act~composite | act~args~items > 1 | seen~hasItem(act~line) then iterate
      seen~append(act~line)
      plain = .true
      do e over act~effects
        if e~thing \== .nil then do
          if e~thing \== "" then do
            if \world~hasIndex(e~thing) then plain = .false
            iterate
          end
        end
        if \state~hasIndex(e~field) then plain = .false
        if e~isField == .true then do
          if \state~hasIndex(e~arg) then plain = .false
        end
      end
      do chk over act~checks
        if chk~kind == "argfield" | chk~kind == "bound" then do
          look = chk~field
          if chk~kind == "bound" then look = chk~bound
          if \state~hasIndex(look) then plain = .false
        end
      end
      /* dev58: the order of two days hangs on the day of the test */
      if act~days~items > 0 & cls~dayOrders \== .nil then plain = .false
      if act~cond \== .nil then do
        if \state~hasIndex(act~cond~date) | \state~hasIndex(act~cond~operand) then plain = .false
      end
      if plain then acts~append(act)
    end
  end
  if acts~items == 0 then return
  self~planAutos(cls, c, ranges, acts)
  first = self~step("new", "a", cls)
  first~givens = givens
  c~tests~append(first)
  turn = 0
  do value over .array~of(40, 70, 0, 25, 150.5)
    turn = turn + 1
    do act over acts
      /* the five values are far apart, and a small limit refuses them all (a
         food from 1 to 10 refused 40, 70, 0, 25 and 150.5, so the test saw only
         refusals).  On turns 1 and 4 a value outside the limits of what the
         action is given is replaced by one inside them. */
      given = value
      if act~args~items == 1 then do
        an = act~args[1]
        if \an~isA(.String) then an = an~name
        if ranges~hasIndex(an) then do
          lim = ranges[an]
          if (turn == 1 | turn == 4) & (given > lim~high | given < lim~low) then given = min(lim~high, lim~low + turn - 1)
          /* dev27: a value inside the limits has the places the statements give.
             150.5 litres of "0 decimal places" is not a value to test as done:
             a display field of RPG III cannot even take it. */
          if given >= lim~low & given <= lim~high then given = given~trunc(lim~places)
        end
      end
      /* an action with a date: two turns the day before it, then on the day itself */
      today = .nil
      if act~cond \== .nil then do
        today = state[act~cond~date]
        if turn <= 2 then today = 20270630
      end
      paid = .nil
      do e over act~effects
        if e~thing \== .nil & e~thing \== "" then paid = e
      end
      thingBefore = 0
      if paid \== .nil then do
        thingBefore = world[paid~thing]~state[paid~field]
        paid~amount = 0
        c~tests~append(self~thingStep("thingBefore", cls, paid))
      end
      /* what the thing held before the action: a case for a rules engine */
      before = .directory~new
      do key over state~allIndexes
        before[key] = state[key]
      end
      if today == .nil then refused = self~happens(act, state, given, world)
      else refused = self~happens(act, state, given, world, today)
      if refused then c~tests~append(self~step("refused", "a", cls, act, given))
      else c~tests~append(self~step("call", "a", cls, act, given))
      c~tests~lastItem~today = today
      c~tests~lastItem~held = before
      after = .directory~new
      do key over state~allIndexes
        after[key] = state[key]
      end
      c~tests~lastItem~holds = after
      if paid \== .nil then do
        paid~amount = world[paid~thing]~state[paid~field] - thingBefore
        c~tests~append(self~thingStep("thingDelta", cls, paid))
      end
      touched = .array~new
      do e over act~effects
        if \touched~hasItem(e~field) then touched~append(e~field)
      end
      if act~effects~items == 0 then do f over cls~allFields
        if state~hasIndex(f~name) & f~initial \== .nil & f~isDate \== .true & f~type \== "text" & touched~items == 0 then touched~append(f~name)
      end
      do field over touched
        c~tests~append(self~step("expect", "a", cls, .nil, state[field], field))
      end
      /* each value that is worked out is read after each action */
      if \refused then do comp over cls~allComputed
        value = self~evaluate(comp, state, cls)
        if value \== .nil then c~tests~append(self~step("expect", "a", cls, .nil, value, comp~name))
      end
    end
  end
  self~planPlaces(cls, c, ranges, acts, givens)

/* dev28: each limited value an action is given, with one place too many */
::method planPlaces
  use arg cls, c, ranges, acts, givens
  do act over acts
    if act~args~items \== 1 then iterate
    an = act~args[1]
    if \an~isA(.String) then an = an~name
    if \ranges~hasIndex(an) then iterate
    lim = ranges[an]
    value = lim~low + 5 / (10 ** (lim~places + 1))
    if value > lim~high then iterate
    first = self~step("new", "a", cls)
    first~givens = givens
    c~tests~append(first)
    c~tests~append(self~step("refused", "a", cls, act, value))
    /* a dated action is always given a day */
    if act~cond \== .nil then c~tests~lastItem~today = 20270630
  end

/* dev18: for each change by itself, the shortest run of actions that sets it
   off, as a test: a new thing, the actions, then the value that changed */
::method planAutos
  use arg cls, c, ranges, acts
  if cls~autos == .nil then return
  do a over cls~autos
    givens = .directory~new
    start = self~startOf(cls, ranges, givens)
    queue = .array~new
    first = .directory~new
    first~state = start
    first~path = .array~new
    queue~append(first)
    seen = .set~new
    found = .nil
    at = 0
    do while at < queue~items & at < 3000 & found == .nil
      at = at + 1
      node = queue[at]
      if node~path~items >= 40 then iterate
      do act over acts
        values = .array~of(1)
        if act~args~items == 1 then do
          an = act~args[1]
          if \an~isA(.String) then an = an~name
          if ranges~hasIndex(an) then do
            lim = ranges[an]
            values = .array~of(lim~low, lim~high)
            if lim~low == lim~high then values = .array~of(lim~low)
          end
        end
        else if act~args~items > 1 then iterate
        do value over values
          trial = .directory~new
          do key over node~state~allIndexes
            trial[key] = node~state[key]
          end
          before = trial[a~target]
          if self~happens(act, trial, value) then iterate
          path = node~path~copy
          st = .directory~new
          st~act = act
          st~value = value
          path~append(st)
          now = trial[a~field]
          hit = (a~op == "is" & now = a~value) | (a~op == "over" & now > a~value) | (a~op == "under" & now < a~value)
          if hit & before \= a~tvalue & trial[a~target] = a~tvalue then do
            sets = .false
            do e over act~effects
              if e~field == a~target & e~dir == "set" then sets = .true
            end
            if \sets & found == .nil then do
              found = .directory~new
              found~path = path
              found~state = trial
            end
          end
          key = ""
          do name over trial~allIndexes~sort
            key = key name"="trial[name]
          end
          if seen~hasIndex(key) then iterate
          seen~put(key)
          next = .directory~new
          next~state = trial
          next~path = path
          queue~append(next)
        end
      end
    end
    if found == .nil then do
      c~remarks~append("line" a~line "('" || a~text || "'): no run of up to 40 actions on a new" cls~name "sets this off, so no test of it was derived.")
      iterate
    end
    step = self~step("new", "a", cls)
    step~givens = givens
    c~tests~append(step)
    do st over found~path
      c~tests~append(self~step("call", "a", cls, st~act, st~value))
    end
    c~tests~append(self~step("expect", "a", cls, .nil, found~state[a~target], a~target))
    c~tests~append(self~step("expect", "a", cls, .nil, found~state[a~field], a~field))
  end

/* tests of a kind: the action that does more, and the other thing it changes */
::method planKind
  use arg cls, c
  tests = c~tests
  do act over cls~actions
    if act~override \== .true then iterate
    if act~effects~items == 0 then iterate
    if act~cond \== .nil then iterate
    /* this fixed plan is for an action that also changes a named thing; the
       other actions of a kind are tested by running the facts */
    paid = .false
    do e over act~effects
      if e~thing \== .nil & e~thing \== "" then paid = .true
    end
    if \paid then iterate
    first = act~effects[1]
    if first~dir \== "down" then iterate
    field = first~field
    start = .nil
    do f over cls~allFields
      if f~name == field then start = f~initial
    end
    up = .nil
    do k over self~chain(cls~parent)
      if up == .nil then up = self~upAction(k, field)
    end
    if start == .nil | up == .nil then iterate
    taken = 30
    known = .true
    other = .nil
    do e over act~effects
      if e~isField \== .true then iterate
      amount = .nil
      do f over cls~allFields
        if f~name == e~arg then amount = f~initial
      end
      if amount == .nil then known = .false
      else do
        if e~thing == "" then taken = taken + amount
        else do
          other = e
          other~amount = amount
        end
      end
    end
    if \known then iterate
    tests~append(self~step("new", "a", cls))
    tests~append(self~step("call", "a", cls, up, 100))
    if other \== .nil then tests~append(self~thingStep("thingBefore", cls, other))
    tests~append(self~step("call", "a", cls, act, 30))
    tests~append(self~step("expect", "a", cls, .nil, start + 100 - taken, field))
    if other \== .nil then tests~append(self~thingStep("thingDelta", cls, other))
    tests~append(self~step("refused", "a", cls, act, start + 100 - taken + 1))
    tests~append(self~step("expect", "a", cls, .nil, start + 100 - taken, field))
  end

::method thingStep
  use arg op, cls, e
  s = self~step(op, "a", cls, .nil, e~amount, e~field)
  s~thing = e~thing
  return s

::method typeOf
  use arg name, types, summed, open
  if types~hasIndex(name) then return types[name]
  if summed~hasIndex(name) then do
    open~append("What kind of number is '"name"'? It is used in sums; it is taken as a whole number.")
    return "whole"
  end
  open~append("What is a '"name"'? Nothing was said about it; it is kept as a plain value.")
  return "any"

/* the test plan: what the rules and effects say must be true, as steps */
::method plan
  use arg cls, tests
  do act over cls~actions
    if act~composite then iterate
    if act~fee \== .nil then iterate
    do e over act~effects
      start = self~initialOf(cls, e~field)
      if start == .nil then iterate
      if e~dir == "up" then do
        tests~append(self~step("new", "a", cls))
        tests~append(self~step("call", "a", cls, act, 5))
        tests~append(self~step("expect", "a", cls, .nil, start + 5, e~field))
      end
      else do
        up = self~upAction(cls, e~field)
        if up == .nil then iterate
        tests~append(self~step("new", "a", cls))
        tests~append(self~step("call", "a", cls, up, 5))
        tests~append(self~step("call", "a", cls, act, 3))
        tests~append(self~step("expect", "a", cls, .nil, start + 2, e~field))
        do chk over act~checks
          if chk~kind == "bound" then do
            tests~append(self~step("refused", "a", cls, act, start + 5 + 10))
            tests~append(self~step("expect", "a", cls, .nil, start + 2, e~field))
          end
        end
      end
      do chk over act~checks
        if chk~kind == "least" then do
          tests~append(self~step("new", "a", cls))
          tests~append(self~step("refused", "a", cls, act, chk~least))
          tests~append(self~step("expect", "a", cls, .nil, start, e~field))
        end
        if chk~kind == "argrange" then do
          tests~append(self~step("new", "a", cls))
          tests~append(self~step("refused", "a", cls, act, chk~high + 1))
          tests~append(self~step("expect", "a", cls, .nil, start, e~field))
        end
      end
    end
  end
  do act over cls~actions
    if \act~composite then iterate
    if act~steps~items \== 2 then iterate
    first = self~actionNamed(cls, act~steps[1]~name)
    second = self~actionNamed(cls, act~steps[2]~name)
    if first == .nil | second == .nil then iterate
    if first~effects~items == 0 | second~effects~items == 0 then iterate
    field = first~effects[1]~field
    start = self~initialOf(cls, field)
    up = self~upAction(cls, field)
    if start == .nil | up == .nil then iterate
    tests~append(self~step("new", "a", cls))
    tests~append(self~step("new", "b", cls))
    tests~append(self~step("call", "a", cls, up, 5))
    tests~append(self~step("both", "a", cls, act, 3))
    tests~append(self~step("expect", "a", cls, .nil, start + 2, field))
    tests~append(self~step("expect", "b", cls, .nil, start + 3, field))
    if first~checks~items > 0 then do
      tests~append(self~step("bothRefused", "a", cls, act, start + 5 + 10))
      tests~append(self~step("expect", "a", cls, .nil, start + 2, field))
      tests~append(self~step("expect", "b", cls, .nil, start + 3, field))
    end
  end

::method valueCase
  use arg op, given, wanted
  k = .directory~new
  k~op = op
  k~given = given
  k~wanted = wanted
  return k

::method step
  use arg op, var, cls, act = .nil, value = 0, field = ""
  s = .directory~new
  s~op = op
  s~var = var
  s~cls = cls
  s~act = act
  s~value = value
  s~field = field
  return s

::method initialOf
  use arg cls, field
  do f over cls~allFields
    if f~name == field then return f~initial
  end
  return .nil

::method upAction
  use arg cls, field
  do act over cls~actions
    if act~composite then iterate
    do e over act~effects
      if e~field == field then do
        if e~dir == "up" then return act
      end
    end
  end
  return .nil

::method actionNamed
  use arg cls, name
  do act over cls~actions
    if act~name == name then return act
  end
  return .nil


/* the intermediate, written out so another tool can read it */
::class P42Json public

::method module_version class
  return "0.1-dev68"

::method module_lastChanged class
  return "2026-12-30"

::method text class
  use arg value, indent = ""
  if value == .nil then return "null"
  if value~isA(.Array) then do
    if value~items == 0 then return "[]"
    out = "["
    sep = ""
    do item over value
      out = out || sep || "0a"x || indent"  " || self~text(item, indent"  ")
      sep = ","
    end
    return out || "0a"x || indent"]"
  end
  if value~isA(.Directory) then do
    out = "{"
    sep = ""
    do key over value~allIndexes~sort
      out = out || sep || "0a"x || indent'  "'key~lower'": ' || self~text(value[key], indent"  ")
      sep = ","
    end
    return out || "0a"x || indent"}"
  end
  if value~datatype("N") then return value
  return '"' || value~changestr("\", "\\")~changestr('"', '\"') || '"'

::options digits 20

::requires "Plan42KnownApis.cls"
::requires "Plan42Views.cls"
