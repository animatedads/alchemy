/* As400Objects.cls - the types: library, data area, data queue, message queue, output queue, job queue, user profile, program, command.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "As400Core.cls"

/* *LIB: objects by type and name.  A library is a schema: its files are tables of its own database (As400Database.cls). */
::class As400Library public subclass As400Object
::constant TYPE "*LIB"
::attribute database                       /* As400LibraryDatabase */
::attribute asp                            /* the independent ASP that it is in, or "" (As400PowerHa.cls) */
::method init
  expose objects
  use strict arg name, text = ""
  self~init:super(name, text)
  objects = .directory~new; self~database = .nil; self~asp = ""; self~attribute = "PROD"
::method find                              /* or .nil */
  expose objects
  use strict arg name, type
  return objects[type~upper name~upper]
::method add
  expose objects
  use strict arg object
  if object~type == "*LIB" then if self~find(object~name, "*LIB") \== .nil then call as400Escape "CPF2111", "Library" object~name "already exists."
  if self~find(object~name, object~type) \== .nil then call as400Escape "CPF5813", "There is already" object~name object~type "in library" self~name"."
  object~library = self
  objects[object~type object~name] = object
  return object
::method remove                            /* the object is gone, and what belongs to it */
  expose objects
  use strict arg object
  object~destroyed
  objects~remove(object~type object~name)
::method release                           /* it goes to another library, or gets another name */
  expose objects
  use strict arg object
  objects~remove(object~type object~name)
::method objects                           /* in order; of one type, or of all */
  expose objects
  use strict arg type = "*ALL"
  out = .array~new
  do k over objects~allIndexes~sort
    if type == "*ALL" | k~word(1) == type~upper then out~append(objects[k])
  end
  return out

/* *DTAARA */
::class As400DataArea public subclass As400Object
::constant TYPE "*DTAARA"
::attribute kind                           /* *CHAR *DEC *LGL */
::attribute length
::attribute decimals
::method init
  expose value
  use strict arg name, text = "", kind = "*CHAR", length = 32, decimals = 0, first = ""
  self~init:super(name, text)
  self~kind = kind~upper; self~length = length; self~decimals = decimals; self~attribute = ""
  value = ""
  select case self~kind
    when "*CHAR" then if \length~datatype("W") | length < 1 | length > 2000 then call as400Escape "CPF1047", "The length of a character data area is 1 to 2000, not" length"."
    when "*DEC" then if \length~datatype("W") | \decimals~datatype("W") | length < 1 | length > 24 | decimals > 9 | decimals > length then call as400Escape "CPF1047", "A decimal data area has up to 24 digits, 9 of them decimals; not" length decimals"."
    when "*LGL" then self~length = 1
    otherwise call as400Escape "CPF1008", kind "is no type of a data area: *CHAR *DEC *LGL."
  end
  if first == "" & self~kind == "*DEC" then first = 0
  if first == "" & self~kind == "*LGL" then first = "0"
  self~value = first
::method value
  expose value
  use strict arg from = 1, n = (self~length)
  if self~kind == "*DEC" then return value
  if from < 1 | from + n - 1 > self~length then call as400Escape "CPF1089", "Place" from "with" n "characters is not inside of" self~qualified"."
  return value~substr(from, n)
::method "value="
  expose value
  use strict arg v
  select case self~kind
    when "*DEC" then do
      numeric digits 40
      if \v~datatype("N") then call as400Escape "CPF1138", "'"v"' is no number for" self~qualified"."
      n = v * 10 ** self~decimals
      if n \= n~trunc | n~abs >= 10 ** self~length then call as400Escape "CPF1155", v "does not fit" self~qualified "("self~length self~decimals")."
      value = v~format(, self~decimals)~strip
    end
    when "*LGL" then do
      if wordPos(v, "0 1") = 0 then call as400Escape "CPF1026", "A logical data area holds 0 or 1."
      value = v
    end
    otherwise do
      if v~length > self~length then call as400Escape "CPF1155", v~length "characters do not fit" self~qualified", which has" self~length"."
      value = v~left(self~length)
    end
  end
  self~touched
