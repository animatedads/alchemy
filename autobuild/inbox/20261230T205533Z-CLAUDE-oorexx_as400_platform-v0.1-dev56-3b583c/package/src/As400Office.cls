/* As400Office.cls - the office: directory, mail, calendar, documents and folders, letters merged with a file.
 * Architecture: Tom Dyer, from design notes and screens by Gemini.  Code: Claude (Opus 5.6).
 * Mail has two worlds, and nothing between them (Tom Dyer's rule for the estate's mail).  SIGNED: written by somebody signed on here, or
 * said to be so by the gateway of the host.  UNSIGNED: everything else that comes from outside; it is kept apart from the first line on.
 * Nothing leaves this platform by itself: mail for outside goes to a carrier that the host gives (system~office~carrier), as with XTP.  The
 * estate's own mail server takes only mail that its writer has signed, so no raw SMTP is spoken here.
 * Kept where the machine kept it: *DOC and *FLR in library QDOC, directory, mail log and calendar as files in QUSRSYS. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Logical.cls"
::requires "As400WorkList.cls"
::requires "As400Form.cls"
::options digits 40

/* *FLR: its path is its name; the object's own name is a number, as on the machine */
::class As400Folder public subclass As400Object
::constant TYPE "*FLR"
::attribute path
::method init
  use strict arg name, text = "", path = ""
  self~init:super(name, text); self~path = path; self~public = "*EXCLUDE"
::method state
  d = self~state:super; d["PATH"] = self~path; return d
::method restore
  use strict arg d
  self~restore:super(d); self~path = d["PATH"]
::method describe
  out = self~describe:super; out~append("Folder . . . :" self~path); return out
/* *DOC */
::class As400Document public subclass As400Object
::constant TYPE "*DOC"
::attribute folder                         /* a path, "" for the text of a mail */
::attribute document                       /* its name in the folder */
::attribute lines
::method init
  use strict arg name, text = "", folder = "", document = "", lines = (.array~new)
  self~init:super(name, text); self~folder = folder; self~document = document; self~lines = lines; self~public = "*EXCLUDE"; self~attribute = "TEXT"
::method state
  d = self~state:super; d["FOLDER"] = self~folder; d["DOCUMENT"] = self~document; d["LINES"] = self~lines~makeString("L", "0A"x); return d
::method restore
  use strict arg d
  self~restore:super(d); self~folder = d["FOLDER"]; self~document = d["DOCUMENT"]; self~lines = d["LINES"]~makeArray("0A"x)
::method called
  return self~folder"/"self~document
::method keepText                          /* As400TextForm saves here */
  use strict arg job, lines
  signal on syntax name wrong
  self~require(job, "*OBJOPR *UPD"); self~lines = lines; self~touched; return ""
wrong:
  return as400Caught(condition("O"))~string

::class As400Office public inherit As400Module
::attribute carrier                        /* of the host: send(from, .Array of addresses, subject, .Array of lines) -> "" or why not */
::method init
  expose system last counter
  use strict arg system
  self~carrier = .nil; last = 0
  if system~library("QDOC") == .nil then do; l = system~createLibrary("QDOC", "Documents and folders"); l~public = "*USE"; end
  self~table("QAOKDIR", "Distribution directory", "OFCDIR", "USERID:8 ADDRESS:8 PROFILE:10 INTERNET:64 DESCR:50", "USERID ADDRESS")
  self~table("QAOSLOG", "Mail logs", "OFCLOG", "OWNER:10 ITEM:8 BOX:8 STATUS:8 PARTY:64 SENT:14 DESCR:60 DOC:10 FLAGS:4", "OWNER ITEM")
  self~table("QAOCAL", "Calendars", "OFCCAL", "OWNER:10 ITEM:8 DAY:8 FROMTIME:4 TOTIME:4 DESCR:50 MADEBY:10", "OWNER ITEM")
  do n over .array~of("QAOSLOG", "QAOCAL"); do r over self~file(n)~rows; if r[2]~datatype("W") then last = max(last, r[2]); end; end
  do o over system~library("QDOC")~objects; last = max(last, o~name~substr(2)); end
  counter = system~library("QUSRSYS")~find("QAOLAST", "*DTAARA")                  /* the last number that was given, so that none comes twice; and since when: UIDVALIDITY of IMAP */
  if counter == .nil then do; counter = .As400DataArea~new("QAOLAST", "Office: last number, begin", "*CHAR", 20, 0, last~right(8, "0")time("T")~right(12, "0")); counter~public = "*EXCLUDE"; system~library("QUSRSYS")~add(counter); end
  last = max(last, counter~value~left(8) + 0)
::method file
  expose system
  use strict arg name
  return system~library("QUSRSYS")~find(name, "*FILE")
::method table private
  expose system
  use strict arg name, text, format, fields, keys
  if self~file(name) \== .nil then return
  d = .array~of("     A" || copies(" ", 38) || "UNIQUE", "     A          R" format); do f over fields~makeArray(" "); parse var f n ":" l; d~append(ddsLine(" ", n, l, "A", "")); end
  do k over keys~makeArray(" "); d~append("     A          K" k); end
  f = .As400PhysicalFile~fromDds(name, d, text); f~public = "*EXCLUDE"; system~library("QUSRSYS")~add(f); f~createTable(.true)
::method next                              /* a number for an item, a document, a folder */
  expose last counter
  last += 1; counter~value = last~right(8, "0")counter~value~substr(9); counter~touched; return last~right(8, "0")
::method highest
  expose last
  return last
::method validity
  expose counter
  return counter~value~substr(9)~strip + 0
::method changes                           /* another number when a mail came, went or was opened */
  return self~file("QAOSLOG")~library~database~changes
::method put                               /* a record, instead of the one with the same two first values */
  use strict arg name, record
  self~change(name, record, .array~of(record))
