/* As400Ftp.cls - FTPD: files of the platform, and its commands, for an FTP client (RFC 959, RFC 2428).
 * Architecture: Tom Dyer; design paper drawn by Gemini.  Code: Claude (Opus 5.6).
 * A connection is a job of the user who signed on: his library list, his authority.  Nothing here looks at a file of the host.
 * Names are LIB/FILE.MBR (NAMEFMT 0) or /QSYS.LIB/LIB.LIB/FILE.FILE/MBR.MBR (NAMEFMT 1).
 * TYPE I brings a record as the bytes that the machine has: EBCDIC, packed, no line ends.  TYPE A brings lines of text, and only
 * from records whose every byte is text.  A save file goes by TYPE I.
 * What comes in replaces a file whole or not at all: it is read to its end and judged before a record is touched.
 * Data connections are passive only.  PORT would let a client send us to other machines; it is refused. */
::requires "As400Characters.cls"
::requires "As400Server.cls"
::requires "As400System.cls"
::requires "Dspf5250Target.cls"

::class As400FtpPeer public subclass As400Peer
::attribute user                           /* the name of USER, before PASS */
::attribute library                        /* As400Library: the current one of names */
::attribute format                         /* NAMEFMT 0 or 1 */
::attribute binary
::attribute line                           /* what came of a command line */
::attribute door                           /* the listening socket of PASV, or .nil */
::attribute data                           /* the data connection, or .nil */
::attribute wants                          /* what waits for the data connection: .Array(verb, target, text), or .nil */
::attribute got                            /* .MutableBuffer of what comes in */
::method init
  use strict arg socket, place, from
  self~init:super(socket, place, from); self~user = ""; self~library = .nil; self~format = 0; self~binary = .false; self~line = ""; self~door = .nil; self~data = .nil; self~wants = .nil; self~got = .nil
::method greeting
  return "220 AlchemyOS4 FTPD. NAMEFMT 0: LIB/FILE.MBR"||"0D0A"x
::method say                               /* a reply: one line, or several */
  use strict arg code, text
  l = text~makeArray("0A"x); if l~items = 0 then l = .array~of(""); t = ""; do i = 1 to l~items; t = t || code || word("- .", 1 + (i = l~items))~translate(" ", ".") || l[i]~translate(" ", "0D"x) || "0D0A"x; end
  return self~write(t)
::method sockets                           /* the door only while something waits for it */
  out = .array~new; if self~data \== .nil then out~append(self~data); else if self~wants \== .nil & self~door \== .nil then out~append(self~door)
  return out
::method shut                              /* the data side */
  if self~data \== .nil then ignore = self~data~close; if self~door \== .nil then ignore = self~door~close
  self~data = .nil; self~door = .nil; self~wants = .nil; self~got = .nil
::method left
  self~shut
  if self~job \== .nil then do
    j = self~job; self~job = .nil; lines = .array~new; do m over j~log; lines~append(m~type~left(8) m~string); end
    ignore = j~system~library("QGPL")~find("QPRINT", "*OUTQ")~spool("QPJOBLOG", j~string, lines); j~end
  end

::class As400FtpServer public subclass As400Server
::constant NAME "FTPD"
::constant SERVES "*FTP"
::constant WIREPORT 21
::constant LARGEST 16000000
::method init
  use strict arg system, authenticator, port = 2121
  self~init:super(system, authenticator, port)
::method newPeer
  use strict arg socket, place, from
  return .As400FtpPeer~new(socket, place, from)
::method patience
  use strict arg p
  if p~job == .nil | p~wants \== .nil then return 30
  return 600
::method hear
  use strict arg p, from
  if from == p~door then do; self~connected(p); return; end
  if from == p~data then do; self~incoming(p); return; end
  b = from~recv(4096); if b == .nil then b = ""; if b == "" then do; self~drop(p, "it hung up"); return; end
  p~line = p~line || b
  do while p~line~pos("0A"x) > 0
    parse value p~line with one "0A"x rest; p~line = rest; self~command(p, one~strip("T", "0D"x)); if \self~peers~hasItem(p) then return
  end
  if p~line~length > 2048 then self~drop(p, "its line does not end")
