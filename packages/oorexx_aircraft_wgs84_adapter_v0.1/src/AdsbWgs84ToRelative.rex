/* WGS84 ellipsoid-height aircraft position samples -> receiver-relative ECEF.
   Geometry authored by ooRexx. No ADS-B ingestion, interpolation, clock correction,
   or inferred true flight identity. Every group and sample is evidence-bound upstream.
   Usage: rexx src/AdsbWgs84ToRelative.rex receivers.tsv flights.tsv max_gap_s
*/
numeric digits 16
parse arg receiverPath flightPath maxGap
if receiverPath='' | flightPath='' | maxGap='' then call die 'three arguments required'
if \datatype(maxGap,'N') then call die 'nonnumeric gap'
if maxGap<=0 | maxGap>3600 then call die 'invalid gap'
call RxFuncAdd 'MathLoadFuncs','rxmath','MathLoadFuncs'
if MathLoadFuncs()\='' then call die 'rxmath load failure'
sep='09'x
rec=.stream~new(receiverPath)
if rec~open('read')<>'READY:' then call die 'receiver input unreadable'
if rec~linein<>'cell_id'||sep||'lat_deg'||sep||'lon_deg'||sep||'h_ellipsoid_m' then call die 'receiver schema'
cells=.array~new
seenCells=.directory~new
do while rec~lines>0
  line=rec~linein
  if line='' then iterate
  v=line~makeArray(sep)
  if v~items<>4 then call die 'receiver arity'
  if v[1]='' | seenCells~hasIndex(v[1]) then call die 'invalid/duplicate cell'
  call validateGeo v[2],v[3],v[4]
  p=ecef(v[2],v[3],v[4]); cells~append(.array~of(v[1],p))
  if cells~items>64 then call die 'receiver grid exceeds 64-cell bound'
  seenCells[v[1]]=1
end
rec~close
if cells~items=0 then call die 'empty cells'
flight=.stream~new(flightPath)
if flight~open('read')<>'READY:' then call die 'flight input unreadable'
if flight~linein<>'flight_id'||sep||'emission_utc_s'||sep||'lat_deg'||sep||'lon_deg'||sep||'h_ellipsoid_m' then call die 'flight schema'
tracks=.array~new
closed=.directory~new
current=''; rows=.array~new
n=0
do while flight~lines>0
  line=flight~linein
  if line='' then iterate
  v=line~makeArray(sep)
  if v~items<>5 then call die 'flight arity'
  if v[1]='' then call die 'empty flight id'
  if \datatype(v[2],'N') then call die 'invalid UTC'
  call validateGeo v[3],v[4],v[5]
  if current<>'' & v[1]<>current then do
    if rows~items<2 then call die 'flight needs at least two samples'
    tracks~append(.array~of(current,rows)); closed[current]=1
    rows=.array~new
  end
  if closed~hasIndex(v[1]) then call die 'noncontiguous flight identity'
  if rows~items>0 then do
    last=rows[rows~items]
    dt=v[2]-last[1]
    if dt<=0 then call die 'duplicate or descending UTC'
    if dt>maxGap then call die 'source gap exceeds bound; split track upstream'
  end
  p=ecef(v[3],v[4],v[5])
  rows~append(.array~of(v[2],p))
  current=v[1]; n+=1
  if n>100000 then call die 'bounded 100000-sample safety limit'
end
flight~close
if rows~items>0 then do
  if rows~items<2 then call die 'flight needs at least two samples'
  tracks~append(.array~of(current,rows))
end
if tracks~items=0 then call die 'empty flights'
if n*cells~items>500000 then call die 'output grid exceeds 500000-row bound'
/* Assemble result before writing stdout, so malformed inputs cannot stream a
   plausible prefix. A process exit code alone must still be checked. */
output=.array~new
output~append('cell_id'||sep||'flight_id'||sep||'emission_utc_s'||sep||'dx_m'||sep||'dy_m'||sep||'dz_m'||sep||'vx_mps'||sep||'vy_mps'||sep||'vz_mps')
do ci=1 to cells~items
  cell=cells[ci]; cp=cell[2]
  do ti=1 to tracks~items
    track=tracks[ti]; samples=track[2]
    do i=1 to samples~items
      s=samples[i]
      if i=1 then do; before=samples[1]; after=samples[2]; end
      else if i=samples~items then do; before=samples[i-1]; after=samples[i]; end
      else do; before=samples[i-1]; after=samples[i+1]; end
      delta=after[1]-before[1]
      if delta<=0 then call die 'zero derivative interval'
      pos=s[2]; a=before[2]; b=after[2]
      vx=(b[1]-a[1])/delta; vy=(b[2]-a[2])/delta; vz=(b[3]-a[3])/delta
      output~append(cell[1]||sep||track[1]||sep||s[1]||sep||(pos[1]-cp[1])||sep||(pos[2]-cp[2])||sep||(pos[3]-cp[3])||sep||vx||sep||vy||sep||vz)
    end
  end
end
do i=1 to output~items
  say output[i]
end
exit 0

validateGeo: procedure
  parse arg lat,lon,h
  if \datatype(lat,'N') | \datatype(lon,'N') | \datatype(h,'N') then call die 'nonnumeric WGS84 coordinate'
  if lat < -90 | lat > 90 | lon < -180 | lon > 180 then call die 'WGS84 angular range'
  if h < -1000 | h > 100000 then call die 'WGS84 height range'
  return

ecef: procedure
  numeric digits 16
  parse arg lat,lon,h
  /* WGS84 ellipsoid, lat/lon input degrees; rxmath trig expects degrees. */
  a=6378137; e2=0.0066943799901413165
  sn=RxCalcSin(lat,16); cs=RxCalcCos(lat,16)
  n=a/RxCalcSqrt(1-e2*sn*sn,16)
  x=(n+h)*cs*RxCalcCos(lon,16)
  y=(n+h)*cs*RxCalcSin(lon,16)
  z=(n*(1-e2)+h)*sn
  return .array~of(x,y,z)

die: procedure
  parse arg msg
  say 'ERROR: 'msg
  exit 2