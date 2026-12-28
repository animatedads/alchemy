/* GsmRelate.cls -- relations between named things, read before anything is
 *  calculated.
 *
 *  Architecture: Tom Dyer. Design proposals, passed on by Tom Dyer on 22
 *  December 2026: ChatGPT ("Parse relationships before calculating ... make
 *  the reader produce an expression graph with explicit references") and
 *  Gemini (a comparison is a directed edge between two things, never a
 *  holding; a rate the problem states shadows the units table). Code:
 *  Claude (Fable 5.2), 2026-12-22.
 *
 *  A problem is read as statements about named things:
 *    "Jar A has 28 marbles"                          A = 28
 *    "Jar B has 12 more marbles than jar A"          B = A + 12
 *    "Jar C has twice as many marbles as jar B"      C = 2 x B
 *    "Steve is eight pounds lighter than Jim"        Steve = Jim - 8
 *  Each is the line  left = k x right + c. The lines are solved in either
 *  direction until every named thing has a value. The question must ask for
 *  the total, or for one named thing.
 *
 *  The things compared are named ("Steve", "jar B"), or kinds ("twice as
 *  many stone beads as crystal beads"), or days ("half as many on Tuesday as
 *  on Monday"). A line may carry both parts: "three fewer than twice as many
 *  cows as pigs" is cows = 2 x pigs - 3.
 *
 *  It answers only when every number in the problem was used by a statement
 *  it understood (or is the count of the things named). Anything else: .nil,
 *  and the caller goes on as before.
 *
 *  GsmRelate~new~solve(sentences) -> Directory value, graph (the statements,
 *  as text), or .nil.   sentences: as GsmReader~sentences gives them.
 */
::class GsmRelate public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-22"

