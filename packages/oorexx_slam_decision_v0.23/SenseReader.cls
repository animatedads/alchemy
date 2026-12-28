/* SenseReader.cls -- words that tell two readers two different things.
 *
 *  Architecture: Tom Dyer (22 December 2026: tabling a proposal is the same
 *  problem as "bi monthly"; Question, Clarify, Response, Answer).
 *  Code: Claude (Opus 5.6), 2026-12-22.
 *
 *  .SenseReader~new~clarify(text [, responses]) -> Directory hang_on
 *    ("CLARIFY" or ""), clarify (Array of term, question, choices),
 *    clarified. The terms, and what settles them, are in word_senses.src.
 *  A place named in the text settles a term only where British and American
 *  use differ by place, and only when one side alone is named.
 */
::class SenseReader public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-22"

::method init
  expose senses
  senses = .array~new
  s = .stream~new(filespec("location", .context~package~name) || "word_senses.src")
  if s~open("read") \== "READY:" then return
  do while s~lines > 0
    line = s~linein~strip
    if line == "" | line~left(1) == "#" then iterate
    parse var line term "|" forms "|" needs "|" nots "|" uk "|" us "|" choices
    d = .directory~new
    d["term"] = term; d["forms"] = forms~makeArray(","); d["needs"] = needs; d["not"] = nots
    d["uk"] = uk; d["us"] = us; d["choices"] = choices
    senses~append(d)
  end
  s~close

::method clarify
  expose senses
  use strict arg text, responses = (.directory~new)
  out = .directory~new; need = .array~new; taken = ""
  sents = .array~new; cur = .array~new
  do t over .DateReader~tokens(text)
    cur~append(t["w"])
    if t["stop"] then do; sents~append(cur); cur = .array~new; end
  end
  if cur~items > 0 then sents~append(cur)
  brit = "uk britain british england english scotland scottish wales parliament commons lords westminster holyrood australia australian ireland irish"
  amer = "us u.s usa america american congress senate congressional washington"
  uk = .false; us = .false
  do s over sents; do w over s
    if wordpos(w, brit) > 0 then uk = .true
    /* "us" is also a pronoun: only the capitals count */
    if w == "us" then do; if wordpos("US", text~translate(" ", ".,;:?!()")) > 0 then us = .true; end
    else if wordpos(w, amer) > 0 then us = .true
  end; end
  do d over senses
    hit = self~find(d, sents)
    if hit == "" then iterate
    parse var hit form "|" settled
    choices = .array~new; keys = ""
    do pair over d["choices"]~makeArray(";")
      parse var pair key "=" said
      parse var key key "<" .
      c = .directory~new; c["key"] = key; c["text"] = said; choices~append(c); keys = keys key
    end
    term = d["term"]; r = ""
    if responses~hasIndex(term) then r = responses[term]~string~strip~lower
    select
      when r \== "" & wordpos(r, keys) > 0 then taken = taken term "=" r || ";"
      when settled \== "" then taken = taken term "=" settled "(as written);"
      when uk & \us & d["uk"] \== "" then taken = taken term "=" d["uk"] "(British use: a place is named);"
      when us & \uk & d["us"] \== "" then taken = taken term "=" d["us"] "(American use: a place is named);"
      otherwise do
        n = .directory~new
        n["term"] = term; n["question"] = "What does '" || form || "' mean here?"; n["choices"] = choices
        need~append(n)
      end
    end
  end
  out["clarify"] = need; out["clarified"] = taken~strip
  out["hang_on"] = ""; if need~items > 0 then out["hang_on"] = "CLARIFY"
  return out

/* "form|settled choice" for the first use that counts, or "" */
::method find private
  use strict arg d, sents
  do s over sents
    all = " "
    do w over s; all = all || w || " "; end
    if d["needs"] \== "" then do
      ok = .false
      do w over s; if wordpos(w, d["needs"]) > 0 then ok = .true; end
      if \ok then iterate
    end
    do form over d["forms"]
      k = form~words
      do i = 1 to s~items - k + 1
        same = .true
        do j = 1 to k
          if s[i + j - 1] \== form~word(j) then same = .false
        end
        if \same then iterate
        if i > 1 then if wordpos(s[i - 1], d["not"]) > 0 then iterate
        near = ""
        do j = max(1, i - 3) to min(s~items, i + k + 2)
          if j < i | j >= i + k then near = near s[j]
        end
        said = ""
        do pair over d["choices"]~makeArray(";")
          parse var pair key "="
          if key~pos("<") = 0 then iterate
          parse var key key "<" cues
          do c over cues~makeArray(",")
            if wordpos(c, near) > 0 & wordpos(key, said) = 0 then said = said key
          end
        end
        if said~words \= 1 then said = ""
        return form || "|" || said~strip
      end
    end
  end
  return ""

::requires "DateReader.cls"
