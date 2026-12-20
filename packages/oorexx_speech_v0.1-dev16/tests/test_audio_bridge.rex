call directory '../src'

work='/tmp/oorexx-speech-dev8-bridge'
address system 'rm -rf ' || work
address system 'mkdir -p ' || work
if rc \= 0 then call fail 'mkdir'

fmt=.SpeechAudioProfiles~telephonyNarrowband
sourcePath=work||'/input.pcm'
call stream sourcePath,'C','OPEN WRITE REPLACE'
call charout sourcePath,copies('1234567890abcdef',40)
call stream sourcePath,'C','CLOSE'

source=.SpeechPCMFileSource~new(sourcePath,fmt,work,'src')
c1=source~nextChunk(320)
if \c1~isData then call fail 'source first data'
if c1~byteCount \= 320 then call fail 'source first size'
if c1~audioFormat~sampleRate \= 8000 then call fail 'source format'
c2=source~nextChunk(320)
if \c2~isData then call fail 'source second data'
c3=source~nextChunk(320)
if \c3~isEnd then call fail 'source end'
if \source~releaseChunk(c1) then call fail 'source release'
if stream(c1~ref,'C','QUERY EXISTS') \= '' then call fail 'released chunk exists'
source~close

outPath=work||'/output.pcm'
sink=.SpeechPCMFileSink~new(outPath,fmt)
/* re-open a fresh source because c1 was deliberately released */
source2=.SpeechPCMFileSource~new(sourcePath,fmt,work,'src2')
do forever
  c=source2~nextChunk(173)
  if c~isEnd then leave
  sink~putChunk(c)
  source2~releaseChunk(c)
end
source2~close
sink~close
if sink~bytesWritten \= 640 then call fail 'sink byte count='||sink~bytesWritten
if chars(outPath) \= 640 then call fail 'output size='||chars(outPath)

fakeExec=.FakeExecution~new(sourcePath,'storage-id-77')
authObj=.FakeAudioElement~new('EL-77')
input=.SpeechAuthoritativeAudioInput~new(fakeExec,fmt,'audio/L16',authObj)
artifact=input~artifact
if artifact~ref \= sourcePath then call fail 'authoritative path'
if artifact~metadata['storage_identity'] \= 'storage-id-77' then call fail 'storage identity'
if artifact~metadata['authority_object'] \== authObj then call fail 'authority object identity'
if \input~release then call fail 'execution release'

outBinding=.FakeOutputBinding~new(work||'/authoritative-out.pcm')
authOut=.SpeechAuthoritativeAudioOutput~new(outBinding,fmt)
if \outBinding~writing then call fail 'mark writing'
authOut~close

tracker=.SpeechTestConcurrencyTracker~new
provider=.SpeechTestStreamingSTTProvider~new('bridge-stt',tracker,0)
channel=.SpeechSTTChannel~new('bridge-channel',provider)
stream=channel~beginRecognition(fmt,'en-GB')
source3=.SpeechPCMFileSource~new(sourcePath,fmt,work,'pump')
count=.SpeechAudioPump~sourceToRecognition(source3,stream,160)
if count \= 4 then call fail 'pump count='||count
partial=stream~nextEvent(100)
final=stream~nextEvent(100)
endEvent=stream~nextEvent(100)
if \partial~isPartial then call fail 'pump partial'
if \final~isFinal then call fail 'pump final'
if \endEvent~isEnd then call fail 'pump end'
if final~text \= 'final-4' then call fail 'pump transcript='||final~text

say 'PASS speech audio bridge bytes='||sink~bytesWritten||' chunks='||count||' identity='||artifact~metadata['storage_identity']
exit 0

fail:
  parse arg why
  say 'FAIL speech audio bridge' why
  exit 1

::class FakeExecution public
::attribute path
::attribute identity
::attribute released
::method init
  expose path identity released
  use strict arg path,identity
  released=.false
::method localPath
  expose path
  return path
::method identityKey
  expose identity
  return identity
::method release
  expose released
  released=.true
  return .true

::class FakeAudioElement public
::attribute id get
::method init
  expose id
  use strict arg id

::class FakeOutputBinding public
::attribute path
::attribute writing
::method init
  expose path writing
  use strict arg path
  writing=.false
::method localPath
  expose path
  return path
::method markWriting
  expose writing
  writing=.true
  return .true

::requires 'SpeechAudioBridge.cls'
::requires 'SpeechChannels.cls'
::requires 'SpeechProviders.cls'
