/* GsmSkill.cls -- the SLAM decision engine's arithmetic word-problem
 * reader (GSM8K). It reads a problem into a story of quantities (who has
 * how many of what, rates, changes, relations), builds the calculation
 * from that story, runs it in exact decimal arithmetic (50 digits, the
 * Maths library's own default), and answers the number. It never matches
 * an option by its look.
 *
 *  Architecture: Tom Dyer (decide by constructing and running the
 *                calculation, not by judging whether an answer looks right)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-21
 *
 *  Guards (no answer rather than a wrong one):
 *   - every number in the problem must be used by the calculation;
 *   - every sentence must be read (a sentence with a number or a relation
 *     word that no reading covers stops the problem);
 *   - the answer must be a whole number (all GSM8K answers are).
 *  Each operation is recorded as a step ("48 / 2 = 24"), so a reading can
 *  be checked against a worked solution, not only its final answer.
 */

::class GsmReader public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::attribute steps get
::attribute why get

::method init
  expose steps why
  steps = .array~new
  why = ""

/* solve: the answer, or "" with the reason in ~why */
::method solve
  expose steps why facts used total last owner names
  use strict arg text
  numeric digits 50
  steps = .array~new; why = ""
  facts = .array~new; used = 0; total = 0; last = .nil; owner = ""
  signal on syntax name cannot
  sents = self~sentences(text)
  names = self~namesIn(text)
  do s over sents
    do t over s
      if t["num"] \== "" then do
        total = total + 1
        t["id"] = "n" || total
      end
    end
  end
  /* the question: the last sentence; its clause before "how/what" is a statement */
  q = sents[sents~items]
  qs = self~splitQuestion(q)
  do i = 1 to sents~items - 1
    if \self~statement(sents[i]) then return self~fail("sentence" i "not read:" self~show(sents[i]))
  end
  if qs[1]~items > 0 then if \self~statement(qs[1]) then return self~fail("question clause not read:" self~show(qs[1]))
  res = self~question(qs[2])
  if res == .nil then return ""
  v = res[1]
  /* every number in the problem must have fed the answer */
  do k = 1 to total
    if wordpos("n" || k, res[2]) = 0 then return self~fail("number" k "of" total "did not feed the answer")
  end
  if \v~datatype("W") then do
    if abs(v - format(v, , 0)) < 0.000001 then v = format(v, , 0)
    else return self~fail("not a whole number:" v)
  end
  return v / 1
cannot:
  if .environment~hasIndex("GSMTRACE") then raise propagate
  co = condition("O")
  return self~fail("reader fault:" co["MESSAGE"])

::method fail
  expose why
  use strict arg reason
  why = reason
  return ""

::method step
  expose steps
  use strict arg a, op, b, r
  steps~append(a op b "=" r)
  return r

/* ---------- text into sentences of tokens ---------- */
::method sentences
  use strict arg text
  t = text~changeStr("0a"x, " ")~changeStr("’", "'")~changeStr("“", '"')~changeStr("”", '"')
  out = .array~new
  cur = ""
  do i = 1 to t~length
    c = t~subchar(i)
    cur = cur || c
    if "?.!"~pos(c) > 0 then do
      nxt = t~subchar(i + 1)
      if c == "." & (cur~substr(cur~length - 1, 1)~datatype("W") & nxt~datatype("W")) then iterate
      if nxt == " " | nxt == "" then do
        if cur~strip \== "" then out~append(self~tokens(cur))
        cur = ""
      end
    end
  end
  if cur~strip \== "" then out~append(self~tokens(cur))
  return out

