/* Admission of one normalized dataset. Manifest authority is external.
   Architecture Tom Dyer. Implementation ChatGPT, 2026-12-18. */
::class AircraftDatumAdmission public
::method validToken class
  use strict arg s
  if s=='' | s~length>64 then return 0
  return verify(s,'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.:-')=0
::method admit class
  use strict arg manifest, actualDigest, data
  numeric digits 24
  tab='09'x
  m=manifest~makeArray(tab)
  if m~items\=5 then raise syntax 88.900 array('manifest arity')
  if \self~validToken(m[1]) | \self~validToken(m[5]) then raise syntax 88.900 array('invalid source or evidence ID')
  if m[2]\=='WGS84_ELLIPSOID_M' then raise syntax 88.900 array('unqualified height datum')
  if m[3]\=='UTC_UNIX_S' then raise syntax 88.900 array('unqualified time basis')
  if m[4]~length\=64 | verify(m[4],'0123456789abcdef')\=0 then raise syntax 88.900 array('invalid SHA256')
  if m[4]\==actualDigest then raise syntax 88.900 array('dataset SHA256 mismatch')
  lines=data~makeArray('0a'x)
  if lines[1]\=='flight_id'||tab||'emission_utc_s'||tab||'lat_deg'||tab||'lon_deg'||tab||'height_m' then raise syntax 88.900 array('dataset schema')
  outputRows=.array~new
  outputRows~append('flight_id'||tab||'emission_utc_s'||tab||'lat_deg'||tab||'lon_deg'||tab||'h_ellipsoid_m')
  closed=.directory~new; current=''; count=0; last=0; group=0
  do i=2 to lines~items
    line=lines[i]
    if line=='' then iterate
    f=line~makeArray(tab)
    if f~items\=5 then raise syntax 88.900 array('row arity')
    if \self~validToken(f[1]) then raise syntax 88.900 array('flight ID')
    do j=2 to 5
      if verify(f[j],'0123456789+-.eE')\=0 | \datatype(f[j],'N') then raise syntax 88.900 array('nonnumeric field')
    end
    if f[2]<0 | f[2]>10000000000 then raise syntax 88.900 array('UTC outside bounds')
    if f[3]< -90 | f[3]>90 | f[4]< -180 | f[4]>180 | f[5]< -1000 | f[5]>100000 then raise syntax 88.900 array('coordinate bounds')
    if current\=='' & f[1]\==current then do
      if group<2 then raise syntax 88.900 array('flight requires two samples')
      closed[translate(current)]=1; group=0
    end
    if closed~hasIndex(translate(f[1])) then raise syntax 88.900 array('noncontiguous or case-colliding flight')
    if group>0 then if f[2]<=last then raise syntax 88.900 array('UTC not increasing')
    current=f[1]; last=f[2]; group+=1; count+=1
    if count>100000 then raise syntax 88.900 array('sample limit')
    outputRows~append(line)
  end
  if group<2 then raise syntax 88.900 array('flight requires two samples')
  return outputRows
