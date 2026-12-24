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
  return "0.1-dev13"
::method module_lastChanged class
  return "2026-12-24"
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
::method toolClose protected
  return self~order("close", arg(1, "A"))

::method order private
  use strict arg verb, values
  numeric digits 20
  c = self~context(values)
  a = self~toolArgs("browser." || verb, values)
  orders = c~store("orders")
  answers = c~store("answers")
  if orders == .nil | answers == .nil then return self~failed("PLUGIN_UNAVAILABLE", "no store for this account")
  account = .SHA256~new(c~account~string)~digest~lower~left(32)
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
  most = self~WAITSECONDS
  given = c~limits["wait"]
  if given \== .nil then if datatype(given, "W") then most = max(5, min(280, given))
  began = .DateTime~new~fullDate
  text = .nil
  do until (.DateTime~new~fullDate - began) / 1000000 > most
    text = answers~get("a:" || id)
    if text \== .nil then leave
    x = .EventSemaphore~new~wait(.1)
  end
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
