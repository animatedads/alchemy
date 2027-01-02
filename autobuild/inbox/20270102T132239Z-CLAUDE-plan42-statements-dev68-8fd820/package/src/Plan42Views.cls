/* Plan42Views.cls -- views: a question to the database with a name.
 *
 *   A view called unpaid bills is the bills where the state is placed and the town of the customer is paisley.
 *   The view unpaid bills shows the label, the full name of the customer and the value.
 *   The view unpaid bills is in the order of the value, the highest first.
 *
 * P42ViewReader takes the sentences, P42ViewBuilder finds the relations (nobody says
 * how things are joined: "the town of the customer" is enough) and refuses what has two
 * meanings, P42ViewPython writes SQL with its joins, P42ViewRexx the same question over
 * the ooRexx lists.  A view with a part that is not understood is left out whole: a view
 * without one of its conditions would show things that it must not show.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2 Jan 2027.
 */
::class P42ViewReader public

/* .true when the sentence is about a view; then it is a fact, or a question was asked */
::method read class
  use strict arg reader, s, lineNo, text, status
  model = reader~model
  if s~abbrev("a view called ") | s~abbrev("i keep a view called ") then do
    parse var s "view called " name " is the " rest
    parse var rest things " where " conds
    things = things~strip
    name = name~strip
    if name == "" | things == "" | reader~noName(name) then do
      model~ask(lineNo, "I need 'A view called NAME is the PLURAL where the X is WORD', with a name of plain words: '"text"'.")
      return .true
    end
    do f over model~facts
      if f~kind == "view" then if f~name == name then do
        model~ask(lineNo, "There is a view called '"name"' already; give this one another name: '"text"'.")
        return .true
      end
    end
    f = model~add("view", lineNo, text, status)
    f~name = name
    f~things = things
    f~conds = P42ViewParts(conds)
    return .true
  end
  only = ""
  if s~abbrev("only ") & s~pos(" can see the view ") > 0 then do
    parse var s "only " only " can see the view " name
    rest = "roles"
  end
  else if s~abbrev("the view ") then do
    /* the longest name that fits: "late bills" before "late" */
    name = ""
    do f over model~facts
      if f~kind \== "view" then iterate
      if s~abbrev("the view "f~name" ") & f~name~length > name~length then name = f~name
    end
    if name == "" then do
      model~ask(lineNo, "Which view? Say 'A view called NAME is the PLURAL where ...' first: '"text"'.")
      return .true
    end
    rest = s~substr(("the view "name" ")~length + 1)~strip
  end
  else return .false
  f = .nil
  select
    when only \== "" then do
      f = model~add("viewsee", lineNo, text, status)
      f~roles = .array~new
      do who over only~changestr(" and ", ",")~changestr(" or ", ",")~makeArray(",")
        if who~strip \== "" then f~roles~append(reader~whoSaid(who))
      end
    end
    when rest~abbrev("is in the order of ") then do
      f = model~add("vieworder", lineNo, text, status)
      parse var rest "is in the order of " what "," how
      f~what = what~strip
      how = how~strip
      f~down = (wordPos(how, "") == 0 & how \== "" & "the highest first/the newest first/the largest first/the most first/the last first/the latest first/the longest first"~makeArray("/")~hasItem(how))
      if how \== "" & \f~down & \"the lowest first/the oldest first/the smallest first/the fewest first/the first first/the earliest first"~makeArray("/")~hasItem(how) then do
        model~facts~removeItem(f)
        model~ask(lineNo, "I know ', the highest first' and ', the lowest first' after an order: '"text"'.")
        return .true
      end
    end
    when rest~abbrev("has one line for each ") | rest~abbrev("has a line for each ") then do
      f = model~add("viewgroup", lineNo, text, status)
      parse var rest " line for each " what
      f~what = what~strip
    end
    when rest~abbrev("shows the first ") & rest~words == 4 & rest~word(4)~datatype("W") then do
      f = model~add("viewfirst", lineNo, text, status)
      f~number = rest~word(4) + 0
    end
    when rest~abbrev("shows ") then do
      f = model~add("viewshows", lineNo, text, status)
      f~parts = P42ViewList(rest~substr(7))
    end
    otherwise do
      model~ask(lineNo, "Of a view I know: it 'shows the X and the Y of the OTHER', 'has one line for each X', 'is in the order of the X', 'shows the first NUMBER': '"text"'.")
      return .true
    end
  end
  f~name = name~strip
  known = .false
  do g over model~facts
    if g~kind == "view" then if g~name == f~name then known = .true
  end
  if \known then do
    model~facts~removeItem(f)
    model~ask(lineNo, "Which view? Say 'A view called" f~name "is the PLURAL where ...' first: '"text"'.")
  end
  return .true

/* "the state is open and the town of the customer is paisley and it has no bills" */
::routine P42ViewParts
  use strict arg conds
  out = .array~new
  t = conds~strip
  if t == "" then return out
  t = t~changestr(", and the ", "0a"x"the ")~changestr(" and the ", "0a"x"the ")~changestr(", and it ", "0a"x"it ")~changestr(" and it ", "0a"x"it ")
  do one over t~makeArray("0a"x)
    if one~strip \== "" then out~append(one~strip)
  end
  return out

::routine P42ViewList
  use strict arg text
  out = .array~new
  t = text~changestr(", and ", ", ")~changestr(" and the ", ", the ")~changestr(" and how many", ", how many")
  do one over t~changestr(", ", "0a"x)~makeArray("0a"x)
    one = one~strip
    if one~abbrev("the ") then one = one~substr(5)~strip
    if one \== "" then out~append(one)
  end
  return out

/* ------------------------------------------------------------------------------
   The builder.  A view:
     name title base          base: the list whose things are looked at
     nodes                    1: the base; each: id lst up (the node it is the owner of) slot
     conds                    left op kind right text; right by kind:
                                value, values, ref, asked, today (and days)
     has                      kid (a list) view (or .nil) slot op number text
     columns                  label ref sum ("" count total average highest lowest)
     group order down first asks roles
   A reference: node field type (number choice date text) computed (or .nil) part (month year or "")
   ------------------------------------------------------------------------------ */
::class P42ViewBuilder public

::method init
  expose b c ranges
  use strict arg b, c, ranges
  self~kidNumber = 9000

::method build
  expose b c ranges
  use strict arg model
  c~views = .array~new
  do f over model~firm("view")
    v = self~one(f, model)
    if v~wrong \== "" then do
      b~point(c, "Line" v~wrongLine": the view '"v~name"' is left out of the code, whole:" v~wrong)
      iterate
    end
    c~views~append(v)
    c~placed~append("line" f~line "('" || f~text || "') gives: a question to the database," self~joinWords(v)".")
    c~picture~append(self~describe(v))
  end
  self~seen(model)
  do v over c~views
    self~cases(v)
  end

/* how the lists are joined, in words: the author can see what was understood */
::method joinWords
  use strict arg v
  if v~nodes~items == 1 then return "over the" v~base~plural "alone"
  out = "over the" v~base~plural
  do n = 2 to v~nodes~items
    node = v~nodes[n]
    out = out", each with the" node~lst~cls~name "that its" v~nodes[node~up]~lst~cls~name "belongs to"
  end
  return out

::method one
  expose b c ranges
  use strict arg f, model
  v = .directory~new
  v~name = f~name
  v~title = f~name~left(1)~upper || f~name~substr(2)
  v~wrong = ""
  v~wrongLine = f~line
  v~line = f~line
  v~text = f~text
  v~nodes = .array~new
  v~conds = .array~new
  v~has = .array~new
  v~columns = .array~new
  v~asks = .array~new
  v~group = .nil
  v~order = .nil
  v~down = .false
  v~first = 0
  v~roles = .nil
  v~base = .nil
  v~saysOpen = .false
  do lst over c~lists
    if lst~plural == f~things | lst~cls~name == f~things then v~base = lst
  end
  if v~base == .nil then do under over c~views
    /* a view of a view: what that one asks is asked here too */
    if under~name \== f~things then iterate
    if under~group \== .nil then return self~no(v, "'"f~things"' has one line for several things, and a view of that is not derived yet.")
    v~base = under~base
    v~nodes = under~nodes~copy
    v~conds = under~conds~copy
    v~has = under~has~copy
    v~asks = under~asks~copy
    v~saysOpen = .true
  end
  if v~base == .nil then return self~no(v, "there is no list and no earlier view called '"f~things"'.")
  if \v~base~ok then return self~no(v, "the list of" v~base~plural "is left out itself.")
  if v~nodes~items == 0 then self~node(v, v~base, 0, 0)
  do t over f~conds
    if \self~condition(v, t) then return v
  end
  /* what was closed is there still: nobody may be surprised by it */
  if v~base~closable & \v~saysOpen then do
    key = "closed ones in the view" v~name
    b~point(c, "Does the view '"v~name"' hold the" v~base~plural "that are closed? Nobody said.", key, .array~of("no: only the open ones", "yes: all of them"))
    if b~choice(key) == 1 then self~condition(v, "it is open")
  end
  v~shown = .false
  do g over model~firm("viewgroup")
    if g~name \== v~name then iterate
    v~wrongLine = g~line
    if v~group \== .nil then return self~no(v, "one line for each of two things; say one of them.")
    if \self~grouped(v, g~what) then return v
  end
  do g over model~firm("viewshows")
    if g~name \== v~name then iterate
    v~wrongLine = g~line
    v~shown = .true
    do t over g~parts
      if \self~column(v, t) then return v
    end
  end
  if \v~shown then self~usual(v)
  do g over model~firm("vieworder")
    if g~name \== v~name then iterate
    v~wrongLine = g~line
    what = g~what
    if what~abbrev("the ") then what = what~substr(5)
    had = v~columns~items
    if \self~column(v, what) then return v
    /* the column that is shown already, or one that only sorts */
    made = v~columns[had + 1]
    v~columns~delete(had + 1)
    v~order = .nil
    do col over v~columns
      if col~key == made~key then v~order = col
    end
    if v~order == .nil then do
      made~hidden = .true
      v~columns~append(made)
      v~order = made
    end
    v~down = g~down
  end
  /* months come in their order without a word about it */
  if v~order == .nil & v~group \== .nil then if \v~group~whole then do
    do col over v~columns
      if col~sum == "" & col~ref \== .nil then if col~ref~key == v~group~key then v~order = col
    end
    if v~order == .nil then do
      self~byGroup(v)
      v~order = v~columns[v~columns~items]
      v~order~hidden = .true
    end
  end
  do g over model~firm("viewfirst")
    if g~name == v~name then do
      if g~number < 1 | g~number > 1000 then return self~no(v, "the first" g~number": say a number from 1 to 1000.")
      v~first = g~number
    end
  end
  do node over v~nodes
    if node~lst~cls~package \== v~base~cls~package then return self~no(v, "the lists are in two packages.")
  end
  return v

