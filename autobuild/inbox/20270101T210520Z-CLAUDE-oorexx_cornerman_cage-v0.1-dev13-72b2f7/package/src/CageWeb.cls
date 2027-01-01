/* CageWeb.cls - a PC with a web browser in a Steel Cage.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 January 2027.
 * The browser is the estate's own (oorexx_browser, lane cornerman-browser: Muse and Claude), used by its public classes and not changed.  Its transport is ours:
 * each request goes over the cable of this PC, by the TCP of AlchemyOS4's station (lane as400-platform).  There is no other way out, and no socket of the host.
 * Lines: open ADDRESS | page | back | click WHAT | fill WHAT = TEXT | choose WHAT = OPTION.  WHAT is a number of the last page, such as 4, or the words of the thing. */
.SteelCage~kind("browser", .CageBrowser)
::requires "SteelCage.cls"
::requires "As400WireTcp.cls"
::requires "BrowserSession.cls"
::requires "SessionRules.cls"
::requires "WebCookies.cls"
::requires "WebUrl.cls"
::requires "CageCore.cls"
::class CageBrowser public
::attribute nic get
::method init; expose cage nic web; use strict arg cage, name, mac, ip, vlan, words; nic = .As400Station~new(name, mac, ip); web = .nil
::method gatewayIs; expose nic; use strict arg g; nic~gateway = g
::method address; expose nic; return nic~ipAddress
::method about; return "a PC with a web browser"
::method panel; return "web"
::method holds; return ""
::method connectedTo; expose web; if web == .nil then return ""; return web~host
::method power; expose web nic; use strict arg on; if \on then do; web = .nil; nic~connections~empty; end      /* a PC that lost its power knows no page and no cookie */
::method webPage; expose web; if web == .nil then return .nil; return web~picture
::method things; expose web; if web == .nil then return .array~new; return web~things~copy
::method secretLine                        /* is this line one that fills a field for a secret?  -> the line as it may be shown, or "" */
  expose web; use strict arg l; if web == .nil | l~word(1)~lower \== "fill" then return ""; parse value l~subword(2) with what " = " .; t = web~found(what); if t~isA(.string) then return ""; if t["secret"] \= 1 then return ""; return "fill" what "= ****"
::method do
  expose cage nic web; use strict arg l; parse var l w rest; w = w~lower; rest = rest~strip
  if wordPos(w, "open page back click fill choose") = 0 then return "% a browser knows: open ADDRESS, page, back, click WHAT, fill WHAT = TEXT, choose WHAT = OPTION"
  if web == .nil then do; if w \== "open" then return "% no page is open. open PROD:2001 opens one"; web = .CageWebSession~new(.SessionRules~new("scripts on" || "0A"x || "effects ALLOW"), .nil, .CageWebTransport~new(cage, nic)); end
  if w == "open" then return web~opens(rest); if w == "page" then return web~shown; if w == "back" then return web~goBack
  if w == "click" then return web~presses(rest); parse var rest what " = " text; if rest~pos(" = ") = 0 then do; if rest~right(2) == " =" then do; what = rest~left(rest~length - 2); text = ""; end; else return "%" w "WHAT = TEXT, with a blank on each side of the sign"; end
  if text~left(2) == "x'" & text~right(1) == "'" & text~length > 2 then if text~substr(3, text~length - 3)~datatype("X") then text = text~substr(3, text~length - 3)~x2c; if text == "x''" then text = ""
  return web~puts(w, what~strip, text)
