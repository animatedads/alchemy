/* CageHttp.cls -- web servers and web clients of the machines: real HTTP, as bytes over the card, the switch and the router.
 * Architecture: Tom Dyer ("we need people to be able to set up an infrastructure, build and test using our tools", 1 January 2027).
 * Code: Claude (Opus 5.6), 2027-01-01, lane steel-cage-machines. Asked for by lane steel-cage (REQ-00018805).
 *
 *   CageHttpServer   python3 -m http.server: the files of a folder of the machine. Compared with Python 3.13's own server.
 *   CageNginx        nginx as Debian installs it. Its pages are from general knowledge; no nginx was there to compare.
 *   CageHttpClient   one request and its answer, for curl and wget.
 * A machine whose clock nobody has set leaves out the fields Date, Last-Modified and ETag, and a log line says "no clock" where the time is.
 * This file needs the switch only.
 */

::requires "CageUnits.cls"
::class CageHttpServer public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-01"
::attribute port get
::attribute root get
::attribute name get           /* what ss and netstat show */
::attribute running get

::method init
  expose machine port root name log running waiting version
  use strict arg machine, port, root, log, name = "python3", version = ""     /* log: answers write(text) */
  running = .false; waiting = .identityTable~new

/* -> "" or why not: "used" */
::method start
  expose machine port name running
  h = machine~host
  if h~listeners~hasIndex(port) then return "used"
  ignore = h~listen(port, self)
  do s over h~services~allItems; if s["port"] = port, h~serviceActive(s) then s["name"] = name; end        /* what ss shows */
  running = .true
  return ""
::method stop
  expose machine port running
  if \running then return
  running = .false
  ignore = machine~host~unlisten(port)
/* the process was ended: what CmdKill asks for */
::method end
  self~stop

/* ---- the listener of the card */
::method onConnect
  expose waiting
  use arg conn
  waiting[conn] = ""
  return "ok"
::method onPeerClose
  expose waiting machine
  use arg conn
  waiting~remove(conn); self~shut(conn)
  return "ok"
::method onClose
  expose waiting
  use arg conn
  waiting~remove(conn)
  return "ok"
::method onData
  expose waiting machine
  use arg conn, bytes
  if \waiting~hasIndex(conn) then return "ok"
  waiting[conn] = waiting[conn] || bytes
  do forever
    t = waiting[conn]; k = t~pos("0d0a0d0a"x)
    if k = 0 then return "ok"
    parse value t~left(k - 1) with first "0d0a"x fields
    f = .directory~new
    do l over fields~makeArray("0d0a"x); parse var l n ":" v; f[n~strip~lower] = v~strip; end
    n = 0; if f~hasIndex("content-length") then n = f["content-length"]
    if \datatype(n, "W") then n = 0
    if t~length < k + 3 + n then return "ok"
    body = t~substr(k + 4, n); waiting[conn] = t~substr(k + 4 + n)
    parse var first method target proto .
    d = .directory~new; d["method"] = method; d["target"] = target; d["proto"] = proto; d["fields"] = f; d["body"] = body; d["from"] = conn~remoteIp
    r = self~answer(d)
    head = self~protocol r["status"] r["reason"] || "0d0a"x
    do x over r["fields"]; head = head || x || "0d0a"x; end
    out = head || "0d0a"x; if method \== "HEAD" then out = out || r["body"]
    self~put(conn, out)
    if r["close"] then do; waiting~remove(conn); self~shut(conn); return "ok"; end
  end

/* to a client on another machine by the card; to one on this machine at once: the wire has no loopback */
::method put private
  expose machine
  use strict arg conn, bytes
  if conn~isA(.CageLoop) then conn~box~onData(conn, bytes); else ignore = machine~host~tcpSendData(conn, bytes)
::method shut private
  expose machine
  use strict arg conn
  if conn~isA(.CageLoop) then conn~box~onPeerClose; else ignore = machine~host~tcpClose(conn)

::method protocol; return "HTTP/1.0"

