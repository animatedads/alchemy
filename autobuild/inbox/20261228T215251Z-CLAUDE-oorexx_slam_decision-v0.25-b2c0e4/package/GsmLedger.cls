/* GsmLedger.cls -- one running balance, read in the order the story tells it.
 *
 *  Architecture: Tom Dyer. Design proposals, passed on by Tom Dyer on 22
 *  December 2026: ChatGPT ("Every operation creates a new version of the
 *  balance. 'Remaining' binds to the latest relevant balance") and Gemini
 *  (a remaining register after each mutating verb). Code: Claude (Fable
 *  5.2), 2026-12-22.
 *
 *    "Josh had 100 candies."                              balance 100
 *    "He gave his 3 siblings 10 candies each."            - 3 x 10  -> 70
 *    "Then he gave half of the remaining candies away."   - 1/2 of 70 -> 35
 *    "He wants to eat 16."                                - 16 -> 19
 *    "How many are left?"                                 19
 *
 *  A fraction "of the remaining", "of what was left", "of the rest" is taken
 *  of the balance as it then stands; a fraction with no such word is taken of
 *  the amount the story began with.
 *
 *  One balance holds one kind of thing: a story that counts coins and
 *  dollars is not a single balance and is left alone.
 *
 *  It answers only when every number in the problem was used by a step it
 *  understood and the question asks what is left. Anything else: .nil.
 *
 *  GsmLedger~new~solve(sentences) -> Directory value, steps (text), or .nil.
 */
::class GsmLedger public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-22"

::method solve
  expose why
  use strict arg sents
  why = ""
  numeric digits 30
  starts = "has had have having starts started start owns owned holds held contains contained"
  minus = "spent spends spend gave gives give given lost loses lose ate eats eat eaten sold sells sell used uses use" -
          "paid pays pay donated donates donate broke breaks removed removes threw throws drank drinks drink"
  plus = "got gets get received receives receive found finds find earned earns earn won wins win added adds add" -
         "collected collects picked picks"
  rest = "remaining left rest remainder"
  ask = "how what calculate find determine"
  bar = "more than times twice thrice fewer less double triple per every"
  bal = ""; init = ""; changes = 0; asked = .false; kind = ""
  steps = .array~new
  do s over sents
    cl = .array~new; cur = .array~new; inAsk = .false
    was = ""
    do t over s
      w = t["w"]; before = was; was = w
      /* "half of what is left" asks nothing */
      if \inAsk & wordpos(w, ask) > 0 & before \== "of" then do
        if cur~items > 0 then cl~append(.array~of(cur, .false))
        cur = .array~new; inAsk = .true
      end
      if \inAsk & wordpos(w, "and then but") > 0 then do
        if cur~items > 0 then cl~append(.array~of(cur, .false))
        cur = .array~new
        iterate
      end
      cur~append(t)
    end
    if cur~items > 0 then cl~append(.array~of(cur, inAsk))
    do c over cl
      toks = c[1]
      nums = .array~new; frac = ""; verb = ""; ofRest = .false; each = .false
      units = .array~new
      do i = 1 to toks~items
        t = toks[i]; w = t["w"]
        nx = ""; if i < toks~items then nx = toks[i + 1]["w"]
        pv = ""; if i > 1 then pv = toks[i - 1]["w"]
        /* v0.21: a fraction in words this reader does not hold, or "Smith
           gave him": left out, they made a wrong balance */
        if wordpos(w, "fourth fifth sixth seventh eighth ninth tenth thirds fourths fifths sixths sevenths eighths ninths tenths quarters") > 0 | w~left(4) == "one-" | w~left(4) == "two-" | w~left(6) == "three-" then return self~no("statement not read:" self~text(toks))
        if w~pos("/") > 0 & t["num"] == "" then return self~no("statement not read:" self~text(toks))
        if wordpos(w, "him her them") > 0 & wordpos(pv, minus) > 0 then return self~no("statement not read:" self~text(toks))
        if wordpos(w, bar) > 0 then return self~no("statement not read:" self~text(toks))
        if wordpos(w, rest) > 0 then ofRest = .true
        if w == "each" | w == "apiece" then each = .true
        if verb == "" then do
          if wordpos(w, starts) > 0 then verb = "start"
          if wordpos(w, minus) > 0 then verb = "minus"
          if wordpos(w, plus) > 0 then verb = "plus"
        end
        if w == "half" then do; frac = 1 / 2; iterate; end
        if w == "quarter" & (pv == "a" | pv == "one") & nx == "of" then do; frac = 1 / 4; iterate; end
        if w == "third" & (pv == "a" | pv == "one") & nx == "of" then do; frac = 1 / 3; iterate; end
        if t["num"] \== "" then do
          if nx == "%" | nx == "percent" then frac = t["num"] / 100
          else if t["num"] > 0 & t["num"] < 1 & nx == "of" then frac = t["num"]
          else do
            nums~append(t["num"])
            /* what the number counts: one balance holds one kind of thing */
            u = "$"
            if \t["money"] then do
              u = nx
              if wordpos(u, "more extra additional other of the") > 0 & i + 2 <= toks~items then u = toks[i + 2]["w"]
              if u~right(1) == "s" & u~length > 3 then u = u~left(u~length - 1)
            end
            units~append(u)
          end
        end
      end
      if c[2] then do
        if nums~items > 0 | frac \== "" then return self~no("a number in the question")
        do t over toks
          if wordpos(t["w"], rest) > 0 | t["w"] == "remain" | t["w"] == "remains" then asked = .true
        end
        iterate
      end
      if nums~items = 0 & frac == "" then iterate
      if verb == "" then return self~no("statement not read:" self~text(toks))
      /* the last number's unit is the balance's kind ("3 siblings 10 candies each") */
      if nums~items > 0 then do
        u = units[units~items]
        if kind == "" then kind = u
        else if u \== kind then return self~no("statement not read:" self~text(toks))
      end
      select
        when verb == "start" & bal == "" & nums~items = 1 & frac == "" then do
          bal = nums[1]; init = bal
          steps~append("begins with" bal)
        end
        when verb == "start" then return self~no("statement not read:" self~text(toks))
        when bal == "" then return self~no("statement not read:" self~text(toks))
        when frac \== "" & nums~items = 0 then do
          if ofRest then amt = frac * bal; else amt = frac * init
          if ofRest then steps~append(verb frac "of the" bal "then left ="  amt); else steps~append(verb frac "of the" init "it began with =" amt)
          if verb == "minus" then bal = bal - amt; else bal = bal + amt
          changes = changes + 1
        end
        when frac == "" & nums~items = 1 then do
          if verb == "minus" then bal = bal - nums[1]; else bal = bal + nums[1]
          steps~append(verb nums[1] "->" bal)
          changes = changes + 1
        end
        when frac == "" & nums~items = 2 & each then do
          amt = nums[1] * nums[2]
          if verb == "minus" then bal = bal - amt; else bal = bal + amt
          steps~append(verb nums[1] "x" nums[2] "->" bal)
          changes = changes + 1
        end
        otherwise return self~no("statement not read:" self~text(toks))
      end
      if bal < 0 then return self~no("a value below nothing")
    end
  end
  if \asked | changes = 0 | bal == "" then return self~no("no balance, no change, or the question does not ask what is left")
  out = .directory~new
  out["value"] = bal
  out["steps"] = steps~makeString("L", "; ")
  return out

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
