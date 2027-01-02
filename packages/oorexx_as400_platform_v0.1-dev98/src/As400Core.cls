/* As400Core.cls - what every object of the platform is: a name in a library, a type, an owner, authorities; and the message.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Written from public documentation and from the estate's own packages; no code or text of IBM is in it.
 * On this platform everything is an object of a type, and a type has its own operations: a program cannot be read as a
 * file, and a data area cannot be called.  In ooRexx that is what a class is, so each type is a class. */

::class As400Module public mixinclass Object
::method module_version class
  return "0.1-dev98"
::method module_lastChanged class
  return "2026-12-27"
::method module_version
  return "0.1-dev98"
::method module_lastChanged
  return "2026-12-27"

/* A message.  An *ESCAPE message ends what is being done and goes to whoever asked for it.
 * Identifiers CPF.. and MCH.. are those a program would monitor on the machine; ALC.. are this platform's own. */
::class As400Message public inherit As400Module
::attribute type get                       /* *INFO *COMP *DIAG *ESCAPE *INQ */
::attribute id get
::attribute text get
::attribute data get
::attribute from                           /* the job that sent it */
::attribute at get
::attribute job                            /* of an inquiry: the job that waits, or .nil */
::attribute answer                         /* and what was replied */
::method init
  expose type id text data at
  use strict arg type, id, text, data = ""
  at = date("I") time("N"); self~from = ""; self~job = .nil; self~answer = ""
::method string
  expose id text
  if id == "" then return text
  return id":" text

::routine as400Masked public                /* a command without the password that somebody typed into it */
  use strict arg text
  t = text; u = t~upper; if u~pos("COMSNMP") + u~pos("CHGSNMPA") > 0 then do                 /* a community is a password */
    p = u~pos("TRPMGR("); if p > 0 & u~substr(p + 7, 5) \== "*NONE" then return t~left(p + 6)"not kept)"
    p = u~pos("COMSNMP"); if p = 0 then return t; p += 7; q = u~pos("COM(", p); if q = 0 then do; if t~substr(p)~strip == "" then return t; return t~left(p - 1) "(not kept)"; end
    e = u~pos(")", q); if e = 0 then e = u~length + 1; return t~left(q + 3)"not kept"t~substr(e)
  end
  if u~pos("USRPRF") = 0 & u~pos("PASSWORD") = 0 then return text; at = 1
  do forever; p = u~pos("PASSWORD(", at); if p = 0 then leave; e = u~pos(")", p); if e = 0 then e = u~length + 1; at = p + 9; if u~substr(at)~strip("L")~left(1) == "*" then iterate; t = t~left(p + 8) || "(not kept)"~substr(2, 8) || t~substr(e); u = t~upper; end
  p = max(u~pos("CRTUSRPRF"), u~pos("CHGUSRPRF")); if p > 0 then do; w = t~substr(p); if w~words > 2 then if w~word(2)~pos("(") = 0 & w~word(3)~pos("(") = 0 & w~word(3)~left(1) \== "*" & w~word(3)~left(1) \== "?" then do; k = p + w~wordIndex(3) - 1; e = t~pos(" ", k); if e = 0 then e = t~length + 1; t = t~left(k - 1)"(not kept)"t~substr(e); end; end
  return t
::routine as400Escape public               /* the way every operation refuses */
  use strict arg id, text, data = ""
  raise syntax 93.900 array(.As400Message~new("*ESCAPE", id, text, data))
::routine as400Caught public               /* a condition -> its message.  A refusal of the emulator has a code; anything else is a defect here */
  use strict arg c
  a = c~additional
  if a~isA(.array) then if a~items > 0 then do
    f = a[1]
    if f~isA(.As400Message) then return f
    if f~isA(.String) then if f~left(4) == "SQL0" & f~substr(8, 1) == ":" then return .As400Message~new("*ESCAPE", f~left(7), f~substr(9)~strip)          /* a function of SQL says so (v0.1-dev93) */
    if f~hasMethod("CODE") & f~hasMethod("HINT") then return as400Refusal(f, f~line)
  end
  return .As400Message~new("*ESCAPE", "ALC9999", "A defect of the platform:" c~message "("c~code", line" c~position "of" filespec("name", c~program~string)")")
::routine as400Refusal public              /* the emulator's fault as a message */
  use strict arg f, where = ""
  t = f~code":" f~message; if where \== "" & where \== 0 then t = t "(line" where")"
  if f~hint \== "" then t = t"." f~hint
  return .As400Message~new("*ESCAPE", "ALC0001", t)
::routine as400Name public                 /* a name of the platform: 1 to 10 characters */
  use strict arg n, what = "name"
  n = n~strip~upper
  letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ$#@"
  if n == "" | n~length > 10 then call as400Escape "CPD0078", "'"n"' is no" what": it has 1 to 10 characters."
  if letters~pos(n~left(1)) = 0 | n~verify(letters"0123456789_.") > 0 then call as400Escape "CPD0078", "'"n"' is no" what": letters, digits, $ # @ _ and a letter first."
  return n
::routine as400Quoted public
  use strict arg t
  return "'"t~changeStr("'", "''")"'"