/* ---- what is answered */
::method answer
  expose machine root log
  use strict arg d
  path = d["target"]; parse var path path "?" .; parse var path path "#" .
  if path~left(2) == "//" then path = "/" || path~strip("L", "/")
  line = '"' || d["method"] d["target"] d["proto"] || '"'
  if wordpos(d["method"], "GET HEAD") = 0 then return self~failure(d, line, 501, "Unsupported method ('" || d["method"] || "')", "Server does not support this operation")
  full = self~fileOf(path); w = machine~world; n = w~node(full)
  if n \== .nil then if n["type"] == "d" then do
    if path~right(1) \== "/" then return self~made(d, line, 301, "Moved Permanently", .array~of("Location:" path || "/", "Content-Length: 0"), "")
    do i over .array~of("index.html", "index.htm")
      x = w~node(full~strip("T", "/") || "/" || i)
      if x \== .nil then if x["type"] \== "d" then return self~fileAnswer(d, line, i, x)
    end
    return self~listing(d, line, path, full)
  end
  if n == .nil | path~right(1) == "/" then return self~failure(d, line, 404, "File not found", "Nothing matches the given URI")
  return self~fileAnswer(d, line, full, n)

::method fileAnswer
  expose machine
  use strict arg d, line, name, node
  return self~made(d, line, 200, "OK", .array~of("Content-type:" self~typeOf(name), "Content-Length:" node["data"]~length)~~appendAll(.CageMoment~changed(machine~world, node)), node["data"])

/* the folder of the server and the path of the request; .. does not lead out of it */
::method fileOf
  expose root
  use strict arg path
  parts = .array~new
  do p over self~plain(path)~makeArray("/")
    if p == "" | p == "." then iterate
    if p == ".." then do; if parts~items > 0 then parts~delete(parts~items); iterate; end
    parts~append(p)
  end
  return root~strip("T", "/") || "/" || parts~makeString("L", "/")

::method plain                            /* %20 and its like */
  use strict arg t
  out = ""
  do while t \== ""
    k = t~pos("%"); if k = 0 then return out || t
    out = out || t~left(k - 1); h = t~substr(k + 1, 2)
    if h~length = 2, datatype(h, "X"), h~pos(" ") = 0 then do; out = out || x2c(h); t = t~substr(k + 3); end
    else do; out = out || "%"; t = t~substr(k + 1); end
  end
  return out

::method made
  expose machine log version
  use strict arg d, line, status, reason, fields, body
  r = .directory~new; r["status"] = status; r["reason"] = reason; r["body"] = body; r["close"] = .true
  server = "SimpleHTTP/0.6"; if version \== "" then server = server "Python/" || version
  r["fields"] = .array~of("Server:" server)~~appendAll(.CageMoment~date(machine~world))~~appendAll(fields)
  log~write(d["from"] "- - [" || .CageMoment~of(machine~world, "%d/%b/%Y %H:%M:%S", "no clock") || "]" line status "-" || "0a"x)
  return r

::method failure
  expose machine log
  use strict arg d, line, status, reason, explained
  log~write(d["from"] "- - [" || .CageMoment~of(machine~world, "%d/%b/%Y %H:%M:%S", "no clock") || "] code" status || ", message" reason || "0a"x)
  nl = "0a"x
  body = "<!DOCTYPE HTML>" || nl || '<html lang="en">' || nl || "    <head>" || nl || '        <meta charset="utf-8">' || nl || "        <title>Error response</title>" || nl || "    </head>" || nl || -
         "    <body>" || nl || "        <h1>Error response</h1>" || nl || "        <p>Error code:" status || "</p>" || nl || "        <p>Message:" self~html(reason) || ".</p>" || nl || -
         "        <p>Error code explanation:" status "-" explained || ".</p>" || nl || "    </body>" || nl || "</html>" || nl
  return self~made(d, line, status, reason, .array~of("Connection: close", "Content-Type: text/html;charset=utf-8", "Content-Length:" body~length), body)

