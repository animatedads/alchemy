/* each line in real bash and in the virtual one */
parse arg file record
s=.stream~new(file); s~open("read"); n=0; bad=0; ref=0; out=.array~new
do while s~lines>0
  c=s~linein; if c="" then iterate; n=n+1
  d=SysTempFileName("/tmp/btry?????"); call SysMkDir d
  f=.stream~new(d".sh"); f~open("write replace"); f~charout(c); f~close
  ro=.array~new
  address system "cd '"d"' && env -i PATH=/usr/bin:/bin HOME=/home/user LC_ALL=C bash --norc -c ""$(cat "d".sh)"" >"d".o 2>"d".e; echo $? >"d".s"
  o=charin(d".o",1,chars(d".o")); e=chars(d".e"); st=linein(d".s"); call stream d".o","C","CLOSE"; call stream d".e","C","CLOSE"; call stream d".s","C","CLOSE"
  address system "rm -rf '"d"' '"d".sh' '"d".o' '"d".e' '"d".s'"
  v=virt(c)
  if v~isA(.String) then do; ref=ref+1; say "REFUSED |" c "|" v; iterate; end
  if v~out\==o | v~status\=st | (v~err\=="")\=(e>0) then do; bad=bad+1; say "DIFFER  |" c; say "    real   ["show(o)"]" st "err" (e>0); say "    virtual["show(v~out)"]" v~status "err" (v~err\=="") v~err~changestr("0a"x," ")~left(80); end
  if record<>"" then call lineout record, c || "09"x || show(o) || "09"x || st || "09"x || (e>0)
end
say n "scripts," bad "differ," ref "refused"
exit bad>0
show: return arg(1)~changestr("\","\\")~changestr("0a"x,"\n")
virt: procedure
  use arg c
  signal on syntax name r
  return .ShellExec~new(.ShellWorld~new)~run(c)
r: 
  x=condition("O"); m="?"; if x~hasIndex("ADDITIONAL") then if x["ADDITIONAL"]~items>0 then m=x["ADDITIONAL"][1]~string
  return m x["POSITION"] x["PROGRAM"]
::requires "ShellExec.cls"
::requires "ShellDistros.cls"