::method change                            /* a part of it */
  expose value
  use strict arg from, n, v
  if self~kind \== "*CHAR" then call as400Escape "CPF1087", "Only a character data area has parts."
  if from < 1 | from + n - 1 > self~length then call as400Escape "CPF1089", "Place" from "with" n "characters is not inside of" self~qualified"."
  self~value = value~overlay(v~left(n), from, n)
::method describe
  out = self~describe:super
  n = self~length; if self~kind == "*DEC" then n = n self~decimals
  out~append("Value  . . . :" self~kind"("n") '"self~value~strip("T")"'")
  return out
::method state
  d = self~state:super
  d["KIND"] = self~kind; d["LENGTH"] = self~length; d["DECIMALS"] = self~decimals; d["VALUE"] = self~value
  return d
::method restore
  use strict arg d
  self~kind = d["KIND"]; self~length = d["LENGTH"]; self~decimals = d["DECIMALS"]; self~value = d["VALUE"]
  self~restore:super(d)

/* *DTAQ: entries in the order they came, the last one first, or by a key */
::class As400DataQueue public subclass As400Object
::constant TYPE "*DTAQ"
::attribute sequence                       /* *FIFO *LIFO *KEYED */
::attribute maxLength
::attribute keyLength
::attribute senderId                       /* SENDERID(*YES): each entry says who sent it */
::method init
  expose entries
  use strict arg name, text = "", maxLength = 80, sequence = "*FIFO", keyLength = 0, senderId = .false
  self~init:super(name, text)
  entries = .array~new; self~senderId = senderId
  self~maxLength = maxLength; self~sequence = sequence~upper; self~keyLength = keyLength
  if wordPos(self~sequence, "*FIFO *LIFO *KEYED") = 0 then call as400Escape "CPF9502", sequence "is no order of a data queue: *FIFO *LIFO *KEYED."
  if (self~sequence == "*KEYED") \= (keyLength > 0) then call as400Escape "CPF9502", "A *KEYED data queue has a key length, and only that one."
::method items
  expose entries
  return entries~items
::method entries
  expose entries
  return entries~section(1)
::method send
  expose entries
  use strict arg data, key = "", job = .nil
  if data~length > self~maxLength then call as400Escape "CPF9506", data~length "characters are too many for" self~qualified", which takes" self~maxLength"."
  if key~length > self~keyLength then call as400Escape "CPF9506", "The key has" key~length "characters, and" self~qualified "takes" self~keyLength"."
  who = ""; if self~senderId & job \== .nil then who = job~string job~userName; e = .As400QueueEntry~new(data, key~left(self~keyLength), who, date("I") time("N"))
  if self~sequence \== "*KEYED" then entries~append(e)
  else do                                  /* behind the last one with the same or a lower key */
    at = .nil
    do x over entries~allIndexes; if entries[x]~key <<= e~key then at = x; end
    entries~insert(e, at)
  end
/* the next entry, taken off, or .nil.  By key: EQ NE LT LE GT GE */
::method receive
  expose entries
  use strict arg order = "", key = ""
  at = self~placeOf(order, key); if at = 0 then return .nil
  e = entries[at]; entries~delete(at)
  return e
::method peek                              /* the same one, and it stays */
  expose entries
  use strict arg order = "", key = ""
  at = self~placeOf(order, key); if at = 0 then return .nil; return entries[at]
::method take                              /* this entry, if it is still there */
  expose entries
  use strict arg e
  do i = 1 to entries~items; if entries[i] == e then do; entries~delete(i); return .true; end; end; return .false
::method fits                              /* does a key stand so to another one? */
  use strict arg have, order, key
  return keyFits(have, order, key)
::method clearBy                           /* all entries whose keys are so */
  expose entries
  use strict arg order, key
  k = key~left(self~keyLength); do x = entries~items to 1 by -1; if keyFits(entries[x]~key, order, k) then entries~delete(x); end
