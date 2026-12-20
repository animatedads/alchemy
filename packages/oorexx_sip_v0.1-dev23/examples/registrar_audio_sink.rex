/* RxSock SIP registrar/UAS with native RTP/G.711 media receive. */
server = .SipServer~new("127.0.0.1", 5060, "oorexx-sip")
username=value("SIP_DEMO_USERNAME",,"ENVIRONMENT")
password=value("SIP_DEMO_PASSWORD",,"ENVIRONMENT")
if username="" | password="" then do
  say "Local demo requires SIP_DEMO_USERNAME and SIP_DEMO_PASSWORD; use estate_registrar.rex for directory-backed admission"
  server~close
  exit 2
end
server~credential(username,password)
password=""
say "ooRexx SIP listening UDP" server~port "via RxSock"
say "Press Ctrl-C to stop."
do forever
  event = server~poll(1)
  select
    when event[1] = "timeout" then nop
    when event[1] = "registered" then say "REGISTER" event[2] "from" event[5] || ":" || event[6]
    when event[1] = "register-challenge" then say "REGISTER challenge" event[2]
    when event[1] = "invite" then do
      say "INVITE" event[2] "RTP local" event[6] "payload" event[7]
      callObject = server~call(event[2])
      callObject~rtpReceiver~start
      callObject~audioIn~start
      pcm = server~receiveAudio(event[2], 1000, 1600)
      if pcm~length > 0 then say "RTP audio PCM bytes:" pcm~length
    end
    otherwise say "SIP event:" event[1]
  end
end
::requires "sip.cls"