::method listing
  expose machine
  use strict arg d, line, path, full
  nl = "0a"x; title = "Directory listing for" self~html(self~plain(path)); w = machine~world
  body = "<!DOCTYPE HTML>" || nl || '<html lang="en">' || nl || "<head>" || nl || '<meta charset="utf-8">' || nl || "<title>" || title || "</title>" || nl || "</head>" || nl || -
         "<body>" || nl || "<h1>" || title || "</h1>" || nl || "<hr>" || nl || "<ul>" || nl
  names = .array~new; do n over w~children(full); names~append(n~lower || "00"x || n); end
  do key over names~sort
    n = key~substr(key~pos("00"x) + 1); node = w~node(full~strip("T", "/") || "/" || n); mark = ""
    if node \== .nil then if node["type"] == "d" then mark = "/"
    body = body || '<li><a href="' || self~quoted(n) || mark || '">' || self~html(n) || mark || "</a></li>" || nl
  end
  body = body || "</ul>" || nl || "<hr>" || nl || "</body>" || nl || "</html>" || nl
  return self~made(d, line, 200, "OK", .array~of("Content-type: text/html; charset=utf-8", "Content-Length:" body~length), body)

::method html
  use strict arg t
  return t~changeStr("&", "&amp;")~changeStr("<", "&lt;")~changeStr(">", "&gt;")
::method quoted
  use strict arg t
  out = ""
  do c over t~makeArray("")
    if datatype(c, "A") | pos(c, "_.-~/") > 0 then out = out || c; else out = out || "%" || c~c2x
  end
  return out

::method typeOf
  use strict arg name
  e = ""; k = name~lastPos("."); if k > 0, name~pos("/", k) = 0 then e = name~substr(k + 1)~lower
  types = "html=text/html htm=text/html txt=text/plain css=text/css js=text/javascript json=application/json png=image/png jpg=image/jpeg jpeg=image/jpeg gif=image/gif svg=image/svg+xml" -
          "ico=image/vnd.microsoft.icon xml=text/xml csv=text/csv pdf=application/pdf zip=application/zip tar=application/x-tar gz=application/gzip c=text/plain h=text/plain py=text/x-python sh=application/x-sh"
  do t over types~makeArray(" "); if t~abbrev(e || "="), e \== "" then return t~substr(e~length + 2); end
  return "application/octet-stream"

/* ------------------------------------------------------------------ nginx */
/* One server block: listen, root, index, server_name, location / with try_files. Every other directive is named and nginx does
   not start. Requests are written to /var/log/nginx/access.log of the machine. */
::class CageNginx public subclass CageHttpServer
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-01"
::constant conf "/etc/nginx/sites-enabled/default"
::attribute index

::method init
  expose machine version
  use strict arg machine, port, root, index, version
  self~init:super(machine, port, root, .nil, "nginx", version)
  self~index = index
::method protocol; return "HTTP/1.1"

/* the file of the site -> a Directory port, root, index; or why nginx refuses it */
::method read class
  use strict arg text
  d = .directory~new; d["port"] = 80; d["root"] = "/usr/share/nginx/html"; d["index"] = "index.html"
  t = ""
  do l over text~makeArray("0a"x); parse var l l "#" .; t = t l; end
  t = t~changeStr("{", " { ")~changeStr("}", " } ")~changeStr(";", " ; "); words = t~makeArray(" "); deep = 0; cur = .array~new; servers = 0; inLoc = .false
  do w over words
    if w == "" then iterate
    if w == "{" then do
      deep = deep + 1; head = cur~makeString("L", " "); cur = .array~new
      if head == "server", deep = 1 then do; servers = servers + 1; if servers > 1 then return "a second server block"; iterate; end
      if head == "location /", deep = 2 then do; inLoc = .true; iterate; end
      return "the block" head
    end
    if w == "}" then do; deep = deep - 1; if deep < 0 then return "unexpected }"; inLoc = .false; iterate; end
    if w \== ";" then do; cur~append(w); iterate; end
    if cur~items = 0 then iterate
    n = cur[1]; v = ""; if cur~items > 1 then v = cur[2]
    select
      when n == "listen" then do
        if v~left(4) == "[::]" then nop
        else do; p = v~substr(v~lastPos(":") + 1); if \datatype(p, "W") then return "listen" v; d["port"] = p + 0; end
      end
      when n == "root" then d["root"] = v
      when n == "index" then d["index"] = cur~makeString("L", " ")~subword(2)
      when n == "server_name" then nop
      when n == "try_files", cur~makeString("L", " ") == "try_files $uri $uri/ =404" then nop
      otherwise return "the directive" cur~makeString("L", " ")
    end
    cur = .array~new
  end
  if deep \= 0 then return 'unexpected end of file, expecting "}"'
  if servers = 0 then return "a file without a server block"
  return d

