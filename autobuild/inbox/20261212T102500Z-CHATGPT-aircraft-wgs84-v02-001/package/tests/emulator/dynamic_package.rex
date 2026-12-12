/* Mimic the GridEmulator .Package~new(className, sourceLines) admission path. */
src=.stream~new('examples/GridAircraftJob.cls')
if src~open('read')\=='READY:' then call bad 'source unreadable'
lines=.array~new
do while src~lines>0
  lines~append(src~linein)
end
src~close
pkg=.Package~new('GridAircraftJob',lines)
cls=pkg~findClass('GridAircraftJob')
if cls==.nil then call bad 'dynamic class missing'
if cls~module_version\=='0.2' then call bad 'wrong module_version'
input=.stream~new('examples/aircraft_uk.synthetic.tsv')
input~open('read'); ignore=input~linein
data=''
do while input~lines>0
  data=data||input~linein||'0a'x
end
input~close
job=cls~new(data,3)
score=job~zero
do i=1 to job~steps
  score=job~add(score,job~compute(i))
end
if word(score,1)\==8 then call bad 'dynamic job rows mismatch'
say 'PASS dynamic GridEmulator .Package job admission and actual geometry execution'
exit 0
bad: procedure
  parse arg error
  say 'FAIL' error
  exit 2
