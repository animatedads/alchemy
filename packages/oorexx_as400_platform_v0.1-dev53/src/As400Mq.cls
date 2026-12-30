/* As400Mq.cls - the calls of MQ, and no queue manager: each goes through to the estate's Queue Fabric (ChatGPT).
 * Architecture: Tom Dyer ("rather than write a queue manager punch through to queue fabric").  Code: Claude (Opus 5.6).
 * The Fabric has the queues, the messages, who may use them, the units of work, the journal, the routes and the channels.  Here is only
 * what it does not know: a connection of a job, its handles, the message descriptor, and the reason codes.
 * Every call returns an As400MqAnswer: cc 0, 1 or 2, the reason, and what came of it.  Nothing is raised at the caller.
 * The user of the Fabric is the user profile; who has *ALLOBJ is its administrator. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400WorkList.cls"
::requires "ObjectQueueFabric.cls"

::class As400MqAnswer public inherit As400Module
::attribute cc get
::attribute reason get
::attribute value get
::attribute detail get                     /* what the Fabric said */
::constant NAMES "0:NONE 2016:GET_INHIBITED 2018:HCONN_ERROR 2019:HOBJ_ERROR 2026:MD_ERROR 2030:MSG_TOO_BIG_FOR_Q 2033:NO_MSG_AVAILABLE 2035:NOT_AUTHORIZED 2036:NOT_OPEN_FOR_BROWSE 2037:NOT_OPEN_FOR_INPUT 2039:NOT_OPEN_FOR_OUTPUT 2042:OBJECT_IN_USE 2046:OPTIONS_ERROR 2048:PERSISTENT_NOT_ALLOWED 2050:PRIORITY_ERROR 2051:PUT_INHIBITED 2053:Q_FULL 2055:Q_NOT_EMPTY 2058:Q_MGR_NAME_ERROR 2059:Q_MGR_NOT_AVAILABLE 2085:UNKNOWN_OBJECT_NAME 2100:OBJECT_ALREADY_EXISTS 2152:OBJECT_NAME_ERROR 2195:UNEXPECTED_ERROR 2247:MATCH_OPTIONS_ERROR"
::method init
  expose cc reason value detail
  use strict arg reason = 0, value = .nil, detail = ""
  cc = 2; if reason = 0 then cc = 0
::method ok
  expose cc
  return cc < 2
::method string
  expose cc reason detail
  t = ""; do w over self~NAMES~makeArray(" "); if w~left(4) == reason || ":"~left(4 - reason~length) then t = w~substr(w~pos(":") + 1); end
  s = "MQCC" cc "MQRC" reason; if t \== "" then s = s "MQRC_"t; if detail \== "" then s = s "("detail")"
  return s

/* the Fabric as the platform has it: one, that the host gives, or one of our own in the folder of the system */
::class As400Mq public inherit As400Module
::constant ADMIN "*SYSTEM"                 /* no user profile can have this name */
::attribute name get
::attribute fabric get                     /* ObjectQueueManager, or .nil when it is not started */
::method init
  expose system name fabric given
  use strict arg system
  name = "ALCHEMY.QM1"; fabric = .nil; given = .nil; if system~value("QMQMSTS") == "*ACTIVE" then self~start
::method give                              /* the host's own ObjectQueueManager, whose administrator is ADMIN */
  expose given name
  use strict arg object, itsName
  given = object; name = itsName
::method start
  expose system fabric given
  if fabric \== .nil then return
  if given \== .nil then do; fabric = given; return; end                            /* its queues, its dead letters */
  fabric = .ObjectQueueManager~new(system~root"/MQ", .QueueGraphPayloadCodec~new, self~ADMIN)
  dead = "SYSTEM.DEAD.LETTER.QUEUE"; if fabric~queue(dead) == .nil then do; self~must(fabric~createQueue(dead, "PERMANENT", "DEFAULT", 0, self~ADMIN)); self~must(fabric~setDeadLetterQueue(dead, self~ADMIN)); end
::method stop
  expose system fabric
  do j over system~jobs; j~leaveMq; end; fabric = .nil
::method must private
  use strict arg r
  if \r~ok then call as400Escape "AMQ8101", "The Queue Fabric refused:" r~code r~detail
::method principal
  use strict arg job
  if job~has("*ALLOBJ") then return self~ADMIN
  return job~userName
