/* As400Job.cls - a job: who, the library list, the log, and how a command is carried out.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Logical.cls"
::requires "As400Emulator.cls"
::requires "As400Mq.cls"
::requires "As400Pli.cls"

::class As400Job public inherit As400Module
::attribute system get
::attribute name get
::attribute number get
::attribute user get
::attribute kind get                       /* INTER or BATCH */
::attribute status                         /* ACTIVE JOBQ OUTQ */
::attribute localData get                  /* *LDA: 1024 characters of this job's own */
::attribute currentLibrary                 /* As400Library */
::attribute temporary get                  /* QTEMP, this job's own */
::attribute workstation                    /* with exchange(file, format, operation, out), or .nil */
::attribute graphics                       /* for CALL 'GDDM': with call(name, values) and signature(name), or .nil: a display without graphics */
::attribute keyboard                       /* As400Display3270 when a person sits at one, or .nil */
::attribute date                           /* yymmdd */
::attribute log get                        /* .Array of As400Message */
::attribute commandText                       /* of a batch job: its command */
::attribute stream                            /* As400JobStream of a job that SBMDBJOB made, or .nil */
::attribute signedOff
::attribute menu                           /* the initial one: a name, or *SIGNOFF */
::attribute goTo                           /* GO: the menu that is wanted, or .nil */
::attribute cgi                            /* As400Cgi: the request of a browser that its program answers, or .nil */
::attribute rexxQueue                      /* As400RexxQueue: the external data queue, or .nil */
::attribute rexx                           /* As400RexxRun that waits for a line of its person, or .nil */
::attribute qshell                         /* As400Terminal of STRQSH that F12 left, or .nil */
::attribute environment get                /* the environment variables of the job, for Qshell and PASE: name -> value */
::attribute startAt                        /* yyyymmddhhmmss: a job in a queue that does not begin before, or "" */
::method early
  return self~startAt \== "" & self~startAt >> date("S") || time("N")~changeStr(":", "")
::attribute console                        /* As400Terminal of QP2TERM that F12 left, or .nil */
::attribute form                           /* a screen that a command wants filled in, or .nil */
::attribute workList                       /* of the last command, when it gave a list to work with, or .nil */
::attribute priority                       /* 1 to 9 in a job queue, 1 first */
::attribute held
::attribute submitter                      /* who hears that a batch job is over: a user, or .nil: its own */
::attribute sqlAnswer                      /* As400SqlAnswer of its last RUNSQL, or .nil */
::attribute quiet                          /* .true: a program outside takes the rows, and nobody wants them as lines */
::attribute instructions                   /* of its programs, as the CPU emulator counts them */
::attribute asks                           /* INQMSGRPY(*RQD): when its program fails, the operator decides */
::attribute inquiry                        /* the message that it waits for, or .nil */
::attribute commitment                     /* As400CommitmentDefinition, or .nil */
::attribute queueWait get                  /* As400QueueWait while its program waits for an entry of a data queue, or .nil */
::attribute sitter                         /* the session whose job it is: it hears when the wait is over */
::attribute lastOutcome                    /* of a program that waited at a data queue, when nobody sat there */
::attribute run get                        /* the program that waits at a screen, or .nil */
::attribute cics                           /* As400CicsShell, or .nil */
::attribute s36                            /* As400S36, the System/36 environment, or .nil: nobody asked for it */
::attribute switches                       /* U1 to U8 of that environment, eight characters 0 or 1 */
::method init
  expose system name number user kind temporary log userList run lines localData adopted overrides unchecked mqLink given notCovered activations slots openPrints papers queueWait api environment
  use strict arg system, name, number, user, kind
  self~stream = .nil; self~cics = .nil; self~s36 = .nil; self~switches = "00000000"; queueWait = .nil; api = .nil; self~sitter = .nil; self~lastOutcome = .nil; mqLink = .nil; given = .nil; self~commitment = .nil; activations = .identityTable~new; slots = .identityTable~new; openPrints = .identityTable~new; papers = .array~new; notCovered = .array~new; log = .array~new; userList = .array~new; run = .nil; lines = .array~new
  self~cgi = .nil; self~submitter = .nil; self~instructions = 0; self~sqlAnswer = .nil; self~quiet = .false; self~status = "ACTIVE"; self~workstation = .nil; self~console = .nil; self~qshell = .nil; self~startAt = ""; environment = system~environment; self~rexx = .nil; self~rexxQueue = .nil; self~keyboard = .nil; self~graphics = .nil; self~date = date("S")~substr(3); self~commandText = ""; self~signedOff = .false; self~menu = user~initialMenu; self~goTo = .nil; self~workList = .nil; self~form = .nil; self~priority = 5; self~held = .false; self~asks = .false; self~inquiry = .nil
  overrides = .directory~new; unchecked = .set~new
  temporary = system~newTemporary(number)
  l = system~library(user~currentLibrary); if l == .nil then l = system~library("QGPL")
  self~currentLibrary = l
  if \user~enabled & kind \== "BATCH" then call as400Escape "CPF1394", "The user profile" user~name "is disabled."
  localData = .As400DataArea~new("LDA", "Local data area", "*CHAR", 1024); adopted = .array~new
  parse value user~jobDescription with l "/" n; l = system~library(l); d = .nil; if l \== .nil then d = l~find(n, "*JOBD")
  names = "QGPL"; if d \== .nil then names = d~libraries
  do n over names~makeArray(" "); l = system~library(n); if l \== .nil then userList~append(l); end
