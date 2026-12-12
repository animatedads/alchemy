numeric digits 16
parse arg path
s=.stream~new(path)
if s~open('read')<>'READY:' then exit 2
sep='09'x
if s~linein <> 'cell_id'||sep||'flight_id'||sep||'emission_utc_s'||sep||'dx_m'||sep||'dy_m'||sep||'dz_m'||sep||'vx_mps'||sep||'vy_mps'||sep||'vz_mps' then exit 3
n=0; approaching=0; receding=0
prevCell=''; prevFlight=''; prevTime=0
do while s~lines>0
  line=s~linein
  f=line~makeArray(sep)
  if f~items<>9 then exit 4
  if prevCell=f[1] & prevFlight=f[2] & f[3]<=prevTime then exit 5
  if f[1]='CELL_EQUATOR' & f[2]='SYN_A' & n=0 then do
    if abs(f[5]-1113.37)>0.2 then exit 6
    if abs(f[4]-999.9)>0.2 then exit 7
    if abs(f[8]-44.5348)>0.1 then exit 8
  end
  if f[1]='CELL_CPA' & f[2]='SYN_A' then do
    r=f[4]*f[7]+f[5]*f[8]+f[6]*f[9]
    if r<0 then approaching+=1
    if r>0 then receding+=1
  end
  prevCell=f[1];prevFlight=f[2];prevTime=f[3];n+=1
end
s~close
if n<>16 | approaching<1 | receding<1 then exit 9
say 'PASS 16 WGS84/ECEF rows, geometry, velocity and CPA sign'
exit 0
