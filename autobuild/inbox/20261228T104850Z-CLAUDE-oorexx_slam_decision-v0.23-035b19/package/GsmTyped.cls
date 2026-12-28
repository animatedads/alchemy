/* GsmTyped.cls -- arithmetic word problems read as typed quantities.
 *
 *  Architecture: Tom Dyer (decide by constructing and running the
 *    calculation, not by judging whether an answer looks right).
 *  Code: Claude (Fable 5.2), 2026-12-22. Uses the tokeniser of GsmSkill.cls
 *    (Claude, Opus 5.5).
 *
 *  1. READ. Every number in the problem becomes a quantity with a unit taken
 *     from its own sentence: "$12 an hour" is 12 dollar per hour, "50
 *     minutes" is 50 minute, "half as many" is the scalar 1/2, "20%" the
 *     scalar 1/5. The question gives the unit asked for.
 *  2. CONSTRUCT. Every calculation that uses each quantity once and whose
 *     units make sense is built: only like units are added or subtracted, a
 *     rate times its own denominator gives its numerator, and so on. Exact
 *     fractions throughout.
 *  3. DECIDE. Tier A: all such calculations with the unit asked for give one
 *     value, and it is an option. Tier B: they give several values and
 *     exactly one is an option. Otherwise no answer.
 *
 *  STANDING RULE (Tom Dyer, 22 December 2026): "We are NOT supporting
 *  questions which don't use proper reasonable SI values." A quantity whose
 *  unit is not well defined (a pound of something that has no weight, money
 *  that needs an exchange rate, a trade's own dozen) is refused, not guessed.
 *  And: "Which mile, which cup, which pint? How large is an ounce." Customary
 *  units are refused: a word that names several units gets the question
 *  "which?", one that is defined but not SI is refused as such
 *  (gsm_concepts.src). Read by Claude, not yet ruled by Tom: money in one
 *  currency is arithmetic on a count and is supported, any exchange is not;
 *  second, minute, hour, day and week are defined and supported.
 *
 *  And: "We are only serving this class of questions if we deal with it
 *  with Question, Clarify, Response, Answer." So nothing of that class is
 *  answered or refused outright: SLAM returns hang_on CLARIFY with its
 *  questions and their choices, the caller sends the same question again with
 *  its responses, and only then is anything calculated.
 *
 *  And: "For foot, inch, yard we can treat as defined and avoid
 *  clarification, unless we are clarifying it is (unit of measurement)", "For
 *  cup we have a whole lot of options. Same as pint in fact. Oz and fl Oz are
 *  equally obscure. Chain is defined."
 *
 *  Exchange rates (Tom Dyer, 22 December 2026: "We will have a fx endpoint I
 *  suspect"): SLAM never supplies a rate. It asks for it in a stated
 *  direction ("1 GBP = how many EUR?"); the caller answers with its own
 *  figure or the fx endpoint's, and it is used exactly as given. The
 *  questions come in order: units, then "how much of what?", then only the
 *  rates the chosen reading needs. And: "That part of the request will have
 *  to have a caveat as to be official rate from X on Y": a rate may come
 *  with its source and date (responses <term>_source, <term>_date); every
 *  answer that rests on a rate carries a caveat naming them, or saying that
 *  none was stated.
 *
 *  And (Tom Dyer, 22 December 2026): "permit answering if the question
 *  were submitted with the units type clarified on first submission, only
 *  prompting for unclarified items." Responses may come with the first
 *  call, and a unit the wording itself settles ("imperial pints", "troy
 *  ounces", "weighs 90 pounds") is not asked about; only what is left open
 *  is asked.
 *
 *  GsmTyped~new~clarify(text [, responses]) -> the same Directory, for a
 *    caller with no options: hang_on, clarify, clarified, caveats, and
 *    computed (with computed_by) when one value can be computed.
 *  GsmTyped~new~decide(question, options [, responses]) -> Directory
 *    pick (index or 0), tier ("A", "B" or ""), value, why, quantities;
 *    hang_on "CLARIFY" and clarify (Array of Directory term, question,
 *    choices (key, text)) when something must be settled first;
 *    clarified: what the responses settled.
 *    responses: Directory term -> choice key (or a number, for a concept).
 */
::requires "GsmSkill.cls"
::requires "GsmRelate.cls"
::requires "GsmLedger.cls"

::class GsmTyped public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-22"

::method fillers class
  return "more fewer less additional extra other another new of the her his their its my our your different whole full large small big little fresh free total remaining same only about around over under nearly exactly just each australian imperial troy avoirdupois statute nautical american british metric fluid liquid dry customary sterling us uk"

::method enders class
  return "in on at to for from with by per than as and or but that which who when while if then so is are was were has have had does do did will can could would a an every , ? ."

/* time and measure: unit -> base unit and factor */
::method measures class
  return "minute second 60 hour second 3600 second second 1 day hour24 1 week hour24 7 month month 1 year month 12 dozen unit 12"

/* the concepts file: phrase -> (value, kind) */
::method init
  expose concepts
  concepts = .directory~new
  f = filespec("location", .context~package~name) || "gsm_concepts.src"
  s = .stream~new(f)
  if s~open("read") \== "READY:" then return
  do while s~lines > 0
    line = s~linein~strip
    if line == "" | line~left(1) == "#" then iterate
    parse var line phrase "|" kind "|" value
    concepts[phrase~strip] = .array~of(value~strip, kind~strip)
  end
  s~close

/* a possessive before a count word that the concepts file does not know:
   the question to ask, or "" */
::method unknownConcept
  expose concepts
  use strict arg text
  low = text~lower~changeStr("’", "'")
  do c over concepts~allIndexes
    if concepts[c][2] \== "count" | c~words > 1 then iterate
    p = low~pos("'s " || c)
    do while p > 0
      k = p - 1
      do while k > 0
        if low~subChar(k)~verify("abcdefghijklmnopqrstuvwxyz") > 0 then leave
        k = k - 1
      end
      owner = low~substr(k + 1, p - k - 1)
      if owner \== "" & \concepts~hasIndex(owner c) then return owner c
      p = low~pos("'s " || c, p + 1)
    end
  end
  return ""

