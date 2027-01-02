/* As400Host.cls - the host servers: what IBM's own programs on other machines talk to.  Port mapper (449), sign on (8476) and database (8471).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The layout of the messages was read from what IBM's client expects: JTOpen v21.0.7 (jt400), IBM Public License.  No code of it is here.
 * Every number is big-endian.  A message: length 4, header id 2, server id 2, instance 4, correlation 4, length of the template 2, function 2;
 * then the template, then parameters: length 4 (with itself), code point 2, data.
 * The password never comes over the line: the client sends a proof of it (password level 2, SHA-1), which only a host that knows the
 * password can compare.  A door that only asks somebody else (a directory) cannot, and says so to the operator. */
::requires "As400Server.cls"
::requires "As400Services.cls"
::requires "CryptoAuth.cls"
::requires "Dspf5250Target.cls"
::options digits 20

::class As400HostPeer public subclass As400Peer
::attribute heard                          /* bytes of a message that is not complete yet */
::attribute seeds                          /* .Array: of the client, of the server */
::attribute session                        /* As400SqlSession, or .nil */
::attribute statements                     /* number -> As400HostStatement */
::attribute markers get                    /* number -> how the client describes its values */
::attribute last                           /* the last refusal: .Array SQLSTATE, SQLCODE, text; or .nil */
::attribute ending                         /* why it is to go, or "" */
::method init
  self~init:super(arg(1), arg(2), arg(3)); self~heard = ""; self~seeds = .nil; self~session = .nil; self~statements = .table~new; self~last = .nil; self~ending = ""; self~keepMarkers
::method keepMarkers private
  expose markers
  markers = .table~new
::method greeting
  return ""
::method left
  if self~session \== .nil then do; s = self~session; self~session = .nil; signal on syntax name on; s~close; end
on:
  signal off syntax; if self~job \== .nil then do; j = self~job; self~job = .nil; j~end; j~system~jobs~removeItem(j); end

::class As400PortMapper public subclass As400Server
::constant NAME "QZBSSVRMAP"
::constant SERVES "*SVRMAP"
::constant WIREPORT 449
::method init
  use strict arg system, authenticator, port = 449
  self~init:super(system, authenticator, port)
::method patience
  return 30
::method newPeer
  use strict arg socket, place, from
  p = .As400HostPeer~new(socket, place, from); p~device = "SVRMAP"; return p
::method hear                              /* the name of a service -> "+" and its port, or "-" */
  use strict arg p, from
  b = p~socket~recv(256); if b == .nil | b == "" then do; self~drop(p, "it hung up"); return; end; p~heard = p~heard || b
  if p~heard~length > 64 then do; self~drop(p, "that is no name of a service"); return; end
  net = self~system~network; n = p~heard~strip~strip("T", "00"x); k = ""; if n == "as-signon" then k = "*SIGNON"; if n == "as-database" then k = "*DATABASE"
  if k \== "" then if net~serving(k) then do; ignore = p~write("+" || net~server(k)~portAt(p~place)~d2c(4)); return; end
  ignore = p~write("-" || "00000000"x)

::class As400HostServer public subclass As400Server
::constant VERSION "V7R1M0"                /* so much of it that the client asks in the way that is answered here; no release is meant */
::method patience
  use strict arg p
  if p~job == .nil then return 60; return 3600
::method newPeer
  use strict arg socket, place, from
  p = .As400HostPeer~new(socket, place, from); p~device = self~SERVES~strip("L", "*"); return p
::method hear
  use strict arg p, from
  b = p~socket~recv(65536); if b == .nil | b == "" then do; self~drop(p, "it hung up"); return; end; p~heard = p~heard || b
  do while p~heard~length >= 20
    n = p~heard~left(4)~c2d; if n < 20 | n > 16777216 then do; self~drop(p, "that is no message of a client"); return; end; if p~heard~length < n then return
    m = .As400HostMessage~new(p~heard~left(n)); p~heard = p~heard~substr(n + 1); a = self~answer(p, m)
    if a \== "" then if \p~write(a) then do; self~drop(p, "it does not read"); return; end; if p~ending \== "" then do; self~drop(p, p~ending); return; end
  end