::method reasonOf class                    /* the Fabric's code -> the reason of MQ */
  use strict arg r, full = .false
  if r~ok then return 0
  select case r~code
    when "QUEUE_NOT_FOUND", "ROUTE_DESTINATION_NOT_FOUND" then return 2085
    when "ACCESS_DENIED", "ROUTE_SECURITY_DOMAIN_DENIED", "SECURITY_DOMAIN_MISMATCH" then return 2035
    when "QUEUE_EMPTY" then return 2033
    when "QUEUE_FULL_OR_DISABLED" then return 2053
    when "QUEUE_EXISTS" then return 2100
    when "QUEUE_NOT_EMPTY" then return 2055
    when "PERSISTENCE_UNAVAILABLE", "PAYLOAD_NOT_PERSISTABLE" then return 2048
    when "INVALID_QUEUE_NAME" then return 2152
    when "INVALID_EXPIRY" then return 2026
    otherwise return 2195
  end
::method answer class
  use strict arg r, value = .nil
  if r~ok then return .As400MqAnswer~new(0, value)
  return .As400MqAnswer~new(self~reasonOf(r), .nil, strip(r~code r~detail))

/* what one job has: MQCONN gave it */
::class As400MqConnection public inherit As400Module
::attribute mq get
::method init
  expose mq job who handles last unit
  use strict arg mq, job
  who = mq~principal(job); handles = .directory~new; last = 0; unit = .nil
::method fabric private
  expose mq
  return mq~fabric
/* MQOPEN: options INPUT OUTPUT BROWSE INQUIRE */
::method open
  expose who handles last mq
  use strict arg queue, options
  if mq~fabric == .nil then return .As400MqAnswer~new(2018)
  need = .array~new; do o over options~upper~makeArray(" ")
    if o == "" then iterate; k = wordPos(o, "INPUT OUTPUT BROWSE INQUIRE"); if k = 0 then return .As400MqAnswer~new(2046, , o)
    need~append(word("GET PUT BROWSE BROWSE", k))
  end
  if need~items = 0 then return .As400MqAnswer~new(2046, , "no option")
  q = mq~fabric~queue(queue); if q == .nil then return .As400MqAnswer~new(2085, , queue)
  do a over need; if \mq~fabric~accessAllowed(queue, who, a) then return .As400MqAnswer~new(2035, , who a queue); end
  last += 1; h = .directory~new; h["QUEUE"] = q~name; h["OPTIONS"] = options~upper; handles[last] = h
  return .As400MqAnswer~new(0, last)
::method handle private
  expose handles
  use strict arg hobj
  return handles[hobj]
::method close                             /* MQCLOSE */
  expose handles
  use strict arg hobj
  if handles~remove(hobj) == .nil then return .As400MqAnswer~new(2019)
  return .As400MqAnswer~new
/* MQPUT.  Of the descriptor: PRIORITY 0-9, PERSISTENCE, CORRELID, REPLYTOQ, MSGTYPE, FORMAT, EXPIRY in tenths of a second */
::method put
  expose who mq job unit
  use strict arg hobj, md, payload, syncpoint = .false
  if mq~fabric == .nil then return .As400MqAnswer~new(2018)
  h = self~handle(hobj); if h == .nil then return .As400MqAnswer~new(2019)
  if h["OPTIONS"]~wordPos("OUTPUT") = 0 then return .As400MqAnswer~new(2039)
  g = .directory~new; g["PRIORITY"] = 0; g["PERSISTENCE"] = 1; g["CORRELID"] = ""; g["REPLYTOQ"] = ""; g["MSGTYPE"] = "DATAGRAM"; g["FORMAT"] = "MQSTR"; g["EXPIRY"] = -1
  do k over md~allIndexes; if wordPos(k, "MSGID PUTUSER PUTTIME BACKOUTCOUNT") > 0 then iterate; if \g~hasIndex(k) then return .As400MqAnswer~new(2026, , k); g[k] = md[k]; end
  if wordPos(g["PRIORITY"], "0 1 2 3 4 5 6 7 8 9") = 0 then return .As400MqAnswer~new(2050, , g["PRIORITY"])
  if wordPos(g["MSGTYPE"], "DATAGRAM REQUEST REPLY REPORT") = 0 | wordPos(g["PERSISTENCE"], "0 1") = 0 | \g["EXPIRY"]~datatype("W") then return .As400MqAnswer~new(2026)
  o = .table~new; o["priority"] = g["PRIORITY"]; o["persistent"] = g["PERSISTENCE"] = 1; o["correlationId"] = g["CORRELID"]; o["replyTo"] = g["REPLYTOQ"]; if g["EXPIRY"] > 0 then o["expirySeconds"] = g["EXPIRY"] / 10
  t = .table~new; t["MSGTYPE"] = g["MSGTYPE"]; t["FORMAT"] = g["FORMAT"]; t["PUTUSER"] = job~userName; t["PUTTIME"] = date("S") time("N"); o["headers"] = t
  if syncpoint then return .As400Mq~answer(mq~fabric~uowPut(self~unit, h["QUEUE"], payload~string, o))
  r = mq~fabric~put(h["QUEUE"], payload~string, o, who); if \r~ok then return .As400Mq~answer(r)
  return .As400Mq~answer(r, self~message(r~value))
