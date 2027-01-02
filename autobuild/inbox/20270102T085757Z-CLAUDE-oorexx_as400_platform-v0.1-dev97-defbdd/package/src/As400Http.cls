/* As400Http.cls - the HTTP server: STRTCPSVR SERVER(*HTTP) HTTPSVR(name).  Files of the IFS, programs and REXX procedures as CGI.
 * Architecture: Tom Dyer ("aim high").  Code: Claude (Opus 5.6), January 2027.
 * An instance is a member of QUSRSYS/QATMHINSTC, and its configuration is a stream file with Apache's directives, as on IBM i.
 * A directive that is not known here stops the start: nobody is to believe in a protection that is not there. */
::requires "As400Core.cls"
::requires "As400Bytes.cls"
::requires "As400Server.cls"
::requires "As400Ifs.cls"
::requires "As400Types.cls"
::requires "As400Objects.cls"
::requires "As400Characters.cls"
::requires "As400Apis.cls"

/* ---- the instances of this system ---- */
::class As400Web public inherit As400Module
::constant INSTANCES "QATMHINSTC"
::attribute system get
::attribute authenticator get
::attribute adminPort                      /* 2001, as IBM has it; a test takes another one */
::method init
  expose system authenticator
  use strict arg system, authenticator
  self~adminPort = 2001
::method ready                             /* what the product brings with it: made when somebody needs it first */
  expose system
  q = system~qsys
  do x over .array~of("QTMHHTTP HTTP server", "QTMHHTP1 HTTP server CGI"); if q~find(x~word(1), "*USRPRF") == .nil then ignore = system~createUser(x~word(1), x~subWord(2)); end
  l = system~library("QHTTPSVR"); if l == .nil then l = system~createLibrary("QHTTPSVR", "HTTP server")
  if l~find("QHTTPSVR", "*SBSD") == .nil then l~add(.As400Subsystem~new("QHTTPSVR", "HTTP server subsystem"))
  u = system~library("QUSRSYS"); if u~find(self~INSTANCES, "*FILE") \== .nil then return
  j = system~newJob("QHTTPSETUP", "QSECOFR", "BATCH")
  o = j~do("CRTSRCPF QUSRSYS/"self~INSTANCES "TEXT('HTTP server instances')", .false); m = .nil; if \o~ok then m = o~message; else self~create(j, "APACHEDFT", 80)
  self~over(j); if m \== .nil then raise syntax 93.900 array(m)
::method over                              /* a job of ours is gone */
  expose system
  use strict arg j
  j~end; system~jobs~removeItem(j)
::method subsystem
  return self~system~library("QHTTPSVR")~find("QHTTPSVR", "*SBSD")
::method names
  self~ready; return self~system~library("QUSRSYS")~find(self~INSTANCES, "*FILE")~members
::method create                            /* a new instance: the member, the directories, a configuration and a first page */
  expose system
  use strict arg job, name, port, root = ("/www/"name~lower)
  n = as400Name(name, "instance name"); if n == "ADMIN" then call as400Escape "ALC0110", "ADMIN is the name of the administration server."
  if \port~datatype("W") then call as400Escape "ALC0110", "The port is a number from 1 to 65535."; if port < 1 | port > 65535 then call as400Escape "ALC0110", "The port is a number from 1 to 65535."
  root = root~strip("T", "/"); if root~verify(" '""&<>", "M") > 0 | root~left(1) \== "/" then call as400Escape "ALC0110", "The server root is a path that begins with / and has no blanks."
  f = system~library("QUSRSYS")~find(self~INSTANCES, "*FILE"); f~require(job, "*CHANGE"); if f~member(n) \== .nil then call as400Escape "CPF7306", "Member" n "is in" f~qualified "already."
  i = system~streams; at = ""; do p over root~substr(2)~makeArray("/"); at = at"/"p; self~directory(job, at); end; do p over .array~of("conf", "htdocs", "logs"); self~directory(job, root"/"p); end
  c = .array~of("# Configuration originally created for" n, "Listen *:"port, "DocumentRoot" root"/htdocs", "DirectoryIndex index.html", "ServerUserID QTMHHTTP", "CGIConvMode %%EBCDIC/MIXED%%", -
   "CustomLog logs/access_log combined", "ErrorLog logs/error_log", "#ScriptAlias /cgi-bin/ /QSYS.LIB/MYLIB.LIB/", "<Directory />", "  Require all denied", "</Directory>", "<Directory" root"/htdocs>", "  Require all granted", "</Directory>")
  self~file(job, root"/conf/httpd.conf", c~makeString("L", "0A"x)"0A"x)
  if \i~find(root"/htdocs/index.html", job)[2] then self~file(job, root"/htdocs/index.html", '<!DOCTYPE html>'"0A"x'<html lang="en"><meta charset="utf-8"><title>'n'</title><h1>'n'</h1><p>The HTTP server' n 'of' system~name 'works. This page is' root'/htdocs/index.html.</p></html>'"0A"x)
  f~put(n, .array~of("-apache -d" root "-f conf/httpd.conf -AutoStartN"), "TXT", "HTTP server")
::method directory
  use strict arg job, path
  i = self~system~streams; h = i~find(path, job); if h[2] then return; i~makes(h, job)
  if SysMkDir(h[1]) \= 0 then call as400Escape "CPFA0A0", "The directory" path "cannot be made."; i~owned(h, job)
::method file
  use strict arg job, path, bytes
  i = self~system~streams; h = i~find(path, job); if h[2] then i~mine(h, job); else i~makes(h, job); i~keep(h, bytes); if \h[2] then i~owned(h, job)
::method folderOf                          /* an instance -> .Array(server root, configuration) */
  use strict arg name
  l = self~system~library("QUSRSYS")~find(self~INSTANCES, "*FILE")~member(name); if l == .nil then call as400Escape "HTP8008", "HTTP server instance" name "is not defined: there is no such member in QUSRSYS/"self~INSTANCES"."
  t = ""; if l~items > 0 then t = l[1]~space; d = ""; c = "conf/httpd.conf"; do i = 1 to t~words; w = t~word(i); if w == "-d" then d = t~word(i + 1); if w == "-f" then c = t~word(i + 1); end
  if t~word(1)~lower \== "-apache" | d == "" then call as400Escape "HTP8008", "Member" name "of QUSRSYS/"self~INSTANCES "is not as -apache -d /www/NAME -f conf/httpd.conf."
  if c~left(1) \== "/" then c = d~strip("T", "/")"/"c; return .array~of(d~strip("T", "/"), c)
::method keyOf class                       /* the name by which the network knows it */
  use strict arg name
  return "*HTTP/"name~strip("L", "*")
::method prepared                          /* a server for the next start, with the configuration as it is now -> its key */
  expose system authenticator
  use strict arg job, name
  self~ready; n = name~upper; k = self~class~keyOf(n); net = system~network; if net~serving(k) then call as400Escape "HTP8015", "The HTTP server" n~strip("L", "*") "is active already."
  if n == "*ADMIN" | n == "ADMIN" then net~server = .context~package~loadPackage("As400Admin.cls")~findClass("As400AdminServer")~new(self, self~adminPort)
  else do
    w = self~folderOf(n); i = system~streams; h = i~find(w[2], job); if \h[2] then call as400Escape "HTP8009", "The configuration file" w[2] "of" n "is not there."
    net~server = .As400HttpServer~new(self, n, .As400HttpConfig~new(w[1], i~bytesOf(h)))
  end
  return k

