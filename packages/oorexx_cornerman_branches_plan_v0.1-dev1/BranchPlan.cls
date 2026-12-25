/* BranchPlan.cls -- from a plan chosen in the thought branches to Task SLAM's PLAN.PROPOSE, and from a failed step back
 * (BP01-BP10, REQ-00015453). Task SLAM (oorexx_cornerman_task_slam, ChatGPT) and the branches are used as they are.
 * This class seals, claims and approves nothing. It needs no store, no network and no clock.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 25 Dec 2026. */
::class BranchPlan public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-25"
::constant PLAN_TERMS "REVISION PARENT_HASH BUDGET"
::constant STEP_TERMS "BUDGET MAX_ATTEMPTS LEASE_SECONDS MAX_SECONDS EFFECT TEST_TEMPLATE"
::constant AUTHOR "Task SLAM"
::method init                          -- hasher: an object whose hash(text) is Task SLAM's own digest (.TskData)
  expose hasher
  use strict arg hasher
/* ---- there: DRAFT from branches.choose, TERMS from the host ----
 * terms: REVISION, PARENT_HASH ("" for the first plan), BUDGET, and STEPS: for each step id a directory of its STEP_TERMS.
 * Answers CODE OK with PLAN, or STALE, MISSING, INVALID with DETAIL. MISSING names everything that is missing (BP02). */
::method propose
  expose hasher
  use strict arg book, draft, terms
  if draft == .nil then return self~no("INVALID", "no plan is chosen")
  s = book~stale; if s \== "" then return self~no("STALE", s)          /* BP05 */
  missing = .array~new; own = terms["STEPS"]; if own == .nil then own = .directory~new
  p = .directory~new
  do k over self~PLAN_TERMS~makeArray(" "); if terms[k] == .nil then missing~append(k); else p[k] = terms[k]; end
  known = .set~new; do y over draft["STEPS"]; known~put(y["ID"]); end
  do id over own~allIndexes~sort; if \known~hasIndex(id) then return self~no("INVALID", "the plan has no step" id); end        /* BP03 */
  p["SCOPE"] = draft["SCOPE"]; p["CHOSEN"] = draft["PLAN"]; p["IDEA"] = book~idea; p["NOT_TAKEN"] = .array~new; p["STEPS"] = .array~new
  do y over draft["NOT_TAKEN"]; p["NOT_TAKEN"]~append(self~only(y, "ID TEXT STATE WHY")); end        /* BP04 */
  do y over draft["STEPS"]
    x = self~only(y, "ID TEXT"); x["DEPENDS"] = y["DEPENDS"]~copy; t = own[y["ID"]]; if t == .nil then t = .directory~new
    do k over self~STEP_TERMS~makeArray(" "); if t[k] == .nil then missing~append(y["ID"] || "." || k); else x[k] = t[k]; end
    do k over t~allIndexes~sort; if wordPos(k, self~STEP_TERMS) = 0 then return self~no("INVALID", y["ID"] "has a term that is not known:" k); end
    if x["TEST_TEMPLATE"] \== .nil then x["TEMPLATE_HASH"] = hasher~hash(x["TEST_TEMPLATE"])
    p["STEPS"]~append(x)
  end
  if missing~items > 0 then return self~no("MISSING", missing~makeString("L", " "))
  r = self~answer("OK", ""); r["PLAN"] = p
  return r
/* Before a person seals a revision: the steps that Task SLAM would never let run, because attempts and spending count over all
 * revisions and every step is to be done again. STATE is what TaskSlam~get gives. */
::method stuck
  use strict arg plan, state
  out = .array~new
  do x over plan["STEPS"]
    n = state["COUNTS"][x["ID"]]; if n == .nil then n = 0
    if n >= x["MAX_ATTEMPTS"] then out~append(x["ID"] "has used" n "of" x["MAX_ATTEMPTS"] "attempts")
    c = state["SPEND"][x["ID"]]; if c == .nil then c = 0
    if c > 0 & c >= x["BUDGET"] then out~append(x["ID"] "has spent" c "of" x["BUDGET"])
  end
  if state["CHARGED"] > 0 & state["CHARGED"] >= plan["BUDGET"] then out~append("the plan has spent" state["CHARGED"] "of" plan["BUDGET"])
  return out
/* ---- and back: what the failures of a task say about the branches ----
 * One answer for each step that failed and may not be tried again: ID, BASIS, and CODE and DETAIL as the book gave them (EXISTS: told before). */
::method learn
  use strict arg book, task, state
  out = .array~new
  if state["PLAN"] == .nil then return out
  do x over state["PLAN"]["STEPS"]
    id = x["ID"]; st = state["STEPS"][id]
    if st["STATUS"] \== "FAILED" then iterate
    n = state["COUNTS"][id]; if n < x["MAX_ATTEMPTS"] then iterate          /* BP06: it may be tried again */
    proof = self~proof(state["HISTORY"], id)
    w = "attempts"; if n = 1 then w = "attempt"
    if proof == .nil then do                                              /* BP07 */
      basis = "GUESSED"; source = ""; text = "not finished in task" task "after" n w", and no test failed"
    end
    else do; basis = "TESTED"; source = "task" task", attempt" proof[1] || ", evidence" proof[2]; text = "failed its test in task" task "after" n w; end
    r = book~do(self~AUTHOR, "BLOCK", .array~of(id, text, basis, source))    /* BP08: the book itself knows the same blocker */
    a = self~answer(r["CODE"], r["SAYS"]); a["ID"] = id; a["BASIS"] = basis
    out~append(a)
  end
  return out
::method proof private                 -- attempt and evidence of the last test that failed and was not followed by a pass, or .nil
  use strict arg history, id
  found = .nil
  do e over history
    q = e["REQUEST"]
    if q["STEP"] \== id then iterate
    if e["RESULT"]["STATUS"] == "PASSED" then found = .nil           -- it worked since: the older failure says nothing any more
    if q["OP"] \== "STEP.VERIFY" then iterate
    if wordPos(e["RESULT"]["STATUS"], "FAILED UNCERTAIN") > 0 then found = .array~of(q["ATTEMPT"], q["EVIDENCE_REF"])   -- outside effects: the engine calls a failed test UNCERTAIN
  end
  return found
::method only private
  use strict arg from, keys
  d = .directory~new; do k over keys~makeArray(" "); v = from[k]; if v == .nil then v = ""; d[k] = v~string; end
  return d
::method answer private
  use strict arg code, detail
  d = .directory~new; d["CODE"] = code; d["DETAIL"] = detail
  return d
::method no private
  use strict arg code, detail
  return self~answer(code, detail)
