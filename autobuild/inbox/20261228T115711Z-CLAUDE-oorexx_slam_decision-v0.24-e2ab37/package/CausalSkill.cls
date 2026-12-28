/* CausalSkill.cls -- the SLAM decision engine's Causal skill: read a small
 * causal world (a graph, stated probabilities or rules) and a yes/no
 * question about it, and compute the answer.
 *
 *  Architecture: Tom Dyer (SLAM as a typed decision engine; answers from
 *                concepts bound to their definitions, computed, never
 *                guessed from labels)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-21
 *
 *  CausalReader  reads the text: the graph ("A has a direct effect on B and
 *                C", "A is unobserved"), the stated quantities (overall,
 *                conditional and joint probabilities, correlations, causal
 *                rules, observations, adjustment methods) and the question.
 *                Every phrase is bound to a variable and a value (1 or 0)
 *                by the words it shares with the variable's name and with
 *                other phrases, by its negation, and only when nothing else
 *                decides by the order the values were listed in.
 *  CausalWorld   the quantities as a table and the graph, and the sums:
 *                marginal, conditional comparison, adjustment (back door),
 *                front door, instrument (Wald), mediation (direct and
 *                indirect effects), effect of treatment on the treated,
 *                back-door criterion, deterministic counterfactuals.
 *  CausalSkill   decide: reads, works out the question's kind from its
 *                concept words, computes, answers yes or no with a
 *                probability and evidence; HANG_ON when a binding was
 *                guessed or the quantity cannot be computed.
 */

::class CausalReader public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::constant STOP "the a an of by who whose that which with to is are be been being was were for in on at do does did don t doesn didn had has have having it its as from or"
::constant NEGATION "not no don doesn didn isn aren wasn weren never without non out lack lacking none"
::attribute vars get          -- names, in order of first mention
::attribute edges get         -- array of "A>B"
::attribute hidden get        -- unobserved names
::attribute statements get    -- array of directories
::attribute question get      -- directory
::attribute phrases get       -- phrase -> directory: var, value, how
::attribute notes get
::attribute guessed get       -- count of bindings decided by order only

::method init
  expose vars edges hidden statements question phrases notes guessed
  vars = .array~new; edges = .array~new; hidden = .array~new
  statements = .array~new; question = .directory~new
  phrases = .directory~new; notes = .array~new; guessed = 0

/* ---------- words ---------- */
::method words class
  use strict arg text
  t = text~lower~changeStr("'s", "")~changeStr("’s", "")~changeStr("n't", " not")~changeStr("'", " ")
  out = .array~new
  w = ""
  do i = 1 to t~length
    c = t~subchar(i)
    if c~verify("abcdefghijklmnopqrstuvwxyz0123456789-") = 0 then w = w || c
    else do
      if w <> "" then out~append(w)
      w = ""
    end
  end
  if w <> "" then out~append(w)
  return out

::method content class
  use strict arg text
  out = .array~new
  do w over .CausalReader~words(text)
    if .CausalReader~STOP~wordPos(w) > 0 then iterate
    if .CausalReader~NEGATION~wordPos(w) > 0 then iterate
    out~append(w)
  end
  return out

/* a word's stem for matching: the first 4 letters (wives/wife do not
   meet, husbands/husband do); short words whole */
::method stem class
  use strict arg w
  if w~left(2) = "un" & w~length > 5 then w = w~substr(3)
  if w~left(3) = "non" & w~length > 6 then w = w~substr(4)
  if w~left(4) = "non-" then w = w~substr(5)
  /* plurals and endings: wives/wife, ceos/ceo, taking/taken, famous/fame */
  if w~length > 4 & w~right(3) = "ves" then w = w~left(w~length - 3) || "fe"
  else if w~length > 4 & w~right(3) = "ies" then w = w~left(w~length - 3) || "y"
  do suffix over .array~of("ings", "ing", "ous", "ed", "en", "es", "s", "y", "e")
    if w~length - suffix~length >= 3 & w~right(suffix~length) = suffix then do
      if suffix = "s" & w~right(2) = "ss" then iterate
      w = w~left(w~length - suffix~length)
      leave
    end
  end
  return w~left(4)

::method negations class
  use strict arg text
  n = 0
  do w over .CausalReader~words(text)
    if .CausalReader~NEGATION~wordPos(w) > 0 then n = n + 1
    else if w~left(2) = "un" & w~length > 5 then n = n + 1
    else if w~left(3) = "non" & w~length > 5 then n = n + 1
  end
  return n

