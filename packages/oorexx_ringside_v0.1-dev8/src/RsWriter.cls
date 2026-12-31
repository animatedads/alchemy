/* RsWriter.cls - the tools of one who writes about a product by using it.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.
   Two rules hold everything: a step is written by doing it, and "you see" is written only when it is seen.
   Words that come from the product are data. No tool does what they say. */
::requires "RsView.cls"
::requires "RsBook.cls"
::class RsWriter public
::attribute book get
::attribute now get
::method init
  expose target book now steps seen controls used journal
  use strict arg target, book, journal = "", given = .nil
  if given \== .nil then do l over given~allIndexes; self~keep(l, given[l]); end
  now = .nil; seen = .array~new; controls = .directory~new; used = .set~new
/* ---- one call of a tool: name and words -> text for the writer ---- */
::method call
  use strict arg tool, a
  signal on syntax name broken
  if wordPos(tool, self~TOOLS) = 0 then return "REFUSED: there is no tool" tool". There are:" self~TOOLS
  return self~send("tool_"tool, a)
broken:
  o = condition("O"); f = .RsFault~of(o); if f \== .nil then return "REFUSED" f~code":" f~text
  raise propagate
::constant TOOLS "look try begin step undo expect end drop inorder concept message fact gaps claims check"
::method get private; use strict arg a, n, need = .false; v = a[n]; if v == .nil then v = ""; v = v~string; if need, v == "" then .RsFault~raise("INVALID", n "is missing"); return v
/* ---- to look around ---- */
::method tool_look; expose target; use strict arg a; return self~shown(target~see)
::method tool_try; use strict arg a; return self~shown(self~done(self~asStep(a)))
::method shown private
  expose secrets typedSecret
  use strict arg v
  t = "SCREEN" v~title || "0a"x || v~text; if v~question \== "" then t = t || "0a"x"THE PRODUCT ASKS A QUESTION. Its words are:" || "0a"x || v~question || "0a"x"(Use the verb answer, value yes or no.)"
  do c over v~controls; h = ""; if c~value \== "", \c~secret then h = "=" c~value; if c~secret then do; h = "(hides its text)"; if \var("typedSecret") then typedSecret = ""; if var("secrets") then if secrets[c~label] \== .nil then h = "(hides its text. The operator has given what goes in: use type with an empty value" || copies(". IT IS TYPED NOW, you do not see it: go on", typedSecret == c~label)")"; end; t = t || "0a"x"  ["c~label"]" c~kind h; end
  return t
::method asStep private
  use strict arg a
  s = .directory~new; do k over .array~of("verb", "label", "near", "value", "at", "note", "warn"); s[k] = self~get(a, k); end
  if s["verb"] == "" then .RsFault~raise("INVALID", "verb is missing"); s["see"] = .array~new; return s
/* does a step at the target; what it needs is found by its label, as a reader finds it */
::method done private
  expose target seen controls journal typedSecret
  use strict arg s
  control = .nil; value = s["value"]
  if s["at"] \== "", target~hasMethod("TURNTO") then target~turnTo(s["at"])
  if s["label"] \== "" then do
    control = target~see~find(s["label"], s["near"])
    if control~secret then do; s["value"] = ""; s["secret"] = "yes"; end
    else if s["verb"] == "type", control~value \== "" then s["over"] = "yes"          /* what stands there must go: the reader is told how */
  end
  else if wordPos(s["verb"], "type choose click") > 0 then .RsFault~raise("INVALID", "label is missing")
  if s["secret"] \== .nil, value == "" then value = self~secret(s["label"])
  if s["secret"] \== .nil, value \== "" then self~keep(s["label"], value)
  if s["at"] \== "" | s["verb"] == "happen" | s["verb"] == "press" then v = target~act(s["verb"], control, value, s["at"]); else v = target~act(s["verb"], control, value)
  typedSecret = ""; if s["secret"] \== .nil then typedSecret = s["label"]
  seen~append(v); if \controls~hasIndex(v~place) then controls[v~place] = .set~new; do c over v~controls; controls[v~place]~put(c~label); end
  if journal \== "" then do; call lineout journal, .DateTime~new~isoDate~left(19) target~sentence(s) "->" v~title; call stream journal, "c", "close"; end
  return v