::method placeOf                           /* of that entry, or 0 */
  expose entries
  use strict arg order = "", key = ""
  if entries~items = 0 then return 0
  at = 1
  if self~sequence == "*LIFO" then at = entries~items
  if self~sequence == "*KEYED" & order \== "" then do
    at = 0; k = key~left(self~keyLength)
    do x over entries~allIndexes
      if keyFits(entries[x]~key, order, k) then do; at = x; leave; end
    end
  end
  return at
::method clear
  expose entries
  entries~empty
::method describe
  out = self~describe:super
  out~append("Entries  . . :" self~items", in the order" self~sequence", up to" self~maxLength "characters")
  return out
::method state
  expose entries
  d = self~state:super
  d["SEQUENCE"] = self~sequence; d["MAXLENGTH"] = self~maxLength; d["KEYLENGTH"] = self~keyLength
  n = 0; do e over entries; n += 1; d["E."n] = e~key || e~data; d["S."n] = e~at e~sender; end; d["ENTRIES"] = n; d["SENDERID"] = self~senderId
  return d
::method restore
  expose entries
  use strict arg d
  self~sequence = d["SEQUENCE"]; self~maxLength = d["MAXLENGTH"]; self~keyLength = d["KEYLENGTH"]
  self~senderId = d["SENDERID"] == "1"; do n = 1 to d["ENTRIES"]; e = d["E."n]; w = d["S."n]; if w == .nil then w = ""; entries~append(.As400QueueEntry~new(e~substr(self~keyLength + 1), e~left(self~keyLength), w~substr(21), w~left(19)~strip)); end      /* before v0.1-dev77 no S. */
  self~restore:super(d)
::class As400QueueEntry public inherit As400Module
::attribute data get
::attribute key get
::attribute sender get                     /* NUMBER/USER/JOB CURRENTUSER, or "" */
::attribute at get                         /* when it came, or "" */
::method init
  expose data key sender at
  use strict arg data, key = "", sender = "", at = ""
::routine keyFits
  use strict arg have, order, k
  select case order~upper
    when "EQ" then return have == k
    when "NE" then return have \== k
    when "LT" then return have << k
    when "LE" then return have <<= k
    when "GT" then return have >> k
    when "GE" then return have >>= k
    otherwise call as400Escape "CPF9504", order "is no order of a key: EQ NE LT LE GT GE."
  end

/* *MSGQ */
::class As400MessageQueue public subclass As400Object
::constant TYPE "*MSGQ"
::attribute messages get
::method init
  expose messages
  use strict arg name, text = ""
  self~init:super(name, text); messages = .array~new; self~public = "*OBJOPR *ADD"      /* anybody can send; to read needs more */
::method send
  expose messages
  use strict arg message
  messages~append(message)
::method clear
  expose messages
  messages~empty
::method state
  expose messages
  d = self~state:super; n = 0
  do m over messages; n += 1; d["M."n] = m~type~left(8) || m~id~left(8) || m~from~left(28) || m~text; end
  d["MESSAGES"] = n
  return d
::method restore
  expose messages
  use strict arg d
  do n = 1 to d["MESSAGES"]
    t = d["M."n]; m = .As400Message~new(t~left(8)~strip, t~substr(9, 8)~strip, t~substr(45)); m~from = t~substr(17, 28)~strip; messages~append(m)
  end
  self~restore:super(d)

/* *OUTQ and what stands in it */
::class As400OutputQueue public subclass As400Object
::constant TYPE "*OUTQ"
::attribute files get
::method init
  expose files last
  use strict arg name, text = ""
  self~init:super(name, text); files = .array~new; last = 0
::method spool
  expose files last
  use strict arg name, job, lines
  last += 1
  f = .As400SpooledFile~new(name, last, job, lines); files~append(f)
  return f
::method spooled                           /* by its number, or .nil */
  expose files
  use strict arg n
  do f over files; if f~number = n then return f; end
  return .nil
::method drop
  expose files
  use strict arg f
  files~removeItem(f)
::method state
  expose files last
  d = self~state:super; d["LAST"] = last; n = 0
  do f over files; n += 1; d["S."n] = f~name~left(10) || f~number~right(6) || f~job~left(28) || f~status || f~lines~makeString("L", "0A"x); d["P."n] = f~copies f~paper f~formType","f~marks~makeString("L", ","); end
  d["FILES"] = n
  return d
