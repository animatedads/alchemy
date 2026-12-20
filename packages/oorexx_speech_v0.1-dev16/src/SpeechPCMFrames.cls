/* Optional PCM frame boundary for sources and sinks. No codec conversion. */
::class SpeechPCMFrames public
::method bytesPerFrame class
  use strict arg format
  if format == .nil then raise syntax 88.900 array('PCM format required')
  if translate(format~encoding) \= 'PCM' then raise syntax 88.900 array('PCM encoding required')
  if translate(format~sampleFormat) \= 'S16LE' then raise syntax 88.900 array('S16LE samples required')
  if \datatype(format~channels,'W') then raise syntax 88.900 array('whole channel count required')
  if format~channels < 1 then raise syntax 88.900 array('positive channel count required')
  return 2 * format~channels

::method alignedMaximum class
  use strict arg maximumBytes, format
  size = self~bytesPerFrame(format)
  if \datatype(maximumBytes,'W') then raise syntax 88.900 array('whole byte limit required')
  if maximumBytes < size then raise syntax 88.900 array('byte limit smaller than one PCM frame')
  return maximumBytes - (maximumBytes // size)

::method validate class
  use strict arg chunk, format
  if chunk == .nil then raise syntax 88.900 array('PCM chunk required')
  size = self~bytesPerFrame(format)
  supplied = chunk~audioFormat
  if supplied == .nil then raise syntax 88.900 array('chunk format required')
  if supplied~sampleRate \= format~sampleRate then raise syntax 88.900 array('PCM sample rate mismatch')
  if supplied~channels \= format~channels then raise syntax 88.900 array('PCM channel mismatch')
  if self~bytesPerFrame(supplied) \= size then raise syntax 88.900 array('PCM frame size mismatch')
  if chunk~isEnd then do
    if chunk~byteCount \= 0 then raise syntax 88.900 array('END must contain no PCM')
    return .true
  end
  if \chunk~isData then raise syntax 88.900 array('DATA or END required')
  if chunk~byteCount < size then raise syntax 88.900 array('empty or incomplete PCM frame')
  if chunk~byteCount // size \= 0 then raise syntax 88.900 array('incomplete PCM frame')
  actual = stream(chunk~ref,'C','QUERY SIZE')
  if actual == '' then raise syntax 88.900 array('PCM artifact missing')
  if actual \= chunk~byteCount then raise syntax 88.900 array('PCM artifact size mismatch')
  return .true

::class SpeechFramedPCMSource public
::method init
  expose source format
  use strict arg source
  if source == .nil then raise syntax 88.900 array('PCM source required')
  format = source~audioFormat
  size = .SpeechPCMFrames~bytesPerFrame(format)
  return
::method audioFormat
  expose format
  return format
::method nextChunk
  expose source format
  use strict arg maximumBytes=320
  limit = .SpeechPCMFrames~alignedMaximum(maximumBytes,format)
  chunk = source~nextChunk(limit)
  if chunk == .nil then return .nil
  signal on syntax name invalidChunk
  valid = .SpeechPCMFrames~validate(chunk,format)
  return chunk
invalidChunk:
  if source~hasMethod('RELEASECHUNK') then source~releaseChunk(chunk)
  raise propagate
::method releaseChunk
  expose source
  use strict arg chunk
  if source~hasMethod('RELEASECHUNK') then return source~releaseChunk(chunk)
  return .false
::method close
  expose source
  return source~close

::class SpeechFramedPCMSink public
::method init
  expose sink format
  use strict arg sink
  if sink == .nil then raise syntax 88.900 array('PCM sink required')
  format = sink~audioFormat
  size = .SpeechPCMFrames~bytesPerFrame(format)
  return
::method audioFormat
  expose format
  return format
::method putChunk
  expose sink format
  use strict arg chunk
  valid = .SpeechPCMFrames~validate(chunk,format)
  return sink~putChunk(chunk)
::method close
  expose sink
  return sink~close

::requires 'SpeechAudioBridge.cls'