/* the concept that starts at token k: (value, kind, tokens used) or .nil */
::method conceptAt
  expose concepts
  use strict arg toks, k
  if k > toks~items then return .nil
  w = toks[k]["w"]
  if k < toks~items then do
    two = w toks[k + 1]["w"]
    if concepts~hasIndex(two) then if wordpos(concepts[two][2], "count scale") > 0 then return .array~of(concepts[two][1], concepts[two][2], 2)
  end
  if concepts~hasIndex(w) then if wordpos(concepts[w][2], "count scale") > 0 then return .array~of(concepts[w][1], concepts[w][2], 1)
  return .nil

/* "200m", "30mph", "4lb": a number and the unit written against it are
   parted, and mph and kph are spelt out as a rate */
::method unglue
  use strict arg text
  known = "m mph kph km cm mm kg g lb lbs oz ml l ft yd yds mi nm gr hr hrs min mins"
  res = ""
  i = 1
  do while i <= text~length
    c = text~subchar(i)
    res = res || c
    if c~dataType("W") & i < text~length then do
      j = i + 1
      do while j <= text~length & text~subchar(j)~dataType("M")
        j = j + 1
      end
      run = text~substr(i + 1, j - i - 1)
      ok = (run \== "" & wordpos(run~lower, known) > 0)
      if ok & run~length = 1 then ok = (run == run~lower)
      if ok then do
        res = res run~lower
        i = j - 1
      end
    end
    i = i + 1
  end
  res = " " || res || " "
  do pair over .array~of("mph=miles per hour", "kph=kilometers per hour")
    parse var pair ab "=" full
    do e over .array~of(" ", ".", ",", "?", "!")
      res = res~changeStr(" " || ab || e, " " || full || e)
    end
  end
  return res~strip

/* the pound or euro sign made into words the reader knows */
::method moneySign
  use strict arg text, sign, code, afterWord
  res = ""
  do while text~pos(sign) > 0
    parse var text before (sign) text
    if before~right(1)~dataType("W") then do; res = res || before afterWord || " "; iterate; end
    k = text~verify("0123456789.,")
    if k = 1 then do; res = res || before; iterate; end
    if k = 0 then k = text~length + 1
    num = text~left(k - 1)~strip("T", ".")~strip("T", ",")
    res = res || before || num code || " "
    text = text~substr(num~length + 1)
  end
  return res || text

/* factor and SI unit of a defined unit, by the response given for it */
::method factor
  expose concepts
  use strict arg unit, responses
  if unit == "" | unit == "?" then return .nil
  key = "=" || unit
  if unit~pos(":") > 0 then do
    if \concepts~hasIndex(key) then return .nil
    parse value concepts[key][1] with f base
    return .array~of(f, base)
  end
  if responses~hasIndex(unit) then if concepts~hasIndex(key || ":" || responses[unit]~string) then key = key || ":" || responses[unit]~string
  if \concepts~hasIndex(key) then return .nil
  parse value concepts[key][1] with f base
  return .array~of(f, base)

/* a rate as given, kept exact: "1.17", "117/100" */
::method exact
  use strict arg v
  if v~pos("/") > 0 then do
    parse var v a "/" b
    if a~dataType("N") & b~dataType("N") then if b \= 0 then return rDiv(rKey(a), rKey(b))
    return ""
  end
  if v~dataType("N") then if v > 0 then return rKey(v)
  return ""

::method quarterValue
  use strict arg is
  select
    when is == "coin" then return .array~of("1/4", "dollar")
    when is == "cwt_us" then return .array~of("25/1", "lb")
    when is == "cwt_uk" then return .array~of("28/1", "lb")
    when is == "ton_us" then return .array~of("500/1", "lb")
    when is == "ton_uk" then return .array~of("560/1", "lb")
    when is == "tonne" then return .array~of("250/1", "kg")
    when is == "stone" then return .array~of("7/2", "lb")
    when is == "coin_object" then return .array~of("567/100000", "kg")
    otherwise return .array~of("1/4", "")
  end

/* what the wording says about the unit at token k: tags such as us,
   imperial, troy, weight */
::method saidTags
  expose concepts
  use strict arg s, k, w
  words = "us=us u.s=us american=us imperial=imperial uk=imperial british=imperial english=imperial metric=metric" -
          "troy=troy avoirdupois=weight statute=statute nautical=nautical liquid=liquid dry=dry short=short long=long" -
          "australian=au fluid=fluid legal=legal customary=customary sterling=currency survey=survey"
  tags = ""
  lo = max(1, k - w~words - 2); hi = min(s~items, k + 3)
  do j = lo to hi
    x = s[j]["w"]
    do pair over words~makeArray(" ")
      parse var pair word "=" tag
      if x == word then if wordpos(tag, tags) = 0 then tags = tags tag
    end
  end
  /* a place named beside the unit says whose measure it is */
  do j = k + 1 to hi
    x = s[j]["w"]
    if j < s~items then do
      two = x s[j + 1]["w"]
      if concepts~hasIndex(two) then if concepts[two][2] == "place" then x = two
    end
    if concepts~hasIndex(x) then if concepts[x][2] == "place" then do
      if wordpos(concepts[x][1], tags) = 0 then tags = tags concepts[x][1]
      leave
    end
  end
  /* "weighs 90 pounds": a weight, said in the same sentence */
  if wordpos(w, "pound ounce oz lb") > 0 then do t over s
    if wordpos(t["w"], "weigh weighs weighed weighing weight heavy heavier") > 0 then if wordpos("weight", tags) = 0 then tags = tags "weight"
  end
  return tags~strip