::method answer
  expose machine
  use strict arg d
  path = d["target"]; parse var path path "?" .
  if wordpos(d["method"], "GET HEAD") = 0 then return self~page(d, 405, "Not Allowed")
  full = self~fileOf(path); w = machine~world; n = w~node(full)
  if n \== .nil then if n["type"] == "d" then do
    if path~right(1) \== "/" then do
      host = d["fields"]["host"]; if host == .nil then host = machine~host~ipAddress
      return self~page(d, 301, "Moved Permanently", "Location: http://" || host || path || "/")
    end
    do i over self~index~makeArray(" ")
      x = w~node(full~strip("T", "/") || "/" || i)
      if x \== .nil then if x["type"] \== "d" then do; n = x; full = i; leave; end
    end
    if n["type"] == "d" then return self~page(d, 403, "Forbidden")
  end
  else if path~right(1) == "/" then return self~page(d, 404, "Not Found")
  if n == .nil then return self~page(d, 404, "Not Found")
  if n~hasIndex("mode"), n["mode"]~right(1) < 4, n["owner"] \== "www-data" then return self~page(d, 403, "Forbidden")
  return self~sent(d, 200, "OK", .array~of("Content-Type:" self~typeOf(full), "Content-Length:" n["data"]~length)~~appendAll(.CageMoment~changed(w, n, .true))~~append("Accept-Ranges: bytes"), n["data"])

::method typeOf
  use strict arg name
  t = self~typeOf:super(name)
  if t == "text/javascript" then return "application/javascript"
  if wordpos(t, "text/x-python application/x-sh text/csv") > 0 | (name~right(2) == ".c" | name~right(2) == ".h") then return "application/octet-stream"
  return t

::method page
  expose version
  use strict arg d, status, reason, more = ""
  nl = "0d0a"x; who = "nginx"; if version \== "" then who = "nginx/" || version
  body = "<html>" || nl || "<head><title>" || status reason || "</title></head>" || nl || "<body>" || nl || "<center><h1>" || status reason || "</h1></center>" || nl || "<hr><center>" || who || "</center>" || nl || "</body>" || nl || "</html>" || nl
  fields = .array~of("Content-Type: text/html", "Content-Length:" body~length); if more \== "" then fields~append(more)
  return self~sent(d, status, reason, fields, body)

::method sent
  expose machine version
  use strict arg d, status, reason, fields, body
  r = .directory~new; r["status"] = status; r["reason"] = reason; r["body"] = body
  who = "nginx"; if version \== "" then who = "nginx/" || version
  asked = ""; if d["fields"]~hasIndex("connection") then asked = d["fields"]["connection"]~lower
  r["close"] = (asked == "close") | (d["proto"] == "HTTP/1.0" & asked \== "keep-alive")
  r["fields"] = .array~of("Server:" who)~~appendAll(.CageMoment~date(machine~world))~~appendAll(fields)
  if r["close"] then r["fields"]~append("Connection: close"); else r["fields"]~append("Connection: keep-alive")
  ref = d["fields"]["referer"]; if ref == .nil then ref = "-"
  ua = d["fields"]["user-agent"]; if ua == .nil then ua = "-"
  size = body~length; if d["method"] == "HEAD" then size = 0
  w = machine~world; n = w~node("/var/log/nginx/access.log")
  if n \== .nil then n["data"] = n["data"] || d["from"] '- - [' || .CageMoment~of(w, "%d/%b/%Y:%H:%M:%S +0000", "no clock") || '] "' || d["method"] d["target"] d["proto"] || '"' status size '"' || ref || '" "' || ua || '"' || "0a"x
  return r