::method no
  use strict arg v, why
  if v~wrong == "" then v~wrong = why
  return v

::method node
  use strict arg v, lst, up, slot
  do n over v~nodes
    if n~lst == lst & n~up == up & n~slot == slot then return n
  end
  n = .directory~new
  n~lst = lst
  n~up = up
  n~slot = slot
  n~id = v~nodes~items + 1
  v~nodes~append(n)
  return n

/* every way up from a list to a list of things called name: each an array of slots */
::method waysUp
  use strict arg lst, name, deep = 0
  out = .array~new
  if deep > 8 then return out
  do k = 1 to lst~owners~items
    own = lst~owners[k]
    if own~cls~name == name then out~append(.array~of(k))
    else do way over self~waysUp(own, name, deep + 1)
      way~insert(k, .nil)
      out~append(way)
    end
  end
  return out

/* the node that "of the customer" means, from a node; .nil with a reason */
::method reach
  use strict arg v, from, name
  lst = from~lst
  if lst~cls~name == name then return from
  ways = self~waysUp(lst, name)
  if ways~items == 0 then do
    self~no(v, "a" lst~cls~name "does not belong to a" name", nor does anything that it belongs to. Say 'A" lst~cls~name "belongs to a" name".' first.")
    return .nil
  end
  if ways~items > 1 then do
    said = .array~new
    do way over ways
      words = name
      at = lst
      do i = 1 to way~items - 1
        at = at~owners[way[i]]
        words = name "of the" at~cls~name
      end
      said~append("'of the" words"'")
    end
    self~no(v, "'of the" name"' can mean" ways~items "things for a" lst~cls~name". Say which:" said~toString("L", " or ")".")
    return .nil
  end
  at = from
  do slot over ways[1]
    at = self~node(v, at~lst~owners[slot], at~id, slot)
  end
  return at

/* "town of the customer of the bill" -> a reference, or .nil with a reason */
::method ref
  expose c
  use strict arg v, phrase
  parts = phrase~strip~changestr(" of the ", "0a"x)~makeArray("0a"x)
  /* "the month of the day": part of a date */
  part = ""
  if (parts[1] == "month" | parts[1] == "year") & parts~items > 1 then do
    held = .false
    do f over v~base~columns
      if f~name == parts[1] then held = .true
    end
    if \held then do
      part = parts[1]
      parts~delete(1)
    end
  end
  at = v~nodes[1]
  do i = parts~items to 2 by -1
    at = self~reach(v, at, parts[i]~strip)
    if at == .nil then return .nil
  end
  name = parts[1]~strip
  r = .directory~new
  r~node = at
  r~computed = .nil
  r~field = .nil
  r~name = name
  r~part = part
  r~places = 0
  r~choices = .nil
  do f over at~lst~columns
    /* "state", kept as "bill state" because another class has a state too */
    if f~name == name | f~name == at~lst~cls~name name then r~field = f
  end
  r~said = name
  if r~field \== .nil then do
    f = r~field
    name = f~name
    r~name = name
    select
      when f~isDate == .true then r~type = "date"
      when f~type == "text" then r~type = "text"
      when c~choices~hasIndex(name) then do
        r~type = "choice"
        r~choices = c~choices[name]
      end
      otherwise do
        r~type = "number"
        if c~ranges~hasIndex(name) then r~places = c~ranges[name]~places
      end
    end
  end
  else if name == "day it was added" & at~lst~stamp then r~type = "date"
  else do
    do comp over at~lst~cls~allComputed
      if comp~name == name then r~computed = comp
    end
    if r~computed == .nil then do
      self~no(v, "a" at~lst~cls~name "has nothing called '"name"'. It has:" self~names(at~lst)"."self~hint(at~lst, name))
      return .nil
    end
    do one over self~operands(at~lst~cls, r~computed)
      if one == "" then do
        self~no(v, "the" name "of a" at~lst~cls~name "is worked out from another thing, and that is not derived in a view yet.")
        return .nil
      end
    end
    r~type = "number"
    r~places = r~computed~places
  end
  if part \== "" & r~type \== "date" then do
    self~no(v, "the" name "of a" at~lst~cls~name "is no date, so it has no" part".")
    return .nil
  end
  r~key = at~id"."name"."part
  return r

::method names
  use strict arg lst
  out = ""
  do f over lst~columns
    out = out", the" f~name
  end
  do comp over lst~cls~allComputed
    out = out", the" comp~name
  end
  return out~substr(3)

/* the value may be one of what it belongs to */
::method hint
  use strict arg lst, name, deep = 0
  if deep > 5 then return ""
  do own over lst~owners
    do f over own~columns
      if f~name == name then return " Did you mean 'the" name "of the" own~cls~name"'?"
    end
    more = self~hint(own, name, deep + 1)
    if more \== "" then return more
  end
  return ""

/* the stored values that a worked-out value is made from; "" for one that is not in the thing itself */
::method operands
  use strict arg cls, comp, deep = 0
  out = .array~new
  if deep > 8 then return out
  do part over comp~parts
    if part~kind == "number" then iterate
    if part~via \== "" then out~append("")
    else do
      inner = .nil
      do other over cls~allComputed
        if other~name == part~name then inner = other
      end
      if inner == .nil then do
        if \out~hasItem(part~name) then out~append(part~name)
      end
      else do one over self~operands(cls, inner, deep + 1)
        if \out~hasItem(one) then out~append(one)
      end
    end
  end
  return out

