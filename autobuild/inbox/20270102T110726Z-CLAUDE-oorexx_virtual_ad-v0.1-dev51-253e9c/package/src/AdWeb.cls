/* AdWeb.cls - a web server in a domain that knows who is asking: pages for
   everybody, and pages for those whom web.auth names. And the visitor,
   Invoke-WebRequest. HTTP/1.1 goes over the virtual network as it is.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026.
     uses       AdWeb.cls
     webserver  WEB1 10.0.10.90 vlan 10 port 8 shop.example pages ./site
   Words after the domain: pages FOLDER (copied to C:\inetpub\wwwroot of the
   machine), account NAME password WORD (of the application pool; else the
   computer). What is typed there: weblog | what a machine of a domain knows. */
.SteelCage~kind("webserver", .CageWebServer); .CageAdPc~extra(.AdWebTools)
::requires "VirtualAd.cls"
::requires "AdNegotiate.cls"
::requires "AdSql.cls"
::options digits 20

/* ------------------------------------------------------------ the port */
::class AdWebPort public
::constant module_version "0.1-dev51"
::constant module_lastChanged "2026-12-31"
::constant LIMIT 65536                              /* so long may the head of a request be */
::method init; expose service; use strict arg service
::method onConnect; use arg conn; conn~appData["held"] = ""
::method onData
  expose service
  use arg conn, data
  held = conn~appData["held"]; if held == .nil then return
  held = held || data; conn~appData["held"] = held
  if held~pos("0d0a0d0a"x) = 0, held~length <= self~LIMIT then return
  conn~appData["held"] = .nil; ip = "127.0.0.1"; if conn~hasMethod("REMOTEIP") then ip = conn~remoteIp
  conn~send(service~answer(held, ip)); conn~close
::method onPeerClose; use arg conn; conn~close

/* ------------------------------------------------------------ the service */
::class AdWebService public
::constant module_version "0.1-dev51"
::constant module_lastChanged "2027-01-02"
::constant PORT 80
::constant HOME "C:\inetpub\wwwroot"
::constant RULES "web.auth"
::constant ASKED ("0d0a"x || "WWW-Authenticate: Negotiate" || "0d0a"x || "WWW-Authenticate: NTLM")
::attribute running get
::method init
  expose client nic pc running log account password key broken known
  use strict arg client, nic, pc
  running = .false; log = .array~new; account = ""; password = ""; key = ""; broken = .false; known = .directory~new
::method runsAs; expose account; if account = "" then return "ApplicationPoolIdentity"; return account
::method runAs; expose account password; use strict arg account, password
::method log; expose log; return log
::method flat; expose client; parse value client~dnsName with f "."; return f~upper
/* The service itself always starts. An application pool whose account does not
   sign on answers 503, and that is all that is seen of it */
::method start
  expose client nic running account password key broken renew old
  if running then return
  broken = .false; key = client~machineKey; renew = ""; old = "-"
  if account <> "" then do
    n = self~bare(account); key = .AdDomain~keyOf(client~dnsName, password)
    if client~isManaged(n) then do; a = client~managedStart(n); key = a[1]; renew = a[2]; old = a[3]; parse value a[4] with yes why; end
    else parse value client~vouch(n, key) with yes why
    broken = yes <> "OK" & why <> "NO-DC"
  end
  running = .true; nic~listen(self~PORT, .AdWebPort~new(self))
::method stop
  expose nic running
  if \running then return
  running = .false; nic~unlisten(self~PORT)
