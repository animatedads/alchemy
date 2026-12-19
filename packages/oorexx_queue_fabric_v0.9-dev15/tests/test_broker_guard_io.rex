managerA = .ObjectQueueManager~new("", .QueueGraphPayloadCodec~new, "admin")
managerB = .ObjectQueueManager~new("", .QueueGraphPayloadCodec~new, "admin")
call ok managerA~createQueue("XMIT.B", "TEMPORARY", "OPS", 0, "admin"), "create xmit"
call ok managerB~createQueue("WORK", "TEMPORARY", "OPS", 0, "admin"), "create work"
call ok managerB~grant("WORK", "wire", .QueueAccess~PUT, "admin"), "grant wire put"
call ok managerB~grant("WORK", "wire", .QueueAccess~BROWSE, "admin"), "grant wire browse"
call ok managerB~grant("WORK", "wire", .QueueAccess~GET, "admin"), "grant wire get"

gate = .CycleGate~new
transport = .BlockingTransport~new(gate)
fabricA = .QueueChannelFabric~new("A", managerA, transport, "admin")
fabricB = .QueueChannelFabric~new("B", managerB, transport, "admin")
ignore = transport~registerEndpoint("B", fabricB)
call ok fabricA~defineSenderChannel("A.TO.B", "XMIT.B", "B", "B.FROM.A", "admin", "wire", 4, "TEMPORARY", "admin"), "define sender"
call ok fabricB~defineReceiverChannel("B.FROM.A", "A", "wire", "TEMPORARY", "admin"), "define receiver"
call ok fabricA~startSenderChannel("A.TO.B", "admin"), "start sender"
call ok fabricB~startReceiverChannel("B.FROM.A", "admin"), "start receiver"
call ok fabricA~defineRemoteQueue("REMOTE.WORK", "WORK", "B", "XMIT.B", "A.TO.B", "OPS", "TEMPORARY", "admin", "admin"), "define remote"
call ok fabricA~grantRemotePut("REMOTE.WORK", "app", "admin"), "grant app"
call ok fabricA~put("REMOTE.WORK", .array~of("rich", .directory~new), .nil, "app"), "queue remote object"

/* Real queue/receipt path, deterministic blocked transport. A listener must
   be able to enter the service guard while the pumper awaits its reply. */
listener = .WitnessListener~new(gate)
service = .QueueBrokerService~new("guard-regression", fabricA, listener, .nil, "admin", 0.01)
call ok service~start, "start"
gate~awaitOutbound
/* This status read must complete while delivery is still suspended. */
call assert service~state = .QueueBrokerServiceState~RUNNING, "status accessible during outbound I/O"
gate~permitListener
/* No time-based assumption: wait until runListener has entered serveOne. */
gate~awaitIngress
call ok service~stop, "stop while delivery awaits reply"
call assert service~state = .QueueBrokerServiceState~STOPPED, "stop visible before release"
gate~permitReply
service~waitForStop
call assert service~sentCount = 1, "one matching receipt accepted"
call assert managerA~depth("XMIT.B", "admin")~value["total"] = 0, "sender ACK after receipt"
call assert managerB~depth("WORK", "wire")~value["total"] = 1, "one receiver delivery"
/* Exception releases cycle gate; next cycle can run. */
policy = .ThrowOncePolicy~new
service2 = .QueueBrokerService~new("failure-gate", fabricA, .nil, policy)
call assert expectFailure(service2), "admission exception propagated"
cycle = service2~pumpCycle
call assert cycle~failures = 0, "cycle gate recovered after exception"
say "PASS broker guard: ingress, status, stop, matching receipt, exception cleanup"
exit 0
expectFailure: procedure
  use strict arg service
  signal on syntax name caught
  ignore = service~pumpCycle
  signal off syntax
  return .false
caught:
  return .true
ok: procedure
  use arg result, label
  if result == .nil | \result~ok then do
    if result == .nil then say "ASSERT FAILED:" label "nil result"
    else say "ASSERT FAILED:" label result~code result~detail
    exit 1
  end
  return
assert: procedure
  use arg condition, label
  if \condition then do
    say "ASSERT FAILED:" label
    exit 1
  end
  return

::requires "ObjectQueueBrokerService.cls"
::class CycleGate
::method init
  expose outbound listenerAllowed ingress replyAllowed
  outbound = .false
  listenerAllowed = .false
  ingress = .false
  replyAllowed = .false
::method awaitOutbound
  expose outbound
  guard on when outbound
::method noteOutbound
  expose outbound
  outbound = .true
::method permitListener
  expose listenerAllowed
  listenerAllowed = .true
::method awaitListenerPermission
  expose listenerAllowed
  guard on when listenerAllowed
::method noteIngress
  expose ingress
  ingress = .true
::method awaitIngress
  expose ingress
  guard on when ingress
::method permitReply
  expose replyAllowed
  replyAllowed = .true
::method awaitReply
  expose replyAllowed
  guard on when replyAllowed
::class BlockingTransport subclass QueueInProcessTransport
::method init
  expose gate
  use strict arg gate
  self~init:super
::method deliver unguarded
  expose gate
  use strict arg remoteManager, remoteChannel, envelope, principal
  gate~noteOutbound
  gate~awaitReply
  return self~deliver:super(remoteManager,remoteChannel,envelope,principal)
::class WitnessListener
::method init
  expose gate
  use strict arg gate
::method start
  return .true
::method stop
  return .true
::method serveOne unguarded
  expose gate
  gate~awaitListenerPermission
  gate~noteIngress
  call SysSleep 0.01
  return .QueueOperationResult~success
::class ThrowOncePolicy subclass QueueBrokerAdmissionPolicy
::method init
  expose thrown
  self~init:super
  thrown = .false
::method admitPump
  expose thrown
  use strict arg service, channel
  if \thrown then do
    thrown = .true
    raise syntax 88.900 array("injected admission failure")
  end
  return self~admitPump:super(service,channel)
