/* Optional adapter. Camera Behaviour owns activity, tracking and inference.
 * The caller supplies a fresh CameraLumaActivityMap and a calibrated value
 * to luma lookup. No decoder or Camera Behaviour dependency is loaded here.
 */
::class VisionCameraLumaBridge public
::method init
  expose activity lookup sourceRef sampleSeconds previous firstTime lastTime frameCount regionRef
  use strict arg activity,lookup,sourceRef,sampleSeconds
  if sourceRef == .nil then raise syntax 40.900 array('source reference required')
  if \datatype(sampleSeconds,'N') then raise syntax 40.900 array('numeric sample period required')
  if sampleSeconds <= 0 then raise syntax 40.900 array('positive sample period required')
  if activity~sampledFrames <> 0 then raise syntax 40.900 array('fresh camera activity map required')
  if activity~gridColumns < 1 | activity~gridRows < 1 then raise syntax 40.900 array('invalid camera grid')
  if lookup~items < 1 then raise syntax 40.900 array('nonempty luma lookup required')
  do i=1 to lookup~items
    if \datatype(lookup[i],'W') then raise syntax 40.900 array('integer luma required')
    if lookup[i] < 0 | lookup[i] > 255 then raise syntax 40.900 array('luma outside byte range')
  end
  lookup=lookup~copy
  previous=.nil; firstTime=.nil; lastTime=.nil; frameCount=0; regionRef=.nil

::attribute frameCount get
::attribute firstTime get
::attribute lastTime get

::method observe
  expose activity lookup sourceRef sampleSeconds previous firstTime lastTime frameCount regionRef
  use strict arg surface
  if surface~sourceRef \== sourceRef then raise syntax 40.900 array('source changed; start a new camera map')
  if surface~width <> activity~gridColumns | surface~height <> activity~gridRows then raise syntax 40.900 array('surface and camera grids differ')
  if surface~valueCount <> lookup~items then raise syntax 40.900 array('surface and lookup contracts differ')
  if frameCount > 0 then if surface~region \== regionRef then raise syntax 40.900 array('region changed; start a new camera map')
  stamp=surface~timestamp
  if \datatype(stamp,'N') then raise syntax 40.900 array('numeric timestamp required')
  if lastTime \== .nil then do
    if stamp <= lastTime then raise syntax 40.900 array('timestamps must increase')
    if abs((stamp-lastTime)-sampleSeconds) > 0.000001 then raise syntax 40.900 array('sample period changed; start a new camera map')
  end
  samples=.array~new
  do y=0 to surface~height-1
    do x=0 to surface~width-1
      v=surface~at(x,y)
      if v < 0 | v >= lookup~items then raise syntax 40.900 array('surface value outside lookup')
      samples~append(lookup[v+1])
    end
  end
  result=activity~observeFrameSamples(previous,samples)
  if frameCount == 0 then do
    firstTime=stamp
    regionRef=surface~region
  end
  lastTime=stamp; previous=samples; frameCount=frameCount+1
  return result