::method norm class
  use strict arg p
  p = p~strip~strip("T", ".")~strip~lower
  if p~left(4) = "the " then p = p~substr(5)
  return p~space

/* ---------- reading ---------- */
::method read
  expose vars edges hidden statements question notes
  use strict arg text
  text = text~changeStr("0d"x, "")
  parse var text bg "0a0a"x given "0a0a"x q
  if q = "" then do
    q = given; given = ""
  end
  if bg~pos("relationships:") > 0 then parse var bg . "relationships:" bg
  self~readGraph(bg)
  self~readGiven(given)
  self~readQuestion(q~strip)
  self~bind
  return self

::method addVar
  expose vars
  use strict arg name
  name = .CausalReader~norm(name)
  if \vars~hasItem(name) then vars~append(name)
  return name

::method sentences class
  use strict arg text
  out = .array~new
  rest = text~strip
  do while rest <> ""
    p = rest~pos(". ")
    if p = 0 then do; out~append(rest~strip~strip("T", ".")); leave; end
    out~append(rest~left(p - 1)~strip)
    rest = rest~substr(p + 2)~strip
  end
  return out

::method readGraph
  expose edges hidden
  use strict arg bg
  do s over .CausalReader~sentences(bg)
    if s~pos(" has a direct effect on ") > 0 then do
      parse var s a " has a direct effect on " rest
      a = self~addVar(a)
      rest = rest~changeStr(", and ", ", ")~changeStr(" and ", ", ")
      do b over rest~makeArray(",")
        if b~strip = "" then iterate
        b = self~addVar(b)
        edges~append(a || ">" || b)
      end
      iterate
    end
    if s~right(14) = " is unobserved" | s~right(15) = " are unobserved" then do
      parse var s a " is unobserved" .
      if a~pos(" are unobserved") > 0 then parse var a a " are unobserved" .
      hidden~append(self~addVar(a))
    end
  end

::method stmt
  use strict arg kind
  d = .directory~new
  d["kind"] = kind
  return d

::method num class
  use strict arg t
  t = t~strip~strip("T", ".")~strip
  if t~right(1) = "%" then return t~left(t~length - 1) / 100
  return t

::method conds class
  use strict arg t
  t = t~changeStr(", and ", ", ")~changeStr(" and ", ", ")
  out = .array~new
  do c over t~makeArray(",")
    if c~strip <> "" then out~append(.CausalReader~norm(c))
  end
  return out

::method readGiven
  expose statements
  use strict arg given
  if given~strip = "" then return
  given = given~changeStr("0a"x, " ")
  /* methods for back-door questions */
  if given~pos("Method 1:") > 0 then do
    parse var given "Method 1:" m1 "Method 2:" m2
    d = self~stmt("methods"); d["m1"] = m1~strip~strip("T", "."); d["m2"] = m2~strip~strip("T", ".")
    statements~append(d)
    return
  end
  do s over .CausalReader~sentences(given)
    low = s~lower
    select
      when low~pos("the overall probability of ") = 1 then do
        parse var s . "probability of " p " is " n
        d = self~stmt("marginal"); d["head"] = .CausalReader~norm(p); d["p"] = .CausalReader~num(n)
        statements~append(d)
      end
      when low~pos("for ") = 1 & low~pos(", the probability of ") > 0 then do
        parse var s "For " c ", the probability of " p " is " n
        d = self~stmt("conditional"); d["conds"] = .CausalReader~conds(c); d["head"] = .CausalReader~norm(p); d["p"] = .CausalReader~num(n)
        statements~append(d)
      end
      when low~pos("for ") = 1 & low~pos(", the correlation between ") > 0 then do
        parse var s "For " c ", the correlation between " a " and " b " is " n
        d = self~stmt("correlation"); d["conds"] = .CausalReader~conds(c); d["a"] = .CausalReader~norm(a); d["b"] = .CausalReader~norm(b); d["p"] = .CausalReader~num(n)
        statements~append(d)
      end
      when low~pos("the probability of ") = 1 then do
        parse var s . "probability of " pq " is " n
        parse var pq a " and " b
        d = self~stmt("joint"); d["a"] = .CausalReader~norm(a); d["head"] = .CausalReader~norm(b); d["p"] = .CausalReader~num(n)
        statements~append(d)
      end
      when low~pos("we know that ") = 1 | low~pos(" causes ") > 0 then do
        if low~pos("we know that ") = 1 then s = s~substr(14)
        do part over s~changeStr(", and we know that ", "|")~changeStr("; ", "|")~makeArray("|")
          parse var part cause " causes " effect
          d = self~stmt("rule"); d["cause"] = cause~strip; d["effect"] = effect~strip
          statements~append(d)
        end
      end
      when low~pos("we observed ") = 1 then do
        d = self~stmt("observed"); d["what"] = .CausalReader~norm(s~substr(13))
        statements~append(d)
      end
      otherwise do
        d = self~stmt("unread"); d["text"] = s
        statements~append(d)
      end
    end
  end

