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
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::attribute transport get
::attribute refusedClaims get           /* sends that nobody had approved */
::method init
  expose rules transport waiting armed minutes refusedClaims
  use strict arg rules, userAgent
  transport = .WebTransport~new(rules~policy)
  transport~userAgent = userAgent
  minutes = rules~approvalMinutes
  waiting = .directory~new
  armed = .nil
  refusedClaims = 0
::method umiOps
  return "FETCH FETCHALL PAGE COOKIES SETCOOKIE CLEAR NAME HOLD"
::method umiService
  expose transport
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
    when op == "PAGE" then transport~pageStarted
    when op == "COOKIES" then return transport~scriptCookies(data)
    when op == "SETCOOKIE" then do
      f = .WireFields~unpack(data)
      transport~setScriptCookie(f["url"]~string, f["text"]~string)
    end
    when op == "CLEAR" then transport~cookies~clear
    when op == "NAME" then return transport~nameFor(data)
    when op == "HOLD" then self~hold(.WireFields~unpack(data))
    otherwise raise syntax 93.900 additional ("no such operation")
  end
  return ""
::method request private
  expose armed transport refusedClaims
  use strict arg data
  f = .WireFields~unpack(data)
  r = .directory~new
  do k over .array~of("url", "method", "body", "contentType", "purpose", "initiator")
    if f~hasIndex(k) then r[k] = f[k]
  end
  if \r~hasIndex("url") then raise syntax 93.900 additional ("a request without an address")
  method = "GET"
  if r~hasIndex("method") then method = r["method"]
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
  do k over .array~of("method", "url", "body", "purpose")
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
    if \f~hasIndex(k) then raise syntax 93.900 additional ("HOLD without" k)
  end
  if \.BrowserFiles~safeName(f["id"]) then raise syntax 93.900 additional ("HOLD with a bad id")
  if wordpos(f["method"], "POST PUT PATCH DELETE") = 0 then raise syntax 93.900 additional ("HOLD with a bad method")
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
    out~append(self~described(id))
  end
  return out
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
::requires "WebUrl.cls"
::requires "CleanText.cls"
::requires "WireFields.cls"
::requires "BrowserFiles.cls"
