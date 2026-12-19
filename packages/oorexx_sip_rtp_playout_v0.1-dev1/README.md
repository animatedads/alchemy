# SIP RTP playout adapter v0.1-dev1

Architecture Tom Dyer. Implementation ChatGPT.

Optional application-side adapter for a confirmed SIP call's decoded RTP
frames. Construct with the negotiated peer address/port, explicitly admitted
SSRC and G.711 payload type. Pass each SipMediaStream~readFrame result to
offerFrame(frame, monotonicMicroseconds). Call read(now) to obtain the
RtpPlayout result or .nil when no frame is due. Call close on teardown.
The owner must cancel scheduling on BYE and create a new adapter only after
an authorized source change. The stream and RTP endpoint remain call-owned.

Only 160-sample 8 kHz mono S16LE frames are accepted. Peer and SSRC checks
are filtering, not cryptographic authentication. There is no resampling,
SRTP, RTCP, adaptive delay or variable packetization. No socket, worker or
clock is created. The caller must provide a nondecreasing clock.

The isolated gate uses the accepted RTP playout class and a frame fixture
matching the documented RtpAudioFrame interface. It covers source and codec
rejection, large SSRC precision, wrap, duplicate, silence and closure.
It does not exercise live SIP signalling, RTP UDP, or MI failover. SIP dev22
and the default SipMediaStream remain unchanged.
