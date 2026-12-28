/* test_dates.rex -- dates and times: what is asked, and what is computed.
 *  Architecture: Tom Dyer. Code and cases: Claude (Opus 5.6), 2026-12-22.
 *  Part 1: tests/fixtures/dates/calendar_keys.jsonl, answers made by
 *  Python's datetime and the IANA zone data, not by this package. A row with
 *  "ask" must first be held for exactly that term, and answered only then.
 *  Part 2: wording, each case beside one that must NOT ask.
 */
here = filespec("location", .context~package~name)
g = .DateReader~new
fails = 0; n = 0
do file over .array~of("calendar_keys", "dtg_keys")
s = .stream~new(here || "fixtures/dates/" || file || ".jsonl"); s~open("read")
do while s~lines > 0
  r = .json~new~fromJson(s~linein); n = n + 1
  if r["ask"] \== "" then do
    d = g~clarify(r["question"])
    if d["hang_on"] \== "CLARIFY" | d["computed"] \== "" then do; call bad "not held:" r["question"]; iterate; end
    if d["clarify"]~items \= 1 | d["clarify"][1]["term"] \== r["ask"] then do; call bad "asked" d["clarify"][1]["term"] "not" r["ask"] ":" r["question"]; iterate; end
  end
  resp = .directory~new
  do k over r["responses"]~allIndexes; resp[k] = r["responses"][k]; end
  d = g~clarify(r["question"], resp)
  if d["computed"]~string \== r["want"] then call bad r["question"] "got" d["computed"] "want" r["want"] "|" d["why"]
end
s~close
end
keys = n
/* text | terms asked, in order, commas between; - for none */
do c over .array~of( -
  "The review is on 6/7/2026.|date order", "The review is on 16/7/2026.|-", "The review is on 7/7/2026.|-", "The review is on 2026-07-06.|-", -
  "It ran from 6/7/2026 to 25/7/2026.|-", "It costs 2/5 times less.|-", "The price was cut by 1/4.|-", "He spent 1/2 on 3/4 of the land.|-", "Send it by 6/7.|date order", "Send it on 6/7 at noon.|date order", "Due 6/7/26 at the latest.|date order", "Due 25/7/26 at the latest.|date order", -
  "Due 28/12/27.|date order", "Due 28-12-27.|date order", "Due 12/28/27.|-", "Due 7/7/26.|-", "Issued 99/12/27.|-", "Issued 27/12/99.|-", -
  "Paid 6/7/2026, due 28/12/27.|date order", "Paid 16/7/2026, due 28/12/27.|-", "Issued 45/12/27, due 28/12/27.|-", "Due 28/12/27 (DD/MM/YY).|-", -
  "What day is 6/7/2026 in MM/DD/YYYY?|-", -
  "We meet biweekly.|biweekly", "We meet every fortnight.|-", "The bimonthly report is late.|bimonthly", -
  "The report is bi monthly.|bi monthly", "The report is bi-annually revised.|bi-annually", "The report is semi-monthly.|-", "It is a biennial event.|-", -
  "Call me at 3pm CST.|cst", "Call me at 3pm CET.|-", "The CST team is away.|-", "Call at 9am IST and 4pm BST.|ist,bst", -
  "The offer ends at midnight on Friday.|midnight", "The job runs at midnight.|-", "It closes at midnight on the 5th.|midnight", -
  "Lunch is at 12 pm.|12 pm", "Lunch is at 1 pm.|-", -
  "See you at half seven.|half seven", "I ate half seven pies.|-", "I ate half of it.|-", -
  "It ships in the summer.|summer", "It ships in Sydney in the summer.|-", "The spring in the lock broke.|-", "Prices fall in June.|-", -
  "Finish it by end of day.|end of day", "Q3 revenue is up.|q3", -
  "The meeting is next Friday.|today", "The meeting is on Friday.|-", -
  "Today is Wednesday 23 December 2026. The meeting is next Friday.|next friday", -
  "Today is Saturday 26 December 2026. The meeting is next Friday.|-", -
  "Today is 31 January 2026. What is the date one month from today?|month end", -
  "Today is 30 January 2024. What is the date one year from today?|-", -
  "How many days are there from 1 May 2026 to 5 May 2026 inclusive?|-", "How many nights are there from 1 May 2026 to 5 May 2026?|-")
  parse var c text "|" want
  d = g~clarify(text); got = ""
  do x over d["clarify"]; got = got || "," || x["term"]; end
  got = got~strip("L", ","); if got == "" then got = "-"
  n = n + 1
  if got \== want then call bad "asked" got "want" want ":" text