::method userName
  expose user
  return user~name
/* the user's own rights, and those of the owners of the programs that adopt; an owner's group and *PUBLIC do not count */
::method rightsTo
  expose user adopted
  use strict arg object
  s = user~rightsTo(object)
  do o over adopted; a = o~ownRights(object); if a \== .nil then s = s~union(a); end
  return s
::method has                               /* a special authority, also an adopted one */
  expose user adopted
  use strict arg word
  if user~has(word) then return .true
  do o over adopted; if o~special~wordPos(word) > 0 then return .true; end
  return .false
::method string
  expose name number user
  return number"/"user~name"/"name
/* ---- the library list: system part, current library, user part ---- */
::method libraryList
  expose system userList temporary
  out = .array~of(system~library("QSYS"), self~currentLibrary)
  do l over userList; if \out~hasItem(l) then out~append(l); end
  out~append(temporary)
  return out
::method userList
  expose userList
  return userList
::method libraryNamed                      /* or CPF2110 */
  expose system temporary
  use strict arg name
  select case name~upper
    when "*CURLIB" then return self~currentLibrary
    when "QTEMP" then return temporary
    otherwise l = system~library(name)
  end
  if l == .nil then call as400Escape "CPF2110", "There is no library" name~upper"."
  return l
::method search                            /* a name on the library list, or .nil */
  use strict arg name, type
  if self~stream \== .nil then if type == "*FILE" then do; o = self~stream~inlineFile(name); if o \== .nil then return o; end
  do l over self~libraryList; o = l~find(name, type); if o \== .nil then return o; end
  return .nil
::method locate                            /* or CPF9801, and CPF9802 without authority to it or its library */
  expose user
  use strict arg name, type, lib = "*LIBL", level = "*USE"
  lib = lib~upper
  if lib == "*LIBL" then o = self~search(name, type)
  else do; l = self~libraryNamed(lib); l~require(self, "*EXECUTE"); o = l~find(name, type); end
  if o == .nil then call as400Escape "CPF9801", "There is no" name~upper "type" type~upper "in" lib"."
  o~library~require(self, "*EXECUTE")
  if level \== "*NONE" then o~require(self, level)
  return o
/* OVRDBF: under this name programs of this job find another file */
::method override
  expose overrides unchecked
  use strict arg name, file = .nil, check = .true
  unchecked~remove(name~upper); if \check then unchecked~put(name~upper)
  if file == .nil then overrides~remove(name~upper); else overrides[name~upper] = file
::method checksLevel                       /* OVRDBF LVLCHK(*NO) switches the check off for this job */
  expose unchecked
  use strict arg name
  return \unchecked~hasIndex(name~upper)
::method fileNamed                         /* LIB/NAME or NAME -> the file: PFILE, REF */
  use strict arg text
  if text~pos("/") > 0 then parse upper var text l "/" n; else do; l = "*LIBL"; n = text~upper; end
  return self~locate(n~strip, "*FILE", l~strip, "*OBJOPR")
::method overrides
  expose overrides
  return overrides
::method fileFor                           /* what a program gets under a name: the override, else the library list */
  expose overrides
  use strict arg name
  f = overrides[name~upper]; if f \== .nil then do; if self~stream \== .nil & f~library == self~temporary then self~stream~opened(f); return self~locate(f~name, "*FILE", f~library~name, "*NONE"); end
  return self~search(name, "*FILE")