/* ---- a condition */
::method condition
  expose c
  use strict arg v, t
  if t~abbrev("it ") then return self~relation(v, t)
  say = t
  if t~abbrev("the ") then t = t~substr(5)
  q = .directory~new
  q~text = say
  q~days = 0
  select
    when t~pos(" contains ") > 0 then do
      parse var t left " contains " right
      q~op = "contains"
    end
    when t~pos(" begins with ") > 0 then do
      parse var t left " begins with " right
      q~op = "begins"
    end
    when t~pos(" is ") > 0 then do
      parse var t left " is " right
      q~op = "is"
    end
    otherwise do
      self~no(v, "I do not know the condition '"say"'. Say 'the X is WORD', 'the X of the OTHER is over NUMBER', 'it has no PLURAL' ...")
      return .false
    end
  end
  q~left = self~ref(v, left)
  if q~left == .nil then return .false
  type = q~left~type
  right = right~strip
  if q~op == "is" then do pair over .array~of("at least:atleast", "at most:atmost", "more than:over", "less than:under", "over:over", "under:under", "after:over", "before:under", "on or after:atleast", "on or before:atmost", "from:atleast", "until:atmost", "on:is", "not:not")
    parse var pair word ":" op
    if right~abbrev(word" ") then do
      q~op = op
      right = right~substr(word~length + 2)~strip
      leave
    end
  end
  select
    when right == "empty" then do
      if type \== "text" & type \== "date" then return self~bad(v, "'"say"': a" type "is never empty.")
      q~kind = "value"
      q~right = ""
      if q~op \== "is" & q~op \== "not" then return self~bad(v, "'"say"': say 'is empty' or 'is not empty'.")
    end
    when type == "date" & (right == "today" | right~abbrev("in the last ") | right~abbrev("in the next ")) then do
      q~kind = "today"
      if right \== "today" then do
        parse var right "in the" way n unit
        if \n~datatype("W") | wordPos(unit, "day days") == 0 | q~op \== "is" then return self~bad(v, "'"say"': say 'is in the last NUMBER days'.")
        if n < 1 | n > 36500 then return self~bad(v, "'"say"': from 1 to 36500 days.")
        /* two edges: the day itself, and today */
        edge = q~copy
        edge~kind = "today"
        if way == "last" then do
          q~op = "atleast"
          q~days = -n
          edge~op = "atmost"
        end
        else do
          q~op = "atmost"
          q~days = n
          edge~op = "atleast"
        end
        v~conds~append(edge)
      end
    end
    when right~abbrev("the asked ") | right~abbrev("asked ") then do
      name = right~substr(right~pos("asked ") + 6)~strip
      if P42ViewBadName(name) then return self~bad(v, "'"say"': the asked value needs a name of plain words.")
      q~kind = "asked"
      q~right = name
      q~ask = self~asked(v, name, q~left)
      if q~ask == .nil then return .false
    end
    when right~abbrev("the ") then do
      q~kind = "ref"
      q~right = self~ref(v, right~substr(5))
      if q~right == .nil then return .false
      if q~right~type \== type then return self~bad(v, "'"say"' compares a" type "with a" q~right~type".")
      if type == "choice" then if q~left~choices~toString("L", "/") \== q~right~choices~toString("L", "/") then return self~bad(v, "'"say"': the two do not have the same words in the same order.")
    end
    otherwise do
      words = .array~of(right)
      if (q~op == "is" | q~op == "not") & right~pos(" or ") > 0 then words = right~changestr(", ", " or ")~changestr(" or ", "0a"x)~makeArray("0a"x)
      values = .array~new
      do w over words
        w = w~strip
        select
          when type == "choice" then do
            at = q~left~choices~index(w)
            if at == .nil then return self~bad(v, "'"say"': the" q~left~name "is one of" q~left~choices~toString("L", ", ")".")
            values~append(at)
          end
          when type == "number" then do
            if \w~datatype("N") then return self~bad(v, "'"say"': the" q~left~name "is a number, and '"w"' is none.")
            if w~abs > 1e15 | w~pos("E") > 0 then return self~bad(v, "'"say"': that number is too large.")
            values~append(w + 0)
          end
          when type == "date" then do
            if \P42ViewIsDay(w) then return self~bad(v, "'"say"': a day is written as 2027-01-31, or said as today, or as in the last 30 days.")
            values~append(w)
          end
          otherwise values~append(w)
        end
      end
      if values~items > 1 then do
        q~kind = "values"
        q~right = values
      end
      else do
        q~kind = "value"
        q~right = values[1]
      end
    end
  end
  if type == "choice" & wordPos(q~op, "is not") == 0 then return self~bad(v, "'"say"': one of some words is or is not; it is not over or under.")
  if type == "text" & wordPos(q~op, "is not contains begins") == 0 then return self~bad(v, "'"say"': a text is, is not, contains or begins with.")
  if type \== "text" & wordPos(q~op, "contains begins") > 0 then return self~bad(v, "'"say"': only a text contains something.")
  v~conds~append(q)
  return .true

::method bad
  use strict arg v, why
  self~no(v, why)
  return .false

/* a value that the reader of the view gives; left open it limits nothing */
::method asked
  use strict arg v, name, like
  do a over v~asks
    if a~name \== name then iterate
    if a~type == like~type then if a~type \== "choice" then return a
    else if a~choices~toString("L", "/") == like~choices~toString("L", "/") then return a
    self~no(v, "'asked" name"' is a" a~type "and a" like~type "too; give one of them another name.")
    return .nil
  end
  a = .directory~new
  a~name = name
  a~type = like~type
  a~choices = like~choices
  a~places = like~places
  v~asks~append(a)
  return a

/* it is open / it has no bills / it has at least 3 unpaid bills */
::method relation
  expose c
  use strict arg v, t
  if t == "it is open" | t == "it is closed" then do
    if \v~base~closable then return self~bad(v, "a" v~base~cls~name "cannot be closed.")
    q = .directory~new
    q~text = t
    q~left = .nil
    q~op = t~word(3)
    v~saysOpen = .true
    v~conds~append(q)
    return .true
  end
  h = .directory~new
  h~text = t
  parse var t "it has " rest
  h~op = "atleast"
  h~number = 1
  select
    when rest~abbrev("no ") then do
      h~op = "atmost"
      h~number = 0
      what = rest~substr(4)
    end
    when rest~abbrev("at least ") | rest~abbrev("at most ") | rest~abbrev("more than ") | rest~abbrev("fewer than ") | rest~abbrev("less than ") then do
      parse var rest w1 w2 n what
      if \n~datatype("W") then return self~bad(v, "'"t"': I need a number after '"w1 w2"'.")
      h~number = n + 0
      if w2 == "most" then h~op = "atmost"
      if w1 == "more" then h~number = n + 1
      if w1 == "fewer" | w1 == "less" then do
        h~op = "atmost"
        h~number = n - 1
      end
    end
    when rest~abbrev("any ") then what = rest~substr(5)
    when rest \== "" then what = rest
    otherwise return self~bad(v, "I do not know the condition '"t"'. Say 'it has no PLURAL', 'it has at least NUMBER PLURAL', 'it is open'.")
  end
  if h~number < 0 | h~number > 100000 | (h~number == 0 & h~op == "atleast") then return self~bad(v, "'"t"' is always so, or never.")
  what = what~strip
  h~kid = .nil
  h~view = .nil
  h~open = .false
  do lst over c~lists
    if lst~closable & what == "open" lst~plural then do
      what = lst~plural
      h~open = .true
    end
    if lst~plural == what | (h~number == 1 & lst~cls~name == what) then h~kid = lst
  end
  if h~kid == .nil then do under over c~views
    if under~name \== what then iterate
    h~kid = under~base
    h~view = under
    if under~group \== .nil | under~asks~items > 0 | self~worked(under) then return self~bad(v, "'"t"': the view '"what"' asks for a value, has a worked-out value in a condition, or has one line for several things; it cannot be counted here yet.")
  end
  if h~kid == .nil then return self~bad(v, "'"t"': there is no list and no earlier view called '"what"'.")
  h~slot = 0
  do k = 1 to h~kid~owners~items
    if h~kid~owners[k] == v~base then do
      if h~slot > 0 then return self~bad(v, "'"t"': a" h~kid~cls~name "belongs to a" v~base~cls~name "in two ways.")
      h~slot = k
    end
  end
  if h~slot == 0 then return self~bad(v, "'"t"': a" h~kid~cls~name "does not belong to a" v~base~cls~name".")
  v~has~append(h)
  return .true

::method worked
  use strict arg v
  do q over v~conds
    if q~left == .nil then iterate
    if q~left~computed \== .nil then return .true
    if q~kind == "ref" then if q~right~computed \== .nil then return .true
  end
  return .false

/* ---- lines and columns */
::method grouped
  use strict arg v, what
  if what~abbrev("the ") then what = what~substr(5)
  /* a thing above: one line for each customer */
  if what~pos(" ") == 0 | what~pos(" of the ") == 0 then do
    held = .false
    do f over v~base~columns
      if f~name == what then held = .true
    end
    if \held & self~waysUp(v~base, what)~items > 0 then do
      at = self~reach(v, v~nodes[1], what)
      if at == .nil then return .false
      g = .directory~new
      g~node = at
      g~whole = .true
      v~group = g
      return .true
    end
  end
  r = self~ref(v, what)
  if r == .nil then return .false
  r~whole = .false
  v~group = r
  return .true

::method column
  use strict arg v, t
  col = .directory~new
  col~hidden = .false
  col~sum = ""
  col~ref = .nil
  say = t
  select
    when t == "how many" | t~abbrev("how many ") then do
      col~sum = "count"
      col~label = "How many"
    end
    when t~abbrev("total of the ") then parse value "total 14" with way skip
    when t~abbrev("average of the ") then parse value "average 16" with way skip
    when t~abbrev("highest ") then parse value "highest 9" with way skip
    when t~abbrev("lowest ") then parse value "lowest 8" with way skip
    otherwise nop
  end
  if col~sum == "" & symbol("WAY") == "VAR" then do
    col~sum = way
    t = t~substr(skip)~strip
    if t~abbrev("of the ") then t = t~substr(8)
  end
  if col~sum \== "" & v~group == .nil then return self~bad(v, "'"say"' needs 'The view" v~name "has one line for each X.' first.")
  if col~sum \== "count" then do
    r = self~ref(v, t)
    if r == .nil then return .false
    col~ref = r
    col~label = r~said~left(1)~upper || r~said~substr(2)
    if r~part \== "" then col~label = r~part~left(1)~upper || r~part~substr(2)
    if r~node~id > 1 & col~sum == "" & r~part == "" then do
      /* two columns called Name help nobody */
      if "name full name label title number code"~pos(r~said) > 0 then col~label = r~node~lst~cls~name~left(1)~upper || r~node~lst~cls~name~substr(2)
      else col~label = r~node~lst~cls~name~left(1)~upper || r~node~lst~cls~name~substr(2) r~said
    end
    if col~sum \== "" then do
      if r~type \== "number" & \(r~type == "date" & wordPos(col~sum, "highest lowest") > 0) then return self~bad(v, "'"say"': the" r~name "is no number.")
      col~label = col~sum~left(1)~upper || col~sum~substr(2) r~said
    end
    else if v~group \== .nil then do
      /* one line for several things: only what is the same for all of them */
      g = v~group
      same = .false
      if g~whole then do
        at = r~node
        do while at~id \== g~node~id & at~id > 1
          /* what a customer belongs to is the same for all its bills */
          under = v~nodes[at~up]
          at = under
        end
        same = (at~id == g~node~id)
      end
      else same = (r~key == g~key)
      if \same then return self~bad(v, "'"say"' can differ between the things of one line. Say how many, the total of the X, the average, the highest or the lowest.")
    end
  end
  col~key = col~sum"/"
  if col~ref \== .nil then col~key = col~key || col~ref~key
  do other over v~columns
    if other~label == col~label & other~key \== col~key & col~ref \== .nil then col~label = col~label "("col~ref~node~lst~cls~name")"
  end
  v~columns~append(col)
  return .true

