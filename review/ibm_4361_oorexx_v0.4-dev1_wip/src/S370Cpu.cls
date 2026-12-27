/* S370Cpu.cls - the processor of the IBM 4361 machine: System/370, BC and EC mode, dynamic address translation.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026.

   How it is fast: storage is one buffer; a decoded instruction is kept beside the 2 KB block it came from; an address
   goes through a lookaside table of 2 KB blocks; SIGNAL VALUE goes straight to the instruction.
   What it refuses: an instruction the architecture has and this file has not stops the machine by name (REFUSED). */
::options digits 20

::class S370Cpu public
::attribute channels unguarded
/* The interpreter collects its garbage whenever its heap is full, and walks over everything alive to do it. With a small heap that took over
   40 per cent of the machine's time. A heap that was large once stays large, so make it large once: ROOM small objects, dropped at once.
   Measured 27 December 2026 on a settled MVS: 0: 134,794 instructions a second and 157 MB; 1000000: 273,844 and 266 MB; 4000000: 335,571 and 707 MB.
   S370_ROOM in the environment chooses another number, 0 for none. */
::attribute room class
::method activate class; self~room=2000000; x=value("S370_ROOM",,"ENVIRONMENT"); if x~datatype("W") then self~room=x
::method stretch class; expose done; if var("done") then return; done=1; n=self~room; if n<1 then return; a=.array~new(n); do i=1 to n; a[i]=i"."; end; drop a
::attribute limit
::attribute reason get
::attribute odd get                                       /* operation exceptions the guest has met: code and place */
::attribute ic
::attribute trace unguarded
::constant module_version "0.4-dev10"
::constant module_lastChanged "2026-12-27"
::constant behaviour "0.4-dev8"                            /* the version since which the same state goes on in the same way; stored paths and timelines are bound to it.
                                                              Raise it whenever a change to processor, channels or devices can change what the guest sees */

::attribute paths                                          /* stored operations, S370Paths.cls, or .nil */
::attribute jumping                                        /* jump over what was learned; .false steps everything */
::attribute jumps get
::attribute jumped get                                     /* instructions that were jumped over */
::attribute cc get
::attribute pm get
::attribute ia get
::method entry; expose ft; use arg i; return ft[i]
::method codeCount; expose dv; use arg q; return dv[q%2048+1]
::method forgetJumps; expose dc; dc~empty
::attribute paced                                          /* waiting takes real time; otherwise the clock jumps to the next event */
::attribute napFor
::method skip; expose skew; use arg n; skew=skew+n; self~setctx
::method identity; expose cpuid; return cpuid
::method identify; expose cpuid; use arg cpuid

::method init
  expose mem r c f dc ft st ctxs ctxkey keys prefix cr0 dat ecm smask pkey amwp cc pm ia ic stop limit table refused exd -
         waits todbase skew ctmr ctmrIc ckc itIc channels trace reason cpuid extpend odd pcode tea dv jumps jumped
  self~class~stretch
  use arg isaPath, cpuid="FD00061130330000"
  mem=.mutablebuffer~new(copies("00"x,16777216)); keys=.array~new(8192); dc=.array~new(8193); dv=.array~new(8193); do i=1 to 8193; dv[i]=0; end; jumps=0; jumped=0; self~jumping=.true; self~paths=.nil
  do i=1 to 8192; keys[i]=0; end
  cpuid=x2c(cpuid); channels=.nil; trace=.nil; reason=""; odd=.directory~new
  self~paced=.false; self~napFor=0; todbase=0; self~loadTable(isaPath); self~reset

::method reset
  expose r c f ctxs ctxkey prefix dat ecm smask pkey amwp cc pm ia ic stop limit exd skew ctmr ctmrIc ckc itIc extpend tea rv
  r=.array~new(17); do i=1 to 17; r[i]=0; end           /* 17 is always 0: "no register" */
  c=.array~new(16); do i=1 to 16; c[i]=0; end; c[1]=224; c[3]=4294967295; c[15]=3254779904; c[16]=512
  f=.array~new(7); do i=1 to 7; f[i]=copies("00"x,8); end
  prefix=0; dat=0; ecm=0; smask=0; pkey=0; amwp=0; cc=0; pm=0; ia=0; ic=0; stop=0; limit=0; skew=0; ctmr=0; ctmrIc=0; tea=0
  ckc=18446744073709551615; itIc=33333; extpend=.array~new; exd=.directory~new; ctxs=.directory~new; rv=.array~new(8193); ctxkey=""; self~setctx

::method loadTable private
  expose table refused
  use arg path
  table=.array~new(256); refused=.array~new(256)
  s=.stream~new(path); if s~query("exists")=="" then raise syntax 40.900 array("instruction table not found" path)
  do line over s~arrayin
    if line="" | line~left(1)="#" then iterate
    if line~left(1)="!" then do
      parse var line . rest
      do while rest\=""; parse var rest op mn rest; refused[x2d(op)+1]=mn; end
      iterate
    end
    parse var line op "|" mn "|" fmt "|" prep "|" .
    table[x2d(op~strip)+1]=.array~of(op~strip,mn~strip,fmt~strip,prep~strip)
  end

::method absent                                            /* a feature this model does not have: operation exceptions */
  expose table refused dc exd
  use arg list
  do op over list~makearray(" "); table[x2d(op)+1]=.nil; refused[x2d(op)+1]=.nil; end; dc~empty; exd~empty

/* ---- what others see ---- */
::method memory; expose mem; return mem
::method gpr; expose r; use arg i; return r[i+1]
::method setGpr; expose r; use arg i,v; r[i+1]=v
::method cr; expose c; use arg i; return c[i+1]
::method setCr; expose c; use arg i,v; c[i+1]=v; self~setctx
::method fpr; expose f; use arg i; return f[i+1]
::method storageKey; expose keys; use arg a; return keys[a%2048+1]
::method setStorageKey; expose keys; use arg a,v; keys[a%2048+1]=v; self~flush
::method prefix; expose prefix; return prefix
::method waiting; expose amwp; return amwp//4>1
::method now; expose ic skew; return ic+skew
::method load                                              /* put bytes at a real address */
  expose mem
  use arg a,s
  mem~replaceAt(s,a+1,s~length); self~changed(a,s~length)
::method channelStore                                       /* a channel stores: key check, reference and change bits; 0 when protected */
  expose mem keys
  use arg a,s,key
  n=s~length; if n=0 then return 1
  do b=a%2048+1 to (a+n-1)%2048+1; k=keys[b]; if key\=0 then if k%16\=key then return 0; keys[b]=k%8*8+6; end
  mem~replaceAt(s,a+1,n); self~changed(a,n); return 1
::method channelFetch                                       /* a channel fetches; .nil when protected */
  expose mem keys
  use arg a,n,key
  if n=0 then return ""
  do b=a%2048+1 to (a+n-1)%2048+1; k=keys[b]; if key\=0 then if (k%8)//2 then if k%16\=key then return .nil; if \((k%4)//2) then keys[b]=k+4; end
  return mem~substr(a+1,n)
::method state                                              /* everything that decides how the machine goes on, but storage */
  expose r c f keys prefix smask pkey amwp cc pm ia ecm dat ic skew ctmr ctmrIc ckc itIc extpend tea todbase cpuid
  d=.directory~new; d["r"]=r~section(1,16); d["c"]=c; d["f"]=.array~of(f[1],f[3],f[5],f[7]); d["extpend"]=extpend; k=.mutablebuffer~new; do i=1 to 8192; k~append(d2c(keys[i],1)); end; d["keys"]=k~string
  do pair over .array~of("prefix" prefix,"smask" smask,"pkey" pkey,"amwp" amwp,"cc" cc,"pm" pm,"ia" ia,"ecm" ecm,"dat" dat,"ic" ic,"skew" skew,"ctmr" ctmr,"ctmrIc" ctmrIc,"ckc" ckc,"itIc" itIc,"todbase" todbase)
    d[pair~word(1)]=pair~word(2); end
  d["cpuid"]=cpuid; return d
::method restore
  expose r c f keys prefix smask pkey amwp cc pm ia ecm dat ic skew ctmr ctmrIc ckc itIc extpend tea todbase cpuid dc exd limit stop
  use arg d
  do i=1 to 16; r[i]=d["r"][i]+0; c[i]=d["c"][i]+0; end; do i=1 to 4; f[2*i-1]=d["f"][i]; end; do i=1 to 8192; keys[i]=d["keys"]~subchar(i)~c2d; end
  extpend=.array~new; do x over d["extpend"]; extpend~append(x+0); end
  prefix=d["prefix"]+0; smask=d["smask"]+0; pkey=d["pkey"]+0; amwp=d["amwp"]+0; cc=d["cc"]+0; pm=d["pm"]+0; ia=d["ia"]+0; ecm=d["ecm"]+0; dat=d["dat"]+0; ic=d["ic"]+0; skew=d["skew"]+0
  ctmr=d["ctmr"]+0; ctmrIc=d["ctmrIc"]+0; ckc=d["ckc"]+0; itIc=d["itIc"]+0; todbase=d["todbase"]+0; cpuid=d["cpuid"]; dc~empty; exd~empty; limit=ic; stop=ic; self~flush