/* ---- one page at a time ---- */
::class CageWebSession subclass BrowserSession
::constant ROOM 20000                      /* characters of a page as text */
::constant TREE 400000                     /* of a page as a picture */
::attribute things get                     /* links, buttons and fields: number, kind, label, value, secret, options */
::method init; expose things nodes wire; use strict arg rules, log, wire; things = .array~new; nodes = .array~new; self~init:super(rules, log, wire)
::method host; expose wire; return wire~host
::method opens
  use strict arg a; a = a~strip; if a == "" then return "% open needs an address, such as PROD:2001"
  if a~pos("://") > 0 then do; if a~left(a~pos("://") - 1)~lower \== "http" then return "% this browser opens http only. Nothing in a cage has a certificate"; end; else if a~pos(":") > 0 & \a~substr(a~pos(":") + 1)~makeArray("/")[1]~datatype("W") then return "% this browser opens http addresses only"; else a = "http://"a
  return self~told(self~perform("fetch", .directory~of(.array~of("url", a))))
::method shown; return self~told(self~perform("read"))
::method goBack; return self~told(self~perform("back"))
::method presses                           /* as a person: a click on a field for text is Enter in it */
  expose nodes; use strict arg what; t = self~found(what); if t~isA(.string) then return t; a = .directory~of(.array~of("ref", t["ref"])); verb = "click"; if t["kind"] == "textbox" | t["kind"] == "choice" then verb = "submit"; return self~told(self~perform(verb, a))
::method puts                              /* text into a field.  Passwords too: in a cage they are test values */
  expose nodes; use strict arg w, what, text; t = self~found(what); if t~isA(.string) then return t; el = nodes[t["number"]]
  if w == "choose" | t["kind"] == "choice" then do; a = self~perform("choose", .directory~of(.array~of("ref", t["ref"]), .array~of("option", text))); if a["code"] \== "OK" then return "%" a["detail"]; self~learn; return "Chosen:" text; end
  if t["kind"] == "checkbox" | t["kind"] == "radio" then do; want = wordPos(text~lower, "on yes 1 true") > 0; if want = el~hasAttributeValue("checked") then return "It is so already."; self~browser~activateControl(.directory~of(.array~of("element", el), .array~of("tag", el~tagNameValue), .array~of("type", el~getAttributeValue("type")~lower))); self~learn; return word("Cleared. Ticked.", 1 + want); end
  if t["kind"] \== "textbox" then return "% nothing can be typed there: it is a" t["kind"]; if el~hasAttributeValue("disabled") | el~hasAttributeValue("readonly") then return "% that field cannot be changed"; if text~length > 20000 then return "% the text is too long"
  self~browser~setControlValue(el, text); self~learn; if t["secret"] = 1 then return "Filled."; return "Filled:" text
::method found                             /* -> the thing, or a sentence why not */
  expose things; use strict arg what; what = what~strip; n = what~strip("L", "[")~strip("T", "]")
  if n~datatype("W") then do; if n < 1 | n > things~items then return "% this page has no number" n; return things[n]; end
  do how = 1 to 2; hits = .array~new; do t over things; ok = t["label"]~caselessEquals(what); if how = 2 then ok = t["label"]~caselessPos(what) > 0; if ok then hits~append(t); end; if hits~items = 1 then return hits[1]
    if hits~items > 1 then do; o = ""; do t over hits; o = o || ", ["t["number"]"]" t["kind"]; if o~length > 300 then leave; end; return "%" hits~items "things here say" what":" o~substr(3)". Take a number"; end; end; return "% nothing here to use says" what~left(80)~strip
::method learn private                     /* what can be used on the page as it is now, each with a number that holds until it changes */
  expose things nodes; things = .array~new; nodes = .array~new; if \self~open then return; items = .array~new
  do el over self~browser~documentNode~everyElement; if items~items >= 1000 then leave; if self~kindOf(el) == "" then iterate; i = .directory~new; i["element"] = el; i["line"] = 0; items~append(i); nodes~append(el); end
  n = 0; do d over self~elementsOf(items); n += 1; t = .directory~new; t["number"] = n; t["ref"] = d["ref"]; t["kind"] = d["kind"]; t["label"] = d["label"]~string; t["secret"] = 0; t["value"] = ""; t["options"] = .array~new; t["to"] = ""; el = nodes[n]
    if self~isSecret(el) then t["secret"] = 1; else if d~hasIndex("value") then t["value"] = d["value"]~string; if d~hasIndex("options") then t["options"] = d["options"]; if d~hasIndex("to") then t["to"] = d["to"]~string; if d~hasIndex("checked") then t["value"] = word("off on", 1 + el~hasAttributeValue("checked")); things~append(t); end