/* the question, by its concept words */
::method readQuestion
  expose question
  use strict arg q
  q = q~strip~strip("T", "?")
  low = q~lower
  select
    when low~pos("to understand how ") = 1 then do
      parse var q "To understand how " x " affects " y ", is it more correct to use the Method " a " than Method " b
      question["kind"] = "backadj"; question["x"] = .CausalReader~norm(x); question["y"] = .CausalReader~norm(y)
      question["first"] = a~strip; question["second"] = b~strip
    end
    when low~pos("if we disregard the mediation effect through ") = 1 then do
      parse var q "through " m ", would " rest
      if rest~pos(" positively affect ") > 0 then do; parse var rest x " positively affect " y; question["up"] = .true; end
      else do; parse var rest x " negatively affect " y; question["up"] = .false; end
      question["kind"] = "nde"; question["m"] = m; question["x"] = .CausalReader~norm(x); question["y"] = .CausalReader~norm(y)
    end
    when low~pos("does ") = 1 & low~pos(" affect ") > 0 & low~pos(" through ") > 0 then do
      parse var q "Does " rest " through " m
      if rest~pos(" positively affect ") > 0 then do; parse var rest x " positively affect " y; question["up"] = .true; end
      else do; parse var rest x " negatively affect " y; question["up"] = .false; end
      question["kind"] = "nie"; question["m"] = m; question["x"] = .CausalReader~norm(x); question["y"] = .CausalReader~norm(y)
    end
    when low~pos("if we look at ") = 1 & low~pos(", does it mean that ") > 0 then do
      parse var q "If we look at " w ", does it mean that " rest
      question["kind"] = "collider_bias"; question["w"] = .CausalReader~norm(w)
      if rest~pos(" does not affect ") > 0 then do
        parse var rest a " does not affect " b; question["affects"] = .false
      end
      else do
        parse var rest a " affects " b; question["affects"] = .true
      end
      question["a"] = .CausalReader~norm(a); question["b"] = .CausalReader~norm(b)
    end
    when low~pos("if we look at ") = 1 & low~pos(", does the chance of ") > 0 then do
      parse var q "If we look at " w ", does the chance of " rest
      if rest~pos(" increase when ") > 0 then do; parse var rest b " increase when " a; question["up"] = .true; end
      else do; parse var rest b " decrease when " a; question["up"] = .false; end
      question["kind"] = "exp_away"; question["w"] = .CausalReader~norm(w)
      question["a"] = .CausalReader~norm(a); question["b"] = .CausalReader~norm(b)
    end
    when low~pos("will ") = 1 & low~pos(" the chance of ") > 0 then do
      if low~pos(" increase the chance of ") > 0 then do
        parse var q "Will " a " increase the chance of " b; question["up"] = .true
      end
      else do
        parse var q "Will " a " decrease the chance of " b; question["up"] = .false
      end
      question["kind"] = "ate"; question["a"] = .CausalReader~norm(a); question["b"] = .CausalReader~norm(b)
    end
    when low~pos("is the chance of ") = 1 then do
      parse var q "Is the chance of " rest
      if rest~pos(" larger when observing ") > 0 then do; parse var rest b " larger when observing " a; question["up"] = .true; end
      else do; parse var rest b " smaller when observing " a; question["up"] = .false; end
      question["kind"] = "correlation"; question["a"] = .CausalReader~norm(a); question["b"] = .CausalReader~norm(b)
    end
    when low~pos(" likely than ") > 0 & low~pos(" overall") > 0 then do
      parse var q "Is " rest " overall"
      if rest~pos(" more likely than ") > 0 then do; parse var rest b " more likely than " c; question["up"] = .true; end
      else do; parse var rest b " less likely than " c; question["up"] = .false; end
      question["kind"] = "marginal"; question["b"] = .CausalReader~norm(b); question["c"] = .CausalReader~norm(c)
    end
    when low~pos("for ") = 1 & low~pos(", would it be ") > 0 then do
      parse var q "For " w ", would it be " dir " likely to see " rest
      parse var rest b " if " rest
      question["kind"] = "ett"; question["w"] = .CausalReader~norm(w); question["b"] = .CausalReader~norm(b)
      question["up"] = (dir~lower = "more"); question["if"] = rest
    end
    when low~pos("would ") = 1 & low~pos(" instead of ") > 0 then do
      parse var q "Would " s " if " a " instead of " b
      question["kind"] = "det"; question["s"] = .CausalReader~norm(s); question["a"] = .CausalReader~norm(a); question["b"] = .CausalReader~norm(b)
    end
    otherwise question["kind"] = "unread"
  end