::method tokens
  use strict arg s
  numeric digits 50
  s = s~changeStr("'s ", " ")~changeStr("s' ", "s ")
  words = .array~new
  w = ""
  do i = 1 to s~length + 1
    c = s~subchar(i)
    keep = c~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") = 0 & c \== ""
    if \keep & (c == "." | c == "," | c == "/") & w~right(1)~datatype("W") & s~subchar(i + 1)~datatype("W") then keep = .true
    if keep then do; w = w || c; iterate; end
    if w \== "" then do; words~append(w); w = ""; end
    if c == "$" then words~append("$")
    if c == "%" then words~append("%")
    if c == "?" then words~append("?")
    if c == "," then words~append(",")
  end
  /* tokens: w (lower case), cap (written with a capital), num (value) */
  out = .array~new
  money = .false
  do i = 1 to words~items
    raw = words[i]
    if raw == "$" then do; money = .true; iterate; end
    t = .directory~new
    t["w"] = raw~lower
    t["cap"] = raw~left(1)~datatype("U")
    t["num"] = ""
    t["money"] = money
    money = .false
    v = raw~changeStr(",", "")
    if v~pos("/") > 0 then do
      parse var v a "/" b
      if a~datatype("W") & b~datatype("W") & b \= 0 then t["num"] = a / b
    end
    else if v~datatype("N") then t["num"] = v + 0
    else t["num"] = self~wordNumber(t["w"])
    out~append(t)
  end
  return self~joinNumbers(out)

::method wordNumber
  use strict arg w
  units = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen"
  tens = "twenty thirty forty fifty sixty seventy eighty ninety"
  if units~wordPos(w) > 0 & w \= "one" then return units~wordPos(w) - 1
  if tens~wordPos(w) > 0 then return (tens~wordPos(w) + 1) * 10
  if w = "dozen" then return 12
  return ""

/* "twenty five" -> 25; "3 dozen" -> 36; "2 hundred" -> 200 */
::method joinNumbers
  use strict arg toks
  numeric digits 50
  out = .array~new
  do t over toks
    if out~items > 0 then do
      p = out[out~items]
      /* "twenty five", and "one hundred forty four": units after tens */
      if p["num"] \== "", t["num"] \== "", p["w"]~datatype("W") = 0, t["w"]~datatype("W") = 0, p["num"] // 10 = 0, p["num"] // 100 >= 20, t["num"] < 10, t["num"] > 0, p["num"] < 1000 then do
        p["num"] = p["num"] + t["num"]; p["w"] = p["w"] t["w"]; iterate
      end
      /* "one hundred", "a hundred" */
      if p["num"] == "" & (p["w"] = "one" | p["w"] = "a") & (t["w"] = "hundred" | t["w"] = "thousand") then do
        p["num"] = 100
        if t["w"] = "thousand" then p["num"] = 1000
        p["w"] = p["w"] t["w"]; iterate
      end
      /* "three hundred forty": tens or units after a hundred, in words */
      if p["num"] \== "", t["num"] \== "", t["w"]~datatype("W") = 0, p["w"]~word(p["w"]~words) = "hundred", t["num"] < 100, t["num"] > 0 then do
        p["num"] = p["num"] + t["num"]; p["w"] = p["w"] t["w"]; iterate
      end
      if p["num"] \== "" & (t["w"] = "dozen" | t["w"] = "hundred" | t["w"] = "thousand") then do
        f = 12
        if t["w"] = "hundred" then f = 100
        if t["w"] = "thousand" then f = 1000
        p["num"] = p["num"] * f; p["w"] = p["w"] t["w"]; iterate
      end
    end
    out~append(t)
  end
  return out

::method show
  use strict arg toks
  s = ""
  do t over toks; s = s t["w"]; end
  return s~strip

/* names: words written with a capital that are not ordinary sentence words */
::method namesIn
  use strict arg text
  stop = "The A An If How What When Each Every In On At After Before Then She He They It His Her Their There This That These Those Mr Mrs Ms Dr Also But And So For Of To Some All One Two Three Four Five Six Seven Eight Nine Ten Monday Tuesday Wednesday Thursday Friday Saturday Sunday January February March April May June July August September October November December Calculate Find Given Assuming Suppose"
  out = .array~new
  t = text~changeStr("'", " ")
  do w over t~makeArray(" ")
    w = w~strip("B", ".,?!:;()")
    if w == "" then iterate
    if \w~left(1)~datatype("U") then iterate
    if stop~caselessWordPos(w) > 0 then iterate
    if w~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ") \= 0 then iterate
    if \out~hasItem(w~lower) then out~append(w~lower)
  end
  return out