/* The object */
::class As400Object public inherit As400Module
::constant TYPE "*OBJ"                     /* each type is one class and answers its own name here */
::attribute name
::attribute library                        /* As400Library, .nil only for QSYS */
::attribute attribute                      /* PF, CLP, RPGLE .. */
::attribute text
::attribute owner
::attribute public                         /* the authority of everybody else; *AUTL: that of the authorization list */
::attribute list                           /* the name of an authorization list, or "" */
::attribute authorities get                /* user -> authority */
::attribute created
::attribute changed
::method init
  expose authorities
  use strict arg name, text = ""
  authorities = .directory~new
  self~name = as400Name(name); self~text = text; self~library = .nil; self~attribute = ""; self~owner = "QSECOFR"
  self~public = "*CHANGE"; self~list = ""; self~created = date("I") time("N"); self~changed = self~created
::method qualified
  if self~library == .nil then return self~name
  return self~library~name"/"self~name
::method string
  return self~qualified self~type
::method touched
  self~changed = date("I") time("N")
/* ---- authority: what somebody may do with it is a set of rights.  Whose they are is found by As400UserProfile ---- */
::method grant
  expose authorities
  use strict arg user, words
  t = as400Rights(words)
  if user~upper == "*PUBLIC" then self~public = t
  else authorities[user~upper] = t
::method revoke
  expose authorities
  use strict arg user
  if user~upper == "*PUBLIC" then self~public = "*EXCLUDE"
  else authorities~remove(user~upper)
::method require                           /* who: a job or a user profile.  Or CPF9802 */
  use strict arg who, words
  have = who~rightsTo(self)
  do r over as400RightsOf(words)
    if have~hasIndex(r) then iterate
    call as400Escape "CPF9802", "User" who~userName "is not authorized to" self~qualified "type" self~type": it needs" words"."
  end
/* ---- what it says of itself ---- */
::method describe
  out = .array~new
  out~append("Object . . . :" self~qualified)
  out~append("Type . . . . :" self~type self~attribute)
  out~append("Text . . . . :" self~text)
  out~append("Owner  . . . :" self~owner "   *PUBLIC" self~public)
  if self~list \== "" then out~append("Secured by :" self~list "*AUTL")
  out~append("Created  . . :" self~created "   changed" self~changed)
  return out
/* ---- kept over a power down: names and texts.  A subclass adds its own ---- */
::method state
  expose authorities
  d = .directory~new
  d["NAME"] = self~name; d["TEXT"] = self~text; d["ATTRIBUTE"] = self~attribute; d["OWNER"] = self~owner
  d["PUBLIC"] = self~public; d["LIST"] = self~list; d["CREATED"] = self~created; d["CHANGED"] = self~changed
  do u over authorities~allIndexes; d["AUT."u] = authorities[u]; end
  return d
::method restore
  expose authorities
  use strict arg d
  self~text = d["TEXT"]; self~attribute = d["ATTRIBUTE"]; self~owner = d["OWNER"]
  self~public = d["PUBLIC"]; self~list = d["LIST"]; self~created = d["CREATED"]; self~changed = d["CHANGED"]
  do k over d~allIndexes; if k~left(4) == "AUT." then authorities[k~substr(5)] = d[k]; end
::method destroyed                         /* the library lets go of it */
  return

/* Rights to the object, and rights to what is in it.  The short words are sets of them. */
::routine as400RightsOf public             /* words -> .Set of single rights */
  use strict arg words
  out = .set~new
  do w over words~upper~makeArray(" ")
    if w == "" then iterate
    select case w
      when "*ALL" then t = "*OBJOPR *OBJMGT *OBJEXIST *READ *ADD *UPD *DLT *EXECUTE"
      when "*CHANGE" then t = "*OBJOPR *READ *ADD *UPD *DLT *EXECUTE"
      when "*USE" then t = "*OBJOPR *READ *EXECUTE"
      when "*EXCLUDE" then t = ""
      when "*NONE" then t = ""
      otherwise t = w; if wordPos(w, "*OBJOPR *OBJMGT *OBJEXIST *READ *ADD *UPD *DLT *EXECUTE") = 0 then call as400Escape "CPD0084", w "is no authority: *ALL *CHANGE *USE *EXCLUDE, or *OBJOPR *OBJMGT *OBJEXIST *READ *ADD *UPD *DLT *EXECUTE."
    end
    do r over t~makeArray(" "); if r \== "" then out~put(r); end
  end
  return out
::routine as400Rights public               /* the same as text, by its short word when there is one */
  use strict arg words
  if words~upper~strip == "*AUTL" then return "*AUTL"
  s = as400RightsOf(words); t = ""
  do r over .array~of("*OBJOPR", "*OBJMGT", "*OBJEXIST", "*READ", "*ADD", "*UPD", "*DLT", "*EXECUTE"); if s~hasIndex(r) then t = t r; end
  do w over .array~of("*ALL", "*CHANGE", "*USE"); if s~items = as400RightsOf(w)~items & as400RightsOf(w)~subset(s) then return w; end
  if t == "" then return "*EXCLUDE"
  return t~strip
