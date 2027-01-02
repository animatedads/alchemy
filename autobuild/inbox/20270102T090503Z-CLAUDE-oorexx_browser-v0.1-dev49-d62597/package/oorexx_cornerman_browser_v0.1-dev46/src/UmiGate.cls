/* UmiGate.cls - the MI's side of the one door of a browser's µMI.
   Architecture: Tom Dyer (24 Dec 2026: "the network via an mi, and the
   processing of the page and javascript all on a umi"). Code: Claude (Opus 5.6),
   lane cornerman-browser.

   The µMI has no network. It asks here, and here is the transport with its
   policy: which sites, how many requests, no private addresses, nothing sent
   without a person's yes. Whatever comes through the door may have been written
   by a hostile page that has taken the µMI over, so nothing that it says is
   believed: not that something was approved, and not what will be sent. The MI
   keeps the request that waits for a yes, shows that to the person, and lets
   exactly that through, once, for ten minutes.

   It has the two methods that a µMI's parent asks a service for (rexxos grid
   emulator, UmiHost): umiOps and umiService.                               */
::class UmiGate public
::constant module_version "0.1-dev41"
::constant module_lastChanged "2027-01-02"
::attribute transport get
::attribute refusedClaims get           /* sends that nobody had approved */
::method init
  expose rules transport waiting armed minutes refusedClaims
  use strict arg rules, userAgent, account = ""
  settings = .ProxySettings~forRules(rules)
  if settings~identityHash \== .nil~identityHash then settings~installKeys
  transport = .TransportChoice~make(rules, settings, userAgent, account)
  minutes = rules~approvalMinutes
  waiting = .directory~new
  armed = .nil
  refusedClaims = 0
::method umiOps
  return "FETCH FETCHALL PAGE COOKIES SETCOOKIE CLEAR NAME HOLD"
::method umiService
  expose transport waiting
  use strict arg op, data
  select
    when op == "FETCH" then return .WireFields~pack(self~answerOf(transport~fetch(self~request(data))))
    when op == "FETCHALL" then do
      asked = .WireFields~unpack(data)
      requests = .array~new
      do i = 1 to asked~items
        requests~append(self~request(asked[i]))
      end
      answers = transport~fetchAll(requests)
      out = .directory~new
      do i = 1 to answers~items
        out[i] = .WireFields~pack(self~answerOf(answers[i]))
      end
      return .WireFields~pack(out)
    end
    when op == "PAGE" then do
      waiting~empty                      /* it belonged to the page before */
      transport~pageStarted
    end
    when op == "COOKIES" then return transport~scriptCookies(data)
    when op == "SETCOOKIE" then do
      f = .WireFields~unpack(data)
      transport~setScriptCookie(f["url"]~string, f["text"]~string)
    end
    when op == "CLEAR" then do
      waiting~empty
      transport~forget
    end
    when op == "NAME" then return transport~nameFor(data)
    when op == "HOLD" then self~hold(.WireFields~unpack(data))
    otherwise do; raised = .array~of("no such operation"); raise syntax 93.900 additional (raised); end
  end
  return ""
::method request private
  expose armed transport refusedClaims
  use strict arg data
  f = .WireFields~unpack(data)
  r = .directory~new
  do k over .array~of("url", "method", "body", "contentType", "purpose", "initiator", "extra")
    if f~hasIndex(k) then r[k] = f[k]
  end
  if \r~hasIndex("url") then do; raised = .array~of("a request without an address"); raise syntax 93.900 additional (raised); end
  method = "GET"
  if r~hasIndex("method") then method = r["method"]
  if r~hasIndex("extra") then r["extra"] = .WebPolicy~cleanExtra(r["extra"], method)
  /* The policy holds back what sends. It is opened only for the request that the
     person saw, byte for byte, and only for the next one. */
  transport~disarm
  if armed~identityHash \== .nil~identityHash then do
    if self~same(armed, r) then do
      transport~arm(armed)
      armed = .nil
    end
    else if wordpos(method, "GET HEAD") = 0 then refusedClaims = refusedClaims + 1
  end
  return r
::method same private
  use strict arg h, r
  do k over .array~of("method", "url", "body", "purpose", "extra")
    v = ""
    if r~hasIndex(k) then v = r[k]
    if h[k] \== v then return 0
  end
  return 1
::method answerOf private
  expose transport
  use strict arg a
  transport~heldSends~empty                /* the µMI says HOLD; the list is not used */
  f = .directory~new
  do k over .array~of("status", "body", "url", "error", "refused")
    if a~hasIndex(k) then f[k] = a[k]
  end
  h = .directory~new
  if a["headers"]~isA(.Directory) then do k over a["headers"]~allIndexes
    if k~length <= 64 & h~items < 40 & k~lower \== "set-cookie" then h[k~lower] = a["headers"][k]
  end
  f["headers"] = .WireFields~pack(h)
  return f