end
/* dates that do not exist, stories in doubt, two todays: nothing computed */
do c over .array~of("The lease ends on 30 February 2026.", "It is due on 31/04/2026.", "It is dated 2026-13-01.", "What day of the week was 29 February 1900?", "The call is on Friday 23 December 2026.", "The call is on Tuesday, 23/12/2026.")
  n = n + 1; d = g~clarify(c)
  if d["hang_on"] \== "CONFLICT" | d["computed"] \== "" then call bad "a date that does not exist passed:" c
end
do c over .array~of("Jane thinks today is 18 June 2019. What is the date tomorrow?", "Today is 18 June 2019. Today is 19 June 2019. What is the date tomorrow?", -
  "Today is 18 June 2019. The trip lasts 3 days. What is the date tomorrow?", "Today is 18 June 2019. What is the date of the match?")
  n = n + 1; d = g~clarify(c)
  if d["computed"] \== "" then call bad "computed" d["computed"] "from a story in doubt:" c
end
/* a response outside the choices is asked again; the caveat on holidays */
n = n + 1; if g~clarify("The call is on Wednesday, 23 December 2026.")["hang_on"] \== "" then call bad "a right weekday was refused"
r = .directory~new; r["date order"] = "sideways"
n = n + 1; if g~clarify("What day of the week is 06/07/2026?", r)["hang_on"] \== "CLARIFY" then call bad "a response outside the choices was taken"
/* Tom Dyer: "assume 2026" */
r = .directory~new; r["date order"] = "day_month"
d = g~clarify("What day of the week is 25/7/26?", r)
n = n + 1; if d["computed"] \== "Saturday" | d["dates"][1]["date"] \== "2026-07-25" | d["caveats"]~items \= 1 then call bad "25/7/26:" d["computed"] d["hang_on"]
/* Japanese era years. Tom Dyer: "when the text mentions japan" */
do c over .array~of("Due 08/12/27.|3||", "The Tokyo office wants it by 08/12/27.|3|era_year|2026-12-27", "Sent from Japan on 08/12/27.|3|day_month|2027-12-08", -
  "Sent from Japan on 28/12/27.|2|year_month|2028-12-27", "Issued R8.12.27.|0||2026-12-27", "Issued H28/12/27.|0||2016-12-27", "Issued S64.1.7.|0||1989-01-07", -
  "Issued" "E4BBA4E5928C38E5B9B43132E69C883237E697A5"x || ".|0||2026-12-27", "Issued" "32303236E5B9B43132E69C883237E697A5"x || ".|0||2026-12-27")
  parse var c text "|" many "|" k "|" want
  n = n + 1; d = g~clarify(text); m = 0
  if d["clarify"]~items > 0 then m = d["clarify"][1]["choices"]~items
  era = .false
  if m > 0 then do x over d["clarify"][1]["choices"]; if x["key"] == "era_year" then era = .true; end
  if text~pos("Due 08") = 1 then do; if era then call bad "an era year offered with no mention of Japan"; iterate; end
  if text~pos("08/12/27") > 0 & \era then call bad "no era year offered:" text
  if text~pos("08/12/27") = 0 & m \= many then call bad text m "choices, want" many
  r = .directory~new; if k \== "" then r["date order"] = k
  d = g~clarify(text, r)
  if d["dates"]~items \= 1 then call bad text k "no date:" d["why"]; else if d["dates"][1]["date"] \== want then call bad text k "got" d["dates"][1]["date"]
end
do c over .array~of("Issued H32.1.5.", "Issued R1.4.30.")
  n = n + 1; if g~clarify(c)["hang_on"] \== "CONFLICT" then call bad "a date outside its era passed:" c
