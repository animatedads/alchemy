/* Opt-in application-side adapter for a confirmed SIP media stream.
   The caller owns the call, negotiated peer, SSRC and monotonic clock. */
::class SipRtpPlayout public
::method init
  expose peerAddress peerPort sourceId payload playout closed
  use strict arg peerAddress, peerPort, sourceId, payload, delay=3, window=32
  numeric digits 30
  if peerAddress=="" | \datatype(peerPort,"W") then raise syntax 88.900 array("Invalid peer")
  if peerPort<1 | peerPort>65535 then raise syntax 88.900 array("Invalid peer port")
  if \datatype(sourceId,"W") then raise syntax 88.900 array("Explicit SSRC required")
  if sourceId<0 | sourceId>4294967295 then raise syntax 88.900 array("Invalid SSRC")
  if payload\==0 & payload\==8 then raise syntax 88.900 array("G.711 payload required")
  playout=.RtpPlayout~new(delay,window)
  closed=.false
::method offerFrame
  expose peerAddress peerPort sourceId payload playout closed
  use strict arg frame, now
  numeric digits 30
  if closed then return "CLOSED"
  if frame==.nil then return "INVALID"
  if frame~sampleRate<>8000 | frame~channels<>1 | frame~sampleFormat\=="S16LE" then return "FORMAT"
  if frame~sampleCount<>160 | frame~data~length<>320 then return "FORMAT"
  if frame~payloadType<>payload then return "PAYLOAD"
  if frame~sourceAddress\==peerAddress | frame~sourcePort<>peerPort | frame~ssrc<>sourceId then return "SOURCE"
  return playout~offer(frame~sequence,frame~timestamp,frame~data,now)
::method read
  expose playout closed
  use strict arg now
  if closed then return .nil
  return playout~read(now)
::method stats
  expose playout
  return playout~stats
::method close
  expose playout closed
  if closed then return .false
  closed=.true
  return playout~close
::requires "RtpPlayout.cls"