/* nobody said what it shows: its own values, and the name of what it belongs to */
::method usual
  use strict arg v
  if v~group \== .nil then do
    if v~group~whole then self~column(v, self~nameOf(v~group~node~lst) "of the" v~group~node~lst~cls~name)
    else self~byGroup(v)
    self~column(v, "how many")
    return
  end
  do f over v~base~columns
    self~column(v, f~name)
  end
  do comp over v~base~cls~allComputed
    self~column(v, comp~name)
  end
  do k = 1 to v~base~owners~items
    own = v~base~owners[k]
    if self~waysUp(v~base, own~cls~name)~items == 1 then if own~columns~items > 0 then self~column(v, self~nameOf(own) "of the" own~cls~name)
  end
  v~wrong = ""

::method byGroup
  use strict arg v
  col = .directory~new
  col~hidden = .false
  col~sum = ""
  col~ref = v~group
  col~label = v~group~said~left(1)~upper || v~group~said~substr(2)
  if v~group~part \== "" then col~label = v~group~part~left(1)~upper || v~group~part~substr(2)
  col~key = "/"v~group~key
  v~columns~append(col)

::method nameOf
  use strict arg lst
  do f over lst~columns
    if f~type == "text" & f~isDate \== .true then return f~name
  end
  return lst~columns[1]~name

/* ---- who may see it */
::method seen
  expose b c
  use strict arg model
  do f over model~firm("viewsee")
    do v over c~views
      if v~name \== f~name then iterate
      if c~guard == .nil then do
        b~point(c, "Line" f~line": the permission '"f~text"' is not in the code: nobody logs on. Say 'The app needs a log on.' Do not let other people use the app yet.")
        iterate
      end
      if v~roles == .nil then v~roles = .array~new
      do r over f~roles
        person = .false
        do who over c~guard~people
          if who~role == r then person = .true
        end
        if person then do
          b~point(c, "Line" f~line": a" r "logs on and sees only what is kept of the" r"; a view is not narrowed to one person yet, so a" r "does not see the view '"v~name"'.")
          iterate
        end
        /* "user" stands for a role that nobody named */
        if c~guard~roles~items == 1 & c~guard~roles[1] == "user" & r \== "user" then c~guard~roles = .array~new
        if \c~guard~roles~hasItem(r) then c~guard~roles~append(r)
        if \v~roles~hasItem(r) then v~roles~append(r)
      end
    end
  end
  if c~guard == .nil then return
  do v over c~views
    if v~roles == .nil then do
      /* a list that is kept for some is not opened to the others by a view of it */
      v~roles = .array~new
      looked = .array~new
      do node over v~nodes
        looked~append(node~lst)
      end
      do h over v~has
        looked~append(h~kid)
        if h~view \== .nil then do node over h~view~nodes
          looked~append(node~lst)
        end
      end
      do who over c~guard~roles
        may = .true
        do lst over looked
          if lst~guardOnly~hasIndex("see") then if \lst~guardOnly["see"]~hasItem(who) then may = .false
        end
        if may then v~roles~append(who)
      end
      b~point(c, "Who may see the view '"v~name"'? Nobody said. It was taken that a role may which sees all that the view looks at ("v~roles~toString("L", ", ")"), and that people who see only their own things do not. Say 'Only the ROLE can see the view" v~name".'")
    end
  end

::method describe
  use strict arg v
  out = "The view '"v~name"' asks the database for the" v~base~plural
  words = .array~new
  do q over v~conds
    if \words~hasItem(q~text) then words~append(q~text)
  end
  do h over v~has
    words~append(h~text)
  end
  if words~items > 0 then out = out "where" words~toString("L", " and ")
  out = out"."
  names = .array~new
  do col over v~columns
    if \col~hidden then names~append(col~label)
  end
  if v~group \== .nil then do
    if v~group~whole then out = out "It has one line for each" v~group~node~lst~cls~name"."
    else out = out "It has one line for each" copies(v~group~part "of the ", v~group~part \== "") || v~group~said"."
  end
  out = out "It shows:" names~toString("L", ", ")"."
  if v~first > 0 then out = out "It shows the first" v~first"."
  do a over v~asks
    out = out "Who looks at it can give a" a~name"; left open it limits nothing."
  end
  return out

/* ------------------------------------------------------------------------------
   For the derived tests: things for which every condition holds, and for each
   condition things for which it alone does not.  today is 2027-03-15 there.
   ------------------------------------------------------------------------------ */
::method cases
  expose b c ranges states domains keys steps
  use strict arg v
  v~today = "2027-03-15"
  v~things = .array~new          -- each: lst number owners values closed
  v~fails = .array~new           -- each: text, number, asked values
  v~hits = .array~new
  v~tested = .false
  v~given = .directory~new
  self~domainsOf(v)
  good = self~search(v, .nil)
  if good == .nil then do
    b~point(c, "Line" v~line": no" v~base~cls~name "can ever be in the view '"v~name"': its conditions cannot all hold at once. It is left in the code, and it will be empty.")
    return
  end
  /* the parts that are counted: as many as the relation wants */
  kids = .array~new
  do h over v~has
    kid = .directory~new
    kid~state = .directory~new
    if h~view \== .nil then do
      self~domainsOf(h~view)
      /* where a part looks back at the thing itself, that has the values which it has */
      do node over h~view~nodes
        if \self~looksBack(node, h) then iterate
        do key over keys~allIndexes
          if key~abbrev(node~id".") then keys[key] = .array~of(self~stateOf(good, v~nodes[1], key~substr(key~pos(".") + 1)))
        end
      end
      kid~state = self~search(h~view, .nil)
      if kid~state == .nil then return
      kid~bad = .nil
      do q over h~view~conds
        if kid~bad == .nil then kid~bad = self~search(h~view, q)
      end
      if h~view~has~items > 0 then return
    end
    else kid~bad = .nil
    kids~append(kid)
  end
  self~domainsOf(v)
  count = 1
  if v~group \== .nil then count = 2
  else if v~first > 0 & v~first <= 20 then count = v~first + 1
  /* two things that differ in what the view is ordered by; the one that comes first is made last */
  other = .nil
  if v~order \== .nil & v~group == .nil & count <= 21 then other = self~another(v, good, v~order~ref)
  if other \== .nil then count = max(2, count)
  lead = good
  v~leads = .false
  do n = 1 to count
    state = good
    if other \== .nil then do
      swap = self~comesFirst(v, other, good)
      if swap then do
        if n = count then state = other
        lead = other
      end
      else if n < count then state = other
    end
    /* what they belong to is one for all, when one line is made of them */
    above = 1
    if other \== .nil then above = n
    v~hits~append(self~put(v, state, n, kids, 0, 0, "", above))
  end
  /* in the order in which the view must give them */
  if other \== .nil then do
    v~hits~insert(v~hits[count], .nil)
    v~hits~delete(count + 1)
    v~leads = .true
  end
  /* and one on each edge: the first day that counts, and the last */
  if v~group == .nil & v~first == 0 then do q over v~conds
    if q~left == .nil then iterate
    if q~left~field == .nil | q~left~part \== "" | wordPos(q~op, "atleast atmost over under") == 0 | wordPos(q~kind, "value today") == 0 then iterate
    edge = q~right
    if q~kind == "today" then edge = b~dayPlus("2027-03-15", q~days)
    step = 0
    if q~op == "over" then step = 1
    if q~op == "under" then step = -1
    if q~left~type == "date" then edge = b~dayPlus(edge, step)
    else edge = edge + step / (10 ** q~left~places)
    key = q~left~node~id"."q~left~name
    held = keys[key]
    keys[key] = .array~of(edge)
    state = self~search(v, .nil)
    keys[key] = held
    if state == .nil then iterate
    /* what is asked for must be the same for all of them */
    same = .true
    do name over state~allIndexes
      if name~abbrev("ask.") then if state[name] \== good[name] then same = .false
    end
    if \same then iterate
    count = count + 1
    from = v~things~items + 1
    self~put(v, state, count, kids, 0, 0, "", count)
    do i = from to v~things~items
      v~things[i]~late = .true
    end
    v~fails~append(.array~of(q~text, count, self~askedOf(v, state), .true, .true))
  end
  v~state = lead
  v~given = self~askedOf(v, good)
  n = count
  done = .array~new
  do q over v~conds
    if q~left == .nil then do
      n = n + 1
      self~put(v, good, n, kids, 0, 0, "turned", n)
      v~fails~append(.array~of(q~text, n, v~given, .false))
      iterate
    end
    bad = self~search(v, q)
    if bad == .nil then iterate
    n = n + 1
    /* with the values that the other things are asked with it can fit: it comes last */
    from = v~things~items + 1
    self~put(v, bad, n, kids, 0, 0, "", n)
    late = (q~kind == "asked")
    do i = from to v~things~items
      v~things[i]~late = late
    end
    v~fails~append(.array~of(q~text, n, self~askedOf(v, bad), late))
  end
  do i = 1 to v~has~items
    h = v~has[i]
    /* one too few, or one too many */
    shift = 1
    if h~op == "atleast" then shift = -1
    n = n + 1
    self~put(v, good, n, kids, i, shift, "", n)
    v~fails~append(.array~of(h~text, n, v~given, .false))
  end
  do col over v~columns
    col~expect = self~shows(v, col, count)
  end
  v~tested = .true