::method peek; expose mem; use arg a,n; return mem~substr(a+1,n)
::method pswString
  expose ecm smask pkey amwp cc pm ia il
  use arg code=0,at=(ia),ilc=0
  if ecm then return d2c(smask,1)||d2c(pkey*16+amwp,1)||d2c(cc*16+pm,1)||"00"x||d2c(at,4)
  return d2c(smask,1)||d2c(pkey*16+amwp,1)||d2c(code,2)||d2c(ilc*64+cc*16+pm,1)||d2c(at,3)
::method loadPsw
  expose ecm smask pkey amwp cc pm ia dat
  use arg s
  b=s~subchar(2)~c2d; smask=s~subchar(1)~c2d; pkey=b%16; amwp=b//16; ecm=amwp>7
  if ecm then do
    x=s~subchar(3)~c2d; cc=(x%16)//4; pm=x//16; dat=(smask%4)//2
    bad=bitand(s~left(1),"B8"x)\=="00"x | x>63 | s~substr(4,2)\=="0000"x
  end
  else do; x=s~subchar(5)~c2d; cc=(x%16)//4; pm=x//16; dat=0; bad=0; end
  ia=s~right(3)~c2d
  self~setctx
  return bad
::method ilcOf; expose il; return il%2

/* ---- address translation ---- */
::method setctx                                            /* choose the lookaside tables for this key and address space */
  expose ctxs ctxkey ft st pkey dat c cvb stop ic
  if dat then k=c[2]"."c[1]%524288//64"."pkey; else k="R."pkey
  stop=ic                                                  /* masks may have changed: look for interrupts */
  if k==ctxkey then return
  ctxkey=k; t=ctxs[k]
  if t==.nil then do; t=.array~of(.array~new(8193),.array~new(8193)); ctxs[k]=t; end
  ft=t[1]; st=t[2]; cvb=-1
::method uses private; expose rv; use arg b,t,i; x=rv[b]; if x==.nil then rv[b]=.array~of(t,i); else do; x~append(t); x~append(i); end       /* who has this block */
::method forget                                            /* the key of one block has changed: only its entries go */
  expose rv cvb
  use arg b
  x=rv[b]; if x\==.nil then do; do i=1 to x~items by 2; x[i]~remove(x[i+1]); end; rv~remove(b); end; cvb=-1
::method flush
  expose ctxs ctxkey rv
  rv=.array~new(8193)
  ctxs=.directory~new; ctxkey=""; self~setctx
