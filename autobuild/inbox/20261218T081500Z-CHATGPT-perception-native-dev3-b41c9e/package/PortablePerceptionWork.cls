::class PortablePerceptionWork public
::method init
  expose source generation sourceDigest modelDigest operation first last algorithm coordinates checkpointSchema options
  use strict arg source, generation, sourceDigest, modelDigest, operation, first, last, algorithm, coordinates, checkpointSchema, options
  numeric digits 30
  do stamp over .array~of(first,last)
    if stamp == '' | stamp~length > 18 then raise syntax 93.900 array('Bounded decimal PTS required')
    if stamp~verify('0123456789') \== 0 then raise syntax 93.900 array('Decimal PTS required')
    if stamp~length > 1 & stamp~left(1) == '0' then raise syntax 93.900 array('Canonical PTS required')
  end
  /* Preserve the dev2 checks. The storage token remains subject to host pin validation. */
  validate = .PerceptionWork~new(source,generation,sourceDigest,modelDigest,operation,first,last)
  if source~substr(9)~verify('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-') \== 0 then -
    raise syntax 93.900 array('Opaque storage token required')
  do value over .array~of(generation,algorithm,coordinates,checkpointSchema,options)
    if value == '' | value~length > 1024 then raise syntax 93.900 array('Bounded nonempty field required')
  end
::method identity
  expose source generation sourceDigest modelDigest operation first last algorithm coordinates checkpointSchema options
  /* Length framing makes separators within fields unambiguous. */
  result = 'perception-work/1'
  do value over .array~of(source,generation,sourceDigest,modelDigest,operation,first,last,algorithm,coordinates,checkpointSchema,options)
    result = result || ':' || value~length || ':' || value
  end
  return result
::method acceptsPTS
  expose first last
  use strict arg pts
  numeric digits 30
  if pts == '' | pts~length > 18 then return .false
  if pts~verify('0123456789') \== 0 then return .false
  if pts~length > 1 & pts~left(1) == '0' then return .false
  if \ pts~datatype('W') then return .false
  return pts >= first & pts < last
::method checkpointSchema
  expose checkpointSchema
  return checkpointSchema
::method first
  expose first
  return first
::method last
  expose last
  return last


::requires 'PerceptionWork.cls'
