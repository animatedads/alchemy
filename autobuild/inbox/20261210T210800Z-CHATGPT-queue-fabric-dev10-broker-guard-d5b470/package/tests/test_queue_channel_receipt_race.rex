/* Architecture: Tom Dyer. Regression qualification for Queue Fabric dev7. */
assertions = 0
manager = .ObjectQueueManager~new("", .QueueGraphPayloadCodec~new, "admin")
call ok manager~createQueue("XMIT", "TEMPORARY", "PROBE", 10, "admin"), "queue"
adapter = .AdversarialTransport~new
fabric = .QueueChannelFabric~new("A", manager, adapter, "admin")
call ok fabric~defineSenderChannel("AB","XMIT","B","AB","admin","wire",0,"TEMPORARY","admin"), "sender"
call ok fabric~startSenderChannel("AB","admin"), "start"
call ok fabric~defineRemoteQueue("REMOTE","INBOX","B","XMIT","AB","PROBE","TEMPORARY","admin","admin"), "alias"
call ok fabric~put("REMOTE","payload",.nil,"admin"), "put"
do mode over .array~of("ACK","WRONG","EXCEPTION","NIL")
  adapter~setMode(mode)
  r = fabric~pump("AB",1,"admin")
  call eq .false,r~ok,"no transport-only ACK:" mode
  call eq 1,manager~depth("XMIT","admin")~value["ready"],"ready:" mode
  call eq 0,manager~browse("XMIT","admin")~value~backoutCount,"no app backout:" mode
end

/* The I/O is deliberately held while a competing pump and administrative
   pause run. Neither must wait for the network, nor start another send. */
adapter~setMode("HOLD")
worker = .Message~new(fabric,"pump","I","AB",1,"admin")
worker~start
adapter~waitEntered
busy = fabric~pump("AB",1,"admin")
call eq "CHANNEL_BUSY",busy~code,"same-channel pump serialized"
call ok fabric~pauseSenderChannel("AB","admin"),"pause while I/O outstanding"
adapter~resumeDelivery
call ok worker~result,"matching receiver receipt permits ACK"
call eq "PAUSED",fabric~senderChannel("AB")~state,"in-flight ACK cannot undo pause"
call eq 0,manager~depth("XMIT","admin")~value["total"],"matching receipt retires exactly once"
call eq 1,fabric~senderChannel("AB")~sentCount,"one successful send"
say "QUEUE FABRIC RECEIPT AND CHANNEL RACE: OK assertions="assertions
exit 0

ok: procedure expose assertions
  use strict arg r,label
  call eq .true,r~ok,label
  return
eq: procedure expose assertions
  use strict arg expected,actual,label
  assertions += 1
  if expected \== actual then do
    say "FAIL" label "expected" expected "actual" actual
    exit 1
  end
  return

::class AdversarialTransport
::method setMode
  expose mode entered proceed
  use strict arg mode
  entered = .false
  proceed = .false
::method waitEntered
  expose entered
  guard on when entered
  return .true
::method resumeDelivery
  expose proceed
  proceed = .true
  return .true
::method deliver
  expose mode entered proceed
  use strict arg remoteManager,channel,envelope,principal
  select
    when mode = "ACK" then return .QueueOperationResult~success("XTP_ACK")
    when mode = "WRONG" then return .QueueOperationResult~success(.QueueTransferReceipt~new("wrong","p","INBOX","now","A"))
    when mode = "EXCEPTION" then raise syntax 88.900 array("adapter exception")
    when mode = "NIL" then return .nil
    otherwise do
      entered = .true
      guard on when proceed
      return .QueueOperationResult~success(.QueueTransferReceipt~new(envelope~transferId,"p",envelope~destinationQueue,"now",envelope~sourceManager))
    end
  end
::requires "ObjectQueueChannels.cls"