::method restore
  expose files last
  use strict arg d
  last = d["LAST"]
  do n = 1 to d["FILES"]; t = d["S."n]; files~append(.As400SpooledFile~new(t~left(10)~strip, t~substr(11, 6)~strip, t~substr(17, 28)~strip, t~substr(48)~makeArray("0A"x))); files[n]~status = t~substr(45, 3)~changeStr("OPN", "RDY"); if d["P."n] \== .nil then do; parse value d["P."n] with c l w i a f "," m; files[n]~copies = c; files[n]~paper = l w i a; files[n]~formType = f; files[n]~marks = m~makeArray(","); end; end
  self~restore:super(d)
::class As400SpooledFile public inherit As400Module
::attribute name get
::attribute number get
::attribute job get
::attribute lines get
::attribute status                         /* RDY, HLD or OPN */
::attribute copies
::attribute formType
::attribute paper                          /* lines and characters of a page, lines and characters an inch */
::attribute marks                          /* "page line column length B" (highlighted) or U (underlined) */
::method init
  expose name number job lines
  use strict arg name, number, job, lines
  self~status = "RDY"; self~copies = 1; self~formType = "*STD"; self~paper = "66 132 6 10"; self~marks = .array~new
::method pages
  n = 1; do l over self~lines; n += l~countStr("0C"x); end
  return n

/* *JOBQ: jobs that wait for a subsystem, by priority, and in one priority as they came */
::class As400JobQueue public subclass As400Object
::constant TYPE "*JOBQ"
::attribute held
::method init
  expose waiting
  use strict arg name, text = ""
  self~init:super(name, text); waiting = .array~new; self~held = .false
::method items
  expose waiting
  return waiting~items
::method jobs
  expose waiting
  return waiting~section(1)
::method put
  expose waiting
  use strict arg job
  at = .nil; do i over waiting~allIndexes; if waiting[i]~priority <= job~priority then at = i; end
  waiting~insert(job, at)
::method drop
  expose waiting
  use strict arg job
  waiting~removeItem(job)
::method take                              /* the next that is not held, or .nil */
  expose waiting
  if self~held then return .nil
  do i over waiting~allIndexes; j = waiting[i]; if \j~held & \j~early then do; waiting~delete(i); return j; end; end
  return .nil
::method state
  d = self~state:super; d["HELD"] = self~held
  return d
::method restore
  use strict arg d
  self~held = d["HELD"]; self~restore:super(d)

/* *SBSD: it takes jobs from its queues while it is active, so many at a time */
::class As400Subsystem public subclass As400Object
::constant TYPE "*SBSD"
::attribute queues                         /* LIB/NAME with blanks between, in their order */
::attribute maxJobs
::attribute active
::attribute jobs get                       /* that it runs now: one that waits for a reply keeps its place */
::method init
  expose jobs
  use strict arg name, text = "", queues = "", maxJobs = 1
  self~init:super(name, text); self~queues = queues~upper; self~maxJobs = maxJobs; self~active = .true; jobs = .array~new
::method describe
  expose jobs
  out = self~describe:super; out~append("Queues . . . :" self~queues "   at most" self~maxJobs "jobs, now" jobs~items"," word("ended active", 1 + self~active))
  return out
::method state
  d = self~state:super; d["QUEUES"] = self~queues; d["MAXJOBS"] = self~maxJobs; d["ACTIVE"] = self~active
  return d
::method restore
  use strict arg d
  self~queues = d["QUEUES"]; self~maxJobs = d["MAXJOBS"]; self~active = d["ACTIVE"]; self~restore:super(d)

/* *AUTL: one list of authorities for many objects */
::class As400AuthorizationList public subclass As400Object
::constant TYPE "*AUTL"

/* *JOBD: how a job begins */
/* QGPL/QSS1MRI and QUSRSYS/QSS1MRI: programs look there for the release */
::class As400ReleaseArea public subclass As400DataArea
::attribute system
::method init
  use strict arg name, text = ""
  self~system = .nil; self~init:super(name, text, "*CHAR", 750); self~public = "*USE"