::method solve
  expose why
  use strict arg sents
  why = ""
  numeric digits 30
  plus = "more taller older heavier farther further longer greater higher bigger larger faster"
  minus = "fewer less lighter shorter younger smaller slower lower"
  ask = "how what calculate find determine"
  totals = "altogether total combined together sum"
  days = "monday tuesday wednesday thursday friday saturday sunday yesterday today tomorrow morning afternoon evening night"
  /* words that call for arithmetic. A statement is read only when each of
     them in it was used; one left over means the statement says more than
     was understood, and nothing is answered. */
  signals = "third thirds quarter quarters half halves fifth tenth % percent each per every apiece total combined altogether" -
            "between together sum average times twice double thrice triple more fewer less remaining left rest" -
            plus minus "difference split shared share equally doubled tripled increased decreased another additional extra"
  /* v0.21: a value at another time ("in two years", "next year", "3 years
     ago") is not the value the statements give; the number of years was
     being taken for a count of the people */
  do st over sents
    do i = 1 to st~items
      w = st[i]["w"]
      if wordpos(w, "next later ago hence") > 0 then return self~no("a value at another time")
      if wordpos(w, "in after within") = 0 | i + 2 > st~items then iterate
      if st[i + 1]["num"] == "" then iterate
      if wordpos(st[i + 2]["w"], "year years month months week weeks day days hour hours") > 0 then return self~no("a value at another time")
    end
  end
  keys = .array~new           /* the things, in order */
  rels = .array~new           /* left k c right */
  value = .directory~new
  graph = .array~new
  plain = .array~new          /* clauses that state an amount, read second */
  question = .nil
  /* clauses: cut at while, and, but, a comma before a new statement, and
     where the question starts */
  do s over sents
    cur = .array~new; inAsk = .false
    do i = 1 to s~items
      t = s[i]; w = t["w"]
      if \inAsk & wordpos(w, ask) > 0 then do
        if cur~items > 0 then plain~append(cur)
        cur = .array~new; inAsk = .true
      end
      /* "William and Harry played 15 rounds": one statement about both */
      joint = .false
      if w == "and" & i > 1 & i < s~items then joint = (self~nameAt(s, i - 1) \== "" & self~nameAt(s, i + 1) \== "")
      if \inAsk & \joint & (wordpos(w, "while and but") > 0 | w == ";") then do
        if cur~items > 0 then plain~append(cur)
        cur = .array~new
        iterate
      end
      cur~append(t)
    end
    if cur~items > 0 then do
      if inAsk then do
        if question \== .nil then return self~no("two questions")
        question = cur
      end
      else plain~append(cur)
    end
  end
  if question == .nil then return self~no("no question")
  /* first the comparisons: they say which things the problem is about */
  amounts = .array~new
  counted = .array~new
  do toks over plain
    sign = 0; times = ""; c = ""; hasThan = .false; asAt = .array~new; thanAt = 0; thatAt = 0; markAt = 0
    nnum = 0; pct = .false; numberOf = .false
    do i = 1 to toks~items
      t = toks[i]; w = t["w"]
      nx = ""; if i < toks~items then nx = toks[i + 1]["w"]
      if w == "than" then do; hasThan = .true; thanAt = i; end
      if w == "as" then asAt~append(i)
      if w == "that" then thatAt = i
      if (w == "number" | w == "amount") & nx == "of" then numberOf = .true
      if wordpos(w, plus) > 0 & sign = 0 then do; sign = 1; if markAt = 0 then markAt = i; end
      if wordpos(w, minus) > 0 & sign = 0 then do; sign = -1; if markAt = 0 then markAt = i; end
      if w == "twice" | w == "double" then do; times = 2; markAt = i; end
      if w == "thrice" | w == "triple" then do; times = 3; markAt = i; end
      if w == "half" then do; times = 1 / 2; markAt = i; end
      if t["num"] \== "" then do
        nnum = nnum + 1
        if nx == "times" then do; times = t["num"]; markAt = i + 1; end
        else if (nx == "%" | nx == "percent") then do; times = t["num"] / 100; markAt = i + 1; pct = .true; end
        else if c == "" then c = t["num"]
        else c = "many"
      end
    end
    /* is it a comparison? "N more X than", "twice as many X as",
       "N times more than", "half the number of X that/as" */
    refAt = 0
    select
      when times \== "" & asAt~items >= 2 then refAt = asAt[asAt~items]
      when times \== "" & hasThan & sign \= 0 then refAt = thanAt
      when times \== "" & thatAt > markAt & numberOf then refAt = thatAt
      when times \== "" & asAt~items = 1 then if asAt[1] > markAt + 1 then refAt = asAt[1]
      when times == "" & hasThan & sign \= 0 & c \== "" then refAt = thanAt
      otherwise nop
    end
    if refAt = 0 then do
      if times \== "" & nnum = 0 then return self~no("statement not read:" self~text(toks))
      amounts~append(toks)
      iterate
    end
    if c == "many" then return self~no("statement not read:" self~text(toks))
    /* every signal word here must be one this comparison used */
    used = 0
    do t over toks
      if wordpos(t["w"], signals) > 0 then used = used + 1
    end
    allowed = (sign \= 0) + (times \== "")
    if pct then allowed = allowed + 0
    if used > allowed then return self~no("statement not read:" self~text(toks))
    k = 1; if times \== "" then k = times
    /* "50% more than": one and a half times; "N times more than" is said
       both ways, and is not guessed */
    if times \== "" & hasThan & sign \= 0 & asAt~items < 2 then do
      if \pct | c \== "" then return self~no("statement not read:" self~text(toks))
      k = 1 + sign * times
    end
    add = 0
    if times == "" then add = sign * c
    else if c \== "" then do
      /* "3 more than twice as many": the number and its sign stand before the multiple */
      if sign = 0 then return self~no("statement not read:" self~text(toks))
      add = sign * c
    end
    /* the thing compared with: a name, a day, or a kind */
    right = ""; rightIs = ""
    do i = refAt + 1 to toks~items
      e = self~nameAt(toks, i)
      if e \== "" then do; right = e; rightIs = "name"; leave; end
      if wordpos(toks[i]["w"], days) > 0 then do; right = toks[i]["w"]; rightIs = "day"; leave; end
    end
    if right == "" then do
      right = self~kindFrom(toks, refAt + 1, toks~items)
      rightIs = "kind"
    end
    if right == "" then return self~no("statement not read:" self~text(toks))
    /* "as she finished last month": a time, not a thing */
    if rightIs == "kind" then do tw over right~makeArray(" ")
      if wordpos(tw, "month week year day hour minute time last next this") > 0 then return self~no("statement not read:" self~text(toks))
    end
    left = ""
    select
      when rightIs == "name" then do i = 1 to refAt - 1
        e = self~nameAt(toks, i)
        if e \== "" then do; left = e; leave; end
      end
      when rightIs == "day" then do i = 1 to refAt - 1
        if wordpos(toks[i]["w"], days) > 0 then do; left = toks[i]["w"]; leave; end
      end
      otherwise do
        /* the kind after "as many", "more", "the number of" */
        from = markAt + 1
        do i = markAt + 1 to refAt - 1
          if wordpos(toks[i]["w"], "many much number amount") > 0 then from = i + 1
          if wordpos(toks[i]["w"], plus minus) > 0 then from = i + 1
        end
        left = self~kindFrom(toks, from, refAt - 1)
        /* "twice as many cans of orange pop as of cherry soda": the kind is what the cans hold */
        do i = from to refAt - 2
          if toks[i]["w"] == "of" then do
            ofKind = self~kindFrom(toks, i + 1, refAt - 1)
            if ofKind \== "" then left = ofKind
            leave
          end
        end
        /* "a dog has 3 less lives than a cat", "the first school had twice
           as many students as the second school": what follows is one
           owner, so the other owner is the subject */
        if refAt < toks~items then if wordpos(toks[refAt + 1]["w"], "a an the his her their my our") > 0 then do
          left = self~kindFrom(toks, 1, markAt - 1)
          if left == "" then return self~no("statement not read:" self~text(toks))
        end
      end
    end
    /* "the first lady ... the second lady": told apart only by order, which
       is not followed from line to line */
    if wordpos(left~word(1), "second third fourth last") > 0 | wordpos(right~word(1), "second third fourth last") > 0 then return self~no("statement not read:" self~text(toks))
    if left == "" | left == right then return self~no("statement not read:" self~text(toks))
    /* what is being counted on this line: "pencils", "rounds" */
    ck = ""
    do i = max(1, markAt) to refAt - 1
      if wordpos(toks[i]["w"], "many much number amount") > 0 | wordpos(toks[i]["w"], plus minus) > 0 then ck = self~kindFrom(toks, i + 1, refAt - 1)
    end
    if ck == "" & markAt > 1 then ck = self~kindFrom(toks, markAt - 1, markAt - 1)
    if ck \== "" then counted~append(ck~word(ck~words))
    rels~append(.array~of(left, k, add, right))
    if \keys~hasItem(left) then keys~append(left)
    if \keys~hasItem(right) then keys~append(right)
    line = left "="
    if k \= 1 then line = line k "x"
    line = line right
    if add > 0 then line = line "+" add
    if add < 0 then line = line "-" abs(add)
    graph~append(line)
  end
  if rels~items = 0 then return self~no("no comparison between two things")
  /* then the amounts: each number must be the amount of one of the things,
     or the count of them */
  counts = .array~new
  total = ""
  do toks over amounts
    hasNum = .false
    do t over toks
      if t["num"] \== "" then hasNum = .true
    end
    /* a total for all the things: "have 50 pencils combined", "William
       and Harry played 15 rounds", "$3 between them" */
    nn = 0; nv = ""; tot = 0; other = 0; named = 0
    do i = 1 to toks~items
      t = toks[i]
      if t["num"] \== "" then do; nn = nn + 1; nv = t["num"]; end
      if wordpos(t["w"], "combined together total altogether between") > 0 then tot = tot + 1
      else if wordpos(t["w"], signals) > 0 then other = other + 1
      e = self~nameAt(toks, i)
      if e \== "" then if keys~hasItem(e) then named = named + 1
    end
    if other > 0 then return self~no("statement not read:" self~text(toks))
    if nn = 1 & (tot > 0 | named = keys~items) & (named = 0 | named = keys~items) & keys~items > 1 then do
      /* the total must count what the lines count: 70 cents is not a
         number of nickels and dimes */
      tk = ""
      do i = 1 to toks~items
        if toks[i]["num"] \== "" then do
          if toks[i]["money"] then tk = "$"
          else do
            tk = self~kindFrom(toks, i + 1, toks~items)
            tk = tk~word(max(1, tk~words))
          end
        end
      end
      if tk == "$" | (tk \== "" & \counted~hasItem(tk) & \keys~hasItem(tk)) then return self~no("statement not read:" self~text(toks))
      if total \== "" then if total \= nv then return self~no("two totals")
      total = nv
      graph~append("all together =" nv)
      iterate
    end
    if tot > 0 then return self~no("statement not read:" self~text(toks))
    owner = ""
    do i = 1 to toks~items
      e = self~nameAt(toks, i)
      if e \== "" then if keys~hasItem(e) then do; owner = e; leave; end
      if wordpos(toks[i]["w"], days) > 0 then if keys~hasItem(toks[i]["w"]) then do; owner = toks[i]["w"]; leave; end
    end
    /* "a cat has 9 lives": the subject is one of the things */
    if owner == "" then do
      subj = self~kindFrom(toks, 1, toks~items)
      if keys~hasItem(subj) then owner = subj
      else if subj~words = 2 then if keys~hasItem(subj~word(2)) then owner = subj~word(2)
    end
    do i = 1 to toks~items
      if toks[i]["num"] == "" then iterate
      /* "3 of his friends": a part of something, not an amount of it */
      if i + 1 < toks~items then if toks[i + 1]["w"] == "of" & wordpos(toks[i + 2]["w"], "them us") = 0 then return self~no("statement not read:" self~text(toks))
      key = owner
      if key == "" then do
        two = self~kindFrom(toks, i + 1, toks~items)
        if keys~hasItem(two) then key = two
        else if two~words = 2 then if keys~hasItem(two~word(2)) then key = two~word(2)
      end
      if key == "" then do; counts~append(toks[i]["num"]); iterate; end
      if value~hasIndex(key) then if value[key] \= toks[i]["num"] then return self~no("two values for one thing")
      value[key] = toks[i]["num"]
      graph~append(key "=" toks[i]["num"])
    end
  end
  do v over counts
    if v \= keys~items then return self~no("a number is left over")
  end
  /* the question: the total, or one of the things */
  wantTotal = .false; wantKey = ""
  do i = 1 to question~items
    w = question[i]["w"]
    if wordpos(w, signals) > 0 & wordpos(w, totals) = 0 then return self~no("the question asks for more than a total or a thing")
    if wordpos(w, "required need needs needed tie tying enough must should if after before now still") > 0 then return self~no("the question asks for more than a total or a thing")
    if question[i]["num"] \== "" then if question[i]["num"] \= keys~items then return self~no("a number in the question")
    if wordpos(w, totals) > 0 | w == "all" then wantTotal = .true
    e = self~nameAt(question, i)
    if e \== "" then if keys~hasItem(e) then wantKey = e
    if wordpos(w, days) > 0 then if keys~hasItem(w) then wantKey = w
  end
  asked = .array~new
  do i = 1 to question~items
    e = self~nameAt(question, i)
    if e \== "" then if keys~hasItem(e) then if \asked~hasItem(e) then asked~append(e)
  end
  /* "how much do Rick and Sean have?" without a word for the total */
  if \wantTotal & asked~items > 1 then return self~no("the question names two things and no total")
  /* "how many pens in all", when one of the things is pencils: the total
     asked for is not the total of everything */
  if wantTotal & asked~items = 0 then do
    heads = 0; others = 0
    do nm over keys
      hw = nm~word(nm~words); hit = .false
      do i = 1 to question~items; if self~kindFrom(question, i, i) == hw then hit = .true; end
      if hit then heads = heads + 1; else others = others + 1
    end
    if heads > 0 & others > 0 then return self~no("the question asks for the total of only some of the things")
  end
  /* one amount for several of the things: "Snap, Crackle and Pop spend $150",
     "$300 on a shirt and shoes". Read as the total above, or not at all */
  if total == "" then do st over sents
    nums = 0; do t over st; if t["num"] \== "" then nums = nums + 1; end
    if nums = 0 then iterate
    last = ""; joined = .false
    do i = 1 to st~items
      w = st[i]["w"]
      if wordpos(w, ask) > 0 then leave
      if w == "and" then do; joined = (last \== ""); iterate; end
      if w == "," | w == "" then iterate
      if wordpos(w, "a an the his her their some") > 0 then iterate
      e = self~nameAt(st, i); if e == "" then e = self~kindFrom(st, i, i)
      if e \== "" then if \keys~hasItem(e) then e = ""
      if joined & e \== "" & e \== last then return self~no("one amount for several things")
      joined = .false; last = e
    end
  end
  /* asked in hours, told in minutes: this reader does not convert */
  units = "second minute hour day week month year inch foot feet yard mile meter metre kilometer kilometre centimeter centimetre ounce pound ton gram kilogram cent dollar dozen"
  askUnit = ""
  do i = 1 to question~items
    u = self~singular(question[i]["w"]); if wordpos(u, units) > 0 then do; askUnit = u; leave; end
  end
  if askUnit \== "" then do st over sents
    do i = 1 to st~items - 1
      if st[i]["num"] == "" then iterate
      u = self~singular(st[i + 1]["w"])
      if st[i]["money"] then u = "dollar"
      if wordpos(u, units) > 0 & u \== askUnit then return self~no("asked in one unit, told in another")
    end
  end
  if \wantTotal & wantKey == "" then do i = 1 to question~items - 1
    if question[i]["w"] \== "many" & question[i]["w"] \== "much" then iterate
    two = self~kindFrom(question, i + 1, question~items)
    if keys~hasItem(two) then wantKey = two
    else if two~words = 2 then if keys~hasItem(two~word(2)) then wantKey = two~word(2)
  end
  /* "how many lives does a dog have?": the thing is named later in the question */
  if \wantTotal & wantKey == "" then do
    found = .array~new
    do i = 1 to question~items
      one = self~kindFrom(question, i, i)
      if one \== "" then if keys~hasItem(one) then if \found~hasItem(one) then found~append(one)
      if i < question~items then do
        two = self~kindFrom(question, i, i + 1)
        if two~words = 2 then if keys~hasItem(two) then if \found~hasItem(two) then found~append(two)
      end
    end
    if found~items = 1 then wantKey = found[1]
  end
  if \wantTotal & wantKey == "" then return self~no("the question asks neither the total nor one of the things")
  /* solve. Every thing is written as a x + b in one unknown x (the first
     thing), following the lines either way; x then comes from a stated
     amount, or from the total of all the things. */
  ca = .directory~new; cb = .directory~new
  ca[keys[1]] = 1; cb[keys[1]] = 0
  changed = .true
  do while changed
    changed = .false
    do r over rels
      l = r[1]; k = r[2]; c = r[3]; g = r[4]
      if ca~hasIndex(g) & \ca~hasIndex(l) then do; ca[l] = k * ca[g]; cb[l] = k * cb[g] + c; changed = .true; end
      if ca~hasIndex(l) & \ca~hasIndex(g) & k \= 0 then do; ca[g] = ca[l] / k; cb[g] = (cb[l] - c) / k; changed = .true; end
    end
  end
  do nm over keys
    if \ca~hasIndex(nm) then return self~no("a thing has no value")
  end
  x = ""
  do nm over keys
    if \value~hasIndex(nm) then iterate
    if ca[nm] = 0 then iterate
    xv = (value[nm] - cb[nm]) / ca[nm]
    if x \== "" then if abs(x - xv) > 0.000000001 then return self~no("the statements disagree")
    x = xv
  end
  if x == "" & total \== "" then do
    sa = 0; sb = 0
    do nm over keys; sa = sa + ca[nm]; sb = sb + cb[nm]; end
    if sa = 0 then return self~no("a thing has no value")
    x = (total - sb) / sa
  end
  else if total \== "" then do
    /* an amount and a total both stated: they must agree */
    sum = 0
    do nm over keys; sum = sum + ca[nm] * x + cb[nm]; end
    if abs(sum - total) > 0.000000001 then return self~no("the statements disagree")
  end
  if x == "" then return self~no("a thing has no value")
  do nm over keys
    v = ca[nm] * x + cb[nm]
    /* division along the lines leaves a hair of error: 47.9999... is 48 */
    if abs(v - format(v, , 0)) < 0.000000001 then v = format(v, , 0) + 0
    value[nm] = v
    if value[nm] < 0 then return self~no("a value below nothing")
  end
  do r over rels
    if abs(value[r[1]] - (r[2] * value[r[4]] + r[3])) > 0.000001 then return self~no("the statements disagree")
  end
  /* counts of things come out whole; a part of a thing means a statement was misread */
  do nm over keys
    if value[nm] \= value[nm] % 1 then return self~no("a value that is not whole")
  end
  out = .directory~new
  if wantTotal then do
    /* "how many do Bill and Harry have combined": only those named */
    part = .array~new
    do i = 1 to question~items
      e = self~nameAt(question, i)
      if e \== "" then if keys~hasItem(e) then if \part~hasItem(e) then part~append(e)
    end
    if part~items < 2 then part = keys
    sum = 0
    do nm over part; sum = sum + value[nm]; end
    out["value"] = sum
    graph~append("asked: the total of" part~makeString("L", ", "))
  end
  else do
    out["value"] = value[wantKey]
    graph~append("asked:" wantKey)
  end
  out["graph"] = graph~makeString("L", "; ")
  return out

