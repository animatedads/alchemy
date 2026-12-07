# SIP per-call duplex PCM stream (dev22)

## Ownership and startup

The estate launcher is unchanged: use `examples/estate_registrar.rex` with the
trusted zonal bootstrap from ZONAL_ADMISSION_DEV21.md. To attach an application,
use the same boot sequence and its own event loop; do not expose bootstrap paths
or credentials to SIP packets. An initial INVITE must complete Digest and shared
zonal METHOD admission before a call is allocated. Incoming calls receive their
media-ready state only on a native-validated matching ACK. An outbound
SipClient dial returns after its ACK. A confirmed call can open exactly one
stream. SIP retains call authority and the lifetime of the RTP endpoint.

```
  SIP signalling loop --> SipCall / SipCallControl
                                 |
                           SipMediaStream
                         /               \
                bounded RX queue      bounded TX PCM
                         |               |
                  RtpReceiver         RtpSender
                         \               /
                           RtpEndpoint
                                 |
                     shared SocketProvider UDP
```

PCM is decoded/encoded by the native shared RTP codec (dev8), not by SIP
or the speech provider. An ooRexx activity drives the two directions; it
does not call applications, perform file I/O, or take over the signalling loop.
Legacy independent audioIn/audioOut and direct RTP APIs are retained.
Once the new stream is selected, application code must **not** operate its
underlying legacy objects concurrently.

## API: sip.pcm.stream/0.1

`call~openAudioStream(receiveFrames=64, transmitFrames=64)` — capacity range
1..256 frames each. Repeated open returns the existing stream; a released or
unconfirmed call is rejected. Only negotiated static G.711 PT 0/8 supported.
PCM format 8,000 samples/s, mono signed 16-bit little endian, no WAV headers.

| Operation | Contract |
|---|---|
| `startReceive / startTransmit` | independently start each direction; .true if active |
| `stopReceive / stopTransmit` | independently stop; queued data retained |
| `readFrame` | nonblocking RtpAudioFrame (source, SSRC, seq, timestamp) or .nil |
| `readPcm` | nonblocking raw bytes or .nil; consumes one receive frame |
| `writePcm(bytes)` | even-length PCM; atomic .true accepted or .false not accepted; retry with backpressure |
| `writeFrame(frame)` | validates PCM format, count and negotiated payload; same atomic queue semantics |
| `finishOutput(pad=.true)` | close input to TX; pad only explicit final short frame with PCM zero; if pad=.false and remainder exists return .false |
| `outputDrained` | end-of-output accepted and queue empty; not a remote delivery acknowledgment |
| `stats` | snapshot counts, direction states, queue depth, rejected/overflow frames, failures and TX underflow |
| `close` | join activity, discard queued audio, close both stream directions; actual RTP endpoint stays call-owned |

Outbound always sends 160 samples (320 PCM bytes) per packet, at least 20 ms
apart using a native steady clock. It does not emit silence continuously when
there is no input, nor catch up with bursts after a late tick. Inbound frames
retain decoded packet metadata and contain up to 1600 samples. At the default
capacity, TX buffers 1.28 seconds and typical 20 ms RX packets buffer 1.28
seconds; RX drops the oldest frame on overflow. The receive activity accepts
only the negotiated address/port; it pins the first accepted SSRC for each
receive start. This is not cryptographic authentication of RTP.

## Example application seam (echo)

After the trusted boot and construction of server (see estate_registrar.rex):

```rexx
do forever
  event=server~poll(0.02)
  do callId over server~activeCalls
    callObj=server~call(callId)
    if \callObj~confirmed then iterate
    media=callObj~audioStream
    if media==.nil then do
      media=callObj~openAudioStream(16,16)
      started=media~startReceive
      started=media~startTransmit
    end
    frame=media~readFrame
    if frame\==.nil then do
      accepted=media~writeFrame(frame)
      /* Echo example drops on pressure. Real producers retain/retry their bytes. */
    end
  end
end
```

This illustration uses the signalling loop only for queue operations, not
blocking application or provider work. The actual tests exercise this with UDP
peers. Actual voice processing should run on its own application activities,
pulling inbound PCM and pushing outbound PCM with backpressure. On BYE, failed
ACK or server shutdown, the call owner joins its media activity before closing
RTP. Application activities should observe CLOSED and cancel their own work.

## Speech dev13 and audio workers

The existing optional `sip_speech.cls` seam is still compatible with the exact
accepted Speech dev13. Each direction remains separately owned by Speech.

```
 SIP / RTP receive -> stream.readFrame -> Speech recognition adapter -> STT
 TTS -> Speech synthesis adapter -> stream.writeFrame / writePcm -> SIP / RTP TX
```

Recognition worker: pull bounded PCM, optionally coalesce multiple frames before
calling the existing `SipSpeechRecognitionConsumer~audioFrame` (not on the media
activity). End recognition input explicitly when done. Speech currently uses
short-lived artifact refs, not a binary in-memory provider contract; choose an
operator-controlled private temporary directory. A synthesis worker calls
`SipSpeechSynthesisProducer~nextAudioFrame(timeoutMs)`, retains that frame until
`writeFrame` returns true, and calls `finishOutput` after producer END. Use
short timeouts, observe the call stream state and cancel the provider on
teardown. Never retry by re-reading the provider and losing an unaccepted frame.
Speech owns recognition events and result processing. Actual speech service
credentials and live STT/TTS provider qualification are not bundled.

## Qualification and limitations

- Independent Python UDP peer: real Digest, ACK, actual nonzero PCMU/PCMA,
  transmit timing, received echo, packet padding, queue limits, invalid source
  and SSRC rejection, signalling during media and BYE cleanup; both codecs
  exercised against native, foreign and crypto authentication.
- Independent JAIN-SIP RI via BSF4ooRexx: 12 cases (local/zonal; native/foreign/
  crypto; normal/intentional signalling loss), with actual PCMU RTP echo.
- Accepted Speech dev13 offline regression plus legacy SIP speech adapter tests.
- No SRTP, RTCP, jitter buffering/reordering, packet-loss concealment, clock-drift
  recovery, VAD, resampling, symmetric RTP/NAT traversal, conferencing,
  live audio device or live STT/TTS test. No WAN or simultaneous-call load
  qualification. Strict peer filtering is intended for explicitly negotiated
  IPv4 UDP endpoints; production transport/media security remains separate work.