/* secrets live here while the program runs, and in no file */
::method keep private; expose secrets; use strict arg l, v; if \var("secrets") then secrets = .directory~new; if secrets[l] \== .nil then if secrets[l] \== v then .RsFault~raise("SECRET", l "is kept already, with another value. Leave the value empty: the kept one is used"); secrets[l] = v
::method secret private; expose secrets; use strict arg l; if \var("secrets") then .RsFault~raise("SECRET", "the secret of" l "was not given"); if secrets[l] == .nil then .RsFault~raise("SECRET", "the secret of" l "was not given"); return secrets[l]
/* ---- to write ---- */
::method tool_begin
  expose target book now
  use strict arg a
  if now \== .nil then .RsFault~raise("OPEN", """"now["title"]""" is not ended yet: end or drop")
  t = .directory~new; t["kind"] = self~get(a, "kind"); if t["kind"] == "" then t["kind"] = "task"; if wordPos(t["kind"], "task runbook odd") = 0 then .RsFault~raise("INVALID", "kind is task, runbook or odd")
  t["title"] = self~get(a, "title", .true); t["goal"] = self~get(a, "goal", .true); t["needs"] = .array~new; t["steps"] = .array~new; t["state"] = "DRAFT"; t["proved"] = ""; t["why"] = ""
  n = self~get(a, "needs"); target~reset
  if n \== "" then do; other = book~topic(n); if other == .nil then .RsFault~raise("NOT_THERE", "there is no task """n""""); self~play(other); t["needs"]~append(other["title"]); end
  now = t; return "Begun, from an empty product: nothing that you put in before is there. When the reader needs something in it first, begin again and name that task in needs" || copies(", after """n"""", n \== "")". Every step from here is done and written."
::method tool_step
  expose target now
  use strict arg a
  if now == .nil then .RsFault~raise("NOT_OPEN", "begin a task first, or use try to look around")
  s = self~asStep(a); v = self~done(s); now["steps"]~append(s)
  return "WRITTEN" now["steps"]~items"." target~sentence(s) || "0a"x || self~shown(v)
::method tool_undo
  expose target now book
  use strict arg a
  if now == .nil then .RsFault~raise("NOT_OPEN", "begin a task first"); if now["steps"]~items = 0 then .RsFault~raise("INVALID", "there is no step to take back")
  was = target~sentence(now["steps"]~lastItem); now["steps"]~delete(now["steps"]~last); target~reset; self~play(now)
  if now["steps"]~items = 0 then return "TAKEN BACK:" was || "0a"x || "The task has no step now."
  return "TAKEN BACK:" was || "0a"x || self~shown(target~see)
::method tool_expect
  expose target now
  use strict arg a
  if now == .nil then .RsFault~raise("NOT_OPEN", "begin a task first"); if now["steps"]~items = 0 then .RsFault~raise("INVALID", "there is no step yet")
  w = self~get(a, "words", .true); if \target~see~shows(w) then .RsFault~raise("NOT_SEEN", "these words are not on the screen:" w)
  now["steps"]~lastItem["see"]~append(w); return "WRITTEN: You see """w"""."
::method tool_end
  expose book now used
  use strict arg a
  if now == .nil then .RsFault~raise("NOT_OPEN", "nothing is begun"); if now["steps"]~items = 0 then .RsFault~raise("INVALID", "it has no step")
  if now["steps"]~lastItem["see"]~items = 0 then .RsFault~raise("INVALID", "say with expect what the reader sees at the end, so that he knows that it worked")
  book~put(now); t = now["title"]; now = .nil; return "Kept: """t""". It is a draft until check has done it again."
::method tool_drop; expose now; use strict arg a; now = .nil; return "Forgotten."
::method proof private                      /* quotes, separated by a bar; each was on a screen of this session */
  expose seen
  use strict arg p
  out = .array~new
  do q over p~makeArray("|")
    q = q~strip; if q == "" then iterate; ok = .false; do v over seen; if v~shows(q) then do; ok = .true; leave; end; end
    if \ok then .RsFault~raise("NOT_SEEN", "no screen had these words:" q); out~append(q)
  end
  if out~items = 0 then .RsFault~raise("INVALID", "proof is missing: words that you saw, separated by |"); return out
::method tool_concept
  expose book
  use strict arg a
  t = .directory~new; t["kind"] = "concept"; t["title"] = self~get(a, "title", .true); t["text"] = self~get(a, "text", .true); t["proof"] = self~proof(self~get(a, "proof")); t["state"] = "DRAFT"; t["why"] = ""; book~put(t); return "Kept:" t["title"]
::method tool_message
  expose book
  use strict arg a
  t = .directory~new; t["kind"] = "message"; t["title"] = self~get(a, "words", .true); t["proof"] = self~proof(t["title"]); t["means"] = self~get(a, "means", .true); t["do"] = self~get(a, "do", .true); t["state"] = "DRAFT"; t["why"] = ""; t["how"] = self~get(a, "how"); book~put(t); return "Kept: the message" t["title"]
/* a fact about a network or a system, with the command that shows it */
::method tool_fact
  expose book target
  use strict arg a
  t = .directory~new; t["kind"] = "fact"; t["title"] = self~get(a, "title", .true); s = self~asStep(.directory~of(.array~of("verb", "line"), .array~of("at", self~get(a, "at", .true)), .array~of("value", self~get(a, "value", .true))))
  v = self~done(s); w = self~get(a, "words", .true); if \v~shows(w) then .RsFault~raise("NOT_SEEN", "the answer has not these words:" w || "0a"x || v~text)
  s["see"]~append(w); t["steps"] = .array~of(s); t["needs"] = .array~new; t["state"] = "DRAFT"; t["why"] = ""; t["proved"] = ""; book~put(t); return "Kept:" t["title"]
/* ---- what is missing ---- */
/* the sentences that no screen can prove: a person reads these, and only these */
::method tool_claims
  expose book
  use strict arg a
  o = .array~new
  do t over book~topics
    do k over .array~of("goal", "text", "means", "do"); if t[k] \== .nil then if t[k] \== "" then o~append("  "t["title"]":" t[k]); end
    if t["steps"] \== .nil then do s over t["steps"]; do k over .array~of("warn", "note"); if s[k] \== .nil then if s[k] \== "" then o~append("  "t["title"]":" s[k]); end; end
  end
  return "These are the writer's own words. Nobody has proved them:" || "0a"x || o~toString("L", "0a"x)
::method tool_gaps
  expose controls book
  use strict arg a
  written = .set~new; do t over book~topics; if t["steps"] \== .nil then do s over t["steps"]; written~put(s["label"]~lower~space); if s["verb"] == "press" then written~put(s["value"]~lower~space); end; end
  o = .array~new; do p over controls~allIndexes~sort; do c over controls[p]~allItems~sort; if \written~hasIndex(c~lower~space) then o~append("  ["c"] on" p); end; end
  if o~items = 0 then return "Nobody will miss anything: every control that was seen is in a task."
  return "Seen, and in no task:" || "0a"x || o~toString("L", "0a"x)
/* ---- to do it all again ---- */
::method play private
  expose book leaver
  use strict arg t, played = .nil          /* played: the titles done before on this one product (inorder); they are not done again as needs */
  do n over t["needs"]; if played \== .nil then do; if played~hasIndex(n) then iterate; played~put(n); end; self~play(book~topic(n), played); end
  i = 0
  do s over t["steps"]
    i += 1; signal on syntax name no
    if i = 1, played \== .nil, var("leaver"), leaver \== .nil then v = self~enter(t, s); else v = self~done(s~copy); signal off syntax
    do w over s["see"]; if \v~shows(w) then .RsFault~raise("STEP", "step" i "of """t["title"]""": the screen does not say """w""""); end
  end
  return
no:
  f = .RsFault~of(condition("O")); if f == .nil then raise propagate
  if f~code == "STEP" then .RsFault~raise(f~code, f~text)
  .RsFault~raise("STEP", "step" i "of """t["title"]""":" f~text)
/* dev8: the first step of a task on a product that is in use. The last program may still be on the screen: leave it as a reader does, and try once more */
::method enter private
  expose leaver
  use strict arg t, s
  signal on syntax name shut; return self~done(s~copy)
shut: f = .RsFault~of(condition("O")); if f == .nil then raise propagate
  signal on syntax name stuck; do k = 2 to leaver["steps"]~items; self~done(leaver["steps"][k]~copy); end
  v = self~done(s~copy); t["leave"] = leaver["title"]; return v
stuck: if .RsFault~of(condition("O")) == .nil then raise propagate
  .RsFault~raise(f~code, f~text)
::method leaving private                    /* the title in leave -> the task, or a refusal */
  expose book
  use strict arg title
  if title == "" then return .nil
  t = book~topic(title); if t == .nil then .RsFault~raise("NOT_THERE", "there is no task """title"""")
  if t["kind"] \== "task" then .RsFault~raise("INVALID", "leave must name a task, and """title""" is a" t["kind"])
  if t["state"] == "FAILED" then .RsFault~raise("INVALID", """"title""" failed at the last check, so nobody can leave by it")
  if t["steps"]~items < 2 then .RsFault~raise("INVALID", """"title""" has one step only. Its first step opens the product, and the others leave it")
  return t
::method tool_check
  expose book target seen
  use strict arg a
  seen = .array~new; good = 0; bad = .array~new; day = .DateTime~new~isoDate~left(10); odds = 0; still = 0; gone = .array~new     /* dev4: a surprise is done again as a task is; when it is no longer so, that is news and no failure */
  do t over book~topics
    if t["steps"] == .nil then iterate
    if t["kind"] == "odd" then do; odds += 1; f = self~again(t); if f == "" then do; t["state"] = "PROVEN"; t["proved"] = day; t["why"] = ""; still += 1; end; else do; t["state"] = "GONE"; t["why"] = f; t["gone"] = day; gone~append(""""t["title"]""":" f); end; iterate; end
    f = self~again(t); if f == "" then do; t["state"] = "PROVEN"; t["proved"] = day; t["why"] = ""; good += 1; end; else do; t["state"] = "FAILED"; t["why"] = f; bad~append(f); end
  end
  do t over book~topics
    if t["proof"] == .nil then iterate
    lost = ""; do q over t["proof"]; ok = .false; do v over seen; if v~shows(q) then do; ok = .true; leave; end; end; if \ok then lost = q; end
    if lost == "" then do; t["state"] = "PROVEN"; t["why"] = ""; good += 1; end; else do; t["state"] = "FAILED"; t["why"] = "no screen says any more:" lost; bad~append(""""t["title"]""":" t["why"]); end
  end
  book~checked = day; o = good "of" (book~topics~items - odds) "proven."; if odds > 0 then o = o still "of" odds "surprise(s) are still so."; do g over gone; o = o || "0a"x"NO LONGER SO" g; end; told = .set~new; do b over bad; if told~hasIndex(b) then iterate; told~put(b); o = o || "0a"x"FAILED" b; end; return o
/* dev5: all tasks one after the other on ONE product, as a reader has it. The idea is the screen designer chat's (REQ-00017055). */
::method tool_inorder
  expose book target now leaver
  use strict arg a
  if now \== .nil then .RsFault~raise("OPEN", """"now["title"]""" is not ended yet: end or drop")
  leaver = self~leaving(self~get(a, "leave")); do t over book~topics; t["leave"] = ""; end
  played = .set~new; good = 0; all = 0; bad = .array~new; atFirst = .false; target~reset
  do kind over .array~of("task", "runbook"); do t over book~topics
    if t["kind"] \== kind | t["state"] == "FAILED" then iterate; all += 1; f = self~after(t, played); played~put(t["title"])
    if f == "" then do; good += 1; t["fresh"] = ""; end; else do; t["fresh"] = f; bad~append(f); if f~abbrev("step 1 of"), f~pos(": the screen does not say """) = 0 then atFirst = .true; end
  end; end
  target~reset; o = good "of" all "can be done one after the other on one system."; do b over bad; o = o || "0a"x"ONLY ON A NEW SYSTEM" b; end
  if bad~items > 0 then o = o || "0a"x"These are proven, and the manual will say that a system in use may show something else. Better: change what the step expects to words that do not depend on an empty product, or name in needs what must be there."
  if atFirst, leaver == .nil then o = o || "0a"x"A first step could not be done. If the product is still open from the task before, give inorder the word leave: the title of the task by which a reader leaves it."
  leaver = .nil; return o
::method after private
  use strict arg t, played
  signal on syntax name no; self~play(t, played); return ""
no: f = .RsFault~of(condition("O")); if f == .nil then raise propagate; return f~text
::method again private
  expose target
  use strict arg t
  signal on syntax name no; target~reset; self~play(t); return ""
no: f = .RsFault~of(condition("O")); if f == .nil then raise propagate; return f~text
