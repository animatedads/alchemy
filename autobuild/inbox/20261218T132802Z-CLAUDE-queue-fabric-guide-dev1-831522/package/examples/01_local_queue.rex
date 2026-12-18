/* 01_local_queue.rex -- Queue Fabric in one process: a queue, a put, a claim, an ack.
   A queue holds objects (here a Directory with an Array in it), not strings.  Every call names who is calling
   ("admin", "producer", "worker"), and the queue says who may do what (grant).  Every call returns a result:
   ~ok, ~code, ~detail and ~value.
   Architecture: Tom Dyer.  Queue Fabric: ChatGPT.  This example: Claude (Opus 5.5), 18 Dec 2026. */
qm = .ObjectQueueManager~new("", .QueueGraphPayloadCodec~new, "admin")    /* "" = in memory, no store */
call must qm~createQueue("WORK", "TEMPORARY", "DEMO", 10, "admin"), "create WORK (at most 10 packages)"
call must qm~grant("WORK", "producer", .QueueAccess~PUT, "admin"), "let producer put"
call must qm~grant("WORK", "worker", .QueueAccess~GET, "admin"), "let worker take"
call must qm~grant("WORK", "worker", .QueueAccess~BROWSE, "admin"), "let worker look (depth needs BROWSE)"

job = .directory~new
job["kind"] = "customer-block"
job["block"] = 3
job["files"] = .array~of("mock_customers.csv", "mock_uk_customers.csv")
r = qm~put("WORK", job, .table~new, "producer")
call must r, "put"
say "put package" r~value~packageId

r = qm~claim("WORK", "worker")          /* claim: the package is the worker's until it acks (or gives it back) */
call must r, "claim"
pkg = r~value
say "claimed: kind" pkg~payload["kind"]", block" pkg~payload["block"]", second file" pkg~payload["files"][2]
call must qm~ack("WORK", pkg~packageId, pkg~claimToken, "worker"), "ack"
say "queue depth now" qm~depth("WORK", "worker")~value["total"]
exit 0

must: procedure
  use arg result, what
  if \result~ok then do; say "FAILED:" what result~code result~detail; exit 1; end
  return
::requires "ObjectQueueFabric.cls"
