/* Frame-aligned PCM boundary, including malformed final samples. */
work=SysTempFileName('speech-frames-??????')
if work == '' then exit 2
if SysMkDir(work) \= 0 then exit 2
input=work||'/input.pcm'
output=work||'/output.pcm'
fmt=.SpeechAudioProfiles~telephonyNarrowband
call writeFile input,copies('ab',5)
raw=.SpeechPCMFileSource~new(input,fmt,work,'frame')
source=.SpeechFramedPCMSource~new(raw)
sink=.SpeechFramedPCMSink~new(.SpeechPCMFileSink~new(output,fmt))
chunk=source~nextChunk(5)
if chunk~byteCount \= 4 then exit 1
sink~putChunk(chunk)
source~releaseChunk(chunk)
chunk=source~nextChunk(5)
if chunk~byteCount \= 4 then exit 1
sink~putChunk(chunk)
source~releaseChunk(chunk)
chunk=source~nextChunk(5)
if chunk~byteCount \= 2 then exit 1
sink~putChunk(chunk)
source~releaseChunk(chunk)
chunk=source~nextChunk(5)
if \chunk~isEnd then exit 1
sink~putChunk(chunk)
source~close
sink~close
if charin(output,1,10) \= copies('ab',5) then exit 1
call stream output,'C','CLOSE'
if \rejectSmall(source) then exit 1
call writeFile input,'abc'
raw=.SpeechPCMFileSource~new(input,fmt,work,'bad')
source=.SpeechFramedPCMSource~new(raw)
if \rejectChunk(source) then exit 1
source~close
if stream(work||'/bad-1.pcm','C','QUERY EXISTS') \== '' then exit 1
bad=.SpeechAudioChunk~new('DATA',1,input,2,fmt)
sink=.SpeechFramedPCMSink~new(.SpeechPCMFileSink~new(output,fmt))
if \rejectSink(sink,bad) then exit 1
sink~close
call SysFileDelete input
call SysFileDelete output
call SysRmDir work
say 'PASS PCM frames: alignment, tail rejection, cleanup and size validation'
exit 0

writeFile: procedure
  use strict arg path, bytes
  call stream path,'C','OPEN WRITE REPLACE'
  call charout path,bytes
  call stream path,'C','CLOSE'
  return
rejectSmall: procedure
  use strict arg source
  signal on syntax name rejected
  source~nextChunk(1)
  return .false
rejected:
  return .true
rejectChunk: procedure
  use strict arg source
  signal on syntax name rejected
  source~nextChunk(4)
  return .false
rejected:
  return .true
rejectSink: procedure
  use strict arg sink,chunk
  signal on syntax name rejected
  sink~putChunk(chunk)
  return .false
rejected:
  return .true

::requires 'SpeechPCMFrames.cls'
::requires 'rexxutil' library
