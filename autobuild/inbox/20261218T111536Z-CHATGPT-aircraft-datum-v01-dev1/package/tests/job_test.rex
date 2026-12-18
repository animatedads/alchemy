f=.stream~new('examples/datum-envelope.synthetic.tsv')
if f~open('read')\=='READY:' then exit 2
if f~linein\=='envelope_version_1' then exit 2
data=''
do while f~lines>0
  data=data||f~linein||'0a'x
end
f~close
job=.GridDatumJob~new(data,2)
if job~steps\=2 then exit 2
total=job~zero
do k=1 to job~steps
  if job~compute(k)\=job~compute(k) then exit 2
  total=job~add(total,job~compute(k))
end
if job~report(total)\=='rows=4' then exit 2
say 'PASS GridDatumJob deterministic additive contract'
exit 0
::requires 'examples/GridDatumJob.cls'
