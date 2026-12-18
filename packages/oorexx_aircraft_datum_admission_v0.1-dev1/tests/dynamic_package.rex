src=.stream~new('examples/GridDatumJob.cls')
if src~open('read')\=='READY:' then exit 2
lines=.array~new
do while src~lines>0
  lines~append(src~linein)
end
src~close
pkg=.Package~new('GridDatumJob',lines)
cls=pkg~findClass('GridDatumJob')
if cls==.nil then exit 2
if cls~module_version\=='0.1' then exit 2
input=.stream~new('examples/datum-envelope.synthetic.tsv')
if input~open('read')\=='READY:' then exit 2
ignore=input~linein
data=''
do while input~lines>0
  data=data||input~linein||'0a'x
end
input~close
job=cls~new(data,2)
total=job~zero
do k=1 to job~steps
  total=job~add(total,job~compute(k))
end
if job~report(total)\=='rows=4' then exit 2
say 'PASS dynamic GridDatumJob package admission'
exit 0