/* a kind of thing in tokens from..to: up to two words, the last made
   singular ("crystal beads" -> "crystal bead"); "" if none */
::method kindFrom
  use strict arg toks, from, to
  stop = "as than that of the a an in on at to for with from by is are was were has have had does do did he she they it" -
         "his her their there and or but if each every this these those who which what when then so also only just many much" -
         "more fewer less number amount times total altogether will would can could be been being not no" -
         "started start out began begin originally initially before first ago already now used"
  words = .array~new
  do i = from to min(to, toks~items)
    w = toks[i]["w"]
    if toks[i]["num"] \== "" then leave
    if w~verify("abcdefghijklmnopqrstuvwxyz") > 0 then leave
    if wordpos(w, stop) > 0 then do
      if words~items > 0 then leave
      iterate
    end
    words~append(w)
    /* a plural ends the phrase: "boys signed up" is boys */
    if w~length > 3 & w~right(1) == "s" & w~right(2) \== "ss" then leave
    if words~items = 3 then leave
  end
  if words~items = 0 then return ""
  n = words~items
  last = words[n]
  if last~length > 4 & last~right(4) == "ives" then last = last~left(last~length - 3) || "fe"
  else if last~length > 4 & last~right(3) == "ies" then last = last~left(last~length - 3) || "y"
  else if last~length > 4 & (last~right(4) == "ches" | last~right(4) == "shes" | last~right(3) == "xes") then last = last~left(last~length - 2)
  else if last~length > 3 & last~right(1) == "s" & last~right(2) \== "ss" then last = last~left(last~length - 1)
  if n = 1 then return last
  return words[n - 1] last