/* MQGET.  options: SYNCPOINT, BROWSE_FIRST, BROWSE_NEXT.  -> a directory with the descriptor and PAYLOAD */
::method get
  expose who mq
  use strict arg hobj, options = ""
  if mq~fabric == .nil then return .As400MqAnswer~new(2018)
  h = self~handle(hobj); if h == .nil then return .As400MqAnswer~new(2019)
  options = options~upper; do o over options~makeArray(" "); if o \== "" & wordPos(o, "SYNCPOINT BROWSE_FIRST BROWSE_NEXT") = 0 then do; if o == "MATCH_CORREL_ID" | o == "MATCH_MSG_ID" then return .As400MqAnswer~new(2247, , "the Fabric hands out the next message only"); return .As400MqAnswer~new(2046, , o); end; end
  if wordPos("BROWSE_FIRST", options) > 0 then do
    if h["OPTIONS"]~wordPos("BROWSE") = 0 then return .As400MqAnswer~new(2036)
    r = mq~fabric~browse(h["QUEUE"], who); if r~ok then h["SEEN"] = .array~of(r~value~priority, r~value~sequence)
  end
  else if wordPos("BROWSE_NEXT", options) > 0 then do                          /* the one behind the last that this handle saw */
    if h["OPTIONS"]~wordPos("BROWSE") = 0 then return .As400MqAnswer~new(2036)
    next = .nil; do x over mq~fabric~authorisedPackages(who)
      if \x~currentQueue~caselessEquals(h["QUEUE"]) | x~state \== "READY" then iterate
      if h~hasIndex("SEEN") then if x~priority > h["SEEN"][1] | (x~priority = h["SEEN"][1] & x~sequence <= h["SEEN"][2]) then iterate
      if next == .nil then next = x; else if x~priority > next~priority | (x~priority = next~priority & x~sequence < next~sequence) then next = x
    end
    if next == .nil then return .As400MqAnswer~new(2033)
    h["SEEN"] = .array~of(next~priority, next~sequence); return .As400MqAnswer~new(0, self~message(next))
  end
  else do
    if h["OPTIONS"]~wordPos("INPUT") = 0 then return .As400MqAnswer~new(2037)
    if wordPos("SYNCPOINT", options) > 0 then r = mq~fabric~uowGet(self~unit, h["QUEUE"]); else r = mq~fabric~get(h["QUEUE"], who)
  end
  if \r~ok then return .As400Mq~answer(r)
  return .As400Mq~answer(r, self~message(r~value))
::method message private
  use strict arg p
  d = .directory~new; d["MSGID"] = p~packageId; d["CORRELID"] = p~correlationId; d["REPLYTOQ"] = p~replyTo; d["PRIORITY"] = p~priority; d["PERSISTENCE"] = p~persistent = .true; d["BACKOUTCOUNT"] = p~backoutCount
  do k over .array~of("MSGTYPE", "FORMAT", "PUTUSER", "PUTTIME"); d[k] = ""; if p~headers[k] \== .nil then d[k] = p~headers[k]; end      /* what came another way has none */
  d["PAYLOAD"] = p~payload; return d
::method depth                             /* MQINQ of CURDEPTH */
  expose who mq
  use strict arg hobj
  if mq~fabric == .nil then return .As400MqAnswer~new(2018)
  h = self~handle(hobj); if h == .nil then return .As400MqAnswer~new(2019)
  r = mq~fabric~depth(h["QUEUE"], who); if \r~ok then return .As400Mq~answer(r)
  return .As400Mq~answer(r, r~value["total"])
::method unit private
  expose who mq unit
  if unit == .nil then unit = mq~fabric~beginUnitOfWork(who)~value
  return unit
::method commit                            /* MQCMIT */
  expose mq unit
  if unit == .nil then return .As400MqAnswer~new
  u = unit; unit = .nil; r = mq~fabric~commitUnitOfWork(u); if \r~ok then ignore = mq~fabric~rollbackUnitOfWork(u); return .As400Mq~answer(r)
