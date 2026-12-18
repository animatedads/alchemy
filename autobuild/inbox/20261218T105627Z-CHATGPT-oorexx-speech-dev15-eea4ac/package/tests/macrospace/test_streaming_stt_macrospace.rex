parse arg pythonPath
if pythonPath = '' then pythonPath = directory()

cls = .AlchemyPythonClass~loadCls('test_streaming_provider', 'StreamingProvider', pythonPath)
py = cls~new
provider = .SpeechMacrospaceSTTProvider~new(py, 'macrospace-stt-test')
channel = .SpeechSTTChannel~new('macro-stt', provider)
fmt = .SpeechAudioProfiles~telephonyNarrowband
stream = channel~beginRecognition(fmt, 'en-GB')

/* The test provider does not read the file, but the scalar path is identical. */
chunk = .SpeechAudioChunk~new('DATA', 1, '/tmp/macrospace-test.pcm', 320, fmt, 'test')
if stream~pushChunk(chunk) \= .true then call fail 'push failed'
p = stream~nextEvent(1000)
if p == .nil then call fail 'missing partial'
if \p~isPartial then call fail 'not partial'
if p~text \= 'hello' then call fail 'partial text'
f = stream~nextEvent(1000)
if \f~isFinal then call fail 'not final'
if f~text \= 'hello macrospace' then call fail 'final text'
if stream~endInput \= .true then call fail 'end input'
e = stream~nextEvent(1000)
if \e~isEnd then call fail 'missing END'
if channel~state \= 'IDLE' then call fail 'channel not IDLE'
if stream~finalResult~text \= 'hello macrospace' then call fail 'final aggregate'

stream2 = channel~beginRecognition(fmt, 'en-GB')
if stream2~cancel \= .true then call fail 'cancel'
if channel~state \= 'IDLE' then call fail 'cancel channel'

say 'PASS Macrospace streaming STT crossing profile=telephony-8k'
exit 0
fail:
  parse arg why
  say 'FAIL Macrospace streaming STT crossing' why
  exit 1

::requires 'SpeechChannels.cls'
::requires 'SpeechMacrospace.cls'
::requires 'animals.cls'
