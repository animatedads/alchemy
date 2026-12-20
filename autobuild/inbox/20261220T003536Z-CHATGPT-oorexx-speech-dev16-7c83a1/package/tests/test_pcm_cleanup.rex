/* Local filesystem regression. No shell is invoked by the adapter. */
work=SysTempFileName('speech-??????')
if work == '' then exit 2
if SysMkDir(work) \= 0 then exit 2
sourcePath=work || '/input.pcm'
call stream sourcePath,'C','OPEN WRITE REPLACE'
call charout sourcePath,copies('ab',160)
call stream sourcePath,'C','CLOSE'
source=.SpeechPCMFileSource~new(sourcePath,.SpeechAudioProfiles~telephonyNarrowband,work,"quote ' ; literal")
chunk=source~nextChunk(320)
if \chunk~isData then exit 1
ref=chunk~ref
if stream(ref,'C','QUERY EXISTS') == '' then exit 1
if \source~releaseChunk(chunk) then exit 1
if stream(ref,'C','QUERY EXISTS') \== '' then exit 1
if \source~releaseChunk(chunk) then exit 1
source~close
call SysFileDelete sourcePath
call SysRmDir work
say 'PASS PCM cleanup literal path and repeated release'
exit 0
::requires 'SpeechAudioBridge.cls'
::requires 'rexxutil' library
