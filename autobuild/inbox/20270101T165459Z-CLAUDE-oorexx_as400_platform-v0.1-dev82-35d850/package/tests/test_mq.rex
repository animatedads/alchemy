/* test_mq.rex - the calls of MQ over the Queue Fabric.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Queue Fabric: ChatGPT. */
.local~checks = 0; .local~bad = 0
root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); j = s~newJob("H", "QSECOFR"); .local~j = j
say "the queue manager is the Fabric"
call rc j~mqConnect, 2059, "MQCONN before STRMQM"; call shows "WRKMQM", "*ENDED"; call refuses "WRKMQMQ", "AMQ8146", "no queues without it"; call ok "STRMQM"; call shows "WRKMQM", "Queue Fabric 0.9"
call ok "CRTMQMQ 'ORDERS.IN' MAXDEPTH(3)"; call refuses "CRTMQMQ 'orders.in'", "AMQ8101", "there is one"; call refuses "CRTMQMQ 'A B'", "AMQ8101", "no name"; call shows "WRKMQMQ", "SYSTEM.DEAD.LETTER.QUEUE"
call ok "CALL AMQSPUT4 PARM('ORDERS.IN' 'first order')"; call shows "CALL AMQSBCG4 PARM('ORDERS.IN')", "first order"; call shows "WRKMQMMSG 'ORDERS.IN'", "first order"; call shows "CALL AMQSGET4 PARM('ORDERS.IN')", "<first order>"; call shows "CALL AMQSGET4 PARM('ORDERS.IN')", "2033 MQRC_NO_MSG_AVAILABLE"
say "handles and options"
c = j~mqConnect; call rc c~open("NO.SUCH", "INPUT"), 2085, "a queue that is not there"; call rc c~open("ORDERS.IN", "SIDEWAYS"), 2046, "an option"; i = c~open("ORDERS.IN", "INPUT BROWSE")~value; o = c~open("ORDERS.IN", "OUTPUT")~value
call rc c~get(o), 2037, "MQGET at an output handle"; call rc c~put(i, .directory~new, "x"), 2039, "MQPUT at an input handle"; call rc c~get(99), 2019, "no handle"; call rc c~get(i, "MATCH_CORREL_ID"), 2247, "to choose by correlation is not there, and it is said"
md = .directory~new; md["PRIORITY"] = 10; call rc c~put(o, md, "x"), 2050, "priority"; md = .directory~new; md["COLOUR"] = 1; call rc c~put(o, md, "x"), 2026, "a field that no descriptor has"
say "order, descriptor, limits"
md = .directory~new; md["PRIORITY"] = 2; call rc c~put(o, md, "low"), 0; md["PRIORITY"] = 7; md["CORRELID"] = "C7"; md["REPLYTOQ"] = "ANSWERS"; md["MSGTYPE"] = "REQUEST"; call rc c~put(o, md, "high"), 0; md["PRIORITY"] = 2; call rc c~put(o, md, "low 2"), 0
call rc c~put(o, md, "one too many"), 2053, "MAXDEPTH"; call check "MQINQ depth", c~depth(i)~value = 3
t = ""; do 4; a = c~get(i, "BROWSE_NEXT"); if a~ok then t = t a~value["PAYLOAD"]","; else t = t a~reason; end; call check "browse in order, and nothing is taken", t == " high, low, low 2, 2033" & c~depth(i)~value = 3, t
m = c~get(i)~value; call check "the descriptor", m["PAYLOAD"] m["CORRELID"] m["REPLYTOQ"] m["MSGTYPE"] m["PUTUSER"] == "high C7 ANSWERS REQUEST QSECOFR"
say "units of work"
call rc c~get(i, "SYNCPOINT"), 0; call rc c~put(o, .directory~new, "staged", .true), 0, "staged"; call check "  others do not see what is staged", c~get(i, "BROWSE_FIRST")~value["PAYLOAD"] == "low 2"
call rc c~back, 0; call check "MQBACK: the message is back and the other never was", c~depth(i)~value = 2; call rc c~get(i, "SYNCPOINT"), 0; call rc c~put(o, .directory~new, "kept", .true), 0; call rc c~commit, 0; t = ""; do 3; a = c~get(i); if a~ok then t = t a~value["PAYLOAD"]; end; call check "MQCMIT", t == " low 2 kept" | t == " kept low 2", t
call rc c~commit, 0, "MQCMIT with nothing to do"
say "who may"
call ok "CRTUSRPRF ANN"; a = s~newJob("A", "ANN"); .local~j = a; call refuses "STRMQM", "AMQ8135", "ANN"; call refuses "CRTMQMQ X", "AMQ8135", "ANN"; d = a~mqConnect; call rc d~open("ORDERS.IN", "OUTPUT"), 2035, "MQOPEN"; call refuses "WRKMQMMSG 'ORDERS.IN'", "AMQ8101", "nor read"; call shows "WRKMQMQ", "(no queues)"
.local~j = j; call ok "GRTMQMAUT 'ORDERS.IN' ANN AUT(*PUT)"; h = d~open("ORDERS.IN", "OUTPUT")~value; call rc d~put(h, .directory~new, "from Ann"), 0; call rc d~open("ORDERS.IN", "INPUT"), 2035, "*PUT is not *GET"; call check "who it was stands in the descriptor", c~get(i)~value["PUTUSER"] == "ANN"
md = .directory~new; md["PUTUSER"] = "QSECOFR"; call rc d~put(h, md, "forged"), 0; call check "  and cannot be claimed", c~get(i)~value["PUTUSER"] == "ANN"; call ok "RVKMQMAUT 'ORDERS.IN' ANN AUT(*PUT)"; call rc d~put(h, .directory~new, "late"), 2035, "taken away while the handle is open"
say "ends"
call rc d~disconnect, 0; call ok "GRTMQMAUT 'ORDERS.IN' ANN AUT(*GET *BROWSE)"; call rc c~put(o, .directory~new, "stays"), 0; d = a~mqConnect; h = d~open("ORDERS.IN", "INPUT")~value; call rc d~get(h, "SYNCPOINT"), 0; a~end; call check "a job that ends with work not committed gives it back", c~get(i, "BROWSE_FIRST")~value["PAYLOAD"] == "stays"
md = .directory~new; md["PERSISTENCE"] = 0; call rc c~put(o, md, "gone tomorrow"), 0; s~powerDown; s = .As400System~new(root); .local~j = s~newJob("H", "QSECOFR"); call shows "CALL AMQSGET4 PARM('ORDERS.IN')", "<stays>"; call shows "WRKMQMQ", "ORDERS.IN                                 0"
call ok "ENDMQM"; call rc .j~mqConnect, 2059, "after ENDMQM"; call ok "STRMQM"; call ok "DLTMQMQ 'ORDERS.IN'"
say "the host's own Fabric"
f = .ObjectQueueManager~new("", .QueueGraphPayloadCodec~new, "*SYSTEM"); ignore = f~createQueue("GRID", "TEMPORARY", "DEFAULT", 0, "*SYSTEM"); s2 = .As400System~new(root"2"); s2~mq~give(f, "GRID.QM"); .local~j = s2~newJob("H", "QSECOFR")
call ok "STRMQM"; call shows "WRKMQMQ", "GRID"; call check "  only what it has", f~queues~items = 1; call ok "CALL AMQSPUT4 PARM(GRID 'hello')"; call check "  a message of ours is a message of the Fabric", f~get("GRID", "*SYSTEM")~value~payload == "hello"
q = f~put("GRID", .array~of(1, 2), .nil, "*SYSTEM"); call check "  one of the Fabric without a descriptor can be read", .j~do("CALL AMQSBCG4 PARM(GRID)")~ok
s~powerDown; s2~powerDown; address system "rm -rf '"root"' '"root"2'"
say; say .checks "checks," .bad "failed"; exit .bad > 0

rc: procedure; a = arg(1); r = "a connection"; if a~isA(.As400MqAnswer) then r = a~reason; call check "  MQRC" arg(2)":" arg(3), r = arg(2), a~string; return
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refuses: procedure; c = arg(1); o = .j~do(c); m = "nothing"; if o~message \== .nil then m = o~message~id; call check "  " || arg(2) || ":" arg(3), m == arg(2), c "->" o~text; return
shows: procedure; o = .j~do(arg(1)); call check "  " || arg(1) "shows" arg(2), o~ok & o~text~pos(arg(2)) > 0, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(900)~strip
  return
::requires "As400System.cls"