/* nginx as a package, a unit and a command of a Debian or Ubuntu machine: what LinuxNet asks */
::class CageNginxUnit public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-01"
::constant conf "/etc/nginx/sites-available/default"
::method init
  expose machine server
  use strict arg machine
  server = .nil

::method installed
  expose machine
  w = machine~world; if wordpos(w~distro, "debian ubuntu") = 0 then return .false
  if w~packages == .nil then return .false
  return w~packages~isInstalled("nginx")

::method version private
  expose machine
  parse value machine~world~packages~catalogue~version("nginx") with v "-" .
  return v~substr(v~pos(":") + 1)

/* after apt-get: the package brings its folders, its unit and, on Debian, the running server */
::method packagesChanged
  expose machine server
  w = machine~world; unit = "nginx.service"
  if self~installed then do
    if w~services~hasIndex(unit) then return
    nl = "0a"x
    self~put("/var/www/html/index.nginx-debian.html", "<!DOCTYPE html>" || nl || "<html>" || nl || "<head><title>Welcome to nginx!</title></head>" || nl || "<body>" || nl || "<h1>Welcome to nginx!</h1>" || nl || "</body>" || nl || "</html>" || nl)
    self~put(self~conf, "server {" || nl || "        listen 80 default_server;" || nl || "        listen [::]:80 default_server;" || nl || nl || "        root /var/www/html;" || nl || nl || -
             "        index index.html index.htm index.nginx-debian.html;" || nl || nl || "        server_name _;" || nl || nl || "        location / {" || nl || "                try_files $uri $uri/ =404;" || nl || "        }" || nl || "}" || nl)
    if \w~exists("/etc/nginx/sites-enabled/default") then do; n = w~link("/etc/nginx/sites-enabled/default", self~conf); n["owner"] = "root"; n["group"] = "root"; end
    do f over .array~of("access", "error"); self~put("/var/log/nginx/" || f || ".log", "", "www-data", "adm"); end
    d = .CageUnits~bring(w, unit, "[Unit]" || nl || "Description=A high performance web server and a reverse proxy server" || nl || "After=network-online.target" || nl || nl || "[Service]" || nl || "Type=forking" || nl || "PIDFile=/run/nginx.pid" || nl || -
             "ExecStart=/usr/sbin/nginx -g 'daemon on; master_process on;'" || nl || "ExecReload=/usr/sbin/nginx -g 'daemon on; master_process on;' -s reload" || nl || nl || "[Install]" || nl || "WantedBy=multi-user.target" || nl)
    .CageUnits~say(d, "systemd[1]", "Started" .CageUnits~title(d, unit) || ".")
    if self~begin \== "" then d["active"] = "failed"
  end
  else do
    if server \== .nil then do; server~stop; server = .nil; end
    .CageUnits~take(w, unit)
  end

::method put private
  expose machine
  use strict arg path, text, owner = "root", group = "root"
  w = machine~world; if w~exists(path) then return
  n = w~file(path, text); n["owner"] = owner; n["group"] = group; if group == "adm" then n["mode"] = "0640"          /* the logs, as Debian has them */

/* -> "" or why it does not run */
::method begin private
  expose machine server
  c = self~site; if c~isA(.String) then return c
  new = .CageNginx~new(machine, c["port"], c["root"], c["index"], self~version)
  if server \== .nil then server~stop
  why = new~start
  if why \== "" then do; server = .nil; return "bind() to 0.0.0.0:" || c["port"] "failed (98: Address already in use)"; end
  server = new
  return ""
::method site private
  expose machine
  n = machine~world~node("/etc/nginx/sites-enabled/default")
  if n == .nil then return "no site in /etc/nginx/sites-enabled: a server without one"
  return .CageNginx~read(n["data"])

