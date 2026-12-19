/* Compare actual Camera v0.56 luma processing with V5V-decoded input. */
numeric digits 30
lookup=.array~of(0,85,170,255)
camera=.CameraLumaActivityMap~new('synthetic',4,2,1,20)
reference=.CameraLumaActivityMap~new('synthetic',4,2,1,20)
bridge=.VisionCameraLumaBridge~new(camera,lookup,'synthetic',0.2)
lookup[2]=0
encoder=.V5VTemporalCodec~new
decoder=.V5VTemporalCodec~new
previous=.nil
do frame=0 to 3
  s=.VisionSurface~new(4,2,2,4)
  s~sourceRef='synthetic'
  s~timestamp=frame*0.2
  s~put(frame,0,3)
  record=encoder~encodeSurface(s)
  restored=decoder~decodeRecord(record)
  ignored=bridge~observe(restored)
  samples=.array~of(0,0,0,0,0,0,0,0)
  samples[frame+1]=255
  ignored=reference~observeFrameSamples(previous,samples)
  previous=samples
end
if camera~comparisonCount <> 3 | camera~activeCellCount < 1 then exit 9
if camera~temporalTracks~trackCount < 1 then exit 10
if camera~directionProfile~compactText \== reference~directionProfile~compactText then exit 11
if camera~compactText \== reference~compactText then exit 1
if camera~temporalTracks~compactText \== reference~temporalTracks~compactText then exit 2
if bridge~frameCount <> 4 | bridge~firstTime <> 0 | bridge~lastTime <> 0.6 then exit 3
bad=.VisionSurface~new(4,2,2,4)
bad~sourceRef='other'
bad~timestamp=0.8
if \reject(bridge,bad) then exit 4
bad~sourceRef='synthetic'
bad~timestamp=1.0
if \reject(bridge,bad) then exit 5
bad~timestamp=0.8
badSize=.VisionSurface~new(2,2,2,4)
badSize~sourceRef='synthetic'; badSize~timestamp=0.8
if \reject(bridge,badSize) then exit 6
bad~region=.VisionRegion~new(0,0,4,2)
if \reject(bridge,bad) then exit 12
bad~region=.nil
if bridge~frameCount <> 4 | camera~sampledFrames <> 4 then exit 7
ignored=bridge~observe(bad)
if bridge~frameCount <> 5 then exit 8
say 'PASS Camera v0.56 V5V luma parity, lookup isolation and source/time barriers'
exit 0
::routine reject
  use strict arg bridge,surface
  signal on syntax name rejected
  ignored=bridge~observe(surface)
  return .false
rejected:
  return .true
::requires 'VisionCameraLumaBridge.cls'
::requires 'V5VCodec.cls'
::requires 'CameraLumaQualification.cls'
