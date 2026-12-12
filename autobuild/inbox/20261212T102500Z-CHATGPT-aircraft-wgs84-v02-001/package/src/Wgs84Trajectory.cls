/* Estate geometry service: one shared source for TSV adapter and emulator job.
   Architecture: Tom Dyer. Code: ChatGPT GPT-6, 2026-12-12.
   No external data is read by this class. WGS84 input heights are ELLIPSOIDAL.
*/
::class Wgs84Trajectory public
::method module_version class
  return '0.2'
::method module_lastChanged class
  return '2026-12-12'
::method validId class
  use strict arg id
  /* IDs are opaque tokens, not paths, display text or control channels.
     Case is significant on the wire. Deliberately reject all control bytes,
     spaces, tabs, quotes, slashes, Unicode and escape sequences. */
  allowed='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.:-'
  if id=='' then return 0
  if id~length>64 then return 0
  if verify(id,allowed)\=0 then return 0
  return 1
::method validGeo class
  use strict arg lat,lon,h
  if \datatype(lat,'N') | \datatype(lon,'N') | \datatype(h,'N') then return 0
  if lat < -90 | lat > 90 | lon < -180 | lon > 180 then return 0
  if h < -1000 | h > 100000 then return 0
  return 1
::method installMath class
  call RxFuncAdd 'MathLoadFuncs','rxmath','MathLoadFuncs'
  if MathLoadFuncs()\='' then raise syntax 88.900 array('rxmath load failure')
  return 1
::method ecef class
  use strict arg lat,lon,h
  numeric digits 16
  if \self~validGeo(lat,lon,h) then raise syntax 88.900 array('invalid WGS84 ellipsoid coordinate')
  /* RxCalc trig angles are DEGREES, not radians. Exact same transform used
     by the standalone importer and the estate emulator's resident job. */
  a=6378137; e2=0.0066943799901413165
  sn=RxCalcSin(lat,16); cs=RxCalcCos(lat,16)
  n=a/RxCalcSqrt(1-e2*sn*sn,16)
  x=(n+h)*cs*RxCalcCos(lon,16)
  y=(n+h)*cs*RxCalcSin(lon,16)
  z=(n*(1-e2)+h)*sn
  return .array~of(x,y,z)
