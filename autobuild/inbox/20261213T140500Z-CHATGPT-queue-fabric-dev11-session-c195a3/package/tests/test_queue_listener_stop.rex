/* No self-connect: stop must wake the real blocked accept. */
manager = .ObjectQueueManager~new("", .QueueGraphPayloadCodec~new, "admin")
channels = .QueueChannelFabric~new("A",manager,.nil,"admin")
listener = .QueueSocketListener~new("A","127.0.0.1",0,channels)
ignore = listener~trustPeer("B","wire","key","12"~copies(32),.array~of("127.0.0.1"))
do 5
  if \listener~start then raise syntax 88.900 array("listener start failed")
  worker = .Message~new(listener,"serveOne")
  worker~start
  do 100 while \listener~accepting
    call SysSleep 0.01
  end
  if \listener~accepting then raise syntax 88.900 array("worker never reached accept")
  if listener~serveOne~code \== "LISTENER_BUSY" then raise syntax 88.900 array("second accept was not refused")
  if \listener~stop then raise syntax 88.900 array("listener stop failed")
  r = worker~result
  if r~code \== "LISTENER_STOPPED" then raise syntax 88.900 array("blocked accept result" r~code)
  r = listener~serveOne
  if r~code \== "LISTENER_STOPPED" then raise syntax 88.900 array("explicit stop restarted listener")
end
if listener~connectionCount \= 0 | listener~rejectedCount \= 0 then raise syntax 88.900 array("stop counted a fake connection")
say "QUEUE FABRIC LISTENER STOP: OK assertions=31"
exit 0
::requires "ObjectQueueSocketTransport.cls"