::method back                              /* MQBACK */
  expose mq unit
  if unit == .nil then return .As400MqAnswer~new
  u = unit; unit = .nil; return .As400Mq~answer(mq~fabric~rollbackUnitOfWork(u))
::method disconnect                        /* MQDISC, and the end of a job: what was not committed is taken back */
  expose handles mq
  a = .As400MqAnswer~new; if mq~fabric \== .nil then a = self~back; handles = .directory~new; return a

/* the calls as the samples of MQ make them: CALL AMQSPUT4 PARM(QUEUE TEXT), AMQSGET4 and AMQSBCG4 PARM(QUEUE) */
::routine as400MqSample public
  use strict arg job, name, queue, text
  c = job~mqConnect; if c~isA(.As400MqAnswer) then call as400Escape "AMQ8101", "MQCONN:" c~string
  way = word("OUTPUT INPUT BROWSE", wordPos(name, "AMQSPUT4 AMQSGET4 AMQSBCG4")); a = c~open(queue, way)
  if \a~ok then call as400Escape "AMQ8101", "MQOPEN:" a~string
  h = a~value; n = 0
  if way == "OUTPUT" then do; a = c~put(h, .directory~new, text); if a~ok then job~show("MQPUT:" a~value["MSGID"]); end
  else do until \a~ok | way == "INPUT" & n >= 100
    a = c~get(h, word("BROWSE_NEXT -", 1 + (way == "INPUT"))~strip("B", "-")); if \a~ok then leave
    n += 1; m = a~value; if way == "BROWSE" then job~show(m["MSGID"] "priority" m["PRIORITY"] m["MSGTYPE"] "from" m["PUTUSER"] m["PUTTIME"]); job~show("<"m["PAYLOAD"]">")
  end
  ignore = c~close(h); if \a~ok then if a~reason = 2033 then job~show("no more messages:" a~string); else call as400Escape "AMQ8101", a~string
/* ---- the commands ---- */
::class As400MqCommands public mixinclass Object
::method mqAdmin private
  use strict arg job
  if \job~has("*ALLOBJ") then call as400Escape "AMQ8135", "Not authorized: that needs *ALLOBJ."
::method mqStarted private
  mq = self~system~mq; if mq~fabric == .nil then call as400Escape "AMQ8146", "The queue manager" mq~name "is not available: STRMQM."
  return mq
::method mqMust private
  use strict arg r
  if \r~ok then call as400Escape "AMQ8101", .As400Mq~answer(r)~string
::method do_strmqm
  use strict arg job, p
  self~mqAdmin(job); self~system~mq~start; self~system~putValue("QMQMSTS", "*ACTIVE"); job~complete("Queue manager" self~system~mq~name "started: it is the Queue Fabric.")
::method do_endmqm
  use strict arg job, p
  self~mqAdmin(job); self~system~mq~stop; self~system~putValue("QMQMSTS", "*ENDED"); job~complete("Queue manager" self~system~mq~name "ended.")
::method do_crtmqmq
  use strict arg job, p
  mq = self~mqStarted; self~mqAdmin(job); n = p["QNAME"]~strip
  if n == "" | n~length > 48 | n~verify(xrange("a", "z")xrange("A", "Z")"0123456789./_%") > 0 then call as400Escape "AMQ8101", .As400MqAnswer~new(2152, , n)~string
  if \p["MAXDEPTH"]~datatype("W") | p["MAXDEPTH"] < 1 then call as400Escape "CPD0084", "MAXDEPTH is 1 or more."
  self~mqMust(mq~fabric~createQueue(n, "PERMANENT", "DEFAULT", p["MAXDEPTH"] + 0, mq~ADMIN)); job~complete("Queue" n "is created.")
::method do_dltmqmq
  use strict arg job, p
  mq = self~mqStarted; self~mqMust(mq~fabric~deleteQueue(p["QNAME"], mq~principal(job))); job~complete("Queue" p["QNAME"] "is deleted.")
::method do_grtmqmaut
  use strict arg job, p
  self~mqRight(job, p, .true)
::method do_rvkmqmaut
  use strict arg job, p
  self~mqRight(job, p, .false)
::method mqRight private
  use strict arg job, p, give
  mq = self~mqStarted; u = self~system~user(p["USER"])~name; who = mq~principal(job)
  do a over p["AUT"]
    w = wordPos(a~text~upper, "*GET *PUT *BROWSE *ALL"); if w = 0 then call as400Escape "CPD0084", a~text "is none of *GET *PUT *BROWSE *ALL."
    do x over word("GET PUT BROWSE GET-PUT-BROWSE", w)~makeArray("-"); if give then self~mqMust(mq~fabric~grant(p["OBJ"], u, x, who)); else self~mqMust(mq~fabric~revoke(p["OBJ"], u, x, who)); end
  end
  job~complete("The authority of" u "to" p["OBJ"] "is changed.")