::method value
  use strict arg from = 1, n = (self~length)
  v = ""; if self~system \== .nil then v = self~system~release; return v~left(self~length)~substr(from, n)
::method "value="
  use strict arg v
  if self~system \== .nil then call as400Escape "CPF1063", "QSS1MRI says what the system value QEMURLS has; it cannot be changed."
::class As400JobDescription public subclass As400Object
::constant TYPE "*JOBD"
::attribute libraries                      /* the user part of the library list, names with blanks between */
::method init
  use strict arg name, text = "", libraries = "QGPL"
  self~init:super(name, text); self~libraries = libraries~upper
::method describe
  out = self~describe:super; out~append("Libraries  . :" self~libraries)
  return out
::method state
  d = self~state:super; d["LIBRARIES"] = self~libraries
  return d
::method restore
  use strict arg d
  self~libraries = d["LIBRARIES"]; self~restore:super(d)

/* *MSGF: texts by identifier; &1 &2 .. are pieces of the message data, each with its length */
::class As400MessageFile public subclass As400Object
::constant TYPE "*MSGF"
::method init
  expose texts
  use strict arg name, text = ""
  self~init:super(name, text); texts = .directory~new
::method put
  expose texts
  use strict arg id, text, lengths = ""
  id = id~upper; if id~length \= 7 | \id~right(4)~datatype("X") then call as400Escape "CPD0084", id "is no message identifier, as USR0001 is."
  if texts[id] \== .nil then call as400Escape "CPF2412", id "is in" self~qualified "already."
  do n over lengths~makeArray(" "); if n \== "" then if \n~datatype("W") | n < 1 then call as400Escape "CPD0084", "'"n"' is no length of a piece of the data."; end
  texts[id] = lengths~space~left(100) || text; self~touched
::method drop                              /* a message; or CPF2419 */
  expose texts
  use strict arg id
  if texts[id~upper] == .nil then call as400Escape "CPF2419", id~upper "is not in" self~qualified"."; texts~remove(id~upper); self~touched
::method identifiers
  expose texts
  return texts~allIndexes~sort
::method message                           /* identifier and data -> the text, filled in */
  expose texts
  use strict arg id, data = ""
  t = texts[id~upper]; if t == .nil then call as400Escape "CPF2419", id~upper "is not in" self~qualified"."
  lengths = t~left(100)~strip; t = t~substr(101); at = 1; n = 0; pieces = .array~new
  do w over lengths~makeArray(" "); if w == "" then iterate; pieces~append(data~substr(at, w)~strip("T")); at += w; end
  do n = pieces~items to 1 by -1; t = t~changeStr("&"n, pieces[n]); end          /* &12 before &1 */
  return t
::method state
  expose texts
  d = self~state:super; do id over texts~allIndexes; d["T."id] = texts[id]; end
  return d
::method restore
  expose texts
  use strict arg d
  do k over d~allIndexes; if k~left(2) == "T." then texts[k~substr(3)] = d[k]; end
  self~restore:super(d)

/* *USRPRF.  QSECOFR is a profile like any other, with every special authority.  Who a person is, is the host's to say:
 * there is no password here. */
::class As400UserProfile public subclass As400Object
::constant TYPE "*USRPRF"
::constant SPECIALS "*ALLOBJ *SECADM *JOBCTL *SAVSYS *SPLCTL *AUDIT *SERVICE *IOSYSCFG"
::attribute special                        /* words of SPECIALS, or "" */
::attribute group                          /* the name of the group profile, or "" */
::attribute initialProgram                 /* LIB/NAME, or "" */
::attribute initialMenu                    /* MAIN or *SIGNOFF */
::attribute currentLibrary
::attribute jobDescription                 /* LIB/NAME */
::attribute limited                        /* LMTCPB: only commands that allow it, at a command line */
::attribute enabled
::attribute signsOn                        /* .false: PASSWORD(*NONE), nobody comes in with it */
::attribute userClass                      /* USRCLS */
::attribute ownerIsGroup                   /* new objects belong to the group */
::method init
  use strict arg name, text = "", special = "", currentLibrary = "QGPL", initialProgram = ""
  self~init:super(name, text)
  do w over special~upper~makeArray(" "); if w \== "" then if wordPos(w, self~SPECIALS) = 0 then call as400Escape "CPD0084", w "is no special authority:" self~SPECIALS"."; end
  self~special = special~upper~space; self~currentLibrary = currentLibrary~upper; self~initialProgram = initialProgram~upper; self~public = "*EXCLUDE"
  self~group = ""; self~initialMenu = "MAIN"; self~jobDescription = "QGPL/QDFTJOBD"; self~limited = .false; self~enabled = .true; self~ownerIsGroup = .false; self~signsOn = .true; self~userClass = "*USER"