/* ---------- binding phrases to variables and values ---------- */

/* every phrase the text uses for a value, with the role it plays */
::method valuePhrases
  expose statements question
  out = .array~new
  do d over statements
    select
      when d["kind"] = "marginal" then out~append(.array~of(d["head"], "marginal"))
      when d["kind"] = "conditional" then do
        out~append(.array~of(d["head"], "one"))
        do c over d["conds"]
          out~append(.array~of(c, "cond"))
        end
      end
      when d["kind"] = "joint" then do
        out~append(.array~of(d["a"], "root")); out~append(.array~of(d["head"], "sink"))
      end
      when d["kind"] = "correlation" then do
        do c over d["conds"]
          out~append(.array~of(c, "cond"))
        end
        out~append(.array~of(d["a"], "any")); out~append(.array~of(d["b"], "any"))
      end
      when d["kind"] = "rule" then do
        causes = .CausalReader~ruleParts(d["cause"])
        do c over causes
          out~append(.array~of(c, "any"))
        end
        do c over .CausalReader~ruleParts(d["effect"])
          out~append(.array~of(c, "effect" || causes~items))
        end
      end
      when d["kind"] = "observed" then do c over .CausalReader~ruleParts(d["what"])
        out~append(.array~of(c, "any"))
      end
      otherwise nop
    end
  end
  do k over .array~of("a", "b", "c", "w", "s")
    if question~hasIndex(k) & .array~of("nde", "nie", "backadj")~hasItem(question["kind"]) = 0 then do
      role = "any"
      if question["kind"] = "det" & (k = "a" | k = "b") then role = "root"
      if question["kind"] = "det" & k = "s" then role = "sink"
      out~append(.array~of(question[k], role))
    end
  end
  return out

/* how strongly a phrase names a variable: shared word stems, each worth
   1 / (how many variable names share it) */
::method nameScore
  expose vars freq
  use strict arg phrase, var
  ps = .set~new
  do w over .CausalReader~content(phrase)
    ps~put(.CausalReader~stem(w))
  end
  score = 0
  nameStems = .CausalReader~content(var)~items
  do w over .CausalReader~content(var)
    st = .CausalReader~stem(w)
    if \ps~hasIndex(st) then iterate
    /* a name the phrase covers whole beats one it touches (room / man in
       the room) */
    score = score + 0.001 / max(1, nameStems)
    owners = 0
    do v over vars
      do w2 over .CausalReader~content(v)
        if .CausalReader~stem(w2) = st then do; owners = owners + 1; leave; end
      end
    end
    f = 1
    if var(freq) then if freq~hasIndex(st) then f = freq[st]
    score = score + 1 / max(1, owners) / max(1, f)
  end
  return score

::method stemsOf class
  use strict arg phrase
  s = .set~new
  do w over .CausalReader~content(phrase)
    s~put(.CausalReader~stem(w))
  end
  return s