::method looksBack
  use strict arg node, h
  return node~up = 1 & node~slot = h~slot & node~id > 1

/* a state that fits too, with another value of what the view is ordered by; .nil when none is near */
::method another
  expose b c ranges
  use strict arg v, good, r
  names = .array~of(r~name)
  if r~computed \== .nil then names = self~operands(r~node~lst~cls, r~computed)
  else if r~field == .nil then return .nil
  do name over names
    key = r~node~id"."name
    if r~type == "text" then tries = .array~of("aaa", "zzz")
    else if r~type == "date" then tries = .array~of("2027-03-14", "2027-03-13", "2027-03-16")
    else if r~type == "choice" then tries = .array~of(1, 2)
    else tries = b~valuesOf(c, ranges, name)
    do value over tries
      state = good~copy
      state[key] = value
      fits = .true
      do q over v~conds while fits
        if q~left \== .nil then fits = self~holds(q, state)
      end
      if fits then if self~valueIn(r, state) \= self~valueIn(r, good) then return state
    end
  end
  return .nil

::method comesFirst
  use strict arg v, one, other
  r = v~order~ref
  type = r~type
  if type == "text" then less = self~valueIn(r, one)~lower << self~valueIn(r, other)~lower
  else if type == "date" then less = self~valueIn(r, one) << self~valueIn(r, other)
  else less = self~valueIn(r, one) < self~valueIn(r, other)
  return less \== v~down

/* the values that are asked for, in a state */
::method askedOf
  use strict arg v, state
  out = .directory~new
  do a over v~asks
    if state~hasIndex("ask."a~name) then out[a~name] = state["ask."a~name]
  end
  return out

/* one thing of the base with all that is above it and its parts; its number */
::method put
  use strict arg v, state, n, kids, shifted, shift, how, above
  numbers = .array~new
  do node over v~nodes
    if node~id = 1 then numbers[1] = n
    else numbers[node~id] = above * 100 + node~id
  end
  do node over v~nodes
    if node~id > 1 & above \== n then iterate          -- it is there already
    one = .directory~new
    one~lst = node~lst
    one~number = numbers[node~id]
    one~owners = .array~new
    do k = 1 to node~lst~owners~items
      one~owners[k] = 0
      do other over v~nodes
        if other~up == node~id & other~slot == k then one~owners[k] = numbers[other~id]
      end
    end
    one~values = self~valuesFor(node~lst, state, node~id)
    shut = .false
    do q over v~conds
      if node~id = 1 & q~left == .nil then do
        shut = (q~op == "closed")
        if how == "turned" then shut = \shut
      end
    end
    one~closed = ""
    if shut then one~closed = "2027-03-01 10:00:00"
    v~things~append(one)
  end
  do i = 1 to v~has~items
    h = v~has[i]
    many = h~number
    if i = shifted then many = many + shift
    rows = .array~new
    do many
      rows~append(kids[i]~state)
    end
    /* one that does not count */
    if kids[i]~bad \== .nil then rows~append(kids[i]~bad)
    do kidState over rows
      self~kidNumber = self~kidNumber + 1
      under = h~view
      if under == .nil then do
        one = .directory~new
        one~lst = h~kid
        one~number = self~kidNumber
        one~owners = .array~new
        do k = 1 to h~kid~owners~items
          one~owners[k] = 0
        end
        one~owners[h~slot] = n
        one~values = self~valuesFor(h~kid, kidState, 1)
        one~closed = ""
        v~things~append(one)
        /* one that is closed does not count */
        if h~open then do
          shut = one~copy
          self~kidNumber = self~kidNumber + 1
          shut~number = self~kidNumber
          shut~closed = "2027-03-01 10:00:00"
          v~things~append(shut)
        end
        iterate
      end
      do node over self~needed(under)
        if self~looksBack(node, h) then iterate
        one = .directory~new
        one~lst = node~lst
        one~number = self~kidNumber + (node~id - 1) * 1000
        one~owners = .array~new
        do k = 1 to node~lst~owners~items
          one~owners[k] = 0
          do other over under~nodes
            if other~up == node~id & other~slot == k then one~owners[k] = self~kidNumber + (other~id - 1) * 1000
          end
        end
        if node~id = 1 then one~owners[h~slot] = n
        one~values = self~valuesFor(node~lst, kidState, node~id)
        one~closed = ""
        do q over under~conds
          if node~id = 1 & q~left == .nil & q~op == "closed" then one~closed = "2027-03-01 10:00:00"
        end
        v~things~append(one)
      end
    end
  end
  return n

::attribute kidNumber

::method valuesFor
  use strict arg lst, state, id
  out = .directory~new
  do f over lst~columns
    if state~hasIndex(id"."f~name) then out[f~name] = state[id"."f~name]
    else out[f~name] = self~plain(f, lst)
  end
  return out

::method plain
  expose ranges
  use strict arg f, lst
  if f~initial \== .nil then do
    if f~initial == "today" then return "2027-03-15"
    if f~initial == "empty" then return ""
    return f~initial
  end
  k = 0
  do g over lst~given
    k = k + 1
    if g~name == f~name then return lst~rows[1][k]
  end
  /* taken over when it is added: any value that it may have, and no 0 that hides a total */
  if f~type == "text" then return ""
  if ranges~hasIndex(f~name) then return max(ranges[f~name]~low, min(2, ranges[f~name]~high))
  return 2

/* the value of a reference in a state */
::method valueIn
  expose b
  use strict arg r, state
  if r~computed \== .nil then do
    own = .directory~new
    do name over self~operands(r~node~lst~cls, r~computed)
      own[name] = self~stateOf(state, r~node, name)
    end
    return b~evaluate(r~computed, own, r~node~lst~cls)
  end
  if r~field == .nil then return "2027-03-15"
  value = self~stateOf(state, r~node, r~name)
  if r~part == "month" then return value~left(7)
  if r~part == "year" then return value~left(4)
  return value

::method stateOf
  use strict arg state, node, name
  if state~hasIndex(node~id"."name) then return state[node~id"."name]
  do f over node~lst~columns
    if f~name == name then return self~plain(f, node~lst)
  end
  return 0

::method holds
  expose b
  use strict arg q, state
  left = self~valueIn(q~left, state)
  select
    when q~kind == "ref" then right = self~valueIn(q~right, state)
    when q~kind == "asked" then right = state["ask."q~right]
    when q~kind == "today" then right = b~dayPlus("2027-03-15", q~days)
    when q~kind == "values" then do
      found = .false
      do one over q~right
        if self~compare(left, "is", one, q~left~type) then found = .true
      end
      return found == (q~op == "is")
    end
    otherwise right = q~right
  end
  /* a day that is not there is before nothing and after nothing */
  if q~left~type == "date" & (left == "" | right == "") & wordPos(q~op, "is not") == 0 then return .false
  return self~compare(left, q~op, right, q~left~type)

::method compare
  use strict arg left, op, right, type
  numeric digits 20
  if type == "text" then do
    left = left~lower
    right = right~lower
    if op == "contains" then return left~pos(right) > 0
    if op == "begins" then return left~abbrev(right)
  end
  if type == "number" | type == "choice" then do
    left = left + 0
    right = right + 0
  end
  select case op
    when "is" then return left == right
    when "not" then return left \== right
    when "over" then return left > right
    when "under" then return left < right
    when "atleast" then return left >= right
    otherwise return left <= right
  end

/* what each value may be in the search: keys "1.price" -> values */
::method domainsOf
  expose b c ranges states domains keys steps
  use strict arg v
  keys = .directory~new
  do q over v~conds
    if q~left == .nil then iterate
    do r over .array~of(q~left, q~right)
      if \r~isA(.directory) then iterate
      if r~computed \== .nil then do name over self~operands(r~node~lst~cls, r~computed)
        self~domain(r~node~id"."name, b~valuesOf(c, ranges, name))
      end
      else if r~field \== .nil then self~domain(r~node~id"."r~name, self~some(r, q))
    end
    if q~kind == "asked" then self~domain("ask."q~right, self~some(q~left, q))
  end

::method domain
  expose keys
  use strict arg key, values
  if \keys~hasIndex(key) then keys[key] = .array~new
  do v over values
    if \keys[key]~hasItem(v) then keys[key]~append(v)
  end