/* ---- the configuration ---- */
::class As400HttpConfig public inherit As400Module
::attribute root get
::attribute port get
::attribute documents get
::attribute index get
::attribute ways get                       /* .Array of .Array(SCRIPT or FILE, /url/, real path) in their order */
::attribute user get                       /* whose rights count for files */
::attribute conversion get                 /* EBCDIC, MIXED or BINARY, for what goes in; and out */
::attribute accessLog get
::attribute errorLog get
::attribute values get                     /* SetEnv */
::attribute patience get                   /* seconds */
::attribute name get
/* known to Apache, and without a meaning here: one thread, no modules, nothing that could be wrong by leaving it out */
::constant QUIET "LOADMODULE SERVERROOT SERVERNAME SERVERADMIN USERID KEEPALIVE KEEPALIVETIMEOUT MAXKEEPALIVEREQUESTS THREADSPERCHILD MAXCGIJOBS MAXTHREADEDCGIJOBS MAXPERSISTENTCGI CGIMULTITHREADED CGIRECYCLEPERSIST STARTCGI STARTTHREADEDCGI LOGFORMAT LOGCYCLE LOGMAINT HOTBACKUP TRACEENABLE SERVERSIGNATURE SERVERTOKENS SETENVIF LOGLEVEL DEFAULTNETCCSID DEFAULTFSCCSID"
::method init
  expose root port documents index ways user conversion accessLog errorLog values patience sections name types
  use strict arg root, text
  port = 0; documents = ""; index = .array~of("index.html"); ways = .array~new; user = "QTMHHTTP"; conversion = .array~of("EBCDIC", "MIXED"); accessLog = ""; errorLog = ""; values = .directory~new; patience = 30; sections = .array~new; types = .directory~new; name = ""; at = .nil; n = 0
  do l over text~changeStr("0D"x, "")~makeArray("0A"x)
    n += 1; l = l~translate(" ", "09"x)~strip; if l == "" | l~left(1) == "#" then iterate; w = self~words(l, n); d = w[1]~upper; a = ""; if w~items > 1 then a = w[2]
    if d == "<DIRECTORY" then do
      if at \== .nil then self~wrong(n, "a <Directory> stands within another one"); a = a~strip("T", ">"); if a~left(1) \== "/" | w~items \= 2 | l~right(1) \== ">" then self~wrong(n, "<Directory /path> is wanted"); at = .directory~new; at["PATH"] = a~strip("T", "/"); at["REQUIRE"] = .array~new; sections~append(at); iterate
    end
    if d == "</DIRECTORY>" then do; if at == .nil then self~wrong(n, "</Directory> without its begin"); at = .nil; iterate; end
    if d~left(1) == "<" then self~wrong(n, d "is not modelled: there is <Directory /path>")
    if w~items < 2 then self~wrong(n, w[1] "needs a value")
    if at \== .nil then do; self~within(at, d, w, n); iterate; end
    select case d
      when "LISTEN" then do; if port > 0 then self~wrong(n, "a second Listen: an instance has one port here"); p = a~substr(a~lastPos(":") + 1); if \p~datatype("W") then self~wrong(n, "Listen takes *:PORT"); if p < 1 | p > 65535 then self~wrong(n, "a port is 1 to 65535"); port = p + 0; end
      when "DOCUMENTROOT" then documents = self~path(a, n)
      when "DIRECTORYINDEX" then index = w~section(2)
      when "ALIAS", "SCRIPTALIAS" then do; if w~items \= 3 then self~wrong(n, w[1] "takes /url/ and a path"); if a~left(1) \== "/" then self~wrong(n, "the first value of" w[1] "begins with /"); ways~append(.array~of(word("FILE SCRIPT", 1 + (d == "SCRIPTALIAS")), a, self~path(w[3], n))); end
      when "SERVERUSERID" then user = a~upper
      when "CGICONVMODE" then do; parse upper value a~changeStr("%", "") with i "/" o; if wordPos(i, "EBCDIC MIXED BINARY EBCDIC_JCD") = 0 | wordPos(o, "EBCDIC MIXED BINARY") = 0 then self~wrong(n, "CGIConvMode takes %%EBCDIC/MIXED%%, %%EBCDIC/EBCDIC%%, %%MIXED/MIXED%% or %%BINARY/BINARY%%"); conversion = .array~of(i~left(6)~strip, o); end
      when "CUSTOMLOG" then accessLog = self~path(a, n)
      when "ERRORLOG" then errorLog = self~path(a, n)
      when "SETENV" then do; v = ""; if w~items > 2 then v = w[3]; values[a] = v; end
      when "TIMEOUT" then do; if \a~datatype("W") then self~wrong(n, "Timeout is a number of seconds"); patience = min(max(a, 1), 600); end
      when "ADDTYPE" then do e over w~section(3); types[e~strip("L", ".")~lower] = a; end
      otherwise if wordPos(d, self~QUIET) = 0 then self~wrong(n, "the directive" w[1] "is not known here")
    end
  end
  if at \== .nil then self~wrong(n, "a <Directory> has no end"); if port = 0 then self~wrong(n, "there is no Listen"); if documents == "" & ways~items = 0 then self~wrong(n, "there is no DocumentRoot")
::method wrong private
  use strict arg n, text
  call as400Escape "HTP8010", "Configuration, line" n":" text"."
::method words private                     /* at blanks; what is in quotes is one */
  use strict arg l, n
  out = .array~new
  do while l \== ""
    if l~left(1) == '"' then do; e = l~pos('"', 2); if e = 0 then self~wrong(n, "a quote is not closed"); out~append(l~substr(2, e - 2)); l = l~substr(e + 1)~strip; end
    else do; parse var l w l; out~append(w); l = l~strip; end
  end
  return out
::method path private
  expose root
  use strict arg p, n
  if p~left(1) \== "/" then p = root"/"p; if p~pos("/../") > 0 | p~right(3) == "/.." then self~wrong(n, "a path with .."); return p
::method within private
  use strict arg at, d, w, n
  a = w[2]; rest = w~section(2)~makeString("L", " ")~lower
  select case d
    when "REQUIRE" then do; if wordPos(a~lower, "all user valid-user") = 0 then self~wrong(n, "Require takes all granted, all denied, valid-user, or user and names"); if a~lower == "all" & wordPos(rest, "all") = 0 then nop; if a~lower == "all" then if rest \== "all granted" & rest \== "all denied" then self~wrong(n, "Require all granted, or Require all denied"); at["REQUIRE"]~append(w~section(2)); end
    when "ORDER" then do; r = rest~space(0); if wordPos(r, "allow,deny deny,allow") = 0 then self~wrong(n, "Order takes allow,deny or deny,allow"); at["ORDER"] = r; end
    when "ALLOW", "DENY" then do; if rest \== "from all" then self~wrong(n, w[1] "from all is modelled, and no addresses"); at[d] = .true; end
    when "AUTHTYPE" then if a~lower \== "basic" then self~wrong(n, "AuthType is Basic here"); else at["AUTH"] = .true
    when "AUTHNAME" then at["REALM"] = a
    when "PASSWDFILE" then if a~upper \== "%%SYSTEM%%" then self~wrong(n, "PasswdFile is %%SYSTEM%%: the user profiles")
    when "USERID" then at["USER"] = a~upper
    when "OPTIONS" then do o over w~section(2); o = o~lower; if wordPos(o~strip("L", "+")~strip("L", "-"), "indexes execcgi none all followsymlinks includes includesnoexec multiviews symlinksifownermatch") = 0 then self~wrong(n, "Options has no" o); if o == "indexes" | o == "+indexes" | o == "all" then at["INDEXES"] = .true; if o == "-indexes" | o == "none" then at["INDEXES"] = .false; end
    when "ALLOWOVERRIDE" then if a~lower \== "none" then self~wrong(n, "AllowOverride is None here: there are no .htaccess files")
    otherwise self~wrong(n, "the directive" w[1] "is not known within <Directory>")
  end