::method splitQuestion
  use strict arg q
  pre = .array~new; post = .array~new
  at = 0
  do i = 1 to q~items
    if "how what calculate find"~wordPos(q[i]["w"]) > 0 then do; at = i; leave; end
  end
  if at = 0 then return .array~of(pre, q)
  do i = 1 to at - 1
    if q[i]["w"] \= "," then pre~append(q[i])
  end
  do i = at to q~items; post~append(q[i]); end
  /* "If ..." introduces the clause */
  if pre~items > 0 then if pre[1]["w"] = "if" then pre~delete(1)
  return .array~of(pre, post)

/* ---------- statements ---------- */
::attribute facts get

::method subjectOf
  expose owner names
  use strict arg toks
  do t over toks
    if names~hasItem(t["w"]) then do; owner = t["w"]; return owner; end
    if t["num"] \== "" then leave
  end
  return owner

/* one sentence: answers .false when a number or relation in it is not read */
::method statement
  expose facts used last owner names
  use strict arg toks
  numeric digits 50
  who = self~subjectOf(toks)
  read = .true
  i = 1
  do while i <= toks~items
    t = toks[i]
    w = t["w"]
    nx = self~w(toks, i + 1); nx2 = self~w(toks, i + 2); nx3 = self~w(toks, i + 3)
    /* twice / half / N times as many ... as REF */
    if w = "twice" | w = "double" | w = "triple" | (t["num"] \== "" & nx = "times") then do
      f = 2
      if w = "triple" then f = 3
      if t["num"] \== "" then do; f = t["num"]; used = used + 1; end
      ref = self~refAfter(toks, i)
      if ref == .nil then return .false
      v = self~step(ref["value"], "*", f, ref["value"] * f)
      noun = self~nounAround(toks, i, ref["noun"])
      self~fact(who, noun, v, t["money"] | ref["money"], ref["src"] self~idOf(t))
      i = self~skipTo(toks, i, "as than"); iterate
    end
    if w = "half" | (w = "a" & (nx = "third" | nx = "quarter")) then do
      d = 2
      if nx = "third" then d = 3
      if nx = "quarter" then d = 4
      ref = self~refAfter(toks, i)
      if ref == .nil then return .false
      v = self~step(ref["value"], "/", d, ref["value"] / d)
      self~fact(who, self~nounAround(toks, i, ref["noun"]), v, ref["money"], ref["src"])
      i = self~skipTo(toks, i, "as of than"); iterate
    end
    if t["num"] \== "" then do
      n = t["num"]
      used = used + 1
      select
        /* N more / fewer (noun) than REF */
        when nx = "more" | nx = "fewer" | nx = "less" | (nx2 = "more" | nx2 = "fewer" | nx2 = "less") & self~hasWord(toks, i, "than") then do
          ref = self~refAfter(toks, i)
          if ref == .nil then return .false
          if nx = "more" | nx2 = "more" then v = self~step(ref["value"], "+", n, ref["value"] + n)
          else v = self~step(ref["value"], "-", n, ref["value"] - n)
          self~fact(who, self~nounAround(toks, i, ref["noun"]), v, t["money"] | ref["money"], ref["src"] t["id"])
          i = self~skipTo(toks, i, "than"); iterate
        end
        /* N% more / less than REF, N% of REF */
        when nx = "%" | nx = "percent" then do
          if nx3 = "than" | (nx2 = "more" | nx2 = "less" | nx2 = "fewer") then do
            ref = self~refAfter(toks, i)
            if ref == .nil then return .false
            if nx2 = "more" then v = self~step(ref["value"], "*", 1 + n / 100, ref["value"] * (1 + n / 100))
            else v = self~step(ref["value"], "*", 1 - n / 100, ref["value"] * (1 - n / 100))
            self~fact(who, ref["noun"], v, ref["money"], ref["src"] t["id"])
            i = self~skipTo(toks, i, "than"); iterate
          end
          if nx2 = "of" then do
            ref = self~refAfter(toks, i + 2)
            if ref == .nil then return .false
            v = self~step(ref["value"], "*", n / 100, ref["value"] * n / 100)
            self~fact(who, ref["noun"], v, ref["money"], ref["src"] t["id"])
            i = i + 3; iterate
          end
          return .false
        end
        /* a fraction "1/4 of REF" */
        when n < 1 & nx = "of" then do
          ref = self~refAfter(toks, i + 1)
          if ref == .nil then return .false
          v = self~step(ref["value"], "*", n, ref["value"] * n)
          self~fact(who, ref["noun"], v, ref["money"], ref["src"] t["id"])
          i = i + 2; iterate
        end
        /* a rate: N (noun) per / an / a / each UNIT */
        when self~rateUnit(toks, i) \== "" then do
          u = self~rateUnit(toks, i)
          f = .directory~new
          f["owner"] = who; f["noun"] = self~nounAfter(toks, i); f["value"] = n
          f["kind"] = "rate"; f["per"] = u; f["money"] = t["money"]; f["src"] = t["id"]
          facts~append(f); last = f
          i = i + 1; iterate
        end
        otherwise do
          self~fact(who, self~nounAfter(toks, i), n, t["money"], t["id"])
          i = i + 1; iterate
        end
      end
    end
    i = i + 1
  end
  return read