::method answer private                    /* what both servers know: the seeds and the proof */
  use strict arg p, m
  select case m~function~c2x
    when "7003" then do                    /* attributes, at the sign on server */
      s = self~seedFor(p, m~parameter("1103"))
      return m~reply("F003", "00000000"x || lp("1101", self~versionBytes) || lp("1102", "000A"x) || lp("1103", s) || lp("1119", "02"x) || lp("111F", 37~d2c(4) || ebcdic(self~JOBNAME)))
    end
    when "7004" then do                    /* sign on information */
      if self~enter(p, m) then do; t = date("S"); c = time("N"); d = (t~left(4) + 0)~d2c(2) || (t~substr(5, 2) + 0)~d2c(1) || (t~right(2) + 0)~d2c(1) || c~left(2)~d2c(1) || c~substr(4, 2)~d2c(1) || c~right(2)~d2c(1) || "00"x
        return m~reply("F004", "00000000"x || lp("1106", d) || lp("1107", d) || lp("1114", 37~d2c(4)) || lp("1104", 37~d2c(4) || ebcdic(p~job~userName~left(10)))); end
      return m~reply("F004", "0003000B"x)
    end
    when "7001" then return m~reply("F001", "00000000"x || self~seedFor(p, m~bytes~substr(21, 8)), "02"x)          /* seeds, at any other server; the password level is in the header */
    when "7002" then do
      if self~enter(p, m) then do; self~admitted(p); return m~reply("F002", "00000000"x || lp("1104", 37~d2c(4) || ebcdic(p~job~userName~left(10))) || lp("111F", 37~d2c(4) || ebcdic(p~job~string))); end
      return m~reply("F002", "0003000B"x)
    end
    when "7006" then do; p~ending = "it is finished"; return ""; end
    otherwise if p~job == .nil then do; p~ending = "it did not sign on"; return ""; end; return self~work(p, m)
  end
::method admitted
  return
::method work
  use strict arg p, m
  p~ending = "function" m~function~c2x "is not known"; return ""
::method versionBytes private
  v = self~VERSION; return "00"x || v~substr(2, 1)~d2c || v~substr(4, 1)~d2c || v~substr(6, 1)~d2c
::method seedFor private
  use strict arg p, theirs
  if theirs == .nil then theirs = ""; s = .As400Des~random(8); p~seeds = .array~of(theirs, s); return s
::method enter private                     /* the proof is compared, and the job of the user is made */
  use strict arg p, m
  u = m~parameter("1104"); proof = m~parameter("1105"); if p~seeds == .nil | u == .nil | proof == .nil then do; self~drop(p, "it offers no password"); return .false; end
  user = ascii(u)~strip~strip("T", "00"x); if user~length > 10 | user == "" then user = "?"
  door = self~authenticator; if \door~hasMethod("SECRETOF") then do; ignore = self~system~network~say(self~NAME":" user "from" p~from "was not let in:" door~string "cannot compare a proof; it needs the password itself.", "", self~NAME":" as400Stranger(self~system, user) "from" p~from "was not let in:" door~string "cannot compare a proof; it needs the password itself."); return .false; end
  secret = door~secretOf(user~upper); given = ""; if secret \== .nil then if proof~length = 20 then do
    name = wide(user~upper~left(10)); token = .SHA1~new(name || wide(secret))~digest~x2c
    if .SHA1~new(token || p~seeds[2] || p~seeds[1] || name || "0000000000000001"x)~digest~x2c == proof then given = secret; end
  x = self~known(p, user, given || copies("00"x, given == "")); if x == .nil then do; if p~misses >= 5 then p~ending = "five sign ons were refused"; return .false; end
  if p~job \== .nil then do; j = p~job; j~end; self~system~jobs~removeItem(j); end; p~job = self~system~newJob(self~JOBNAME, x); return .true

::class As400SignonServer public subclass As400HostServer
::constant NAME "QZSOSIGN"
::constant SERVES "*SIGNON"
::constant JOBNAME "QZSOSIGN"
::constant WIREPORT 8476
::method init
  use strict arg system, authenticator, port = 8476
  self~init:super(system, authenticator, port)

/* ---- a message ---- */
::class As400HostMessage public
::attribute bytes get
::method init
  expose bytes
  use strict arg bytes
::method function
  expose bytes
  return bytes~substr(19, 2)
::method template
  expose bytes
  return bytes~substr(21, bytes~substr(17, 2)~c2d)
::method parameters                        /* .Array of .Array(code point in hex, data) */
  expose bytes
  use strict arg at = (21 + self~template~length)
  out = .array~new
  do while at + 5 <= bytes~length; n = bytes~substr(at, 4)~c2d; if n < 6 | at + n - 1 > bytes~length then leave; out~append(.array~of(bytes~substr(at + 4, 2)~c2x, bytes~substr(at + 6, n - 6))); at += n; end; return out
