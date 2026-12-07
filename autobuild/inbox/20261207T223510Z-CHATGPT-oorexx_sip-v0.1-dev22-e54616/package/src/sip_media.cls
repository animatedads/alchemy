/* Optional in-memory, full-duplex narrowband PCM path.
 * RTP objects retain all wire/codec/socket ownership. The media activity
 * owns only its queues, pacing, and the exclusive use of its RX/TX bindings.
 * No application, speech, or file IO callbacks run in this activity.
 */
::class SipMediaStream public
::constant API "sip.pcm.stream/0.1"
::constant FRAME_SAMPLES 160
::constant FRAME_BYTES 320
::constant FRAME_MILLIS 20

::method init
  expose callId receiver sender peerAddress peerPort payloadType receiveFrames transmitFrames rxQueue txBytes txEnded state rxState txState worker nextSend rxFrames rxBytes rxOverflow rxPeerReject rxInvalid rxSsrcReject rxSsrc txFrames txSentBytes txRejected txEmpty txFailed rxFailed
  use strict arg callId,receiver,sender,peerAddress,peerPort,payloadType,receiveFrames=64,transmitFrames=64
  if \datatype(receiveFrames,"W") | \datatype(transmitFrames,"W") then raise syntax 88.900 array("Whole frame capacities required")
  if receiveFrames<1 | receiveFrames>256 | transmitFrames<1 | transmitFrames>256 then raise syntax 88.900 array("PCM queue capacity must be 1..256 frames")
  if peerAddress=="" | \datatype(peerPort,"W") then raise syntax 88.900 array("Negotiated RTP peer required")
  if peerPort<1 | peerPort>65535 then raise syntax 88.900 array("Invalid negotiated RTP port")
  if payloadType<>0 & payloadType<>8 then raise syntax 88.900 array("Only PCMU/PCMA narrowband PCM supported")
  if receiver~payloadType<>payloadType | sender~payloadType<>payloadType then raise syntax 88.900 array("RTP payload mismatch")
  if receiver~endpoint \== sender~endpoint then raise syntax 88.900 array("Shared RTP endpoint required")
  if sender~remoteAddress \== peerAddress | sender~remotePort<>peerPort then raise syntax 88.900 array("RTP peer mismatch")
  rxQueue=.queue~new; txBytes=""; txEnded=.false
  state="OPEN"; rxState="IDLE"; txState="IDLE"; worker=.nil; nextSend=0
  rxFrames=0; rxBytes=0; rxOverflow=0; rxPeerReject=0; rxInvalid=0; rxSsrcReject=0; rxSsrc=.nil
  txFrames=0; txSentBytes=0; txRejected=0; txEmpty=0; txFailed=0; rxFailed=0

::attribute callId get
::attribute payloadType get
::attribute state get
::attribute rxState get
::attribute txState get
::method sampleRate
  return 8000
::method channels
  return 1
::method sampleFormat
  return "S16LE"
::method frameSamples
  return 160

::method startReceive
  expose state rxState receiver rxSsrc
  if state \== "OPEN" | rxState=="FAILED" then return .false
  if rxState=="RUNNING" then return .true
  if receiver~state=="CLOSED" | receiver~state=="RUNNING" then return .false
  receiver~start
  rxSsrc=.nil
  rxState="RUNNING"
  self~ensureWorker
  return .true
::method startTransmit
  expose state txState sender nextSend
  if state \== "OPEN" | txState=="FAILED" then return .false
  if txState=="RUNNING" then return .true
  if sender~state=="CLOSED" | sender~state=="RUNNING" then return .false
  sender~start
  nextSend=sip_monotonic_millis()
  txState="RUNNING"
  self~ensureWorker
  return .true
::method stopReceive
  expose rxState receiver
  if rxState \== "RUNNING" then return .false
  rxState="STOPPED"
  receiver~stop
  return .true
::method stopTransmit
  expose txState sender
  if txState \== "RUNNING" then return .false
  txState="STOPPED"
  sender~stop
  return .true

::method ensureWorker private
  expose worker
  if worker == .nil then do
    worker=.Message~new(self,"RUNMEDIA")
    worker~start
  end

/* Nonblocking application boundary. Retain original decoded frame metadata.
   Overflow discards oldest receive frame (bounded live latency, no hidden
   blocking). Each frame is capped at 1600 samples by the shared decoder. */
::method readFrame
  expose rxQueue state
  if state \== "OPEN" | rxQueue~items==0 then return .nil
  return rxQueue~pull
::method readPcm
  frame=self~readFrame
  if frame==.nil then return .nil
  return frame~data

/* Arbitrary even-length PCM chunks, no data files. Atomic backpressure:
   false means no bytes accepted, never a silent truncated chunk. */
::method writePcm
  expose txBytes txEnded transmitFrames state txRejected
  use strict arg bytes
  if state \== "OPEN" | txEnded then return .false
  if bytes~class \== .String then return .false
  if bytes~length//2<>0 then return .false
  if txBytes~length+bytes~length>transmitFrames*320 then do
    txRejected+=1
    return .false
  end
  txBytes||=bytes
  return .true
::method writeFrame
  expose payloadType
  use strict arg frame
  if \frame~isA(.RtpAudioFrame) then return .false
  if frame~sampleRate<>8000 | frame~channels<>1 | frame~sampleFormat\=="S16LE" | frame~payloadType<>payloadType then return .false
  if frame~sampleCount*2<>frame~data~length then return .false
  return self~writePcm(frame~data)

/* Explicit end-of-output. Optional padding of only the last partial frame
   (zero PCM silence), never inventing continuous silence during underruns. */
