/* CmBrowserSurface.cls - the browser as a Cornerman plugin.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026, lane
   cornerman-browser. Core: oorexx_cornerman v0.1-dev30, by the Cornerman
   chat.

   Nothing is browsed here. All of Cornerman's work runs on one activity and
   a page can take many seconds, so a tool writes an order into this plugin's
   own store and answers at once; the browser host, another process, carries
   it out and writes the answer back. browser.result fetches it. An order
   belongs to the account that gave it, and only that account can fetch its
   answer.                                                                */
::requires "CornermanPlugins.cls"

::class CmBrowserSurface public subclass CmPluginSurface
::method module_version class
  return "0.1-dev4"
::method module_lastChanged class
  return "2026-12-23"

::method toolFetch protected
  return self~order("fetch", arg(1, "A"))
::method toolRead protected
  return self~order("read", arg(1, "A"))
::method toolShow protected
  return self~order("show", arg(1, "A"))
::method toolClick protected
  return self~order("click", arg(1, "A"))
::method toolType protected
  return self~order("type", arg(1, "A"))
::method toolChoose protected
  return self~order("choose", arg(1, "A"))
::method toolSubmit protected
  return self~order("submit", arg(1, "A"))
::method toolBack protected
  return self~order("back", arg(1, "A"))
::method toolSearches protected
  return self~order("searches", arg(1, "A"))
::method toolClose protected
  return self~order("close", arg(1, "A"))

::method order private
  use strict arg verb, values
  c = self~context(values)
  a = self~toolArgs("browser." || verb, values)
  store = c~store("orders")
  if store == .nil then return self~failed("PLUGIN_UNAVAILABLE", "no store for this account")
  waiting = store~entries~items
  if waiting >= 20 then return self~failed("RATE_LIMITED", "too many orders wait; is the browser host running?")
  account = .SHA256~new(c~account~string)~digest~lower~left(32)
  /* an order that is asked for again under the same request is the same order */
  seed = c~requestId~string
  if seed == "" then seed = c~now random(0, 999999999) time("L")
  id = .SHA256~new(account verb seed)~digest~lower~left(24)
  args = .directory~new
  do k over a~allIndexes
    args[k] = .JsonString~new(a[k]~string)
  end
  o = .directory~new
  o["id"] = .JsonString~new(id)
  o["account"] = .JsonString~new(account)
  o["verb"] = .JsonString~new(verb)
  o["args"] = args
  if \store~put("o:" || id, .CmJson~canon(o)) then return self~failed("INTERNAL", "the order could not be kept")
  dummy = c~meter("browser.orders", 1)
  dummy = c~log("browser." || verb "ordered")
  r = .directory~new
  r["order"] = .JsonString~new(id)
  r["state"] = .JsonString~new("WORKING")
  r["next"] = .JsonString~new("Ask browser.result for this order. A page takes from one to thirty seconds.")
  return self~ok(r, "OK")

::method toolResult protected
  values = arg(1, "A")
  c = self~context(values)
  a = self~toolArgs("browser.result", values)
  id = ""
  if a~hasIndex("order") then id = a["order"]~string
  if id~length \= 24 | id~verify("0123456789abcdef") > 0 then return self~failed("INVALID_ARGUMENT", "that is not an order")
  account = .SHA256~new(c~account~string)~digest~lower~left(32)
  text = c~store("answers")~get("a:" || id)
  if text == .nil then do
    r = .directory~new
    r["order"] = .JsonString~new(id)
    r["state"] = .JsonString~new("WORKING")
    return self~ok(r, "OK")
  end
  d = .CmPluginAnswer~decode(text)
  /* the same words as for an order that is not there */
  if d["account"]~string \== account then return self~failed("NOT_FOUND", "no such order")
  answer = d["answer"]
  code = answer["code"]~string
  dummy = c~log("browser.result" code)
  if code == "NEEDS_APPROVAL" then dummy = c~record("browser.approval_wanted", answer["approval"]["id"]~string)
  r = .directory~new
  r["order"] = .JsonString~new(id)
  r["state"] = .JsonString~new("DONE")
  r["result"] = answer
  return self~ok(r, "OK")
