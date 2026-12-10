/* Native CASTV2 control-plane qualification with a simulated acquired stream. */
call main
exit 0
main:
  ep=.CastTestStream~new
  conn=.CastConnection~new(ep)
  probe=.CastLiveProbe~new(conn)
  call assert probe~sessionState='NEW','initial state'
  call assert probe~start,'CONNECT dispatch'
  call assert probe~sessionState='CONNECT_SENT','not falsely accepted'
  call assert probe~ping,'heartbeat dispatch'
  r=probe~receiverStatus
  call assert r[1],'receiver request dispatch'
  call assert ep~writes~items=3,'three protocol frames'
  m=.CastFrameCodec~decodeOne(ep~writes[1])[1]
  call assert m~namespace=.CastNamespace~CONNECTION,'connection namespace'
  call assert pos('"CONNECT"',m~payloadUtf8)>0,'CONNECT payload'
  m=.CastFrameCodec~decodeOne(ep~writes[2])[1]
  call assert m~namespace=.CastNamespace~HEARTBEAT,'heartbeat namespace'
  call assert pos('"PING"',m~payloadUtf8)>0,'PING payload'
  m=.CastFrameCodec~decodeOne(ep~writes[3])[1]
  call assert m~namespace=.CastNamespace~RECEIVER,'receiver namespace'
  call assert pos('"GET_STATUS"',m~payloadUtf8)>0,'GET_STATUS payload'
  call assert probe~observe=.nil,'no peer response is not success'
  call assert probe~close,'probe close'
  call assert probe~sessionState='CLOSED','closed state'
  call assert ep~closed,'endpoint closed'
  say 'PASS Chromecast CASTV2 live probe simulated stream'
  return
assert:
  use strict arg ok,reason
  if \ok then do
    say 'FAIL' reason
    exit 1
  end
  return
::class CastTestStream
::method init
  expose writes closed
  writes=.array~new
  closed=.false
::attribute writes get
::attribute closed get
::method write
  expose writes closed
  use strict arg bytes
  if closed then return .false
  writes~append(bytes)
  return .true
::method read
  return .nil
::method close
  expose closed
  closed=.true
  return .true
::requires '../src/CastLiveProbe.cls'