::method idOf
  use strict arg t
  if t~hasIndex("id") then return t["id"]
  return ""

::method w
  use strict arg toks, i
  if i < 1 | i > toks~items then return ""
  return toks[i]["w"]

::method hasWord
  use strict arg toks, from, word
  do i = from to toks~items
    if toks[i]["w"] = word then return .true
  end
  return .false

::method skipTo
  use strict arg toks, from, words
  do i = from + 1 to toks~items
    if words~wordPos(toks[i]["w"]) > 0 then do
      /* past the reference that follows */
      j = i + 1
      do while j <= toks~items
        if toks[j]["num"] \== "" | toks[j]["w"] = "," | toks[j]["w"] = "and" then leave
        j = j + 1
      end
      return j
    end
  end
  return toks~items + 1

/* the noun a number counts: the next word that is not filler */
::method nounAfter
  use strict arg toks, i
  skip = "more less fewer of the a an his her their its new old big small large extra other additional different same whole full"
  do j = i + 1 to min(toks~items, i + 4)
    w = toks[j]["w"]
    if toks[j]["num"] \== "" | w = "," then leave
    if skip~wordPos(w) > 0 then iterate
    return self~singular(w)
  end
  return ""

::method nounAround
  use strict arg toks, i, default
  n = self~nounAfter(toks, i)
  if n = "" | "as times than many much"~wordPos(n) > 0 then return default
  return n

::method singular
  use strict arg w
  if w~length > 3 & w~right(3) = "ies" then return w~left(w~length - 3) || "y"
  if w~length > 3 & w~right(1) = "s" & w~right(2) \= "ss" then return w~left(w~length - 1)
  return w

::method rateUnit
  use strict arg toks, i
  units = "hour minute day week month year item piece page box bag pack person kid child student mile kilometer pound kg ounce cup slice hour game book ticket"
  do j = i + 1 to min(toks~items, i + 4)
    w = toks[j]["w"]
    if toks[j]["num"] \== "" then return ""
    if "per an a each every"~wordPos(w) > 0 & j < toks~items then do
      u = self~singular(toks[j + 1]["w"])
      if w = "a" | w = "an" then do
        if units~wordPos(u) = 0 then return ""
      end
      if w = "each" & (j = toks~items | toks[j + 1]["w"] = "," | toks[j + 1]["w"] = "?") then return "item"
      return u
    end
  end
  return ""

