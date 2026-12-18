call directory '../src'
work='/tmp/oorexx-speech-dev8-debug'; address system 'rm -rf '||work; address system 'mkdir -p '||work
p=work||'/i.pcm'; call stream p,'C','OPEN WRITE REPLACE'; call charout p,copies('1234567890abcdef',40); call stream p,'C','CLOSE'
s=.SpeechPCMFileSource~new(p,.SpeechAudioProfiles~telephonyNarrowband,work,'x')
do i=1 to 5
 c=s~nextChunk(320); say i c~kind c~byteCount c~ref
end
::requires 'SpeechAudioBridge.cls'