/* one request as bytes, one answer as bytes */
::method answer
  expose client key broken renew account old
  use strict arg asked, address
  if renew <> "", client~time >= renew then do; parse value client~managedKey(self~bare(account)) with yes new until was; if yes = "OK", new <> key then do; key = new; renew = until; old = was; end; end
  parse var asked head ("0d0a0d0a"x); parse var head first ("0d0a"x) head; parse var first method target version .
  who = "-"; scheme = "-"; path = self~plain(target); d = .nil; code = 0; sub = 0; body = ""; kind = "text/html"; why = ""
  if version~left(5) \== "HTTP/" | path = "" then code = 400
  else if broken then code = 503
  else do
    words = ""; do l over head~makeArray("0d0a"x); parse var l k ":" v; if k~strip~caselessEquals("Authorization") then words = v~strip; end
    if words <> "" then do
      parse var words how words; d = "UNTRUSTED"
      if wordpos(how~lower, "negotiate ntlm") > 0 then d = .AdNegotiate~either(client, key, old, words~decodeBase64, self~flat, address)
      if d~isA(.Directory) then do; who = d["name"]; scheme = d["scheme"]; end
    end
    parse value self~choose(method, path, d) with code sub file
  end
  if code = 200 then do
    body = self~node(file)["data"]
    if file~lower~right(6) = ".query" then do; parse value self~put(body, d) with code body; if code <> 200 then parse var body "<p>" why "</p>"; if why <> "" then why = " |"why"|"; end
    else kind = self~kindOf(file)
  end
  if code <> 200, body == "" then body = "<html><body><h2>"code || word(".", sub + 1) || self~class~reason(code)"</h2></body></html>"~changeStr(".", " - ")
  extra = ""; if code = 401, sub < 3 then extra = self~ASKED
  if path = "" then path = "-"
  if d~isA(.Directory) then .AdNegotiate~gone(client, d)          /* each answer closes the line */
  self~write(address who method~left(min(10, method~length)) path code sub scheme || why)
  return "HTTP/1.1" code self~class~reason(code) || "0d0a"x || "Content-Type:" kind || "0d0a"x || "Content-Length:" body~length || extra || "0d0a"x || "Connection: close" || "0d0a0d0a"x || body
/* A page with a question to a database: "code page". It stands for a program of
   the web server, such as an ASP.NET page; this form is ours:
     server SQL1 | database Payroll | as visitor (or: as pool) | the SQL
   While it asks, the visitor or the account of the pool sits at this machine,
   and afterwards the one who sat there before, whatever went wrong */
::method put private
  expose client
  use strict arg page, d
  parse value page~changeStr("0d"x, "") with l1 "0a"x l2 "0a"x l3 "0a"x sql; parse var l1 k1 server .; parse var l2 k2 database .; parse lower var l3 k3 as .
  if k1~lower <> "server" | k2~lower <> "database" | k3 <> "as" | wordpos(as, "visitor pool") = 0 | sql~strip = "" then return self~failed("The page cannot be read: it needs the lines server, database, as visitor or as pool, and a question.")
  if as = "pool" then who = self~pool; else who = self~visitor(d)
  was = client~session; client~sitDown(who); link = .AdSqlLink~new(client); out = ""
  signal on syntax name broken
  if link~open(server, database) then do
    r = link~ask("QUERY", sql)
    select
      when r == .nil then out = self~failed(link~error[1])
      when r~errors~items > 0 then out = self~failed(r~errors[1]~message)
      when r~results~items = 0 then out = self~failed("The question has no answer with rows.")
      otherwise out = 200 self~tableOf(r~results[1])
    end
  end
  else out = self~failed(link~error[link~error~items])
  link~close; client~sitDown(was); return out
broken:
  c = condition("O"); client~sitDown(was); return self~failed("Runtime Error" c["CODE"])
::method failed private; use strict arg text; return "500 <html><body><h2>500 - Internal Server Error</h2><p>"self~class~shown(text)"</p></body></html>"
/* whoever asked. By his own ticket the server can ask on his behalf, if the
   directory allows it; by NTLM it has nothing to show */
::method visitor private
  expose account key
  use strict arg d
  if \d~isA(.Directory) then return .nil
  s = .AdLogon~new("OK", d["name"]); s~network = .true; s~ids = d["ids"]
  if d["scheme"] = "KERBEROS" then do; s~evidence = c2x(d["ids"]) d["when"] d["seal"]; s~direct = .true; end
  if account <> "" then do; s~agentName = self~bare(account); s~agentKey = key; end
  return s