::method told private                      /* the page for a reader */
  expose things; use strict arg a; if wordPos(a["code"], "OK FAILED REFUSED") = 0 then return "%" a["detail"]; self~learn
  if a["code"] \== "OK" then return a["detail"]~string; p = a["page"]; o = .mutableBuffer~new; s = ""; if p~hasIndex("status") then if p["status"]~string \== "" then s = "  (HTTP" p["status"]~string")"; o~append(p["url"]~string, "  ", p["title"]~string, s)
  do l over a["screen"]; parse value l~string with n ": " t; if n~datatype("W") then o~append("0A"x, t); else o~append("0A"x, l~string); if o~length > self~ROOM then do; o~append("0A"x, "(cut here)"); leave; end; end
  if a~hasIndex("notices") then do x over a["notices"]; o~append("0A"x, "Note: ", x~string); end; if things~items > 0 then o~append("0A"x, "0A"x, "To use:")
  do t over things; if o~length > self~ROOM * 1.5 then do; o~append("0A"x, "(more, cut here)"); leave; end; o~append("0A"x, "[", t["number"], "] ", t["kind"], " ", t["label"]); if t["secret"] = 1 then o~append(" (a secret)"); else if t["value"] \== "" then o~append(" = ", t["value"]~left(200)~strip("T")); end; return o~string
/* ---- the picture: a tree of harmless elements, for a page that builds them itself ---- */
::constant TAGS "a abbr address article aside b blockquote body br button caption cite code col colgroup dd del details dfn div dl dt em fieldset figcaption figure footer form h1 h2 h3 h4 h5 h6 header hr html i input ins kbd label legend li main mark meter nav ol optgroup option output p pre progress q s samp section select small span strong sub summary sup table tbody td textarea tfoot th thead time tr u ul var wbr"
::constant NAMES "class id type value placeholder title colspan rowspan rows cols size checked disabled selected multiple label style align valign width height open start scope role lang dir readonly maxlength min max"
::method picture                           /* -> .directory: url title css tree, or .nil */
  expose nodes big wire; if \self~open then return .nil; d = .directory~new; big = 0; numbers = .identityTable~new; do i = 1 to nodes~items; numbers[nodes[i]] = i; end
  css = .mutableBuffer~new; do el over self~browser~documentNode~everyElement; if el~tagNameValue == "style" then css~append(el~textContentValue, "0A"x); else if el~tagNameValue == "link" then if el~getAttributeValue("rel")~lower~wordPos("stylesheet") > 0 then css~append(wire~sheet(.WebUrl~resolve(self~browser~baseUrlValue, el~getAttributeValue("href"))), "0A"x); if css~length > 200000 then leave; end
  d["url"] = self~browser~urlValue; d["title"] = cagePrintable(self~browser~title~string); d["css"] = ""; if css~length <= 200000 then d["css"] = cagePrintable(css~string); o = .mutableBuffer~new("["); first = 1
  do c over self~browser~documentNode~childNodesList; self~branch(c, o, numbers, first); first = 0; end; o~append("]"); d["tree"] = ""; if \big then d["tree"] = o~string~changeStr("[,", "["); return d