/* ---- messages and lines ---- */
::method send                              /* to the job log; what it sends to its person is also shown */
  expose log lines
  use strict arg message
  message~from = self~string; log~append(message)
  if message~type \== "*ESCAPE" & message~type \== "*CMD" then lines~append(message~string)
  self~system~record(self, message, .false)
::method complete
  use strict arg text, id = ""
  self~send(.As400Message~new("*COMP", id, text))
::method work                              /* a list: a session shows it in its frame, everybody else gets the lines */
  use strict arg list
  self~workList = list; self~show(list~lines)
::method canFill                           /* is a person at a display, and is this no command of a program? */
  expose given
  return self~workstation \== .nil & given == .nil
::method fill                              /* a form needs somebody at a display */
  expose given
  use strict arg form
  if self~workstation == .nil | given \== .nil then call as400Escape "ALC0050", "That needs a person at a display."
  self~form = form
::method shown                             /* the lines that the command in work has shown so far: PASE takes those of a CL command that it called */
  expose lines
  if \var("lines") then lines = .array~new
  return lines
::method show                              /* a line, or an array of them */
  expose lines
  use strict arg what
  if \var("lines") then lines = .array~new
  if what~isA(.array) then lines~appendAll(what); else lines~append(what)
/* ---- a command ---- */
::method do                                /* the text of a command -> As400Outcome */
  expose lines run
  use strict arg text, typed = .true       /* typed at a command line, or chosen from a menu */
  lines = .array~new; self~workList = .nil; self~form = .nil
  if text~strip == "" then return .As400Outcome~new("OK", .nil, lines)
  if run \== .nil then do; where = "at its screen."; if self~queueWait \== .nil then where = "at data queue" self~queueWait~queue~qualified"."; return .As400Outcome~new("ESCAPE", .As400Message~new("*ESCAPE", "ALC0004", "The program" run~program~name "waits" where), lines); end
  signal on syntax name escaped
  self~log~append(.As400Message~new("*CMD", "", as400Masked(text~strip)))
  limited = typed & self~kind == "INTER" & self~user~limited; s36 = .false; if typed & self~s36 \== .nil then s36 = self~s36~active
  if s36 then self~s36~typed(text, limited); else self~perform(text, limited)
  if self~workList \== .nil then self~workList~command = text~strip
  o = self~outcome; self~rest; self~system~harden
  return o
escaped:
  m = as400Caught(condition("O")); self~send(m); self~rest; self~system~harden
  return .As400Outcome~new("ESCAPE", m, lines)
::method aside                             /* a command of the System Request menu: what the job does goes on standing where it stands */
  expose lines
  use strict arg text
  lines = .array~new; signal on syntax name escaped; self~perform(text); self~workList = .nil
  return .As400Outcome~new("OK", .nil, lines)
escaped:
  m = as400Caught(condition("O")); self~workList = .nil; return .As400Outcome~new("ESCAPE", m, lines)
::method rest private                      /* an interactive job at rest: batch jobs get their turn */
  expose kind run system
  if system~clustered then system~cluster~written
  if kind == "INTER" & run == .nil then ignore = system~turn
::method initial                           /* the program of the user profile; no command line is involved */
  expose lines
  use strict arg text
  lines = .array~new; signal on syntax name escaped
  parse var text l "/" n; self~call(self~locate(n, "*PGM", l), .array~new)
  return self~outcome
escaped:
  m = as400Caught(condition("O")); self~send(m); self~rest
  return .As400Outcome~new("ESCAPE", m, lines)
::method perform                           /* the same, and an escape message goes on to the caller */
  expose system
  use strict arg text, limited = .false    /* limited capabilities count at the command line only, not in a program */
  call = system~parse(self, text)
  if limited & \call~command~allowsLimited then call as400Escape "CPD0032", call~command~name "is not for the command line of" self~userName "(limited capabilities)."
  call~command~require(self, "*USE")
  system~commands~carryOut(self, call)
