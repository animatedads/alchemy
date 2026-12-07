numeric digits 18
n=0; a=.array~new; b=.array~new; c=.array~new; v=.array~new
do i=1 to 13
 a~append(0); b~append(30); c~append(60); v~append(1)
end
pts=.array~new
do i=1 to 40; pts~append(a); end
do i=1 to 40; pts~append(b); end
labels=SpearClusterVariants(pts,v)
call check labels~items=80 & labels[1]\=labels[41], 'two separated allophone clusters'
do i=1 to 40
 if labels[i]\=labels[1] | labels[i+40]\=labels[41] then exit 1
end
again=SpearClusterVariants(pts,v)
call check labels~toString('L',' ')==again~toString('L',' '), 'deterministic cluster assignments'
allSame=.array~new
do i=1 to 120; allSame~append(a); end
single=SpearClusterVariants(allSame,v)
do x over single; if x\=1 then exit 1; end
call check single~items=120, 'collapse unsupported empty clusters'
p=.array~of(.array~of('T.01',a,v,8,4,'T'),.array~of('T.02',b,v,8,4,'T'),.array~of('D.01',c,v,8,4,'D'))
f=.array~new
do i=1 to 8; f~append(a); end
do i=1 to 8; f~append(c); end
do i=1 to 8; f~append(b); end
s=SpearPhoneStream(f,p)
call check s~items=3 & s[1][1]=='T.01' & s[2][1]=='D.01' & s[3][1]=='T.02', 'two T variants retain common parent, distinct acoustics'
say n 'variant checks passed'
exit 0
check:
 use arg ok,label
 if \ok then do; say 'FAIL' label; exit 1; end
 say 'PASS' label; n+=1
 return
::requires 'spearphonetic' LIBRARY
