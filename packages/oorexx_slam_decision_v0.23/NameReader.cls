/* NameReader.cls -- which Jackson? A name borne by two people in a text, and
 *  then used bare.
 *
 *  Architecture: Tom Dyer, 22 December 2026: "black Jackson and white Jackson
 *  ... are different Jacksons. A reference to Jackson when you have more than
 *  one Jackson is ambiguous."
 *  Code: Claude (Opus 5.6), 2026-12-22. Word lists: name_words.src.
 *
 *  .NameReader~new~clarify(text [, responses]) -> Directory hang_on, clarify
 *    (term is the name, lower case), clarified.
 *  Two bearers: contrary states (old, young), different forenames before one
 *  surname, different surnames after one forename, or Mr and Mrs. A bare name
 *  is settled when only one bearer had been named by then.
 */
::class NameReader public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-22"

::method init
  expose pairs men women fore nots
  pairs = .array~new; men = ""; women = ""; fore = ""; nots = ""
  s = .stream~new(filespec("location", .context~package~name) || "name_words.src")
  if s~open("read") \== "READY:" then raise syntax 93.900 array("name_words.src cannot be read")
  do while s~lines > 0
    line = s~linein~strip
    if line == "" | line~left(1) == "#" then iterate
    parse var line name "|" rest
    select
      when name == "contrary" then pairs = rest~makeArray("|")
      when name == "titles_m" then men = rest
      when name == "titles_f" then women = rest
      when name == "forenames" then fore = rest
      when name == "not_names" then nots = rest
      otherwise nop
    end
  end
  s~close

::method clarify
  expose fore nots men women
  use strict arg text, responses = (.directory~new)
  out = .directory~new; out["clarify"] = .array~new; out["clarified"] = ""; out["hang_on"] = ""
  toks = .array~new
  do t over .DateReader~tokens(text)
    n = .directory~new
    r = t["raw"]; if r~right(2) == "'s" then do; r = r~left(r~length - 2); t["stop"] = .true; end
    n["r"] = r; n["w"] = r~lower
    n["ends"] = (t["stop"] | t["comma"]) & wordpos(r~lower, "mr mrs ms dr st") = 0
    n["cap"] = (r~length >= 2 & r~left(1)~datatype("U") & r~datatype("M") & wordpos(r~lower, nots) = 0)
    toks~append(n)
  end
  /* uses of each name in order: a qualifier (kind:word) or "" when bare */
  uses = .directory~new; order = .array~new
  do i = 1 to toks~items
    t = toks[i]
    if \t["cap"] then iterate
    prev = ""; prevCap = .false
    if i > 1 then if \toks[i - 1]["ends"] then do; 
      prev = toks[i - 1]["w"]; prevCap = toks[i - 1]["cap"]
      /* "Ask Jackson": a capital that only starts a sentence is no name */
      starts = (i = 2); if i > 2 then starts = toks[i - 2]["ends"]
      if starts & wordpos(prev, fore men women) = 0 then prevCap = .false
    end
    nextCap = ""
    if i < toks~items & \t["ends"] then if toks[i + 1]["cap"] then nextCap = toks[i + 1]["w"]
    q = self~qualifier(prev, prevCap)
    select
      when q \== "" & nextCap == "" then nop
      when nextCap \== "" & wordpos(t["w"], fore) > 0 then q = "after:" || nextCap
      when nextCap \== "" then iterate
      when prevCap then iterate     /* a full name of some other kind */
      otherwise q = ""
    end
    if \uses~hasIndex(t["w"]) then do; uses[t["w"]] = .array~new; order~append(t["w"]); end
    uses[t["w"]]~append(q)
  end
  do name over order
    known = .array~new; open = .false
    do q over uses[name]
      if q == "" then do; if known~items \= 1 then open = .true; iterate; end
      new = .true
      do k over known; if \self~different(k, q) then new = .false; end
      if new then known~append(q)
    end
    if known~items < 2 | \open then iterate
    shown = name~left(1)~upper || name~substr(2)
    n = .directory~new
    n["term"] = name; n["question"] = "Which" shown "is meant by '" || shown || "'?"
    n["choices"] = .array~new; keys = ""
    do k over known
      parse var k kind ":" w
      said = w shown
      if kind == "fore" | kind == "title" then said = w~left(1)~upper || w~substr(2) shown
      if kind == "after" then said = shown w~left(1)~upper || w~substr(2)
      c = .directory~new; c["key"] = said~lower~translate("_", " "); c["text"] = said
      n["choices"]~append(c); keys = keys c["key"]
    end
    r = ""; if responses~hasIndex(name) then r = responses[name]~strip~lower~translate("_", " ")
    if r \== "" & wordpos(r, keys) > 0 then out["clarified"] = (out["clarified"] name "=" r || ";")~strip
    else out["clarify"]~append(n)
  end
  if out["clarify"]~items > 0 then out["hang_on"] = "CLARIFY"
  return out

::method qualifier private
  expose pairs men women fore
  use strict arg prev, prevCap
  if prev == "" then return ""
  do p over pairs; if wordpos(prev, p) > 0 then return "state:" || prev; end
  if wordpos(prev, men women) > 0 & prevCap then return "title:" || prev
  if wordpos(prev, fore) > 0 & prevCap then return "fore:" || prev
  return ""

/* do two descriptions of one name have to be two people? */
::method different private
  expose pairs men women
  use strict arg a, b
  parse var a ka ":" wa; parse var b kb ":" wb
  if ka \== kb | wa == wb then return .false
  if ka == "state" then do
    do p over pairs; if wordpos(wa, p) > 0 & wordpos(wb, p) > 0 then return .true; end
    return .false
  end
  if ka == "title" then return (wordpos(wa, men) > 0) \= (wordpos(wb, men) > 0)
  return .true

::requires "DateReader.cls"