::method rulesFor                          /* a real path -> .Directory of what counts there: the shorter paths first, the longer ones over them */
  expose sections
  use strict arg path
  list = .array~new; do s over sections; p = s["PATH"]; if p == "" | path~caselessEquals(p) | path~caselessAbbrev(p"/") then list~append(s); end
  r = .directory~new; r["INDEXES"] = .false; r["ALLOWED"] = .false; r["REQUIRE"] = .array~new; r["REALM"] = "IBM i"
  do while list~items > 0                  /* in the order of their lengths, and of the file */
    k = 1; do i = 2 to list~items; if list[i]["PATH"]~length < list[k]["PATH"]~length then k = i; end; s = list~delete(k)
    do x over .array~of("INDEXES", "REALM", "USER", "AUTH"); if s~hasIndex(x) then r[x] = s[x]; end
    if s~hasIndex("ORDER") | s~hasIndex("ALLOW") | s~hasIndex("DENY") then do; a = s~hasIndex("ALLOW"); d = s~hasIndex("DENY"); o = s["ORDER"]; if o == .nil then o = "deny,allow"; if o == "allow,deny" then r["ALLOWED"] = a & \d; else r["ALLOWED"] = a | \d; end
    if s["REQUIRE"]~items > 0 then do; r["REQUIRE"] = .array~new; do q over s["REQUIRE"]; if q[1]~lower == "all" then r["ALLOWED"] = q[2]~lower == "granted"; else do; r["REQUIRE"]~append(q); r["ALLOWED"] = .true; end; end; end
  end
  return r
::method typeOf
  expose types
  use strict arg path
  e = path~substr(path~lastPos(".") + 1)~lower; if types[e] \== .nil then return types[e]
  return as400WebType(e)
::routine as400WebType public
  use strict arg e
  t = "html text/html;_charset=utf-8 htm text/html;_charset=utf-8 css text/css js text/javascript txt text/plain;_charset=utf-8 csv text/csv;_charset=utf-8 json application/json xml application/xml svg image/svg+xml png image/png jpg image/jpeg jpeg image/jpeg gif image/gif ico image/x-icon pdf application/pdf zip application/zip wasm application/wasm woff2 font/woff2"
  do i = 1 to t~words by 2; if t~word(i) == e then return t~word(i + 1)~translate(" ", "_"); end; return "application/octet-stream"

/* ---- what comes and what goes ---- */
::class As400HttpRequest public
::attribute method
::attribute target                         /* as it was sent */
::attribute path                           /* without %, .. and // */
::attribute query
::attribute version
::attribute headers                        /* name in small letters -> value */
::attribute body
::attribute user                           /* who signed on with it, or "" */
::method init
  self~headers = .directory~new; self~body = ""; self~user = ""; self~query = ""; self~path = "/"; self~target = "/"; self~method = ""; self~version = "HTTP/1.1"
::method header
  use strict arg n
  v = self~headers[n]; if v == .nil then return ""; return v
::method cookie
  use strict arg n
  do c over self~header("cookie")~makeArray(";"); parse value c~strip with k "=" v; if k == n then return v; end; return ""
::method form                              /* the fields of a form, or of the query */
  f = .directory~new; t = self~query; if self~method == "POST" then t = self~body
  do x over t~makeArray("&"); parse var x k "=" v; if k \== "" then f[as400Unescaped(k, .true)~upper] = as400Unescaped(v, .true); end; return f
::routine as400Unescaped public            /* %XX; what is none stays */
  use strict arg t, plus = .false
  if plus then t = t~translate(" ", "+"); out = .MutableBuffer~new; i = 1
  do forever; p = t~pos("%", i); if p = 0 then do; out~append(t~substr(i)); leave; end; out~append(t~substr(i, p - i)); x = t~substr(p + 1, 2); if x~datatype("X") & x~pos(" ") = 0 then do; out~append(x2c(x)); i = p + 3; end; else do; out~append("%"); i = p + 1; end; end
  return out~string
::routine as400UrlText public              /* for a place in a URL */
  use strict arg t
  out = .MutableBuffer~new; do i = 1 to t~length; c = t~subChar(i); if "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.~/"~pos(c) > 0 then out~append(c); else out~append("%"c2x(c)); end; return out~string
::routine as400Html public                 /* text for a page */
  use strict arg t
  return t~string~changeStr("&", "&amp;")~changeStr("<", "&lt;")~changeStr(">", "&gt;")~changeStr('"', "&quot;")~changeStr("'", "&#39;")

::class As400HttpAnswer public
::attribute status
::attribute headers get                    /* .Array of .Array(name, value) */
::attribute body
::method init
  expose headers
  use strict arg status, type = "", body = ""
  self~status = status; headers = .array~new; self~body = body; if type \== "" then self~add("Content-Type", type)
::method add
  expose headers
  use strict arg n, v
  headers~append(.array~of(n, v~string~translate(copies(" ", 32), xrange("00"x, "1F"x)))); return self
::method error class                       /* a page that says no more than the status */
  use strict arg status
  t = self~reason(status); return self~new(status, "text/html; charset=utf-8", '<!DOCTYPE html>'"0A"x'<html lang="en"><meta charset="utf-8"><title>'status t'</title><h1>'t'</h1></html>'"0A"x)
::method reason class
  use strict arg status
  p = ("200 OK|204 No Content|301 Moved Permanently|302 Found|303 See Other|304 Not Modified|400 Bad Request|401 Unauthorized|403 Forbidden|404 Not Found|405 Method Not Allowed|408 Request Timeout|411 Length Required|413 Content Too Large|414 URI Too Long|415 Unsupported Media Type|429 Too Many Requests|431 Request Header Fields Too Large|500 Internal Server Error|501 Not Implemented|503 Service Unavailable|505 HTTP Version Not Supported|")
  parse value "|"p with ("|"status" ") t "|"; if t == "" then return "Status"; return t
::method wire
  expose headers
  use strict arg withBody, close
  nl = "0D0A"x; t = .MutableBuffer~new; t~append("HTTP/1.1 "self~status self~class~reason(self~status) || nl, "Date: "as400HttpDate() || nl, "Server: AlchemyOS4"nl); do h over headers; t~append(h[1]": "h[2] || nl); end
  if self~status \= 304 & self~status \= 204 then t~append("Content-Length: "self~body~length || nl); if close then t~append("Connection: close"nl); t~append(nl); if withBody then t~append(self~body); return t~string
