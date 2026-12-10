/* Bounded strict journal replay cursor. Trusted host must hold exclusive
 * ownership of the store for the cursor lifetime. No repair or writes. */
::class QueueMiJournalCursor public
::attribute recordCount get
::attribute bytesRead get
::attribute expectedBytes get
::attribute maxRecordBytes get
::method init
  expose source path pending remaining expectedBytes maxRecordBytes chunkBytes recordCount bytesRead state
  use strict arg path, maxRecordBytes = 1048576, chunkBytes = 16384
  numeric digits 30
  if \datatype(maxRecordBytes,'W') | maxRecordBytes < 1 | maxRecordBytes > 16777216 then raise syntax 88.900 array('Invalid MI journal record bound')
  if \datatype(chunkBytes,'W') | chunkBytes < 1 | chunkBytes > 65536 then raise syntax 88.900 array('Invalid MI journal chunk bound')
  source = .stream~new(path)
  pending = ''
  remaining = 0
  expectedBytes = 0
  recordCount = 0
  bytesRead = 0
  state = 'EOF'
  if source~query('exists') = '' then do
    source = .nil
    return
  end
  signal on notready name openError
  if source~open('read') \= 'READY:' then raise syntax 88.900 array('Cannot open MI journal for strict recovery')
  expectedBytes = source~chars
  signal off notready
  if \datatype(expectedBytes,'W') | expectedBytes < 0 then do
    ignore = source~close
    raise syntax 88.900 array('Cannot determine MI journal size')
  end
  remaining = expectedBytes
  state = 'OPEN'
  return
openError:
  signal off notready
  ignore = source~close
  raise syntax 88.900 array('Cannot open MI journal for strict recovery')

::method nextLine
  expose source path pending remaining expectedBytes maxRecordBytes chunkBytes recordCount bytesRead state
  use strict arg
  numeric digits 30
  if state = 'EOF' then return .nil
  if state \= 'OPEN' then raise syntax 88.900 array('MI journal cursor is not open')
  do forever
    delimiter = pending~pos('0a'x)
    if delimiter > 0 then do
      length = delimiter - 1
      if length > maxRecordBytes then return self~fail('MI journal record exceeds bound')
      line = pending~left(length)
      pending = pending~substr(delimiter + 1)
      /* Linux writer emits LF; accept CRLF without modifying the record. */
      if line~right(1) = '0d'x then line = line~left(line~length - 1)
      recordCount += 1
      return line
    end
    if pending~length > maxRecordBytes then return self~fail('MI journal record exceeds bound')
    if remaining = 0 then do
      if pending \= '' then return self~fail('MI journal has an unterminated record')
      signal on notready name readError
      actualBytes = .stream~new(path)~query('size')
      signal off notready
      if \datatype(actualBytes,'W') then return self~fail('Cannot verify MI journal size')
      if actualBytes \= expectedBytes then return self~fail('MI journal size changed during recovery')
      ignore = source~close
      source = .nil
      state = 'EOF'
      return .nil
    end
    want = min(chunkBytes,remaining)
    signal on notready name readError
    block = source~charIn(,want)
    signal off notready
    if block~length \= want then return self~fail('MI journal short read')
    remaining -= want
    bytesRead += want
    pending ||= block
  end
readError:
  signal off notready
  return self~fail('MI journal read failed')

::method fail private
  expose source pending state
  use strict arg reason
  state = 'FAILED'
  pending = ''
  if source \== .nil then do
    ignore = source~close
    source = .nil
  end
  raise syntax 88.900 array(reason)

::method close
  expose source pending state
  use strict arg
  if source \== .nil then do
    ignore = source~close
    source = .nil
  end
  pending = ''
  if state = 'OPEN' then state = 'CLOSED'
  return .true