/* does a choice agree with everything the wording said? */
::method fits
  use strict arg key, tags
  do t over tags~makeArray(" ")
    select
      when t == "weight" then if wordpos(key, "weight avoirdupois") = 0 then return .false
      when t == "imperial" then if key~pos("imperial") = 0 & key~pos("uk") = 0 & key \== "long" then return .false
      when t == "us" then if key~left(2) \== "us" & key~pos("_us") = 0 & key \== "short" then return .false
      when t == "metric" then if key~pos("metric") = 0 & key \== "tonne" then return .false
      when t == "sa" then if key \== "sa" then return .false
      when t == "au" then if key \== "au" & key \== "australian" then return .false
      when t == "usbar" then if key \== "us_liquid" & key \== "us_customary" & key \== "us" then return .false
      otherwise if key~pos(t) = 0 then return .false
    end
  end
  return .true

/* for a caller with no options to offer: what must be clarified, what the
   wording settled, and the value when it can be computed */
::method clarify
  use strict arg text, responses = (.directory~new)
  return self~decide(text, .array~new, responses)

::method clarifyItem
  use strict arg term, question, choices
  d = .directory~new
  d["term"] = term; d["question"] = question; d["choices"] = choices
  return d

::method decide
  expose concepts quarterIs settled
  use strict arg question, options, responses = (.directory~new)
  numeric digits 40
  out = .directory~new
  out["pick"] = 0; out["tier"] = ""; out["value"] = ""; out["why"] = ""; out["hang_on"] = ""; out["caveats"] = .array~new; out["computed"] = ""; out["computed_by"] = ""
  /* the pound sign: after a number and before "of" it is written as a
     measure ("90£ of LLM") and is asked about as the word pound; before a
     number it is money. Two currencies in one problem need an exchange
     rate, which is not supported. */
  /* money signs. Before a number the pound sign is money ("gbp"); after a
     number it is written as a measure ("90 pound-sign of LLM") and is asked
     about as the word pound. The euro sign is money either side. */
  question = self~unglue(question)
  question = self~moneySign(question, "C2A3"x, "gbp", "pounds")
  question = self~moneySign(question, "E282AC"x, "eur", "eur")
  /* CLARIFY: what must be settled before anything is calculated */
  need = .array~new
  term = self~unknownConcept(question)
  if term \== "" then do
    if responses~hasIndex(term) & responses[term]~string~dataType("N") then concepts[term] = .array~of(responses[term]~string, "count")
    else need~append(self~clarifyItem(term, "How many is a" term~word(1) || "'s" term~word(2) || "?", .array~new))
  end
  r = .GsmReader~new
  sents = r~sentences(question)
  if sents~items = 0 then do; out["why"] = "no sentence"; return out; end
  seen = ""
  taken = ""
  occ = .array~new
  milesNamed = .false
  do s over sents
    do t over s
      if wordpos(t["w"], "mile miles mi") > 0 then milesNamed = .true
    end
  end
  metalNamed = .false
  travelNamed = .false
  do s over sents
    do t over s
      if concepts~hasIndex(t["w"]) then if concepts[t["w"]][2] == "metalword" then metalNamed = .true
      tw = t["w"]
      if \concepts~hasIndex(tw) then tw = self~singular(tw)
      if concepts~hasIndex(tw) then if concepts[tw][2] == "travelword" then travelNamed = .true
    end
  end
  measure = "of long tall wide high deep thick away apart per a an each and or from to in is are was were for by on at the . , ? ! ; : than that which"
  do s over sents
    k = 0
    do while k < s~items
      k = k + 1
      t = s[k]
      w = ""
      if k < s~items then do
        two = t["w"] self~singular(s[k + 1]["w"])
        if concepts~hasIndex(two) then do; w = two; k = k + 1; end
      end
      if w == "" then w = self~singular(t["w"])
      if \concepts~hasIndex(w) then w = t["w"]
      if \concepts~hasIndex(w) then iterate
      c = concepts[w]
      if wordpos(c[2], "which nonsi defined metal travel mixed") = 0 then iterate
      if c[2] == "mixed" & \milesNamed then iterate
      /* "quarter past six", "a quarter of an hour", "next quarter": a time */
      if w == "quarter" then do
        n1 = ""; n2 = ""; n3 = ""; p1 = ""
        if k < s~items then n1 = s[k + 1]["w"]
        if k + 1 < s~items then n2 = s[k + 2]["w"]
        if k + 2 < s~items then n3 = s[k + 3]["w"]
        if k > 1 then p1 = s[k - 1]["w"]
        if n1 == "past" then iterate
        if n1 == "to" & k + 1 < s~items then if s[k + 2]["num"] \== "" then iterate
        if n1 == "of" & wordpos(n2, "a an the") > 0 & wordpos(n3, "hour day year century mile") > 0 then iterate
        if wordpos(p1, "last this next previous each every per financial fiscal calendar") > 0 & n1 \== "of" then iterate
      end
      if c[2] == "metal" & \metalNamed then iterate
      if c[2] == "travel" & \travelNamed then iterate
      id = w~translate("_", " ")
      if c[2] == "defined" then do
        /* a measure when it follows a number and no thing follows it */
        prev = ""; if k > 1 then prev = s[k - 1]["w"]
        nx = "."; if k < s~items then nx = s[k + 1]["w"]
        if \prev~dataType("N") then iterate
        if wordpos(nx, measure) > 0 | nx~dataType("N") then iterate
        /* "12 inches shorter" is a measure; "3 yard sales" may be a name:
           only the singular word before another word is in doubt */
        if wordpos(t["w"], "foot yard chain stone") = 0 then iterate
        if wordpos(nx, "shorter longer taller wider higher deeper less more equals every across square cubic") > 0 then iterate
        id = w "" nx
        id = id~space(1)~translate("_", " ")
        if wordpos(id, seen) > 0 then iterate
        seen = seen id
        if responses~hasIndex(w) then if wordpos(responses[w]~string, "unit thing") > 0 then do
          taken = taken w "=" responses[w]~string || ";"
          iterate
        end
        choices = .array~new
        d = .directory~new; d["key"] = "unit"; d["text"] = "a unit of measurement (" || c[1] || ")"; choices~append(d)
        d = .directory~new; d["key"] = "thing"; d["text"] = "part of the name of a thing ('" || w nx || "')"; choices~append(d)
        need~append(self~clarifyItem(w, "Is '" || w || "' in '" || w nx || "' a unit of measurement?", choices))
        iterate
      end
      choices = .array~new; keys = ""
      do pair over c[1]~makeArray(";")
        parse var pair key "=" text
        if key~left(6) == "metal:" then do
          if \metalNamed then iterate
          key = key~substr(7)
        end
        d = .directory~new; d["key"] = key; d["text"] = text
        choices~append(d); keys = keys key
      end
      /* clarified in the question itself ("imperial pints", "troy ounces",
         "weighs 90 pounds", "a pint in London"): nothing is asked that the
         wording settles, and each place the word stands is read by itself */
      tags = self~saidTags(s, k, w)
      fit = .array~new
      if tags \== "" then do ch over choices
        if self~fits(ch["key"], tags) then fit~append(ch)
      end
      if fit~items = 1 then do
        occ~append(.array~of(s, k, w, fit[1]["key"]))
        iterate
      end
      if wordpos(id, seen) > 0 then iterate
      seen = seen id
      if responses~hasIndex(w) then if wordpos(responses[w]~string, keys) > 0 then do
        taken = taken w "=" responses[w]~string || ";"
        iterate
      end
      if fit~items > 1 then choices = fit
      if wordpos(c[2], "which metal travel mixed") > 0 then need~append(self~clarifyItem(w, "Which" w || "?", choices))
      else need~append(self~clarifyItem(w, "'" || w || "' is not an SI unit. Is it" choices[1]["text"] || "?", choices))
    end
  end
  /* what the wording settled. One meaning for a word: it holds wherever the
     word stands, and nothing more is asked about it. Several meanings ("a
     pint in London, a pint in Adelaide"): each place keeps its own. */
  said = .directory~new
  do o over occ
    if \said~hasIndex(o[3]) then said[o[3]] = ""
    if wordpos(o[4], said[o[3]]) = 0 then said[o[3]] = said[o[3]] o[4]
  end
  do wd over said~allIndexes
    if said[wd]~words = 1 then do
      responses[wd] = said[wd]~strip
      taken = taken wd "=" said[wd]~strip "(as written);"
      kept = .array~new
      do nd over need
        if nd["term"] \== wd then kept~append(nd)
      end
      need = kept
      iterate
    end
    do o over occ
      if o[3] \== wd then iterate
      o[1][o[2]]["w"] = wd || ":" || o[4]
      taken = taken wd "=" o[4] "(as written);"
    end
  end
  if need~items > 0 then do
    out["hang_on"] = "CLARIFY"; out["clarify"] = need
    out["why"] = "to be clarified first:" need[1]["question"]
    return out
  end
  out["clarified"] = taken~strip
  /* relations between named things are read first: "12 more than jar A" is
     a line between two things, not an amount to be combined at will */
  rel = .GsmRelate~new~solve(sents)
  if rel \== .nil then do
    out["computed"] = rel["value"] + 0; out["computed_by"] = "relations:" rel["graph"]
    rk = rKey(rel["value"])
    do i = 1 to options~items
      if rKey(options[i]) == rk then do
        out["pick"] = i; out["value"] = options[i]; out["tier"] = "R"
        out["why"] = "relations:" rel["graph"]
        return out
      end
    end
  end
  settled = responses
  /* one running balance, in the order told: "of the remaining" is of the
     balance as it then stands */
  led = .GsmLedger~new~solve(sents)
  if led \== .nil then do
    if out["computed"] == "" then do; out["computed"] = led["value"] + 0; out["computed_by"] = "balance:" led["steps"]; end
    lk = rKey(led["value"])
    do i = 1 to options~items
      if rKey(options[i]) == lk then do
        out["pick"] = i; out["value"] = options[i]; out["tier"] = "L"
        out["why"] = "balance:" led["steps"]
        return out
      end
    end
  end
  quarterIs = "fourth"
  if responses~hasIndex("quarter") then quarterIs = responses["quarter"]~string
  qs = .array~new
  do s over sents
    self~quantities(s, qs)
  end
  out["quantities"] = self~show(qs)
  target = self~target(sents[sents~items])
  /* pounds settled as money are money; so are euros and dollars */
  do q over qs
    do j = 2 to 3
      if q[j] == "pound" then if responses~hasIndex("pound") then if responses["pound"]~string == "currency" then q[j] = "gbp"
      if q[j] == "euro" then q[j] = "eur"
      if q[j] == "m" then if responses~hasIndex("m") then do
        if responses["m"]~string == "mile" then q[j] = "mile"
        if responses["m"]~string == "minute" then q[j] = "minute"
      end
      if q[j] == "dollar" then q[j] = "usd"
    end
  end
  bare = .false
  last = sents[sents~items]
  do i = 1 to last~items - 1
    if last[i]["w"] == "how" & last[i + 1]["w"] == "much" then bare = .true
  end
  /* "how much rum remains?": rum is what is measured, not a unit */
  if bare & target \== "?" then do
    isUnit = .false
    do q over qs
      if q[2] == target | q[3] == target then isUnit = .true
    end
    if \isUnit & wordpos(target, "dollar euro usd eur gbp") = 0 then target = "?"
  end
  if target == "dollar" then target = "usd"
  if target == "euro" then target = "eur"
  curs = ""; mass = .false; priceIn = ""
  do q over qs
    if wordpos(q[2], "gbp eur usd") > 0 then do
      if wordpos(q[2], curs) = 0 then curs = curs q[2]
      if q[3] \== "" then priceIn = q[2]
    end
    do j = 2 to 3
      f = self~factor(q[j], responses)
      if f \== .nil then if f[2] == "kg" then mass = .true
    end
  end
  /* CLARIFY, second step: how much of what? Asked only when the question
     leaves it open, and before any rate, so that no rate is asked for that
     the chosen reading does not need. */
  if bare & target == "?" & (curs~words > 1 | (curs~words > 0 & mass)) then do
    choices = .array~new; keys = ""
    if mass | priceIn \== "" then do
      d = .directory~new; d["key"] = "weight"; d["text"] = "a weight, in kg"; choices~append(d); keys = keys "weight"
    end
    do c over curs~space~makeArray(" ")
      d = .directory~new; d["key"] = "money_" || c; d["text"] = "money, in" c~upper; choices~append(d); keys = keys "money_" || c
    end
    pickd = ""
    if responses~hasIndex("how much") then pickd = responses["how much"]~string
    if wordpos(pickd, keys) = 0 then do
      out["hang_on"] = "CLARIFY"
      out["clarify"] = .array~of(self~clarifyItem("how much", "How much of what?", choices))
      out["why"] = "to be clarified first: How much of what?"
      return out
    end
    out["clarified"] = (out["clarified"] "how much =" pickd || ";")~strip
    if pickd == "weight" then target = "kg"; else target = pickd~substr(7)
  end
  if target == "usd" & curs~words = 1 then target = curs~strip
  /* CLARIFY, third step: exchange rates. SLAM never supplies one: the
     caller does (its own figure, or the fx endpoint's), in a stated
     direction, and it is used exactly as given. */
  into = ""
  if wordpos(target, "gbp eur usd") > 0 then into = target
  else if curs~words > 1 then do
    into = priceIn
    if into == "" then into = curs~word(1)
  end
  if into \== "" then do
    need = .array~new
    do c over curs~space~makeArray(" ")
      if c == into then iterate
      term = c || "_" || into
      rate = ""
      if responses~hasIndex(term) then rate = self~exact(responses[term]~string)
      if rate == "" then do
        need~append(self~clarifyItem(term, "What is the exchange rate: 1" c~upper "= how many" into~upper || "?", .array~new))
        iterate
      end
      out["clarified"] = (out["clarified"] "1" c~upper "=" responses[term]~string into~upper || ";")~strip
      /* every answer that rests on a rate says whose rate and of what day */
      src = ""; day = ""
      if responses~hasIndex(term || "_source") then src = responses[term || "_source"]~string
      if responses~hasIndex(term || "_date") then day = responses[term || "_date"]~string
      cav = "uses 1" c~upper "=" responses[term]~string into~upper || ":"
      if src \== "" & day \== "" then cav = cav "rate from" src "on" day
      else cav = cav "rate as given by the caller, with no source or date stated"
      out["caveats"]~append(cav)
      do q over qs
        if q[2] == c then do; q[1] = rMul(q[1], rate); q[2] = into; end
        if q[3] == c then do; q[1] = rDiv(q[1], rate); q[3] = into; end
      end
    end
    if need~items > 0 then do
      out["hang_on"] = "CLARIFY"; out["clarify"] = need
      out["why"] = "to be clarified first:" need[1]["question"]
      return out
    end
  end
  /* defined units of one kind are brought to one unit: the one asked for,
     or the SI unit */
  bases = .directory~new
  do q over qs
    do j = 2 to 3
      f = self~factor(q[j], responses)
      if f == .nil then iterate
      if \bases~hasIndex(f[2]) then bases[f[2]] = ""
      if wordpos(q[j], bases[f[2]]) = 0 then bases[f[2]] = bases[f[2]] q[j]
    end
  end
  tf = self~factor(target, responses)
  if tf \== .nil then if bases~hasIndex(tf[2]) then if wordpos(target, bases[tf[2]]) = 0 then bases[tf[2]] = bases[tf[2]] target
  /* a rate the problem states itself ("Each gallon has 10 cups") is
     believed over the table: units of that kind are left as written */
  own = ""
  do st over sents
    do i = 1 to st~items - 3
      if wordpos(st[i]["w"], "each every a one per") = 0 then iterate
      fa = self~factor(self~singular(st[i + 1]["w"]), responses)
      if fa == .nil then iterate
      do j = i + 2 to min(i + 4, st~items - 1)
        if st[j]["num"] == "" then iterate
        fb = self~factor(self~singular(st[j + 1]["w"]), responses)
        if fb \== .nil then if fb[2] == fa[2] then own = own fa[2]
        leave
      end
    end
  end
  if own \== "" then out["clarified"] = (out["clarified"] "the problem's own rate is used, not the table's;")~strip
  do b over bases~allIndexes
    if wordpos(b, own) > 0 then iterate
    if bases[b]~words < 2 then iterate
    goal = b; gf = "1/1"
    if tf \== .nil then if tf[2] == b then do; goal = target; gf = tf[1]; end
    do q over qs
      f = self~factor(q[2], responses)
      if f \== .nil then if f[2] == b then do; q[1] = rMul(q[1], rDiv(f[1], gf)); q[2] = goal; end
      f = self~factor(q[3], responses)
      if f \== .nil then if f[2] == b then do; q[1] = rDiv(q[1], rDiv(f[1], gf)); q[3] = goal; end
    end
  end
  out["quantities"] = self~show(qs)
  out["target"] = target
  if qs~items < 2 then do; out["why"] = "fewer than two quantities"; return out; end
  if qs~items > 6 then do; out["why"] = "more than six quantities"; return out; end
  found = self~search(qs)
  /* values whose unit is the one asked for */
  each = .false
  do t over sents[sents~items]
    if wordpos(t["w"], "each per every average a an one") > 0 then each = .true
  end
  vals = .directory~new
  do k over found~allIndexes
    parse var k v "|" un "|" ud
    if un == "" & ud == "" then if target \== "?" & target \== "scalar" then iterate
    if target \== "?" then if un \== target & un \== "?" then iterate
    if ud \== "" & \each then iterate
    if v~left(1) == "-" then iterate
    vals[v] = 1
  end
  hits = .array~new
  do i = 1 to options~items
    if vals~hasIndex(rKey(options[i])) then do; hits~append(i); iterate; end
    /* an option written to so many places matches a value that rounds to it */
    o = options[i]~string~strip
    if \o~dataType("N") | o~pos(".") = 0 then iterate
    places = o~length - o~pos(".")
    numeric digits 40
    do v over vals~allIndexes
      parse var v vn "/" vd
      if format(vn / vd, , places) = o then do; hits~append(i); leave; end
    end
  end
  n = vals~items
  /* v0.21: a single value that the units allow is good evidence for an
     option that matches it, but it is not a reading of the text: given as
     "computed" in v0.18 to v0.20 it was wrong on 57 of 3,711 development
     problems. computed now comes from relations and balances only. */
  select
    when n = 0 then out["why"] = "no calculation with sound units gives" target
    when hits~items = 0 then out["why"] = n "value(s) with sound units, none is an option"
    when hits~items > 1 then out["why"] = hits~items "options can be reached"
    otherwise do
      out["pick"] = hits[1]; out["value"] = options[hits[1]]
      if n = 1 then out["tier"] = "A"; else out["tier"] = "B"
      out["why"] = n "value(s) with sound units; one is an option"
    end
  end
  return out

