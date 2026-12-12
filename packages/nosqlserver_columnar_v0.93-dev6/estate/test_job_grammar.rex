/* Mirror the Grid emulator's real positional parse var grammar. */
path=arg(1)
if path='' then exit 2
found=0
s=.stream~new(path)
if s~open('read') \== 'READY:' then exit 2
do while s~lines>0
  line=s~linein~strip
  if line~left(4) \== 'JOB ' then iterate
  rest=line~substr(5)
  parse var rest id loc cf cn df label parts rows flags
  if id\='J1' | loc\='uk-london' | cf\='ColumnarJob.cls' | cn\='ColumnarJob' | df\='columnar_observations.txt' | label\='UK-RESIDENT' | parts\='2' | rows\='5' then do
    say 'FAIL Grid JOB grammar:' id loc cf cn df label parts rows flags
    exit 1
  end
  if pos('grant=NoSQLServerColumnar.cls', flags)=0 then do
    say 'FAIL missing import grant' flags
    exit 1
  end
  found+=1
end
s~close
if found\=1 then exit 1
say 'PASS native Grid JOB grammar'
exit 0