::method mqOne private                      /* one call of a program, with the reason as an escape message when it fails: AMQ and the number of the reason */
  use strict arg job, queue, way
  c = job~mqConnect; if c~isA(.As400MqAnswer) then call as400Escape "AMQ"c~reason, c~string
  a = c~open(queue, way); if \a~ok then call as400Escape "AMQ"a~reason, a~string
  return .array~of(c, a~value)
::method do_putmqmsg
  use strict arg job, p
  h = self~mqOne(job, p["QNAME"], "OUTPUT"); md = .directory~new; md["PRIORITY"] = p["PTY"] + 0; md["CORRELID"] = p["CORRELID"]; md["REPLYTOQ"] = p["REPLYTOQ"]; a = h[1]~put(h[2], md, p["MSG"], p["SYNCPOINT"] == "*YES"); ignore = h[1]~close(h[2])
  if \a~ok then call as400Escape "AMQ"a~reason, a~string
::method do_getmqmsg
  use strict arg job, p
  h = self~mqOne(job, p["QNAME"], "INPUT"); a = h[1]~get(h[2], word("- SYNCPOINT", 1 + (p["SYNCPOINT"] == "*YES"))~strip("B", "-")); ignore = h[1]~close(h[2])
  if \a~ok then call as400Escape "AMQ"a~reason, a~string
  m = a~value; job~giveBack("MSG", m["PAYLOAD"]); job~giveBack("CORRELID", m["CORRELID"]); job~giveBack("REPLYTOQ", m["REPLYTOQ"])
::method do_mqcmit
  use strict arg job, p
  c = job~mqConnect; if c~isA(.As400MqConnection) then c = c~commit; if \c~ok then call as400Escape "AMQ"c~reason, c~string
::method do_mqback
  use strict arg job, p
  c = job~mqConnect; if c~isA(.As400MqConnection) then c = c~back; if \c~ok then call as400Escape "AMQ"c~reason, c~string
::method do_wrkmqm
  use strict arg job, p
  mq = self~system~mq; t = "*ENDED"; if mq~fabric \== .nil then t = "*ACTIVE"
  w = .As400WorkList~new("Work with Queue Managers", "Name                      Status    Kept in")~option(12, "Queues", "WRKMQMQ")~option(14, "Start", "STRMQM")~option(15, "End", "ENDMQM")
  w~row(mq~name~left(25) t~left(9) "Queue Fabric" .QueueFabricBuild~version); job~work(w)
::method do_wrkmqmq
  use strict arg job, p
  mq = self~mqStarted; who = mq~principal(job)
  w = .As400WorkList~new("Work with Queues" mq~name, "Queue                                 Depth  In work      Max", "(no queues)")~option(4, "Delete", "DLTMQMQ QNAME('&Q')")~option(12, "Messages", "WRKMQMMSG QNAME('&Q')")
  do q over mq~fabric~queues; r = mq~fabric~depth(q~name, who); if \r~ok then iterate
    m = q~maxDepth; if m = 0 then m = "none"; w~row(q~name~left(36) r~value["ready"]~right(6) r~value["inflight"]~right(8) m~right(8), "Q", q~name); end
  job~work(w)
::method do_wrkmqmmsg
  use strict arg job, p
  mq = self~mqStarted; who = mq~principal(job); if mq~fabric~queue(p["QNAME"]) == .nil then call as400Escape "AMQ8101", .As400MqAnswer~new(2085, , p["QNAME"])~string
  if \mq~fabric~accessAllowed(p["QNAME"], who, "BROWSE") then call as400Escape "AMQ8101", .As400MqAnswer~new(2035, , who "BROWSE" p["QNAME"])~string
  w = .As400WorkList~new("Work with Messages" p["QNAME"], "Message                          Pty State    User       Data", "(no messages)")
  do x over mq~fabric~authorisedPackages(who)
    if \x~currentQueue~caselessEquals(p["QNAME"]) then iterate; u = x~headers["PUTUSER"]; if u == .nil then u = ""
    w~row(x~packageId~right(32) x~priority~right(3) x~state~left(8) u~left(10) x~payload~string~left(17)~translate(copies("?", 32), xrange("00"x, "1F"x)))
  end
  job~work(w)