::method show
  use strict arg qs
  s = ""
  do q over qs
    s = s q[1] || "[" || q[2] || "/" || q[3] || "]"
  end
  return s~strip

/* the quantities of one sentence, appended to qs as (value "n/d", unit, per) */
::method quantities
  expose quarterIs settled
  use strict arg toks, qs
  if \var("quarterIs") then quarterIs = "fourth"
  if \var("settled") then settled = .directory~new
  n = toks~items
  i = 0
  do while i < n
    i = i + 1
    t = toks[i]; w = t["w"]
    v = t["num"]
    nx = ""; if i < n then nx = toks[i + 1]["w"]
    pv = ""; if i > 1 then pv = toks[i - 1]["w"]
    /* numbers the words imply (proposals of ChatGPT and Gemini, 22 December
       2026): a span of weekdays counted at both ends; a share split with
       one other person; things in pairs */
    days = "monday tuesday wednesday thursday friday saturday sunday"
    if wordpos(w, days) > 0 & i + 2 <= n then do
      if wordpos(nx, "to through until thru") > 0 & wordpos(toks[i + 2]["w"], days) > 0 then do
        span = (wordpos(toks[i + 2]["w"], days) - wordpos(w, days) + 7) // 7 + 1
        qs~append(.array~of(span || "/1", "day", ""))
        i = i + 2
        iterate
      end
    end
    if wordpos(w, "splits split shares shared share") > 0 then do
      do j = i + 1 to min(i + 8, n - 2)
        if toks[j]["w"] == "with" & wordpos(toks[j + 1]["w"], "his her a their") > 0 & wordpos(toks[j + 2]["w"], "friend brother sister wife husband partner roommate neighbor mother father mom dad son daughter cousin") > 0 then do
          qs~append(.array~of("1/2", "", ""))
          leave
        end
      end
    end
    if wordpos(w, "paired pairs couples mates") > 0 & pv \== "of" then if \var("halved") then do
      halved = 1
      qs~append(.array~of("1/2", "", ""))
    end
    /* "one pint": a number when a defined measure follows */
    if v == "" & w == "one" then if self~factor(self~singular(nx), settled) \== .nil then v = 1
    /* scalar words */
    if v == "" then do
      c = self~conceptAt(toks, i)
      if c \== .nil then if c[2] == "count" then do
        i = i + c[3] - 1
        qs~append(.array~of(c[1] || "/1", self~unitAfter(toks, i)[1], ""))
        iterate
      end
      /* "a pint in London": one of a measure the wording has settled */
      if (w == "a" | w == "an") & nx~pos(":") > 0 then do
        qs~append(.array~of("1/1", nx, ""))
        i = i + 1
        iterate
      end
      /* "poured a dram already": one of a measure that has been settled,
         unless it is the measure of something ("a cup of flour") */
      if (w == "a" | w == "an") & i + 1 <= n then do
        mu = self~singular(nx)
        nn = ""; if i + 2 <= n then nn = toks[i + 2]["w"]
        if settled~hasIndex(mu) & nn \== "of" then do
          qs~append(.array~of("1/1", mu, ""))
          i = i + 1
          iterate
        end
      end
      sc = ""
      /* a quarter settled as a coin or a quarter-hundredweight is a measure */
      if w == "quarter" & quarterIs \== "fourth" then do
        qv = self~quarterValue(quarterIs)
        qs~append(.array~of(qv[1], qv[2], ""))
        iterate
      end
      select
        when w == "half" then sc = "1/2"
        when w == "twice" | w == "double" | w == "doubled" | w == "doubles" then sc = "2/1"
        when w == "triple" | w == "thrice" | w == "tripled" | w == "triples" then sc = "3/1"
        when w == "quarter" & pv \== "the" & wordpos(nx, "of as") > 0 then sc = "1/4"
        when w == "third" & (pv == "a" | pv == "one") & wordpos(nx, "of as") > 0 then sc = "1/3"
        otherwise nop
      end
      if sc \== "" then do
        /* "half an hour", "half a dozen": a measure, not a scalar */
        if w == "half" & wordpos(nx, "a an") > 0 & i + 1 < n then do
          c = self~conceptAt(toks, i + 2)
          if c \== .nil then if c[2] == "count" then do
            i = i + 1 + c[3]
            qs~append(.array~of(rDiv(c[1] || "/1", "2/1"), self~unitAfter(toks, i)[1], ""))
            iterate
          end
          u = self~singular(toks[i + 2]["w"])
          qs~append(.array~of("1/2", u, ""))
          i = i + 2
          iterate
        end
        qs~append(.array~of(sc, "", ""))
      end
      iterate
    end
    val = ""
    if w~pos("/") > 0 then do
      parse var w fa "/" fb
      if fa~dataType("W") & fb~dataType("W") then if fb \= 0 then val = fa || "/" || fb
      if val \== "" then val = rKey(val)
    end
    if val == "" then do
      if v~length > 15 then iterate
      val = rKey(v)
    end
    /* "3 other people", "herself and her 4 friends": the speaker counts too */
    plusOne = (nx == "other" | nx == "others")
    do j = max(1, i - 4) to i - 1
      if wordpos(toks[j]["w"], "herself himself myself themselves yourself") > 0 then plusOne = .true
    end
    if plusOne then val = rAdd(val, "1/1")
    /* "1.6 million", "3 baker's dozen" */
    c = self~conceptAt(toks, i + 1)
    if c \== .nil then do
      val = rMul(val, c[1] || "/1")
      i = i + c[3]
      nx = ""; if i < n then nx = toks[i + 1]["w"]
      if c[2] == "count" then do
        qs~append(.array~of(val, self~unitAfter(toks, i)[1], ""))
        iterate
      end
    end
    /* "two thirds", "3 fourths" */
    parts = "halves 2 thirds 3 fourths 4 quarters 4 fifths 5 sixths 6 eighths 8 tenths 10"
    p = wordpos(nx, parts)
    if wordpos(nx, "quarter quarters") > 0 & quarterIs \== "fourth" then do
      qv = self~quarterValue(quarterIs)
      qs~append(.array~of(rMul(val, qv[1]), qv[2], ""))
      i = i + 1
      iterate
    end
    if p > 0 & p // 2 = 1 then do
      qs~append(.array~of(rDiv(val, parts~word(p + 1) || "/1"), "", ""))
      i = i + 1
      iterate
    end
    if nx == "%" | nx == "percent" then do
      qs~append(.array~of(rDiv(val, "100/1"), "", ""))
      i = i + 1
      iterate
    end
    if nx == "times" | (w~pos("/") > 0 & wordpos(nx, "of as") > 0) then do
      qs~append(.array~of(val, "", ""))
      iterate
    end
    if t["money"] then do
      per = self~perAfter(toks, i + 1)
      qs~append(.array~of(val, "dollar", per))
      iterate
    end
    ua = self~unitAfter(toks, i)
    u = ua[1]
    if u == "dollar" | u == "buck" then u = "dollar"
    if u == "cent" then do; u = "dollar"; val = rDiv(val, "100/1"); end
    per = ""
    if ua[2] > 0 then per = self~perAfter(toks, ua[2] + 1)
    qs~append(.array~of(val, u, per))
  end