::method bind
  expose vars phrases statements question notes guessed freq forbid hidden edges roles
  vp = self~valuePhrases
  /* how many phrases carry each stem: a stem every phrase carries names
     nothing in particular */
  freq = .directory~new
  seen = .set~new
  do pr over vp
    if seen~hasIndex(pr[1]) then iterate
    seen~put(pr[1])
    do st over .CausalReader~stemsOf(pr[1])~allIndexes
      if freq~hasIndex(st) then freq[st] = freq[st] + 1
      else freq[st] = 1
    end
  end
  forbid = .directory~new
  roles = .directory~new
  do pr over vp
    if \roles~hasIndex(pr[1]) then roles[pr[1]] = pr[2]
    else if roles[pr[1]] = "any" then roles[pr[1]] = pr[2]
    if phrases~hasIndex(pr[1]) then iterate
    d = .directory~new
    d["var"] = ""; d["value"] = ""; d["how"] = ""
    phrases[pr[1]] = d
    forbid[pr[1]] = .set~new
  end
  /* 1. heads of "probability of", by name */
  do d over statements
    if \.array~of("marginal", "conditional", "joint")~hasItem(d["kind"]) then iterate
    self~bindByName(d["head"])
  end
  /* a condition is never its own head's variable; the two phrases of a
     joint or a question are different variables */
  self~constraints
  /* 2. everything else by name, then by slot, then by likeness */
  do p over phrases~allIndexes
    self~bindByName(p)
  end
  self~constraints
  self~bindBySlots
  self~bindByStructure
  self~constraints
  do pass = 1 to 2
    do p over phrases~allIndexes
      if phrases[p]["var"] <> "" then iterate
      best = ""; bestScore = 0; tie = .false
      do v over vars
        if forbid[p]~hasIndex(v) then iterate
        sc = self~likeness(p, v)
        if sc > bestScore then do; best = v; bestScore = sc; tie = .false; end
        else if sc = bestScore & sc > 0 then tie = .true
      end
      if best <> "" & \tie then do
        phrases[p]["var"] = best; phrases[p]["how"] = "likeness"
      end
    end
    self~constraints
    self~bindBySlots
  end
  self~bindByStructure
  self~bindColliderPair
  self~bindRuleCauses
  self~bindValues
  return

/* "A or B causes C": A and B are different causes of C. When the words put
   both on one variable and C has a cause no phrase names, the cause the
   question intervenes on (and every phrase saying the same thing) belongs
   to that unnamed cause. */
::method bindRuleCauses
  expose statements phrases question
  if question["kind"] <> "det" then return
  do d over statements
    if d["kind"] <> "rule" then iterate
    causes = .CausalReader~ruleParts(d["cause"])
    if causes~items < 2 then iterate
    effects = .CausalReader~ruleParts(d["effect"])
    e = phrases[effects[1]]["var"]
    if e = "" then iterate
    unnamed = .array~new
    do pv over self~parentsOf(e)
      if \self~named(pv) then unnamed~append(pv)
    end
    if unnamed~items <> 1 then iterate
    seen = .directory~new
    do c over causes
      v = phrases[c]["var"]
      if v = "" then iterate
      if \seen~hasIndex(v) then do; seen[v] = c; iterate; end
      /* two causes on v: move the one the question names */
      other = seen[v]
      mover = ""
      do qp over .array~of(question["a"], question["b"])
        if self~sameThing(c, qp) then mover = c
        else if self~sameThing(other, qp) then mover = other
      end
      if mover = "" then iterate
      do p over phrases~allIndexes
        if self~sameThing(p, mover) then do
          phrases[p]["var"] = unnamed[1]; phrases[p]["how"] = "rule structure"
        end
      end
    end
  end

/* two phrases that differ at most by negation */
::method sameThing
  use strict arg a, b
  sa = .CausalReader~stemsOf(a); sb = .CausalReader~stemsOf(b)
  if sa~items <> sb~items then return .false
  do x over sa~allIndexes
    if \sb~hasIndex(x) then return .false
  end
  return .true

/* "If we look at W, ... A ... B": A and B are W's two causes */
::method bindColliderPair
  expose question phrases
  if \.array~of("collider_bias", "exp_away")~hasItem(question["kind"]) then return
  w = phrases[question["w"]]["var"]
  if w = "" then return
  ps = self~parentsOf(w)
  if ps~items <> 2 then return
  a = question["a"]; b = question["b"]
  if phrases[a]["var"] <> "" & phrases[b]["var"] = "" then do
    other = ps[1]; if other = phrases[a]["var"] then other = ps[2]
    phrases[b]["var"] = other; phrases[b]["how"] = "structure"
  end
  else if phrases[b]["var"] <> "" & phrases[a]["var"] = "" then do
    other = ps[1]; if other = phrases[b]["var"] then other = ps[2]
    phrases[a]["var"] = other; phrases[a]["how"] = "structure"
  end

/* the graph decides what words cannot: the head of "probability of" with
   k conditions is a variable with k parents; a condition is one of the
   head's parents not yet named in the sentence */