/* a command out of a program that runs: with its adopted authority.  -> what it gives back, parameter -> text */
::method fromProgram
  expose system given bytes
  use strict arg text, asBytes = .false     /* asBytes: the text is as400TextOf(what the program gave), and bytes can go back */
  bytes = .nil; if asBytes then bytes = .directory~new
  call = system~parse(self, text); n = call~command~name
  if wordPos(n, "SIGNOFF GO RCLRSC STRS36 ENDS36 STRS36PRC STRCICSUSR") > 0 then call as400Escape "CPF0001", n "is not modelled in a program."
  if n == "CALL" then if \self~locate(call~values["PGM"]~name, "*PGM", call~values["PGM"]~library)~isA(.As400SystemProgram) then call as400Escape "CPF0001", "A program calls a program with its own CALL, not by QCMDEXC."
  given = .directory~new; signal on syntax name done; call~command~require(self, "*USE"); system~commands~carryOut(self, call); g = given; given = .nil; self~workList = .nil
  return g
done:
  c = condition("O"); given = .nil; self~workList = .nil; raise syntax 93.900 array(as400Caught(c))
::method giveBack                          /* RTNVAR and the like */
  expose given
  use strict arg name, value
  if given == .nil then call as400Escape "CPD0031", "That command gives a value to a variable; it is for programs."
  given[name] = value
::method carriesBytes                      /* does the way to and from the program take any byte? */
  expose bytes
  if \var("BYTES") then return .false; return bytes \== .nil
::method givenBytes
  expose bytes
  return bytes
::method giveBackBytes
  expose given bytes
  use strict arg name, value
  if given == .nil then call as400Escape "CPD0031", "That command gives a value to a variable; it is for programs."
  if \self~carriesBytes then call as400Escape "ALC0060", name "would lose bytes on its way into the program.  FORMAT(*HEX) gives hexadecimal characters."
  bytes[name] = value
::method outcome private
  expose lines run
  if run \== .nil then return .As400Outcome~new("WAITING", .nil, lines)
  return .As400Outcome~new("OK", .nil, lines)
/* ---- a program ---- */
::method call
  expose run system
  use strict arg program, arguments
  self~adopting(program); signal on syntax name undone
  if program~language == "ibm-pli" then run = .As400PliRun~new(self, program, arguments); else run = .As400Run~new(self, program, arguments)
  signal off syntax
  self~advance; return
undone:
  c = condition("O"); self~adopting(.nil); system~locks~leave(self, .true); raise syntax 93.900 array(as400Caught(c))
::method callFor                           /* a program for a web service: to its end, and with its adopted authority -> .Array of its parameters afterwards */
  expose system
  use strict arg program, arguments
  self~adopting(program); signal on syntax name undone; if program~language == "ibm-pli" then x = .As400PliRun~new(self, program, arguments); else x = .As400Run~new(self, program, arguments); x~go
  if x~status == "WAITING" then x~refuse(.As400Message~new("*ESCAPE", "ALC0096", program~name "waits for a person or for an entry, and a web service cannot wait."))
  self~printed(x); if x~escape \== .nil then raise syntax 93.900 array(x~escape); signal off syntax; self~adopting(.nil); if x~hasMethod("FINALS") then return x~finals; return x~values
undone:
  c = condition("O"); self~adopting(.nil); system~locks~leave(self, .true); raise syntax 93.900 array(as400Caught(c))
::method adopting private                  /* the owner of the program that runs, when it adopts */
  expose adopted system
  use strict arg program
  adopted~empty; if program == .nil then return
  program~require(self, "*OBJOPR *EXECUTE")
  if program~adopts then adopted~append(system~user(program~owner))
::method resume                            /* the person answered -> As400Outcome */
  expose lines
  lines = .array~new
  signal on syntax name escaped
  self~advance; self~goOn; o = self~outcome; self~rest
  return o
escaped:
  m = as400Caught(condition("O")); if self~cicsActive then return self~afterAbend(m); if self~s36 \== .nil then if self~s36~busy then m = self~s36~failed(m)
  self~send(m)
  return .As400Outcome~new("ESCAPE", m, lines)
::method afterAbend private                /* the transaction is over, and the shell goes on */
  expose lines
  use strict arg m
  signal on syntax name wrong; self~cics~abended(m); self~goOn; o = self~outcome; self~rest; return o
wrong:
  m = as400Caught(condition("O")); if self~cicsActive then self~cics~drop; self~send(m); return .As400Outcome~new("ESCAPE", m, lines)
::method goOn private                      /* the program of a System/36 procedure is over: its next statements */
  expose run
  if run == .nil & self~cicsActive then self~cics~go
  if run == .nil & self~s36 \== .nil then if self~s36~busy then self~s36~go
::method cicsActive
  if self~cics == .nil then return .false; return self~cics~active