::method branch private
  expose big; use strict arg n, o, numbers, first; if big then return; if o~length > self~TREE then do; big = 1; return; end
  if n~nodeType = 3 then do; t = n~dataValue; if t \== "" then do; if \first then o~append(","); o~append(cageWord(.BrowserSession~clean(t))); end; return; end; if n~nodeType \= 1 then return
  tag = n~tagNameValue~lower; if wordPos(tag, "script style noscript template head iframe object embed svg") > 0 then return; if tag == "img" then do; t = n~getAttributeValue("alt"); if t == "" then t = "picture"; if \first then o~append(","); o~append(cageWord("["t"]")); return; end
  if \first then o~append(","); known = wordPos(tag, self~TAGS) > 0; if \known then tag = "span"; secret = 0; if tag == "input" | tag == "textarea" then secret = self~isSecret(n); o~append('["', tag, '",{'); k = 0; if tag == "input" & n~getAttributeValue("type")~lower == "hidden" then do; o~append('"type":"hidden"}]'); return; end
  if numbers~hasIndex(n) then do; o~append('"n":', numbers[n]); k = 1; end
  do a over self~NAMES~makeArray(" "); if \n~hasAttributeValue(a) then iterate; if a == "value" & secret then iterate; if k then o~append(","); k = 1; o~append('"', a, '":', cageWord(.BrowserSession~clean(n~getAttributeValue(a)))); end
  do a over n~attributesMap~allIndexes~sort; if \a~abbrev("aria-") | a~verify("abcdefghijklmnopqrstuvwxyz-") > 0 then iterate; if k then o~append(","); k = 1; o~append('"', a, '":', cageWord(.BrowserSession~clean(n~getAttributeValue(a)))); end
  o~append("},["); if tag == "textarea" then o~append(cageWord(.BrowserSession~clean(n~textContentValue))); else do; f = 1; do c over n~childNodesList; at = o~length; self~branch(c, o, numbers, f); if o~length > at then f = 0; end; end; o~append("]]")
/* ---- the wire ---- */
::class CageWebTransport
::attribute host get
::constant MOST 2000000
::method init; expose cage nic cookies kept host log; use strict arg cage, nic; cookies = .WebCookies~new; kept = .directory~new; host = ""; log = .array~new
::method log; expose log; return log
::method heldSends; return .array~new
::method arm; return self
::method disarm; return self
::method pageStarted; return self
::method forget; expose cookies kept; cookies~clear; kept~empty; return self
::method siteOf; return ""                 /* for the cookies: one host is one site here */
::method scriptCookies; expose cookies; use strict arg url; if url~pos("://") = 0 then return ""; return cookies~header(.WebUrl~parseURL(url), 1)
::method setScriptCookie; expose cookies; use strict arg url, text; if url~pos("://") > 0 then cookies~store(.WebUrl~parseURL(url), text, self, 1); return self
::method sheet; expose kept; use strict arg url; if \kept~hasIndex(url) then return ""; return kept[url]
::method fetch
  expose cookies kept host; use strict arg q; how = "GET"; body = ""; type = ""; if q~hasIndex("method") then how = q["method"]~upper; if q~hasIndex("body") then body = q["body"]; if q~hasIndex("contentType") then type = q["contentType"]; purpose = "PAGE"; if q~hasIndex("purpose") then purpose = q["purpose"]
  if type~verify(xrange("00"x, "1F"x), "M") > 0 then type = ""; if type == "" & how \== "GET" then type = "application/x-www-form-urlencoded"; at = q["url"]
  do 6
    o = .directory~new; o["status"] = 0; o["body"] = ""; o["url"] = at; o["error"] = ""; o["refused"] = ""; o["headers"] = .directory~new; u = .WebUrl~parseURL(at); if u["scheme"] \== "http" then do; o["error"] = "This browser opens http only."; return o; end
    o["url"] = u["text"]; self~exchange(o, u, how, body, type); if o["error"] \== "" then return o; if purpose == "PAGE" | purpose == "FORM" then host = u["host"]
    if purpose == "PART" & o["status"] = 200 then do; if kept~items > 60 then kept~empty; if o["body"]~length < 200000 then kept[q["url"]] = o["body"]; end
    if wordPos(o["status"], "301 302 303 307 308") = 0 | \o["headers"]~hasIndex("location") then return o; at = .WebUrl~resolve(o["url"], o["headers"]["location"]); if wordPos(o["status"], "307 308") = 0 then do; if how \== "HEAD" then how = "GET"; body = ""; type = ""; end
  end; o["error"] = "The page sends the browser round and round."; return o
