numeric digits 30
count=0
pcm='e803'x~copies(160)
p=.SipRtpPlayout~new("127.0.0.1",4000,4294967295,0,3,8)
f=.FixtureFrame~new(pcm,65535,4294967136,4294967295,"127.0.0.1",4000,0)
call check p~offerFrame(f,0)=="ACCEPTED","anchor"
call check p~offerFrame(f,0)=="DUPLICATE","duplicate"
bad=.FixtureFrame~new(pcm,0,0,1,"127.0.0.1",4000,0)
call check p~offerFrame(bad,1)=="SOURCE","ssrc denied"
bad=.FixtureFrame~new(pcm,0,0,4294967294,"127.0.0.1",4000,0)
call check p~offerFrame(bad,1)=="SOURCE","adjacent large ssrc denied"
bad=.FixtureFrame~new(pcm,0,0,4294967295,"127.0.0.2",4000,0)
call check p~offerFrame(bad,1)=="SOURCE","address denied"
bad=.FixtureFrame~new(pcm,0,0,4294967295,"127.0.0.1",4001,0)
call check p~offerFrame(bad,1)=="SOURCE","port denied"
bad=.FixtureFrame~new(pcm,0,0,4294967295,"127.0.0.1",4000,8)
call check p~offerFrame(bad,1)=="PAYLOAD","codec denied"
bad=.FixtureFrame~new("00"x,0,0,4294967295,"127.0.0.1",4000,0)
call check p~offerFrame(bad,1)=="FORMAT","short frame denied"
f=.FixtureFrame~new(pcm,0,0,4294967295,"127.0.0.1",4000,0)
call check p~offerFrame(f,1)=="ACCEPTED","wrap"
call check p~read(59999)==.nil,"not due"
a=p~read(60000)
call check a[1]=="AUDIO" & a[2]==65535 & a[4]==pcm,"first"
a=p~read(80000)
call check a[2]==0,"wrapped"
a=p~read(100000)
call check a[1]=="CONCEALED" & a[4]=="00"x~copies(320),"silence"
call check p~close,"close"
call check p~offerFrame(f,100001)=="CLOSED" & p~read(100001)==.nil,"closed"
call check \p~close,"idempotent close"
say "PASS SIP RTP adapter" count "assertions"
exit 0
check: procedure expose count
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL" label)
  count=count+1
  return
::class FixtureFrame
::method init
  expose data sequence timestamp ssrc sourceAddress sourcePort payloadType
  use strict arg data,sequence,timestamp,ssrc,sourceAddress,sourcePort,payloadType
::attribute data get
::attribute sequence get
::attribute timestamp get
::attribute ssrc get
::attribute sourceAddress get
::attribute sourcePort get
::attribute payloadType get
::method sampleRate
  return 8000
::method channels
  return 1
::method sampleFormat
  return "S16LE"
::method sampleCount
  expose data
  return data~length%2
::requires "SipRtpPlayout.cls"