::method cicsWaits                         /* a program waits at the terminal in the middle of an EXEC CICS */
  if \self~cicsActive then return .false; return self~cics~waits
::method await                             /* what stands for a program until somebody answers */
  expose run
  use strict arg r
  run = r; self~advance
::method forgetLines                             /* what a transaction wrote as a job is not for its person */
  expose lines
  lines~empty
::method leaveProcedures private           /* its program was ended from outside: the rest is not done */
  if self~cicsActive then self~cics~drop
  if self~s36 \== .nil then if self~s36~busy then self~s36~settleJob
::method activePrograms                    /* that returned with LR off */
  expose activations
  return activations~allIndexes
::method endStep                           /* a job step of the System/36 environment is over: its programs do not stay, those of before do */
  expose activations slots openPrints system
  use strict arg before
  do p over activations~allIndexes; if before~hasItem(p) then iterate; activations~remove(p); f = openPrints~remove(p); if f \== .nil then f~status = "RDY"; end
  do f over slots~allIndexes; if \self~isOpen(f) then slots~remove(f); end
  self~settlePapers; system~locks~leave(self, .true)
::method advance private
  expose run lines system
  r = run; run = .nil; signal on syntax name failed      /* if the platform fails here, nothing is left waiting */
  if r~status == "WAITING" then r~refresh(.false)        /* what others did meanwhile */
  r~go
  if r~status == "WAITING" then do
    m = self~holding(r); if m == .nil then do; run = r; return; end
    r~refuse(m)
  end
  else ignore = system~locks~takeRecords(self, self~activeRecords)
  signal off syntax; self~adopting(.nil); self~settlePapers
  if r~prints then do
    f = self~spoolOf(r)
    self~complete("Spooled file" f~name "number" f~number "is in QGPL/QPRINT.")
  end
  else lines~appendAll(r~output)
  do x over r~results; lines~append(x); end
  if r~escape == .nil then do; system~locks~leave(self, .true); return; end
  if self~asks & self~inquiry == .nil then do                              /* a batch job: the operator says how it goes on */
    m = .As400Message~new("*INQ", r~escape~id, r~escape~text "in" r~program~name "of job" self". Reply C cancel, D dump and cancel.")
    m~from = self~string; m~job = self; self~inquiry = m; run = r; system~operatorQueue~send(m)
    return
  end
  system~locks~leave(self, .true)
  raise syntax 93.900 array(r~escape)
failed:
  c = condition("O"); self~adopting(.nil); self~settlePapers; system~locks~leave(self, .true); raise syntax 93.900 array(as400Caught(c))
/* ---- waiting for an entry of a data queue ---- */
::method apiCall                           /* the call of an API that is under way; it outlives a wait */
  expose api
  use strict arg program
  if api == .nil then api = .As400Apis~callFor(program); else if api~program \== program then api = .As400Apis~callFor(program); return api
::method entryFrom                         /* the entry, or .nil when the time is over; else the program stops here and is asked again */
  expose queueWait
  use strict arg queue, order, key, seconds, remove = .true
  w = queueWait; if remove then e = queue~receive(order, key); else e = queue~peek(order, key); if e \== .nil then do; queueWait = .nil; return e; end
  if w == .nil then do; if seconds = 0 then return .nil; queueWait = .As400QueueWait~new(queue, order, key, seconds); end
  else if w~late then do; queueWait = .nil; return .nil; end
  raise syntax 93.900 array("the program waits at a data queue")
::method stop                              /* its program ends where it waits; what it wrote before stays */
  expose run system queueWait
  if run == .nil then return
  r = run; run = .nil; queueWait = .nil; signal on syntax name done
  r~refuse(.As400Message~new("*ESCAPE", "CPF1240", "The program" r~program~name "was ended."))
done:
  self~adopting(.nil); self~settlePapers; system~locks~leave(self, .true); self~leaveProcedures; self~send(.As400Message~new("*ESCAPE", "CPF1240", "The program" r~program~name "was ended."))
::method holding private                   /* what a waiting program holds; a message when another job is in its way */
  expose system
  use strict arg r
  signal on syntax name taken
  r~holdOpened; r~flush                                  /* what it wrote so far is there for the others */
  x = system~locks~takeRecords(self, r~hasRecords); if x == .nil then return .nil
  return .As400Message~new("*ESCAPE", "CPF5027", "Record" x[4] "of" x[2]~qualified "is in use by job" x[1]".")
