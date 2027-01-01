/* OrderLoop.cls - takes one account's orders from its spool folder, one at a time.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026, lane
   cornerman-browser. It was the body of worker.rex until 24 Dec 2026, and now
   serves both kinds of worker: a process of its own (worker.rex) and an account
   whose browser is in a µMI (UmiWorker below, in the host's process). session
   answers perform, approve, refuse and pending.                            */
::class OrderLoop public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::constant IDLESECONDS 900
::constant VERBS "fetch show read click type choose submit back searches close"     /* as BrowserSession, which an MI does not load */
::method init
  expose spool session
  use strict arg spool, session
/* until the file stop, 15 minutes with nothing to do, or goOn answers 0 */
::method run
  expose spool session
  use strict arg owner
  .BrowserFiles~write(spool || "/ready", "yes")
  idle = 0
  do while idle < self~IDLESECONDS * 10
    if .File~new(spool || "/stop")~exists then leave
    if \owner~goOn then leave
    names = .BrowserFiles~list(spool || "/in", ".json")
    decided = .BrowserFiles~list(spool || "/decided", "")
    if names~items = 0 & decided~items = 0 then do
      call SysSleep 0.1
      idle = idle + 1
      iterate
    end
    idle = 0
    do id over decided
      if id~right(4) == ".tmp" then iterate
      word = .BrowserFiles~read(spool || "/decided/" || id)
      if word~identityHash == .nil~identityHash then iterate
      parse var word word order .            /* order: who asks wants to know what became of it */
      .BrowserFiles~remove(spool || "/decided/" || id)
      if order == "" then .BrowserFiles~write(spool || "/busy", "approval-" || id)
      else .BrowserFiles~write(spool || "/busy", order || ".json")
      if word == "yes" then outcome = self~sent(session~approve(id))
      else if session~refuse(id) then outcome = self~outcome("DECLINED", "Nothing was sent.")
      else outcome = self~outcome("GONE", "It does not wait any more. Nothing was sent.")
      if \owner~goOn then leave
      self~showPending
      if order \== "" then .BrowserFiles~write(spool || "/out/" || order || ".json", .JsonText~write(outcome))
      .BrowserFiles~remove(spool || "/busy")
    end
    do name over names
      file = spool || "/in/" || name
      text = .BrowserFiles~read(file)
      .BrowserFiles~write(spool || "/busy", name)
      .BrowserFiles~remove(file)            /* taken: an order runs at most once */
      answer = self~order(text)
      if \owner~goOn then leave             /* ended while it worked: the host has answered */
      self~showPending
      .BrowserFiles~write(spool || "/out/" || name, .JsonText~write(answer))
      .BrowserFiles~remove(spool || "/busy")
    end
  end
  .BrowserFiles~remove(spool || "/ready")
/* what a yes led to, for the person: no words of the site in it */
::method sent private
  use strict arg answer
  if answer["ok"]~value then return self~outcome("SENT", "It was sent. The site's answer is in the browser.")
  code = answer["code"]
  if code == "NEEDS_APPROVAL" then return self~outcome("SENT", "It was sent. The page now wants to send something more, which waits here again.")
  if wordpos(code, "NOT_FOUND STALE") > 0 then return self~outcome("GONE", "It does not wait any more, or its page has changed. Nothing was sent.")
  return self~outcome("FAILED", "It was tried and did not end well (" || code || "). The site may have received it.")
::method outcome private
  use strict arg state, detail
  d = .directory~new
  d["ok"] = .JsonFlag~of(state == "SENT")
  d["state"] = state
  d["detail"] = detail
  return d
::method showPending private
  expose spool session
  waiting = .set~new
  do p over session~pending
    waiting~put(p["id"])
    .BrowserFiles~write(spool || "/pending/" || p["id"] || ".json", .JsonText~write(p))
  end
  do old over .BrowserFiles~list(spool || "/pending", ".json")
    if \waiting~hasIndex(old~left(old~length - 5)) then .BrowserFiles~remove(spool || "/pending/" || old)
  end
::method order private
  expose session
  use strict arg text
  signal on syntax name bad
  order = .JsonText~read(text)
  return session~perform(order["verb"], order["args"])
  bad:
  d = .directory~new
  d["ok"] = .JsonFlag~false
  d["code"] = "INVALID_ARGUMENT"
  d["detail"] = "the order cannot be read"
  return d
::requires "BrowserFiles.cls"
::requires "JsonText.cls"
