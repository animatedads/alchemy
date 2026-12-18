call directory '../src'
fmt=.SpeechAudioProfiles~telephonyNarrowband
controller=.SpeechLocalAudioController~new
playStream=.DuplexTestTTSStream~new(fmt,0.20)
sink=.DuplexTestSink~new(fmt)
source=.DuplexTestSource~new(fmt,0.20)
rec=.DuplexTestRecognition~new
call time 'R'
mp=controller~playSynthesisAsync(playStream,sink,1000)
mc=controller~feedRecognitionAsync(source,rec,320)
played=mp~result
captured=mc~result
elapsed=time('E')
if played \= 1 then call fail 'played=' || played
if captured \= 1 then call fail 'captured=' || captured
if sink~count \= 1 then call fail 'sink count'
if rec~count \= 1 then call fail 'recognition count'
if elapsed >= 0.36 then call fail 'duplex serialized elapsed=' || elapsed
say 'PASS local audio duplex elapsed=' || elapsed || ' playback=1 capture=1'
exit 0
fail:
  parse arg why
  say 'FAIL local audio duplex' why
  exit 1
::class DuplexTestTTSStream public
::method init
  expose fmt delay seq
  use strict arg fmt,delay
  seq=0
::method nextChunk unguarded
  expose fmt delay seq
  use arg timeoutMs
  seq+=1
  if seq > 1 then return .SpeechAudioChunk~new('END',1,'',0,fmt,'duplex-test')
  call SysSleep delay
  return .SpeechAudioChunk~new('DATA',1,'memory:duplex-play',320,fmt,'duplex-test')
::method releaseChunk
  use arg chunk
  return .true
::class DuplexTestSink public
::method init
  expose fmt count
  use strict arg fmt
  count=0
::method putChunk
  expose count
  use arg chunk
  count+=1
  return .true
::method close
  return .true
::method count
  expose count
  return count
::class DuplexTestSource public
::method init
  expose fmt delay seq
  use strict arg fmt,delay
  seq=0
::method nextChunk unguarded
  expose fmt delay seq
  use arg maximumBytes
  seq+=1
  if seq > 1 then return .SpeechAudioChunk~new('END',1,'',0,fmt,'duplex-test')
  call SysSleep delay
  return .SpeechAudioChunk~new('DATA',1,'memory:duplex-capture',320,fmt,'duplex-test')
::method releaseChunk
  use arg chunk
  return .true
::method close
  return .true
::class DuplexTestRecognition public
::method init
  expose count
  count=0
::method pushChunk
  expose count
  use arg chunk
  count+=1
  return .true
::method endInput
  return .true
::method count
  expose count
  return count
::requires 'SpeechLocalAudio.cls'