/* the unit after token i: (unit, index of its token or 0) */
::method unitAfter
  use strict arg toks, i
  do k = i + 1 to min(i + 4, toks~items)
    w = toks[k]["w"]
    if toks[k]["num"] \== "" then leave
    if wordpos(w, self~class~fillers) > 0 then iterate
    if wordpos(w, self~class~enders) > 0 then leave
    if w~verify("abcdefghijklmnopqrstuvwxyz") > 0 then leave
    return .array~of(self~singular(w), k)
  end
  return .array~of("?", 0)

/* "per hour", "an hour", "each", "every day" at token k: the denominator */
::method perAfter
  use strict arg toks, k
  if k > toks~items then return ""
  w = toks[k]["w"]
  if w == "each" | w == "apiece" then do
    /* "each day": a real denominator; a bare "each": any count */
    if k < toks~items then do
      x = toks[k + 1]["w"]
      if wordpos(x, self~class~enders) = 0 & x~verify("abcdefghijklmnopqrstuvwxyz") = 0 & toks[k + 1]["num"] == "" then return self~singular(x)
    end
    return "each"
  end
  if wordpos(w, "per a an every") = 0 then return ""
  last = ""
  do j = k + 1 to min(k + 3, toks~items)
    x = toks[j]["w"]
    if toks[j]["num"] \== "" then leave
    if wordpos(x, self~class~enders) > 0 then leave
    if x~verify("abcdefghijklmnopqrstuvwxyz") > 0 then leave
    if wordpos(x, "before after when while until and but for on in at to from by with so then") > 0 then leave
    last = self~singular(x)
    /* "per hour before the crash": a measure ends the rate */
    if wordpos(last, "second minute hour day week month year") > 0 then leave
  end
  return last

