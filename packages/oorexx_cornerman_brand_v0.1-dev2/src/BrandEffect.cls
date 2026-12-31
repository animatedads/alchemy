/* BrandEffect.cls - what the tellings of a story say, judged by Brand Interaction Effect v0.6 (ChatGPT), which is used as it is.
 * Architecture: Tom Dyer.  Bridge: Claude (Fable 5.2), 29 December 2026.  The judgement, its thresholds and its words are ChatGPT's. */
::requires "BrandEffectEvidence.cls"
::requires "BrandBook.cls"
::class BrandEffect public
::method of class                          /* one story against the others of its occasion */
  use strict arg story, told, others, from, to
  mine = self~pair(told, story["id"]); rest = .array~of(0, 0); do s over others; p = self~pair(told, s["id"]); rest[1] += p[1]; rest[2] += p[2]; end
  o = .directory~new; o["story"] = story["id"]; o["occasion"] = story["occasion"]; o["told"] = mine[1] + mine[2]; o["yes"] = mine[1]; o["others"] = self~side(rest); o["from"] = from; o["to"] = to
  o["rate"] = self~pct(mine); o["early"] = .true; o["judgement"] = "NO_TELLINGS"; o["causes"] = "This never says that a story caused anything. It counts what happened after it was told."
  if mine[1] + mine[2] = 0 then do; o["read"] = "Nobody has told this story yet, or nobody has said what came of it."; return o; end
  if rest[1] + rest[2] = 0 then do; o["judgement"] = "NOTHING_TO_COMPARE"; o["read"] = "Only this story was told on this occasion, so there is nothing to compare it with. Its own rate is all that can be said."; return o; end
  days = 1; if from \== "", to \== "" then days = date("B", to~changeStr("-", ""), "S") - date("B", from~changeStr("-", ""), "S") + 1
  f = .BrandEvidenceFrame~new("told-"story["id"], "CURRENT", "STORY_TELLING", from"T00:00:00Z", to"T23:59:59Z", days, mine[1] + mine[2] + rest[1] + rest[2], "WORKED", mine[1] + rest[1], "STORY", story["id"]~upper, mine[1] + mine[2], mine[1], "TOLD-COUNTS", "BRAND-BOOK-1", 0)
  x = f~seal; if \x~ok then do; o["judgement"] = "NOT_JUDGED"; o["read"] = "The evidence engine did not take these counts:" x~code~string~left(60)~strip"."; return o; end
  r = .BrandEvidenceEngine~new~evaluate(f); if \r~ok then do; o["judgement"] = "NOT_JUDGED"; o["read"] = "The evidence engine gave no judgement:" r~code~string~left(60)~strip"."; return o; end
  a = r~value; o["judgement"] = a~status; o["causal"] = a~causalStatus; o["coverage"] = format(a~thresholdCoveragePct, , 0); o["early"] = \a~statisticalSufficient; o["days"] = days
  s = a~statisticalEvidence; if s \== .nil then do; o["difference"] = format(s~riskDifferencePct, , 1) "points (95%:" format(s~riskDifferenceLowPct, , 1) "to" format(s~riskDifferenceHighPct, , 1)")"; o["direction"] = s~direction; end
  if o["early"] then o["read"] = "Too early: the counts reach" format(a~thresholdCoveragePct, , 0)"% of what the evidence rules ask for. Go on telling it."; else o["read"] = "Enough was counted for a judgement:" a~status". It is an association only."
  return o
::method pair class private; use strict arg told, id; t = told[id]; if t == .nil then return .array~of(0, 0); return .array~of(t["yes"] + 0, t["no"] + 0)
::method side class private; use strict arg p; d = .directory~new; d["told"] = p[1] + p[2]; d["yes"] = p[1]; d["rate"] = self~pct(p); return d
::method pct class private; use strict arg p; if p[1] + p[2] = 0 then return ""; return format(100 * p[1] / (p[1] + p[2]), , 1)"%"
