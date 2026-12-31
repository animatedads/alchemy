/* inorder.rex TARGETFILE BOOK [LEAVE] - the tasks of a book, one after the other on ONE machine, as its reader has it.
   Ringside's check begins each task on a fresh machine; a proof that leans on that ("0 records", "number 1043") passes there and fails here.
   LEAVE: the title of the task by which a reader leaves the product; it is done, without its first step, where the next task cannot begin.
   Runbooks are left out.  The answer is 0 when every proof was seen.   Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026. */
numeric digits 20
parse arg tf bf leave; d = .RsTargets~read(tf); folder = SysTempFileName("/tmp/inorder.??????"); call SysMkDir folder; d["folder"] = folder; t = .RsTargets~make(d, folder); book = .RsBook~load(bf)
w = .RsWriter~new(t, book, "", d["secret"]); t~reset; good = 0; bad = 0; done = 0
do x over book~topics
  if x["steps"] == .nil | x["kind"] \== "task" then iterate
  why = ""; do n over x["needs"]; if why == "" then why = play(w, book~topic(n), book, leave); end
  if why == "" then why = play(w, x, book, leave)
  done += 1; if why == "" then do; good += 1; say "  ok    " x["title"]; end; else do; bad += 1; say "  WRONG " x["title"]": "why; end
end
address system "rm -rf '"folder"'"; say "in order, on one machine:" good "of" done "tasks"; exit bad > 0
play: procedure
  use arg w, x, book, leave; k = 0
  do s over x["steps"]
    k += 1; a = s~copy; r = w~call("try", a)
    if k = 1 & r~abbrev("REFUSED") & leave \== "" then do                      -- the product is still at work from the task before
      i = 0; do l over book~topic(leave)["steps"]; i += 1; if i > 1 then r = w~call("try", l~copy); end; r = w~call("try", s~copy)
    end
    if r~abbrev("REFUSED") then return "step" k":" r~makeArray("0a"x)[1]
    do q over s["see"]; if \.RsLook~at(w, q) then return "step" k": the screen does not say """q""""; end
  end
  return ""
::options digits 20
::requires "RsTargets.cls"
::requires "RsWriter.cls"
::class RsLook
::method at class; use strict arg w, q; r = w~call("look", .directory~new); return r~space~pos(q~space) > 0