::method bindByStructure
  expose statements phrases vars hidden forbid
  do d over statements
    if d["kind"] <> "conditional" then iterate
    h = phrases[d["head"]]["var"]
    if h = "" then do
      k = d["conds"]~items
      cands = .array~new
      do v over vars
        if hidden~hasItem(v) | forbid[d["head"]]~hasIndex(v) then iterate
        if self~parentsOf(v)~items = k then cands~append(v)
      end
      /* among those, the ones the words touch, if any */
      touched = .array~new
      do v over cands
        if self~nameScore(d["head"], v) > 0 then touched~append(v)
      end
      if touched~items = 1 then cands = touched
      if cands~items = 1 then do
        h = cands[1]; phrases[d["head"]]["var"] = h; phrases[d["head"]]["how"] = "structure"
      end
    end
    if h = "" then iterate
    free = .array~new
    do pv over self~parentsOf(h)
      if hidden~hasItem(pv) then iterate
      taken = .false
      do c over d["conds"]
        if phrases[c]["var"] = pv then taken = .true
      end
      if \taken then free~append(pv)
    end
    open = .array~new
    do c over d["conds"]
      if phrases[c]["var"] = "" then open~append(c)
    end
    if open~items = 1 & free~items = 1 then do
      phrases[open[1]]["var"] = free[1]; phrases[open[1]]["how"] = "structure"
    end
    else if open~items > 1 & free~items = open~items then do c over open
      /* several open slots: each to the free parent its words touch most */
      best = ""; bestScore = 0
      do pv over free
        sc = self~nameScore(c, pv) + self~likeness(c, pv)
        if sc > bestScore then do; best = pv; bestScore = sc; end
      end
      if best <> "" then do
        phrases[c]["var"] = best; phrases[c]["how"] = "structure"
        free~removeItem(best)
      end
    end
  end

::method parentsOf
  expose edges
  use strict arg v
  out = .array~new
  do e over edges
    parse var e a ">" b
    if b = v then out~append(a)
  end
  return out

::method bindByName
  expose vars phrases forbid roles hidden
  use strict arg p
  if phrases[p]["var"] <> "" then return
  best = ""; bestScore = 0
  do v over vars
    if forbid[p]~hasIndex(v) then iterate
    sc = self~nameScore(p, v)
    if sc > bestScore then do; best = v; bestScore = sc; end
  end
  tied = .array~new
  if bestScore > 0 then do v over vars
    if forbid[p]~hasIndex(v) then iterate
    if self~nameScore(p, v) = bestScore then tied~append(v)
  end
  role = ""
  if roles~hasIndex(p) then role = roles[p]
  /* words name no variable: a marginal or the first half of a joint is
     about the one root no phrase has named yet */
  if tied~items = 0 & (role = "marginal" | role = "root") then do
    free = .array~new
    roots = .array~new
    do v over vars
      if hidden~hasItem(v) | self~parentsOf(v)~items > 0 | forbid[p]~hasIndex(v) then iterate
      roots~append(v)
      if \self~named(v) then free~append(v)
    end
    if roots~items = 1 then free = roots
    if free~items = 1 then do
      phrases[p]["var"] = free[1]; phrases[p]["how"] = "structure"
    end
    return
  end
  if tied~items > 1 then tied = self~byRole(tied, role)
  if tied~items = 1 then do
    phrases[p]["var"] = tied[1]; phrases[p]["how"] = "name"
  end

/* among variables the words fit equally: an outcome is a sink, a treatment
   or a marginal is a root, a condition has the fewest parents */
::method byRole
  use strict arg tied, role
  out = .array~new
  select
    when role = "sink" then do v over tied
      if self~childrenOf(v)~items = 0 then out~append(v)
    end
    when role~left(6) = "effect" then do v over tied
      if self~parentsOf(v)~items = role~substr(7) then out~append(v)
    end
    when role = "marginal" | role = "root" | role = "cond" | role = "any" then do
      least = 99
      do v over tied
        least = min(least, self~parentsOf(v)~items)
      end
      do v over tied
        if self~parentsOf(v)~items = least then out~append(v)
      end
    end
    otherwise out = tied
  end
  if out~items = 0 then return tied
  return out

::method childrenOf
  expose edges
  use strict arg v
  out = .array~new
  do e over edges
    parse var e a ">" b
    if a = v then out~append(b)
  end
  return out

::method named
  expose phrases
  use strict arg v
  do q over phrases~allIndexes
    if phrases[q]["var"] = v then return .true
  end
  return .false