::method unitChanged
  expose machine server
  use strict arg io, verb
  u = machine~world~services["nginx.service"]; t = .CageUnits~title(u, "nginx.service")
  if wordpos(verb, "stop kill restart") > 0, server \== .nil then do; .CageUnits~say(u, "systemd[1]", "Stopping" t || "..."); .CageUnits~say(u, "systemd[1]", "nginx.service: Deactivated successfully."); .CageUnits~say(u, "systemd[1]", "Stopped" t || "."); end
  if wordpos(verb, "stop kill") > 0 then do; if server \== .nil then server~stop; server = .nil; return 0; end
  if verb == "start", server \== .nil then return 0
  if verb == "reload" then do
    if server == .nil then do; u["active"] = "inactive"; io[2]~write("nginx.service is not active, cannot reload." || "0a"x); return 1; end
    why = self~site; if \why~isA(.String) then why = ""
  end
  if verb == "restart", server \== .nil then do; server~stop; server = .nil; end
  if verb \== "reload" | why == "" then why = self~begin
  if why == "" then do; if verb \== "reload" then .CageUnits~say(u, "systemd[1]", "Started" t || "."); else .CageUnits~say(u, "systemd[1]", "Reloaded" t || "."); return 0; end
  .CageUnits~say(u, "nginx[" || .CageUnits~nextPid(machine~world) || "]", "nginx: [emerg]" why); if verb \== "reload" then do; .CageUnits~say(u, "systemd[1]", "nginx.service: Control process exited, code=exited, status=1/FAILURE"); .CageUnits~say(u, "systemd[1]", "nginx.service: Failed with result 'exit-code'."); .CageUnits~say(u, "systemd[1]", "Failed to start" t || "."); end
  if verb \== "reload" then u["active"] = "failed"
  self~complain(why)
  io[2]~write("Job for nginx.service failed because the control process exited with error code." || "0a"x || 'See "systemctl status nginx.service" and "journalctl -xeu nginx.service" for details.' || "0a"x)
  return 1

::method complain private
  expose machine
  use strict arg why
  n = machine~world~node("/var/log/nginx/error.log"); if n \== .nil then n["data"] = n["data"] || .CageMoment~of(machine~world, "%Y/%m/%d %H:%M:%S", "[no clock]") "[emerg]" why || "0a"x

/* power: what ran is gone; what is enabled comes up again */
::method powerLost
  expose server
  if server \== .nil then server~stop
  server = .nil
::method powerBack
  expose machine
  u = machine~world~services~at("nginx.service"); if u == .nil then return
  u["active"] = "inactive"; if u["enabled"] == "enabled" then do; u["active"] = "active"; if self~begin \== "" then u["active"] = "failed"; end

/* the command nginx: -t, -v, -s reload|stop|quit, and alone it starts the server */
::method command
  expose machine server
  use strict arg door, exec, argv, io
  nl = "0a"x; u = machine~world~services["nginx.service"]; a = argv~makeString("L", " ")~subword(2)
  select
    when a == "-v" then do; io[2]~write("nginx version: nginx/" || self~version || nl); return 0; end
    when a == "-t" then do
      c = self~site
      if c~isA(.String) then do; io[2]~write("nginx: [emerg]" c "is not known to this model, or wrong, in /etc/nginx/sites-enabled/default" || nl || "nginx: configuration file /etc/nginx/nginx.conf test failed" || nl); return 1; end
      io[2]~write("nginx: the configuration file /etc/nginx/nginx.conf syntax is ok" || nl || "nginx: configuration file /etc/nginx/nginx.conf test is successful" || nl); return 0
    end
    when a == "-s reload" then return self~unitChanged(io, "reload")
    when a == "-s stop" | a == "-s quit" then do; u["active"] = "inactive"; return self~unitChanged(io, "stop"); end
    when a == "" then do; u["active"] = "active"; return self~unitChanged(io, "start"); end
    otherwise return door~refuse(exec, argv, io)
  end

/* ------------------------------------------------------------------ the client */
::class CageHttpClient public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-01"
::attribute why                /* "" or: name, connect (refused), nobody (no answer), empty, silent */

::method init
  expose machine
  use strict arg machine
  self~why = ""

