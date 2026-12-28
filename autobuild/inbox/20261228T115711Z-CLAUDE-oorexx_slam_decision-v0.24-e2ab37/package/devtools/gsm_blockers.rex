/* gsm_blockers.rex -- why the strict readers stood aside: the first statement
 *  each could not read, counted over development rows.
 *  Architecture: Tom Dyer. The measure was asked for by ChatGPT ("record the
 *  first incorrect binding for each failure"), passed on by Tom Dyer on 22
 *  December 2026. Code: Claude (Fable 5.2), 2026-12-22.
 *  Usage: rexx devtools/gsm_blockers.rex ROWS.jsonl FIRST LAST [relations|balance] [SAMPLES]
 */
parse arg file first last which samples .
if which = "" then which = "relations"
if samples = "" then samples = 40
logging = .SlamDecisionLogging~new("", .true)
log = logging~loggerFor(.GsmRun~new, "RUN")
s = .stream~new(file); s~open("read")
rd = .GsmReader~new
count = .directory~new; shown = 0; row = 0; n = 0; cue = 0; ans = 0; right = 0
do while s~lines > 0
  line = s~linein
  row = row + 1
  if row < first then iterate
  if row > last then leave
  r = .json~new~fromJson(.JsonText~utf8(line))
  q = r["question"]
  n = n + 1
  lq = " " || q~lower || " "
  if which == "relations" then has = (lq~pos(" more ") > 0 & lq~pos(" than ") > 0) | lq~pos(" fewer ") > 0 | lq~pos(" less than ") > 0 | lq~pos(" as many ") > 0 | lq~pos(" as much ") > 0 | lq~pos(" older than ") > 0 | lq~pos(" taller than ") > 0
  else has = lq~pos(" left") > 0 | lq~pos(" remain") > 0
  if \has then iterate
  cue = cue + 1
  if which == "relations" then x = .GsmRelate~new; else x = .GsmLedger~new
  res = x~solve(rd~sentences(q))
  if res \== .nil then do
    ans = ans + 1
    /* scored against the answer itself, not against options: an option
       list hides most wrong values */
    if res["value"] = r["gold"] then right = right + 1
    else do
      if which == "relations" then say "WRONG" r["id"] "got" res["value"] "gold" r["gold"] "|" res["graph"] "|" q~left(330)
      else say "WRONG" r["id"] "got" res["value"] "gold" r["gold"] "|" res["steps"] "|" q~left(330)
    end
    iterate
  end
  why = x~why
  parse var why head ":" tail
  if \count~hasIndex(head) then count[head] = 0
  count[head] = count[head] + 1
  if head == "statement not read" & shown < samples then do
    shown = shown + 1
    say "   " tail~strip~left(150)
  end
end
s~close
log~log(.Log~INFO, which || ":" n "rows," cue "with a cue word," ans "answered," right "right against the answer itself")
do h over count~allIndexes~sort
  log~log(.Log~INFO, "  " count[h] "x" h)
end
logging~close
::requires "GsmRelate.cls"
::requires "GsmLedger.cls"
::requires "SlamDecisionRun.cls"
::class GsmRun public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-22"