::method take
  use strict arg name, key1, key2
  return self~change(name, .array~of(key1, key2), .array~new)
::method change private
  use strict arg name, keys, added
  f = self~file(name); e = f~entries; c = .array~new; do i over e~allIndexes; if e[i][1][1] == keys[1] & e[i][1][2] == keys[2] then c[i] = "D"; end
  f~library~database~commit(f~apply(e, c, added)); f~touched; return c~items > 0
/* ---- the directory ---- */
::method entryOf                           /* of a profile; made at its first use, as NAME SYSTEM */
  expose system
  use strict arg profile
  do r over self~file("QAOKDIR")~rows; if r[3] == profile then return r; end
  r = .array~of(profile~left(8)~strip, system~name~left(8)~strip, profile, "", system~user(profile)~text); do x over self~file("QAOKDIR")~rows; if x[1] == r[1] & x[2] == r[2] then call as400Escape "ALC0051", profile "is not in the directory, and" r[1] r[2] "is somebody else: ADDDIRE."; end
  self~put("QAOKDIR", r); return r
/* "TOM ALCHEMY4" or name@place -> .Array(profile or "", address for people, internet address or "") */
::method resolve
  expose system
  use strict arg text
  if text~pos("@") > 0 then do
    a = text~strip~lower; if a~verify("abcdefghijklmnopqrstuvwxyz0123456789.!#$%&'*+/=?^_`{|}~-@") > 0 | a~countStr("@") \= 1 | a~pos("@") = 1 | a~right(1) == "@" | a~length > 64 then call as400Escape "ALC0051", "'"text"' is no internet address."
    do r over self~file("QAOKDIR")~rows; if r[4]~lower == a & r[3] \== "" then return .array~of(r[3], r[1] r[2], a); end
    return .array~of("", a, a)
  end
  parse upper value text~space with id at more; if id == "" | more \== "" then call as400Escape "ALC0051", "'"text"' is no user ID and address, as" "TOM ALCHEMY4."
  if at == "" then at = system~name~left(8)~strip
  do r over self~file("QAOKDIR")~rows; if r[1] == id & r[2] == at then return .array~of(r[3], id at, r[4]~lower); end
  if at == system~name~left(8)~strip then if system~qsys~find(id, "*USRPRF") \== .nil then do; r = self~entryOf(id); return .array~of(r[3], r[1] r[2], r[4]); end
  call as400Escape "ALC0051", id at "is not in the directory: WRKDIRE."
/* ---- mail ---- */
/* to: .Array of texts.  Everybody is found before anything is sent; the carrier has the first word, so nothing is half sent.  flags: P personal,
   I important, A action required, C confirm.  -> the item in the sender's log */
::method send
  expose system
  use strict arg job, to, subject, lines, flags = "", internet = .false
  if to~items = 0 then call as400Escape "ALC0051", "Nobody is named to send it to."
  if subject~strip == "" & lines~items = 0 then call as400Escape "ALC0051", "It is empty."
  mine = self~entryOf(job~userName); here = .array~new; out = .array~new; seen = .set~new; people = ""
  do t over to; x = self~resolve(t); if seen~hasIndex(x[1] || x[2]) then iterate; seen~put(x[1] || x[2]); people = people || "," x[2]; if x[1] \== "" then here~append(x); else if x[3] \== "" then out~append(x[3]); else call as400Escape "ALC0051", x[2] "has neither a user profile nor an internet address."; end
  if out~items > 0 then do
    if mine[4] == "" then call as400Escape "ALC0052", "Mail for outside needs your own internet address in the directory: CHGDIRE."
    if self~carrier == .nil then call as400Escape "ALC0052", "Nothing carries mail to the outside: the host has given no carrier.  Nothing was sent, also not to people here."
    why = self~carrier~send(mine[4], out, subject, lines); if why \== "" then call as400Escape "ALC0052", "The mail carrier refused it:" why".  Nothing was sent."
  end
  doc = self~text(job~userName, lines); stamp = date("S") || time("N")~changeStr(":", "")
  item = self~enter(job~userName, "SIGNED", "Sent", people~substr(3), stamp, subject, doc, flags)
  do x over here; ignore = self~enter(x[1], "SIGNED", "Unread", mine[1] mine[2], stamp, subject, doc, flags); m = .As400Message~new("*INFO", "", "Mail from" mine[1] mine[2]":" subject~left(60)~strip); m~from = job~string; system~queueOf(x[1])~send(m); end
  return item
/* from outside, by the gateway of the host.  It says SIGNED or UNSIGNED, and this is the only moment when that is decided */
::method receive
  expose system
  use strict arg from, to, subject, lines, trust
  if wordPos(trust, "SIGNED UNSIGNED") = 0 then call as400Escape "ALC0053", "The gateway says SIGNED or UNSIGNED, not" trust"."
  here = .array~new; do t over to; x = self~resolve(t); if x[1] == "" then call as400Escape "ALC0051", t "is nobody here."; here~append(x[1]); end
  doc = self~text("QSECOFR", lines); stamp = date("S") || time("N")~changeStr(":", "")
  do p over here; ignore = self~enter(p, trust, "Unread", from, stamp, subject, doc, ""); if trust == "SIGNED" then do; m = .As400Message~new("*INFO", "", "Mail from" from":" subject~left(60)~strip); m~from = "MAIL"; system~queueOf(p)~send(m); end; end
  return here~items
::method text private                      /* the text of a mail is a document without a folder; only the mail log leads to it */
  expose system
  use strict arg owner, lines
  o = .As400Document~new("M"self~next, "Mail", "", "", lines~section(1)); o~attribute = "MAIL"; o~owner = owner; system~library("QDOC")~add(o); return o~name