/* -> a Directory status, reason, head (the lines), fields, body; or .nil, and why says it */
::method request
  expose machine
  use strict arg method, name, port, target, fields, body = ""
  host = machine~host; self~why = ""
  ip = cageHttpAddress(host, name)
  if ip == "" then do; self~why = "name"; return .nil; end
  box = .CageHttpBox~new
  t = method target "HTTP/1.1" || "0d0a"x
  do f over fields; t = t || f || "0d0a"x; end
  if ip == host~ipAddress then do                            /* to a server of this file on the machine itself */
    h = host~listeners~at(port); if h == .nil then do; self~why = "connect"; return .nil; end
    if h~isA(.CageHttpServer) then do
      from = ip; if name~lower == "localhost" | name~left(4) == "127." then from = "127.0.0.1"
      conn = .CageLoop~new(from, box); h~onConnect(conn); h~onData(conn, t || "0d0a"x || body)
      if box~data == "" then do; self~why = "empty"; return .nil; end
      return self~parsed(box~data, method)
    end
  end
  conn = host~connect("", ip, port, , box)
  if conn~isA(.String) then do; self~why = "connect"; return .nil; end
  do 25 while conn~state == "SYN-SENT"; ignore = host~advanceTick; end
  if conn~state \== "ESTABLISHED", conn~closeReason \== "reset by peer" then do; self~why = "nobody"; return .nil; end          /* no answer at all: a firewall, an access list, a machine that is off */
  if conn~state \== "ESTABLISHED" then do; self~why = "connect"; return .nil; end
  ignore = host~tcpSendData(conn, t || "0d0a"x || body)
  seen = 0; quiet = 0; cut = .false; cage = .nil
  if host~hasMethod("CAGE") then if host~cage \== .nil then if host~cage~hasMethod("TURN") then cage = host~cage
  do until self~whole(box, method) | box~closed
    ignore = host~advanceTick; if machine~room \== .nil then machine~room~pump
    /* machines of the cage that work by themselves (an AS/400) get their turn, as they would at a prompt */
    if cage \== .nil then ignore = cage~turn
    if box~data~length > seen then do; seen = box~data~length; quiet = 0; iterate; end
    /* the server may work on an activity of its own; the wire may be slow. Ten seconds without a byte: it says nothing */
    quiet = quiet + 1; if quiet > 20 then call SysSleep 0.005
    if quiet > 2000 then do; cut = .true; leave; end
  end
  if conn~state == "ESTABLISHED" | conn~state == "CLOSE-WAIT" then ignore = host~tcpClose(conn)
  do 4; ignore = host~advanceTick; end
  if box~data == "" then do; self~why = "empty"; if cut then self~why = "silent"; return .nil; end
  return self~parsed(box~data, method)

/* text to a port, and what comes back until the other side closes or is silent -> the bytes, or .nil and why */
::method raw
  expose machine
  use strict arg name, port, text
  host = machine~host; self~why = ""; box = .CageHttpBox~new; ip = cageHttpAddress(host, name); if ip == "" then do; self~why = "name"; return .nil; end
  if ip == host~ipAddress then do
    h = host~listeners~at(port); if h == .nil then do; self~why = "connect"; return .nil; end
    if \h~isA(.CageHttpServer), \h~isA(.CageSshGate) then do; self~why = "silent"; return .nil; end
    conn = .CageLoop~new(ip, box); h~onConnect(conn); if text \== "" then h~onData(conn, text); return box~data
  end
  conn = host~connect("", ip, port, , box); if conn~isA(.String) then do; self~why = "nobody"; return .nil; end
  do 25 while conn~state == "SYN-SENT"; ignore = host~advanceTick; end
  if conn~state \== "ESTABLISHED" then do; self~why = "nobody"; if conn~closeReason == "reset by peer" then self~why = "connect"; return .nil; end
  if text \== "" then ignore = host~tcpSendData(conn, text)
  seen = 0; quiet = 0; cage = .nil; if host~hasMethod("CAGE") then if host~cage \== .nil then if host~cage~hasMethod("TURN") then cage = host~cage
  do until box~closed | quiet > 100
    ignore = host~advanceTick; if machine~room \== .nil then machine~room~pump; if cage \== .nil then ignore = cage~turn
    if box~data~length > seen then do; seen = box~data~length; quiet = 0; end; else do; quiet = quiet + 1; if quiet > 20 then call SysSleep 0.005; end
  end
  if conn~state == "ESTABLISHED" | conn~state == "CLOSE-WAIT" then ignore = host~tcpClose(conn)
  do 4; ignore = host~advanceTick; end
  return box~data