::method parameter                         /* its data, or .nil */
  use strict arg cp, at = (21 + self~template~length)
  do x over self~parameters(at); if x[1] == cp then return x[2]; end; return .nil
::method unpacked                          /* 3832: the parameters with repeats taken out.  1B b1 b2 count: two bytes so often; 1B 1B: one 1B */
  expose bytes
  x = self~parameter("3832"); if x == .nil then return self
  out = .MutableBuffer~new; limit = x~left(4)~c2d; i = 5
  do while i <= x~length
    p = x~pos("1B"x, i); if p = 0 then do; out~append(x~substr(i)); leave; end; out~append(x~substr(i, p - i))
    if x~substr(p + 1, 1) == "1B"x then do; out~append("1B"x); i = p + 2; iterate; end
    n = x~substr(p + 3, 2)~c2d; if out~length + 2 * n > max(limit, 0) + 65536 | limit > 16777216 then call as400Escape "SQL0084", "The packed values are longer than they say."
    out~append(x~substr(p + 1, 2)~copies(n)); i = p + 5
  end
  return self~class~new(bytes~left(20 + self~template~length) || out~string)
::method reply
  expose bytes
  use strict arg function, body, attributes = "00"x, template = 4
  return (20 + body~length)~d2c(4) || "00"x || attributes || bytes~substr(7, 2) || bytes~substr(9, 4) || bytes~substr(13, 4) || template~d2c(2) || function~x2c || body

/* ---- bytes ---- */
::routine lp public                        /* a parameter */
  use strict arg cp, data
  return (data~length + 6)~d2c(4) || cp~x2c || data
::routine ebcdic public
  return dspfToEbcdic(arg(1))
::routine ascii public
  a = xrange("20"x, "7E"x); return arg(1)~translate(a || " ", dspfToEbcdic(a) || "00"x, "?")
::routine wide public                      /* plain text -> two bytes a character */
  use strict arg t
  out = .MutableBuffer~new; do c over t~makeArray(""); out~append("00"x, c); end; return out~string
::routine fromWide public                  /* UTF-16 big-endian -> UTF-8 */
  use strict arg b
  if b~length // 2 = 1 then b = b~left(b~length - 1); out = .MutableBuffer~new("", b~length)
  i = 1
  do while i < b~length
    n = b~substr(i, 2)~c2d; i += 2; if n >= 55296 & n < 56320 & i < b~length then do; m = b~substr(i, 2)~c2d; if m >= 56320 & m < 57344 then do; n = 65536 + (n - 55296) * 1024 + m - 56320; i += 2; end; end
    select
      when n < 128 then out~append(n~d2c(1))
      when n < 2048 then out~append((192 + n % 64)~d2c(1), (128 + n // 64)~d2c(1))
      when n < 65536 then out~append((224 + n % 4096)~d2c(1), (128 + n % 64 // 64)~d2c(1), (128 + n // 64)~d2c(1))
      otherwise out~append((240 + n % 262144)~d2c(1), (128 + n % 4096 // 64)~d2c(1), (128 + n % 64 // 64)~d2c(1), (128 + n // 64)~d2c(1))
    end
  end
  return out~string
::routine toWide public                    /* UTF-8 -> UTF-16 big-endian; a byte that fits nowhere is "?" */
  use strict arg t
  if t~verify(xrange("00"x, "7F"x)) = 0 then return wide(t); out = .MutableBuffer~new("", t~length * 2); i = 1
  do while i <= t~length
    c = t~subChar(i)~c2d; select; when c < 128 then do; k = 1; n = c; end; when c >= 194 & c < 224 then do; k = 2; n = c - 192; end; when c >= 224 & c < 240 then do; k = 3; n = c - 224; end; when c >= 240 & c < 245 then do; k = 4; n = c - 240; end; otherwise do; k = 1; n = 63; end; end
    do z = i + 1 to i + k - 1; x = 0; if z <= t~length then x = t~subChar(z)~c2d; if x < 128 | x > 191 then do; k = 1; n = 63; leave; end; n = n * 64 + x - 128; end
    if n < 65536 then out~append(n~d2c(2)); else do; n -= 65536; out~append((55296 + n % 1024)~d2c(2), (56320 + n // 1024)~d2c(2)); end; i += k
  end
  return out~string
