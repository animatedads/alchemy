/* stage_sizes.rex: bytes added per payload byte at each Queue Fabric encoding stage on the XTP path.
   Probe by Claude (Opus 5.5), node-deploy chat, 13 Dec 2026.  Architecture: Tom Dyer.  Queue Fabric: ChatGPT. */
codec=.QueueGraphPayloadCodec~new
do n over .array~of(0, 1000)
  p=copies("x", n)
  g=codec~encode(p)
  r1=.QueueRecordCodec~encode("ROW", .array~of(p))
  r2=.QueueRecordCodec~encode("DELIVER", .array~of("2", g))
  say "payload" n": graph codec" g~length"; one record field" r1~length"; DELIVER(graph)" r2~length"; hex seal of DELIVER" r2~length*2
end
say "graph codec sample:" codec~encode("ab")~left(120)
say "record sample:" .QueueRecordCodec~encode("ROW", .array~of("ab"))~left(120)
::requires "ObjectQueueFabric.cls"
::requires "ObjectQueueChannels.cls"
