numeric digits 16
parse arg path
s=.stream~new(path)
if s~open('read')<>'READY:' then exit 2
sep='09'x
if s~linein <> 'cell_id'||sep||'flight_id'||sep||'emission_utc_s'||sep||'heard_utc_s'||sep||'slant_m'||sep||'radial_mps'||sep||'doppler_ratio' then exit 3
n=0; fast=0; slow=0
do while s~lines>0
  f=s~linein~makeArray(sep)
  if f~items<>7 then exit 4
  if f[1]='CELL_CPA' & f[2]='SYN_A' then do
    if f[7]>1 then fast+=1
    if f[7]<1 then slow+=1
  end
  if f[4]<=f[3] then exit 5
  n+=1
end
s~close
if n<>16 | fast<1 | slow<1 then exit 6
say 'PASS 16 source-to-received rows and opposing Doppler signs'
exit 0
