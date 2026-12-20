call directory '../src'
fmt=.SpeechAudioProfiles~telephonyNarrowband
tts=.SpeechTTSChannel~new('cancel-tts',.SpeechTestStreamingTTSProvider~new('cancel-tts-provider',.nil,0.05))
stt=.SpeechSTTChannel~new('cancel-stt',.SpeechTestStreamingSTTProvider~new('cancel-stt-provider',.nil,0.05))
source=.CancelSource~new(fmt)
sink=.CancelSink~new(.SpeechAudioProfiles~azureTTS)
s=.SpeechDuplexSession~new('cancel-session',tts,stt,source,sink)
req=.SpeechTTSRequest~new('cancel me')
s~start(req,fmt,'en-GB',.Directory~new,320,1000,1000)
call SysSleep 0.02
changed=s~cancel
if \changed then call fail 'cancel reported false'
if s~state \= 'CANCELLED' then call fail 'state=' || s~state
say 'PASS duplex cancel state=' || s~state
exit 0
fail:
  parse arg why
  say 'FAIL duplex cancel' why
  exit 1
::class CancelSource subclass SpeechPCMSource public
::method init
  expose fmt seq closed
  use strict arg fmt
  seq=0; closed=.false
::method audioFormat
  expose fmt
  return fmt
::method nextChunk unguarded
  expose fmt seq closed
  use arg maximumBytes
  if closed then return .SpeechAudioChunk~new('END',seq,'',0,fmt,'cancel-source')
  call SysSleep 0.05
  seq+=1
  if seq > 50 then return .SpeechAudioChunk~new('END',seq,'',0,fmt,'cancel-source')
  return .SpeechAudioChunk~new('DATA',seq,'memory:cancel:' || seq,320,fmt,'cancel-source')
::method releaseChunk
  use arg chunk
  return .true
::method close
  expose closed
  closed=.true
  return .true
::class CancelSink subclass SpeechPCMSink public
::method init
  expose fmt
  use strict arg fmt
::method audioFormat
  expose fmt
  return fmt
::method putChunk
  use arg chunk
  return .true
::method close
  return .true
::requires 'SpeechDuplexSession.cls'
::requires 'SpeechProviders.cls'