::method singular
  use strict arg w
  if w~pos(":") > 0 then return w
  if w~length > 4 & w~right(3) == "ies" then return w~left(w~length - 3) || "y"
  if w~length > 4 & (w~right(4) == "ches" | w~right(4) == "shes" | w~right(4) == "sses" | w~right(3) == "xes") then return w~left(w~length - 2)
  if w~length > 3 & w~right(1) == "s" & w~right(2) \== "ss" then return w~left(w~length - 1)
  return w

/* the unit the question asks for; "?" when it does not say */
::method target
  use strict arg q
  n = q~items
  do i = 1 to n
    w = q[i]["w"]
    if w \== "how" & w \== "what" then iterate
    nx = ""; if i < n then nx = q[i + 1]["w"]
    rest = ""
    do k = i + 1 to n; rest = rest q[k]["w"]; end
    if w == "how" & nx == "many" then do
      ua = self~unitAfter(q, i + 1)
      if ua[1] == "time" | ua[1] == "?" then return "?"
      return ua[1]
    end
    money = "money cost costs spend spent earn earned earns make makes made pay paid pays save saved price profit dollar dollars charge charged owe owes worth revenue budget salary bill change"
    if w == "how" & nx == "much" then do
      do x over rest~makeArray(" ")
        if wordpos(x, money) > 0 then return "dollar"
      end
      ua = self~unitAfter(q, i + 1)
      if wordpos(ua[1], "do doe did will would is are wa were") > 0 then return "?"
      return ua[1]
    end
    if w == "how" & nx == "long" then return "?"
    if w == "what" then do
      do x over rest~makeArray(" ")
        if wordpos(x, money) > 0 then return "dollar"
        if x == "percent" | x == "percentage" then return "scalar"
      end
      return "?"
    end
  end
  return "?"

