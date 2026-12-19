/* graph_oorexx.rex MODE FILE -- the ooRexx end of the QGRAPH1 cross-test, with Queue Fabric dev8's own codec.
   encode: write FILE: a transmission envelope carrying a VIEW-like Directory (strings, a nested Directory, an Array).
   decode: read FILE (written by cREXX), decode it, print the envelope and payload fields sorted.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 17 Dec 2026. */
parse arg mode file .
reg=.QueuePayloadTypeRegistry~new
ignore=reg~register(.QueueTransmissionEnvelope~PERSISTENT_TYPE, .QueueTransmissionEnvelopeFactory~new)
codec=.QueueGraphPayloadCodec~new(reg)
if mode=="encode" then do
  m=.directory~new; m["type"]="VIEW"; m["alive"]="MI1=1 MI2=1"; m["age"]="MI1=0 MI2=1"; m["svc"]="J1.P1=MI1@3"
  m["mis"]="MI1 MI2"; n=.directory~new; n["a"]="1"; m["nested"]=n; m["list"]=.array~of("x", "y", "z")
  m["from"]="MU-LON"; m["empty"]=""
  e=.QueueTransmissionEnvelope~new("T-0001", "GRID.MU-LON", "XMIT", "PKG-1", "GRID.MI1", "INBOX", m, .nil, 0, .false, "GRID")
  call charout file, codec~encode(e); call charout file
  exit 0
end
text=charin(file, 1, chars(file)); call charout file
e=codec~decode(text)
say "envelope" e~transferId e~sourceManager e~destinationManager e~destinationQueue e~securityDomain
p=e~payload
do k over p~allIndexes~sort
  v=p[k]
  if v~isA(.Directory) then v="DIR:"v~allIndexes~sort~makeString("L", ",")
  else if v~isA(.Array) then v="ARR:"v~makeString("L", ",")
  say k"="v
end
::requires "ObjectQueueFabric.cls"
