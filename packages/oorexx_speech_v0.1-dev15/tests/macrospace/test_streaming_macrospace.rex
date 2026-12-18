parse arg pythonPath
if pythonPath = '' then pythonPath = directory()

cls = .AlchemyPythonClass~loadCls('test_streaming_provider', 'StreamingProvider', pythonPath)
py = cls~new
provider = .SpeechMacrospaceTTSProvider~new(py, 'macrospace-stream-test')
channel = .SpeechTTSChannel~new('macro-stream', provider, .nil)
opts = .Directory~new
opts['audioProfile'] = 'telephony-8k'
stream = channel~beginSynthesis(.SpeechTTSRequest~new('hello', '', 'en-GB', opts))

c1 = stream~nextChunk(1000)
if c1 == .nil then call fail 'missing first chunk'
if \c1~isData then call fail 'first chunk not DATA'
if c1~sequence \= 1 then call fail 'first sequence'
if c1~byteCount <= 0 then call fail 'first byteCount'
if c1~audioFormat~sampleRate \= 8000 then call fail 'telephony stream format'
if stream~releaseChunk(c1) \= .true then call fail 'first release'

c2 = stream~nextChunk(1000)
if c2~sequence \= 2 then call fail 'second sequence'
if stream~releaseChunk(c2) \= .true then call fail 'second release'

e = stream~nextChunk(1000)
if \e~isEnd then call fail 'missing END'
if channel~state \= 'IDLE' then call fail 'channel did not return IDLE'

stream2 = channel~beginSynthesis(.SpeechTTSRequest~new('cancel'))
if stream2~cancel \= .true then call fail 'cancel failed'
if channel~state \= 'IDLE' then call fail 'cancel channel not IDLE'

say 'PASS Macrospace streaming TTS crossing'
exit 0

fail:
  parse arg why
  say 'FAIL Macrospace streaming TTS crossing' why
  exit 1

::requires 'SpeechChannels.cls'
::requires 'SpeechMacrospace.cls'
::requires 'animals.cls'
