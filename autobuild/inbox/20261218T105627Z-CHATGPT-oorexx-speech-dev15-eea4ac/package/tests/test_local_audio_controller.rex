call directory '../src'
fmt=.SpeechAudioProfiles~telephonyNarrowband
srcPath='/tmp/speech-dev9-source.pcm'; outPath='/tmp/speech-dev9-out.pcm'
call stream srcPath,'C','OPEN WRITE REPLACE'; call charout srcPath,copies('A',1280); call stream srcPath,'C','CLOSE'
source=.SpeechPCMFileSource~new(srcPath,fmt,'/tmp','speech-dev9-test')
provider=.SpeechTestStreamingSTTProvider~new('local-controller-stt',.nil,0)
channel=.SpeechSTTChannel~new('capture-test',provider)
stt=channel~beginRecognition(fmt,'en-GB')
controller=.SpeechLocalAudioController~new
count=controller~feedRecognition(source,stt,320)
if count \= 4 then call fail 'capture chunks=' || count
p=stt~nextEvent(1000); f=stt~nextEvent(1000); e=stt~nextEvent(1000)
if \p~isPartial then call fail 'partial missing'
if \f~isFinal then call fail 'final missing'
if \e~isEnd then call fail 'end missing'
if stt~finalResult~text \= 'final-4' then call fail 'final text'
/* Playback orchestration is exercised with a tiny file-backed synthetic stream. */
sink=.SpeechPCMFileSink~new(outPath,fmt)
stream=.Dev9PlaybackStream~new(fmt)
played=controller~playSynthesis(stream,sink,1000)
if played \= 2 then call fail 'playback chunks=' || played
if stream(outPath,'C','QUERY SIZE') \= 640 then call fail 'playback bytes'
say 'PASS local audio controller captureChunks=' || count || ' playbackChunks=' || played
address system 'rm -f -- /tmp/speech-dev9-source.pcm /tmp/speech-dev9-out.pcm /tmp/speech-dev9-play-1.pcm /tmp/speech-dev9-play-2.pcm'
exit 0
fail:
  parse arg why
  say 'FAIL local audio controller' why
  exit 1
::class Dev9PlaybackStream public
::method init
  expose fmt seq
  use strict arg fmt
  seq=0
::method nextChunk
  expose fmt seq
  use arg timeoutMs
  seq+=1
  if seq > 2 then return .SpeechAudioChunk~new('END',2,'',0,fmt,'dev9-test')
  ref='/tmp/speech-dev9-play-' || seq || '.pcm'
  call stream ref,'C','OPEN WRITE REPLACE'; call charout ref,copies('B',320); call stream ref,'C','CLOSE'
  return .SpeechAudioChunk~new('DATA',seq,ref,320,fmt,'dev9-test')
::method releaseChunk
  use strict arg chunk
  address system 'rm -f -- ' || chunk~ref
  return rc=0
::requires 'SpeechLocalAudio.cls'
::requires 'SpeechChannels.cls'
::requires 'SpeechProviders.cls'