::routine as400HttpDate public             /* RFC 9110: Fri, 01 Jan 2027 09:00:00 GMT; from microseconds of universal time since the year 1 */
  use strict arg u = ""
  numeric digits 20; if u == "" then u = time("F") - time("O"); s = u % 1000000; d = s % 86400; s = s // 86400; parse value date("N", d, "B") with day month year
  return date("W", d, "B")~left(3)"," day~right(2, "0") month year (s % 3600)~right(2, "0") || ":" || (s // 3600 % 60)~right(2, "0") || ":" || (s // 60)~right(2, "0") "GMT"

::class As400HttpPeer public subclass As400Peer
::constant HEADS 16384
::constant BODY 1048576
::attribute sign                           /* the credentials that were right a moment ago, and whose they are */
::attribute signed
::method init
  expose buffer promised
  use strict arg socket, place, from
  self~init:super(socket, place, from); buffer = .MutableBuffer~new; promised = .false; self~sign = ""; self~signed = .nil
::method greeting
  return ""
::method give
  expose buffer
  use strict arg b
  buffer~append(b)
::method promise                           /* was a 100 asked for that did not go out yet? */
  expose promised
  p = promised == "ASKED"; if p then promised = "SENT"; return p
::method request                           /* -> As400HttpRequest, .nil: not all of it is here, or an As400HttpAnswer that refuses it */
  expose buffer promised
  do while buffer~length > 1 & buffer~substr(1, 2) == "0D0A"x; buffer~delete(1, 2); end
  e = buffer~pos("0D0A0D0A"x); if e = 0 then do; if buffer~length > self~HEADS then return .As400HttpAnswer~error(431); return .nil; end; if e > self~HEADS then return .As400HttpAnswer~error(431)
  l = buffer~substr(1, e - 1)~makeArray("0D0A"x); r = .As400HttpRequest~new; parse value l[1] with m t v x; if x \== "" | v == "" | l[1]~words \= 3 | m~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ") > 0 | m == "" then return .As400HttpAnswer~error(400)
  if v \== "HTTP/1.1" & v \== "HTTP/1.0" then return .As400HttpAnswer~error(505); r~method = m; r~version = v; r~target = t; if t~length > 8000 then return .As400HttpAnswer~error(414)
  do i = 2 to l~items
    parse value l[i] with n ":" w; if l[i]~pos(":") = 0 | n == "" | n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_!#$%&'*+.^`|~") > 0 | w~verify("000A0D"x, "M") > 0 then return .As400HttpAnswer~error(400)
    n = n~lower; w = w~strip("B", " " || "09"x); if r~headers~hasIndex(n) then do; if wordPos(n, "content-length host authorization transfer-encoding") > 0 then return .As400HttpAnswer~error(400); w = r~headers[n] || word(", ; ", 1 + (n == "cookie")) w; end; r~headers[n] = w
  end
  if v == "HTTP/1.1" & \r~headers~hasIndex("host") then return .As400HttpAnswer~error(400)
  if r~headers~hasIndex("transfer-encoding") then return .As400HttpAnswer~error(501); n = 0; if r~headers~hasIndex("content-length") then do; n = r~header("content-length"); if n == "" | n~verify("0123456789") > 0 then return .As400HttpAnswer~error(400); if n~length > 9 | n > self~BODY then return .As400HttpAnswer~error(413); n += 0; end
  if buffer~length < e + 3 + n then do; if r~header("expect")~lower == "100-continue" & promised == .false then promised = "ASKED"; return .nil; end
  r~body = buffer~substr(e + 4, n); buffer~delete(1, e + 3 + n); promised = .false
  if t~left(1) \== "/" then do; if t~lower~abbrev("http://") then do; k = t~pos("/", 8); if k = 0 then t = "/"; else t = t~substr(k); end; else return .As400HttpAnswer~error(400); end
  parse var t p "?" q; r~query = q; if p~pos("#") > 0 then return .As400HttpAnswer~error(400); d = as400Unescaped(p); if d~verify(xrange("00"x, "1F"x) || "7F"x || "\", "M") > 0 then return .As400HttpAnswer~error(400)
  out = .array~new; do x over d~makeArray("/"); if x == "" | x == "." then iterate; if x == ".." then do; if out~items = 0 then return .As400HttpAnswer~error(400); out~delete(out~items); iterate; end; out~append(x); end
  d = "/"out~makeString("L", "/") || copies("/", out~items > 0 & (d~right(1) == "/" | d~right(2) == "/." | d~right(3) == "/..")); r~path = d; return r
::method left
  return

/* ---- a server of one instance ---- */
::class As400HttpServer public subclass As400Server
::attribute web get
::attribute instance get
::attribute config get
::attribute job get                        /* under which files are read: as in WRKACTJOB */
::attribute served get                     /* requests */
::constant MOST 60
::method init
  expose web instance config job served
  use strict arg web, instance, config, port = (config~port)
  self~init:super(web~system, web~authenticator, port); job = .nil; served = 0
::method NAME
  expose instance
  return "HTTP server" instance
::method SERVES
  expose instance
  return .As400Web~keyOf(instance)
::method WIREPORT                          /* in the laboratory every port is free */
  return self~port
::method started
  expose job web instance config
  if job \== .nil then return; u = self~system~user(config~user); job = self~system~newJob(instance, u, "BATCH"); web~subsystem~jobs~append(job)
::method closeAll
  expose job web
  self~closeAll:super; if job == .nil then return; j = job; job = .nil; web~subsystem~jobs~removeItem(j); web~over(j)
::method patience
  expose config
  use strict arg p
  if config == .nil then return 60; return config~patience
::method newPeer
  use strict arg socket, place, from
  p = .As400HttpPeer~new(socket, place, from); p~device = "HTTP"; return p
::method drop                              /* browsers come and go all the time: that is no news for the operator */
  use strict arg p, why
  if \self~peers~hasItem(p) then return; self~peers~removeItem(p); ignore = p~socket~close; p~left
::method hear
  expose served
  use strict arg p, from
  b = from~recv(32768); if b == .nil | b == "" then do; self~drop(p, "it hung up"); return; end; p~give(b)
  do forever
    r = p~request; if r == .nil then do; if p~promise then ignore = p~write("HTTP/1.1 100 Continue"||"0D0A0D0A"x); return; end
    served += 1; close = .true; head = .false
    if r~isA(.As400HttpAnswer) then do; a = r; self~noted(p, .nil, a); end
    else do
      close = r~header("connection")~lower~pos("close") > 0 | (r~version == "HTTP/1.0" & r~header("connection")~lower~pos("keep-alive") = 0); head = r~method == "HEAD"
      a = self~answered(p, r); self~noted(p, r, a)
    end
    if p~misses >= 5 then close = .true; if \p~write(a~wire(\head, close)) then do; self~drop(p, "it does not read"); return; end
    if close then do; self~drop(p, "done"); return; end
  end
::method answered private                  /* a defect costs one request, and the page does not say what it was */
  use strict arg p, r
  signal on syntax name broken; return self~answerTo(p, r)
broken:
  m = as400Caught(condition("O")); self~complain(p, r~method r~target":" m~string); return .As400HttpAnswer~error(500)
::method answerTo
  expose config job
  use strict arg p, r
  if wordPos(r~method, "GET HEAD POST PUT DELETE") = 0 then return .As400HttpAnswer~error(501)
  w = self~whereIs(r~path); if w == .nil then return .As400HttpAnswer~error(404); rules = config~rulesFor(w[2]); if \rules["ALLOWED"] then return .As400HttpAnswer~error(403)
  if rules["REQUIRE"]~items > 0 then do
    u = self~signedOn(p, r); yes = .false; if u \== .nil then do q over rules["REQUIRE"]; if q[1]~lower == "valid-user" then yes = .true; else do n over q~section(2); if n~caselessEquals(u~name) then yes = .true; end; end
    if \yes then return .As400HttpAnswer~error(401)~add("WWW-Authenticate", 'Basic realm="'rules["REALM"]~changeStr('"', "'")'", charset="UTF-8"'); r~user = u~name
  end
  who = config~user; if w[1] == "SCRIPT" then who = "QTMHHTP1"; n = rules["USER"]; if n \== .nil then do; if n == "%%CLIENT%%" then do; if r~user \== "" then who = r~user; end; else if n \== "%%SERVER%%" then who = n; end
  if w[1] == "SCRIPT" then do; if w[2]~pos("/webservices/services/") > 0 then return .context~package~loadPackage("As400Rest.cls")~findClass("As400RestCall")~new(self, p, r, w)~answer(who); return .As400Cgi~new(self, p, r, w)~answer(who); end
  if wordPos(r~method, "GET HEAD") = 0 then return .As400HttpAnswer~error(405)~add("Allow", "GET, HEAD")
  j = job; if who \== config~user then j = self~system~newJob(self~instance, who, "BATCH"); a = self~fileOf(r, w[2], rules, j); if j \== job then self~web~over(j); return a
::method signedOn                          /* Basic: the user profile, or .nil */
  use strict arg p, r
  c = r~header("authorization"); if c~word(1)~lower \== "basic" then return .nil; c = c~word(2); if c == p~sign & c \== "" then return p~signed; if c~length > 400 | c~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=") > 0 | c~length // 4 > 0 | c == "" then return .nil
  parse value c~decodeBase64 with u ":" w; u = self~known(p, u~strip, w); if u \== .nil then do; p~sign = c; p~signed = u; end; return u
::method whereIs private                   /* the path of a URL -> .Array(FILE or SCRIPT, real path, the part of the URL that leads to the directory) */
  expose config
  use strict arg path
  do x over config~ways; if path~abbrev(x[2]) then do; if x[2]~right(1) \== "/" & path~length > x[2]~length & path~substr(x[2]~length + 1, 1) \== "/" then iterate; return .array~of(x[1], x[3] || path~substr(x[2]~length + 1), x[2]); end; end
  if config~documents == "" then return .nil; return .array~of("FILE", config~documents~strip("T", "/") || path, "/")
::method fileOf private
  expose config
  use strict arg r, path, rules, j
  i = self~system~streams; signal on syntax name none; h = i~find(path, j); signal off syntax; if \h[2] then return .As400HttpAnswer~error(404)
  if SysIsFileDirectory(h[1]) then do
    if r~path~right(1) \== "/" then return .As400HttpAnswer~error(301)~add("Location", as400UrlText(r~path)"/"); if \i~may(h, j, 1) then return .As400HttpAnswer~error(403); f = .nil
    do n over config~index; x = i~find(path~strip("T", "/")"/"n, j); if x[2] then if SysIsFile(x[1]) then do; f = x; leave; end; end
    if f == .nil then do; if \rules["INDEXES"] | \i~may(h, j, 4) then return .As400HttpAnswer~error(403); return self~listing(r, h); end; h = f
  end
  if \i~may(h, j, 4) then return .As400HttpAnswer~error(403)
  when = as400HttpDate(as400FileTime(h[1]))
  if r~header("if-modified-since") == when then return .As400HttpAnswer~new(304)~add("Last-Modified", when)
  return .As400HttpAnswer~new(200, config~typeOf(h[1]), i~bytesOf(h))~add("Last-Modified", when)~add("X-Content-Type-Options", "nosniff")
none: m = as400Caught(condition("O")); if m~id == "CPFA09C" then return .As400HttpAnswer~error(403); if m~id~left(3) == "CPF" then return .As400HttpAnswer~error(404); if m~id == "ALC0099" then return .As400HttpAnswer~error(403); raise syntax 93.900 array(m)
::method listing private
  use strict arg r, h
  t = "Index of" r~path; out = .array~of('<!DOCTYPE html>', '<html lang="en"><meta charset="utf-8"><title>'as400Html(t)'</title><h1>'as400Html(t)'</h1><ul>'); if r~path \== "/" then out~append('<li><a href="../">../</a></li>')
  do n over self~system~streams~names(h[1]); if SysIsFileDirectory(h[1]"/"n) then n = n"/"; out~append('<li><a href="./'as400UrlText(n)'">'as400Html(n)'</a></li>'); end; out~append('</ul></html>')
  return .As400HttpAnswer~new(200, "text/html; charset=utf-8", out~makeString("L", "0A"x)"0A"x)
/* ---- the logs: stream files, as Apache writes them ---- */
::method noted private
  expose config
  use strict arg p, r, a
  if config == .nil then return; if config~accessLog == "" then return; l = "-"; u = "-"; f = "-"; g = "-"; if r \== .nil then do; l = r~method r~target r~version; if r~user \== "" then u = r~user; f = r~header("referer"); g = r~header("user-agent"); end
  self~logged(config~accessLog, p~from "-" u "["self~stamp"]" self~quoted(l) a~status a~body~length self~quoted(f) self~quoted(g))
::method quoted private
  use strict arg t
  if t == "" then t = "-"; t = t~left(min(t~length, 1000))~changeStr("\", "\\")~changeStr('"', '\"'); if t~verify(xrange("20"x, "7E"x)) > 0 then do; o = ""; do i = 1 to t~length; c = t~subChar(i); if c < " " | c > "~" then c = "\x"c2x(c)~lower; o = o || c; end; t = o; end; return '"'t'"'
::method stamp private
  return date("E")~left(2)"/"date("M")~left(3)"/"date("S")~left(4)":"time("N") "+0000"
::method complain                          /* to the error log; without one to the history */
  expose config
  use strict arg p, text
  text = text~translate(copies(" ", 32), xrange("00"x, "1F"x)); if config \== .nil then if config~errorLog \== "" then do; self~logged(config~errorLog, "["self~stamp"] [error] [client" p~from"]" text); return; end; self~system~record(self~NAME, .As400Message~new("*INFO", "", text))
::method logged private
  expose job
  use strict arg path, line
  if job == .nil then return; signal on syntax name not; i = self~system~streams; h = i~find(path, job); if \h[2] then do; i~keep(h, ""); i~owned(h, job); end; s = .stream~new(h[1]); s~open("write append"); s~lineOut(line); s~close
not: return
::routine as400FileTime                    /* when a file was changed, as as400HttpDate wants it */
  use strict arg path
  return .File~new(path)~lastModified~toUtcTime~fullDate

/* ---- a program of the system that makes the page ---- */
::class As400Cgi public inherit As400Module
::attribute values get                     /* the environment */
::method init
  expose server peer request way values input at out notes
  use strict arg server, peer, request, way
  values = .directory~new; input = request~body; at = 1; out = .MutableBuffer~new; notes = .array~new
::method answer
  expose server peer request way values out notes
  use strict arg who
  if \way[2]~upper~abbrev("/QSYS.LIB/") then return self~pase(who); system = server~system; parts = way[2]~substr(2)~makeArray("/"); none = .As400HttpAnswer~error(404); if parts~items < 3 then return none; if parts[1]~upper \== "QSYS.LIB" | parts[2]~upper~right(4) \== ".LIB" then return none; lib = parts[2]~left(parts[2]~length - 4)~upper; x = parts[3]~upper; used = 3
  system~streams; j = system~newJob(server~instance, who, "BATCH"); server~web~subsystem~jobs~append(j); signal on syntax name refused; o = .nil
  select
    when x~right(4) == ".PGM" then do; n = self~plain(x~left(x~length - 4)); c = "CALL PGM("self~plain(lib)"/"n")"; if as400Found(system, lib, n, "*PGM") == .nil then o = none; end
    when x~right(5) == ".FILE" & parts~items > 3 then do; n = self~plain(x~left(x~length - 5)); m = parts[4]~upper; used = 4; if m~right(4) \== ".MBR" then o = none; else do; m = self~plain(m~left(m~length - 4)); f = as400Found(system, lib, n, "*FILE"); if f == .nil then o = none; else if \f~isA(.As400SourceFile) then o = none; else if f~member(m) == .nil then o = none; c = "STRREXPRC SRCMBR("m") SRCFILE("self~plain(lib)"/"n")"; end; end
    otherwise o = none
  end
  if o \== .nil then do; self~leave(j); return o; end
  rest = ""; do i = used + 1 to parts~items; rest = rest"/"parts[i]; end; if rest \== "" & request~path~right(1) == "/" then rest = rest"/"; self~environment(rest); j~cgi = self; r = j~do(c, .false)
  if r~message == .nil & j~run \== .nil then do; j~stop; why = "the program waits for a person or an entry; a page cannot wait"; end; else if \r~ok then why = r~message~string; else why = ""; j~cgi = .nil; self~leave(j)
  do n over notes; server~complain(peer, "CGI:" n); end; if why \== "" then do; server~complain(peer, request~path":" why); if out~length = 0 then return .As400HttpAnswer~error(self~statusOf(r~message)); end
  return self~page
refused:
  m = as400Caught(condition("O")); j~cgi = .nil; self~leave(j); server~complain(peer, request~path":" m~string); return .As400HttpAnswer~error(self~statusOf(m))
::method pase private                      /* a script or a program in a directory: it runs in PASE, and what it writes is the page as it is */
  expose server peer request way out
  use strict arg who
  system = server~system; i = system~streams; j = system~newJob(server~instance, who, "BATCH"); server~web~subsystem~jobs~append(j); signal on syntax name refused
  at = ""; file = .nil; rest = ""; p = way[2]~makeArray("/"); do k = 2 to p~items; at = at"/"p[k]; h = i~find(at, j); if \h[2] then leave; if SysIsFile(h[1]) then do; file = at; do n = k + 1 to p~items; rest = rest"/"p[n]; end; leave; end; end
  if file == .nil then do; self~leave(j); return .As400HttpAnswer~error(404); end; if rest \== "" & request~path~right(1) == "/" then rest = rest"/"
  if \i~may(h, j, 4) | \i~may(h, j, 1) then call as400Escape "CPFA09C", "Not authorized to" file": a program of the web needs read and execute (chmod 755)."
  self~environment(rest); v = self~values; do n over v~allIndexes; j~environment[n] = v[n]; end; r = system~pase~serve(j, file, request~body); self~leave(j)
  do l over r[2]~makeArray("0A"x); server~complain(peer, "CGI:" l); end; do l over r[4]; server~complain(peer, "CGI:" l); end; if r[3] \= 0 then server~complain(peer, request~path": the program ended with status" r[3]); if r[1] == "" then return .As400HttpAnswer~error(500); out~append(r[1]); return self~page
refused:
  m = as400Caught(condition("O")); self~leave(j); server~complain(peer, request~path":" m~string); s = self~statusOf(m); if m~id == "CPFA09C" then s = 403; return .As400HttpAnswer~error(s)
::method statusOf private                  /* no authority is 403, all else a fault of the program */
  use strict arg m
  if m \== .nil then if wordPos(m~id, "CPF9802 CPF2182 CPF2189") > 0 then return 403; return 500
::method leave private
  expose server
  use strict arg j
  server~web~subsystem~jobs~removeItem(j); server~web~over(j)
::method plain private                     /* a name goes into a command: it is one, or nothing is done */
  use strict arg n
  return as400Name(n, "name")
::method environment private
  expose server peer request way values
  use strict arg rest
  c = server~config; v = values; do n over c~values~allIndexes; v[n] = c~values[n]; end; r = request; v["GATEWAY_INTERFACE"] = "CGI/1.1"; v["SERVER_SOFTWARE"] = "AlchemyOS4"; v["SERVER_PROTOCOL"] = r~version; v["SERVER_PORT"] = server~port; h = r~header("host"); if h~pos(":") > 0 then h = h~left(h~lastPos(":") - 1); v["SERVER_NAME"] = h; v["SERVER_ADDR"] = peer~place
  v["REQUEST_METHOD"] = r~method; v["REQUEST_URI"] = r~target; v["QUERY_STRING"] = r~query; v["PATH_INFO"] = rest; if rest \== "" then v["PATH_TRANSLATED"] = c~documents || rest; v["SCRIPT_NAME"] = r~path~left(r~path~length - rest~length); v["REMOTE_ADDR"] = peer~from; v["DOCUMENT_ROOT"] = c~documents
  if r~user \== "" then do; v["AUTH_TYPE"] = "Basic"; v["REMOTE_USER"] = r~user; end; if r~headers~hasIndex("content-length") then v["CONTENT_LENGTH"] = r~body~length; if r~headers~hasIndex("content-type") then v["CONTENT_TYPE"] = r~header("content-type")
  do n over r~headers~allIndexes; if wordPos(n, "authorization proxy content-length content-type") = 0 then v["HTTP_"n~upper~translate("_", "-")] = r~headers[n]; end      /* HTTP_PROXY would be taken for a setting, and a password is nobody's business */
/* ---- what a program sees of it ---- */
::method value unguarded                   /* "" when there is none */
  expose values
  use strict arg n
  v = values[n~string]; if v == .nil then return ""; return v~string
::method line unguarded                    /* of the standard input, for REXX */
  expose input at
  if at > input~length then return ""; e = input~pos("0A"x, at); if e = 0 then e = input~length + 1; l = input~substr(at, e - at)~strip("T", "0D"x); at = e + 1; return l
::method read                              /* at most so many bytes, in the characters of a program */
  expose input at server
  use strict arg n
  t = input~substr(at, max(0, min(n, input~length - at + 1))); at += t~length; return self~inward(t)
::method conversion unguarded              /* of the input: EBCDIC MIXED BINARY */
  expose server
  return server~config~conversion[1]
::method inward                            /* text of the internet -> what a program gets, by CGIConvMode */
  expose server
  use strict arg t
  select case server~config~conversion[1]
    when "BINARY" then return t
    when "EBCDIC" then do; o = .MutableBuffer~new; i = 1; do forever; p = t~pos("%", i); if p = 0 then do; o~append(t~substr(i)); leave; end; o~append(t~substr(i, p - i)); x = t~substr(p + 1, 2); if x~datatype("X") & x~pos(" ") = 0 & "01234567"~pos(x~left(1)) > 0 then do; o~append("%"as400ToBytes(x2c(x))~c2x); i = p + 3; end; else do; o~append("%"); i = p + 1; end; end; return as400To037(o~string); end
    otherwise return as400To037(t)
  end
::method write                             /* bytes of a program */
  expose out server
  use strict arg b
  if server~config~conversion[2] == "BINARY" then out~append(b); else do; i = 1; do forever; p = b~verify("0D1525"x, "M", i); if p = 0 then do; if i <= b~length then out~append(as400From037(b~substr(i))); leave; end; if p > i then out~append(as400From037(b~substr(i, p - i))); if b~subChar(p) \== "0D"x then out~append("0A"x); i = p + 1; end; end
::method said unguarded                    /* a line of REXX */
  expose out notes
  use strict arg name, text
  if name == "STDERR" then notes~append(text); else out~append(text, "0A"x)
::method page private                      /* headers, an empty line, and the rest */
  expose out request server peer way
  t = out~string; e = t~pos("0A0A"x); k = t~pos("0D0A0D0A"x); w = 2; if k > 0 & (e = 0 | k < e) then do; e = k; w = 4; end; if e = 0 then do; server~complain(peer, request~path": the program wrote no empty line behind its headers"); return .As400HttpAnswer~error(500); end
  a = .As400HttpAnswer~new(200, "", t~substr(e + w)); type = .false; place = ""
  do l over t~left(e - 1)~changeStr("0D"x, "")~makeArray("0A"x)
    parse var l n ":" v; v = v~strip; n = n~strip; if l~pos(":") = 0 | n == "" | n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_") > 0 then do; server~complain(peer, request~path": a header of the program is none:" l~left(80)); return .As400HttpAnswer~error(500); end
    select case n~lower
      when "status" then if v~word(1)~datatype("W") & v~word(1)~length = 3 then a~status = v~word(1)
      when "content-length", "connection", "transfer-encoding", "date", "server" then nop
      otherwise do; if n~lower == "content-type" then type = .true; if n~lower == "location" then place = v; a~add(n, v); end
    end
  end
  if place \== "" & a~status = 200 then a~status = 302; if \type & place == "" then do; server~complain(peer, request~path": the program gave neither Content-Type nor Location"); return .As400HttpAnswer~error(500); end; return a
::routine joined
  use strict arg list, sep
  o = ""; do i = 1 to list~items; if i > 1 then o = o || sep; o = o || list[i]; end; return o
::routine as400Found
  use strict arg system, lib, n, type
  l = system~library(lib); if l == .nil then return .nil; return l~find(n, type)

/* the APIs by which a program without C reads and writes: QtmhGetEnv, QtmhRdStin, QtmhWrStout, QtmhCvtDb (service program QTMHCGI).
 * As procedures: DCL-PR ... EXTPROC('QtmhWrStout').  Parameters and message identifiers after IBM's Web programming. */
::class As400CgiApis public
::method knows class
  use strict arg name
  return wordPos(name, "QtmhGetEnv QtmhRdStin QtmhWrStout QtmhCvtDb QzhbCgiParse") > 0
/* QtmhCvtDb: NAME=value&NAME=value into a record of the file -> .Array(bytes, response code) */
::method converted class private
  use strict arg cgi, file, input
  if cgi == .nil then return .array~of("", -5); mode = cgi~conversion; if mode == "BINARY" then return .array~of("", -6)
  amp = as400To037("&"); eq = as400To037("="); t = input; if cgi~value("REQUEST_METHOD") == "GET" then do; q = t~pos(as400To037("?")); if q > 0 then t = t~substr(q + 1); end
  given = .directory~new; known = .set~new; code = 0; missing = .false; extra = .false; bad = .false
  do x over t~makeArray(amp); k = x~pos(eq); if k = 0 then k = x~length + 1; n = as400From037(self~plainBytes(x~left(k - 1), mode))~strip~upper; if n == "" then iterate; if \given~hasIndex(n) then given[n] = self~plainBytes(x~substr(k + 1), mode); end      /* of two with one name the first */
  out = .MutableBuffer~new; numeric digits 40
  do f over file~definition~fields
    known~put(f~name); v = given[f~name]; if v == .nil then missing = .true
    if f~type == "A" then do; if v == .nil then v = ""; out~append(v~left(f~digits, "40"x)); iterate; end
    if v == .nil then v = 0; else v = as400From037(v)~strip; if \v~datatype("N") then do; bad = .true; v = 0; end; most = 10 ** f~digits; if f~type == "B" & f~decimals = 0 then most = word("32768 2147483648 9223372036854775808", 1 + (f~digits > 4) + (f~digits > 9)); if abs(v) * 10 ** f~decimals >= most then do; bad = .true; v = 0; end
    if f~type == "B" then out~append(as400NumberBytes(v, "B", f~digits, f~decimals, word("2 4 8", 1 + (f~digits > 4) + (f~digits > 9)))); else out~append(as400NumberBytes(v, f~type, f~digits, f~decimals))
  end
  do n over given~allIndexes; if \known~hasIndex(n) then extra = .true; end
  select; when bad then code = -4; when missing & extra then code = -3; when extra then code = -2; when missing then code = -1; otherwise nop; end
  return .array~of(out~string, code)
/* QzhbCgiParse: the flags and the formats of IBM's page (7.3).  -F and -N (code pages of the mode BINARY) are refused */
::method parsed class private
  use strict arg cgi, command, format, room
  w = command~makeArray(" "); do_ = ""; field = ""; sep = .nil; prefix = "FORM_"; count = .false; nth = 0; again = 0; i = 1
  do while i <= w~items
    x = w[i]; i += 1; if x~left(1) \== "-" then self~unclear(x "is no flag"); x = x~substr(2); if x~datatype("W") then do; nth = x; iterate; end; u = x~upper
    select
      when x == "POST" | x == "Post" | x == "P" then do_ = "POST"
      when x == "F" | x == "Fsccsid" | x == "N" | x == "Netccsid" then self~unclear("-" || x "is not modelled")
      when wordPos(u, "K KEYWORDS") > 0 then do_ = "K"
      when wordPos(u, "F FORM") > 0 then do_ = "F"
      when wordPos(u, "R READ") > 0 then do_ = "R"
      when wordPos(u, "I INIT") > 0 then do_ = "I"
      when wordPos(u, "C COUNT") > 0 then count = .true
      when wordPos(u, "V VALUE S SEP P PREFIX A AGAIN") > 0 then do
        if i > w~items then self~unclear("-" || x "needs a value"); v = w[i]; i += 1
        select case u~left(1); when "V" then do; do_ = "V"; field = v~upper; end; when "S" then sep = v; when "P" then prefix = v; otherwise do; if \v~datatype("W") then self~unclear("the continuation handle is none of this API"); again = v + 0; end; end
      end
      otherwise self~unclear("-" || x "is no flag")
    end
  end
  if do_ == "" then self~unclear("no flag says what to do"); if format == "CGII0200" & wordPos(do_, "F POST") = 0 then self~unclear("CGII0200 goes with -form and -POST"); if again > 0 & format \== "CGII0200" then self~unclear("-again goes with CGII0200")
  if cgi == .nil then self~unclear("the program was not called by the HTTP server"); mode = cgi~conversion; if mode == "MIXED" then self~unclear("the mode %%MIXED%% is not for this API")
  all = 16777216; if do_ == "R" then return cgi~read(all); t = cgi~inward(cgi~value("QUERY_STRING")); if do_ == "POST" | do_ == "I" & t == "" then t = cgi~read(all); if do_ == "I" then return t
  amp = as400To037("&"); eq = as400To037("="); line = "15"x; names = .array~new; values = .directory~new; plus = as400To037("+")
  if do_ == "K" then do; do x over t~makeArray(plus); if x \== "" then names~append(self~plainBytes(x, mode)); end; if count then return as400To037(names~items); if nth > 0 then do; if nth > names~items then return ""; return names[nth]; end; o = ""; do x over names; o = o || x || line; end; return o; end
  do x over t~makeArray(amp); k = x~pos(eq); if k = 0 then k = x~length + 1; n = self~plainBytes(x~left(k - 1), mode); if n == "" then iterate; if \values~hasIndex(n) then do; names~append(n); values[n] = .array~new; end; values[n]~append(self~plainBytes(x~substr(k + 1), mode)); end
  if do_ == "V" then do; l = .nil; do n over names; if as400From037(n)~upper == field then l = values[n]; end; if l == .nil then do; if count then return as400To037(0); return ""; end; if count then return as400To037(l~items); if nth > 0 then do; if nth > l~items then return ""; return l[nth]; end; if sep == .nil then s = line; else s = as400To037(sep); return joined(l, s); end
  if count then return as400To037(names~items); if sep == .nil then sep = ","; s = as400To037(sep); pre = as400To037(prefix); if nth > 0 then do; if nth > names~items then return ""; names = .array~of(names[nth]); end
  if format == "CGII0100" then do; o = ""; do n over names; o = o || pre || n || eq || joined(values[n], s) || line; end; return o; end
  entries = .array~new; total = 36; do n over names; v = joined(values[n], s); m = pre || n; e = m~length~d2c(4) || m || v~length~d2c(4) || v; e = e || copies("00"x, 3 - (e~length + 3) // 4); entries~append((e~length + 4)~d2c(4) || e); total += e~length + 4; end
  o = ""; k = again; handle = copies("40"x, 20); if room < 36 then self~unclear("the target has not even 36 bytes"); do while k < entries~items; if 36 + o~length + entries[k + 1]~length > room then do; handle = as400To037(k~string)~left(20, "40"x); leave; end; k += 1; o = o || entries[k]; end
  first = 0; if k > again then first = 36; return (36 + o~length)~d2c(4) || total~d2c(4) || handle || first~d2c(4) || (k - again)~d2c(4) || o
::method unclear class private
  call as400Escape "CPF3C17", "Error occurred with input data parameter:" arg(1)"."
::method plainBytes class private          /* + and %XX, in code page 37.  In the mode EBCDIC the hexadecimal is that of EBCDIC, in MIXED that of ASCII */
  use strict arg b, mode
  if mode \== "EBCDIC" then return as400To037(as400Unescaped(as400From037(b), .true)); b = b~changeStr(as400To037("+"), "40"x); mark = as400To037("%"); o = .MutableBuffer~new; i = 1
  do forever
    p = b~pos(mark, i); if p = 0 then do; o~append(b~substr(i)); leave; end; o~append(b~substr(i, p - i)); x = as400From037(b~substr(p + 1, 2)); if x~length \= 2 | \x~datatype("X") | x~pos(" ") > 0 then do; o~append(mark); i = p + 1; iterate; end
    i = p + 3; h = x~x2c; o~append(h)
  end
  return o~string
::method call class
  use strict arg job, name, parts
  p = .array~new(parts~items); a = .directory~new; cgi = job~cgi; want = word("6 4 3 8 6", wordPos(name, "QtmhGetEnv QtmhRdStin QtmhWrStout QtmhCvtDb QzhbCgiParse")); e = want
  signal on syntax name wrong; if parts~items \= want then call as400Escape "CPF3C17", name "has" want "parameters, and" parts~items "came."
  len = parts[word("3 4 2", wordPos(name, "QtmhCvtDb QzhbCgiParse") + 3 * (wordPos(name, "QtmhCvtDb QzhbCgiParse") = 0))]~left(4)~c2d(4)
  select case name
    when "QtmhWrStout" then do; if len < 1 | len > parts[1]~length then call as400Escape "CPF3C17", "Error occurred with input data parameter: length" len"."; b = parts[1]~left(len); if cgi == .nil then job~show(as400From037(b~changeStr("15"x, "")~changeStr("25"x, ""))); else cgi~write(b); end
    when "QzhbCgiParse" then do
      if len < 1 | len > parts[3]~length then call as400Escape "CPF3C19", "Error occurred with receiver variable specified."; f = as400From037(parts[2]~left(8))~strip; if wordPos(f, "CGII0100 CGII0200") = 0 then call as400Escape "CPF3C17", "Error occurred with input data parameter: the format is CGII0100 or CGII0200."
      c = parts[1]; k = c~pos("00"x); if k > 0 then c = c~left(k - 1); b = self~parsed(cgi, as400From037(c)~space, f, len); if b~length > len then b = b~left(len); p[3] = b || parts[3]~substr(b~length + 1); p[5] = b~length~d2c(4)
    end
    when "QtmhCvtDb" then do
      if len < 1 | len > parts[2]~length then call as400Escape "CPF3C17", "Error occurred with input data parameter: length" len"."; room = parts[5]~left(4)~c2d(4); if room < 1 | room > parts[4]~length then call as400Escape "CPF3C19", "Error occurred with receiver variable specified."
      f = as400From037(parts[1]~left(10))~strip; l = as400From037(parts[1]~substr(11, 10))~strip; if l == "" then l = "*LIBL"; file = job~locate(f, "*FILE", l, "*OBJOPR"); if \file~isA(.As400PhysicalFile) then call as400Escape "CPF9812", "File" f "in library" l "is no database file."
      r = self~converted(cgi, file, parts[2]~left(len)); if r[1] \== "" then p[4] = r[1]~left(min(room, r[1]~length)) || parts[4]~substr(min(room, r[1]~length) + 1); p[6] = r[1]~length~d2c(4); p[7] = r[2]~d2c(4)
    end
    when "QtmhRdStin" then do; if len < 1 | len > parts[1]~length then call as400Escape "CPF3C19", "Error occurred with receiver variable specified."; b = ""; if cgi \== .nil then b = cgi~read(len); if b~length > 0 then p[1] = b || parts[1]~substr(b~length + 1); p[3] = b~length~d2c(4); end
    otherwise do; n = parts[5]~left(4)~c2d(4); if n < 1 | n > parts[4]~length then call as400Escape "CPF3C17", "Error occurred with input data parameter: length" n"."; if len < 0 | len > parts[1]~length then call as400Escape "CPF3C19", "Error occurred with receiver variable specified."
      b = ""; if cgi \== .nil then do; n = as400From037(parts[4]~left(n))~strip; b = cgi~value(n); if n == "QUERY_STRING" then b = cgi~inward(b); else b = as400To037(b); end; if b~length > 0 & b~length <= len then p[1] = b || parts[1]~substr(b~length + 1); p[3] = b~length~d2c(4); end
  end
  x = parts[e]; if x~length >= 8 then if x~left(4)~c2d(4) >= 8 then p[e] = x~left(4)"00000000"x || x~substr(9); a["PARAMETERS"] = p; return a
wrong:
  m = as400Caught(condition("O")); x = ""; if parts~items = want then x = parts[e]; most = 0; if x~length >= 8 then most = min(x~left(4)~c2d(4), x~length); if most >= 8 & m~id~length = 7 then do; p = .array~new(parts~items); t = (d2c(0, 4) || as400ToBytes(m~id)"00"x)~left(most - 4, "00"x); p[e] = x~left(4) || t~overlay(d2c(0, 4), 1) || x~substr(most + 1); p[e] = p[e]~overlay(d2c(15, 4), 5); a["PARAMETERS"] = p; return a; end
  a["ID"] = m~id; a["TEXT"] = m~text; a["DATA"] = m~data; if m~id~length \= 7 then do; a["ID"] = "CPF0001"; a["TEXT"] = m~string; end; return a