::method whole private
  use strict arg box, method
  k = box~data~pos("0d0a0d0a"x); if k = 0 then return .false
  if method == "HEAD" then return .true
  head = box~data~left(k + 1)~lower
  p = head~pos("0d0a"x || "content-length:")
  if p > 0 then do; parse value head~substr(p + 17) with n "0d0a"x; n = n~strip; if datatype(n, "W") then return box~data~length >= k + 3 + n; end
  if head~pos("0d0a"x || "transfer-encoding: chunked") > 0 then return box~data~right(5) == "0" || "0d0a0d0a"x
  st = head~word(2); return st == 204 | st == 304

::method parsed private
  use strict arg data, method
  k = data~pos("0d0a0d0a"x); d = .directory~new
  if k = 0 | \data~abbrev("HTTP/") then do; self~why = "empty"; if data \== "" then self~why = "noHttp"; return .nil; end
  d["head"] = data~left(k - 1)~makeArray("0d0a"x); d["body"] = data~substr(k + 4); d["fields"] = .directory~new
  parse value d["head"][1] with . st reason; d["status"] = st; d["reason"] = reason
  do i = 2 to d["head"]~items; parse value d["head"][i] with n ":" v; d["fields"][n~strip~lower] = v~strip; end
  n = d["fields"]["content-length"]; if n \== .nil then if datatype(n, "W") then d["body"] = d["body"]~left(min(n, d["body"]~length))
  te = d["fields"]["transfer-encoding"]
  if te \== .nil then if te~lower == "chunked" then do
    t = d["body"]; out = .mutableBuffer~new
    do forever
      parse var t size "0d0a"x t; parse var size size ";" .; size = size~strip
      if size == "" | \datatype(size, "X") then leave
      n = x2d(size); if n = 0 then leave
      out~append(t~left(n)); t = t~substr(n + 3)
    end
    d["body"] = out~string
  end
  return d

::class CageLoop                          /* a connection that does not leave the machine */
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-01"
::attribute remoteIp
::attribute box
::attribute appData
::method init; use strict arg ip, box; self~remoteIp = ip; self~box = box; self~appData = .directory~new

::class CageHttpBox
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-01"
::attribute data
::attribute closed
::method init; self~data = ""; self~closed = .false
::method onConnect; return "ok"
::method onData; use arg conn, bytes; self~data = self~data || bytes; return "ok"
::method onPeerClose; self~closed = .true; return "ok"
::method onClose; self~closed = .true; return "ok"

::routine cageHttpAddress
  use strict arg host, name
  if name~lower == "localhost" | name~left(4) == "127." then return host~ipAddress
  ip = host~resolveName(name); if ip~left(1) == "%" then return ""
  return ip

::options digits 20

/* the time in the answers and logs of a server, when the machine has a clock */
::class CageMoment public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-02"
::method of class; use strict arg w, form, without; if \w~clock~runs then return without; return .ShellTime~format(form, w~clock~now)
::method date class; use strict arg w; if \w~clock~runs then return .array~new; return .array~of("Date:" .ShellTime~format("%a, %d %b %Y %T GMT", w~clock~now))
::method changed class
  use strict arg w, n, tag = .false
  if \w~clock~runs then return .array~new; t = w~clock~of(n); out = .array~of("Last-Modified:" .ShellTime~format("%a, %d %b %Y %T GMT", t))
  if tag then out~append('ETag: "' || t~d2x~strip("L", "0")~lower || "-" || n["data"]~length~d2x~lower || '"'); return out