/* every typed value reachable using each quantity exactly once */
::method search
  use strict arg qs
  n = qs~items
  best = .directory~new
  do i = 1 to n
    d = .directory~new
    d[qs[i][1] || "|" || qs[i][2] || "|" || qs[i][3]] = 1
    best[2 ** (i - 1)] = d
  end
  full = 2 ** n - 1
  do mask = 1 to full
    if best~hasIndex(mask) then iterate
    d = .directory~new
    /* every split of mask into two parts, the lowest bit kept in the first */
    low = lowBit(mask)
    rest = mask - low
    sub = rest
    do forever
      a = low + (rest - sub)      /* part with the lowest bit */
      b = sub
      if b > 0 then self~combine(best[a], best[b], d)
      if sub = 0 then leave
      sub = bitAndInt(sub - 1, rest)
    end
    best[mask] = d
  end
  return best[full]

::method combine
  use strict arg da, db, out
  if out~items > 4000 then return
  do ka over da~allIndexes
    parse var ka va "|" ua "|" pa
    do kb over db~allIndexes
      parse var kb vb "|" ub "|" pb
      sa = (ua == "" & pa == ""); sb = (ub == "" & pb == "")
      /* add and subtract: like with like */
      u = self~alike(ua, pa, ub, pb)
      if u \== .nil then do
        out[rAdd(va, vb) || "|" || u] = 1
        dv = rSub(va, vb)
        if dv~left(1) == "-" then dv = rSub(vb, va)
        out[dv || "|" || u] = 1
      end
      /* multiply */
      m = rMul(va, vb)
      select
        when sa & sb then out[m || "||"] = 1
        when sa then out[m || "|" || ub || "|" || pb] = 1
        when sb then out[m || "|" || ua || "|" || pa] = 1
        when pa \== "" & pb == "" & (pa == ub | pa == "each" | ub == "?") then out[m || "|" || ua || "|"] = 1
        when pb \== "" & pa == "" & (pb == ua | pb == "each" | ua == "?") then out[m || "|" || ub || "|"] = 1
        when pa \== "" & pb \== "" then do
          if pa == ub then out[m || "|" || ua || "|" || pb] = 1
          if pb == ua then out[m || "|" || ub || "|" || pa] = 1
        end
        otherwise do
          /* two counts: 3 boxes of 12 pencils */
          out[m || "|" || ua || "|"] = 1
          if ub \== ua then out[m || "|" || ub || "|"] = 1
        end
      end
      /* divide, both ways */
      self~divide(va, ua, pa, sa, vb, ub, pb, sb, out)
      self~divide(vb, ub, pb, sb, va, ua, pa, sa, out)
    end
  end

