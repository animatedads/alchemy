/* Self-contained class contract test using a genuine ooRexx instance.
   Same class/Grid Job ABI as GridEmulator; this does NOT replace a grid run. */
numeric digits 24
f=.stream~new('examples/aircraft_uk.synthetic.tsv')
if f~open('read')\=='READY:' then call bad 'fixture missing'
header=f~linein
if header\=='flight_id'||'09'x||'emission_utc_s'||'09'x||'lat_deg'||'09'x||'lon_deg'||'09'x||'h_ellipsoid_m' then call bad 'fixture schema'
data=''
do while f~lines>0
  line=f~linein
  data=data||line||'0a'x
end
f~close
job=.GridAircraftJob~new(data,2)
if job~steps\==4 then call bad 'steps mismatch'
total=job~zero
partial1=job~compute(1)
if partial1\==job~compute(1) then call bad 'non-deterministic step'
do k=1 to job~steps
  total=job~add(total,job~compute(k))
end
if job~report(total)~left(6)\=='rows=8' then call bad 'total rows mismatch'
/* A split run must produce the same aggregate as a single partition. */
whole=.GridAircraftJob~new(data,8)
if whole~report(whole~compute(1))\==job~report(total) then call bad 'partition not additive'
say 'PASS estate GridAircraftJob ABI, deterministic steps and additive replay'
exit 0
bad: procedure
  parse arg message
  say 'FAIL' message
  exit 2
::requires 'examples/GridAircraftJob.cls'
