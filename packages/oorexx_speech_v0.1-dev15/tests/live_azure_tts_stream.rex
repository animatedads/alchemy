/*
 * Live Azure incremental TTS smoke test.
 *
 * Argument 1: package python directory
 * Argument 2: raw PCM output path
 *
 * Output is 24 kHz / 16-bit / mono little-endian PCM.  Each Azure synthesis
 * event is consumed through SpeechTTSStream as it arrives, copied to the
 * aggregate raw output, then explicitly released.
 */
parse arg modulePath outputPath
if modulePath = '' then do
  say 'FAIL module path required'
  exit 2
end
if outputPath = '' then outputPath = '/tmp/oorexx-azure-tts-stream.pcm'

voice = value('OOREXX_SPEECH_AZURE_VOICE',, 'ENVIRONMENT')
if voice = '' then voice = 'en-GB-SoniaNeural'
text = value('OOREXX_SPEECH_TEST_TEXT',, 'ENVIRONMENT')
if text = '' then text = 'Hello. This is streamed speech from ooRexx through Microsoft Azure.'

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

provider = .SpeechMacrospaceFactory~azureDuplex(modulePath, key, region, endpoint, voice)
channel = .SpeechTTSChannel~new('azure-live-stream', provider, .nil)
profile = value('OOREXX_SPEECH_AUDIO_PROFILE',, 'ENVIRONMENT')
options = .Directory~new
if profile \= '' then options['audioProfile'] = profile
request = .SpeechTTSRequest~new(text, voice, 'en-GB', options)

signal on syntax name failed
signal on error name failed
signal on failure name failed

/* OPEN WRITE REPLACE gives a deterministic aggregate artifact. */
openState = stream(outputPath, 'C', 'OPEN WRITE REPLACE')
if left(translate(openState), 5) \= 'READY' then do
  say 'FAIL cannot open stream output:' outputPath openState
  exit 4
end

call time 'R'
ttsStream = channel~beginSynthesis(request)
firstSeconds = -1
chunkCount = 0
totalBytes = 0

do forever
  chunk = ttsStream~nextChunk(5000)
  if chunk == .nil then do
    say 'WAIT no audio chunk within 5000ms'
    iterate
  end
  if chunk~isEnd then leave

  if firstSeconds < 0 then firstSeconds = time('E')
  chunkCount += 1
  totalBytes += chunk~byteCount
  payload = charin(chunk~ref, 1, chunk~byteCount)
  call stream chunk~ref, 'C', 'CLOSE'
  unwritten = charout(outputPath, payload)
  if unwritten \= 0 then do
    say 'FAIL could not write all streamed bytes, unwritten='unwritten
    call stream outputPath, 'C', 'CLOSE'
    exit 4
  end
  say 'CHUNK' chunk~sequence 'BYTES' chunk~byteCount 'AT_SECONDS' time('E')
  ttsStream~releaseChunk(chunk)
end

totalSeconds = time('E')
call stream outputPath, 'C', 'CLOSE'

if chunkCount < 1 then do
  say 'FAIL Azure stream returned no DATA chunks'
  exit 4
end
if totalBytes < 1 then do
  say 'FAIL Azure stream returned zero audio bytes'
  exit 4
end
if channel~state \= 'IDLE' then do
  say 'FAIL TTS channel did not return IDLE'
  exit 4
end

say 'PASS Azure TTS live streaming smoke'
say 'PROVIDER' channel~providerName
say 'VOICE' voice
if translate(profile) = 'TELEPHONY-8K' then say 'FORMAT 8000 1 S16LE PCM'
else if translate(profile) = 'SPEECH-16K' then say 'FORMAT 16000 1 S16LE PCM'
else say 'FORMAT 24000 1 S16LE PCM'
if profile \= '' then say 'AUDIO_PROFILE' profile
say 'CHUNKS' chunkCount
say 'BYTES' totalBytes
say 'FIRST_CHUNK_SECONDS' firstSeconds
say 'TOTAL_SECONDS' totalSeconds
say 'RAW_PCM' outputPath
exit 0

failed:
  say 'HANDLER' rc sigl condition('C') condition('D')
  call stream outputPath, 'C', 'CLOSE'
  say 'FAIL Azure TTS live streaming smoke'
  say 'CONDITION' condition('C') condition('D')
  exit 5

::requires 'SpeechCore.cls'
::requires 'SpeechChannels.cls'
::requires 'SpeechMacrospaceFactory.cls'