::method pool private
  expose client key account
  n = client~computer"$"; if account <> "" then n = self~bare(account)
  parse value client~vouch(n, key) with yes ticket; if yes <> "OK" then return .nil
  return .AdLogon~new("OK", self~flat"\"n, ticket, client~controller~word(1))
::method bare private; use strict arg who; parse var who "\" n; if n = "" then n = who; return n
::method tableOf private
  use strict arg t
  h = "<tr>"; do c over t["columns"]; h = h"<th>"self~class~shown(c~name)"</th>"; end; h = h"</tr>"
  do row over t["rows"]; h = h"<tr>"; do i = 1 to t["columns"]~items; v = row[i]; if v == .nil then v = ""; h = h"<td>"self~class~shown(v~string)"</td>"; end; h = h"</tr>"; end
  return "<html><body><table>"h"</table></body></html>"
/* a value is text, and no piece of the page */
::method shown class; use strict arg text; return text~changeStr("&", "&amp;")~changeStr("<", "&lt;")~changeStr(">", "&gt;")~changeStr('"', "&quot;")
/* "code sub file": what this person gets for that path */
::method choose private
  use strict arg method, path, d
  if method \== "GET" then return "405 0"
  file = self~home || path~translate("\", "/"); full = self~norm(file)
  if \full~caselessEquals(self~home), \full~lower~abbrev(self~home~lower"\") then return "404 0"
  if full~caselessEquals(self~home) | self~isFolder(full) then do
    f = ""; do n over .array~of("Default.htm", "index.htm"); if self~node(full"\"n) \== .nil then do; f = full"\"n; leave; end; end
    if f = "" then f = full"\"                       /* no page to start with: said after the rules */
    full = f
  end
  if full~substr(full~lastPos("\") + 1)~caselessEquals(self~RULES) then return "404 0"
  /* the rules of the folder come first: a stranger is not told what is there */
  rules = self~rulesFor(full)
  if rules \== .nil then do
    if d~isA(.Directory) then do; if \self~lets(rules, d["ids"]) then return "401 3"; end
    else if d == .nil then return "401 2"
    else return "401 1"
  end
  if full~right(1) = "\" then return "403 14"
  if self~node(full) == .nil then return "404 0"
  return "200 0" full
/* web.auth of the folder, or of the next one above that has one */
::method rulesFor private
  use strict arg full
  do while full~length > self~home~length
    full = full~left(full~lastPos("\") - 1); n = self~node(full"\"self~RULES); if n \== .nil then return n["data"]
  end
  return .nil
/* one of the groups by its id: a new name for a group changes nothing. A name
   that the domain once told is kept, as Windows writes a SID into the list */
::method lets private
  expose client known
  use strict arg rules, ids
  if ids = "" then return .false
  yes = .false
  do l over rules~changeStr("0d"x, "")~makeArray("0a"x)
    parse var l verb name; name = name~strip; if wordpos(verb~lower, "allow deny") = 0 | name = "" then iterate; no = verb~caselessEquals("deny")
    if name = "*" then do; if no then return .false; yes = .true; iterate; end
    k = name~lower; if \known~hasIndex(k) then do; id = client~local~idOf(name); if id = "" then do; if no then return .false; iterate; end; known[k] = id; end
    /* a no for one of his groups is stronger than any yes */
    if wordpos(known[k], ids) > 0 then do; if no then return .false; yes = .true; end
  end
  return yes
::method norm private; expose pc; use strict arg p; return pc~norm(p)
::method node private; expose pc; use strict arg p; n = pc~node(p); if n == .nil then return n; if n["type"] <> "f" then return .nil; return n
::method isFolder private; expose pc; use strict arg p; n = pc~node(p); if n == .nil then return .false; return n["type"] <> "f"
/* the path without the question behind it; %20 is a blank. "" = no path */
::method plain private
  use strict arg target
  parse var target path "?" .; if path~left(1) <> "/" then return ""
  out = ""
  do while path~pos("%") > 0
    parse var path a "%" path; h = path~left(2); path = path~substr(3); if h~verify("0123456789abcdefABCDEF") > 0 then return ""
    out = out || a || x2c(h)
  end
  out = out || path; if out~verify(xrange("00"x, "1f"x), "M") > 0 then return ""
  return out
::method kindOf private
  use strict arg file
  e = file~substr(file~lastPos(".") + 1)~lower; k = wordpos(e, "htm html txt css js json xml")
  if k = 0 then return "application/octet-stream"
  return word("text/html text/html text/plain text/css application/javascript application/json text/xml", k)
::method write private; expose log client; use strict arg text; log~append(.AdClock~iso(client~time) text)
::method reason class
  use strict arg code
  k = wordpos(code, "200 400 401 403 404 405 500 503"); return word("OK Bad_Request Unauthorized Forbidden Not_Found Method_Not_Allowed Internal_Server_Error Service_Unavailable", k)~translate(" ", "_")
::method string; expose running log; return "web server" word("stopped running", 1 + running) "as" self~runsAs || "0a"x || log~makeString("L", "0a"x)

/* ------------------------------------------------------------ the visitor */
::class AdWebTools public
::constant module_version "0.1-dev51"
::constant module_lastChanged "2026-12-31"
::method init; expose client table; use strict arg client; table = .directory~new; table["invoke-webrequest"] = "uri usedefaultcredentials! usebasicparsing! outfile method"
::method cmdlets; expose table; return table
::method natives; return ""
::method unmodelled
  use strict arg name
  return "credential headers body contenttype websession sessionvariable useragent timeoutsec maximumredirection proxy certificate infile passthru authentication allowunencryptedauthentication skiphttperrorcheck"
::method display; return .nil
::method text; return .nil
::method run
  expose client
  use strict arg shell, name, b
  uri = shell~p(b, "uri", 1); if uri == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Uri.")
  uri = shell~str(uri); old = shell~pc~dialect == "ps51"; verb = shell~p(b, "method"); if verb == .nil then verb = "GET"; else verb = shell~str(verb)~upper
  if uri~caselessPos("https:") = 1 then shell~nm("https")
  if uri~caselessPos("http://") = 1 then uri = uri~substr(8); else if uri~pos("://") > 0 then shell~nm("the address" uri)
  parse var uri host "/" path; path = "/"path; parse var host host ":" port; if port = "" then port = 80
  ip = host; full = host~lower
  if host~verify("0123456789.") > 0 then do
    if full~pos(".") = 0 then full = full"."client~dnsName
    if full = "localhost."client~dnsName then do; full = client~computer~lower"."client~dnsName; ip = client~net~endpoint~ipAddress; end
    else do; ip = client~net~lookup(full); if ip~isA(.Array) then ip = ip[1]; else do; if old then shell~perr("The remote name could not be resolved: '"host"'"); shell~perr("No such host is known. ("host":"port")"); end; end
  end
  r = self~get(verb, ip, port, host, path, "")
  if r~isA(.Directory), shell~has(b, "usedefaultcredentials") then if r["code"] = 401, r["head"]~caselessPos("WWW-Authenticate: Negotiate") > 0 then do
    token = .AdNegotiate~token(client, .array~of("HTTP/"full, full~makeArray(".")[1]), full, ip)
    if token~word(1) <> "ANON" then r = self~get(verb, ip, port, host, path, token)
  end
  if r~isA(.String) then do
    if old then shell~perr("Unable to connect to the remote server")
    if r = "REFUSED" then shell~perr("No connection could be made because the target machine actively refused it. ("host":"port")")
    shell~perr("A connection attempt failed because the connected party did not properly respond after a period of time, or established connection failed because connected host has failed to respond. ("host":"port")")
  end
  if r["code"] >= 400 then do; if old then shell~perr("The remote server returned an error: ("r["code"]")" r["reason"]"."); shell~perr("Response status code does not indicate success:" r["code"] "("r["reason"]")."); end
  f = shell~p(b, "outfile"); if f \== .nil then do; shell~pc~file(shell~str(f), r["body"]); return .array~new; end
  o = .PsObj~new("custom"); o~set("StatusCode", .PsN~new(r["code"])); o~set("StatusDescription", r["reason"]); o~set("Content", r["body"]); o~set("RawContent", r["head"] || r["body"]); o~set("RawContentLength", .PsN~new(r["body"]~length))
  return .array~of(o)
/* one request: a directory, or why there was no answer */
::method get private
  expose client
  use strict arg verb, ip, port, host, path, token
  s = client~net~open(ip, port); if s~isA(.String) then return s
  if port <> 80 then host = host":"port
  t = verb path~changeStr(" ", "%20") "HTTP/1.1" || "0d0a"x || "Host:" host || "0d0a"x; if token <> "" then t = t || "Authorization: Negotiate" token~encodeBase64 || "0d0a"x
  s~conn~send(t || "Connection: close" || "0d0a0d0a"x)
  head = s~upTo("0d0a0d0a"x); if head == .nil then do; s~close; return "SILENT"; end
  r = .directory~new; r["head"] = head; parse var head . code reason ("0d0a"x); r["code"] = code; r["reason"] = reason; n = 0
  do l over head~makeArray("0d0a"x); parse var l k ":" v; if k~caselessEquals("Content-Length") then n = v~strip; end
  body = s~exactly(n); s~close; if body == .nil then return "SILENT"
  r["body"] = body; return r

/* ------------------------------------------------------------ the machine */
::class AdWebSwitch public subclass PsObj
::constant module_version "0.1-dev51"
::constant module_lastChanged "2026-12-31"
::method init; expose owner; use strict arg owner; self~init:super("service"); self~set("Name", "W3SVC"); self~set("DisplayName", "World Wide Web Publishing Service"); self~set:super("Status", "Stopped"); self~set("StartType", "Automatic")
::method set
  expose owner
  use strict arg k, v
  if \k~caselessEquals("Status") then do; self~set:super(k, v); return; end
  self~set:super(k, owner~switched(v = "Running"))

::class CageWebServer public subclass CageAdPc
::constant module_version "0.1-dev51"
::constant module_lastChanged "2026-12-31"
::attribute service get
::method init
  expose service dark machine
  use strict arg cage, name, mac, ip, vlan, words
  o = .directory~new; parse var words dom words; rest = words
  do n over .array~of("pages", "account", "password")
    at = rest~lower~wordPos(n); if at = 0 then iterate; if at = rest~words then raise syntax 93.900 array("virtual AD:" name":" n "needs a value")
    o[n] = rest~word(at + 1); rest = rest~delWord(at, 2)
  end
  if rest~caselessPos("Windows") = 0 then do; f = rest~caselessPos("Folder "); w = "Windows Server 2022 with Windows PowerShell 5.1."; if f = 0 then rest = rest w; else rest = rest~left(f - 1) || w rest~substr(f); end
  dark = .true; self~init:super(cage, name, mac, ip, vlan, dom rest); machine = self~machine; pc = machine~world
  service = .AdWebService~new(self~client, self~nic, pc); pc~mkdir(service~HOME)
  if o~hasIndex("pages") then do
    folder = o["pages"]~strip("T", "/"); if \SysIsFileDirectory(folder) then raise syntax 93.900 array("virtual AD: there is no folder" folder)
    call SysFileTree folder"/*", "t.", "FOS"; base = qualify(folder)
    do i = 1 to t.0; s = .stream~new(t.i); data = ""; if s~chars > 0 then data = s~charIn(1, s~chars); s~close; pc~file(service~HOME || t.i~substr(base~length + 1)~translate("\", "/"), data); end
  end
  if o~hasIndex("account") then do; p = ""; if o~hasIndex("password") then p = o["password"]; service~runAs(o["account"], p); end
  pc~services["w3svc"] = .AdWebSwitch~new(self); machine~powershell~addModule(.AdAppCmd~new(self~client, service))
::method about; return "web server of a domain"
::method ready
  expose dark machine
  self~ready:super; dark = .false; machine~world~services["w3svc"]~set("Status", "Running"); self~lab~close
::method switched
  expose service dark
  use strict arg on
  if dark | \var("service") then return "Stopped"
  if \on then do; service~stop; return "Stopped"; end
  if service~running then service~stop                                      /* Restart-Service */
  service~start; return "Running"
::method power
  expose service dark wake
  use strict arg on
  if \on then do; service~stop; dark = .true; self~machine~world~services["w3svc"]~set("Status", "Stopped"); self~power:super(on); return; end
  self~power:super(on); wake = .true
::method gatewayIs
  expose dark wake
  use strict arg g
  self~gatewayIs:super(g); if \var("wake") then return
  drop wake; dark = .false; s = self~machine~world~services["w3svc"]; if s~get("StartType") = "Automatic" then s~set("Status", "Running"); self~lab~close
::method do
  expose service
  use strict arg line
  if line~strip~caselessEquals("weblog") then return service~log~makeString("L", "0a"x)
  return self~do:super(line)
::method holds; expose service; return self~holds:super || "0a"x || service~string

/* appcmd: as whom the application pool runs */
::class AdAppCmd public
::constant module_version "0.1-dev51"
::constant module_lastChanged "2026-12-31"
::method init; expose client service none; use strict arg client, service; none = .directory~new
::method cmdlets; expose none; return none
::method natives; return "appcmd"
::method display; return .nil
::method text; return .nil
::method runNative
  expose client service
  use strict arg shell, exe, words
  if words~items < 2 then shell~nm("appcmd without a verb and an object")
  verb = words[1]~lower; shell~exitOf(0); if wordpos(words[2]~lower, "apppool apppools") = 0 then shell~nm("appcmd" words[1] words[2])
  if client~local~rules <> "" then do; shell~exitOf(5); return .array~of("ERROR ( message:Configuration error", "Description: Cannot read configuration file due to insufficient permissions", ". )"); end
  if verb = "list" then do
    if words~items > 2 then shell~nm("appcmd list apppool" words[3]); state = "Stopped"; if service~running then state = "Started"
    return .array~of('APPPOOL "DefaultAppPool" (MgdVersion:v4.0,MgdMode:Integrated,state:'state')')
  end
  if verb <> "set" then shell~nm("appcmd" words[1])
  at = 3; pool = ""; if words~items > 2 then if words[3]~left(1) <> "/" then do; pool = words[3]; at = 4; end
  if pool~caselessPos("/apppool.name:") = 1 then pool = pool~substr(15)
  if \pool~caselessEquals("DefaultAppPool") then do; shell~exitOf(50); return .array~of('ERROR ( message:Cannot find APPPOOL object with identifier "'pool'". )'); end
  type = ""; who = ""; password = ""
  do i = at to words~items
    parse value words[i] with k ":" v; k = k~lower
    select
      when k = "/processmodel.identitytype" then type = v
      when k = "/processmodel.username" then who = v
      when k = "/processmodel.password" then password = v
      otherwise shell~nm("appcmd set apppool" words[i])
    end
  end
  if type~caselessEquals("ApplicationPoolIdentity") then who = ""
  else if \type~caselessEquals("SpecificUser") | who = "" then shell~nm("appcmd set apppool with identityType" type "and userName '"who"'")
  /* the password is not tried here: that comes when the pool starts */
  service~runAs(who, password); return .array~of('APPPOOL object "DefaultAppPool" changed')