/* the quantity a relation refers to: "as/than/of NAME", else the last fact */
::method refAfter
  expose facts last names
  use strict arg toks, i
  do j = i + 1 to toks~items
    w = toks[j]["w"]
    if "as than of"~wordPos(w) > 0 then do
      do k = j + 1 to min(toks~items, j + 4)
        if names~hasItem(toks[k]["w"]) then return self~latestOf(toks[k]["w"])
      end
    end
  end
  return last

::method latestOf
  expose facts
  use strict arg who
  do i = facts~items to 1 by -1
    if facts[i]["owner"] = who then return facts[i]
  end
  return .nil

::method fact
  expose facts last
  use strict arg who, noun, value, money = .false, src = ""
  f = .directory~new
  f["owner"] = who; f["noun"] = noun; f["value"] = value
  f["kind"] = "count"; f["per"] = ""; f["money"] = money; f["src"] = src~space
  facts~append(f); last = f
  return f

/* ---------- the question ---------- */
::method question
  expose facts used last
  use strict arg q
  numeric digits 50
  qw = " " || self~show(q) || " "
  if facts~items = 0 then do; self~fail("no quantities read"); return .nil; end
  do t over q
    if t["num"] \== "" then do; self~fail("number inside the question"); return .nil; end
  end
  asked = ""
  do i = 1 to q~items - 1
    if q[i]["w"] = "many" then do; asked = self~singular(self~w(q, i + 1)); leave; end
  end
  rates = .array~new; counts = .array~new
  do f over facts
    if f["kind"] = "rate" then rates~append(f)
    else counts~append(f)
  end
  /* a rate times a count of its unit */
  if rates~items = 1 & counts~items = 1 then do
    r = rates[1]; c = counts[1]
    if self~sameUnit(c["noun"], r["per"]) then return .array~of(self~step(r["value"], "*", c["value"], r["value"] * c["value"]), r["src"] c["src"])
    cv = self~convert(c["value"], c["noun"], r["per"])
    if cv \== "" then return .array~of(self~step(r["value"], "*", cv, r["value"] * cv), r["src"] c["src"])
    self~fail("rate per" r["per"] "and count of" c["noun"] "do not match"); return .nil
  end
  if rates~items > 0 then do; self~fail("rates not combined"); return .nil; end
  /* a total of the quantities asked about */
  total = qw~pos(" altogether ") > 0 | qw~pos(" total ") > 0 | qw~pos(" in all ") > 0 | qw~pos(" combined ") > 0 | qw~pos(" together ") > 0
  if total then do
    s = 0; parts = ""; src = ""
    do f over counts
      if asked \= "" & f["noun"] \= "" & f["noun"] \= asked & \self~relatedNoun(f["noun"], asked) then iterate
      s = s + f["value"]; parts = parts "+" f["value"]; src = src f["src"]
    end
    if parts = "" then do; self~fail("nothing to total"); return .nil; end
    return .array~of(self~step(parts~substr(4), "", "", s), src)
  end
  /* how many more ... than: the difference of the two quantities compared */
  if qw~pos(" more ") > 0 & qw~pos(" than ") > 0 & counts~items = 2 then do
    a = counts[2]; b = counts[1]
    return .array~of(self~step(a["value"], "-", b["value"], abs(a["value"] - b["value"])), a["src"] b["src"])
  end
  /* no form of question this reader can construct: no answer */
  self~fail("question form not read"); return .nil

::method sameUnit
  use strict arg a, b
  return self~singular(a) = self~singular(b)

::method relatedNoun
  use strict arg a, b
  return a~left(4) = b~left(4)

::method convert
  use strict arg v, from, to
  numeric digits 50
  from = self~singular(from); to = self~singular(to)
  m = .directory~new
  m["minute"] = 1; m["hour"] = 60; m["day"] = 1440; m["week"] = 10080
  if m~hasIndex(from) & m~hasIndex(to) then return self~step(v, "*", m[from] "/" m[to], v * m[from] / m[to])
  return ""