end
/* military date-time groups: read, not asked about; Tom Dyer's three examples */
do c over .array~of("Depart 221610ZDEC26.|2026-12-22T16:10Z", "Depart 22 1610Z DEC 26.|2026-12-22T16:10Z", "Depart 111345ZFEB14.|2014-02-11T13:45Z", -
  "Log 22161745Zdec26.|2026-12-22T16:17:45Z", "Log 22 1617Z Dec 26.|2026-12-22T16:17Z", "Log 221617RDEC26.|2026-12-22T21:17Z", "Depart 010030AJUL26.|2026-06-30T23:30Z", "Depart 312330YDEC26.|2027-01-01T11:30Z", "Issued 11 FEB 14.|", "Issued 11FEB14.|")
  parse var c text "|" want
  n = n + 1; d = g~clarify(text)
  if d["hang_on"] \== "" | d["dates"]~items \= 1 then call bad text d["hang_on"] d["why"]
  else if want \== "" then do; if d["dates"][1]["utc"] \== want then call bad text "got" d["dates"][1]["utc"]; end
  else if d["dates"][1]["date"] \== "2014-02-11" then call bad text "got" d["dates"][1]["date"]
end
do c over .array~of("Depart 221610JDEC26.|zone j|+01:00|2026-12-22T15:10Z", "Depart 221610Z.|dtg month|2026-12|2026-12-22T16:10Z")
  parse var c text "|" term "|" v "|" want
  n = n + 1; d = g~clarify(text)
  if d["clarify"]~items \= 1 then call bad "not asked:" text; else if d["clarify"][1]["term"] \== term then call bad "asked" d["clarify"][1]["term"] ":" text
  r = .directory~new; r[term] = v
  n = n + 1; d = g~clarify(text, r)
  if d["dates"]~items \= 1 then call bad text "with" v ":" d["why"]; else if d["dates"][1]["utc"] \== want then call bad text "got" d["dates"][1]["utc"]
end
do c over .array~of("Depart 222560ZDEC26.", "Log 22161760ZDEC26.", "Depart 310900ZFEB26.")
  n = n + 1; if g~clarify(c)["hang_on"] \== "CONFLICT" then call bad "an impossible group passed:" c
end
do c over .array~of("Order ref 221610z.", "Part 22161745 shipped.", "Part 991610Z is late.", "Pay 221610 by post.", "He may 26 times.")
  n = n + 1; d = g~clarify(c); if d["hang_on"] \== "" | d["dates"]~items > 0 then call bad "taken for a date:" c
end
/* Tom Dyer's 28/12/27: two readings, and each answer gives its own date */
do c over .array~of("Due 28/12/27.|day_month|2027-12-28|2", "Due 28/12/27.|year_month|2028-12-27|2", "Due 10/11/12.|year_month|2010-11-12|3", "Due 10/11/12.|month_day|2012-10-11|3", "Issued 99/12/27.||2099-12-27|0")
  parse var c text "|" k "|" want "|" many
  r = .directory~new; n = n + 1
  if g~clarify(text)["clarify"]~items > 0 then if g~clarify(text)["clarify"][1]["choices"]~items \= many then call bad text "choices, want" many
  if k \== "" then r["date order"] = k
  d = g~clarify(text, r)
  if d["dates"]~items \= 1 then call bad text k "no date"; else if d["dates"][1]["date"] \== want then call bad text k "got" d["dates"][1]["date"] "want" want
end
r = .directory~new; r["date order"] = "year_month"
d = g~clarify("Paid 6/7/2026, due 28/12/27.", r)
n = n + 1; if d["hang_on"] \== "CLARIFY" then call bad "year first does not settle 6/7/2026"; else if d["clarify"][1]["term"] \== "day or month" then call bad "asked" d["clarify"][1]["term"]
r = .directory~new; r["century"] = "19"; r["date order"] = "day_month"
d = g~clarify("What day of the week was 25/7/26?", r)
n = n + 1; if d["dates"][1]["date"] \== "1926-07-25" | d["caveats"]~items \= 0 then call bad "a century given by the caller was not used"
r = .directory~new; r["days off"] = "sat_sun"
d = g~clarify("What is the date 3 business days after 24 December 2026?", r)
n = n + 1; if d["computed"] \== "2026-12-29" | d["caveats"]~items \= 1 then call bad "business days:" d["computed"] d["caveats"]~items
if fails = 0 then say "PASS test_dates:" n "checks (" || keys "against Python's calendar, zone letters and the IANA zones)"
else say "FAIL test_dates:" fails "of" n
exit (fails > 0)
bad: procedure expose fails
  use arg what
  fails = fails + 1
  if fails <= 25 then say "FAIL" what
  return
::requires "DateReader.cls"
::requires "json.cls"