::method some
  expose b c ranges
  use strict arg r, q
  near = .array~new
  if q~kind == "value" | q~kind == "values" then do
    near = q~right
    if \near~isA(.array) then near = .array~of(near)
  end
  out = .array~new
  select case r~type
    when "choice" then do n = 1 to r~choices~items
      out~append(n)
    end
    when "number" then do
      lim = .nil
      if ranges~hasIndex(r~name) then lim = ranges[r~name]
      do one over near
        if one~datatype("N") then out~appendAll(.array~of(one, one - 1, one + 1))
      end
      out~appendAll(b~valuesOf(c, ranges, r~name))
      if lim \== .nil then out = self~within(out, lim~low, lim~high)
    end
    when "date" then do
      near = near~copy
      if q~kind == "today" then near~append(b~dayPlus("2027-03-15", q~days))
      near~append("2027-03-15")
      do one over near
        if one == "" then iterate
        out~appendAll(.array~of(one, b~dayPlus(one, -1), b~dayPlus(one, 1)))
      end
      if q~kind \== "asked" & r~field~mayEmpty == .true then out~append("")
    end
    otherwise do
      do one over near
        if one \== "" then out~appendAll(.array~of(one~upper, "q"one"q", one"q"))
        else if r~field~minLen = 0 then out~append("")
      end
      out~appendAll(.array~of("mmm", "zmmmz", "other"))
    end
  end
  return out

::method within
  use strict arg values, low, high
  out = .array~new
  do v over values
    if v >= low & v <= high then out~append(v)
  end
  return out

/* a state in which every condition holds, but the one that is given; .nil when there is none */
::method search
  expose keys steps
  use strict arg v, broken
  steps = 0
  return self~deeper(v, broken, keys~allIndexes~sort, 1, .directory~new)

::method deeper
  expose keys steps
  use strict arg v, broken, names, at, state
  if at > names~items then return state~copy
  do value over keys[names[at]]
    steps = steps + 1
    if steps > 100000 then return .nil
    state[names[at]] = value
    fits = .true
    do q over v~conds while fits
      if q~left == .nil then iterate
      if \self~settled(q, state) then iterate
      fits = (self~holds(q, state) == (q \== broken))
    end
    if fits then do
      got = self~deeper(v, broken, names, at + 1, state)
      if got \== .nil then return got
    end
  end
  state~remove(names[at])
  return .nil

/* the nodes that the conditions of a view look at, and those on the way to them: what it
   only shows is not joined where it is only counted */
::method needed
  use strict arg v
  used = .set~of(1)
  do q over v~conds
    do r over .array~of(q~left, q~right)
      if \r~isA(.directory) then iterate
      at = r~node
      do while at~id > 1
        used~put(at~id)
        at = v~nodes[at~up]
      end
    end
  end
  out = .array~new
  do node over v~nodes
    if used~hasIndex(node~id) then out~append(node)
  end
  return out

/* does the state hold all that the condition reads? */
::method settled
  use strict arg q, state
  do r over .array~of(q~left, q~right)
    if \r~isA(.directory) then iterate
    if r~computed \== .nil then do name over self~operands(r~node~lst~cls, r~computed)
      if \state~hasIndex(r~node~id"."name) then return .false
    end
    else if r~field \== .nil then if \state~hasIndex(r~node~id"."r~name) then return .false
  end
  if q~kind == "asked" then return state~hasIndex("ask."q~right)
  return .true

/* what a column shows for the hits: for a line of several things, over all of them */
::method shows
  expose b
  use strict arg v, col, many
  numeric digits 20
  if col~sum == "count" then return many
  value = self~valueIn(col~ref, v~state)
  if col~sum == "total" then return value * many
  return value

::routine P42ViewBadName public
  use strict arg name
  if name == "" then return .true
  letters = xrange("a", "z")
  do w over name~makeArray(" ")
    if w == "" then return .true
    if w~verify(letters || xrange("0", "9")) > 0 | letters~pos(w~left(1)) == 0 then return .true
  end
  return .false

::routine P42ViewIsDay public
  use strict arg value
  parse var value year "-" month "-" day
  if value~length \= 10 | year~length \= 4 | month~length \= 2 then return .false
  if value~changestr("-", "")~verify("0123456789") \= 0 then return .false
  if year < 1000 | year > 8999 then return .false
  signal on syntax
  call date "B", year || month || day, "S"
  return .true
syntax:
  return .false

/* ------------------------------------------------------------------------------ the code */
::class P42ViewEmitter public

