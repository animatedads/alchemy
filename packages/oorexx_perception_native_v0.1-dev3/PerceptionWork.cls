::class PerceptionWork public
::method init
  expose source generation sourceDigest modelDigest operation first last
  use strict arg source, generation, sourceDigest, modelDigest, operation, first, last
  numeric digits 30
  if source~left(8) \== 'storage:' | source~length < 9 then raise syntax 93.900 array('Storage reference required')
  if generation == '' then raise syntax 93.900 array('Generation required')
  do digest over .array~of(sourceDigest, modelDigest)
    if digest~length \== 71 | digest~left(7) \== 'sha256:' then raise syntax 93.900 array('Digest required')
    if digest~substr(8)~verify('0123456789abcdef') \== 0 then raise syntax 93.900 array('Invalid digest')
  end
  if \ .array~of('POSE','FACE_MESH','HAND_LANDMARKS','OBJECT_DETECTION','SEGMENTATION')~hasItem(operation) then raise syntax 93.900 array('Unknown operation')
  if \ first~datatype('W') | \ last~datatype('W') then raise syntax 93.900 array('Integer PTS required')
  if first < 0 | last <= first then raise syntax 93.900 array('Invalid interval')
::method acceptsPTS
  expose first last
  use strict arg pts
  if \ pts~datatype('W') then return .false
  return pts >= first & pts < last
::method matches
  expose sourceDigest modelDigest operation
  use strict arg observedSource, observedModel, observedOperation
  return sourceDigest == observedSource & modelDigest == observedModel & operation == observedOperation

