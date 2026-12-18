/*
 * Live Azure streaming STT smoke test.
 * Argument 1: package python directory
 * Argument 2: raw PCM input path (8 kHz, 16-bit, mono, little-endian)
 */
parse arg modulePath inputPath
if modulePath = '' then do
  say 'FAIL module path required'
  exit 2
end
if inputPath = '' then do
  say 'FAIL raw PCM input path required'
  exit 2
end

key = value('OOREXX_SPEECH_AZURE_KEY',, 'ENVIRONMENT')
if key = '' then key = value('SPEECH_KEY',, 'ENVIRONMENT')
if key = '' then do
  say 'FAIL Azure Speech key is not configured'
  exit 3
end
region = value('OOREXX_SPEECH_AZURE_REGION',, 'ENVIRONMENT')
if region = '' then region = value('SPEECH_REGION',, 'ENVIRONMENT')
endpoint = value('OOREXX_SPEECH_AZURE_ENDPOINT',, 'ENVIRONMENT')
if endpoint = '' then endpoint = value('ENDPOINT',, 'ENVIRONMENT')
if region = '' then do
  if endpoint = '' then do
    say 'FAIL Azure Speech region or endpoint is required'
    exit 3
  end
end
language = value('OOREXX_SPEECH_STT_LANGUAGE',, 'ENVIRONMENT')
if language = '' then language = 'en-GB'

provider = .SpeechMacrospaceFactory~azureDuplex(modulePath, key, region, endpoint, '', 120)
channel = .SpeechSTTChannel~new('azure-live-stt', provider)
format = .SpeechAudioProfiles~telephonyNarrowband
sttStream = channel~beginRecognition(format, language)

signal on syntax name failed
signal on error name failed
signal on failure name failed

openState = stream(inputPath, 'C', 'OPEN READ')
if left(translate(openState), 5) \= 'READY' then do
  say 'FAIL cannot open PCM input:' inputPath openState
  exit 4
end

chunkPath = '/tmp/oorexx-azure-stt-push.pcm'
seq = 0
bytes = 0
partials = 0
finals = 0
call time 'R'

do while chars(inputPath) > 0
  payload = charin(inputPath, , 320)
  if payload = '' then leave
  seq += 1
  bytes += length(payload)
  state = stream(chunkPath, 'C', 'OPEN WRITE REPLACE')
  if left(translate(state), 5) \= 'READY' then do
    say 'FAIL cannot open push chunk:' chunkPath state
    exit 4
  end
  unwritten = charout(chunkPath, payload)
  call stream chunkPath, 'C', 'CLOSE'
  if unwritten \= 0 then do
    say 'FAIL chunk write incomplete'
    exit 4
  end
  chunk = .SpeechAudioChunk~new('DATA', seq, chunkPath, length(payload), format, 'live-input')
  if \sttStream~pushChunk(chunk) then do
    say 'FAIL Azure STT push rejected chunk' seq
    exit 4
  end

  /* Drain any immediately available recognition events without blocking. */
  do forever
    event = sttStream~nextEvent(0)
    if event == .nil then leave
    if event~isPartial then do
      partials += 1
      say 'PARTIAL' event~sequence event~text
    end
    if event~isFinal then do
      finals += 1
      say 'FINAL' event~sequence event~text
    end
    if event~isEnd then leave
  end
end
call stream inputPath, 'C', 'CLOSE'

if \sttStream~endInput then do
  say 'FAIL Azure STT could not close input'
  exit 4
end

do while sttStream~state \= 'ENDED'
  event = sttStream~nextEvent(5000)
  if event == .nil then do
    say 'WAIT no STT event within 5000ms'
    iterate
  end
  if event~isPartial then do
    partials += 1
    say 'PARTIAL' event~sequence event~text
  end
  if event~isFinal then do
    finals += 1
    say 'FINAL' event~sequence event~text
  end
end

elapsed = time('E')
finalResult = sttStream~finalResult
say 'PASS Azure STT live streaming smoke'
say 'PROVIDER' channel~providerName
say 'FORMAT 8000 1 S16LE PCM'
say 'LANGUAGE' language
say 'INPUT_BYTES' bytes
say 'PUSH_CHUNKS' seq
say 'PARTIAL_EVENTS' partials
say 'FINAL_EVENTS' finals
say 'TEXT' finalResult~text
say 'TOTAL_SECONDS' elapsed
exit 0

failed:
  say 'HANDLER' rc sigl condition('C') condition('D')
  call stream inputPath, 'C', 'CLOSE'
  say 'FAIL Azure STT live streaming smoke'
  say 'CONDITION' condition('C') condition('D')
  exit 5

::requires 'SpeechCore.cls'
::requires 'SpeechChannels.cls'
::requires 'SpeechMacrospaceFactory.cls'