taken:
  return as400Caught(condition("O"))
::method reply                             /* to the inquiry -> As400Outcome */
  expose run lines system
  use strict arg answer
  r = run; run = .nil; self~inquiry = .nil; m = r~escape; self~send(m); system~locks~leave(self, .true); self~leaveProcedures
  if answer == "D" then do; f = system~library("QGPL")~find("QPRINT", "*OUTQ")~spool("QPPGMDMP", self~string, r~dump); lines~append("The dump is spooled file" f~number"."); end
  return .As400Outcome~new("ESCAPE", m, lines)
/* ---- MQ: one connection of the job ---- */
::method mqConnect                         /* MQCONN -> As400MqConnection, or the answer 2059 */
  expose system mqLink
  mq = system~mq; if mq~fabric == .nil then return .As400MqAnswer~new(2059, , mq~name)
  if mqLink == .nil then mqLink = .As400MqConnection~new(mq, self)
  return mqLink
/* ---- programs that returned with LR off: active until LR, RCLRSC, or the end of the job ---- */
::attribute slots get                      /* an open file -> its records by number, as As400Run has them */
::method activation                        /* of a program that is still the one that ran, or .nil */
  expose activations
  use strict arg program
  a = activations[program]; if a == .nil then return .nil
  if program~library~find(program~name, "*PGM") \== program then do; activations~remove(program); return .nil; end
  return a
::method activations
  expose activations
  return activations~allItems
::method forget
  expose activations
  use strict arg program
  activations~remove(program)
::method keepActive
  expose activations
  use strict arg activation
  activations[activation~program] = activation
::method heldFile                          /* an open file stays the one that it is, whatever the library list says now; or .nil */
  expose activations
  use strict arg program, name
  a = activations[program]; if a == .nil then return .nil; f = a~files[name~upper]; if f == .nil then return .nil
  if f~library~find(f~name, "*FILE") \== f then return .nil; return f
::method isOpen                            /* does an active program have it open?  Also: the physical file under a logical one */
  expose activations
  use strict arg object
  do a over activations~allItems; do f over a~files~allItems; if f == object then return .true; if f~isA(.As400LogicalFile) then if f~physicals~hasItem(object) then return .true; end; end
  return .false
::method activeHolds                       /* the locks that open files need between two calls */
  expose activations
  out = .array~new
  do a over activations~allItems; d = as400FilesOf(a~program)
    do n over a~files~allIndexes; f = a~files[n]; s = "*SHRUPD"; if d[n] == "I" | f~isA(.As400DisplayFile) then s = "*SHRRD"; out~append(.array~of(f, s, a~program~name)); if f~isA(.As400LogicalFile) then do g over f~physicals; out~append(.array~of(g, s, a~program~name)); end; end
  end
  return out
::method activeRecords                     /* and the records that they have for update */
  expose activations slots
  out = .array~new
  do a over activations~allItems; do n over a~files~allIndexes
    f = a~files[n]; b = a~blocks[n]; r = b~substr(27, 4)~c2d; if b~substr(37, 1) \== "E4"x | r = 0 then iterate; s = slots[f]; if s == .nil then iterate
    if r <= s~items then if s[r]~left(1) \== "-" then do e over f~entries; if f~encode(e[1]) == s[r] then do; out~append(.array~of(f~physical, e[2], e[3], a~program~name)); leave; end; end
  end; end
  return out
::method reclaim                           /* RCLRSC: -> how many programs were active */
  expose activations slots openPrints system
  n = activations~items; activations~empty; self~settlePapers; slots~empty; do f over openPrints~allItems; f~status = "RDY"; end; openPrints~empty
  ignore = system~locks~takeRecords(self, .array~new); system~locks~leave(self, .true); return n
/* ---- printer files with DDS ---- */
::method paperFor                          /* the open print file of a program -> As400PrintOut; the first record opens it */
  expose papers system
  use strict arg program, name, file
  do x over papers; if x[1] == program & x[2] == name then return x[3]; end
  parse value file~queue with l "/" n; q = self~locate(n, "*OUTQ", l, "*OBJOPR *READ *ADD"); o = .As400PrintOut~new(self, file, program, q); papers~append(.array~of(program, name, o)); return o