/* ---- commands ---- */
::method command private
  use strict arg p, line
  line = line~changeStr("FFF4FFF2"x, ""); verb = line~word(1)~upper; rest = line~substr(line~wordIndex(1) + verb~length)~strip
  if line~strip == "" then do; ignore = p~say(500, "Type a command."); return; end
  if wordPos(verb, "USER PASS QUIT NOOP SYST FEAT HELP") = 0 & p~job == .nil then do; ignore = p~say(530, "Log on with USER and PASS."); return; end
  if p~wants \== .nil & verb \== "ABOR" then do; ignore = p~say(503, "A transfer waits for its data connection."); return; end
  if verb == "SITE" then do; verb = "SITE" || rest~word(1)~upper; rest = rest~subWord(2); if wordPos(verb, "SITENAMEFMT") = 0 then verb = "SITE?"; end
  if verb~datatype("A") then if self~hasMethod("FTP_"verb) then do; signal on syntax name refused; self~sendWith("FTP_"verb, .array~of(p, rest)); return; end
  ignore = p~say(502, "The command" verb~left(12)~strip "is not here."); return
refused:
  m = as400Caught(condition("O")); if p~job \== .nil then p~job~log~append(m)
  code = 550; if m~id == "ALC0030" then code = 501; ignore = p~say(code, m~string)
::method ftp_user
  use strict arg p, rest
  if p~job \== .nil then do; ignore = p~say(503, "You are logged on already."); return; end
  p~user = rest~upper; ignore = p~say(331, "Enter password.")
