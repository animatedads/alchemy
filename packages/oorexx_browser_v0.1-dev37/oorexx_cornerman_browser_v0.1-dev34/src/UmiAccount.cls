/* UmiAccount.cls - one account's browser: its µMI, and the door to the network.
   Architecture: Tom Dyer (24 Dec 2026: "the network via an mi, and the
   processing of the page and javascript all on a umi"). Code: Claude (Opus 5.6),
   lane cornerman-browser.

   The MI's program makes one of these for an account. It answers perform,
   approve, refuse and pending as a BrowserSession does. The browser, the
   JavaScript engine and the page are in the µMI only. This side has the transport,
   the rules, the cookies and what waits for a person's yes.
   A µMI that ends, hangs or breaks the protocol is thrown away with its page; its
   parent starts another. The cookies are the MI's, so a log-in lives on.

   umi: the grid's parent class, or one with the same start, load, run and stop
   (UmiHost of rexxos_grid_emulator).                                      */
::class UmiAccount public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2027-01-01"
::attribute gate get
::attribute umi get
::attribute seconds                    /* of a µMI's own work, for one order */
::method init
  expose umi gate bundle log rulesText profilesText job step loadedIn seconds
  use strict arg umi, bundle, rules, log = .nil, job = "browser"
  gate = .UmiGate~new(rules, .UmiBundle~userAgent(bundle), job)
  rulesText = .UmiAccount~rulesForUmi(rules)
  profilesText = ""
  if rules~profiles~identityHash \== .nil~identityHash then profilesText = rules~profiles~sourceText
  step = 0
  loadedIn = 0
  seconds = 90
/* only what the session needs: the µMI is not told which sites are open */
::method rulesForUmi class
  use strict arg rules
  lf = "0a"x
  on = "off"
  if rules~scripts then on = "on"
  return "effects" rules~policy~effects || lf || "scripts" on || lf || -
    "script-seconds" rules~scriptSeconds || lf || "script-depth" rules~scriptDepth || lf || -
    "tokens" rules~maxTokens || lf || "approval-minutes" rules~approvalMinutes || lf
::method ready private
  expose umi bundle sha loadedIn
  if umi~gen = 0 then dummy = umi~start
  if loadedIn = umi~gen then return
  sha = umi~load(bundle)
  loadedIn = umi~gen
::method ask private
  expose umi gate sha job step loadedIn seconds rulesText profilesText log
  use strict arg verb, args
  signal on syntax name broken
  self~ready
  f = .directory~new
  f["rules"] = rulesText
  f["profiles"] = profilesText
  f["verb"] = verb
  f["args"] = .JsonText~write(args)
  step = step + 1
  r = umi~run(sha, "browse", job, step, 1, .WireFields~pack(f), trunc(seconds * 1000), "", gate)
  gate~close
  if r~status == "OK" then do
    answer = .JsonText~read(r~output)
    if answer~isA(.Directory) then return answer
  end
  self~tell("the µMI:" r~status r~code r~msg)
  /* the parent has started a clean one after all of these but REXX_ERROR */
  if r~status == "REXX_ERROR" | r~status == "OUT_TOO_BIG" then if umi~gen = loadedIn then dummy = umi~restart("the session broke")
  select
    when r~status == "DEADLINE" then return self~no("TIMEOUT", "the page took more than" seconds "seconds; the browser was started anew, with no page open")
    when r~status == "CRASHED" then return self~no("INTERNAL", "the browser ended while it worked; it was started anew, with no page open")
    otherwise return self~no("INTERNAL", "the browser failed; it was started anew, with no page open")
  end
  broken:
  gate~close
  self~tell("the µMI cannot be used:" condition("O")["MESSAGE"])
  return self~no("INTERNAL", "the browser cannot be used now")
::method tell private
  expose log
  use strict arg text
  if log~identityHash \== .nil~identityHash then log~logLine(text)
::method no private
  use strict arg code, detail
  d = .directory~new
  d["ok"] = .JsonFlag~false
  d["code"] = code
  d["detail"] = detail
  return d
/* the engine's slow first start, before an order waits */
::method warm
  dummy = self~ask("warm", .directory~new)
::method perform
  expose gate
  use strict arg verb, args
  if wordpos(verb, "approve refuse warm") > 0 then return self~no("INVALID_ARGUMENT", "unknown verb")
  answer = self~ask(verb, args)
  /* An approval is shown as the MI holds it, whatever the µMI wrote. */
  if answer["code"] == "NEEDS_APPROVAL" then do
    mine = .nil
    if answer["approval"]~isA(.Directory) then mine = gate~described(answer["approval"]["id"])
    if mine~identityHash == .nil~identityHash then return self~no("INTERNAL", "the page wants to send data, but it was not said what")
    answer["approval"] = mine
  end
  return answer
::method approve
  expose gate
  use strict arg id
  if \gate~decide(id, 1) then return self~no("NOT_FOUND", "no such approval waits; it may have been used or replaced")
  return self~ask("approve", self~oneId(id))
::method refuse
  expose gate
  use strict arg id
  if \gate~decide(id, 0) then return 0
  dummy = self~ask("refuse", self~oneId(id))
  return 1
::method oneId private
  use strict arg id
  d = .directory~new
  d["id"] = id
  return d
::method pending
  expose gate
  return gate~pending
::method said                 /* the µMI's own log lines: hostile text, for a person who looks for a fault */
  expose umi
  use strict arg gen = (umi~gen)
  return umi~logs(gen)
::method stop unguarded
  expose umi gate
  umi~stop
  .TransportChoice~done(gate~transport)
::requires "UmiGate.cls"
::requires "UmiBundle.cls"
::requires "WireFields.cls"
::requires "JsonText.cls"
::requires "SessionRules.cls"
::requires "WebTransport.cls"