/* what stands between two single quotes: the sentences hold no quote, this makes sure */
::method text
  use strict arg value
  return "'"value~changestr("\", "\\")~changestr("'", "\'")"'"

::method operator
  use strict arg op
  select case op
    when "is" then return "="
    when "not" then return "<>"
    when "over" then return ">"
    when "under" then return "<"
    when "atleast" then return ">="
    when "atmost" then return "<="
    otherwise return op
  end

::method tuple
  use strict arg items
  out = ""
  do one over items
    out = out || one", "
  end
  return "("out~strip")"

::method label
  use strict arg lister, v, col
  r = col~ref
  if r \== .nil then if r~node~id = 1 & col~sum == "" & r~part == "" then return lister~label(r~node~lst~cls, r~name)
  return col~label

/* ---------- python3 */
::class P42ViewPython public subclass P42ViewEmitter

/* the place in the line of the database of a stored value */
::method place
  use strict arg em, node, name, selects, prefix = "t"
  sql = prefix || node~id"."em~snake(name)
  if name == "*number" then sql = prefix || node~id".number"
  if name == "day it was added" then sql = "SUBSTR("prefix || node~id".added, 1, 10)"
  at = selects~index(sql)
  if at == .nil then do
    selects~append(sql)
    at = selects~items
  end
  return at - 1

::method column
  use strict arg em, r, prefix
  if r~field == .nil then return "SUBSTR("prefix || r~node~id".added, 1, 10)"
  sql = prefix || r~node~id"."em~snake(r~name)
  if r~part == "month" then return "SUBSTR("sql", 1, 7)"
  if r~part == "year" then return "SUBSTR("sql", 1, 4)"
  return sql

::method from
  use strict arg em, nodes, prefix
  out = .array~of("FROM" em~snake(nodes[1]~lst~plural) prefix"1")
  do i = 2 to nodes~items
    node = nodes[i]
    out~append("JOIN" em~snake(node~lst~plural) prefix || node~id "ON" prefix || node~id".number =" prefix || node~up"."em~numberOf(node~lst~cls~name))
  end
  return out

/* the conditions that the database can answer: each .array~of(SQL, what stands at each ?, the
   asked value without which it is left out, or "") */
::method wheres
  use strict arg em, v, prefix, rest
  out = .array~new
  do q over v~conds
    if q~left == .nil then do
      if q~op == "open" then out~append(.array~of(prefix"1.closed = ''", .array~new, ""))
      else out~append(.array~of(prefix"1.closed <> ''", .array~new, ""))
      iterate
    end
    worked = (q~left~computed \== .nil)
    if q~kind == "ref" then if q~right~computed \== .nil then worked = .true
    if worked then do
      rest~append(q)
      iterate
    end
    values = .array~new
    left = self~column(em, q~left, prefix)
    day = (q~left~type == "date")
    if q~left~type == "text" then left = "LOWER("left")"
    op = self~operator(q~op)
    guard = ""
    if day & wordPos(q~op, "is not") == 0 then guard = left "<> '' AND "
    select
      when q~op == "contains" then test = "INSTR("left", ?) > 0"
      when q~op == "begins" then test = "INSTR("left", ?) = 1"
      when q~kind == "values" then do
        marks = ""
        do one over q~right
          marks = marks", ?"
        end
        word = "IN"
        if q~op == "not" then word = "NOT IN"
        test = left word "("marks~substr(3)")"
      end
      when q~kind == "ref" then do
        right = self~column(em, q~right, prefix)
        if q~left~type == "text" then right = "LOWER("right")"
        test = left op right
        if guard \== "" then guard = guard || right "<> '' AND "
      end
      otherwise test = left op "?"
    end
    select
      when q~kind == "ref" then nop
      when q~kind == "values" then do one over q~right
        values~append("('value'," self~literal(one, q~left~type)")")
      end
      when q~kind == "today" then values~append("('today'," q~days")")
      when q~kind == "asked" then values~append("('asked'," self~text(q~right)")")
      otherwise values~append("('value'," self~literal(q~right, q~left~type)")")
    end
    ask = ""
    if q~kind == "asked" then ask = q~right
    out~append(.array~of(guard || test, values, ask))
  end
  n = 0
  do h over v~has
    n = n + 1
    inner = prefix"k"n"_"
    nodes = .array~of(.directory~new)
    nodes[1]~lst = h~kid
    nodes[1]~id = 1
    if h~view \== .nil then nodes = .P42ViewBuilder~new(.nil, .nil, .nil)~needed(h~view)
    /* in (or not in) those that are named often enough by their parts: a database answers
       that once, and not for each line */
    owner = inner"1."em~numberOf(v~base~cls~name)
    more = .array~new
    if h~open then more~append(inner"1.closed = ''")
    values = .array~new
    if h~view \== .nil then do one over self~wheres(em, h~view, inner, .array~new)
      more~append(one[1])
      values~appendAll(one[2])
    end
    sql = "SELECT" owner self~from(em, nodes, inner)~toString("L", " ")
    if more~items > 0 then sql = sql "WHERE" more~toString("L", " AND ")
    word = "IN"
    many = h~number
    if h~op == "atmost" then do
      word = "NOT IN"
      many = many + 1
    end
    sql = sql "GROUP BY" owner
    if many > 1 then sql = sql "HAVING COUNT(*) >=" many
    out~append(.array~of(prefix"1.number" word "("sql")", values, ""))
  end
  return out

::method literal
  use strict arg value, type
  if type == "text" | type == "date" then return self~text(value~lower)
  return value

::method source
  use strict arg em, r, selects, made
  if r~computed \== .nil then do
    parts = .array~new
    do name over .P42ViewBuilder~new(.nil, .nil, .nil)~operands(r~node~lst~cls, r~computed)
      parts~append("('"em~snake(name)"'," self~place(em, r~node, name, selects)")")
    end
    line = "("em~pascal(r~node~lst~cls~name)", '"em~snake(r~name)"'," self~tuple(parts)")"
    at = made~index(line)
    if at == .nil then do
      made~append(line)
      at = made~items
    end
    return "('made'," at - 1")"
  end
  return self~place(em, r~node, r~name, selects)

::method emit
  use strict arg lister, c, em, out, dir, words
  L = .array~new
  imports = .array~new
  do v over c~views
    selects = .array~of("t1.number")
    made = .array~new
    rest = .array~new
    wheres = self~wheres(em, v, "t", rest)
    shows = .array~new
    place = 0
    order = "None"
    do col over v~columns
      if v~order == col then order = place
      place = place + 1
      r = col~ref
      line = "Show('"self~label(lister, v, col)~changestr("\", "\\")~changestr("'", "\'")"',"
      if r == .nil then line = line "0, 'number', way='count'"
      else do
        line = line self~source(em, r, selects, made)", '"r~type"'"
        if r~places > 0 then line = line", places="r~places
        if r~type == "choice" then line = line", choices="lister~tuple(r~choices)
        if col~sum \== "" then line = line", way='"col~sum"'"
        if r~part == "month" then line = line", part=7"
        if r~part == "year" then line = line", part=4"
      end
      if col~hidden then line = line", hidden=True"
      shows~append(line")")
    end
    tests = .array~new
    do q over rest
      right = "'value'," q~right
      if q~kind == "ref" then right = "'source'," self~source(em, q~right, selects, made)
      if q~kind == "asked" then right = "'asked', ('asked'," self~text(q~right)")"
      else if q~kind \== "ref" then right = "'value', ('value'," q~right")"
      if q~kind == "values" then do
        /* one of several numbers of a worked-out value: each is a test of its own */
        do one over q~right
          tests~append("("self~source(em, q~left, selects, made)", '<>', 'value', ('value'," one"))")
        end
        iterate
      end
      tests~append("("self~source(em, q~left, selects, made)", '"self~operator(q~op)"'," right")")
    end
    group = "None"
    if v~group \== .nil then do
      if v~group~whole then group = "("self~place(em, v~group~node, "*number", selects)", 0)"
      else do
        part = 0
        if v~group~part == "month" then part = 7
        if v~group~part == "year" then part = 4
        group = "("self~source(em, v~group, selects, made)"," part")"
      end
    end
    L~append("    # "v~text)
    L~append("    View('"v~name"', '"v~title"', '"v~base~plural"',")
    sql = .array~of("SELECT" selects~toString("L", ", "))
    sql~appendAll(self~from(em, v~nodes, "t"))
    do i = 1 to sql~items
      tail = ' "'
      if i = sql~items then tail = '",'
      L~append('         "'sql[i] || tail)
    end
    L~append("         (")
    do one over wheres
      ask = ""
      if one[3] \== "" then ask = ", ask='"one[3]"'"
      tail = ""
      if one[2]~items > 0 then tail = "," one[2]~toString("L", ", ")
      L~append('             Where("'one[1]'"'tail || ask"),")
    end
    L~append("         ),")
    L~append("         (")
    do one over shows
      L~append("             "one",")
    end
    L~append("         ),")
    more = ""
    if made~items > 0 then more = more", made="self~tuple(made)
    if tests~items > 0 then more = more", tests="self~tuple(tests)
    if group \== "None" then more = more", group="group
    if order \== "None" then more = more", order="order
    if v~down then more = more", down=True"
    if v~first > 0 then more = more", first="v~first
    if v~asks~items > 0 then do
      asks = .array~new
      do a over v~asks
        one = "Ask('"a~name"', '"a~name~left(1)~upper || a~name~substr(2)"', '"a~type"'"
        if a~type == "choice" then one = one"," lister~tuple(a~choices)
        asks~append(one")")
      end
      more = more", asks="self~tuple(asks)
    end
    if v~roles \== .nil then more = more", roles="lister~tuple(v~roles)
    L[L~items] = "         )"more"),"
    do r over self~refs(v)
      if r~computed \== .nil then do
        line = "from" em~module(r~node~lst~cls~name) "import" em~pascal(r~node~lst~cls~name)
        if \imports~hasItem(line) then imports~append(line)
      end
    end
  end
  mine = words~copy
  mine["VIEWS"] = L
  mine["IMPORTS"] = imports
  out~append(em~file(dir"views.py", .P42SignIn~text("views_py", .false, mine)))
  T = .array~new
  do v over c~views
    self~testOf(lister, c, em, v, T)
  end
  mine["TESTS"] = T
  out~append(em~file(dir"test_views.py", .P42SignIn~text("test_views_py", .false, mine)))
  em~addRun(dir, "python3 test_views.py")

::method refs
  use strict arg v
  out = .array~new
  do q over v~conds
    if q~left == .nil then iterate
    out~append(q~left)
    if q~kind == "ref" then out~append(q~right)
  end
  do col over v~columns
    if col~ref \== .nil then out~append(col~ref)
  end
  if v~group \== .nil then if \v~group~whole then out~append(v~group)
  return out

::method dict
  use strict arg given
  out = ""
  do key over given~allIndexes~sort
    out = out", '"key"':" self~text(given[key])
  end
  return "{"out~substr(3)"}"

::method testOf
  use strict arg lister, c, em, v, T
  T~append("# ----" v~name)
  T~append("view = [one for one in VIEWS if one.name == '"v~name"'][0]")
  T~append("view.clock = lambda: '2027-03-15'")
  T~append("lists = empty()")
  T~append("check(view.lines(lists) == [], '"v~name": nothing is in it when there is nothing')")
  if \v~tested then do
    em~notes~append("the view '"v~name"' has no derived test of its conditions: look at it with your own data before you trust it.")
    T~append("check('<li>' not in view.page(lists), '"v~name": its page is there')")
    return
  end
  self~putLines(em, v, T, .false)
  T~append("lines = view.lines(lists," self~dict(v~given)")")
  many = v~hits~items
  if v~group \== .nil then T~append("check(len(lines) == 1, '"v~name": one line for" many "things that have the same')")
  else do
    want = many
    if v~first > 0 then want = min(many, v~first)
    nums = .array~new
    do i = 1 to want
      nums~append(v~hits[i])
    end
    if v~leads & v~first > 0 then T~append("check(len(lines) ==" want "and lines[0][0] ==" v~hits[1]", '"v~name": the first" v~first", and the one that comes first is there')")
    else T~append("check([number for number, values in lines] == ["nums~toString("L", ", ")"], '"v~name": what fits is in it, and in its order')")
  end
  place = -1
  do col over v~columns
    if col~hidden then iterate
    place = place + 1
    value = col~expect
    if col~ref \== .nil then if col~ref~type == "text" | col~ref~type == "date" then value = self~text(value)
    T~append("check(alike(lines[0][1]["place"]," value"), '"v~name": the" col~label~translate(" ", "'\")"')")
  end
  T~append("check(view.page(lists," self~text(self~query(v~given))").count('<li>') == len(lines), '"v~name": its page has a card for each line')")
  do late over .array~of(.false, .true)
   if late then self~putLines(em, v, T, .true)
   do f over v~fails
    if f[4] \== late then iterate
    if f[5] == .true then T~append("check("f[2] "in [number for number, values in view.lines(lists," self~dict(f[3])")]," self~text(v~name": in it on the edge of this:" f[1])")")
    else T~append("check("f[2] "not in [number for number, values in view.lines(lists," self~dict(f[3])")]," self~text(v~name": not in it when this does not hold:" f[1])")")
   end
  end
  do a over v~asks
    T~append("check(len(view.lines(lists)) >= len(lines), '"v~name": what is left open limits nothing')")
    if a~type \== "text" then T~append("check(refused(view.lines, lists, {'"a~name"': 'no such value'}), '"v~name": a" a~name "that is none is refused')")
    leave
  end
  T~append("check(refused(view.lines, lists, {'no such': '1'}), '"v~name": a value that it does not ask for is refused')")

::method putLines
  use strict arg em, v, T, late
  do one over v~things
    if (one~late == .true) \== late then iterate
    names = "number"
    marks = one~number
    do k = 1 to one~owners~items
      names = names"," em~numberOf(one~lst~owners[k]~cls~name)
      marks = marks"," one~owners[k]
    end
    do f over one~lst~columns
      names = names"," em~snake(f~name)
      value = one~values[f~name]
      if f~type == "text" then value = self~text(value)
      marks = marks"," value
    end
    if one~lst~stamp then do
      names = names", added"
      marks = marks", '2027-03-15 09:00:00'"
    end
    if one~lst~closable then do
      names = names", closed"
      marks = marks", '"one~closed"'"
    end
    T~append("put(lists, '"one~lst~plural"', '"em~snake(one~lst~plural)"', '"names"', ("marks",))")
  end

::method query
  use strict arg given
  out = ""
  do key over given~allIndexes~sort
    out = out"&"key~changestr(" ", "+")"="given[key]
  end
  return out~substr(2)

/* ---------- ooRexx */
::class P42ViewRexx public subclass P42ViewEmitter

::method operator
  use strict arg op
  if op == "not" then return "\="
  return self~operator:super(op)

::method text
  use strict arg value
  return '"'value~changestr('"', '""')'"'

::method source
  use strict arg em, r
  if r~field == .nil & r~computed == .nil then return ".array~of("r~node~id', "*added")'
  return ".array~of("r~node~id', "'em~camel(r~name)'")'

::method array
  use strict arg items
  return ".array~of("items~toString("L", ", ")")"

::method literal
  use strict arg value, type
  if type == "number" | type == "choice" then return value
  return self~text(value)

::method words
  use strict arg items
  out = .array~new
  do one over items
    out~append(self~text(one))
  end
  return self~array(out)

::method partOf
  use strict arg r
  if r~part == "month" then return 7
  if r~part == "year" then return 4
  return 0

::method emit
  use strict arg lister, c, em, out, dir, words
  L = .array~new
  do v over c~views
    L~append("")
    L~append("  /*" v~text "*/")
    L~append("  v = .View~new("self~text(v~name)"," self~text(v~title)"," self~text(v~base~plural)")")
    L~append("  views["self~text(v~name)"] = v")
    do node over v~nodes
      L~append("  v~nodes~append(.array~of("self~text(node~lst~plural)"," node~up"))")
    end
    do q over v~conds
      if q~left == .nil then do
        shut = ".false"
        if q~op == "closed" then shut = ".true"
        L~append('  v~conds~append(.array~of("", "", "closed",' shut', ""))')
        iterate
      end
      select case q~kind
        when "ref" then right = '"source",' self~source(em, q~right)
        when "asked" then right = '"asked",' self~text(q~right)
        when "today" then right = '"today",' q~days
        when "values" then do
          each = .array~new
          do one over q~right
            each~append(self~literal(one, q~left~type))
          end
          right = '"values",' self~array(each)
        end
        otherwise right = '"value",' self~literal(q~right, q~left~type)
      end
      L~append("  v~conds~append(.array~of("self~source(em, q~left)"," self~text(self~operator(q~op))"," right"," self~text(q~left~type)"))")
    end
    do h over v~has
      under = ".nil"
      if h~view \== .nil then under = "views["self~text(h~view~name)"]"
      op = ">="
      if h~op == "atmost" then op = "<="
      shut = ".false"
      if h~open then shut = ".true"
      L~append("  v~has~append(.array~of("self~text(h~kid~plural)"," under', "'op'",' h~number"," shut"))")
    end
    place = 0
    do col over v~columns
      place = place + 1
      if v~order == col then L~append("  v~order =" place)
      hidden = ".false"
      if col~hidden then hidden = ".true"
      label = self~text(self~label(lister, v, col))
      if col~ref == .nil then L~append("  v~columns~append(.array~of("label', .nil, "number", 0, .nil, "count", 0,' hidden"))")
      else do
        r = col~ref
        choices = ".nil"
        if r~type == "choice" then choices = self~words(r~choices)
        L~append("  v~columns~append(.array~of("label"," self~source(em, r)"," self~text(r~type)"," r~places"," choices"," self~text(col~sum)"," self~partOf(r)"," hidden"))")
      end
    end
    if v~group \== .nil then do
      if v~group~whole then L~append("  v~group = .array~of(.array~of("v~group~node~id', "*number"), 0)')
      else L~append("  v~group = .array~of("self~source(em, v~group)"," self~partOf(v~group)")")
    end
    if v~down then L~append("  v~down = .true")
    if v~first > 0 then L~append("  v~first =" v~first)
    do a over v~asks
      choices = ".nil"
      if a~type == "choice" then choices = self~words(a~choices)
      L~append("  v~asks["self~text(a~name)"] = .array~of("self~text(a~type)"," choices")")
    end
    if v~roles \== .nil then L~append("  v~roles =" self~words(v~roles))
  end
  mine = words~copy
  mine["VIEWS"] = L
  out~append(em~file(dir"views.cls", .P42SignIn~text("views_cls", .false, mine)))
  T = .array~new
  requires = .array~new
  do v over c~views
    self~testOf(lister, c, em, v, T, requires)
  end
  mine["TESTS"] = T
  mine["REQUIRES"] = requires
  out~append(em~file(dir"test_views.rex", .P42SignIn~text("test_views_rex", .false, mine)))
  em~addRun(dir, "rexx test_views.rex")

/* the values that the class wants: the typed ones, and those that are taken over from elsewhere */
::method putLines
  use strict arg lister, c, em, v, T, late
  do one over v~things
    if (one~late == .true) \== late then iterate
    /* made as the class wants it, and then put in the state of the test */
    T~append("thing = ."em~pascal(one~lst~cls~name)"~new("self~madeWith(lister, c, one~lst)")")
    do f over one~lst~columns
      T~append("thing~"em~camel(f~name) "=" self~literal(one~values[f~name], copies("number", f~type \== "text") || copies("text", f~type == "text")))
    end
    T~append("owners = .directory~new")
    do k = 1 to one~owners~items
      T~append("owners["self~text(one~lst~owners[k]~plural)"] =" one~owners[k])
    end
    T~append("lists["self~text(one~lst~plural)"]~put("one~number", thing, owners," self~text(one~closed)")")
  end

::method madeWith
  use strict arg lister, c, lst
  out = .array~new
  do f over lst~columns
    if f~initial \== .nil then iterate
    at = lst~given~index(f)
    if at \== .nil then out~append(self~literal(lst~rows[1][at], copies("number", f~type \== "text") || copies("text", f~type == "text")))
    else if f~type == "text" then out~append(self~text("x"~copies(max(1, f~minLen))))
    else if c~ranges~hasIndex(f~name) then out~append(c~ranges[f~name]~low)
    else out~append(1)
  end
  return out~toString("L", ", ")

::method given
  use strict arg T, given
  T~append("given = .directory~new")
  do key over given~allIndexes~sort
    T~append("given["self~text(key)"] =" self~text(given[key]))
  end

::method testOf
  use strict arg lister, c, em, v, T, requires
  T~append("/* ----" v~name "*/")
  T~append("view = appViews()["self~text(v~name)"]")
  T~append('view~clock = "2027-03-15 12:00:00"')
  T~append("lists = .directory~new")
  do lst over c~lists
    T~append("lists["self~text(lst~plural)"] = .StandIn~new")
    line = '::requires "'em~module(lst~cls~name)'.cls"'
    if \requires~hasItem(line) then requires~append(line)
  end
  T~append("call check view~lines(lists)~items = 0," self~text(v~name": nothing is in it when there is nothing"))
  if \v~tested then return
  self~putLines(lister, c, em, v, T, .false)
  self~given(T, v~given)
  T~append("lines = view~lines(lists, given)")
  many = v~hits~items
  if v~group \== .nil then T~append("call check lines~items = 1," self~text(v~name": one line for" many "things that have the same"))
  else do
    want = many
    if v~first > 0 then want = min(many, v~first)
    nums = ""
    do i = 1 to want
      nums = nums v~hits[i]
    end
    if v~leads & v~first > 0 then T~append("call check lines~items =" want "& lines[1][1] =" v~hits[1]"," self~text(v~name": the first" v~first", and the one that comes first is there"))
    else T~append("call check numbers(lines) == "self~text(nums~strip)"," self~text(v~name": what fits is in it, and in its order"))
  end
  place = 0
  do col over v~columns
    if col~hidden then iterate
    place = place + 1
    value = col~expect
    type = "number"
    if col~ref \== .nil then type = col~ref~type
    T~append("call check lines[1][2]["place"] =" self~literal(value, type)"," self~text(v~name": the" col~label))
  end
  do late over .array~of(.false, .true)
   if late then self~putLines(lister, c, em, v, T, .true)
   do f over v~fails
    if f[4] \== late then iterate
    self~given(T, f[3])
    if f[5] == .true then T~append("call check numbers(view~lines(lists, given))~wordPos("f[2]") > 0," self~text(v~name": in it on the edge of this:" f[1]))
    else T~append("call check numbers(view~lines(lists, given))~wordPos("f[2]") = 0," self~text(v~name": not in it when this does not hold:" f[1]))
   end
  end
  if v~asks~items > 0 then T~append("call check view~lines(lists)~items >= lines~items," self~text(v~name": what is left open limits nothing"))
  do a over v~asks
    if a~type == "text" then iterate
    T~append("given = .directory~new")
    T~append("given["self~text(a~name)'] = "no such value"')
    T~append("call check refused(view, lists, given)," self~text(v~name": a" a~name "that is none is refused"))
    leave
  end
  T~append("given = .directory~new")
  T~append('given["no such"] = 1')
  T~append("call check refused(view, lists, given)," self~text(v~name": a value that it does not ask for is refused"))

::requires "Plan42SignIn.cls"
