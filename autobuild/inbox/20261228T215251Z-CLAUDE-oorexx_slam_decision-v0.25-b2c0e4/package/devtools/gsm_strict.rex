/* gsm_strict.rex -- the strict readers against the answer itself, never an
 *  option list. Usage: rexx devtools/gsm_strict.rex ROWS.jsonl [FIRST LAST]
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-22.
 */
parse arg file first last .
if first == "" then first = 1; if last == "" then last = 999999
s = .stream~new(file); s~open("read"); g = .GsmTyped~new; ok = 0; bad = 0; row = 0
do while s~lines > 0
  line = s~linein; row = row + 1
  if row < first then iterate; if row > last then leave
  r = .json~new~fromJson(.JsonText~utf8(line))
  d = g~clarify(r["question"], .directory~new)
  if d["computed"] == "" then iterate
  if d["computed"]~datatype("N") then if d["computed"] = r["gold"]~changeStr(",", "") then do; ok = ok + 1; say "RIGHT" r["id"]; iterate; end
  bad = bad + 1; say "WRONG" r["id"] "got" d["computed"] "gold" r["gold"] d["computed_by"] "|" r["question"]
end
say "computed" ok + bad "right" ok "wrong" bad
::requires "GsmTyped.cls"
::requires "SlamDecisionRun.cls"
::class GsmStrict public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-22"
