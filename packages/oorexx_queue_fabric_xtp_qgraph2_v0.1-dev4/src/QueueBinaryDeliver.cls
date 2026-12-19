/* Architecture Tom Dyer; implementation ChatGPT. Binary inner DELIVER command.
 * The entire command is authenticated by the existing QueueXTPWire.
 * No changes to encryption, journal codec or the RESULT record. */
::class QueueBinaryDeliver public
::constant LIMIT 1048576
::method pack class
  numeric digits 20
  use strict arg graph
  if \graph~isA(.String) then return .nil
  if graph~length<12 | graph~length>self~LIMIT-9 then return .nil
  if graph~left(7)\=='QGRAPH2' then return .nil
  return 'QFD2!'||d2c(graph~length,4)||graph
::method unpack class
  numeric digits 20
  use strict arg bytes
  if \bytes~isA(.String) then return .nil
  if bytes~length<21 | bytes~length>self~LIMIT then return .nil
  if bytes~left(5)\=='QFD2!' then return .nil
  n=c2d(bytes~substr(6,4))
  if n\=bytes~length-9 then return .nil
  graph=bytes~substr(10)
  if graph~left(7)\=='QGRAPH2' then return .nil
  return graph
::method encodeEnvelope class
  /* Reject unsupported graphs before opening a transport session. */
  use strict arg codec,envelope
  encoded=self~encodeGraph(codec,envelope)
  if encoded==.nil then return .nil
  return self~pack(encoded)
::method encodeGraph class
  use strict arg codec,envelope
  signal on syntax name rejected
  encoded=codec~encode(envelope)
  signal off syntax
  return encoded
rejected:
  return .nil