::method real                                              /* virtual to real; -1 and pcode when there is none */
  expose c pcode tea mem dat prefix
  use arg v
  if \dat then return v
  x=c[1]%524288//32                                        /* CR0 bits 8 to 12 */
  select case x%8
    when 1 then ps=2048
    when 2 then ps=4096
    otherwise do; pcode=18; return -1; end
  end
  select case x//4
    when 0 then ss=65536
    when 2 then ss=1048576
    otherwise do; pcode=18; return -1; end
  end
  sx=v%ss; tea=v; len=c[2]%16777216
  if sx%(1048576%ss)>len then do; pcode=16; return -1; end
  a=(c[2]//16777216)%64*64+sx*4
  e=mem~substr(self~absolute(a)+1,4)~c2d
  if e//2 then do; pcode=16; return -1; end
  px=(v//ss)%ps
  if px*16%(ss%ps)>e%268435456 then do; pcode=17; return -1; end
  a=(e//16777216)%8*8+px*2
  p=mem~substr(self~absolute(a)+1,2)~c2d
  if ps=4096 then do; if (p%8)//2 then do; pcode=17; return -1; end; if (p//8)%2\=0 then do; pcode=18; return -1; end; return p%16*4096+v//4096; end
  if (p%4)//2 then do; pcode=17; return -1; end
  return p%8*2048+v//2048
::method absolute
  expose prefix
  use arg a
  a=a//16777216
  if prefix=0 then return a
  if a%4096=0 then return a+prefix
  if a%4096=prefix%4096 then return a//4096
  return a
::method fillFetch                                         /* .nil when the access is not allowed */
  expose ft keys pkey pcode nullify
  use arg ea
  a=self~real(ea); if a<0 then do; nullify=(pcode=16|pcode=17); return .nil; end
  a=self~absolute(a); k=keys[a%2048+1]
  if pkey\=0 then if k%16\=pkey then if (k%8)//2 then do; pcode=4; nullify=0; return .nil; end
  if \((k%4)//2) then keys[a%2048+1]=k+4
  p=a%2048*2048+1; ft[ea%2048+1]=p; self~uses(a%2048+1,ft,ea%2048+1)
  return p
::method fillStore
  expose st keys pkey pcode nullify
  use arg ea
  a=self~real(ea); if a<0 then do; nullify=(pcode=16|pcode=17); return .nil; end
  a=self~absolute(a); k=keys[a%2048+1]
  if pkey\=0 then if k%16\=pkey then do; pcode=4; nullify=0; return .nil; end
  keys[a%2048+1]=k%8*8+6
  p=a%2048*2048+1; st[ea%2048+1]=p; self~uses(a%2048+1,st,ea%2048+1)
  return p
::method f                                                 /* fetch any length from any place, or .nil */
  expose ft mem
  use arg ea,n
  out=""
  do while n>0
    ea=ea//16777216; o=ea//2048; q=ft[ea%2048+1]; if q==.nil then do; q=self~fillFetch(ea); if q==.nil then return .nil; end
    k=min(n,2048-o); out=out||mem~substr(q+o,k); n=n-k; ea=ea+k
  end
  return out
::method s                                                 /* store any length anywhere; 0 when it is not allowed, and then nothing is stored */
  expose st mem dc
  use arg ea,v
  n=v~length; if \self~canStore(ea,n) then return 0
  i=1
  do while n>0
    ea=ea//16777216; o=ea//2048; q=st[ea%2048+1]; k=min(n,2048-o)
    mem~replaceAt(v~substr(i,k),q+o,k); if dc[q%2048+1]\==.nil then self~changed(q+o-1,k)
    i=i+k; n=n-k; ea=ea+k
  end
  return 1
::method canStore
  expose st
  use arg ea,n
  do a=ea%2048 to (ea+n-1)%2048
    v=a//8192; if st[v+1]==.nil then if self~fillStore(v*2048)==.nil then return 0
  end
  return 1
::method changed                                           /* storage was written: forget what was decoded from it */
  expose dc dv
  use arg a,n
  last=a+n-1
  do b=a%2048 to last%2048
    d=dc[b+1]; if d==.nil then iterate
    base=b*2048; lo=max(a-4,base)-base; hi=min(last,base+2047)-base
    if hi-lo>400 then do; d~empty; dv[b+1]=dv[b+1]+1; end
    else do h=lo%2+1 to hi%2+1; if d[h]\==.nil then do; d~remove(h); dv[b+1]=dv[b+1]+1; end; end
  end

/* ---- decoding ---- */
::method decode                                            /* the bytes of one instruction to an entry */
  expose table refused
  use arg s
  n=s~subchar(1)~c2d; t=table[n+1]; len=2; if n>63 then len=4; if n>191 then len=6
  if t==.nil then do
    if refused[n+1]\==.nil then return .array~of("REFUSE",refused[n+1],1,1,1,0,len,0,1,0,s~left(len))
    return .array~of("OPEX","",1,1,1,0,len,0,1,0,s~left(len))
  end
  h=s~c2x; op="OP_"t[1]; r1=x2d(h~subchar(3))+1; r2=x2d(h~subchar(4))+1; bb=x2d(h~subchar(5))+1; if bb=1 then bb=17
  dd=x2d(h~substr(6,3)); i2=x2d(h~substr(3,2))
  if n>31 & n<64 | n>95 & n<128 then                       /* only registers 0, 2, 4 and 6 are floating point registers */
    if r1//2=0 | r1>7 | (n<64 & (r2//2=0 | r2>7)) then return .array~of("SPECX","",1,1,1,0,len,0,1,0,s~left(len))
  select case t[3]
    when "RR" then return .array~of(op,op,r1,r2,17,0,2,i2,17,0,s~left(2))
    when "RX" then do
      x=r2; if x=1 then x=17
      pre=op
      if t[4]="W" then pre="PRE_W"; if t[4]="H" then pre="PRE_H"; if t[4]="A" then pre="PRE_A"; if t[4]="D" then pre="PRE_D"
      return .array~of(pre,op,r1,x,bb,dd,4,i2,17,0,s~left(4))
    end
    when "RS","SI","S" then do
      if n=178 then op="OP_B2"
      return .array~of("PRE_B",op,r1,r2,bb,dd,4,i2,17,0,s~left(4))
    end
    otherwise do
      b2=x2d(h~subchar(9))+1; if b2=1 then b2=17
      if t[3]="SP" then return .array~of(op,op,r1,r2,bb,dd,6,i2,b2,x2d(h~substr(10,3)),s)
      return .array~of(op,op,r1,r2,bb,dd,6,i2+1,b2,x2d(h~substr(10,3)),s)
    end
  end

/* ---- time ---- ten instructions are one microsecond; waiting skips to the next event */
::method tod; expose ic skew todbase; return todbase+((ic+skew)*4096)%10
::method setTodBase; expose todbase; use arg todbase
::method cpuTimer; expose ctmr ctmrIc ic skew; return ctmr-((ic+skew-ctmrIc)*4096)%10

/* ---- the machine runs ---- returns why it stopped: LIMIT WAIT REFUSED */
::method run
  expose mem r c f dc ft st ctxs keys prefix dat ecm smask pkey amwp cc pm ia ic stop limit exd skew ctmr ctmrIc ckc itIc -
         extpend tea pcode nullify cvb il channels trace reason cpuid odd dv jumps jumped jumping paths
  use arg count
  limit=ic+count; stop=ic; cvb=-1; nullify=0; il=0
  signal on syntax name BROKEN
  signal NEXT
BROKEN:
  o=condition("O"); reason="SYNTAX" o~code o~message "line" o~position "at" d2x(ia,6) mem~substr(ia+1,6)~c2x; return "BROKEN"

NEXT:
  if ic>=stop then signal EVENT
NEXT2:
  if ia%2048\=cvb then do
    ia=ia//16777216
    if ia//2 then do; nia=ia; il=0; pcode=6; signal PGM; end
    q=ft[ia%2048+1]
    if q==.nil then do; q=self~fillFetch(ia); if q==.nil then do; nia=ia; il=2; signal PGM; end; end
    cur=dc[q%2048+1]; if cur==.nil then do; cur=.array~new(1025); dc[q%2048+1]=cur; end
    cvb=ia%2048; cbase=q
  end
  o=ia//2048
  d=cur[o%2+1]
  if d==.nil then do
    if o//2 then do; nia=ia; il=0; pcode=6; signal PGM; end
    if o<2043 then do
      d=self~decode(mem~substr(cbase+o,6)); cur[o%2+1]=d
      if paths\==.nil then do; x=paths~find(ia,mem,cbase); if x\==.nil then do; d[14]=dv[cbase%2048+1]; d[15]=d[1]; d[1]=x[1]; end; end       /* a stored operation begins here */
    end
    else do                                                /* it may run into the next block: not kept */
      b=mem~substr(cbase+o,1)~c2d; n=2; if b>63 then n=4; if b>191 then n=6
      h=self~f(ia,n); if h==.nil then do; nia=ia+n; il=n; signal PGM; end
      d=self~decode(h~left(6,"00"x))
    end
  end
  if o//2 then do; nia=ia; il=0; pcode=6; signal PGM; end
  if trace\==.nil then trace~note(ia,d,r,self); else if d[12]\==.nil then if jumping then signal JUMP
STEP:
  ic=ic+1; il=d[7]; nia=ia+il
  signal value d[1]

/* a behaviour is known from here: walk its inputs, and when all are as they were, set the state it ended in (S370Jumps.cls) */
JUMP:
  z=d[12]; best=.nil
  do forever
    k=z[1]
    if k=0 then do; q=ft[z[2]]; if q==.nil then leave; v=mem~substr(q+z[3],z[4]); end
    else if k<17 then v=r[k]
    else if k=99 then do; best=z; z=z[6]; if z==.nil then leave; iterate; end
    else if k=17 then v=cc; else v=pm
    do while z[5]\==v; z=z[7]; if z==.nil then leave; end
    if z==.nil then leave; z=z[6]
  end
  if best==.nil then signal STEP
  if ic+best[2]>stop then signal STEP                      /* something may happen before its end */
  b=best[8]; do i=1 to b~items by 3; q=b[i+1]; if ft[b[i]]\==q then signal STEP; if dv[q%2048+1]\==b[i+2] then signal STEP; end
  w=best[5]; n=w~items; do i=1 to n by 4; if st[w[i]]==.nil then signal STEP; end
  do i=1 to n by 4; q=st[w[i]]; mem~replaceAt(w[i+3],q+w[i+1],w[i+2]); if dc[q%2048+1]\==.nil then self~changed(q+w[i+1]-1,w[i+2]); end
  b=best[4]; do i=1 to b~items by 2; r[b[i]]=b[i+1]; end
  if best[7]>=0 then cc=best[7]; ia=best[3]; ic=ic+best[2]; jumps=jumps+1; jumped=jumped+best[2]; signal NEXT

/* operand preparation */
PRE_A: ea=(r[d[4]]+r[d[5]]+d[6])//16777216; signal value d[2]
PRE_B: ea=(r[d[5]]+d[6])//16777216; signal value d[2]
PRE_W:
  ea=(r[d[4]]+r[d[5]]+d[6])//16777216; o=ea//2048; q=ft[ea%2048+1]
  if o<2045 then if q\==.nil then do; w=mem~substr(q+o,4); signal value d[2]; end
  w=self~f(ea,4); if w==.nil then signal PGM; signal value d[2]
PRE_H:
  ea=(r[d[4]]+r[d[5]]+d[6])//16777216; o=ea//2048; q=ft[ea%2048+1]
  if o<2047 then if q\==.nil then do; w=mem~substr(q+o,2)~c2d(2); signal value d[2]; end
  w=self~f(ea,2); if w==.nil then signal PGM; w=w~c2d(2); signal value d[2]
PRE_D:
  ea=(r[d[4]]+r[d[5]]+d[6])//16777216; w=self~f(ea,8); if w==.nil then signal PGM; signal value d[2]
/* the two ways out of a store: v goes to ea */
STORE:
  o=ea//2048; q=st[ea%2048+1]; n=v~length
  if q\==.nil then if o+n<2049 then do
    mem~replaceAt(v,q+o,n); if dc[q%2048+1]\==.nil then self~changed(q+o-1,n)
    ia=nia; signal NEXT
  end
  if \self~s(ea,v) then signal PGM
DONE: ia=nia; signal NEXT

/* branches */
OP_07:
  if d[4]=1 then signal DONE
  if bitand(d2c(d[3]-1,1),d2c(8%(2**cc),1))\=="00"x then do; ia=r[d[4]]//16777216; signal NEXT; end
  ia=nia; signal NEXT
OP_47:
  if cc=0 then t=(d[3]-1)%8; else if cc=1 then t=(d[3]-1)%4//2; else if cc=2 then t=(d[3]-1)%2//2; else t=(d[3]-1)//2
  if t then ia=(r[d[4]]+r[d[5]]+d[6])//16777216; else ia=nia
  signal NEXT
OP_05:
  t=r[d[4]]//16777216; r[d[3]]=(il%2)*1073741824+cc*268435456+pm*16777216+nia
  if d[4]\=1 then ia=t; else ia=nia
  signal NEXT
OP_45: r[d[3]]=(il%2)*1073741824+cc*268435456+pm*16777216+nia; ia=ea; signal NEXT
OP_0D: t=r[d[4]]//16777216; r[d[3]]=nia; if d[4]\=1 then ia=t; else ia=nia; signal NEXT
OP_4D: r[d[3]]=nia; ia=ea; signal NEXT
OP_06:
  t=r[d[4]]//16777216; x=r[d[3]]-1; if x<0 then x=4294967295; r[d[3]]=x
  if x\=0 then if d[4]\=1 then do; ia=t; signal NEXT; end
  ia=nia; signal NEXT
OP_46: x=r[d[3]]-1; if x<0 then x=4294967295; r[d[3]]=x; if x\=0 then ia=ea; else ia=nia; signal NEXT
OP_86: OP_87:
  x=r[d[3]]; if x>2147483647 then x=x-4294967296
  y=r[d[4]]; if y>2147483647 then y=y-4294967296
  k=d[4]; if k//2 then k=k+1; z=r[k]; if z>2147483647 then z=z-4294967296
  x=x+y; if x>2147483647 then x=x-4294967296; if x<-2147483648 then x=x+4294967296
  t=x>z; if d[2]=="OP_87" then t=\t
  if x<0 then x=x+4294967296; r[d[3]]=x; if t then ia=ea; else ia=nia; signal NEXT

/* loads, stores */
OP_18: r[d[3]]=r[d[4]]; ia=nia; signal NEXT
OP_58: r[d[3]]=w~c2d; ia=nia; signal NEXT
OP_48: if w<0 then w=w+4294967296; r[d[3]]=w; ia=nia; signal NEXT
OP_41: r[d[3]]=ea; ia=nia; signal NEXT
OP_50: v=d2c(r[d[3]],4); signal STORE
OP_40: v=d2c(r[d[3]],2); signal STORE
OP_42: v=d2c(r[d[3]],1); signal STORE
OP_43: w=self~f(ea,1); if w==.nil then signal PGM; r[d[3]]=r[d[3]]%256*256+w~c2d; signal DONE
OP_92: v=d2c(d[8],1); signal STORE
OP_12: x=r[d[4]]; r[d[3]]=x; if x=0 then cc=0; else if x>2147483647 then cc=1; else cc=2; signal DONE
OP_10:
  x=r[d[4]]; if x=2147483648 then do; r[d[3]]=x; cc=3; signal OVF; end
  if x>2147483647 then x=4294967296-x; r[d[3]]=x; cc=(x\=0)*2; signal DONE
OP_11: x=r[d[4]]; if x\=0 then if x<2147483648 then x=4294967296-x; r[d[3]]=x; cc=(x\=0); signal DONE
OP_13:
  x=r[d[4]]; if x=2147483648 then do; r[d[3]]=x; cc=3; signal OVF; end
  if x\=0 then x=4294967296-x; r[d[3]]=x; if x=0 then cc=0; else if x>2147483647 then cc=1; else cc=2; signal DONE
OP_98:
  n=(d[4]-d[3]+16)//16+1; w=self~f(ea,n*4); if w==.nil then signal PGM
  k=d[3]; do i=1 to n*4 by 4; r[k]=w~substr(i,4)~c2d; k=k+1; if k>16 then k=1; end; signal DONE
OP_90:
  n=(d[4]-d[3]+16)//16+1; v=""; k=d[3]; do n; v=v||d2c(r[k],4); k=k+1; if k>16 then k=1; end; signal STORE
OP_BF: OP_BE: OP_BD:
  b=x2b(d2x(d[4]-1,1)); n=b~countstr("1"); x=d2c(r[d[3]],4)
  if d[2]=="OP_BE" then do
    if n=0 then signal DONE; v=""; do i=1 to 4; if b~subchar(i) then v=v||x~subchar(i); end; signal STORE
  end
  if n=0 then do; if self~f(ea,1)==.nil then signal PGM; cc=0; signal DONE; end
  w=self~f(ea,n); if w==.nil then signal PGM
  if d[2]=="OP_BD" then do
    v=""; do i=1 to 4; if b~subchar(i) then v=v||x~subchar(i); end
    if v==w then cc=0; else if v<<w then cc=1; else cc=2; signal DONE
  end
  k=0; do i=1 to 4; if b~subchar(i) then do; k=k+1; x=x~overlay(w~subchar(k),i); end; end
  r[d[3]]=x~c2d; if w==copies("00"x,n) then cc=0; else if w~subchar(1)>>="80"x then cc=1; else cc=2; signal DONE

/* binary arithmetic */
OP_1A: x=r[d[3]]; y=r[d[4]]; signal ADDXY
OP_5A: x=r[d[3]]; y=w~c2d; signal ADDXY
OP_4A: x=r[d[3]]; y=w; if y<0 then y=y+4294967296
ADDXY:
  if x>2147483647 then x=x-4294967296; if y>2147483647 then y=y-4294967296; x=x+y
SETX:
  if x>2147483647 then do; r[d[3]]=x-4294967296+(x-4294967296<0)*4294967296; cc=3; signal OVF; end
  if x<-2147483648 then do; r[d[3]]=x+4294967296; cc=3; signal OVF; end
  if x=0 then do; cc=0; r[d[3]]=0; end; else if x<0 then do; cc=1; r[d[3]]=x+4294967296; end; else do; cc=2; r[d[3]]=x; end
  ia=nia; signal NEXT
OVF: if pm>7 then do; pcode=8; signal PGM; end; signal DONE
OP_1B: x=r[d[3]]; y=r[d[4]]; signal SUBXY
OP_5B: x=r[d[3]]; y=w~c2d; signal SUBXY
OP_4B: x=r[d[3]]; y=w; if y<0 then y=y+4294967296
SUBXY: if x>2147483647 then x=x-4294967296; if y>2147483647 then y=y-4294967296; x=x-y; signal SETX
OP_1E: y=r[d[4]]; signal ADDL
OP_5E: y=w~c2d
ADDL: x=r[d[3]]+y; if x>4294967295 then do; x=x-4294967296; cc=2+(x\=0); end; else cc=(x\=0); r[d[3]]=x; signal DONE
OP_1F: y=r[d[4]]; signal SUBL
OP_5F: y=w~c2d
SUBL: x=r[d[3]]-y; if x<0 then do; x=x+4294967296; cc=1; end; else cc=2+(x\=0); r[d[3]]=x; signal DONE
OP_19: x=r[d[3]]; y=r[d[4]]; if y>2147483647 then y=y-4294967296; signal CMPXY
OP_59: x=r[d[3]]; y=w~c2d(4); signal CMPXY
OP_49: x=r[d[3]]; y=w
CMPXY: if x>2147483647 then x=x-4294967296; if x=y then cc=0; else if x<y then cc=1; else cc=2; ia=nia; signal NEXT
OP_15: y=r[d[4]]; signal CMPL
OP_55: y=w~c2d
CMPL: x=r[d[3]]; if x=y then cc=0; else if x<y then cc=1; else cc=2; ia=nia; signal NEXT
OP_1C: y=r[d[4]]; if y>2147483647 then y=y-4294967296; signal MULT
OP_5C: y=w~c2d(4)
MULT:
  k=d[3]; if k//2=0 then do; pcode=6; signal PGM; end
  x=r[k+1]; if x>2147483647 then x=x-4294967296; x=x*y; if x<0 then x=x+18446744073709551616
  r[k]=x%4294967296; r[k+1]=x//4294967296; signal DONE
OP_4C: x=r[d[3]]; if x>2147483647 then x=x-4294967296; x=(x*w)//4294967296; if x<0 then x=x+4294967296; r[d[3]]=x; signal DONE
OP_1D: y=r[d[4]]; if y>2147483647 then y=y-4294967296; signal DIVD
OP_5D: y=w~c2d(4)
DIVD:
  k=d[3]; if k//2=0 then do; pcode=6; signal PGM; end
  x=r[k]*4294967296+r[k+1]; if x>9223372036854775807 then x=x-18446744073709551616
  if y=0 then do; pcode=9; signal PGM; end
  t=x%y; z=x//y; if t>2147483647|t<-2147483648 then do; pcode=9; signal PGM; end
  if t<0 then t=t+4294967296; if z<0 then z=z+4294967296; r[k]=z; r[k+1]=t; signal DONE

/* logic */
OP_14: w=d2c(r[d[4]],4)
OP_54: x=bitand(d2c(r[d[3]],4),w)~c2d; r[d[3]]=x; cc=(x\=0); signal DONE
OP_16: w=d2c(r[d[4]],4)
OP_56: x=bitor(d2c(r[d[3]],4),w)~c2d; r[d[3]]=x; cc=(x\=0); signal DONE
OP_17: if d[3]=d[4] then do; r[d[3]]=0; cc=0; signal DONE; end; w=d2c(r[d[4]],4)
OP_57: x=bitxor(d2c(r[d[3]],4),w)~c2d; r[d[3]]=x; cc=(x\=0); signal DONE
OP_91:
  w=self~f(ea,1); if w==.nil then signal PGM; m=d2c(d[8],1); x=bitand(w,m)
  if x=="00"x then cc=0; else if x==m then cc=3; else cc=1; signal DONE
OP_95: w=self~f(ea,1); if w==.nil then signal PGM; x=w~c2d; y=d[8]; if x=y then cc=0; else if x<y then cc=1; else cc=2; signal DONE
OP_94: w=self~f(ea,1); if w==.nil then signal PGM; v=bitand(w,d2c(d[8],1)); signal SILOG
OP_96: w=self~f(ea,1); if w==.nil then signal PGM; v=bitor(w,d2c(d[8],1)); signal SILOG
OP_97: w=self~f(ea,1); if w==.nil then signal PGM; v=bitxor(w,d2c(d[8],1))
SILOG: if \self~s(ea,v) then signal PGM; cc=(v\=="00"x); signal DONE
OP_93: w=self~f(ea,1); if w==.nil then signal PGM; if \self~s(ea,"FF"x) then signal PGM; cc=(w>>="80"x); signal DONE

/* shifts */
OP_88: k=ea//64; r[d[3]]=r[d[3]]%(2**k); signal DONE
OP_89: k=ea//64; if k>31 then r[d[3]]=0; else r[d[3]]=(r[d[3]]*2**k)//4294967296; signal DONE
OP_8A:
  k=ea//64; x=r[d[3]]
  if x>2147483647 then do; x=x-4294967296; if k>31 then x=-1; else x=-((-x-1)%(2**k))-1; end; else if k>31 then x=0; else x=x%(2**k)
  signal SETX
OP_8B: k=ea//64; m=2147483648; x=r[d[3]]
  numeric digits 40                                        /* left, arithmetic: the sign stays, a lost bit is an overflow */
  s=x%m; y=x//m; t=y*2**k; z=t//m; if s then lost=(t%m)\=(2**k-1); else lost=(t%m)\=0
  x=s*m+z; numeric digits 20; if lost then cc=3; else if s then cc=1; else cc=(x\=0)*2
  r[d[3]]=x
  if lost then signal OVF; signal DONE
OP_8C: OP_8D: OP_8E: OP_8F:
  k=d[3]; if k//2=0 then do; pcode=6; signal PGM; end
  x=r[k]*4294967296+r[k+1]; n=ea//64
  numeric digits 40
  select case d[2]
    when "OP_8C" then x=x%(2**n)
    when "OP_8D" then x=(x*2**n)//18446744073709551616
    when "OP_8E" then do
      if x>9223372036854775807 then do; x=x-18446744073709551616; x=-((-x-1)%(2**n))-1; end; else x=x%(2**n)
      if x=0 then cc=0; else if x<0 then do; cc=1; x=x+18446744073709551616; end; else cc=2
    end
    otherwise do
      m=9223372036854775808; s=x%m; t=(x//m)*2**n; x=s*m+t//m; if s then lost=(t%m)\=(2**n-1); else lost=(t%m)\=0
      if lost then cc=3; else if s then cc=1; else cc=(x\=0)*2
      r[k]=x%4294967296; r[k+1]=x//4294967296; numeric digits 20; if lost then signal OVF; signal DONE
    end
  end
  r[k]=x%4294967296; r[k+1]=x//4294967296; numeric digits 20; signal DONE

/* storage to storage */
OP_D2:
  n=d[8]; ea=(r[d[5]]+d[6])//16777216; eb=(r[d[9]]+d[10])//16777216
  o=eb//2048; q=ft[eb%2048+1]
  if q\==.nil then if o+n<2049 then do; v=mem~substr(q+o,n); signal MVC2; end
  v=self~f(eb,n); if v==.nil then signal PGM
MVC2:
  k=ea-eb; if k>0 then if k<n then v=copies(v~left(k),n%k+1)~left(n)   /* it runs over its own result */
  signal STORE
OP_D5:
  n=d[8]; ea=(r[d[5]]+d[6])//16777216; eb=(r[d[9]]+d[10])//16777216
  v=self~f(ea,n); if v==.nil then signal PGM; w=self~f(eb,n); if w==.nil then signal PGM
  if v==w then cc=0; else if v<<w then cc=1; else cc=2; signal DONE
OP_D4: OP_D6: OP_D7: OP_D1: OP_D3:
  n=d[8]; ea=(r[d[5]]+d[6])//16777216; eb=(r[d[9]]+d[10])//16777216
  v=self~f(ea,n); if v==.nil then signal PGM; w=self~f(eb,n); if w==.nil then signal PGM
  k=ea-eb; if k>0 & k<n then do                            /* byte after byte, where the operands overlap */
    all=w~left(k)||v; do i=1 to n; all=all~overlay(self~logic(d[2],v~subchar(i),all~subchar(i)),k+i); end; v=all~substr(k+1,n)
  end
  else v=self~logic(d[2],v,w)
  if \self~s(ea,v) then signal PGM
  if d[2]\=="OP_D1" then if d[2]\=="OP_D3" then cc=(v\==copies("00"x,n)); signal DONE
OP_E8:
  n=d[8]; ea=(r[d[5]]+d[6])//16777216; eb=(r[d[9]]+d[10]-n+1+16777216)//16777216
  v=self~f(eb,n); if v==.nil then signal PGM; v=v~reverse; signal STORE
OP_E5:                                                     /* TPROT, the only one of this family here */
  if d[8]\=2 then do; d[2]="E5"d2x(d[8]-1,2); signal OPEX; end
  if amwp//2 then do; pcode=2; signal PGM; end
  ea=(r[d[5]]+d[6])//16777216; k=(r[d[9]]+d[10])%16//16; x=self~real(ea); if x<0 then do; cc=3; signal DONE; end
  z=keys[self~absolute(x)%2048+1]; if k=0 | z%16=k then cc=0; else cc=1+(z%8)//2; signal DONE
OP_DC:
  n=d[8]; ea=(r[d[5]]+d[6])//16777216; eb=(r[d[9]]+d[10])//16777216
  v=self~f(ea,n); if v==.nil then signal PGM; w=self~f(eb,256); if w==.nil then signal PGM
  k=(eb-ea+16777216)//16777216; if k<n | k>16777216-256 then do   /* the table lies in what is being translated: byte after byte */
    do i=1 to n; b=self~f(eb+v~subchar(i)~c2d,1); if b==.nil then signal PGM; if \self~s(ea+i-1,b) then signal PGM; end
    signal DONE
  end
  v=v~translate(w); signal STORE
OP_DD:
  n=d[8]; ea=(r[d[5]]+d[6])//16777216; eb=(r[d[9]]+d[10])//16777216
  v=self~f(ea,n); if v==.nil then signal PGM; w=self~f(eb,256); if w==.nil then signal PGM
  k=v~translate(w)~verify("00"x); if k=0 then do; cc=0; signal DONE; end
  t=v~translate(w)~subchar(k)~c2d; r[2]=r[2]%16777216*16777216+(ea+k-1)//16777216; r[3]=r[3]%256*256+t; cc=1+(k=n); signal DONE
OP_0E:
  a=d[3]; b=d[4]; if a//2=0 | b//2=0 then do; pcode=6; signal PGM; end
  x=r[a]//16777216; y=r[b]//16777216; n=r[a+1]//16777216; k=r[b+1]//16777216; t=d2c(r[b+1]%16777216,1)
  if n=k then z=0; else if n<k then z=1; else z=2
  j=min(n,k); if j>1 then if x>y & x<y+j then z=3
  if z\=3 then do while n>0
    j=min(n,2048-x//2048); if k>0 then j=min(j,k,2048-y//2048)
    if k>0 then do; v=self~f(y,j); if v==.nil then signal PGM; end; else v=copies(t,j)
    if \self~s(x,v) then signal PGM
    x=(x+j)//16777216; n=n-j; if k>0 then do; y=(y+j)//16777216; k=k-j; end
    r[a]=x; r[b]=y; r[a+1]=r[a+1]%16777216*16777216+n; r[b+1]=r[b+1]%16777216*16777216+k
  end
  r[a]=x; r[b]=y; cc=z; signal DONE
OP_0F:
  a=d[3]; b=d[4]; if a//2=0 | b//2=0 then do; pcode=6; signal PGM; end
  x=r[a]//16777216; y=r[b]//16777216; n=r[a+1]//16777216; k=r[b+1]//16777216; t=d2c(r[b+1]%16777216,1); cc=0
  do while n>0 | k>0
    j=2048; if n>0 then j=min(j,n,2048-x//2048); if k>0 then j=min(j,k,2048-y//2048)
    if n>0 then do; v=self~f(x,j); if v==.nil then signal PGM; end; else v=copies(t,j)
    if k>0 then do; w=self~f(y,j); if w==.nil then signal PGM; end; else w=copies(t,j)
    if v\==w then do; m=v~compare(w,"00"x); if v~subchar(m)<<w~subchar(m) then cc=1; else cc=2; j=m-1; end
    if n>0 then do; x=(x+j)//16777216; n=n-j; end; if k>0 then do; y=(y+j)//16777216; k=k-j; end
    r[a]=x; r[b]=y; r[a+1]=r[a+1]%16777216*16777216+n; r[b+1]=r[b+1]%16777216*16777216+k
    if cc\=0 then leave
  end
  signal DONE

/* decimal */
OP_4E:
  x=r[d[3]]; s="C"; if x>2147483647 then do; x=4294967296-x; s="D"; end; v=x2c(right(x,15,0)||s); signal STORE
OP_4F:
  h=w~c2x; s=h~right(1); h=h~left(15); if \h~datatype("W") | s~datatype("W") then do; pcode=7; signal PGM; end
  x=h+0; if s="B"|s="D" then x=-x
  if x>2147483647|x<-2147483648 then do; pcode=9; y=x//4294967296; if y<0 then y=y+4294967296; r[d[3]]=y; signal PGM; end
  if x<0 then x=x+4294967296; r[d[3]]=x; signal DONE
OP_F0: OP_F1: OP_F2: OP_F3: OP_F8: OP_F9: OP_FA: OP_FB: OP_FC: OP_FD:
  n=d[3]; k=d[4]; ea=(r[d[5]]+d[6])//16777216; eb=(r[d[9]]+d[10])//16777216; op=d[2]
  if op=="OP_F0" then do; k=0; w=""; end
  else do; w=self~f(eb,k); if w==.nil then signal PGM; end
  v=self~f(ea,n); if v==.nil then signal PGM
  t=self~decimal(op,v,w,n,k,eb,d[4]-1)                     /* bytes, condition code or -1, program code or 0 */
  if t[3]\=0 then if t[1]=="" then do; pcode=t[3]; signal PGM; end
  if t[1]\=="" then if \self~s(ea,t[1]) then signal PGM
  if t[2]>=0 then cc=t[2]
  if t[3]\=0 then do; pcode=t[3]; signal PGM; end; signal DONE
OP_DE: OP_DF:
  n=d[8]; ea=(r[d[5]]+d[6])//16777216; eb=(r[d[9]]+d[10])//16777216
  v=self~f(ea,n); if v==.nil then signal PGM
  fill=v~subchar(1); sig=0; h=""; j=0; z=0; mark=0; bad=0
  do i=1 to n
    x=v~subchar(i)
    if x=="20"x | x=="21"x then do
      j=j+1; if j>h~length then do; w=self~f(eb+h~length%2,1); if w==.nil then signal PGM; h=h||w~c2x; end; g=h~subchar(j); if \g~datatype("W") then do; bad=1; leave; end
      was=sig; if g\=0 then do; z=1; if \sig then mark=ea+i-1; sig=1; end
      if sig then y=d2c(240+g,1); else y=fill
      if x=="21"x then sig=1
      if j//2 then do; s=h~subchar(j+1); if \s~datatype("W") then do; j=j+1; if s\="B"&s\="D" then sig=0; end; end
      v=v~overlay(y,i)
    end
    else if x=="22"x then do; v=v~overlay(fill,i); sig=0; z=0; end
    else if \sig then v=v~overlay(fill,i)
  end
  if bad then do; pcode=7; signal PGM; end
  if \self~s(ea,v) then signal PGM
  if z=0 then cc=0; else cc=2-sig
  if d[2]=="OP_DF" then if mark\=0 then r[2]=r[2]%16777216*16777216+mark//16777216
  signal DONE

/* floating point: hexadecimal, in S370Float.cls */
OP_24: OP_25: OP_26: OP_27: OP_29: OP_2A: OP_2B: OP_2C: OP_2D: OP_2E: OP_2F: OP_34: OP_35: OP_36: OP_37: OP_39: OP_3A: OP_3B: OP_3C: OP_3D: OP_3E: OP_3F:
OP_67: OP_69: OP_6A: OP_6B: OP_6C: OP_6D: OP_6E: OP_6F: OP_79: OP_7A: OP_7B: OP_7C: OP_7D: OP_7E: OP_7F:
  op=d[2]~right(2); if op<<"40" then do; k=d[4]; if k>7 | k//2=0 then do; pcode=6; signal PGM; end; w=f[k]; end; else k=1
  if d[3]>7 | d[3]//2=0 then do; pcode=6; signal PGM; end
  b=""; if wordpos(op,"25 26 36 37")>0 then do; if k//4\=1 then do; pcode=6; signal PGM; end; b=f[k+2]; end
  if wordpos(op,"26 27 36 37 67")>0 then if d[3]//4\=1 then do; pcode=6; signal PGM; end
  a2=""; if wordpos(op,"26 36 37")>0 then a2=f[d[3]+2]
  t=.S370Float~do(op,f[d[3]]||a2,w||b,pm)                  /* bytes or "", condition code or -1, program code or 0 */
  if t[1]~length=16 then do; f[d[3]]=t[1]~left(8); f[d[3]+2]=t[1]~right(8); end; else if t[1]\=="" then f[d[3]]=t[1]||f[d[3]]~substr(t[1]~length+1)
  if t[2]>=0 then cc=t[2]; if t[3]\=0 then do; pcode=t[3]; signal PGM; end; signal DONE
OP_28: f[d[3]]=f[d[4]]; signal DONE
OP_38: f[d[3]]=f[d[4]]~left(4)||f[d[3]]~right(4); signal DONE
OP_68: f[d[3]]=w; signal DONE
OP_78: f[d[3]]=w||f[d[3]]~right(4); signal DONE
OP_60: v=f[d[3]]; signal STORE
OP_70: v=f[d[3]]~left(4); signal STORE
OP_20: OP_21: OP_22: OP_23: OP_30: OP_31: OP_32: OP_33:
  n=8; if d[2]~subchar(4)="3" then n=4; x=f[d[4]]~left(n); s=x~subchar(1)>>="80"x
  select case d[2]~right(1); when 0 then s=0; when 1 then s=1; when 2 then nop; otherwise s=\s; end
  h=bitand(x~subchar(1),"7F"x); if s then h=bitor(h,"80"x); x=x~overlay(h,1); f[d[3]]=x||f[d[3]]~substr(n+1)
  if x~substr(2)==copies("00"x,n-1) then cc=0; else cc=2-s; signal DONE

/* control */
OP_0A: r1=d2c(d[8],1); ia=nia
  if ecm then mem~replaceAt("00"x||d2c(il,1)||"00"x||r1,self~absolute(136)+1,4)
  self~swapPsw(32,96,d[8],nia,il%2); signal NEXT
OP_04: x=r[d[3]]%16777216; cc=(x%16)//4; pm=x//16; signal DONE
OP_44:
  if ea//2 then do; pcode=6; signal PGM; end
  w=self~f(ea,6); if w==.nil then do; w=self~f(ea,2); if w==.nil then signal PGM; if w~subchar(1)>>="40"x then signal PGM; w=w||"00000000"x; end
  if w~subchar(1)=="44"x then do; pcode=3; signal PGM; end
  if d[3]\=1 then w=w~overlay(bitor(w~subchar(2),d2c(r[d[3]],1)),2)
  d=exd[w]; if d==.nil then do; d=self~decode(w); if exd~items>5000 then exd=.directory~new; exd[w]=d; end
  signal value d[1]
OP_80: OP_82: OP_AC: OP_AD: OP_08: OP_09: OP_B6: OP_B7: OP_B1: OP_AE: OP_9C: OP_9D: OP_9E: OP_9F: OP_B2:
  if amwp//2 then if d[2]\=="OP_B2" | (d[8]\=5 & d[8]\=34) then do; pcode=2; signal PGM; end      /* STCK and IPM are for everybody */
  if d[2]=="OP_82" then do
    if ea//8\=0 then do; pcode=6; signal PGM; end
    w=self~f(ea,8); if w==.nil then signal PGM
    if self~loadPsw(w) then do; nia=ia; il=0; pcode=6; signal PGM; end
    signal NEXT
  end
  t=self~control(d,ea,nia)
  if t=1 then signal DONE
  if t=2 then signal REFUSE
  signal PGM
OP_BA:
  if ea//4\=0 then do; pcode=6; signal PGM; end
  w=self~f(ea,4); if w==.nil then signal PGM
  if w~c2d=r[d[3]] then do; if \self~s(ea,d2c(r[d[4]],4)) then signal PGM; cc=0; end; else do; r[d[3]]=w~c2d; cc=1; end; signal DONE
OP_BB:
  if ea//8\=0 | d[3]//2=0 | d[4]//2=0 then do; pcode=6; signal PGM; end
  w=self~f(ea,8); if w==.nil then signal PGM
  if w==d2c(r[d[3]],4)||d2c(r[d[3]+1],4) then do; if \self~s(ea,d2c(r[d[4]],4)||d2c(r[d[4]+1],4)) then signal PGM; cc=0; end
  else do; r[d[3]]=w~left(4)~c2d; r[d[3]+1]=w~right(4)~c2d; cc=1; end; signal DONE
OP_AF:
  if d[8]>15 then do; pcode=6; signal PGM; end
  if \((c[9]%(2**(15-d[8])))//2) then signal DONE
  mem~replaceAt("00"x||d2c(d[8],1),self~absolute(148)+1,2); mem~replaceAt("00"x||d2c(ea,3),self~absolute(156)+1,4); pcode=64; signal PGM

/* the ends that are not DONE */
SPECX: pcode=6; signal PGM
OPEX:
  k=d[11]~left(2)~c2x "at" d2x(ia,6); if odd[k]==.nil then odd[k]=1; else odd[k]=odd[k]+1; pcode=1; signal PGM
REFUSE:
  ic=ic-1; reason=d[2] d[11]~c2x "at" d2x(ia,6); return "REFUSED"
PGM:
  if nullify then at=ia; else at=nia
  if ecm then do
    mem~replaceAt("00"x||d2c(il,1)||d2c(pcode,2),self~absolute(140)+1,4)
    if pcode>15 & pcode<19 then mem~replaceAt(d2c(tea,4),self~absolute(144)+1,4)
  end
  if trace\==.nil then trace~interrupt("PGM",pcode,ia,self)
  self~swapPsw(40,104,pcode,at,il%2); nullify=0; signal NEXT

/* what the stored operations of S370Paths.cls share: B_FIRST and B_LATE have taken the count back, B_STEP has not */
B_FIRST: B_LATE: ic=ic+1
B_STEP: signal value d[15]

EVENT:
  if ic>=limit then return "LIMIT"
  t=self~event; if t\=="" then return t
  signal NEXT2

/* old PSW out, new PSW in */
::method swapPsw
  expose mem
  use arg old,new,code,at,ilc
  mem~replaceAt(self~pswString(code,at,ilc),self~absolute(old)+1,8); self~changed(self~absolute(old),8)
  return self~loadPsw(mem~substr(self~absolute(new)+1,8))

/* interrupts, timers and channel work; sets the next moment to look */
::method event
  expose ic skew stop limit amwp smask ecm c channels extpend ctmr ctmrIc ckc itIc mem ia trace
  do forever
    now=ic+skew; if trace\==.nil then if trace~hasMethod("EVENT") then trace~event
    channels~advance(now,self)
    if now>=itIc then do                                   /* the interval timer at location 80, 300 times a second */
      n=(now-itIc)%33333+1; a=self~absolute(80); x=mem~substr(a+1,4)~c2d(4); y=x-256*n; if y<-2147483648 then y=y+4294967296
      mem~replaceAt(d2c(y,4),a+1,4); itIc=itIc+33333*n; if x>=0 & y<0 then if \extpend~hasItem(128) then extpend~append(128)
    end
    if smask//2 then do                                    /* external */
      code=-1; y=c[1]
      if extpend~items>0 then do                           /* signals from a processor, which is this one */
        if extpend~hasItem(4609) then if (y%16384)//2 then do; code=4609; extpend~removeItem(4609); end
        if code<0 then if extpend~hasItem(4610) then if (y%8192)//2 then do; code=4610; extpend~removeItem(4610); end
      end
      if code<0 then if (y%2048)//2 then if self~tod>ckc then code=4100
      if code<0 then if (y%1024)//2 then if self~cpuTimer<0 then code=4101
      if code<0 then if extpend~hasItem(128) then if (y%128)//2 then do; code=128; extpend~removeItem(128); end
      if code<0 then if extpend~hasItem(64) then if (y%64)//2 then do; code=64; extpend~removeItem(64); end
      if code>=0 then do
        if ecm then mem~replaceAt("0000"x||d2c(code,2),self~absolute(132)+1,4)
        if trace\==.nil then trace~interrupt("EXT",code,ia,self)
        self~swapPsw(24,88,code,ia,0); iterate
      end
    end
    dev=channels~pending(ecm,smask,c[3])                   /* input and output */
    if dev>=0 then do
      a=self~absolute(64); mem~replaceAt(channels~take(dev),a+1,8)
      if ecm then mem~replaceAt("0000"x||d2c(dev,2),self~absolute(184)+1,4)
      if trace\==.nil then trace~interrupt("IO",dev,ia,self)
      self~swapPsw(56,120,dev,ia,0); iterate
    end
    next=min(itIc,channels~nextDue)                        /* when to look again */
    if smask//2 then do
      if (c[1]%2048)//2 then if ckc<18446744073709551615 then next=min(next,max(now+1,now+((ckc-self~tod)*10)%4096+1))
      if (c[1]%1024)//2 then next=min(next,max(now+1,now+(self~cpuTimer*10)%4096+1))
    end
    if amwp//4>1 then do                                   /* waiting: straight to what can interrupt */
      if smask//4=0 & (ecm | smask=0) then return "WAIT"
      if \(smask//2 & (c[1]%128)//2) then do; if next=itIc then next=999999999999999999; next=min(next,channels~nextDue); end
      if smask//2 then do
        if (c[1]%2048)//2 then if ckc<18446744073709551615 then next=min(next,max(now+1,now+((ckc-self~tod)*10)%4096+1))
        if (c[1]%1024)//2 then next=min(next,max(now+1,now+(self~cpuTimer*10)%4096+1))
      end
      if next-now>600000000 then if \channels~busy then return "IDLE"        /* nothing for a minute: ask the operator */
      if self~paced then if next-now>50000 then do; self~napFor=next-now; return "NAP"; end      /* let the clock on the wall catch up */
      skew=skew+next-now; iterate
    end
    stop=min(limit,next-skew); if stop<=ic then stop=ic+1
    return ""
  end
/* privileged instructions: 1 done, 0 program interruption, 2 refused */
::method control
  expose mem r c keys prefix ecm smask pkey amwp cc pm ic pcode tea ctmr ctmrIc ckc skew channels cpuid dat todbase nullify cvb
  use arg d,ea,nia
  op=d[2]~right(2); a=d[3]; b=d[4]
  select case op
    when "80" then do; w=self~f(ea,1); if w==.nil then return 0; return self~newMask(w~c2d); end
    when "AC","AD" then do
      if \self~s(ea,d2c(smask,1)) then return 0
      if op="AC" then x=bitand(d2c(smask,1),d2c(d[8],1)); else x=bitor(d2c(smask,1),d2c(d[8],1)); return self~newMask(x~c2d)
    end
    when "08" then do
      if r[b]//16\=0 then do; pcode=6; return 0; end
      x=self~absolute(r[b]//16777216)%2048+1; keys[x]=(r[a]//256)%2*2; self~forget(x); return 1
    end
    when "09" then do
      if r[b]//16\=0 then do; pcode=6; return 0; end
      k=keys[self~absolute(r[b]//16777216)%2048+1]; if \ecm then k=k%8*8; r[a]=r[a]%256*256+k; return 1
    end
    when "B7" then do
      if ea//4\=0 then do; pcode=6; return 0; end
      n=(b-a+16)//16+1; w=self~f(ea,n*4); if w==.nil then return 0
      k=a; do i=1 to n*4 by 4; c[k]=w~substr(i,4)~c2d; k=k+1; if k>16 then k=1; end; self~setctx; return 1
    end
    when "B6" then do
      if ea//4\=0 then do; pcode=6; return 0; end
      n=(b-a+16)//16+1; v=""; k=a; do n; v=v||d2c(c[k],4); k=k+1; if k>16 then k=1; end; return self~s(ea,v)
    end
    when "B1" then do
      keep=dat; dat=1; x=self~real(ea); dat=keep
      if x>=0 then do; r[a]=x; cc=0; return 1; end
      if pcode=18 then return 0
      cc=1+(pcode=17); r[a]=self~entryAddress(ea); if r[a]<0 then do; r[a]=0; cc=3; end; return 1
    end
    when "AE" then do
      if r[b]//65536\=0 then do; cc=3; return 1; end
      select case ea//256
        when 1 then do; cc=0; return 1; end                /* sense: nothing to report */
        when 2 then do; self~external(4610); cc=0; return 1; end                /* external call */
        when 3 then do; self~external(4609); cc=0; return 1; end                /* emergency signal */
        otherwise return 2
      end
    end
    when "9C" then do; cc=channels~start(ea//65536,self,ic+skew); self~setctx; return 1; end
    when "9D" then do; cc=channels~test(ea//65536,self,ic+skew,d[8]//2); return 1; end
    when "9E" then do; cc=channels~halt(ea//65536,self,ic+skew); return 1; end
    when "9F" then do; cc=channels~testChannel(ea//65536); return 1; end
    otherwise nop
  end
  select case d[8]
    when x2d("00"),x2d("01") then do; if ea=0 then cc=0; else cc=3; return 1; end       /* channel set 0 is ours */
    when x2d("02") then return self~s(ea,cpuid)
    when x2d("03") then do; x=channels~channelId((ea%256)//256); if x=="" then do; cc=3; return 1; end; mem~replaceAt(x,self~absolute(168)+1,4); cc=0; return 1; end
    when x2d("04") then do; w=self~f(ea,8); if w==.nil then return 0; todbase=0; todbase=w~c2d-self~tod; cc=0; self~setctx; return 1; end
    when x2d("05") then do; v=d2c(self~tod,8); if \self~s(ea,v) then return 0; cc=0; return 1; end
    when x2d("06") then do; w=self~f(ea,8); if w==.nil then return 0; ckc=w~c2d; self~setctx; return 1; end
    when x2d("07") then return self~s(ea,d2c(ckc,8))
    when x2d("08") then do; w=self~f(ea,8); if w==.nil then return 0; ctmr=w~c2d(8); ctmrIc=ic+skew; self~setctx; return 1; end
    when x2d("09") then return self~s(ea,d2c(self~cpuTimer,8))
    when x2d("0A") then do; pkey=(ea//256)%16; self~setctx; return 1; end
    when x2d("0B") then do; r[3]=r[3]%256*256+pkey*16; return 1; end
    when x2d("0D") then do; self~flush; return 1; end
    when x2d("10") then do; w=self~f(ea,4); if w==.nil then return 0; prefix=w~c2d//16777216%4096*4096; self~flush; return 1; end
    when x2d("11") then return self~s(ea,d2c(prefix,4))
    when x2d("12") then return self~s(ea,"0000"x)
    when x2d("13") then do; x=self~absolute(ea)%2048+1; k=keys[x]; cc=(k%2)//4; keys[x]=k%8*8+(k%2//2)*2; self~forget(x); return 1; end
    when x2d("29"),x2d("2A"),x2d("2B") then do             /* the extended key instructions: a block of 4096 bytes has both its keys treated alike */
      q=d[11]~subchar(4)~c2d; i=q%16+1; x=self~absolute((r[q//16+1]//16777216)%4096*4096)%2048+1; k=c2d(bitor(d2c(keys[x],1),d2c(keys[x+1],1)))
      if d[8]=x2d("29") then do; r[i]=r[i]%256*256+k; return 1; end
      if d[8]=x2d("2A") then do; cc=(k%2)//4; k=k%8*8+(k%2//2)*2; end; else k=(r[i]//256)%2*2
      keys[x]=k; keys[x+1]=k; self~forget(x); self~forget(x+1); return 1
    end
    when x2d("22") then do; k=d[11]~subchar(4)~c2d%16+1; r[k]=(cc*16+pm)*16777216+r[k]//16777216; return 1; end
    when x2d("21") then do
      x=self~absolute((r[(d[11]~subchar(4)~c2d)%16+1]//16777216)%8*8+((r[d[11]~subchar(4)~c2d//16+1]//65536)%4096)*2)
      w=mem~substr(x+1,2)~c2d; if \((w%8)//2) then mem~replaceAt(d2c(w+8,2),x+1,2); self~flush; return 1
    end
    otherwise do; d[2]="B2"d2x(d[8],2); return 2; end
  end
::method entryAddress                                      /* where the invalid table entry stands, for LRA */
  expose c mem pcode
  use arg v
  x=c[1]%524288//32; ps=2048; if x%8=2 then ps=4096; ss=65536; if x//4=2 then ss=1048576
  a=(c[2]//16777216)%64*64+(v%ss)*4
  if (v%ss)%(1048576%ss)>c[2]%16777216 then return -1
  if pcode=16 then return a
  e=mem~substr(self~absolute(a)+1,4)~c2d; px=(v//ss)%ps
  if px*16%(ss%ps)>e%268435456 then return -1
  return (e//16777216)%8*8+px*2
::method external; expose extpend; use arg code; if \extpend~hasItem(code) then extpend~append(code); self~setctx
::method newMask private
  expose smask ecm dat pcode
  use arg v
  if ecm then do; if bitand(d2c(v,1),"B8"x)\=="00"x then do; smask=v; pcode=6; return 0; end; dat=(v%4)//2; end
  smask=v; self~setctx; return 1

::method logic private
  use arg op,a,b
  select case op
    when "OP_D4" then return bitand(a,b)
    when "OP_D6" then return bitor(a,b)
    when "OP_D7" then return bitxor(a,b)
    when "OP_D1" then return bitor(bitand(a,,"F0"x),bitand(b,,"0F"x))
    otherwise return bitor(bitand(a,,"0F"x),bitand(b,,"F0"x))
  end

/* decimal instructions: v and w are the operands; answers bytes, condition code (-1 unchanged), program code (0 none) */
::method decimal private
  use arg op,v,w,n,k,shift,round
  numeric digits 80
  a=v~c2x; b=w~c2x
  select case op
    when "OP_F2" then do                                   /* PACK */
      h=""; do i=2 to b~length-2 by 2; h=h||b~subchar(i); end
      return .array~of(x2c(right(h||b~right(1)||b~substr(b~length-1,1),n*2,"0")),-1,0)
    end
    when "OP_F3" then do                                   /* UNPK */
      h=b~left(b~length-2); o=""; do i=1 to h~length; o=o||"F"h~subchar(i); end
      return .array~of(self~unpkPad(o||b~right(1)||b~substr(b~length-1,1),n),-1,0)
    end
    when "OP_F1" then return .array~of(x2c(right(b||a~right(1),n*2,"0")),-1,0)          /* MVO */
    otherwise nop
  end
  if op=="OP_FC" | op=="OP_FD" then if k>8 | k>=n then return .array~of("",-1,6)
  sa=a~right(1); a=a~left(a~length-1)
  if op\=="OP_F8" then if \a~datatype("W") | sa~datatype("W") then return .array~of("",-1,7)
  if op\=="OP_F8" then do; a=a+0; if sa="B"|sa="D" then a=-a; end
  if op=="OP_F0" then do                                   /* SRP */
    if round>9 then return .array~of("",-1,7)
    s=shift//64; if s>31 then do; s=64-s; x=(abs(a)+round*10**(s-1))%(10**s); if a<0 then x=-x; end; else x=a*10**s
    neg=a<0
  end
  else do
    sb=b~right(1); b=b~left(b~length-1); if \b~datatype("W") | sb~datatype("W") then return .array~of("",-1,7)
    b=b+0; if sb="B"|sb="D" then b=-b
    select case op
      when "OP_F8" then do; x=b; neg=sb="B"|sb="D"; end
      when "OP_FA" then do; x=a+b; neg=x<0; end
      when "OP_FB","OP_F9" then do; x=a-b; neg=x<0; end
      when "OP_FC" then do
        if k>8 | k>=n then return .array~of("",-1,6)
        if v~left(k)\==copies("00"x,k) then return .array~of("",-1,7)
        x=a*b; neg=(sa="B"|sa="D")\=(sb="B"|sb="D"); return .array~of(x2c(right(abs(x),n*2-1,0)||"CD"~subchar(neg+1)),-1,0)
      end
      otherwise do
        if k>8 | k>=n then return .array~of("",-1,6)
        if b=0 then return .array~of("",-1,11)
        q=a%b; m=a//b; qn=(n-k)*2-1; if abs(q)~length>qn then return .array~of("",-1,11)
        na=(sa="B"|sa="D"); nq=na\=(sb="B"|sb="D")
        return .array~of(x2c(right(abs(q),qn,0)||"CD"~subchar(nq+1)||right(abs(m),k*2-1,0)||"CD"~subchar(na+1)),-1,0)
      end
    end
  end
  if x=0 then z=0; else if x<0 then z=1; else z=2
  if op=="OP_F9" then return .array~of("",z,0)
  size=n*2-1; h=abs(x); code=0
  if h~length>size then do; h=h~right(size); z=3; if self~decimalMask then code=10; end
  else if x=0 then neg=0
  return .array~of(x2c(right(h,size,0)||"CD"~subchar(neg+1)),z,code)
::method unpkPad private
  use arg h,n
  do while h~length<n*2; h="F0"h; end; return x2c(h~right(n*2))
::method decimalMask private; expose pm; return (pm%4)//2
::requires "S370Float.cls"
