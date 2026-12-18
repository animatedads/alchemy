::class PerceptionCheckpoint public
::method init
  expose workIdentity job epoch cursor stateDigest schema
  use strict arg work, job, epoch, cursor, stateDigest
  numeric digits 30
  do number over .array~of(epoch,cursor)
    if number == '' | number~length > 18 then raise syntax 93.900 array('Bounded decimal required')
    if number~verify('0123456789') \== 0 then raise syntax 93.900 array('Decimal required')
    if number~length > 1 & number~left(1) == '0' then raise syntax 93.900 array('Canonical decimal required')
  end
  if job == '' then raise syntax 93.900 array('Job required')
  if \ epoch~datatype('W') then raise syntax 93.900 array('Integer epoch required')
  if epoch < 1 then raise syntax 93.900 array('Positive epoch required')
  /* Cursor is the next source-global PTS, including the terminal boundary. */
  if \ cursor~datatype('W') then raise syntax 93.900 array('Integer cursor required')
  if cursor < work~first | cursor > work~last then raise syntax 93.900 array('Cursor outside work')
  if stateDigest~length \== 71 | stateDigest~left(7) \== 'sha256:' then raise syntax 93.900 array('State digest required')
  if stateDigest~substr(8)~verify('0123456789abcdef') \== 0 then raise syntax 93.900 array('Invalid state digest')
  workIdentity = work~identity
  schema = work~checkpointSchema
::method compatible
  expose workIdentity job epoch schema
  use strict arg work, observedJob, observedEpoch, observedSchema
  /* Epoch must be supplied from the current host fence, never from this object alone. */
  return workIdentity == work~identity & job == observedJob & epoch == observedEpoch & schema == observedSchema
::method cursor
  expose cursor
  return cursor
::method stateDigest
  expose stateDigest
  return stateDigest

