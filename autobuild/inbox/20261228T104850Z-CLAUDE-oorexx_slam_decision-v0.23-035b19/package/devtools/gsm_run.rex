/* gsm_run.rex -- run the typed word-problem reader over board-style rows.
 *  Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 2026-12-22.
 *  Usage: rexx devtools/gsm_run.rex ROWS.jsonl [FIRST LAST] [show|wrong|-] [us]
 *  us: the caller states its units with every question (US customary,
 *  avoirdupois, statute miles; a quarter is a fourth where "quarter of" is
 *  written, otherwise the coin), as Tom Dyer permitted on 22 December 2026:
 *  units clarified on first submission, only the rest asked.
 *  ROWS: id, question, o4, k4, o10, k10 (built by a prep step from GSM8K with
 *  the Decision Index kit's own option builder). Prints, for the 4-option
 *  and the 10-option track, answered, right and wrong by tier.
 */
parse arg file first last show profile .
if file = "" then do; say "usage: rexx devtools/gsm_run.rex ROWS.jsonl [FIRST LAST] [show]"; exit 2; end
if first = "" then first = 1
if last = "" then last = 999999
logging = .SlamDecisionLogging~new("", .true)
log = logging~loggerFor(.GsmRun~new, "RUN")
s = .stream~new(file); s~open("read")
g = .GsmTyped~new
c. = 0; n = 0; row = 0
call time "R"
do while s~lines > 0
  line = s~linein
  row = row + 1
  if row < first then iterate
  if row > last then leave
  r = .json~new~fromJson(.JsonText~utf8(line))
  n = n + 1
  do track over .array~of(4, 10)
    resp = .directory~new
    if profile == "us" then do
      do pair over "pound=weight lb=avoirdupois ounce=weight oz=weight cup=us_customary pint=us_liquid quart=us_liquid gallon=us_liquid ton=short mile=statute tablespoon=us teaspoon=us gill=us peck=us bushel=us hundredweight=short cwt=short"~makeArray(" ")
        parse var pair pk "=" pv
        resp[pk] = pv
      end
      resp["fluid ounce"] = "us"; resp["fl oz"] = "us"
      resp["quarter"] = "coin"
      if r["question"]~caselessPos("quarter of") > 0 | r["question"]~caselessPos("a quarter as") > 0 then resp["quarter"] = "fourth"
    end
    d = g~decide(r["question"], r["o" || track], resp)
    if d["pick"] = 0 then do
      if d["hang_on"] == "CLARIFY" & track = 4 then c.asked = c.asked + 1
      if show == "show" & track = 4 then say "--" r["id"] "|" d["why"] "|" d["target"] "|" d~at("quantities")
      iterate
    end
    ok = (d["pick"] = r["k" || track])
    t = d["tier"]
    if ok then c.track.t.right = c.track.t.right + 1; else c.track.t.wrong = c.track.t.wrong + 1
    if \ok & (show == "show" | show == "wrong") then say "WRONG" track d["tier"] r["id"] "| got" d["value"] "gold" r["gold"] "|" d["target"] "|" d["quantities"] "|" r["question"]~left(200)
  end
  if n // 200 = 0 then log~log(.Log~INFO, n "rows," format(time("E") / n * 1000, , 0) "ms a row")
end
s~close
do track over .array~of(4, 10)
  ar = c.track.A.right; aw = c.track.A.wrong; br = c.track.B.right; bw = c.track.B.wrong
  tr = "R"
  rr = c.track.tr.right; rw = c.track.tr.wrong
  tl = "L"
  lr = c.track.tl.right; lw = c.track.tl.wrong
  log~log(.Log~INFO, track || "-option:" n "rows | relations" rr "right" rw "wrong | balance" lr "right" lw "wrong | tier A" ar "right" aw "wrong | tier B" br "right" bw "wrong | answered" (ar + aw + br + bw + rr + rw + lr + lw) "right" (ar + br + rr + lr))
end
log~log(.Log~INFO, "held for a clarifying question:" c.asked "of" n)
logging~close
::requires "GsmTyped.cls"
::requires "SlamDecisionRun.cls"
::class GsmRun public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-22"