::method enter private
  use strict arg owner, box, status, party, stamp, subject, doc, flags
  n = self~next; self~put("QAOSLOG", .array~of(owner, n, box, status, as400Plain(party)~left(64)~strip, stamp, as400Plain(subject)~left(60)~strip, doc, flags)); return n
::method mailOf                            /* the log of a user: records, the latest first */
  expose system
  use strict arg user
  out = .array~new; do r over system~network~rows("QAOSLOG"); if r[1] == user then out~insert(r, .nil); end; return out
::method item                              /* of a user's own log, or a refusal */
  use strict arg user, number
  n = number~right(8, "0"); do r over self~mailOf(user); if r[2] == n then return r~copy; end
  call as400Escape "ALC0054", "There is no item" number "in your mail."
::method linesOf
  expose system
  use strict arg record
  o = system~library("QDOC")~find(record[8], "*DOC"); if o == .nil then return .array~of("(its text is gone)"); return o~lines
::method opened                            /* its status, and the confirmation when one was asked for */
  expose system
  use strict arg job, r
  if r[4] \== "Unread" then return
  r[4] = "Opened"; self~put("QAOSLOG", r)
  if r[9]~pos("C") > 0 & r[3] == "SIGNED" then do; x = self~resolve(r[5]); if x[1] \== "" then do; m = .As400Message~new("*INFO", "", job~userName "has opened:" r[7]); m~from = job~string; system~queueOf(x[1])~send(m); end; end
::method unopened
  use strict arg r
  if r[4] == "Opened" then do; r[4] = "Unread"; self~put("QAOSLOG", r); end