/* the µMI says what waits for a yes */
::method hold private
  expose waiting minutes
  use strict arg f
  do k over .array~of("id", "method", "url", "body", "purpose")
    if \f~hasIndex(k) then do; raised = .array~of("HOLD without" k); raise syntax 93.900 additional (raised); end
  end
  if \.BrowserFiles~safeName(f["id"]) then do; raised = .array~of("HOLD with a bad id"); raise syntax 93.900 additional (raised); end
  if wordpos(f["method"], "POST PUT PATCH DELETE") = 0 then do; raised = .array~of("HOLD with a bad method"); raise syntax 93.900 additional (raised); end
  if f~hasIndex("extra") then f["extra"] = .WebPolicy~cleanExtra(f["extra"], f["method"])
  else f["extra"] = ""
  if waiting~hasIndex(f["id"]) then return                    /* the first one counts */
  waiting~empty                                      /* one at a time: the newest, as in the session */
  f["until"] = .DateTime~new~addMinutes(minutes)
  waiting[f["id"]] = f
::method forgetOld private
  expose waiting
  do id over waiting~allIndexes
    if waiting[id]["until"] < .DateTime~new then waiting~remove(id)
  end
/* what the person is shown: made here, from what would be sent */
::method pending
  expose waiting
  self~forgetOld
  out = .array~new
  do id over waiting~allIndexes~sort
    d = self~described(id)
    d["whole"] = self~whole(id)
    out~append(d)
  end
  return out
/* The same for a page where a person says yes: nothing taken out and nothing
   shortened without a sign, as the yes is for all of it. The core shows hidden
   characters by number and refuses a yes to what is too much for its page
   (4000 characters a value, 200 fields), so more than that need not go there. */
::method whole
  expose waiting
  use strict arg id
  f = waiting[id]
  d = .directory~new
  d["id"] = id
  d["address"] = self~asText(f["url"])
  d["expires"] = f["until"]~toTimeZone(0)~isoDate~left(19) || "Z"
  fields = .array~new
  if f["purpose"] == "FORM" then do
    d["what"] = "send a form"
    do part over f["body"]~makeArray("&")
      if part == "" then iterate
      parse var part name "=" value
      fields~append(self~wholeField(.CleanText~decode(name), .CleanText~decode(value)))
      if fields~items > 200 then leave
    end
  end
  else do
    d["what"] = "let the page's script send data (" || f["method"] || ")"
    fields~append(self~wholeField("(data made by the page)", f["body"]))
    do line over f["extra"]~makeArray("0a"x)
      parse var line name ": " value
      fields~append(self~wholeField("(header)" name, value))
    end
  end
  d["fields"] = fields
  return d
::method wholeField private
  use strict arg name, value
  d = .directory~new
  d["name"] = self~asText(name)
  d["value"] = self~asText(value)
  return d
::method asText private
  /* 20000 bytes are more than 4000 characters: such a value stays too long to be approved */
  use strict arg text
  if text~length > 20000 then do
    text = text~left(20000)
    do while text~right(1) >>= "80"x & text~right(1) << "c0"x
      text = text~left(text~length - 1)
    end
    if text~right(1) >>= "c0"x then text = text~left(text~length - 1)
  end
  if \.CleanText~isUtf8(text) then return .CleanText~fromLatin(text)
  return text
::method described
  expose waiting
  use strict arg id
  if \id~isA(.String) then return .nil
  if \waiting~hasIndex(id) then return .nil
  f = waiting[id]
  d = .directory~new
  d["id"] = id
  d["to"] = .WebUrl~originOf(.WebUrl~parseURL(f["url"]))
  d["address"] = self~shown(f["url"], 2000)
  d["expires"] = f["until"]~toTimeZone(0)~isoDate~left(19) || "Z"
  fields = .array~new
  if f["purpose"] == "FORM" then do
    d["what"] = "send a form"
    do part over f["body"]~makeArray("&")
      if part == "" then iterate
      parse var part name "=" value
      fields~append(self~field(.CleanText~decode(name), .CleanText~decode(value)))
      if fields~items = 200 then do
        fields~append(self~field("(more)", "there is more than can be shown"))
        leave
      end
    end
  end
  else do
    d["what"] = "let the page's script send data (" || f["method"] || ")"
    fields~append(self~field("(data made by the page)", f["body"]))
    do line over f["extra"]~makeArray("0a"x)
      parse var line name ": " value
      fields~append(self~field("(header)" name, value))
    end
  end
  d["fields"] = fields
  return d
::method field private
  use strict arg name, value
  d = .directory~new
  d["name"] = self~shown(name, 200)
  d["value"] = self~shown(value, 1000)
  return d
::method shown private
  use strict arg text, most
  text = .CleanText~clean(text)
  if text~length <= most then return text
  return text~left(most) || " ... (" || text~length || " bytes in all)"
/* the person's word. 1: go on and let the µMI ask again */
::method decide
  expose waiting armed
  use strict arg id, yes
  self~forgetOld
  if \waiting~hasIndex(id) then return 0
  f = waiting[id]
  waiting~remove(id)
  if yes then armed = f
  return 1
::method close                /* after the order that a yes was for: nothing stays open */
  expose armed transport
  armed = .nil
  transport~disarm
::requires "WebTransport.cls"
::requires "TransportChoice.cls"
::requires "WebUrl.cls"
::requires "CleanText.cls"
::requires "WireFields.cls"
::requires "BrowserFiles.cls"
