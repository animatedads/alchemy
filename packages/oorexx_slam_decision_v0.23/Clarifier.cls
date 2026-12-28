/* Clarifier.cls -- one question to SLAM: what must be settled before anyone
 *  acts on this text? Runs the measures, dates, word-sense, number, name
 *  and computing readers and returns every open question together.
 *
 *  Architecture: Tom Dyer (Question, Clarify, Response, Answer; approved as
 *  one tool on 22 December 2026). Code: Claude (Opus 5.6), 2026-12-22.
 *
 *  .Clarifier~new~clarify(text [, responses]) -> Directory
 *    hang_on    CONFLICT (the text is wrong), CLARIFY, or ""
 *    clarify    Array of term, kind (measure, date, word, number,
 *               name, compute), question, choices
 *    numbers    Array of text, value: numbers written in another form
 *    quantities Array of text, type, meaning, value: cron lines, versions,
 *               subnets, sizes and timeouts
 *    clarified, caveats, dates, computed, computed_by, why
 *  A reader that fails is named in caveats; the others still answer.
 *  computed comes from the dates reader when a date is what is asked, from
 *  the measures reader only when the text holds no date, and never while a
 *  question is open.
 */
::class Clarifier public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-22"

::method clarify
  use strict arg text, responses = (.directory~new)
  out = .directory~new
  out["hang_on"] = ""; out["clarify"] = .array~new; out["clarified"] = ""; out["caveats"] = .array~new
  out["dates"] = .array~new; out["computed"] = ""; out["computed_by"] = ""; out["why"] = ""
  out["numbers"] = .array~new; out["quantities"] = .array~new
  got = .directory~new; plain = text
  /* numbers first: the measures reader is given them in plain form */
  do kind over .array~of("number", "measure", "date", "word", "name", "compute")
    given = text; if kind == "measure" then given = plain
    d = self~run(kind, given, responses~copy)
    if d~isA(.String) then do
      out["caveats"]~append("the" kind "reader failed and was left out:" d)
      iterate
    end
    got[kind] = d
    if kind == "number" then do; plain = d["plain"]; out["numbers"] = d["numbers"]; end
    if kind == "compute" then out["quantities"] = d["quantities"]
    if d["clarify"] \== .nil then do q over d["clarify"]
      q["kind"] = kind
      out["clarify"]~append(q)
    end
    if d["clarified"] \== .nil then if d["clarified"] \== "" then out["clarified"] = (out["clarified"] d["clarified"])~strip
    if d["caveats"] \== .nil then do c over d["caveats"]
      if \out["caveats"]~hasItem(c) then out["caveats"]~append(c)
    end
    if d["hang_on"] == "CONFLICT" then do; out["hang_on"] = "CONFLICT"; out["why"] = d["why"]; end
  end
  if out["clarify"]~items > 0 & out["hang_on"] == "" then out["hang_on"] = "CLARIFY"
  dated = .false
  if got~hasIndex("date") then do
    out["dates"] = got["date"]["dates"]
    dated = (out["dates"]~items > 0 | .DateReader~new~applies(text))
  end
  src = "measure"; if dated then src = "date"
  if out["hang_on"] == "" & got~hasIndex(src) then do
    if got[src]["computed"] \== .nil then out["computed"] = got[src]["computed"]
    if out["computed"] \== "" then out["computed_by"] = got[src]["computed_by"]
    out["why"] = got[src]["why"]
  end
  return out

/* one reader, or the message of its failure */
::method run private
  use strict arg kind, text, responses
  signal on syntax name failed
  select
    when kind == "measure" then return .GsmTyped~new~clarify(text, responses)
    when kind == "date" then return .DateReader~new~clarify(text, responses)
    when kind == "number" then return .NumberReader~new~clarify(text, responses)
    when kind == "compute" then return .ComputeReader~new~clarify(text, responses)
    when kind == "name" then return .NameReader~new~clarify(text, responses)
    otherwise return .SenseReader~new~clarify(text, responses)
  end
failed:
  return condition("O")~message~string

::requires "GsmTyped.cls"
::requires "DateReader.cls"
::requires "SenseReader.cls"
::requires "NumberReader.cls"
::requires "NameReader.cls"
::requires "ComputeReader.cls"
