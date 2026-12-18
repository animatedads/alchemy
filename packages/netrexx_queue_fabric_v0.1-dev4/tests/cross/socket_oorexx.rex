/* socket_oorexx.rex MODE ... -- the ooRexx end of the NetRexx socket-transport cross-test, with Queue Fabric dev11's
   own QueueSocketListener and QueueSocketClientTransport, set up as the grid emulator's GridQf sets them up on its
   TCP carrier: manager GRID.<unit>, receiver channel IN.<peer>, principal grid-peer, key id k1, queue INBOX.
     listen DIR COUNT KEYHEX    unit O: listen on 127.0.0.1, write the port to DIR/O.port, serve COUNT connections
                                (printing each outcome), then print each INBOX payload's canonical dump
     send PORT KEYHEX            unit O: send the test payloads to unit N's listener on PORT; print each result
   KEYHEX is the transport key unit O uses (a wrong one shows the refusal).  The other end is QfSocketCross.nrx.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026. */
parse arg mode a1 a2 a3 .
psk = .SHA256~new("grid-psk")~digest || .SHA256~new("grid-psk-2")~digest
if mode == "listen" then do
  dir = a1; count = a2; key = a3; if key == "" then key = psk
  mgr = .ObjectQueueManager~new(dir"/O/in", .QueueGraphPayloadCodec~new, "admin")
  ignore = mgr~createQueue("INBOX", "PERMANENT", "GRID", 100000, "admin")
  ignore = mgr~grant("INBOX", "grid-peer", .QueueAccess~PUT, "admin")
  fab = .QueueChannelFabric~new("GRID.O", mgr, .QueueInProcessTransport~new, "admin")
  lis = .QueueSocketListener~new("GRID.O", "127.0.0.1", 0, fab)
  ignore = fab~defineReceiverChannel("IN.N", "GRID.N", "grid-peer", "TEMPORARY", "admin")
  ignore = fab~startReceiverChannel("IN.N", "admin")
  ignore = lis~trustPeer("GRID.N", "grid-peer", "k1", key, .array~of("127.0.0.1"))
  if \lis~start then do; say "LISTENER did not start:" lis~lastError; exit 1; end
  call charout dir"/O.port.tmp", lis~port; call charout dir"/O.port.tmp"
  "mv" dir"/O.port.tmp" dir"/O.port"
  do count
    r = lis~serveOne
    if r~ok then say "served" r~detail
    else say "refused" r~code r~detail
  end
  ignore = lis~stop
  do forever
    r = mgr~get("INBOX", "admin")
    if \r~ok then leave
    say "got" dump(r~value~payload)
  end
  exit 0
end
/* send */
port = a1; key = a2; if key == "" then key = psk
mgr = .ObjectQueueManager~new(.File~temporaryPath || "/qfx-o-" || random(1, 999999), .QueueGraphPayloadCodec~new, "admin")
ignore = mgr~createQueue("XMIT", "TEMPORARY", "GRID", 64, "admin")
tr = .QueueSocketClientTransport~new("admin")
ignore = tr~registerEndpoint("GRID.N", "127.0.0.1", port, "grid-peer", "k1", key)
fab = .QueueChannelFabric~new("GRID.O", mgr, tr, "admin")
ignore = fab~defineSenderChannel("LINK", "XMIT", "GRID.N", "IN.O", "admin", "grid-peer", 1, "TEMPORARY", "admin")
ignore = fab~defineRemoteQueue("REMOTE", "INBOX", "GRID.N", "XMIT", "LINK", "GRID", "TEMPORARY", "admin", "admin")
ignore = fab~startSenderChannel("LINK", "admin")
ignore = fab~grantRemotePut("REMOTE", "producer", "admin")          /* as GridQfLane */
do i = 1 to 3
  opts = .table~new; opts["securityDomain"] = "GRID"     /* as GridQfLane~send */
  r = fab~put("REMOTE", payload(i), opts, "producer")
  if \r~ok then do; say "put" i "refused" r~code r~detail; iterate; end
  r = fab~pump("LINK", 1, "admin")
  if r~ok then say "sent" i "ok"
  else say "sent" i "refused" r~code r~detail~makeString~left(120)
end
exit 0

payload: procedure
  use arg i
  d = .directory~new
  d["type"] = "STEP"; d["seq"] = i
  if i = 2 then do; s = ""; do b = 0 to 255; s = s || d2c(b); end; d["every"] = s; end
  if i = 3 then d["list"] = .array~of("a", .nil, "c")
  return d

dump: procedure
  use arg v
  return walk(v, .IdentityTable~new, .array~of(0))
walk: procedure
  use arg v, seen, counter
  if v == .nil then return "N"
  if v~class == .String then return "S" || c2x(v)
  k = seen[v]
  if k \== .nil then return "@" || k
  counter[1] = counter[1] + 1; k = counter[1]; seen[v] = k
  if v~isA(.Array) then do
    out = "A" || k || "["
    do i = 1 to v~items
      if i > 1 then out = out || ","
      out = out || walk(v[i], seen, counter)
    end
    return out || "]"
  end
  if v~isA(.Directory) | v~isA(.Table) | v~isA(.IdentityTable) then do
    keys = .array~new
    do key over v~allIndexes; keys~append(c2x(key)); end
    keys = keys~sort
    out = "T" || k || "<" || v~class~id || ">{"
    do i = 1 to keys~items
      if i > 1 then out = out || ","
      out = out || keys[i] || "=" || walk(v[x2c(keys[i])], seen, counter)
    end
    return out || "}"
  end
  return "P" || k || "<" || v~queuePersistentType || ">(" || walk(v~queuePersistentState, seen, counter) || ")"
::requires "ObjectQueueFabric.cls"
::requires "ObjectQueueChannels.cls"
::requires "ObjectQueueSocketTransport.cls"
