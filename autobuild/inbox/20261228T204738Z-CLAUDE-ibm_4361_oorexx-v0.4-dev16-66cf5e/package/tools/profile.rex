/* Where the instructions go.  rexx profile.rex CONF FOLDER START INSTRUCTIONS [SKIP]
   Counts instructions by code and by address, and the loops: runs of the same backward branch, with their bodies.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf dir start n skip .; if skip="" then skip=0
m=.S370Configuration~read(conf)~in(dir)~offline("tn3270 vnet")~build; if start~length>4 then .S370State~load(m,start,"changed"); else m~load(start~right(4,0))
if skip>0 then m~run(skip)
t=time("F"); m~run(n); t=time("F")-t; say "plain:" format(n/(t/1000000),,0) "instructions a second"
p=.counter~new; m~cpu~trace=p; i=m~cpu~ic; m~run(n); p~show(m~cpu~ic-i,m~cpu)
::options digits 20
::class counter
::method init; expose ops was loops now turns last size; ops=.directory~new; loops=.directory~new; was=-1; now=""; turns=0; last=0; size=0
::method note
  expose ops was loops now turns last size n
  use arg ia,d,r,cpu
  if var("n") then n=n+1; else n=1
  k=d[11]~left(1); if ops[k]==.nil then ops[k]=1; else ops[k]=ops[k]+1
  if ia<was then if was-ia<256 then do                     /* a branch back */
    b=ia"-"was; if b==now then do; turns=turns+1; size=size+n-last; end
    else do; self~close; now=b; turns=1; size=0; end
    last=n
  end
  was=ia
::method close private; expose loops now turns size; if turns>3 then do; x=loops[now]; if x==.nil then x=.array~of(0,0,0); loops[now]=.array~of(x[1]+size,x[2]+turns,x[3]+1); end
::method interrupt
::method show
  expose ops loops
  use arg all,cpu
  self~close; a=.array~new; do k over ops~allIndexes; a~append(right(ops[k],10) k~c2x); end;
  s=a~sort; o=""; do i=s~items to max(1,s~items-29) by -1; parse value s[i] with c k; o=o k":"format(100*c/all,,1); end; say "codes, % :" o
  a=.array~new; tot=0; do k over loops~allIndexes; x=loops[k]; tot=tot+x[1]; a~append(right(x[1],10) k x[2] x[3]); end
  say "in loops of more than 3 turns:" format(100*tot/all,,1)"%"; s=a~sort
  do i=s~items to max(1,s~items-24) by -1; parse value s[i] with c k tn rn .; parse var k f "-" l
    code=""; at=f; do while at<=l; b=cpu~f(at,6); if b==.nil then leave; x=b~subchar(1)~c2d; z=2; if x>63 then z=4; if x>191 then z=6; code=code b~left(z)~c2x; at=at+z; end
    say format(100*c/all,3,1)"%" d2x(f,6)"-"d2x(l,6) "turns" tn "runs" rn":" code~left(150); end
::requires "S370State.cls"
::requires "S370Configuration.cls"
