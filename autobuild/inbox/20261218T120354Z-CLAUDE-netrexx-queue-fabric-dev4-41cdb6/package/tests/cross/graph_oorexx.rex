/* graph_oorexx.rex MODE FILE -- the ooRexx end of the NetRexx QGRAPH1 cross-test, with Queue Fabric dev11's own
   QueueGraphPayloadCodec and QueueRecordCodec.
     encode FILE   write the test graph's encoding to FILE, its canonical dump to FILE.dump,
                   and a QueueRecordCodec line to FILE.rec
     decode FILE   decode FILE (written by NetRexx) and print its canonical dump
   The canonical dump is the same algorithm as QfCrossTest.nrx's: tables by sorted key, shared objects by number.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026. */
parse arg mode file .
reg = .QueuePayloadTypeRegistry~new
ignore = reg~register(.QueueTransmissionEnvelope~PERSISTENT_TYPE, .QueueTransmissionEnvelopeFactory~new)
codec = .QueueGraphPayloadCodec~new(reg)
if mode == "encode" then do
  every = ""; do i = 0 to 255; every = every || d2c(i); end
  shared = .array~of("one", "two")
  d = .directory~new
  d["type"] = "VIEW"; d["every"] = every; d["empty"] = ""; d["utf8"] = "Jos" || "c3a9"x
  n = .directory~new; n["a"] = "1"; n["shared"] = shared; d["nested"] = n
  d["list"] = .array~of("x", .nil, "z", shared)
  t = .table~new; t["k1"] = "v1"; t["k2"] = .array~new; d["table"] = t
  d["self"] = d                                            /* a cycle */
  e = .QueueTransmissionEnvelope~new("T-0001", "GRID.MU-LON", "XMIT", "PKG-1", "GRID.MI1", "INBOX", d, .nil, 0, .false, "GRID")
  text = codec~encode(e)
  call charout file, text; call charout file
  call charout file".dump", dump(e) || "0a"x; call charout file".dump"
  rec = .QueueRecordCodec~encode("PUT", .array~of("Q.IN", every, "", "Jos" || "c3a9"x))
  call charout file".rec", rec; call charout file".rec"
  exit 0
end
text = charin(file, 1, chars(file)); call charout file
say dump(codec~decode(text))
exit 0

dump: procedure
  use arg v
  seen = .IdentityTable~new
  counter = .array~of(0)
  return walk(v, seen, counter)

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
      key = x2c(keys[i])
      out = out || keys[i] || "=" || walk(v[key], seen, counter)
    end
    return out || "}"
  end
  return "P" || k || "<" || v~queuePersistentType || ">(" || walk(v~queuePersistentState, seen, counter) || ")"
::requires "ObjectQueueFabric.cls"