/* what a class gives when SPCAUT says nothing, at security level 30 and up: IBM, Security reference, User class */
::constant CLASSES "*SECOFR:*ALLOBJ,*SECADM,*JOBCTL,*SAVSYS,*SPLCTL,*AUDIT,*SERVICE,*IOSYSCFG *SECADM:*SECADM *PGMR: *SYSOPR:*JOBCTL,*SAVSYS *USER:"
::method specialsOf class
  do c over .As400UserProfile~classes~makeArray(" "); if c~abbrev(arg(1)":") then return c~substr(arg(1)~length + 2)~translate(" ", ","); end; return ""
::method noEntry                           /* "" or why nobody signs on with it: identifier and text */
  if \self~enabled then return "CPF1394 The user profile" self~name "is disabled."
  if \self~signsOn then return "CPF1118 No password is associated with user" self~name": nobody signs on."
  return ""
::method userName
  return self~name
::method has                               /* a special authority, its own or its group's */
  use strict arg word
  if self~special~wordPos(word) > 0 then return .true
  g = self~groupProfile; if g == .nil then return .false
  return g~special~wordPos(word) > 0
::method groupProfile
  if self~group == "" then return .nil
  return self~library~find(self~group, "*USRPRF")
::method ownerOfNew
  if self~ownerIsGroup & self~group \== "" then return self~group
  return self~name
/* The rights to an object, in the order of IBM's description: *ALLOBJ, owner, own authority, authorization list; then the
 * same for the group; then everybody.  The first that is found counts, *EXCLUDE too. */
::method rightsTo
  use strict arg object
  s = self~ownRights(object); if s \== .nil then return s
  g = self~groupProfile
  if g \== .nil then do; s = g~ownRights(object); if s \== .nil then return s; end
  if object~public \== "*AUTL" then return as400RightsOf(object~public)
  l = self~library~find(object~list, "*AUTL"); if l == .nil then return .set~new
  return as400RightsOf(l~public)
::method ownRights                         /* without group and *PUBLIC: this is also what a program adopts of its owner.  .nil: none found */
  use strict arg object
  if self~special~wordPos("*ALLOBJ") > 0 | object~owner == self~name then return as400RightsOf("*ALL")
  a = object~authorities[self~name]; if a \== .nil then return as400RightsOf(a)
  if object~list == "" then return .nil
  l = self~library~find(object~list, "*AUTL"); if l == .nil then return .nil
  if l~owner == self~name then return as400RightsOf("*ALL")
  a = l~authorities[self~name]; if a == .nil then return .nil
  return as400RightsOf(a)
::method describe
  out = self~describe:super
  special = self~special; if special == "" then special = "*NONE"
  out~append("Special  . . :" special)
  out~append("Group  . . . :" word(self~group "*NONE", 1) "   limited" word("*NO *YES", 1 + self~limited) "   status" word("*DISABLED *ENABLED", 1 + self~enabled))
  out~append("Signs on . . :" word("PASSWORD(*NONE)_nobody_signs_on_with_it the_host_checks_its_password", 1 + self~signsOn)~translate(" ", "_") "   class" self~userClass)
  out~append("Begins with  :" self~initialProgram self~initialMenu "   current library" self~currentLibrary "   job description" self~jobDescription)
  return out