::method finishOutput
  expose txBytes txEnded transmitFrames state
  use strict arg pad=.true
  if state \== "OPEN" then return .false
  if txEnded then return .true
  remaining=txBytes~length//320
  if remaining<>0 then do
    if pad \== .true then return .false
    txBytes||="00"x~copies(320-remaining)
  end
  txEnded=.true
  return .true
::method outputDrained
  expose txEnded txBytes
  return txEnded & txBytes==""

::method stats
  expose state rxState txState rxQueue txBytes txEnded rxFrames rxBytes rxOverflow rxPeerReject rxInvalid rxSsrcReject txFrames txSentBytes txRejected txEmpty txFailed rxFailed
  d=.directory~new
  d["STATE"]=state; d["RX_STATE"]=rxState; d["TX_STATE"]=txState
  d["RX_FRAMES"]=rxFrames; d["RX_BYTES"]=rxBytes
  d["RX_QUEUED"]=rxQueue~items; d["RX_OVERFLOW"]=rxOverflow
  d["RX_PEER_REJECTED"]=rxPeerReject; d["RX_INVALID"]=rxInvalid
  d["RX_SSRC_REJECTED"]=rxSsrcReject; d["RX_FAILURES"]=rxFailed
  d["TX_FRAMES"]=txFrames; d["TX_BYTES"]=txSentBytes
  d["TX_QUEUED_BYTES"]=txBytes~length; d["TX_REJECTED"]=txRejected
  d["TX_UNDERFLOWS"]=txEmpty; d["TX_FAILURES"]=txFailed
  d["TX_FINISHED"]=txEnded
  return d

/* Single owner of RTP IO. Nonblocking receive and bounded drain per tick.
   Guard released between ticks. No user code supplied to this activity. */
::method runMedia unguarded
  signal on any name fault
  do while self~state=="OPEN"
    active=self~tick
    if active then call SysSleep 0.002
    else call SysSleep 0.020
  end
  return .true
fault:
  self~workerFault
  return .false
::method workerFault private
  expose rxState txState rxFailed txFailed
  if rxState=="RUNNING" then do
    rxState="FAILED"; rxFailed+=1
  end
  if txState=="RUNNING" then do
    txState="FAILED"; txFailed+=1
  end
  return .false
::method tick private
  expose state rxState txState
  if state\=="OPEN" then return .false
  if rxState=="RUNNING" then self~receiveTick
  if txState=="RUNNING" then self~transmitTick
  return rxState=="RUNNING" | txState=="RUNNING"
::method receiveTick private
  expose receiver peerAddress peerPort payloadType receiveFrames rxQueue rxState rxFrames rxBytes rxOverflow rxPeerReject rxInvalid rxSsrcReject rxSsrc rxFailed
  signal on any name receiveFault
  do i=1 to 8
    frame=receiver~receiveFrame(0,1600)
    if frame==.nil then leave
    if frame~sourceAddress\==peerAddress | frame~sourcePort<>peerPort then do
      rxPeerReject+=1
      iterate
    end
    if frame~payloadType<>payloadType | frame~sampleRate<>8000 | frame~channels<>1 | frame~sampleFormat\=="S16LE" | frame~sampleCount<1 | frame~sampleCount>1600 | frame~sampleCount*2<>frame~data~length then do
      rxInvalid+=1
      iterate
    end
    if rxSsrc==.nil then rxSsrc=frame~ssrc
    if frame~ssrc<>rxSsrc then do
      rxSsrcReject+=1
      iterate
    end
    if rxQueue~items>=receiveFrames then do
      discarded=rxQueue~pull
      rxOverflow+=1
    end
    rxQueue~queue(frame)
    rxFrames+=1
    rxBytes+=frame~data~length
  end
  return
receiveFault:
  rxState="FAILED"; rxFailed+=1
  return

/* One 20 ms frame per deadline; a late worker never sends a catch-up burst.
   Steady-clock times are 64-bit milliseconds. All PCM encoding stays RTP. */
::method transmitTick private
  expose sender payloadType txBytes txEnded txState nextSend txFrames txSentBytes txEmpty txFailed
  numeric digits 20
  signal on any name sendFault
  now=sip_monotonic_millis()
  if now<nextSend then return
  if txBytes~length<320 then do
    if \txEnded then txEmpty+=1
    nextSend=now+20
    return
  end
  pcm=txBytes~left(320)
  result=sender~sendFrame(.RtpAudioFrame~new(pcm,8000,1,"S16LE",payloadType,160))
  if result==.nil then signal sendFault
  if result~sampleCount<>160 then signal sendFault
  txBytes=txBytes~substr(321)
  txFrames+=1
  txSentBytes+=320
  nextSend=sip_monotonic_millis()+20
  return
sendFault:
  txState="FAILED"; txFailed+=1
  return

/* Never wait while owning the stream monitor. Join before caller closes
   shared RTP objects. Closing aborts pending PCM rather than transmitting
   after dialog termination. */
::method close unguarded
  message=self~requestClose
  if message\==.nil then message~wait
  return self~finishClose
::method requestClose private
  expose state worker
  if state=="CLOSED" then return .nil
  state="CLOSING"
  return worker
::method finishClose private
  expose state rxState txState receiver sender rxQueue txBytes txEnded worker
  if state=="CLOSED" then return .true
  if receiver~state=="RUNNING" then self~safeStop(receiver)
  if sender~state=="RUNNING" then self~safeStop(sender)
  rxQueue=.queue~new; txBytes=""; txEnded=.true
  rxState="CLOSED"; txState="CLOSED"; worker=.nil; state="CLOSED"
  return .true
::method safeStop private
  use strict arg endpointObject
  signal on any name stopped
  endpointObject~stop
stopped:
  return

::requires "rtp.cls"
::requires "oorexx_sip" LIBRARY
::requires "rexxutil" LIBRARY