::method divide
  use strict arg va, ua, pa, sa, vb, ub, pb, sb, out
  if vb~left(2) == "0/" then return
  q = rDiv(va, vb)
  select
    when sb & \sa then out[q || "|" || ua || "|" || pa] = 1
    when sa & sb then out[q || "||"] = 1
    when sa then nop
    when pa == "" & pb == "" then do
      if ua == ub | ua == "?" | ub == "?" then out[q || "||"] = 1
      if ua \== ub then out[q || "|" || ua || "|" || ub] = 1
    end
    when pa == "" & pb \== "" then do
      if ua == ub | ua == "?" then out[q || "|" || pb || "|"] = 1
    end
    when pa \== "" & pb == "" then do
      /* dollar per hour / 60: handled by the scalar case; rate / count */
      nop
    end
    otherwise do
      if ua == ub & pa == pb then out[q || "||"] = 1
    end
  end

/* the unit of a sum, or .nil when the two cannot be added */
::method alike
  use strict arg ua, pa, ub, pb
  if pa \== pb then return .nil
  if ua == ub then return ua || "|" || pa
  if ua == "?" & ub \== "" then return ub || "|" || pb
  if ub == "?" & ua \== "" then return ua || "|" || pa
  return .nil

/* ---- exact fractions as "n/d", d > 0, lowest terms ---- */
::routine rKey public
  use strict arg x
  numeric digits 40
  x = x~strip
  if x~pos("/") > 0 then do
    parse var x n "/" d
    return rNorm(n, d)
  end
  if \x~dataType("N") then return "?"
  d = 1
  do while x \= x~trunc
    x = x * 10; d = d * 10
  end
  return rNorm(x~trunc, d)

::routine rNorm
  use strict arg n, d
  numeric digits 40
  if d < 0 then do; n = -n; d = -d; end
  a = abs(n); b = d
  do while b \= 0
    t = a // b; a = b; b = t
  end
  if a = 0 then a = 1
  return (n % a) || "/" || (d % a)

::routine rAdd
  use strict arg x, y
  numeric digits 40
  parse var x a "/" b
  parse var y c "/" d
  return rNorm(a * d + c * b, b * d)

::routine rSub
  use strict arg x, y
  numeric digits 40
  parse var x a "/" b
  parse var y c "/" d
  return rNorm(a * d - c * b, b * d)

::routine rMul
  use strict arg x, y
  numeric digits 40
  parse var x a "/" b
  parse var y c "/" d
  return rNorm(a * c, b * d)

::routine rDiv
  use strict arg x, y
  numeric digits 40
  parse var x a "/" b
  parse var y c "/" d
  return rNorm(a * d, b * c)

::routine lowBit
  use strict arg m
  b = 1
  do while m // (b * 2) = 0
    b = b * 2
  end
  return b

::routine bitAndInt
  use strict arg a, b
  r = 0; p = 1
  do while a > 0 & b > 0
    if a // 2 = 1 & b // 2 = 1 then r = r + p
    a = a % 2; b = b % 2; p = p * 2
  end
  return r
