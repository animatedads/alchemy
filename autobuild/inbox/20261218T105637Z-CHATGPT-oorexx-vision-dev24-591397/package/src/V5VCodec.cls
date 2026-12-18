/* V5VCodec.cls
 * ooRexx Vision v0.1-dev15
 *
 * V5V is a processable-video codec: preserve useful observation and remove
 * redundant representation.  This baseline is lossless relative to the
 * encoded VisionSurface.
 */

::class V5VCodecPolicy public
::method init
  expose keyFrameInterval exactSurface temporalMode
  use strict arg keyFrameInterval=25, exactSurface=.true, temporalMode='EXACT_DELTA'
  if \datatype(keyFrameInterval,'W') | keyFrameInterval < 1 then raise syntax 40.900 array('keyFrameInterval must be >= 1')
::attribute keyFrameInterval
::attribute exactSurface
::attribute temporalMode

::class V5VFrameRecord public
::method init
  expose sequence timestamp recordType payload changedCount generation
  use strict arg sequence,timestamp,recordType,payload,changedCount=0,generation=0
::attribute sequence get
::attribute timestamp get
::attribute recordType get
::attribute payload get
::attribute changedCount get
::attribute generation get

::class V5VTemporalCodec public
::method init
  expose policy previous sequence
  use strict arg policy=.nil
  if policy == .nil then policy=.V5VCodecPolicy~new
  previous=.nil; sequence=0
::attribute policy get

::method reset
  expose previous sequence
  previous=.nil; sequence=0
  return self

::method encodeSurface
  expose policy previous sequence
  use strict arg surface
  if \policy~exactSurface then raise syntax 40.900 array('dev15 only admits EXACT_SURFACE encoding')
  timestamp=surface~timestamp
  if previous == .nil then
    record=.V5VFrameRecord~new(sequence,timestamp,'KEYFRAME',self~snapshotSurface(surface),surface~width*surface~height)
  else if sequence//policy~keyFrameInterval=0 | self~requiresKeyframe(previous,surface) then
    record=.V5VFrameRecord~new(sequence,timestamp,'KEYFRAME',self~snapshotSurface(surface),surface~width*surface~height)
  else do
    /* VisionSurfaceDelta is constructed directly; dev14 incorrectly called a
       nonexistent ~between factory. */
    delta=.VisionSurfaceDelta~new(previous,surface)
    record=.V5VFrameRecord~new(sequence,timestamp,'DELTA',delta,delta~changedCount,surface~generation)
  end
  previous=self~snapshotSurface(surface)
  sequence=sequence+1
  return record

::method decodeRecord
  expose previous sequence
  use strict arg record
  if record~sequence \== sequence then raise syntax 40.900 array("V5V record sequence mismatch")
  select
    when record~recordType == 'KEYFRAME' then surface=self~snapshotSurface(record~payload)
    when record~recordType == 'DELTA' then do
      if previous == .nil then raise syntax 40.900 array('V5V delta has no base surface')
      surface=record~payload~applyTo(previous)
      surface~timestamp=record~timestamp
      surface~generation=record~generation
    end
    otherwise raise syntax 40.900 array('unknown V5V record type:' record~recordType)
  end
  previous=self~snapshotSurface(surface)
  sequence=sequence+1
  return surface

/* Records and temporal bases must not alias a caller-owned mutable surface.
 * Capture the complete packed observation and its metadata at admission.
 */
::method requiresKeyframe private
  use strict arg a,b
  if a~width <> b~width | a~height <> b~height then return .true
  if a~bitsPerPoint <> b~bitsPerPoint | a~valueCount <> b~valueCount then return .true
  am=a~valueModel; bm=b~valueModel
  if am == .nil then do
    if bm \== .nil then return .true
  end
  else do
    if \am~equivalentTo(bm) then return .true
  end
  if a~sourceRef \== b~sourceRef | a~region \== b~region then return .true
  return .false

::method snapshotSurface private
  use strict arg surface
  model=surface~valueModel
  if model \== .nil then model=model~snapshot
  copy=.VisionSurface~new(surface~width,surface~height,surface~bitsPerPoint,surface~valueCount,model)
  do i=0 to surface~width*surface~height-1
    copy~packed~put(i,surface~packed~at(i))
  end
  copy~timestamp=surface~timestamp
  copy~sourceRef=surface~sourceRef
  copy~region=surface~region
  copy~generation=surface~generation
  return copy

::method evidenceMap
  use strict arg cameraEvidence=.nil,lineEvidence=.nil
  m=.directory~new
  m['CAMERA']=cameraEvidence; m['LINE']=lineEvidence
  return m

::requires 'Vision.cls'