::method constraints
  expose statements phrases forbid question
  do d over statements
    select
      when d["kind"] = "conditional" then do
        h = phrases[d["head"]]["var"]
        do c over d["conds"]
          if h <> "" then forbid[c]~put(h)
          do c2 over d["conds"]
            if c2 <> c & phrases[c2]["var"] <> "" then forbid[c]~put(phrases[c2]["var"])
          end
        end
      end
      when d["kind"] = "joint" then do
        if phrases[d["head"]]["var"] <> "" then forbid[d["a"]]~put(phrases[d["head"]]["var"])
      end
      otherwise nop
    end
  end
  pairs = .array~of(.array~of("a", "b"), .array~of("w", "b"), .array~of("w", "a"))
  do pr over pairs
    if \question~hasIndex(pr[1]) | \question~hasIndex(pr[2]) then iterate
    p1 = question[pr[1]]; p2 = question[pr[2]]
    if \phrases~hasIndex(p1) | \phrases~hasIndex(p2) then iterate
    if phrases[p1]["var"] <> "" then forbid[p2]~put(phrases[p1]["var"])
    if phrases[p2]["var"] <> "" then forbid[p1]~put(phrases[p2]["var"])
  end
  /* a binding that breaks a constraint is undone */
  do p over phrases~allIndexes
    if phrases[p]["var"] <> "" & forbid[p]~hasIndex(phrases[p]["var"]) & phrases[p]["how"] <> "name" then do
      phrases[p]["var"] = ""; phrases[p]["how"] = ""
    end
  end

/* likeness of a phrase to the phrases already bound to a variable */
::method likeness
  expose phrases
  use strict arg p, v
  mine = .CausalReader~stemsOf(p)
  total = 0
  do q over phrases~allIndexes
    if phrases[q]["var"] <> v then iterate
    theirs = .CausalReader~stemsOf(q)
    do st over mine~allIndexes
      if theirs~hasIndex(st) then total = total + 1 / max(1, self~stemSpread(st))
    end
  end
  return total

/* how many variables have a bound phrase with this stem */
::method stemSpread
  expose phrases vars
  use strict arg st
  owners = .set~new
  do q over phrases~allIndexes
    v = phrases[q]["var"]
    if v = "" then iterate
    if .CausalReader~stemsOf(q)~hasIndex(st) then owners~put(v)
  end
  return owners~items

/* conditional sentences about one head list their conditions in slots;
   a slot is one variable. Fill unbound slots from bound ones, and keep a
   slot's variable apart from the head and the other slots. */
::method bindBySlots
  expose statements phrases vars
  do d over statements
    if d["kind"] <> "conditional" then iterate
    h = phrases[d["head"]]["var"]
    used = .set~new
    if h <> "" then used~put(h)
    do c over d["conds"]
      if phrases[c]["var"] <> "" then used~put(phrases[c]["var"])
    end
    do c over d["conds"]
      if phrases[c]["var"] <> "" then iterate
      /* the same slot in a sibling sentence (same head, same number of
         conditions) */
      i = d["conds"]~index(c)
      do e over statements
        if e["kind"] <> "conditional" then iterate
        if e["head"] <> d["head"] | e["conds"]~items <> d["conds"]~items then iterate
        other = e["conds"][i]
        if phrases[other]["var"] <> "" & \used~hasIndex(phrases[other]["var"]) then do
          phrases[c]["var"] = phrases[other]["var"]; phrases[c]["how"] = "slot"
          used~put(phrases[c]["var"])
          leave
        end
      end
    end
  end

/* values. Anchors: a head of "probability of" is the value 1; with no
   such head (rules), the variable's phrase with the least negation is.
   Against an anchor: more negation is 0, less is 1; with equal negation
   the words that set this variable's phrases apart decide: shared means 1,
   different means 0 (release / execute, dark / bright). A pair of
   conditions in one slot must differ; if nothing tells them apart, the
   order listed decides (first is 0), counted as a guess. */
