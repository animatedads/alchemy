/* UmiBrowser.cls - the browser inside a µMI: page, styles, JavaScript, session.
   Architecture: Tom Dyer (24 Dec 2026). Code: Claude (Opus 5.6), lane
   cornerman-browser. Part of the package that UmiBundle makes; it is not used
   outside a µMI. There is no network, no file and no key here. .umiservice is
   the one door out (UmiGate at the other side).
   browse(text): fields rules, profiles, verb, args (JSON). Answers JSON. The
   session lives in this µMI from call to call, and ends with it.          */
::routine browse public
  use arg text, job, step
  f = .WireFields~unpack(text)
  if \.local~hasIndex("UMIBROWSER.SESSION") then do
    call umiFirst
    .local["UMIBROWSER.SESSION"] = .UmiBrowserSession~new(f["rules"], f["profiles"])
  end
  return .local["UMIBROWSER.SESSION"]~order(f["verb"], f["args"])

::class UmiBrowserSession
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::method init
  expose session told
  use strict arg rulesText, profilesText
  .JSInterpreter~keptMost(0)             /* its memory is for the page, not for programs read before */
  rules = .SessionRules~new(rulesText)
  if profilesText~string \== "" then rules~setProfiles(.ScriptProfiles~new(profilesText))
  session = .BrowserSession~new(rules, .UmiTold~new, .UmiTransport~new)
  told = .set~new
::method order
  expose session told
  use strict arg verb, argsText
  args = .JsonText~read(argsText)
  if verb == "approve" then answer = session~approve(args["id"])
  else if verb == "refuse" then do
    dummy = session~refuse(args["id"])
    answer = .directory~new
  end
  else if verb == "warm" then do
    dummy = .Rexxmas~new
    answer = .directory~new
  end
  else answer = session~perform(verb, args)
  /* what waits for a yes is laid before the MI: it keeps that, and shows that */
  do h over session~heldRequests
    if told~hasIndex(h["id"]) then iterate
    told~put(h["id"])
    dummy = .umiservice~call("HOLD", .WireFields~pack(h))
  end
  return .JsonText~write(answer)

/* the session's log goes to the µMI's log slot, which the MI reads from outside */
::class UmiTold
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::method logLine unguarded
  use strict arg text
  say text~left(min(400, text~length))

/* the browser's transport in here: it asks the MI */
::class UmiTransport
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::attribute log get unguarded
::attribute heldSends get unguarded
::method init unguarded
  expose log heldSends
  log = .array~new
  heldSends = .array~new
::method fetch unguarded
  use strict arg request
  return self~read(request, .umiservice~call("FETCH", .WireFields~pack(self~plain(request))))
::method fetchAll unguarded
  use strict arg requests
  out = .array~new
  if requests~items = 0 then return out
  /* forty fields go through at once */
  do from = 1 to requests~items by 40
    some = .directory~new
    last = min(requests~items, from + 39)
    do i = from to last
      some[i - from + 1] = .WireFields~pack(self~plain(requests[i]))
    end
    answers = .WireFields~unpack(.umiservice~call("FETCHALL", .WireFields~pack(some)))
    do i = from to last
      out[i] = self~read(requests[i], answers[i - from + 1])
    end
  end
  return out
::method plain private unguarded
  use strict arg request
  d = .directory~new
  d["method"] = "GET"
  d["purpose"] = "PAGE"
  d["body"] = ""
  do k over .array~of("url", "method", "body", "contentType", "purpose", "initiator")
    if request~hasIndex(k) then d[k] = request[k]
  end
  return d
::method read private unguarded
  expose heldSends
  use strict arg request, text
  a = .WireFields~unpack(text)
  h = .WireFields~unpack(a["headers"]~string)
  a["headers"] = h
  /* the MI held it back: the session makes an approval of it */
  if a["refused"] == "EFFECT" then do
    held = self~plain(request)
    heldSends~append(held)
  end
  return a
::method pageStarted unguarded
  expose heldSends
  heldSends~empty
  dummy = .umiservice~call("PAGE")
::method scriptCookies unguarded
  use strict arg url
  return .umiservice~call("COOKIES", url)
::method setScriptCookie unguarded
  use strict arg url, text
  d = .directory~new
  d["url"] = url
  d["text"] = text
  dummy = .umiservice~call("SETCOOKIE", .WireFields~pack(d))
::method nameFor unguarded
  use strict arg host
  return .umiservice~call("NAME", host)
::method cookies unguarded              /* the session only clears them */
  return self
::method clear unguarded
  dummy = .umiservice~call("CLEAR")
/* a yes is the MI's to give: nothing is opened in here */
::method arm unguarded
  use strict arg held
  return self
::method disarm unguarded
  return self