::method state
  d = self~state:super
  d["SPECIAL"] = self~special; d["INITIAL"] = self~initialProgram; d["CURLIB"] = self~currentLibrary; d["GROUP"] = self~group; d["MENU"] = self~initialMenu
  d["JOBD"] = self~jobDescription; d["LIMITED"] = self~limited; d["ENABLED"] = self~enabled; d["OWNERGROUP"] = self~ownerIsGroup; d["SIGNSON"] = self~signsOn; d["CLASS"] = self~userClass
  return d
::method restore
  use strict arg d
  self~special = d["SPECIAL"]; self~initialProgram = d["INITIAL"]; self~currentLibrary = d["CURLIB"]; self~group = d["GROUP"]; self~initialMenu = d["MENU"]
  self~jobDescription = d["JOBD"]; self~limited = d["LIMITED"]; self~enabled = d["ENABLED"]; self~ownerIsGroup = d["OWNERGROUP"]; if d["SIGNSON"] \== .nil then do; self~signsOn = d["SIGNSON"]; self~userClass = d["CLASS"]; end
  self~restore:super(d)

/* *PGM: it keeps its source; the CPU emulator makes it a program of the Machine Interface at the call (As400Emulator.cls) */
::class As400Program public subclass As400Object
::constant TYPE "*PGM"
::attribute language get                   /* the emulator's name of the compiler: ibm-cl ibm-rpg ibm-rpgle ibm-mi */
::attribute lines get
::attribute levels                         /* a line for each of its files: name, FORMAT=identifier .. as they were when it was compiled */
::attribute cics                           /* the stand-ins of its EXEC CICS statements, a line for each (As400CicsText.cls), or "" */
::attribute cicsLines                      /* for each line of it the line of the source it came from, or "" */
::attribute adopts                         /* USRPRF(*OWNER): it runs with its owner's authority added */
::method init
  expose language lines
  use strict arg name, text = "", language = "ibm-cl", lines = (.array~new)
  self~init:super(name, text)
  self~attribute = self~class~attributeOf(language); self~adopts = .false; self~levels = ""; self~cics = ""; self~cicsLines = ""
::method attributeOf class
  use strict arg language
  return word("CLP RPG RPGLE MI PLI CBL", max(1, wordPos(language, "ibm-cl ibm-rpg ibm-rpgle ibm-mi ibm-pli ibm-cobol")))
::method mentions                          /* every word of the source, for whoever looks for the objects it uses */
  expose lines words
  if var("WORDS") then return words
  words = .set~new
  do l over lines
    do w over l~upper~translate(" ", "'()/,;:=*+-<>|&%""")~makeArray(" "); w = w~strip("T", "."); if w \== "" & w~length <= 10 then words~put(w); end
    if l~length > 5 then do; w = l~upper~substr(7, 10)~translate(" ", "'()/,;:=")~word(1); if w \== "" then words~put(w); end   /* a name in the columns of an F specification can touch the next column */
    if l~length > 5 then do; w = l~upper~substr(7, 8)~word(1); if w \== "" then words~put(w); end
  end
  return words
::method describe
  out = self~describe:super
  out~append("Source . . . :" self~lines~items "lines, for" self~language)
  out~append("Runs as  . . :" word("*USER *OWNER", 1 + self~adopts))
  return out
::method state
  expose language lines
  d = self~state:super; d["LANGUAGE"] = language; d["LINES"] = lines~makeString("L", "0A"x); d["ADOPTS"] = self~adopts; d["LEVELS"] = self~levels; if self~cics \== "" then do; d["CICS"] = self~cics; d["CICSLINES"] = self~cicsLines; end
  return d
::method restore
  expose language lines
  use strict arg d
  language = d["LANGUAGE"]; lines = d["LINES"]~makeArray("0A"x); self~adopts = d["ADOPTS"]; if d["LEVELS"] \== .nil then self~levels = d["LEVELS"]; if d["CICS"] \== .nil then do; self~cics = d["CICS"]; self~cicsLines = d["CICSLINES"]; end
  self~restore:super(d)

