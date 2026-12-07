/* Real zonal authorization, SIP dialog, shared RTP and independent PCM worker.
   All identities and media are synthetic loopback fixtures. */
installed=.SipEstateCryptoInstaller~install
f=sip_zonal_fixture("fixture-only",.true)
credentials=.SipZonalCredentialProvider~boot(f["DIRECTORY"],f["BROKER"],f["CONFIG"],f["DOMAIN"],f["SURFACE_FACTORY"],f["RESOLVER_FACTORY"],f["AUTH_RING"],f["ACCESS_AUTHORITY"],f["PERMISSION_AUTHORITY"],f["GATEWAY_PACKAGES"])
server=.SipServer~new("127.0.0.1",0,"pcm-stream-test","SHA-256",.nil,.nil,credentials)
say "READY" server~port
callObj=.nil; media=.nil
numeric digits 20
deadline=sip_monotonic_millis()+12000
numeric digits 20
do while sip_monotonic_millis()<deadline
  e=server~poll(0.02)
  select
    when e[1]=="invite" then do
      callObj=server~call(e[2])
      call check \callObj~confirmed,"new dialog not ACK-confirmed"
      call check preAckDenied(callObj),"PCM stream denied before ACK"
    end
    when e[1]=="unmatched-ack" then do
      call check \callObj~confirmed,"wrong ACK cannot enable PCM stream"
      say "WRONG_ACK_SEEN"
    end
    when e[1]=="ack" then do
      if callObj\==.nil then if callObj~confirmed & media==.nil then do
        media=callObj~openAudioStream(3,5)
        call check media==callObj~openAudioStream(3,5),"one stream per call"
        call check media~sampleRate==8000 & media~channels==1 & media~sampleFormat=="S16LE","telephony PCM contract"
        call check media~startReceive,"receive started independently"
        call check media~txState=="IDLE","receive does not start transmit"
        call check \media~writePcm("x"),"odd PCM rejected"
        zero="0000"x~copies(160)
        call check media~writePcm(zero~left(100)),"partial chunk accepted"
        call check media~writePcm(zero~substr(101)),"chunk boundary reassembled"
        do sample over .array~of("e803"x,"18fc"x,"d007"x,"30f8"x)
          call check media~writePcm(sample~copies(160)),"queued waveform"
        end
        call check \media~writePcm(zero) & media~stats["TX_QUEUED_BYTES"]==1600,"atomic backpressure at bounded queue"
        call check media~startTransmit,"transmit independently started"
        say "STREAM_READY" media~payloadType
        leave
      end
    end
    otherwise nop
  end
end
call check media\==.nil,"confirmed call opened media"
deadline=sip_monotonic_millis()+8000
do while sip_monotonic_millis()<deadline
  e=server~poll(0.01)
  s=media~stats
  if s["RX_FRAMES"]>=6 & s["RX_PEER_REJECTED"]>=1 & s["RX_SSRC_REJECTED"]>=1 & s["TX_FRAMES"]>=5 then leave
end
s=media~stats
call check s["RX_FRAMES"]==6 & s["RX_QUEUED"]==3 & s["RX_OVERFLOW"]==3,"drop oldest bounded receive queue"
call check s["RX_PEER_REJECTED"]==1 & s["RX_SSRC_REJECTED"]==1,"strict negotiated peer and SSRC"
call check s["TX_FRAMES"]==5 & s["TX_REJECTED"]==1,"paced initial waveform drained"
call check media~stopReceive & media~txState=="RUNNING","stopping receive does not stop transmit"
do sequence=4 to 6
  frame=media~readFrame
  call check frame\==.nil,"decoded PCM frame"
  call check frame~sequence==sequence & frame~sampleCount==160 & frame~bytes==320,"metadata and exact sample count including RTP padding"
  call check media~writeFrame(frame),"echo accepted into PCM stream"
end
call check media~readFrame==.nil,"receive queue drained"
call check media~writePcm("e803"x~copies(80)),"short terminal PCM chunk"
call check \media~finishOutput(.false),"no implicit partial frame"
call check media~finishOutput & \media~writePcm(zero),"explicit padding and end of output"
deadline=sip_monotonic_millis()+8000
do while sip_monotonic_millis()<deadline
  e=server~poll(0.01)
  if media~outputDrained then leave
end
s=media~stats
call check media~outputDrained & s["TX_FRAMES"]==9 & s["TX_BYTES"]==2880,"nine paced audio packets including echo and tail"
call check s["RX_FAILURES"]==0 & s["TX_FAILURES"]==0,"no media activity faults"
say "MEDIA_DONE"
deadline=sip_monotonic_millis()+8000
do while sip_monotonic_millis()<deadline
  e=server~poll(0.02)
  if e[1]=="bye" then leave
end
call check e[1]=="bye" & server~activeCalls~items==0,"BYE handled during media lifecycle"
call check media~state=="CLOSED" & callObj~rtpEndpoint~state=="CLOSED" & callObj~released,"BYE joins worker and closes shared RTP endpoint"
call check media~readFrame==.nil & \media~writePcm(zero) & \media~startTransmit,"closed stream rejects activity"
call check preAckDenied(callObj),"released call cannot reopen media"
call check credentials~auditEvents~items==1 & f["BROKER"]~activeLeaseCount==0,"one canonical authorized INVITE and retired lease"
server~close
say "PASS SIP DUPLEX PCM STREAM"
exit 0

check: procedure
  use strict arg passed,label
  if \passed then raise syntax 88.900 array("FAIL" label)
  say "PASS" label
  return
preAckDenied: procedure
  use strict arg callObject
  signal on syntax name mediaDenied
  ignored=callObject~openAudioStream
  return .false
mediaDenied:
  return .true
::requires "sip_zonal_admission.cls"
::requires "sip_estate_crypto.cls"
::requires "zonal_fixture.cls"