::method bindValues
  expose statements phrases notes guessed vars
  ones = .directory~new
  do d over statements
    if d["kind"] = "marginal" | d["kind"] = "conditional" | d["kind"] = "joint" then do
      p = d["head"]
      phrases[p]["value"] = 1
      v = phrases[p]["var"]
      if v = "" then iterate
      if \ones~hasIndex(v) then ones[v] = .array~new
      if \ones[v]~hasItem(p) then ones[v]~append(p)
    end
  end
  byVar = .directory~new
  do p over phrases~allIndexes
    v = phrases[p]["var"]
    if v = "" then iterate
    if \byVar~hasIndex(v) then byVar[v] = .array~new
    byVar[v]~append(p)
  end
  do v over byVar~allIndexes
    list = byVar[v]
    common = self~commonStems(list)
    anchors = .array~new
    if ones~hasIndex(v) then anchors = ones[v]
    else do
      least = 99
      do p over list
        least = min(least, .CausalReader~negations(p))
      end
      do p over list
        if .CausalReader~negations(p) = least then do; anchors~append(p); leave; end
      end
      do a over anchors
        phrases[a]["value"] = 1
      end
    end
    do p over list
      if phrases[p]["value"] <> "" then iterate
      phrases[p]["value"] = self~valueAgainst(p, anchors, common)
    end
  end
  /* pairs in conditional slots */
  slots = .directory~new
  do d over statements
    if d["kind"] <> "conditional" then iterate
    do i = 1 to d["conds"]~items
      k = d["head"] || "#" || d["conds"]~items || "#" || i
      if \slots~hasIndex(k) then slots[k] = .array~new
      if \slots[k]~hasItem(d["conds"][i]) then slots[k]~append(d["conds"][i])
    end
  end
  do k over slots~allIndexes
    pair = slots[k]
    if pair~items <> 2 then iterate
    a = pair[1]; b = pair[2]
    va = phrases[a]["value"]; vb = phrases[b]["value"]
    if va <> "" & vb <> "" & va <> vb then iterate
    na = .CausalReader~negations(a); nb = .CausalReader~negations(b)
    if na <> nb then do
      if na > nb then do; phrases[a]["value"] = 0; phrases[b]["value"] = 1; end
      else do; phrases[a]["value"] = 1; phrases[b]["value"] = 0; end
      iterate
    end
    if va <> "" & vb = "" then do; phrases[b]["value"] = 1 - va; iterate; end
    if vb <> "" & va = "" then do; phrases[a]["value"] = 1 - vb; iterate; end
    phrases[a]["value"] = 0; phrases[b]["value"] = 1
    guessed = guessed + 1
    notes~append("value by order:" a "/" b)
  end
  do p over phrases~allIndexes
    if phrases[p]["value"] <> "" then iterate
    if .CausalReader~negations(p) > 0 then phrases[p]["value"] = 0
    else phrases[p]["value"] = 1
    if phrases[p]["var"] <> "" then do
      guessed = guessed + 1
      notes~append("value by negation only:" p)
    end
  end

/* stems every phrase of a variable shares: they name the variable, not
   its value */
::method commonStems
  use strict arg list
  common = .nil
  do p over list
    st = .CausalReader~stemsOf(p)
    if common == .nil then common = st
    else do
      keep = .set~new
      do x over common~allIndexes
        if st~hasIndex(x) then keep~put(x)
      end
      common = keep
    end
  end
  if common == .nil then common = .set~new
  return common

::method valueAgainst
  use strict arg p, anchors, common
  np = .CausalReader~negations(p)
  mine = .set~new
  do x over .CausalReader~stemsOf(p)~allIndexes
    if \common~hasIndex(x) then mine~put(x)
  end
  do a over anchors
    if a = p then return 1
    na = .CausalReader~negations(a)
    if np > na then return 0
    if np < na then return 1
    theirs = .set~new
    do x over .CausalReader~stemsOf(a)~allIndexes
      if \common~hasIndex(x) then theirs~put(x)
    end
    if mine~items = 0 | theirs~items = 0 then iterate
    shared = 0
    do x over mine~allIndexes
      if theirs~hasIndex(x) then shared = shared + 1
    end
    if shared > 0 then return 1
    return 0
  end
  return ""

/* the phrases of a rule side: split at " or " and " and " */
::method ruleParts class
  use strict arg t
  out = .array~new
  do x over t~changeStr(" or ", "|")~changeStr(" and ", "|")~makeArray("|")
    if x~strip <> "" then out~append(.CausalReader~norm(x))
  end
  return out

::method ruleOp class
  use strict arg t
  if t~pos(" or ") > 0 then return "or"
  if t~pos(" and ") > 0 then return "and"
  return "one"

::method varOf
  expose phrases
  use strict arg p
  if \phrases~hasIndex(p) then return ""
  return phrases[p]["var"]

::method valueOf
  expose phrases
  use strict arg p
  if \phrases~hasIndex(p) then return ""
  return phrases[p]["value"]

/* a variable named in the question by its name, not a value phrase */
::method nameToVar
  expose vars
  use strict arg n
  n = .CausalReader~norm(n)
  if vars~hasItem(n) then return n
  best = ""; bestScore = 0
  do v over vars
    sc = self~nameScore(n, v)
    if sc > bestScore then do; best = v; bestScore = sc; end
  end
  return best

::method stmts
  expose statements
  use strict arg kind
  out = .array~new
  do d over statements
    if d["kind"] = kind then out~append(d)
  end
  return out

::requires "CausalWorld.cls"