/* *PGM of the system that the platform itself carries out: a method of the job */
::class As400SystemProgram public subclass As400Object
::constant TYPE "*PGM"
::method init
  use strict arg name, text = ""
  self~init:super(name, text); self~attribute = "SYS"; self~public = "*USE"

/* *MENU: options, each with a command */
::class As400Menu public subclass As400Object
::constant TYPE "*MENU"
::attribute title
::attribute options get                    /* .Array of .Array(number, text, command) */
::method init
  expose options
  use strict arg name, title = ""
  self~init:super(name, title); self~title = title; options = .array~new
::method add
  expose options
  use strict arg number, text, command
  if \number~datatype("W") then call as400Escape "CPD0084", "'"number"' is no number of an option."
  if self~commandOf(number) \== "" then call as400Escape "CPD0084", "The menu" self~name "has option" number "twice."
  if options~items = 13 then call as400Escape "CPD0084", "The menu" self~name "has more than 13 options."
  if command = "" then call as400Escape "CPD0084", "Option" number "of the menu" self~name "has no command."
  options~append(.array~of(number, text, command))
::method commandOf                         /* or "" */
  expose options
  use strict arg number
  do o over options; if o[1] = number then return o[3]; end
  return ""
::method describe
  expose options
  out = self~describe:super; do o over options; out~append(o[1]~right(6)"." o[2]~left(40) o[3]); end
  return out
::method state
  expose options
  d = self~state:super; d["TITLE"] = self~title; n = 0; do o over options; n += 1; d["O."n] = o~toString("L", "|"); end; d["OPTIONS"] = n
  return d
::method restore
  expose options
  use strict arg d
  options~empty; self~title = d["TITLE"]; do n = 1 to d["OPTIONS"]; parse value d["O."n] with a "|" b "|" c; options~append(.array~of(a, b, c)); end
  self~restore:super(d)
/* a text: MENU name title, then number | text | command -> .Array of menus */
::method read class
  use strict arg lines
  out = .array~new; m = .nil; n = 0
  do l over lines
    n += 1; if l~strip == "" | l~left(2) == "--" then iterate
    if l~word(1) == "MENU" then do; m = self~new(l~word(2), l~subWord(3)); out~append(m); iterate; end
    if m == .nil | l~countStr("|") < 2 then call as400Escape "CPD0084", "Line" n "of a menu is: number | text | command, after a line MENU NAME title."
    parse var l a "|" b "|" c; m~add(a~strip, b~strip, c~strip)
  end
  return out

/* *CMD: its parameters as data.  commands.txt has a line for each. */
::class As400Command public subclass As400Object
::constant TYPE "*CMD"
::attribute parameters get                 /* array of As400Parameter, in the order of their places */
::attribute shipped                        /* the public authority that it comes with: *USE, or *EXCLUDE */
::attribute allowsLimited                  /* ALWLMTUSR: also for users with limited capabilities */
::method init
  expose parameters
  use strict arg name, text, parameters
  self~init:super(name, text); self~public = "*USE"; self~shipped = "*USE"; self~allowsLimited = .false
::method parameter
  expose parameters
  use strict arg keyword
  do p over parameters; if p~keyword == keyword~upper then return p; end
  return .nil
::method describe
  expose parameters
  out = self~describe:super
  do p over parameters; out~append("   " p~keyword~left(11) p~help); end
  return out
::class As400Parameter public inherit As400Module
::attribute keyword get
::attribute kind get                       /* N name, Q qualified name, C characters, D number, L list, E one of some words, X a command */
::attribute words get
::attribute default get
::attribute required get
::method init
  expose keyword kind words default required
  use strict arg text                      /* KEYWORD:kind=default   KEYWORD:E(a|b)=a   without = it is required */
  parse var text keyword ":" kind "=" default
  required = text~pos("=") = 0
  words = ""; if kind~left(2) == "E(" then parse var kind "(" words ")"
  words = words~translate(" ", "|"); kind = kind~left(1)
::method help
  expose kind words default required
  t = word("name LIB/name characters number list", max(1, pos(kind, "NQCDL")))
  if kind == "X" then t = "a command"
  if kind == "E" then t = words
  if required then return t", required"
  if default == "" then return t
  return t", default" default