/* as a message of the internet: header, blank line, text.  What the sender typed cannot become a line of the header */
::method asMessage
  expose system
  use strict arg r, user
  nl = "0D0A"x; me = self~entryOf(user); mine = self~mailName(me[1] me[2]); if wordPos(r[4], "Sent Draft") > 0 then do; from = mine; to = ""; do x over r[5]~makeArray(","); if x~strip \== "" then to = to"," self~mailName(x~strip); end; to = to~substr(3); end; else do; from = self~mailName(r[5]); to = mine; end
  t = .MutableBuffer~new; do l over self~linesOf(r); t~append(as400Plain(l), nl); end; t = t~string; set = "us-ascii"; code = "7bit"; if t~verify(xrange("00"x, "7F"x)) > 0 then do; set = "utf-8"; code = "8bit"; end
  d = as400ImapDate(r[6]); day = word("Mon Tue Wed Thu Fri Sat Sun", date("B", r[6]~left(8), "S") // 7 + 1)
  h = "Date:" day"," d~translate(" ", "-")~left(20) || d~substr(21) || nl"From:" from || nl; if to \== "" then h = h"To:" to || nl
  h = h"Subject:" as400HeaderText(r[7]) || nl"Message-ID: <"r[2]"."self~validity"@"system~name~lower">" || nl; if r[9]~pos("I") > 0 then h = h"Importance: high" || nl; if r[9]~pos("P") > 0 then h = h"Sensitivity: personal" || nl
  return h"X-AlchemyOS4-Trust:" r[3] || nl"MIME-Version: 1.0" || nl"Content-Type: text/plain; charset="set || nl"Content-Transfer-Encoding:" code || nl || nl || t
::method mailName private                  /* TOM ALCHEMY4, name@place or Name <name@place> -> "TOM ALCHEMY4" <tom@alchemy4> */
  expose system
  use strict arg text
  t = as400Plain(text)~changeStr('"', "")~changeStr("\", "")~strip; name = ""; a = ""
  if t~pos("<") > 0 then parse var t name "<" a ">"; else if t~pos("@") > 0 then a = t; else do; name = t; parse var t id at .; do r over system~network~rows("QAOKDIR"); if r[1] == id & r[2] == at & r[4] \== "" then a = r[4]; end; if a == "" then a = (id"@"word(at "here", 1))~lower; end
  a = a~strip; if a~pos("@") = 0 | a~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.!#$%&'*+/=?^_`{|}~-@") > 0 then do; name = t~translate("  ", "<>")~space; a = "unknown@invalid"; end
  if name~strip == "" then return a; if name~verify(xrange("20"x, "7E"x)) > 0 then return as400HeaderText(name~strip) "<"a">"; return '"'name~strip'" <'a">"
::method drop
  expose system
  use strict arg user, number
  r = self~item(user, number); ignore = self~take("QAOSLOG", r[1], r[2]); do x over self~file("QAOSLOG")~rows; if x[8] == r[8] then return; end
  o = system~library("QDOC")~find(r[8], "*DOC"); if o \== .nil then o~library~remove(o)
::method draft                             /* keeps a note that is not sent; number: the draft that it replaces, or "" */
  use strict arg job, number, to, subject, lines, flags
  if number \== "" then self~drop(job~userName, number)
  return self~enter(job~userName, "SIGNED", "Draft", to, date("S") || time("N")~changeStr(":", ""), subject, self~text(job~userName, lines), flags)
/* ---- folders and documents ---- */
::method path                              /* LETTERS/YEAR26 in capitals, each part a name of DOS, as in QDLS */
  use strict arg text
  t = text~strip~upper~strip("B", "/"); if t == "" then call as400Escape "ALC0055", "A folder needs a name."
  do p over t~makeArray("/"); self~part(p); end; return t
::method part
  use strict arg p
  parse var p n "." e; if n == "" | n~length > 8 | e~length > 3 | (n || e)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789$#@_-") > 0 | p~countStr(".") > 1 then call as400Escape "ALC0055", "'"p"' is no name of a folder or document: eight characters, and three behind a point."
::method folder                            /* or .nil */
  expose system
  use strict arg path
  do o over system~library("QDOC")~objects("*FLR"); if o~path == path then return o; end; return .nil
::method folderFor                         /* or a refusal */
  use strict arg job, path, need = "*USE"
  p = self~path(path); f = self~folder(p); if f == .nil then call as400Escape "ALC0055", "There is no folder" p"."
  f~require(job, need); return f
::method document                          /* or .nil */
  expose system
  use strict arg folder, name
  do o over system~library("QDOC")~objects("*DOC"); if o~document == name~upper & o~folder == folder~path & o~document \== "" then return o; end; return .nil
::method documentFor
  use strict arg job, path, name, need = "*USE"
  f = self~folderFor(job, path); d = self~document(f, name~strip); if d == .nil then call as400Escape "ALC0055", "There is no document" name~upper "in folder" f~path"."
  d~require(job, need); return d
::method newFolder
  expose system
  use strict arg job, path, text, public
  p = self~path(path); if self~folder(p) \== .nil then call as400Escape "ALC0055", "There is a folder" p "already."
  if p~pos("/") > 0 then ignore = self~folderFor(job, p~left(p~lastPos("/") - 1), "*OBJOPR *ADD")
  o = .As400Folder~new("F"self~next, text, p); o~owner = job~user~ownerOfNew; o~grant("*PUBLIC", public); system~library("QDOC")~add(o); return o
::method newDocument                       /* everybody may do with it what everybody may do with its folder */
  expose system
  use strict arg job, path, name, text, lines, replace = .false
  f = self~folderFor(job, path, "*OBJOPR *ADD"); n = name~strip~upper; self~part(n); d = self~document(f, n)
  if d \== .nil then do; if \replace then call as400Escape "ALC0055", "There is a document" n "in" f~path "already."; d~require(job, "*OBJOPR *UPD"); d~lines = lines; d~touched; return d; end
  o = .As400Document~new("D"self~next, text, f~path, n, lines); o~owner = job~user~ownerOfNew; o~public = f~public; o~list = f~list; do u over f~authorities~allIndexes; o~grant(u, f~authorities[u]); end; system~library("QDOC")~add(o); return o
/* ---- the calendar ---- */
::method day                               /* *CURRENT, mmddyy as in CHGJOB, or yyyymmdd -> yyyymmdd */
  use strict arg text
  t = text~strip~upper; if t == "*CURRENT" then return date("S"); signal on syntax name wrong
  if t~length = 6 & t~datatype("W") then t = date("S", t~left(2)"/"t~substr(3, 2)"/"t~right(2), "U"); return date("S", t, "S")
wrong:
  call as400Escape "ALC0056", "'"text"' is no day: mmddyy, yyyymmdd or *CURRENT."
::method appointments                      /* of a user on a day, by time */
  use strict arg user, day
  a = .array~new; do r over self~file("QAOCAL")~rows; if r[1] == user & r[3] == day then a~append(r); end
  return a~sortWith(.As400ByTime~new)
::method busy                              /* the appointment that is in the way, or .nil */
  use strict arg user, day, from, to
  do r over self~appointments(user, day); if from < r[5] & to > r[4] then return r; end; return .nil
::class As400ByTime mixinclass Comparator
::method compare
  use strict arg a, b
  return (a[4] || a[2])~compareTo(b[4] || b[2])
::routine as400Plain public                /* one line of what comes from outside: no control characters */
  use strict arg t
  return t~translate(copies(" ", 32) || xrange("20"x, "FF"x))
::routine as400HeaderText public           /* a text for a header (RFC 2047) */
  use strict arg t
  t = as400Plain(t); if t~verify(xrange("20"x, "7E"x)) = 0 then return t; out = ""
  do while t \== ""; n = min(42, t~length); do while n > 1 & n < t~length & t~substr(n + 1, 1) >>= "80"x & t~substr(n + 1, 1) << "C0"x; n -= 1; end; out = out "=?utf-8?B?"t~left(n)~encodeBase64"?="; t = t~substr(n + 1); end; return out~strip
::routine as400Zone public                 /* how far this machine is from UTC now: +0100 */
  numeric digits 20; m = time("O") % 60000000; s = "+"; if m < 0 then s = "-"; m = abs(m); return s || (m % 60)~right(2, "0") || (m // 60)~right(2, "0")
::routine as400ImapDate public             /* yyyymmddhhmmss -> 28-Dec-2026 13:45:00 +0000 */
  use strict arg s
  return s~substr(7, 2)"-"word("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec", s~substr(5, 2))"-"s~left(4) s~substr(9, 2)":"s~substr(11, 2)":"s~substr(13, 2) as400Zone()
::routine as400When                        /* yyyymmddhhmmss -> mm/dd/yy hh:mm */
  use strict arg s
  return s~substr(5, 2)"/"s~substr(7, 2)"/"s~substr(3, 2) s~substr(9, 2)":"s~substr(11, 2)

/* a letter for each record: &FIELD of the shell */
::class As400Merge public inherit As400Module
::method init
  expose shell names
  use strict arg shell, names
  names = names~sortWith(.As400ByLength~new)                                /* the longest first: &CUSTNO is not &CUST and NO */
  do l over shell; at = 1
    do forever; k = l~pos("&", at); if k = 0 then leave; at = k + 1; w = l~substr(k + 1); n = w~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_$#@"); if n = 0 then n = w~length + 1; if n = 1 then iterate; w = w~left(n - 1)~upper
      found = .false; do x over names; found = found | w == x; end; if \found then call as400Escape "ALC0057", "The shell names &"w", and the data has no such field:" names~toString("L", " ")"."; end
  end
::method letter
  expose shell names
  use strict arg record                    /* .Directory name -> value */
  out = .array~new
  do l over shell; t = ""
    do while l \== ""; parse var l a "&" b; if a == l then do; t = t || l; leave; end; hit = ""
      do n over names; if b~upper~abbrev(n) then if b~substr(n~length + 1, 1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_$#@") > 0 | b~length = n~length then do; hit = n; leave; end; end
      if hit == "" then do; t = t || a"&"; l = b; end; else do; t = t || a || record[hit]; l = b~substr(hit~length + 1); if l~left(1) == "." & l~substr(2, 1) == "." then l = l~substr(2); end
    end
    out~append(t~strip("T"))
  end
  return out
::class As400ByLength mixinclass Comparator
::method compare
  use strict arg a, b
  return b~length - a~length

/* the screen for a note */
::class As400NoteForm public subclass As400Form
::constant FLAGS "PERS:P PRTY:I ACTN:A CNFD:C"
::method init
  expose office draft
  use strict arg office, to = "", copy = "", subject = "", lines = (.array~new), flags = "", draft = ""
  self~init:super("NOTE", "Send a Note"); v = self~values; v["SUBJ"] = subject~left(50)~strip
  do x over .array~of("TO", "CC"); t = to; if x == "CC" then t = copy; if t~pos("@") > 0 | t~pos(",") > 0 then do; v[x"USR"] = t; v[x"ADR"] = ""; end; else do; v[x"USR"] = t~word(1); v[x"ADR"] = t~word(2); end; end
  do f over self~FLAGS~makeArray(" "); parse var f n ":" l; v[n] = word("N Y", 1 + (flags~pos(l) > 0)); end
  do i = 1 to 9; l = lines[i]; if l == .nil then l = ""; v["T"i~right(2, "0")] = l~left(78)~strip("T"); end
::method people private
  use strict arg x
  u = self~values[x"USR"]~strip; a = self~values[x"ADR"]~strip; out = .array~new; if u == "" then return out
  if a \== "" & u~pos(",") = 0 then return .array~of(u a); do p over u~makeArray(","); if p~strip \== "" then out~append(p~strip); end; return out
::method key
  expose office draft
  use strict arg job, key
  v = self~values; flags = ""; do f over self~FLAGS~makeArray(" "); parse var f n ":" l; x = v[n]~strip~upper; if wordPos(x, "Y N") = 0 then do; self~message = "Y or N, not '" || x"'."; return .nil; end; if x == "Y" then flags = flags || l; end
  lines = .array~new; do i = 1 to 9; lines~append(v["T"i~right(2, "0")]); end; do while lines~items > 0; if lines~lastItem \== "" then leave; lines~delete(lines~items); end
  to = self~people("TO"); to~appendAll(self~people("CC")); signal on syntax name wrong
  select case key
    when "F6" then do; ignore = office~draft(job, draft, to~toString("L", ", "), v["SUBJ"], lines, flags); self~message = "The note is kept as a draft."; self~done = .true; end
    when "F10" then do; ignore = office~send(job, to, v["SUBJ"], lines, flags); if draft \== "" then office~drop(job~userName, draft); self~message = "The note is sent."; self~done = .true; end
    otherwise self~message = "F10 sends it, F6 keeps it."
  end
  return .nil
wrong:
  self~message = as400Caught(condition("O"))~string; return .nil

/* ---- the commands ---- */
::class As400OfficeCommands public mixinclass Object
::method office private
  return self~system~office
::method pairs private                     /* ((TOM HERE) (ANN THERE)), (TOM HERE), or TOM -> .Array of texts */
  use strict arg list
  if list~items = 0 then return .array~new; out = .array~new; one = ""
  do x over list; t = x~text; if t~left(1) == "(" then out~append(t~strip("L", "(")~strip("T", ")")~changeStr("'", "")); else one = one t; end
  if one \== "" then out~append(one~strip); return out
::method do_strofc
  use strict arg job, p
  ignore = self~office; job~goTo = self~system~qsys~find("OFFICE", "*MENU")
/* directory */
::method do_wrkdire
  use strict arg job, p
  w = .As400WorkList~new("Work with Directory Entries", "User ID  Address  Profile    Internet address              Description", "(nobody)"); w~option(2, "Change", "CHGDIRE USRID((&ID))")~option(4, "Remove", "RMVDIRE USRID((&ID))")~option(8, "Send note", "SNDNOTE TO('&ID')")
  ignore = self~office~entryOf(job~userName)
  do r over self~office~file("QAOKDIR")~rows; w~row(r[1]~left(8) r[2]~left(8) r[3]~left(10) r[4]~left(29) r[5]~left(16), "ID", r[1] r[2]); end; job~work(w)
::method entry private
  use strict arg p
  a = self~pairs(p["USRID"]); if a~items \= 1 then call as400Escape "CPD0084", "USRID is a user ID and an address."; parse upper value a[1] with id at more; if at == "" | more \== "" | id~length > 8 | at~length > 8 then call as400Escape "CPD0084", "USRID is a user ID and an address, eight characters each."; return .array~of(id, at)
::method do_adddire
  use strict arg job, p
  self~special(job, "ADDDIRE", "*SECADM"); k = self~entry(p); o = self~office; do r over o~file("QAOKDIR")~rows; if r[1] == k[1] & r[2] == k[2] then call as400Escape "ALC0051", k[1] k[2] "is in the directory already."; end
  u = p["USER"]; if u == "*NONE" then u = ""; if u \== "" then do; ignore = self~system~user(u); do r over o~file("QAOKDIR")~rows; if r[3] == u then call as400Escape "ALC0051", u "is in the directory as" r[1] r[2]"."; end; end
  self~addressOnly(p["INTERNET"], ""); o~put("QAOKDIR", .array~of(k[1], k[2], u, p["INTERNET"]~lower, p["USRD"]~left(50)~strip)); job~complete(k[1] k[2] "is in the directory.")
::method addressOnly private               /* one internet address, one person */
  use strict arg a, but
  if a == "" then return; x = self~office~resolve(a); if a~pos("@") = 0 then call as400Escape "ALC0051", "'"a"' is no internet address."; if x[1] \== "" & x[2] \== but then call as400Escape "ALC0051", a "belongs to" x[2]"."
::method do_chgdire
  use strict arg job, p
  self~special(job, "CHGDIRE", "*SECADM"); k = self~entry(p); o = self~office; r = .nil; do x over o~file("QAOKDIR")~rows; if x[1] == k[1] & x[2] == k[2] then r = x; end; if r == .nil then call as400Escape "ALC0051", k[1] k[2] "is not in the directory."
  if p["INTERNET"] \== "*SAME" then do; a = p["INTERNET"]~lower; if a == "*none" then a = ""; self~addressOnly(a, k[1] k[2]); r[4] = a; end; if p["USRD"] \== "*SAME" then r[5] = p["USRD"]~left(50)~strip; o~put("QAOKDIR", r); job~complete(k[1] k[2] "is changed.")
::method do_rmvdire
  use strict arg job, p
  self~special(job, "RMVDIRE", "*SECADM"); k = self~entry(p); if \self~office~take("QAOKDIR", k[1], k[2]) then call as400Escape "ALC0051", k[1] k[2] "is not in the directory."; job~complete(k[1] k[2] "is not in the directory any more.")
/* mail */
::method do_snddst
  use strict arg job, p
  to = self~pairs(p["TOUSRID"]); do x over self~pairs(p["TOINTNET"]); if x~pos("@") = 0 then call as400Escape "ALC0051", "'" || x"' is no internet address."; to~append(x); end
  if p["TYPE"] == "*DOC" then do; d = self~office~documentFor(job, p["FLR"], p["DOC"]); lines = d~lines; end; else lines = as400Wrapped(p["LONGMSG"])
  f = ""; if p["PTY"] == "*YES" then f = "I"; ignore = self~office~send(job, to, p["DSTD"], lines, f); job~complete("The distribution is sent.")
::method do_sndsmtpemm
  use strict arg job, p
  to = .array~new; do x over self~pairs(p["RCP"]); a = x~word(1); if a~pos("@") = 0 then call as400Escape "ALC0051", "'"a"' is no internet address."; if x~words > 1 then if wordPos(x~word(2)~upper, "*PRI *CC") = 0 then call as400Escape "ALC0052", "A recipient is *PRI or *CC here, not" x~word(2)"."; to~append(a); end
  ignore = self~office~send(job, to, p["SUBJECT"], as400Wrapped(p["NOTE"])); job~complete("The message is sent.")
::method do_wrkmai
  use strict arg job, p
  b = p["BOX"]; t = "Work with Mail"; if b == "*UNSIGNED" then t = "Work with Unsigned Mail from Outside"
  w = .As400WorkList~new(t, "Status   From / To              Date     Time   Description", "(no mail)"); w~option(1, "Send", "SNDNOTE ITEM(&N) MODE(*SEND)")~option(2, "Revise", "SNDNOTE ITEM(&N) MODE(*REVISE)")~option(4, "Delete", "DLTMAI ITEM(&N)")~option(5, "View", "DSPMAI ITEM(&N)")~option(6, "Print", "PRTMAI ITEM(&N)")~option(8, "Details", "DSPMAI ITEM(&N) DETAIL(*YES)")~option(9, "Forward", "SNDNOTE ITEM(&N) MODE(*FORWARD)")~option(10, "Reply", "SNDNOTE ITEM(&N) MODE(*REPLY)")
  if b == "*SIGNED" then w~key("F11", "Unsigned mail", "WRKMAI BOX(*UNSIGNED)"); else w~key("F11", "Signed mail", "WRKMAI")
  do r over self~office~mailOf(job~userName); if "*"r[3] \== b then iterate; w~row(r[4]~left(8) r[5]~left(22) as400When(r[6]) "" r[7]~left(26), "N", r[2] + 0); end; job~work(w)
::method do_dspmai
  use strict arg job, p
  o = self~office; r = o~item(job~userName, p["ITEM"]); if r[3] == "UNSIGNED" then job~show("UNSIGNED, from outside: nobody here says that this sender wrote it.")
  job~show(word("From: To:", 1 + (wordPos(r[4], "Sent Draft") > 0))~left(9) r[5]); job~show("Date:    " as400When(r[6])); job~show("Subject: " r[7])
  if p["DETAIL"] == "*YES" then do; job~show("Item:    " r[2] + 0 r[4] r[3]); f = ""; do x over "P:personal I:priority A:action_required C:confirmation"~makeArray(" "); if r[9]~pos(x~left(1)) > 0 then f = f x~substr(3)~translate(" ", "_")","; end; job~show("Marked:  " f~strip~strip("T", ",")); return; end
  job~show(""); do l over o~linesOf(r); job~show(as400Plain(l)); end; o~opened(job, r)
::method do_prtmai
  use strict arg job, p
  o = self~office; r = o~item(job~userName, p["ITEM"]); a = .array~of("From / To:" r[5], "Date:     " as400When(r[6]), "Subject:  " r[7], ""); do l over o~linesOf(r); a~append(as400Plain(l)); end
  f = self~system~library("QGPL")~find("QPRINT", "*OUTQ")~spool("QPMAIL", job~string, a); job~complete("The mail is spooled file" f~number".")
::method do_dltmai
  use strict arg job, p
  self~office~drop(job~userName, p["ITEM"]); job~complete("The item is deleted.")
::method do_sndnote
  use strict arg job, p
  o = self~office; m = p["MODE"]; if p["ITEM"] == "" then do; if m \== "*NEW" then call as400Escape "CPD0071", "MODE needs ITEM."; job~fill(.As400NoteForm~new(o, p["TO"])); return; end
  r = o~item(job~userName, p["ITEM"]); lines = o~linesOf(r); draft = r[4] == "Draft"
  if wordPos(m, "*SEND *REVISE") > 0 & \draft then call as400Escape "ALC0054", "Only a draft can be sent or revised; that one is" r[4]"."
  select case m
    when "*SEND" then do; to = .array~new; do x over r[5]~makeArray(","); if x~strip \== "" then to~append(x~strip); end; ignore = o~send(job, to, r[7], lines, r[9]); o~drop(job~userName, r[2]); job~complete("The note is sent."); end
    when "*REVISE" then do; if lines~items > 9 then call as400Escape "ALC0054", "The note has more lines than the screen."; job~fill(.As400NoteForm~new(o, r[5], "", r[7], lines, r[9], r[2])); end
    when "*FORWARD" then do; a = .array~of("Forwarded from" r[5]":"); if r[3] == "UNSIGNED" then a[1] = "Forwarded, UNSIGNED, said to be from" r[5]":"; do l over lines; if a~items = 9 then do; a[9] = "(it goes on)"; leave; end; a~append("> "l~left(76)~strip("T")); end; job~fill(.As400NoteForm~new(o, "", "", "FW:" r[7], a)); end
    otherwise do; if r[4] == "Sent" | draft then call as400Escape "ALC0054", "A reply answers mail that came."; s = r[7]; if \s~abbrev("RE:") then s = "RE:" s; o~opened(job, r); job~fill(.As400NoteForm~new(o, r[5], "", s)); end
  end
/* calendar */
::method do_wrkcal
  use strict arg job, p
  o = self~office; d = o~day(p["DATE"]); n = date("B", d, "S"); w = .As400WorkList~new("Calendar of" job~userName date("W", d, "S") date("N", d, "S"), "Time         Item     What                                        Made by", "(nothing)")
  w~option(4, "Remove", "RMVCALITM ITEM(&N)"); w~key("F11", "Next day", "WRKCAL DATE("date("S", n + 1, "B")")"); w~key("F15", "Day before", "WRKCAL DATE("date("S", n - 1, "B")")")
  a = o~appointments(job~userName, d); k = 1
  do h = 8 to 18
    t = h~right(2, "0")"00"; if h > 8 & k > 1 then if a[k] \== .nil then if a[k - 1][5] > t & a[k][4] >= (h + 1)~right(2, "0")"00" then iterate
    any = .false; do while a[k] \== .nil; if a[k][4] >= (h + 1)~right(2, "0")"00" & h < 18 then leave; r = a[k]; w~row(r[4]~insert(":", 2)"-"r[5]~insert(":", 2) "" (r[2] + 0)~right(6) " "r[6]~left(43) r[7], "N", r[2] + 0); any = .true; k += 1; end
    if \any then w~row(t~insert(":", 2), "N", "0")
  end
  job~work(w)
::method do_addcalitm                      /* also into the calendars of others; when somebody has no time, nobody gets it */
  use strict arg job, p
  o = self~office; d = o~day(p["DATE"]); do n over .array~of("FROMTIME", "TOTIME"); t = p[n]~right(4, "0"); if \t~datatype("W") | t~left(2) > 23 | t~right(2) > 59 | t~length \= 4 then call as400Escape "ALC0056", p[n] "is no time: hhmm."; p[n] = t; end
  if p["FROMTIME"] >= p["TOTIME"] then call as400Escape "ALC0056", "It ends before it begins."
  who = .array~of(job~userName); do x over self~pairs(p["WITH"]); names = x~makeArray(" "); do r over o~file("QAOKDIR")~rows; if r[1] r[2] == x~upper then names = .array~of(x); end; do one over names; y = o~resolve(one); if y[1] == "" then call as400Escape "ALC0056", one "has no calendar here."; if \who~hasItem(y[1]) then who~append(y[1]); end; end
  if p["CONFLICT"] == "*NO" then do u over who; b = o~busy(u, d, p["FROMTIME"], p["TOTIME"]); if b \== .nil then call as400Escape "ALC0056", u "has no time from" b[4]~insert(":", 2) "to" b[5]~insert(":", 2)".  CONFLICT(*YES) enters it all the same."; end
  do u over who; o~put("QAOCAL", .array~of(u, o~next, d, p["FROMTIME"], p["TOTIME"], as400Plain(p["DESC"])~left(50)~strip, job~userName)); end
  job~complete("It is in" who~items "calendars.")
::method do_rmvcalitm
  use strict arg job, p
  if \self~office~take("QAOCAL", job~userName, p["ITEM"]~right(8, "0")) then call as400Escape "ALC0056", "There is no item" p["ITEM"] "in your calendar."; job~complete("The item is removed.")
/* documents and folders */
::method do_crtflr
  use strict arg job, p
  f = self~office~newFolder(job, p["FLR"], p["TEXT"], p["AUT"]); job~complete("Folder" f~path "is created.")
::method do_wrkflr
  use strict arg job, p
  o = self~office; w = .As400WorkList~new("Work with Folders", "Folder                                   Text", "(no folder that you may see)"); w~option(4, "Delete", "DLTDLO FLR('&F')")~option(5, "Documents", "WRKDOC FLR('&F')")~option(8, "Description", "DSPOBJD OBJ(QDOC/&O) OBJTYPE(*FLR)")~option(13, "Authority", "DSPOBJAUT OBJ(QDOC/&O) OBJTYPE(*FLR)")
  a = .array~new; do f over self~system~library("QDOC")~objects("*FLR"); if job~rightsTo(f)~hasIndex("*READ") then a~append(f~path~left(80) || f~name); end
  do x over a~sort; f = self~system~library("QDOC")~find(x~substr(81), "*FLR"); w~row(f~path~left(40) f~text~left(30), "F", f~path, "O", f~name); end; job~work(w)
::method do_wrkdoc
  use strict arg job, p
  o = self~office; f = o~folderFor(job, p["FLR"]); w = .As400WorkList~new("Work with Documents in" f~path, "Document      Lines  Changed           Text", "(no documents)"); w~option(2, "Revise", "EDTDOC DOC('&D') FLR('"f~path"')")~option(4, "Delete", "DLTDLO DLO('&D') FLR('"f~path"')")~option(5, "Display", "DSPDOC DOC('&D') FLR('"f~path"')")~option(6, "Print", "PRTDOC DOC('&D') FLR('"f~path"')")~option(9, "Send, TOUSRID() below", "SNDDST TYPE(*DOC) DOC('&D') FLR('"f~path"') DSTD('&D')")
  a = .array~new; do d over self~system~library("QDOC")~objects("*DOC"); if d~folder == f~path & job~rightsTo(d)~hasIndex("*READ") then a~append(d~document~left(12) || d~name); end
  do x over a~sort; d = self~system~library("QDOC")~find(x~substr(13), "*DOC"); w~row(d~document~left(13) d~lines~items~right(5) "" d~changed~left(17) d~text~left(30), "D", d~document); end; job~work(w)
::method do_crtdoc
  use strict arg job, p
  l = .array~new; if p["SRCFILE"] \== .nil then l = self~sourceOf(job, p["SRCFILE"], p["SRCMBR"], p["DOC"]~word(1)~translate(" ", ".")~word(1)); d = self~office~newDocument(job, p["FLR"], p["DOC"], p["TEXT"], l~section(1)); job~complete("Document" d~called "is created.")
::method do_edtdoc
  use strict arg job, p
  d = self~office~documentFor(job, p["FLR"], p["DOC"], "*OBJOPR *READ *UPD"); job~fill(.As400TextForm~new(d~called, d~lines, d))
::method do_dspdoc
  use strict arg job, p
  do l over self~office~documentFor(job, p["FLR"], p["DOC"])~lines; job~show(l~changeStr("0C"x, "")); end
::method do_prtdoc
  use strict arg job, p
  d = self~office~documentFor(job, p["FLR"], p["DOC"]); f = self~system~library("QGPL")~find("QPRINT", "*OUTQ")~spool("QPDOC", job~string, d~lines~section(1)); job~complete("The document is spooled file" f~number".")
::method do_dltdlo
  use strict arg job, p
  o = self~office; q = self~system~library("QDOC"); if p["DLO"] \== "" then do; d = o~documentFor(job, p["FLR"], p["DLO"], "*OBJEXIST"); q~remove(d); job~complete("Document" d~called "is deleted."); return; end
  f = o~folderFor(job, p["FLR"], "*OBJEXIST"); do x over q~objects; if x~isA(.As400Document) then do; if x~folder == f~path then call as400Escape "ALC0055", "Folder" f~path "is not empty."; end; else if x~path~abbrev(f~path"/") then call as400Escape "ALC0055", "Folder" f~path "is not empty."; end; q~remove(f); job~complete("Folder" f~path "is deleted.")
/* a shell and records of a file, or lines of a document with commas, its first line the names */
::method do_mrgdoc
  use strict arg job, p
  o = self~office; shell = o~documentFor(job, p["SHLFLR"], p["SHLDOC"]); records = .array~new; names = .array~new
  if p["DTATYPE"] == "*FILE" then do
    if p["DTAFILE"] == .nil then call as400Escape "CPD0071", "DTATYPE(*FILE) needs DTAFILE."; f = self~table(job, p["DTAFILE"]); self~system~locks~need(job, f, "*SHRRD"); do x over f~definition~fields; names~append(x~name); end
    do r over f~rows; d = .directory~new; i = 0; do n over names; i += 1; d[n] = r[i]; end; records~append(d); end
  end
  else do
    if p["DTADOC"] == "" then call as400Escape "CPD0071", "DTATYPE(*DOC) needs DTADOC."; x = p["DTAFLR"]; if x == "" then x = p["SHLFLR"]; l = o~documentFor(job, x, p["DTADOC"])~lines~section(1); if l~items = 0 then call as400Escape "ALC0057", "The data document is empty."
    do n over l[1]~makeArray(","); names~append(n~strip~upper); end; l~delete(1)
    do r over l; if r~strip == "" then iterate; d = .directory~new; v = r~makeArray(","); i = 0; do n over names; i += 1; d[n] = ""; if v[i] \== .nil then d[n] = v[i]~strip; end; records~append(d); end
  end
  if records~items = 0 then call as400Escape "ALC0057", "The data has no records."
  m = .As400Merge~new(shell~lines, names); out = .array~new; first = .true
  do d over records; a = m~letter(d); if a~items = 0 then a~append(""); if \first then a[1] = "0C"x || a[1]; first = .false; out~appendAll(a); end
  if p["OUTDOC"] == "" then do; q = self~find(job, p["OUTQ"], "*OUTQ", "*OBJOPR *READ *ADD"); f = q~spool("QPMERGE", job~string, out); job~complete(records~items "letters are in spooled file" f~number "of" q~qualified"."); return; end
  x = p["OUTFLR"]; if x == "" then x = p["SHLFLR"]; d = o~newDocument(job, x, p["OUTDOC"], "Merged from" shell~document, out, p["RPLDOC"] == "*YES"); job~complete(records~items "letters are in document" d~called".")
::routine as400Wrapped public              /* a long text as lines of 78 */
  use strict arg t
  out = .array~new; line = ""
  do w over t~makeArray(" "); if line \== "" & line~length + w~length + 1 > 78 then do; out~append(line); line = ""; end; if line == "" then line = w; else line = line w; do while line~length > 78; out~append(line~left(78)); line = line~substr(79); end; end
  if line \== "" then out~append(line); return out