::method ftp_pass
  use strict arg p, rest
  if p~job \== .nil | p~user == "" then do; ignore = p~say(503, "USER comes first."); return; end
  u = self~known(p, p~user, rest)
  if u == .nil then do; ignore = p~say(530, "Not able to log on."); if p~misses >= 5 then self~drop(p, "five sign ons were refused"); return; end      /* it is not said whether there is such a user */
  j = self~system~newJob("QTFTP" || (self~peers~index(p) // 100000)~right(5, "0"), u); p~job = j; p~library = j~currentLibrary; p~device = "FTP"
  ignore = p~say(230, u~name "logged on; the current library is" p~library~name".")
::method ftp_quit
  use strict arg p, rest
  ignore = p~say(221, "The connection ends."); self~drop(p, "logged off")
::method ftp_noop
  use strict arg p, rest
  ignore = p~say(200, "Ready.")
::method ftp_syst
  use strict arg p, rest
  ignore = p~say(215, "AlchemyOS4, a clean room platform in ooRexx. Not OS/400.")
::method ftp_feat
  use strict arg p, rest
  ignore = p~write("211-Features:"||"0D0A"x || " EPSV"||"0D0A"x || " SITE NAMEFMT"||"0D0A"x || " RCMD"||"0D0A"x || "211 End"||"0D0A"x)
::method ftp_help
  use strict arg p, rest
  ignore = p~say(214, "USER PASS PWD CWD CDUP TYPE PASV EPSV LIST NLST RETR STOR APPE DELE RCMD SITE NAMEFMT SYST NOOP ABOR QUIT")
::method ftp_type
  use strict arg p, rest
  k = rest~word(1)~upper; if wordPos(k, "A I L") = 0 then call as400Escape "ALC0030", "TYPE is A for text or I for the bytes, not" rest"."
  p~binary = k \== "A"; ignore = p~say(200, "Representation type is" word("ASCII text. I, the bytes of the records.", 1 + p~binary * 2) || word("- binary", 1 + p~binary)~translate(" ", "-") || ".")
::method ftp_mode
  use strict arg p, rest
  if rest~upper \== "S" then call as400Escape "ALC0030", "MODE is S."
  ignore = p~say(200, "Stream.")
::method ftp_stru
  use strict arg p, rest
  if rest~upper \== "F" then call as400Escape "ALC0030", "STRU is F."
  ignore = p~say(200, "File.")
::method ftp_sitenamefmt
  use strict arg p, rest
  if rest \== "" then do; if wordPos(rest, "0 1") = 0 then call as400Escape "ALC0030", "NAMEFMT is 0 or 1."; p~format = rest; end
  ignore = p~say(250, "Now using naming format" p~format".")
::method where private                     /* the current library as a name */
  use strict arg p
  if p~format = 0 then return p~library~name; return "/QSYS.LIB/"p~library~name".LIB"
::method ftp_pwd
  use strict arg p, rest
  ignore = p~say(257, '"'self~where(p)'" is current library.')
::method ftp_cwd
  use strict arg p, rest
  n = rest~strip~upper; if n~left(1) == "/" then do; w = self~path(n); if w[2] \== "" | w[1] == "" then call as400Escape "ALC0030", rest "is no library."; n = w[1]; end
  l = p~job~libraryNamed(as400Name(n, "library")); l~require(p~job, "*USE"); p~library = l; ignore = p~say(250, "Current library changed to" l~name".")
::method ftp_cdup
  use strict arg p, rest
  ignore = p~say(550, "A library is in no other library.")
::method ftp_rcmd                          /* a command, as at a command line: limited capabilities count */
  use strict arg p, rest
  if rest~strip == "" then call as400Escape "ALC0030", "RCMD needs a command."
  j = p~job; o = j~do(rest, .true); t = o~text
  if o~status == "WAITING" then do; self~drop(p, "a program wanted a screen, and FTP has none"); return; end
  if j~signedOff then do; ignore = p~say(221, "The connection ends."); self~drop(p, "signed off"); return; end
  if o~ok then do; if t == "" then t = "Command" rest~word(1)~upper "successful."; ignore = p~say(250, t); end; else ignore = p~say(550, t)
::method ftp_dele
  use strict arg p, rest
  t = self~target(p, rest); f = p~job~locate(t[2], "*FILE", t[1], "*OBJOPR *DLT")
  if \f~isA(.As400SourceFile) | t[3] == "" then call as400Escape "ALC0031", "DELE deletes a member of a source file; RCMD DLTF deletes a file."
  self~system~locks~need(p~job, f, "*EXCLRD"); if f~member(t[3]) == .nil then call as400Escape "CPF9815", "Member" t[3] "of" f~qualified "is not there."
  f~drop(t[3]); ignore = p~say(250, "Member" t[3] "is deleted.")
/* ---- names -> .Array(library, file, member) ---- */
::method path private
  use strict arg t
  u = t~upper~strip("T", "/"); if u \== "/QSYS.LIB" & u~left(10) \== "/QSYS.LIB/" then call as400Escape "ALC0032", t "is not here: there is only /QSYS.LIB, no other file system."
  lib = ""; file = ""; m = ""
  do e over u~substr(11)~makeArray("/")
    if e == "" then iterate; k = e~substr(e~lastPos(".") + 1); n = e~left(max(0, e~lastPos(".") - 1))
    select
      when k == "LIB" & lib == "" then lib = n
      when wordPos(k, "FILE SAVF") > 0 & lib \== "" & file == "" then file = n
      when k == "MBR" & file \== "" & m == "" then m = n
      otherwise call as400Escape "ALC0030", "A name is /QSYS.LIB/LIB.LIB/FILE.FILE/MEMBER.MBR, not" t"."
    end
  end
  return .array~of(lib, file, m)
::method target private
  use strict arg p, t
  u = t~strip~strip("B", '"')~upper; if u == "" then call as400Escape "ALC0030", "A name is needed."
  if u~left(1) == "/" then do; w = self~path(u); if w[2] == "" then call as400Escape "ALC0030", t "names no file."; end
  else do
    lib = p~library~name; if u~pos("/") > 0 then parse var u lib "/" u; parse var u file "." m
    if file~right(5) == ".SAVF" then file = file~left(file~length - 5); if m == "FILE" | m == "SAVF" then m = ""
    w = .array~of(lib, file, m)
  end
  w[1] = as400Name(w[1], "library"); w[2] = as400Name(w[2]); if w[3] \== "" then w[3] = as400Name(w[3], "member")
  return w
/* ---- the data connection ---- */
::method opened private                    /* a door at the address that the client came to -> its port */
  use strict arg p
  p~shut; if p~socket~hasMethod("DOOR") then do; p~door = p~socket~door; return p~door~getSockName~port; end; s = .Socket~new; if s~bind(.InetAddress~new(p~place, 0)) \== 0 then call as400Escape "ALC0033", "There is no port for the data."
  ignore = s~listen(1); p~door = s; return s~getSockName~port
::method ftp_pasv
  use strict arg p, rest
  n = self~opened(p); ignore = p~say(227, "Entering passive mode ("p~place~changeStr(".", ",")","n % 256","n // 256").")
::method ftp_epsv
  use strict arg p, rest
  if rest \== "" & rest \== "1" then call as400Escape "ALC0030", "EPSV is for IPv4 here."
  ignore = p~say(229, "Entering extended passive mode (|||"self~opened(p)"|).")
::method ftp_port
  use strict arg p, rest
  ignore = p~say(502, "This server does not open connections: use PASV.")
::method ftp_eprt
  use strict arg p, rest
  ignore = p~say(502, "This server does not open connections: use EPSV.")
::method ftp_abor
  use strict arg p, rest
  if p~wants \== .nil then ignore = p~say(426, "The transfer is given up."); p~shut; ignore = p~say(226, "Nothing is under way.")
::method await private                     /* everything was judged; now the other end may come */
  use strict arg p, verb, target, text, what
  if p~door == .nil then do; ignore = p~say(425, "PASV comes first."); return; end
  p~wants = .array~of(verb, target, text); ignore = p~say(150, what)
::method connected private
  use strict arg p
  s = p~door~accept; if \s~hasMethod("GETPEERNAME") then return
  who = s~getPeerName; if who == .nil then a = "?"; else a = who~address; if a \== p~from then do; ignore = s~close; return; end      /* not whom we wait for */
  p~data = s; if p~wants[1] == "OUT" then do
    ok = p~write(p~wants[3], s); p~shut; if ok then ignore = p~say(226, "File transfer completed successfully."); else ignore = p~say(426, "The data connection broke.")
  end
  else p~got = .MutableBuffer~new
::method incoming private
  use strict arg p
  b = p~data~recv(32768); if b == .nil then do; p~shut; ignore = p~say(426, "The data connection broke; nothing is written."); return; end
  if b \== "" then do; p~got~append(b); if p~got~length > self~LARGEST then do; p~shut; ignore = p~say(552, "More than" self~LARGEST "bytes; nothing is written."); end; return; end
  w = p~wants; t = p~got~string; p~shut; signal on syntax name refused
  n = self~store(p, w[2], t, w[1] == "ADD"); p~job~log~append(.As400Message~new("*COMP", "", "FTP wrote" n "to" w[2][1]"/"w[2][2] w[2][3]"."))
  ignore = p~say(226, "File transfer completed successfully:" n"."); return
refused:
  m = as400Caught(condition("O")); p~job~log~append(m); ignore = p~say(550, m~string "Nothing is written.")
/* ---- lists ---- */
::method ftp_nlst
  use strict arg p, rest
  self~list(p, rest, .false)
::method ftp_list
  use strict arg p, rest
  self~list(p, rest, .true)
::method list private
  use strict arg p, rest, long
  if rest~left(1) == "-" then rest = rest~subWord(2)
  out = .array~new; l = p~library; f = .nil; want = rest~strip~upper
  if want \== "" & want \== "*" then do
    if want~left(1) == "/" then w = self~path(want); else do; if want~pos("/") > 0 then parse var want lib "/" n; else do; lib = l~name; n = want; if self~system~library(n) \== .nil then do; lib = n; n = ""; end; end; if n~pos(".") > 0 then n = n~left(n~pos(".") - 1); w = .array~of(lib, n~strip("T", "*"), ""); end
    if w[1] \== "" then l = p~job~libraryNamed(as400Name(w[1], "library")); if w[2] \== "" then f = p~job~locate(w[2], "*FILE", l~name, "*OBJOPR")
  end
  l~require(p~job, "*USE"); objects = l~objects; if f \== .nil then objects = .array~of(f)
  do o over objects
    if p~job~rightsTo(o)~items = 0 then iterate
    if long then out~append(o~owner~left(10) o~changed~left(19) o~type~left(8) o~attribute~left(10) o~name); else if f == .nil then out~append(self~shown(p, l, o~name, o~type, ""))
    if o~isA(.As400SourceFile) then do m over o~members; if long then out~append(" "~copies(31) "*MEM    " " "~copies(10) o~name"."m); else if f \== .nil then out~append(self~shown(p, l, o~name, o~type, m)); end
  end
  if f \== .nil & \long & out~items = 0 then out~append(self~shown(p, l, f~name, "*FILE", ""))
  t = ""; do x over out; t = t || x~strip("T") || "0D0A"x; end
  self~await(p, "OUT", "", t, "List started.")
::method shown private
  use strict arg p, l, n, type, m
  if p~format = 0 then do; t = l~name"/"n; if m \== "" then t = t"."m; return t; end
  t = "/QSYS.LIB/"l~name".LIB/"n"."type~substr(2); if m \== "" then t = t"/"m".MBR"; return t
/* ---- out ---- */
::method ftp_retr
  use strict arg p, rest
  t = self~target(p, rest); f = p~job~locate(t[2], "*FILE", t[1], "*USE"); self~system~locks~need(p~job, f, "*SHRRD"); nl = "0D0A"x
  select
    when f~isA(.As400SaveFile) then do
      if \p~binary then call as400Escape "ALC0034", f~qualified "is a save file: TYPE I first."
      ignore = f~savedLibrary; x = f~content~makeString("L", "0A"x) || "0A"x
    end
    when f~isA(.As400SourceFile) then do
      m = t[3]; if m == "" then m = f~name; g = f~member(m); if g == .nil then call as400Escape "CPF9815", "Member" m "of" f~qualified "is not there."
      if p~binary then do; x = ""; do l over g; x = x || toEbcdicText(l~left(80)); end; end; else x = g~makeString("L", nl) || nl~copies(g~items > 0)
    end
    when f~isA(.As400PhysicalFile) then do
      if t[3] \== "" & t[3] \== f~name then call as400Escape "CPF9815", "Member" t[3] "of" f~qualified "is not there: a data file has one, of its own name."
      if \p~binary then self~plain(f); b = .MutableBuffer~new
      do r over f~rows; h = f~encode(r)~x2c; if p~binary then b~append(h); else b~append(fromEbcdicText(h)~strip("T"), nl); end; x = b~string
    end
    otherwise call as400Escape "ALC0034", f~qualified "is" f~attribute", which has no records."
  end
  self~await(p, "OUT", "", x, "Retrieving member" word(t[3] t[2], 1) "in file" t[2] "in library" f~library~name".")
::method plain private                     /* are the records text? */
  use strict arg f
  do x over f~definition~fields; if wordPos(x~type, "A S") = 0 then call as400Escape "ALC0034", "Field" x~name "of" f~qualified "is" word("packed binary", 1 + (x~type == "B"))": its records are no text. TYPE I brings their bytes; RCMD CPYF or SQL can make a text file."; end
/* ---- in ---- */
::method ftp_stor
  use strict arg p, rest
  self~coming(p, rest, "IN")
::method ftp_appe
  use strict arg p, rest
  self~coming(p, rest, "ADD")
::method coming private                    /* what can be refused before the data come is refused now */
  use strict arg p, rest, verb
  t = self~target(p, rest); l = p~job~libraryNamed(t[1]); f = l~find(t[2], "*FILE")
  if f == .nil then call as400Escape "CPF9812", "File" t[2] "in library" l~name "not found: RCMD CRTPF, CRTSRCPF or CRTSAVF makes it."
  need = "*OBJOPR *ADD *DLT"; if verb == "ADD" then need = "*OBJOPR *ADD"; f~require(p~job, need); self~system~locks~need(p~job, f, word("*EXCLRD *SHRUPD", 1 + (verb == "ADD")))
  if f~isA(.As400SaveFile) then do; if \p~binary then call as400Escape "ALC0034", f~qualified "is a save file: as text it would arrive damaged. TYPE I first."; if verb == "ADD" then call as400Escape "ALC0034", "Nothing is added to a save file."; end
  else if f~isA(.As400SourceFile) then do; if t[3] == "" then t[3] = f~name; end
  else if \f~isA(.As400PhysicalFile) | f~isA(.As400LogicalFile) then call as400Escape "ALC0034", f~qualified "is" f~attribute", which takes no records."
  else do; if t[3] \== "" & t[3] \== f~name then call as400Escape "CPF9815", "A data file has one member, of its own name."; if \p~binary then self~plain(f); end
  self~await(p, verb, .array~of(l~name, t[2], t[3]), "", "Sending file to member" word(t[3] t[2], 1) "in file" t[2] "in library" l~name".")
::method store private                     /* -> what was written, as text */
  use strict arg p, t, bytes, more
  f = p~job~locate(t[2], "*FILE", t[1], "*OBJOPR *ADD"); self~system~locks~need(p~job, f, word("*EXCLRD *SHRUPD", 1 + more))
  if f~isA(.As400SaveFile) then do; f~take(bytes~makeArray("0A"x)); return f~content~items "lines of library" f~savedLibrary; end
  if f~isA(.As400SourceFile) then do
    if p~binary then do; if bytes~length // 80 > 0 then call as400Escape "CPF5035", "The bytes are no records of 80."; lines = .array~new; do i = 1 to bytes~length by 80; lines~append(fromEbcdicText(bytes~substr(i, 80))~strip("T")); end; end
    else lines = self~lines(bytes)
    if more then do; old = f~member(t[3]); if old \== .nil then lines = old~section(1)~~appendAll(lines); end
    f~put(t[3], lines); return lines~items "lines"
  end
  width = 0; do x over f~definition~fields; width += x~bytes; end; rows = .array~new
  if p~binary then do; if bytes~length // width > 0 then call as400Escape "CPF5035", bytes~length "bytes are no records of" width"."; pieces = .array~new; do i = 1 to bytes~length by width; pieces~append(bytes~substr(i, width)); end; end
  else do; pieces = self~lines(bytes); do i over pieces~allIndexes; x = as400CharBytes(pieces[i], width); if x == .nil then call as400Escape "CPF5035", "Line" i "has" as400To037(pieces[i])~length "characters, and a record takes" width"."; pieces[i] = x; end; end
  do i = 1 to pieces~items; rows~append(self~row(f, pieces[i], i)); end
  changes = .array~new; entries = f~entries; if \more then do i over entries~allIndexes; changes[i] = "D"; end
  journals = self~system~journals; token = journals~begin(p~job, .array~of(f), "QTMFFTPS"); if token \== .nil & \more then token["GONE"][f~physical] = f~physical~rows
  signal on syntax name undone; f~library~database~commit(f~apply(entries, changes, rows)); f~touched; signal off syntax
  journals~finish(token); return rows~items "records"
undone:
  c = condition("O"); journals~abandon(token); raise syntax 93.900 array(as400Caught(c))
::method row private
  use strict arg f, bytes, n
  signal on syntax name wrong
  return f~decode(bytes~c2x)
wrong:
  m = as400Caught(condition("O")); raise syntax 93.900 array(.As400Message~new("*ESCAPE", m~id, "Record" n":" m~text))
::method lines private
  use strict arg t
  k = t~verify("0A0D"x || xrange("20"x, "7E"x) || xrange("80"x, "FF"x)); if k = 0 & t~verify(xrange("00"x, "7F"x)) > 0 then if as400To037(t)~pos("3F"x) > 0 then k = t~verify(xrange("00"x, "7F"x))      /* UTF-8, with characters of code page 037 */
  if k > 0 then call as400Escape "CPF5035", "Byte" k "is no character of the text that the database holds."
  a = t~changeStr("0D0A"x, "0A"x)~makeArray("0A"x); return a

::routine toEbcdicText
  return as400To037(arg(1))
::routine fromEbcdicText
  return as400From037(arg(1)~translate("40"x, "00"x))