::method settlePapers private              /* the files of programs that are not active any more are complete */
  expose papers activations
  old = papers; papers = .array~new
  do x over old
    if activations[x[1]] \== .nil then do; papers~append(x); iterate; end
    x[3]~close; f = x[3]~spooled; self~complete("Spooled file" f~name "number" f~number "is in" x[3]~queue~qualified".")
  end
::method descriptors                       /* the stream files that its programs have open */
  expose streams
  if \var("STREAMS") then streams = .As400Descriptors~new(self); return streams
::method hostPrograms                      /* what a program of the CPU emulator can call beside its own kind */
  use strict arg r
  return .As400HostPrograms~new(self, r)
::method printed                           /* what a program gave that another one called */
  expose lines
  use strict arg r
  if r~prints then do; f = self~spoolOf(r); self~complete("Spooled file" f~name "number" f~number "is in QGPL/QPRINT."); end; else lines~appendAll(r~output)
::method spoolOf private                   /* the printed lines of a run: behind those that its program has open, or a new file */
  expose openPrints system
  use strict arg r
  p = r~printing; f = .nil; if p \== .nil then f = openPrints[p]; q = system~library("QGPL")~find("QPRINT", "*OUTQ")
  if f \== .nil then if q~spooled(f~number) \== f then f = .nil
  if f == .nil then f = q~spool(r~program~name, self~string, r~output); else f~lines~appendAll(r~output)
  if p \== .nil then do; openPrints~remove(p); if r~printer == p then do; openPrints[p] = f; f~status = "OPN"; end; else if f~status == "OPN" then f~status = "RDY"; end
  return f
::method settleMq                          /* the unit of work of its messages: committed, or taken back.  "" or what MQ said */
  expose mqLink
  use strict arg final
  if mqLink == .nil then return ""
  if final then a = mqLink~commit; else a = mqLink~back
  if a~ok then return ""; return a~string
::method unprotected                       /* said once: that file is not journaled */
  expose notCovered
  use strict arg file
  if notCovered~hasItem(file) then return
  notCovered~append(file); self~send(.As400Message~new("*DIAG", "ALC0047", "File" file~qualified "is not journaled: its changes are final at once, also under commitment control."))
::method leaveMq                           /* MQDISC */
  expose mqLink
  if mqLink \== .nil then ignore = mqLink~disconnect; mqLink = .nil
::method began                             /* CPF1124 in the history log; what began there ends there, with CPF1164 */
  expose begun system
  use strict arg where
  if var("BEGUN") then return; begun = .true; system~qhst~add("*INFO", "CPF1124", self, "Job" self~string "started on" date("I") "at" time("N") "in subsystem" where".")
::method end
  expose temporary system run queueWait begun
  if var("BEGUN") then do; if begun then system~qhst~add("*INFO", "CPF1164", self, "Job" self~string "ended on" date("I") "at" time("N")"."); begun = .false; end
  if self~rexx \== .nil then do; r = self~rexx; self~rexx = .nil; r~interrupt; end      /* a REXX procedure that waits for its person: its thread ends */
  queueWait = .nil
  signal on syntax name wrong
  n = system~journals~finishJob(self); if n > 0 then system~record(self, .As400Message~new("*INFO", "", n "changes that were not committed were rolled back at the end of the job."))
  signal off syntax
leaving:
  ignore = self~reclaim; self~leaveMq; run = .nil; system~locks~leave(self)
  self~status = "OUTQ"; system~dropTemporary(temporary); return
wrong:                                     /* it stays open in the journal, and the next start of the system takes it back */
  system~record(self, as400Caught(condition("O"))); signal leaving

::class As400Outcome public inherit As400Module
::attribute status get                     /* OK WAITING ESCAPE */
::attribute message get                    /* the escape message, or .nil */
::attribute lines get
::method init
  expose status message lines
  use strict arg status, message, lines
::method ok
  expose status
  return status \== "ESCAPE"
::method text
  expose message lines
  out = lines~section(1); if message \== .nil then out~append(message~string)
  return out~makeString("L", "0A"x)

::class As400QueueWait public inherit As400Module
::attribute queue get
::attribute forever get
::method init
  expose queue order key until forever
  use strict arg queue, order, key, seconds
  numeric digits 20; forever = seconds < 0; until = 0; if \forever then until = time("F") + seconds * 1000000
::method late                              /* is its time over? */
  expose until forever
  numeric digits 20; if forever then return .false; return time("F") >= until
::method due                               /* is there something for it to do? */
  expose queue order key
  if self~late then return .true; return queue~placeOf(order, key) > 0