::method exchange private                  /* one question, one answer, over the cable */
  expose cage nic cookies; use strict arg o, u, how, body, type; crlf = "0D0A"x; name = u["host"]; ip = name; port = u["port"]; if \port~datatype("W") then port = 80
  if cage~has(name) then do; h = cage~thing(name); if \h~hasMethod("NIC") then do; o["error"] = name "has no web server."; return; end; ip = cage~addressOf(name); end
  else if ip~translate(, "0123456789.", ".")~strip \== "" & ip~verify("0123456789.") > 0 then do; o["error"] = "No machine of this network is called" name"."; return; end; if ip~left(4) == "127." then do; o["error"] = "Nothing listens on this PC itself."; return; end
  s = nic~call(ip, port); if \s~isA(.As400WireSocket) then do; if s~abbrev("connection refused") then o["error"] = name "refused the connection: nothing listens at port" port"."; else o["error"] = "No answer from" name "at port" port"."; return; end
  at = name; if port \= 80 then at = name":"port; q = how u["path"] "HTTP/1.1"crlf"Host:" at || crlf"Connection: close"crlf"User-Agent:" .RexxmasBrowser~userAgent || crlf"Accept: text/html,*/*"crlf; c = cookies~header(u); if c \== "" then q = q"Cookie:" c || crlf; if type \== "" then q = q"Content-Type:" type || crlf; if how \== "GET" & how \== "HEAD" then q = q"Content-Length:" body~length || crlf; q = q || crlf || body
  b = .mutableBuffer~new; idle = 0; over = 0
  do while idle < 60
    if q \== "" then do; n = s~send(q); if n < 1 then leave; q = q~substr(n + 1); end
    did = cage~turn; r = s~recv(65536); if r == "" then do; over = 1; leave; end; if r \== .nil then do; b~append(r); idle = 0; if b~length > self~MOST then do; x = s~close; o["error"] = "The page is over" self~MOST "bytes."; return; end; iterate; end
    idle += 1; if idle > 3 then do; nic~beat; cage~beat; end
  end; x = s~close; do 3; x = cage~turn; end; all = b~string; cut = all~pos(crlf || crlf)
  do while all~left(12)~word(2) == "100" & cut > 0; all = all~substr(cut + 4); cut = all~pos(crlf || crlf); end
  if cut = 0 then do; o["error"] = "No answer from" name "at port" port"."; if all \== "" then o["error"] = name "does not speak HTTP at port" port"."; return; end
  head = all~left(cut - 1)~makeArray(crlf); parse value head[1] with v code .; if \v~abbrev("HTTP/") | \code~datatype("W") then do; o["error"] = name "does not speak HTTP at port" port"."; return; end; o["status"] = code + 0
  do i = 2 to head~items; parse value head[i] with k ":" v; k = k~strip~lower; v = v~strip; if k == "set-cookie" then cookies~store(u, v, self); else o["headers"][k] = v; end; body = all~substr(cut + 4); hd = o["headers"]
  if hd~hasIndex("transfer-encoding") then if hd["transfer-encoding"]~lower~pos("chunked") > 0 then body = self~joined(body); if hd~hasIndex("content-length") then if hd["content-length"]~datatype("W") & how \== "HEAD" then if body~length < hd["content-length"] then do; o["error"] = "The connection was lost in the middle of the page."; return; end; o["body"] = body
::method joined private; use strict arg b; o = .mutableBuffer~new; do forever; parse var b n "0D0A"x b; n = n~word(1)~makeArray(";")[1]; if n == .nil then leave; if \n~datatype("X") | n~length > 7 then leave; n = n~x2d; if n = 0 then leave; o~append(b~left(min(n, b~length))); if b~length < n then leave; b = b~substr(n + 3); end; return o~string
