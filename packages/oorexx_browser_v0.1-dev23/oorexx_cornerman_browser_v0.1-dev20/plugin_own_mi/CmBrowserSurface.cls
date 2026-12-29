/* CmBrowserSurface.cls - the browser as a Cornerman plugin in an MI of its own.
   Architecture and decision: Tom Dyer (24 Dec 2026, 15:50: "browser gets its own
   mi, and the actual browsing rendering will probably have to have it's own umi").
   Code: Claude (Opus 5.6), 24 Dec 2026, lane cornerman-browser. Core and plugin host:
   oorexx_cornerman v0.1-dev38, by the Cornerman chat.

   It runs in that MI, in Cornerman's plugin host. A call may wait here, so a tool
   answers with the page and there is no ticket. The browsing itself is done by
   bin/host.rex, another process of the same MI: the process that has the key of the
   link to the core never touches the web, and the one that does has no key. Between
   them are the plugin's own stores, orders and answers.                      */
::requires "CornermanPlugins.cls"

::class CmBrowserSurface public subclass CmPluginSurface
::method module_version class
  return "0.1-dev20"
::method module_lastChanged class
  return "2026-12-27"
::constant WAITSECONDS 55             /* a plugin's link waits 60 when the operator says nothing; LIMIT id=browser wait=N changes it */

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

/* ---- for the page where a person says yes or no (core dev40). No tool and no
   door has these two; the manifest names them under approvals. ---- */
::method listWaiting protected
  /* only reads, and beside a tool call: the browser host puts what waits into the store */
  values = arg(1, "A")
  c = self~context(values)
  out = .directory~new
  out["waiting"] = .array~new
  answers = c~store("answers")
  if answers == .nil then return self~ok(out, "OK")
  account = self~accountOf(c)
  text = answers~get("w:" || account)
  if text == .nil then return self~ok(out, "OK")
  d = .CmPluginAnswer~decode(text)
  if d["account"]~string \== account then return self~failed("INTERNAL", "a list for somebody else")
  out["waiting"] = d["waiting"]
  return self~ok(out, "OK")
::method takeAnswer protected
  /* The order's id is made from what waits, not from the call: whoever presses
     again, also after no answer came in time, gets the outcome of the first. */
  values = arg(1, "A")
  c = self~context(values)
  a = self~toolArgs("browser.approval_answer", values)
  orders = c~store("orders")
  answers = c~store("answers")
  if orders == .nil | answers == .nil then return self~failed("PLUGIN_UNAVAILABLE", "no store for this account")
  account = self~accountOf(c)
  id = .SHA256~new(account "answer" a["id"]~string)~digest~lower~left(24)
  if answers~get("d:" || id) == .nil then do
    o = .directory~new
    o["id"] = .JsonString~new(id)
    o["account"] = .JsonString~new(account)
    o["verb"] = .JsonString~new("answer")
    o["args"] = .directory~new
    o["args"]["id"] = .JsonString~new(a["id"]~string)
    o["args"]["answer"] = .JsonString~new(a["answer"]~string)
    if \answers~put("d:" || id, a["answer"]~string) then return self~failed("INTERNAL", "the answer could not be kept")
    if \orders~put("o:" || id, .CmJson~canon(o)) then return self~failed("INTERNAL", "the answer could not be kept")
  end
  text = self~await(answers, "a:" || id, self~secondsOf(c))
  if text == .nil then do
    x = c~log("browser.answer no outcome in time")
    return self~failed("TIMEOUT", "the browser has not said yet what became of it")
  end
  d = .CmPluginAnswer~decode(text)               /* stays in the store for an hour, for the second press */
  if d["account"]~string \== account then return self~failed("INTERNAL", "an answer for somebody else")
  out = .directory~new
  out["state"] = "FAILED"
  if d["answer"]["state"] \== .nil then out["state"] = d["answer"]["state"]
  out["detail"] = d["answer"]["detail"]
  x = c~log("browser.answer" out["state"]~string)
  return self~ok(out, "OK")
::method accountOf private
  use strict arg c
  return .SHA256~new(c~account~string)~digest~lower~left(32)
::method secondsOf private
  use strict arg c
  given = c~limits["wait"]
  if given \== .nil then if datatype(given, "W") then return max(5, min(280, given))
  return self~WAITSECONDS
::method await private
  use strict arg store, key, most
  numeric digits 20
  began = .DateTime~new~fullDate
  do until (.DateTime~new~fullDate - began) / 1000000 > most
    text = store~get(key)
    if text \== .nil then return text
    x = .EventSemaphore~new~wait(.1)
  end
  return .nil

::method order private
  use strict arg verb, values
  numeric digits 20
  c = self~context(values)
  a = self~toolArgs("browser." || verb, values)
  orders = c~store("orders")
  answers = c~store("answers")
  if orders == .nil | answers == .nil then return self~failed("PLUGIN_UNAVAILABLE", "no store for this account")
  account = self~accountOf(c)
  /* the core gives each call its own id; the plugin host runs an id once */
  id = .SHA256~new(account verb c~requestId)~digest~lower~left(24)
  args = .directory~new
  do k over a~allIndexes
    args[k] = .JsonString~new(a[k]~string)
  end
  o = .directory~new
  o["id"] = .JsonString~new(id)
  o["account"] = .JsonString~new(account)
  o["verb"] = .JsonString~new(verb)
  o["args"] = args
  if \orders~put("o:" || id, .CmJson~canon(o)) then return self~failed("INTERNAL", "the order could not be kept")
  most = self~secondsOf(c)
  text = self~await(answers, "a:" || id, most)
  if text == .nil then do
    x = orders~remove("o:" || id)
    x = c~log("browser." || verb "no answer in" most "seconds; does the browser host run?")
    return self~failed("PLUGIN_UNAVAILABLE", "no page after" most "seconds. If the page is only slow, browser.read shows it a little later")
  end
  x = answers~remove("a:" || id)
  d = .CmPluginAnswer~decode(text)
  if d["account"]~string \== account then return self~failed("INTERNAL", "an answer for somebody else")
  answer = d["answer"]
  code = answer["code"]~string
  x = c~meter("browser.orders", 1)
  x = c~log("browser." || verb code)
  if code == "NEEDS_APPROVAL" then x = c~record("browser.approval_wanted", answer["approval"]["id"]~string)
  return self~ok(answer, "OK")