/* the name of a thing at token i: "jar a", "stan", "sandoval"; "" if none */
::method nameAt
  use strict arg toks, i
  t = toks[i]; w = t["w"]
  if \t["cap"] | t["num"] \== "" then return ""
  stop = "if how the a an in on at there they he she it his her their mr mrs ms dr governor president what calculate find" -
         "after before when then so each every during to for of by with this that these those i we you my our" -
         "monday tuesday wednesday thursday friday saturday sunday january february march april may june july august" -
         "september october november december jar bucket box bag team class tank group type basket"
  if w~length = 1 then do
    if i > 1 then do
      pv = toks[i - 1]["w"]
      if wordpos(pv, "jar bucket box bag team class tank group type basket") > 0 then return pv w
    end
    return ""
  end
  if wordpos(w, stop) > 0 then return ""
  /* a label word waits for its letter: "Jar A" */
  return w

::method singular
  use strict arg w
  if w~length > 3 & w~right(1) == "s" then return w~left(w~length - 1)
  return w

/* why nothing was answered: the first statement that could not be read */
::attribute why get

::method no
  expose why
  use strict arg reason
  if why == "" then why = reason
  return .nil

::method text
  use strict arg toks
  s = ""
  do t over toks; s = s t["w"]; end
  return s~strip

::requires "GsmSkill.cls"
