/* S370Cpu.cls - the processor of the IBM 4361 machine: System/370, BC and EC mode, dynamic address translation.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026.

   How it is fast: storage is one buffer; a decoded instruction is kept beside the 2 KB block it came from; an address
   goes through a lookaside table of 2 KB blocks; SIGNAL VALUE goes straight to the instruction.
   What it refuses: an instruction the architecture has and this file has not stops the machine by name (REFUSED). */
::options digits 20

::method number; use arg w; n=0; do i=1 to w~length; n=n*256+.S370Bytes~place(w~subchar(i)); end; self[w]=n; return n
::method verdict91; use arg w; x=bitand(w,self["MASK"]); if x=="00"x then cc=0; else if x==self["MASK"] then cc=3; else cc=1; self[w]=cc; return cc
::method verdict95; use arg w; x=self["MASK"]; if w==x then cc=0; else if w<<x then cc=1; else cc=2; self[w]=cc; return cc
::method half; use arg w; n=.S370Bytes~place(w~subchar(1))*256+.S370Bytes~place(w~subchar(2)); if n>32767 then n=n-65536; self[w]=n; return n
::method word; use arg x; w=d2c(x,4); self[x]=w; return w
::class S370Cpu public
::attribute channels unguarded
/* The interpreter collects its garbage whenever its heap is full, and walks over everything alive to do it. A heap that was large once stays
   large, so make it large once: ROOM small objects, dropped at once. Measured 27 December 2026, one page from HTTPD, 9,920,000 instructions:
   300000: 65 s; 1000000: 47 s; 2000000: 41 s, 0.5 GB; 5000000: 30 s, 0.85 GB; 10000000: 24 s, 1.5 GB; 20000000: 27 s, 2.9 GB.
   It takes 10000000 when this computer says that 6 GB are free, 5000000 at 3 GB, otherwise 2000000. S370_ROOM in the environment chooses another number, 0 for none. */
::method fits class
  s=.stream~new("/proc/meminfo"); if s~query("exists")=="" then return 2000000
  free=0; do l over s~arrayin; if l~word(1)=="MemAvailable:" then free=l~word(2); end; s~close
  if free>6000000 then return 10000000; if free>3000000 then return 5000000; return 2000000
::attribute room class
::method activate class; self~tables; self~room=self~fits; x=value("S370_ROOM",,"ENVIRONMENT"); if x~datatype("W") then self~room=x
/* c2d and d2c are slow, and what c2d gives is a string, so everything reckoned with it is slow too. The guest uses the same words again and again: these tables
   keep the ones that were met, as whole numbers (Tom Dyer's idea to look conversions up). An index that is not there is worked out and kept.
   Measured: a word to a number 54 ns in place of 144 to 220, a sum with it 37 in place of 110; a number to a word 58 in place of 307. */
::attribute numbers class
::attribute words class
::attribute stem class
::attribute halves class
::attribute bytes class
::attribute powers class
::method verdicts class                                    /* what TM or CLI says to each byte, worked out when a byte is met */
  expose known
  use arg op,m; if \var("known") then known=.directory~new
  t=known[op||m]; if t==.nil then do; t=.directory~new; t["MASK"]=m; t~setMethod("UNKNOWN",.methods["VERDICT"op]); known[op||m]=t; end; return t
::method nextEpoch class; expose epochs; if \var("epochs") then epochs=0; epochs=epochs+1; return epochs*1000000000000        /* no two machines ever share one */
::method tables class
  self~stem=.stem~new; self~stem[]=""; self~numbers=.directory~new; self~numbers~setMethod("UNKNOWN",.methods["NUMBER"]); self~words=.directory~new; self~words~setMethod("UNKNOWN",.methods["WORD"]); self~halves=.directory~new; self~halves~setMethod("UNKNOWN",.methods["HALF"])
  b=.array~new; do i=0 to 255; b~append(d2c(i,1)); end; self~bytes=b; p=.array~new; x=1; do 33; p~append(x); x=x+x; end; self~powers=p
::method stretch class; expose done; if var("done") then return; done=1; n=self~room; if n<1 then return; a=.array~new(n); do i=1 to n; a[i]=i"."; end; drop a
::attribute limit
::attribute reason get
::attribute odd get                                       /* operation exceptions the guest has met: code and place */
::attribute ic
::attribute trace unguarded
::constant module_version "0.4-dev24"
::constant module_lastChanged "2026-12-28"
::constant behaviour "0.4-dev15"                            /* the version since which the same state goes on in the same way; stored paths and timelines are bound to it.
                                                              Raise it whenever a change to processor, channels or devices can change what the guest sees */

::attribute paths                                          /* stored operations, S370Paths.cls, or .nil */
::attribute learnt                                         /* there are stored results, S370Jumps.cls */
::attribute jumping                                        /* jump over what was learned; .false steps everything */
::attribute jumps get
::attribute jumped get                                     /* instructions that were jumped over */
::attribute cc get
/* The block engine: while nobody traces, a whole block of instructions is one call to an external function, and what it does not know is done here,
   one instruction at a time. The state, the count of instructions and with it the clock are the same either way. */
::attribute engine get                                     /* the external function, or .nil: every instruction is done in ooRexx */
::attribute aside                                          /* a directory here counts the operations that came back to ooRexx; .nil counts nothing */
::attribute calls get
::method giveAway private                                  /* the registers into the buffer: 1 general, 2 all */
  expose r c f regs
  use arg n; cw=self~class~words; s=""; do i=1 to 16; s=s||cw[r[i]]; end; if n=1 then do; regs~replaceAt(s,1,64); return; end
  do k=1 to 16; s=s||cw[c[k]]; end; regs~replaceAt(s||f[1]||f[3]||f[5]||f[7],1,160)
::method takeBack private                                  /* and out of it; without an argument the engine is asked for them first */
  expose r c f regs held engine mem keys known me
  use arg all; if \arg(1,"E") then do; all=engine~call(mem,keys,known,regs,me "-1"); held=0; end
  nm=self~class~numbers; if \held then do i=1 to 16; r[i]=nm[regs~substr(i*4-3,4)]; end
  if all then do; do i=1 to 16; c[i]=nm[regs~substr(i*4+61,4)]; end; if \held then do i=1 to 4; f[2*i-1]=regs~substr(121+8*i,8); end; end
::method useBlocks                                         /* 1 when the engine is there and used from now on */
  expose engine
  use arg on=1; engine=.nil; if \on then return 0
  signal on any name NONE; h=.context~package~name; p=.package~new(h~left(h~length-length("S370Cpu.cls"))"S370Block.cls"); engine=p~findRoutine("S370BLOCK"); return 1
NONE: engine=.nil; return 0
::attribute pm get
::attribute ia get
::method entry; expose ft; use arg i; return ft[i]
::method codeCount; expose dv; use arg q; return dv[q%2048+1]
::method forgetJumps; expose dc; dc~empty
::attribute paced                                          /* waiting takes real time; otherwise the clock jumps to the next event */
::attribute napFor
::attribute coupling                                       /* the sysplex this processor belongs to, or .nil; and which member it is */
::attribute member
::attribute horizon                                        /* a waiting processor does not sleep beyond this time; 0: as long as it likes */
::attribute pcode get
::attribute todBase get
::method skip; expose skew; use arg n; skew=skew+n; self~setctx
::method identity; expose cpuid; return cpuid
::method identify; expose cpuid; use arg cpuid

::method init
  expose mem r c f dc ft st ctxs ctxkey keys prefix cr0 dat ecm smask pkey amwp cc pm ia ic stop limit table refused exd -
         waits todbase skew ctmr ctmrIc ckc itIc channels trace reason cpuid extpend odd pcode tea dv jumps jumped watched engine aside alone calls epoch me held known regs
  self~class~stretch; engine=.nil; aside=.nil; alone=0; calls=0; epoch=self~class~nextEpoch; me=epoch; held=0; known=.mutablebuffer~new(copies("00"x,16384)); regs=.mutablebuffer~new(copies("00"x,160))
  use arg isaPath, cpuid="FD00061130330000"
  mem=.mutablebuffer~new(copies("00"x,16777216)); keys=.mutablebuffer~new(copies("00"x,8192)); dc=.array~new(8193); dv=.array~new(8193); do i=1 to 8193; dv[i]=0; end; jumps=0; jumped=0; self~jumping=.true; self~learnt=.false; watched=0; self~paths=.nil
  cpuid=x2c(cpuid); channels=.nil; trace=.nil; reason=""; odd=.directory~new
  if value("S370_BLOCKS",,"ENVIRONMENT")=1 then self~useBlocks
  self~paced=.false; self~napFor=0; self~coupling=.nil; self~member=.nil; self~horizon=0; todbase=0; self~loadTable(isaPath); self~reset

::method reset
  expose r c f ctxs ctxkey prefix dat ecm smask pkey amwp cc pm ia ic stop limit exd skew ctmr ctmrIc ckc itIc extpend tea rv rd
  r=.array~new(17); do i=1 to 17; r[i]=0; end           /* 17 is always 0: "no register" */
  c=.array~new(16); do i=1 to 16; c[i]=0; end; c[1]=224; c[3]=4294967295; c[15]=3254779904; c[16]=512
  f=.array~new(7); do i=1 to 7; f[i]=copies("00"x,8); end
  prefix=0; dat=0; ecm=0; smask=0; pkey=0; amwp=0; cc=0; pm=0; ia=0; ic=0; stop=0; limit=0; skew=0; ctmr=0; ctmrIc=0; tea=0
  ckc=18446744073709551615; itIc=33333; extpend=.array~new; exd=.directory~new; ctxs=.directory~new; rv=.array~new(8193); rd=.array~new(8193); ctxkey=""; self~setctx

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
::method storageKey; expose keys; use arg a; return keys~subchar(a%2048+1)~c2d
::method setStorageKey; expose keys; use arg a,v; keys~replaceAt(d2c(v,1),a%2048+1,1); self~flush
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
  do b=a%2048+1 to (a+n-1)%2048+1; k=keys~subchar(b)~c2d; if key\=0 then if k%16\=key then return 0; keys~replaceAt(d2c(k%8*8+6,1),b,1); end
  mem~replaceAt(s,a+1,n); self~changed(a,n); return 1
::method channelFetch                                       /* a channel fetches; .nil when protected */
  expose mem keys
  use arg a,n,key
  if n=0 then return ""
  do b=a%2048+1 to (a+n-1)%2048+1; k=keys~subchar(b)~c2d; if key\=0 then if (k%8)//2 then if k%16\=key then return .nil; if \((k%4)//2) then keys~replaceAt(d2c(k+4,1),b,1); end
  return mem~substr(a+1,n)
::method state                                              /* everything that decides how the machine goes on, but storage */
  expose r c f keys prefix smask pkey amwp cc pm ia ecm dat ic skew ctmr ctmrIc ckc itIc extpend tea todbase cpuid
  d=.directory~new; d["r"]=r~section(1,16); d["c"]=c; d["f"]=.array~of(f[1],f[3],f[5],f[7]); d["extpend"]=extpend; d["keys"]=keys~string
  do pair over .array~of("prefix" prefix,"smask" smask,"pkey" pkey,"amwp" amwp,"cc" cc,"pm" pm,"ia" ia,"ecm" ecm,"dat" dat,"ic" ic,"skew" skew,"ctmr" ctmr,"ctmrIc" ctmrIc,"ckc" ckc,"itIc" itIc,"todbase" todbase)
    d[pair~word(1)]=pair~word(2); end
  d["cpuid"]=cpuid; return d
::method restore
  expose r c f keys prefix smask pkey amwp cc pm ia ecm dat ic skew ctmr ctmrIc ckc itIc extpend tea todbase cpuid dc exd limit stop
  use arg d
  w=.S370Bytes; do i=1 to 16; r[i]=w~whole(d["r"][i]); c[i]=w~whole(d["c"][i]); end; do i=1 to 4; f[2*i-1]=d["f"][i]; end; keys~replaceAt(d["keys"],1,8192)
  extpend=.array~new; do x over d["extpend"]; extpend~append(w~whole(x)); end
  prefix=w~whole(d["prefix"]); smask=w~whole(d["smask"]); pkey=w~whole(d["pkey"]); amwp=w~whole(d["amwp"]); cc=w~whole(d["cc"]); pm=w~whole(d["pm"]); ia=w~whole(d["ia"]); ecm=w~whole(d["ecm"]); dat=w~whole(d["dat"]); ic=w~whole(d["ic"]); skew=w~whole(d["skew"])
  ctmr=w~whole(d["ctmr"]); ctmrIc=w~whole(d["ctmrIc"]); ckc=w~whole(d["ckc"]); itIc=w~whole(d["itIc"]); todbase=w~whole(d["todbase"]); cpuid=d["cpuid"]; dc~empty; exd~empty; limit=ic; stop=ic; self~flush
::method peek; expose mem; use arg a,n; return mem~substr(a+1,n)
::method pswString
  expose ecm smask pkey amwp cc pm ia il
  use arg code=0,at=(ia),ilc=0
  if ecm then return d2c(smask,1)||d2c(pkey*16+amwp,1)||d2c(cc*16+pm,1)||"00"x||d2c(at,4)
  return d2c(smask,1)||d2c(pkey*16+amwp,1)||d2c(code,2)||d2c(ilc*64+cc*16+pm,1)||d2c(at,3)
::method loadPsw
  expose ecm smask pkey amwp cc pm ia dat
  use arg s; was=smask; mode=ecm
  n=self~class~numbers; b=n[s~subchar(2)]; smask=n[s~subchar(1)]; pkey=b%16; amwp=b//16; ecm=amwp>7
  if ecm then do
    x=n[s~subchar(3)]; cc=(x%16)//4; pm=x//16; dat=(smask%4)//2
    bad=bitand(s~left(1),"B8"x)\=="00"x | x>63 | s~substr(4,2)\=="0000"x
  end
  else do; x=n[s~subchar(5)]; cc=(x%16)//4; pm=x//16; dat=0; bad=0; end
  ia=n[s~right(3)]
  self~setctx(ecm=mode & amwp//4<2 & self~within(smask,was))
  return bad

/* ---- address translation ---- */
::method setctx                                            /* choose the lookaside tables for this key and address space */
  expose ctxs ctxkey ft st fd sd pkey dat c cva stop ic spare
  use arg quiet=0
  if dat then k=c[2]"."c[1]%524288//64"."pkey; else k="R."pkey
  if \quiet then stop=ic                                   /* more may be allowed than before: look for interrupts */
  if k==ctxkey then return
  ctxkey=k; t=ctxs[k]
  if t==.nil then do
    t=.nil; if spare~isA(.array) then if spare~items>0 then do; t=spare~delete(spare~last); do x over t; x~empty; end; end
    if t==.nil then t=.array~of(.array~new(8193),.array~new(8193),.array~new(8193),.array~new(8193)); ctxs[k]=t
  end
  ft=t[1]; st=t[2]; fd=t[3]; sd=t[4]; cva=99999999
::method uses private; expose rv known; use arg b,t,i; known~replaceAt("01"x,b,1); x=rv[b]; if x==.nil then rv[b]=.array~of(t,i); else do; x~append(t); x~append(i); end       /* who has this block */
::method hasCode private                                   /* from now on stores into this block have to look for code */
  expose rd
  use arg b
  x=rd[b]; if x\==.nil then do; do i=1 to x~items by 2; x[i]~remove(x[i+1]); end; rd~remove(b); end
::method forget                                            /* the key of one block has changed: only its entries go */
  expose rv rd cva epoch known
  use arg b,told=0; if \told then epoch=epoch+1; known~replaceAt("00"x,b,1)
  x=rd[b]; if x\==.nil then do; do i=1 to x~items by 2; x[i]~remove(x[i+1]); end; rd~remove(b); end
  x=rv[b]; if x\==.nil then do; do i=1 to x~items by 2; x[i]~remove(x[i+1]); end; rv~remove(b); end; cva=99999999
::method flush                                             /* the tables are kept and cleared: new ones cost up to a millisecond each time, and MVS purges often */
  expose ctxs ctxkey rv rd spare epoch known
  epoch=epoch+1; known~replaceAt(copies("00"x,8192),1,8192)
  if rd~isA(.array) then do; rv~empty; rd~empty; end; else do; rv=.array~new(8193); rd=.array~new(8193); end
  if \spare~isA(.array) then spare=.array~new; do t over ctxs~allItems; if spare~items<8 then spare~append(t); end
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
  e=self~class~numbers[mem~substr(self~absolute(a)+1,4)]
  if e//2 then do; pcode=16; return -1; end
  px=(v//ss)%ps
  if px*16%(ss%ps)>e%268435456 then do; pcode=17; return -1; end
  a=(e//16777216)%8*8+px*2
  p=self~class~numbers[mem~substr(self~absolute(a)+1,2)]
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
  expose ft fd keys pkey pcode nullify
  use arg ea
  a=self~real(ea); if a<0 then do; nullify=(pcode=16|pcode=17); return .nil; end
  a=self~absolute(a); k=keys~subchar(a%2048+1)~c2d
  if pkey\=0 then if k%16\=pkey then if (k%8)//2 then do; pcode=4; nullify=0; return .nil; end
  if \((k%4)//2) then keys~replaceAt(d2c(k+4,1),a%2048+1,1)
  p=a%2048*2048+1; ft[ea%2048+1]=p; self~uses(a%2048+1,ft,ea%2048+1); fd[ea%2048+1]=p-ea%2048*2048; self~uses(a%2048+1,fd,ea%2048+1)          /* fd: what to add to an address */
  return p
::method fillStore
  expose st sd dc rd keys pkey pcode nullify
  use arg ea
  a=self~real(ea); if a<0 then do; nullify=(pcode=16|pcode=17); return .nil; end
  a=self~absolute(a); k=keys~subchar(a%2048+1)~c2d
  if pkey\=0 then if k%16\=pkey then do; pcode=4; nullify=0; return .nil; end
  keys~replaceAt(d2c(k%8*8+6,1),a%2048+1,1)
  p=a%2048*2048+1; st[ea%2048+1]=p; self~uses(a%2048+1,st,ea%2048+1)
  if dc[a%2048+1]==.nil then do; sd[ea%2048+1]=p-ea%2048*2048; x=rd[a%2048+1]; if x==.nil then rd[a%2048+1]=.array~of(sd,ea%2048+1); else do; x~append(sd); x~append(ea%2048+1); end; end                      /* sd: the same, but only where no code was met */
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
    if hi-lo>400 then do; do x over d~allItems; x[1]="GONE"; end; d~empty; dv[b+1]=dv[b+1]+1; end
    else do h=lo-lo//2+1 to hi+1 by 2; if d[h]\==.nil then do; d[h][1]="GONE"; d~remove(h); dv[b+1]=dv[b+1]+1; end; end
  end

/* ---- decoding ---- */
::method decode                                            /* the bytes of one instruction to an entry; the second argument: it is the target of EXECUTE */
  expose table refused
  use arg s,plain=0
  n=.S370Bytes~place(s~subchar(1)); t=table[n+1]; len=2; if n>63 then len=4; if n>191 then len=6
  if t==.nil then do
    if refused[n+1]\==.nil then return .array~of("REFUSE",refused[n+1],1,1,1,0,len,0,1,0,s~left(len))
    return .array~of("OPEX","",1,1,1,0,len,0,1,0,s~left(len))
  end
  h=s~c2x; op="OP_"t[1]; i2=.S370Bytes~place(s~subchar(2)); r1=i2%16+1; r2=i2//16+1; y=.S370Bytes~place(s~subchar(3)); bb=y%16+1; if bb=1 then bb=17
  dd=y//16*256+.S370Bytes~place(s~subchar(4))
  if n>31 & n<64 | n>95 & n<128 then                       /* only registers 0, 2, 4 and 6 are floating point registers */
    if r1//2=0 | r1>7 | (n<64 & (r2//2=0 | r2>7)) then return .array~of("SPECX","",1,1,1,0,len,0,1,0,s~left(len))
  select case t[3]
    when "RR" then do
      pre=op; m=17; if plain then return .array~of(op,op,r1,r2,17,0,4,i2,17,0,s~left(2))
      if n=7 then do; pre="R_X"; m=x2b(h~subchar(3)); if r1=1 | r2=1 then pre="R_0"; else if r1=16 then pre="R_F"; end
      else if n=5 then do; if r2>1 then pre="F_05"; m=1073741826; end                   /* length code 1 in its place, and 2 to the next instruction */
      else if n=24 | n=18 | n=31 | n=21 | (n=23 & r1=r2) then pre="F_"t[1]
      return .array~of(pre,op,r1,r2,17,0,2,i2,m,0,s~left(2))
    end
    when "RX" then do
      x=r2; if x=1 then x=17; m=17
      pre=op
      if t[4]="W" then pre="PRE_W"; if t[4]="H" then pre="PRE_H"; if t[4]="A" then pre="PRE_A"; if t[4]="D" then pre="PRE_D"
      if n=67 then pre="PRE_1"; if \plain then do; if n=88 | n=80 | n=65 | n=66 | n=67 then pre="F_"t[1]; if n=71 then pre="C_"h~subchar(3); if n=69 then do; pre="F_45"; m=2147483652; end; end
      return .array~of(pre,op,r1,x,bb,dd,4,i2,m,x\=17,s~left(4))
    end
    when "RS","SI","S" then do
      if n=178 then op="OP_B2"
      pre="PRE_B"; m=17
      select case n
        when 145,149 then do; if plain then pre="PRE_1"; else pre="F_"t[1]; m=d2c(i2,1); if \plain then m=self~class~verdicts(t[1],m); end
        when 148,150,151 then do; pre="PRE_1"; m=d2c(i2,1); end
        when 146,172,173 then m=d2c(i2,1)
        when 144,152 then m=(r2-r1+16)//16+1
        when 189,190,191 then do; m=wordpos(r2-1,"1 3 7 15"); if m>0 then op="M_"t[1]; end
        otherwise nop
      end
      return .array~of(pre,op,r1,r2,bb,dd,4,i2,m,0,s~left(4))
    end
    otherwise do
      y=.S370Bytes~place(s~subchar(5)); b2=y%16+1; dy=y//16*256+.S370Bytes~place(s~subchar(6)); if b2=1 then b2=17
      len=6; if plain then len=4
      if t[3]="SP" then return .array~of(op,op,r1,r2,bb,dd,len,i2,b2,dy,s)
      return .array~of(op,op,r1,r2,bb,dd,len,i2+1,b2,dy,s)
    end
  end

/* ---- time ---- ten instructions are one microsecond; waiting skips to the next event */
::method tod; expose ic skew todbase; return todbase+((ic+skew)*4096)%10
::method setTodBase; expose todbase; use arg todbase
::method cpuTimer; expose ctmr ctmrIc ic skew; return ctmr-((ic+skew-ctmrIc)*4096)%10

/* ---- the machine runs ---- returns why it stopped: LIMIT WAIT REFUSED */
::method run
  expose mem r c f dc ft st ctxs keys prefix dat ecm smask pkey amwp cc pm ia ic stop limit exd skew ctmr ctmrIc ckc itIc -
         extpend tea pcode nullify cva il channels trace reason cpuid odd dv jumps jumped jumping paths learnt watched fd sd engine aside alone calls epoch todbase me held known regs coupling
  use arg count
  limit=ic+count; stop=ic; cva=99999999; nullify=0; il=""; was=watched; watched=trace\==.nil | (jumping & learnt) | engine\==.nil; alone=0; held=0; load=2; if watched & \was then dc~empty
  nm=self~class~numbers; cw=self~class~words; hm=self~class~halves; bc=self~class~bytes; p2=self~class~powers; if nm~items>40000 then nm~empty; if cw~items>40000 then do; cw~empty; self~class~stem~empty; end; wd.=self~class~stem
  signal on syntax name BROKEN
  signal NEXT
BROKEN:
  o=condition("O"); if held then self~takeBack; reason="SYNTAX" o~code o~message "line" o~position "at" d2x(ia,6) mem~substr(ia+1,6)~c2x; return "BROKEN"

DONE: ia=nia
NEXT:
  if ic>=stop then signal EVENT
NEXT2:
  o=ia-cva; if o>2048 then signal BLOCK; if o<1 then signal BLOCK
  d=cur[o]; if d==.nil then signal FILL
NEXT3: if watched then signal WATCH
STEP:
  ic=ic+1; signal value d[1]
/* An instruction knows the one behind it, d[17], when both lie in one block. The operations met most often go straight there: the line
   "if ic>=stop ... signal value d[1]" stands at the end of each of them, because a SIGNAL more would cost as much as the operation itself.
   An entry that storage has changed under gets the label GONE, so an old link does no harm. While somebody watches nothing is linked. */
LINK:
  if watched then signal NEXT2
  o=ia-cva; if o>2048 then signal BLOCK; if o<1 then signal BLOCK
  e=cur[o]; if e==.nil then signal FILL
  d[17]=e; d=e; signal STEP
GONE: ic=ic-1; signal NEXT2

BLOCK:                                                     /* into another 2 KB */
  ia=ia//16777216
  if ia//2 then do; nia=ia; il=0; pcode=6; signal PGM; end
  q=ft[ia%2048+1]
  if q==.nil then do; q=self~fillFetch(ia); if q==.nil then do; nia=ia; il=2; signal PGM; end; end
  cur=dc[q%2048+1]; if cur==.nil then do; cur=.array~new(2048); dc[q%2048+1]=cur; known~replaceAt("01"x,q%2048+8193,1); self~hasCode(q%2048+1); end
  cva=ia%2048*2048-1; cbase=q; signal NEXT2
FILL:                                                      /* not decoded yet; an odd address has no entry and comes here too */
  if ia//2 then do; nia=ia; il=0; pcode=6; signal PGM; end
  o=o-1
  if o<2043 then do
    d=self~decode(mem~substr(cbase+o,6)); cur[o+1]=d
    if paths\==.nil then do; x=paths~find(ia,mem,cbase); if x\==.nil then do; d[14]=dv[cbase%2048+1]; d[15]=d[1]; d[1]=x[1]; end; end       /* a stored operation begins here */
  end
  else do                                                  /* it may run into the next block: not kept */
    b=mem~substr(cbase+o,1)~c2d; n=2; if b>63 then n=4; if b>191 then n=6
    h=self~f(ia,n); if h==.nil then do; nia=ia+n; il=n; signal PGM; end
    d=self~decode(h~left(6,"00"x))
  end
  signal NEXT3
WATCH:
  if engine\==.nil then if trace==.nil | held then signal BLOCKS
  if trace\==.nil then trace~note(ia,d,r,self); else if d[12]\==.nil then if jumping then signal JUMP
  signal STEP

/* a block of instructions in one call. It comes back in front of something that is not its business: that one instruction is done here */
BLOCKS:
  if alone then do; alone=0; load=1; x=d[2]; if x=="OP_44" | x=="OP_B7" | verify(x~subchar(4),"2367")=0 then load=2; if aside\==.nil then do; x=d[2]; if x=="" then x=d[1]; if x=="OP_B2" then x=x||d2x(d[8],2); if x=="OP_44" then x=x mem~substr(self~absolute(self~real((r[d[4]]*d[10]+r[d[5]]+d[6])//16777216))+1,1)~c2x; if aside[x]==.nil then aside[x]=0; aside[x]=aside[x]+1; end; signal STEP; end
  if held then w=0; else do; w=load; self~giveAway(load); end
  y=0; do x over extpend; if x=128 then y=y+1; else if x=64 then y=y+2; else y=y+4; end
  w=engine~call(mem,keys,known,regs,me w ia ic stop limit cc pm pkey amwp smask ecm dat prefix epoch skew todbase ctmr ctmrIc ckc itIc channels~calm y channels~nextDue); calls=calls+1
  parse var w ia ic stop cc pm x amwp smask ecm y held k "|" b "|" w; held=\held
  if k | \held then self~takeBack(k)
  if k | x\=pkey | y\=dat then do; pkey=x; dat=y; self~setctx(1); end
  if w\="" then do x over w~makearray(" "); if x\=="" then self~forget(x,1); end
  if b\="" then do x over b~makearray(" "); if x\=="" then self~changed(x*2048,2048); end
  if ic>=stop then signal EVENT; alone=1; signal NEXT2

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
PRE_A: nia=ia+d[7]; if d[10] then ea=r[d[4]]+r[d[5]]+d[6]; else ea=r[d[5]]+d[6]; if ea>16777215 then ea=ea//16777216; signal value d[2]
PRE_B: nia=ia+d[7]; ea=r[d[5]]+d[6]; if ea>16777215 then ea=ea//16777216; signal value d[2]
PRE_W:
  nia=ia+d[7]
  if d[10] then ea=r[d[4]]+r[d[5]]+d[6]; else ea=r[d[5]]+d[6]
  if ea>16777215 then ea=ea//16777216
  if ea//4=0 then do; q=ft[ea%2048+1]; if q\==.nil then do; w=mem~substr(q+ea//2048,4); signal value d[2]; end; end
  w=self~f(ea,4); if w==.nil then signal PGM; signal value d[2]
PRE_H:                                                     /* w: the halfword as a signed number */
  nia=ia+d[7]
  if d[10] then ea=r[d[4]]+r[d[5]]+d[6]; else ea=r[d[5]]+d[6]
  if ea>16777215 then ea=ea//16777216
  if ea//2=0 then do; q=ft[ea%2048+1]; if q\==.nil then do; w=hm[mem~substr(q+ea//2048,2)]; signal value d[2]; end; end
  w=self~f(ea,2); if w==.nil then signal PGM; w=hm[w]; signal value d[2]
PRE_D:
  nia=ia+d[7]
  ea=(r[d[4]]+r[d[5]]+d[6])//16777216; w=self~f(ea,8); if w==.nil then signal PGM; signal value d[2]
PRE_1:                                                     /* w: one byte; m: the byte in the instruction */
  nia=ia+d[7]
  if d[10] then ea=r[d[4]]+r[d[5]]+d[6]; else ea=r[d[5]]+d[6]
  if ea>16777215 then ea=ea//16777216
  q=ft[ea%2048+1]; if q==.nil then do; w=self~f(ea,1); if w==.nil then signal PGM; signal value d[2]; end
  w=mem~subchar(q+ea//2048); signal value d[2]
/* the operations met most often have all in one place */
F_58:
  if d[10] then ea=r[d[4]]+r[d[5]]+d[6]; else ea=r[d[5]]+d[6]
  if ea>16777215 then ea=ea//16777216
  if ea//4=0 then do; q=fd[ea%2048+1]; if q\==.nil then do; r[d[3]]=nm[mem~substr(ea+q,4)]; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]; end; end
  nia=ia+4; w=self~f(ea,4); if w==.nil then signal PGM; r[d[3]]=nm[w]; signal DONE
F_41:
  if d[10] then ea=r[d[4]]+r[d[5]]+d[6]; else ea=r[d[5]]+d[6]
  if ea>16777215 then ea=ea//16777216
  r[d[3]]=ea; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
F_50:
  if d[10] then ea=r[d[4]]+r[d[5]]+d[6]; else ea=r[d[5]]+d[6]
  if ea>16777215 then ea=ea//16777216
  if ea//4=0 then do; q=sd[ea%2048+1]; if q\==.nil then do; x=r[d[3]]; v=wd.x; if v=="" then do; v=cw[x]; wd.x=v; end; mem~replaceAt(v,ea+q,4); ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]; end; end
  nia=ia+4; v=cw[r[d[3]]]; signal STORE
F_42:
  if d[10] then ea=r[d[4]]+r[d[5]]+d[6]; else ea=r[d[5]]+d[6]
  if ea>16777215 then ea=ea//16777216
  q=sd[ea%2048+1]; if q\==.nil then do; mem~replaceAt(bc[r[d[3]]//256+1],ea+q,1); ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]; end
  nia=ia+4; v=bc[r[d[3]]//256+1]; signal STORE
F_43:
  if d[10] then ea=r[d[4]]+r[d[5]]+d[6]; else ea=r[d[5]]+d[6]
  if ea>16777215 then ea=ea//16777216
  q=fd[ea%2048+1]; if q==.nil then do; nia=ia+4; w=self~f(ea,1); if w==.nil then signal PGM; end; else w=mem~subchar(ea+q)
  x=r[d[3]]; if x>255 then r[d[3]]=x%256*256+nm[w]; else r[d[3]]=nm[w]
  ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
F_91: F_95:                                                /* d[9]: the condition code of every byte met, for this operation and mask */
  ea=r[d[5]]+d[6]; if ea>16777215 then ea=ea//16777216
  q=fd[ea%2048+1]; if q==.nil then do; nia=ia+4; w=self~f(ea,1); if w==.nil then signal PGM; cc=d[9][w]; end; else cc=d[9][mem~subchar(ea+q)]
  ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
F_05: x=d[9]+cc*268435456+ia; if pm\=0 then x=x+pm*16777216; ia=r[d[4]]; r[d[3]]=x; if ia>16777215 then ia=ia//16777216; signal NEXT
F_45:
  if d[10] then ea=r[d[4]]+r[d[5]]+d[6]; else ea=r[d[5]]+d[6]
  x=d[9]+cc*268435456+ia; if pm\=0 then x=x+pm*16777216; r[d[3]]=x; ia=ea; if ia>16777215 then ia=ia//16777216; signal NEXT
F_18: r[d[3]]=r[d[4]]; ia=ia+2; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
F_12: x=r[d[4]]; r[d[3]]=x; if x=0 then cc=0; else if x>2147483647 then cc=1; else cc=2; ia=ia+2; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
F_1F: x=r[d[3]]-r[d[4]]; if x<0 then do; x=x+4294967296; cc=1; end; else if x=0 then cc=2; else cc=3; r[d[3]]=x; ia=ia+2; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
F_17: r[d[3]]=0; cc=0; ia=ia+2; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
F_15: x=r[d[3]]; y=r[d[4]]; if x=y then cc=0; else if x<y then cc=1; else cc=2; ia=ia+2; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
/* the two ways out of a store: v goes to ea */
STORE:
  o=ea//2048; q=st[ea%2048+1]; n=v~length
  if q\==.nil then if o+n<2049 then do
    mem~replaceAt(v,q+o,n); if dc[q%2048+1]\==.nil then self~changed(q+o-1,n)
    ia=nia; signal NEXT
  end
  if \self~s(ea,v) then signal PGM
  signal DONE

/* branches. A decoded BC goes to the label of its mask */
C_0: ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
R_0: ia=ia+2; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
C_1: if cc=3 then signal TAKE; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
C_2: if cc=2 then signal TAKE; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
C_3: if cc>1 then signal TAKE; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
C_4: if cc=1 then signal TAKE; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
C_5: if cc//2 then signal TAKE; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
C_6: if cc=1 then signal TAKE; if cc=2 then signal TAKE; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
C_7: if cc>0 then signal TAKE; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
C_8: if cc=0 then signal TAKE; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
C_9: if cc=0 then signal TAKE; if cc=3 then signal TAKE; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
C_A: if cc//2=0 then signal TAKE; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
C_B: if cc\=1 then signal TAKE; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
C_C: if cc<2 then signal TAKE; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
C_D: if cc\=2 then signal TAKE; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
C_E: if cc\=3 then signal TAKE; ia=ia+4; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
C_F: TAKE:
  if d[10] then ia=r[d[4]]+r[d[5]]+d[6]; else ia=r[d[5]]+d[6]
  if ia>16777215 then ia=ia//16777216
  if ic>=stop then signal EVENT; o=ia-cva; if o>2048 then signal BLOCK; if o<1 then signal BLOCK; d=cur[o]; if d==.nil then signal FILL; if watched then signal WATCH; ic=ic+1; signal value d[1]
R_F: ia=r[d[4]]; if ia>16777215 then ia=ia//16777216; signal NEXT
R_X: if d[9]~subchar(cc+1) then do; ia=r[d[4]]//16777216; signal NEXT; end; ia=ia+2; if ic>=stop then signal EVENT; e=d[17]; if e==.nil then signal LINK; d=e; ic=ic+1; signal value d[1]
OP_47: OP_07:                                              /* only as the target of EXECUTE */
  if d[2]=="OP_07" then do; ea=r[d[4]]//16777216; if d[4]=1 then do; nia=ia+d[7]; signal DONE; end; end
  else ea=(r[d[4]]+r[d[5]]+d[6])//16777216
  if x2b(d2x(d[3]-1,1))~subchar(cc+1) then do; ia=ea; signal NEXT; end; nia=ia+d[7]; signal DONE
OP_05: nia=ia+d[7]
  t=r[d[4]]//16777216; r[d[3]]=(d[7]%2)*1073741824+cc*268435456+pm*16777216+nia
  if d[4]\=1 then ia=t; else ia=nia
  signal NEXT
OP_45: r[d[3]]=(d[7]%2)*1073741824+cc*268435456+pm*16777216+nia; ia=ea; signal NEXT
OP_0D: nia=ia+d[7]; t=r[d[4]]//16777216; r[d[3]]=nia; if d[4]\=1 then ia=t; else ia=nia; signal NEXT
OP_4D: r[d[3]]=nia; ia=ea; signal NEXT
OP_06: nia=ia+d[7]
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
OP_58: r[d[3]]=nm[w]; signal DONE
OP_41: r[d[3]]=ea; signal DONE
OP_50: v=cw[r[d[3]]]; signal STORE
OP_18: nia=ia+d[7]; r[d[3]]=r[d[4]]; ia=nia; signal NEXT
OP_48: if w<0 then w=w+4294967296; r[d[3]]=w; ia=nia; signal NEXT
OP_40: v=cw[r[d[3]]]~right(2); signal STORE
OP_42: v=bc[r[d[3]]//256+1]; signal STORE
OP_43: x=r[d[3]]; if x>255 then r[d[3]]=x%256*256+nm[w]; else r[d[3]]=nm[w]; ia=nia; signal NEXT
OP_92: v=d[9]; signal STORE
OP_12: nia=ia+d[7]; x=r[d[4]]; r[d[3]]=x; if x=0 then cc=0; else if x>2147483647 then cc=1; else cc=2; signal DONE
OP_10: nia=ia+d[7]
  x=r[d[4]]; if x=2147483648 then do; r[d[3]]=x; cc=3; signal OVF; end
  if x>2147483647 then x=4294967296-x; r[d[3]]=x; cc=(x\=0)*2; signal DONE
OP_11: nia=ia+d[7]; x=r[d[4]]; if x\=0 then if x<2147483648 then x=4294967296-x; r[d[3]]=x; cc=(x\=0); signal DONE
OP_13: nia=ia+d[7]
  x=r[d[4]]; if x=2147483648 then do; r[d[3]]=x; cc=3; signal OVF; end
  if x\=0 then x=4294967296-x; r[d[3]]=x; if x=0 then cc=0; else if x>2147483647 then cc=1; else cc=2; signal DONE
OP_98:
  k=d[3]; n=d[9]; q=ft[ea%2048+1]
  if q\==.nil then do; x=q+ea//2048; if ea//2048+n*4<2049 then do; do n; r[k]=nm[mem~substr(x,4)]; x=x+4; k=k+1; if k>16 then k=1; end; signal DONE; end; end
  w=self~f(ea,n*4); if w==.nil then signal PGM
  do i=1 to n*4 by 4; r[k]=nm[w~substr(i,4)]; k=k+1; if k>16 then k=1; end; signal DONE
OP_90:
  v=""; k=d[3]; do d[9]; x=r[k]; w=wd.x; if w=="" then do; w=cw[x]; wd.x=w; end; v=v||w; k=k+1; if k>16 then k=1; end; signal STORE
/* masks 1, 3, 7 and 15 name the last n bytes of the register: d[9] */
M_BF:
  n=d[9]; o=ea//2048; q=ft[ea%2048+1]; if q\==.nil & o+n<2049 then w=mem~substr(q+o,n); else do; w=self~f(ea,n); if w==.nil then signal PGM; end
  x=nm[w]; if n=4 then r[d[3]]=x; else do; y=p2[n*8+1]; r[d[3]]=r[d[3]]%y*y+x; end
  if x=0 then cc=0; else if x<p2[n*8] then cc=2; else cc=1; signal DONE
M_BD:
  n=d[9]; o=ea//2048; q=ft[ea%2048+1]; if q\==.nil & o+n<2049 then w=mem~substr(q+o,n); else do; w=self~f(ea,n); if w==.nil then signal PGM; end
  y=nm[w]; x=r[d[3]]; if n<4 then x=x//p2[n*8+1]; if x=y then cc=0; else if x<y then cc=1; else cc=2; signal DONE
M_BE: v=cw[r[d[3]]]; if d[9]<4 then v=v~right(d[9]); signal STORE
OP_BF: OP_BE: OP_BD:
  b=x2b(d2x(d[4]-1,1)); n=b~countstr("1"); x=cw[r[d[3]]]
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
  r[d[3]]=nm[x]; if w==copies("00"x,n) then cc=0; else if w~subchar(1)>>="80"x then cc=1; else cc=2; signal DONE

/* binary arithmetic */
OP_1A: nia=ia+d[7]; x=r[d[3]]; y=r[d[4]]; signal ADDXY
OP_5A: x=r[d[3]]; y=nm[w]; signal ADDXY
OP_4A: x=r[d[3]]; y=w; if y<0 then y=y+4294967296
ADDXY:
  if x>2147483647 then x=x-4294967296; if y>2147483647 then y=y-4294967296; x=x+y
SETX:
  if x>2147483647 then do; r[d[3]]=x-4294967296+(x-4294967296<0)*4294967296; cc=3; signal OVF; end
  if x<-2147483648 then do; r[d[3]]=x+4294967296; cc=3; signal OVF; end
  if x=0 then do; cc=0; r[d[3]]=0; end; else if x<0 then do; cc=1; r[d[3]]=x+4294967296; end; else do; cc=2; r[d[3]]=x; end
  ia=nia; signal NEXT
OVF: if pm>7 then do; pcode=8; signal PGM; end; signal DONE
OP_1B: nia=ia+d[7]; x=r[d[3]]; y=r[d[4]]; signal SUBXY
OP_5B: x=r[d[3]]; y=nm[w]; signal SUBXY
OP_4B: x=r[d[3]]; y=w; if y<0 then y=y+4294967296
SUBXY: if x>2147483647 then x=x-4294967296; if y>2147483647 then y=y-4294967296; x=x-y; signal SETX
OP_1E: nia=ia+d[7]; y=r[d[4]]; signal ADDL
OP_5E: y=nm[w]
ADDL: x=r[d[3]]+y; if x>4294967295 then do; x=x-4294967296; cc=2+(x\=0); end; else cc=(x\=0); r[d[3]]=x; signal DONE
OP_1F: nia=ia+d[7]; y=r[d[4]]; signal SUBL
OP_5F: y=nm[w]
SUBL: x=r[d[3]]-y; if x<0 then do; x=x+4294967296; cc=1; end; else cc=2+(x\=0); r[d[3]]=x; signal DONE
OP_19: nia=ia+d[7]; x=r[d[3]]; y=r[d[4]]; if y>2147483647 then y=y-4294967296; signal CMPXY
OP_59: x=r[d[3]]; y=nm[w]; if y>2147483647 then y=y-4294967296; signal CMPXY
OP_49: x=r[d[3]]; y=w
CMPXY: if x>2147483647 then x=x-4294967296; if x=y then cc=0; else if x<y then cc=1; else cc=2; ia=nia; signal NEXT
OP_15: nia=ia+d[7]; y=r[d[4]]; signal CMPL
OP_55: y=nm[w]
CMPL: x=r[d[3]]; if x=y then cc=0; else if x<y then cc=1; else cc=2; ia=nia; signal NEXT
OP_1C: nia=ia+d[7]; y=r[d[4]]; if y>2147483647 then y=y-4294967296; signal MULT
OP_5C: y=nm[w]; if y>2147483647 then y=y-4294967296
MULT:
  k=d[3]; if k//2=0 then do; pcode=6; signal PGM; end
  x=r[k+1]; if x>2147483647 then x=x-4294967296; x=x*y; if x<0 then x=x+18446744073709551616
  r[k]=x%4294967296; r[k+1]=x//4294967296; signal DONE
OP_4C: x=r[d[3]]; if x>2147483647 then x=x-4294967296; x=(x*w)//4294967296; if x<0 then x=x+4294967296; r[d[3]]=x; signal DONE
OP_1D: nia=ia+d[7]; y=r[d[4]]; if y>2147483647 then y=y-4294967296; signal DIVD
OP_5D: y=nm[w]; if y>2147483647 then y=y-4294967296
DIVD:
  k=d[3]; if k//2=0 then do; pcode=6; signal PGM; end
  x=r[k]*4294967296+r[k+1]; if x>9223372036854775807 then x=x-18446744073709551616
  if y=0 then do; pcode=9; signal PGM; end
  t=x%y; z=x//y; if t>2147483647|t<-2147483648 then do; pcode=9; signal PGM; end
  if t<0 then t=t+4294967296; if z<0 then z=z+4294967296; r[k]=z; r[k+1]=t; signal DONE

/* logic */
OP_14: nia=ia+d[7]; w=cw[r[d[4]]]
OP_54: x=nm[bitand(cw[r[d[3]]],w)]; r[d[3]]=x; cc=(x\=0); signal DONE
OP_16: nia=ia+d[7]; w=cw[r[d[4]]]
OP_56: x=nm[bitor(cw[r[d[3]]],w)]; r[d[3]]=x; cc=(x\=0); signal DONE
OP_17: nia=ia+d[7]; if d[3]=d[4] then do; r[d[3]]=0; cc=0; signal DONE; end; w=cw[r[d[4]]]
OP_57: x=nm[bitxor(cw[r[d[3]]],w)]; r[d[3]]=x; cc=(x\=0); signal DONE
OP_91: x=bitand(w,d[9]); if x=="00"x then cc=0; else if x==d[9] then cc=3; else cc=1; ia=nia; signal NEXT
OP_95: if w==d[9] then cc=0; else if w<<d[9] then cc=1; else cc=2; ia=nia; signal NEXT
OP_94: v=bitand(w,d[9]); signal SILOG
OP_96: v=bitor(w,d[9]); signal SILOG
OP_97: v=bitxor(w,d[9])
SILOG:
  q=sd[ea%2048+1]; if q\==.nil then mem~replaceAt(v,ea+q,1); else if \self~s(ea,v) then signal PGM
  cc=(v\=="00"x); ia=nia; signal NEXT
OP_93: w=self~f(ea,1); if w==.nil then signal PGM; if \self~s(ea,"FF"x) then signal PGM; cc=(w>>="80"x); signal DONE

/* shifts */
OP_88: k=ea//64; if k>31 then r[d[3]]=0; else r[d[3]]=r[d[3]]%p2[k+1]; signal DONE
OP_89: k=ea//64; if k>31 then r[d[3]]=0; else r[d[3]]=r[d[3]]//p2[33-k]*p2[k+1]; signal DONE
OP_8A:
  k=ea//64; x=r[d[3]]
  if x>2147483647 then do; x=x-4294967296; if k>31 then x=-1; else x=-((-x-1)%p2[k+1])-1; end; else if k>31 then x=0; else x=x%p2[k+1]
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
OP_D2: nia=ia+d[7]
  n=d[8]; ea=(r[d[5]]+d[6])//16777216; eb=(r[d[9]]+d[10])//16777216
  o=eb//2048; q=ft[eb%2048+1]
  if q\==.nil then if o+n<2049 then do; v=mem~substr(q+o,n); signal MVC2; end
  v=self~f(eb,n); if v==.nil then signal PGM
MVC2:
  k=ea-eb; if k>0 then if k<n then v=copies(v~left(k),n%k+1)~left(n)   /* it runs over its own result */
  signal STORE
OP_D5: nia=ia+d[7]
  n=d[8]; ea=(r[d[5]]+d[6])//16777216; eb=(r[d[9]]+d[10])//16777216
  q=ft[ea%2048+1]; if q\==.nil & ea//2048+n<2049 then v=mem~substr(q+ea//2048,n); else do; v=self~f(ea,n); if v==.nil then signal PGM; end
  q=ft[eb%2048+1]; if q\==.nil & eb//2048+n<2049 then w=mem~substr(q+eb//2048,n); else do; w=self~f(eb,n); if w==.nil then signal PGM; end
  if v==w then cc=0; else if v<<w then cc=1; else cc=2; signal DONE
OP_D4: OP_D6: OP_D7: OP_D1: OP_D3: nia=ia+d[7]
  n=d[8]; ea=(r[d[5]]+d[6])//16777216; eb=(r[d[9]]+d[10])//16777216
  if ea=eb then if d[2]=="OP_D7" then do; v=copies("00"x,n); q=sd[ea%2048+1]; if q\==.nil & ea//2048+n<2049 then mem~replaceAt(v,ea+q,n); else if \self~s(ea,v) then signal PGM; cc=0; signal DONE; end        /* the usual way to clear */
  q=ft[ea%2048+1]; if q\==.nil & ea//2048+n<2049 then v=mem~substr(q+ea//2048,n); else do; v=self~f(ea,n); if v==.nil then signal PGM; end
  q=ft[eb%2048+1]; if q\==.nil & eb//2048+n<2049 then w=mem~substr(q+eb//2048,n); else do; w=self~f(eb,n); if w==.nil then signal PGM; end
  k=ea-eb; if k>0 & k<n then do                            /* byte after byte, where the operands overlap */
    all=w~left(k)||v; do i=1 to n; all=all~overlay(self~logic(d[2],v~subchar(i),all~subchar(i)),k+i); end; v=all~substr(k+1,n)
  end
  else v=self~logic(d[2],v,w)
  q=sd[ea%2048+1]; if q\==.nil & ea//2048+n<2049 then mem~replaceAt(v,ea+q,n); else if \self~s(ea,v) then signal PGM
  if d[2]\=="OP_D1" then if d[2]\=="OP_D3" then cc=(v\==copies("00"x,n)); signal DONE
OP_E8: nia=ia+d[7]
  n=d[8]; ea=(r[d[5]]+d[6])//16777216; eb=(r[d[9]]+d[10]-n+1+16777216)//16777216
  v=self~f(eb,n); if v==.nil then signal PGM; v=v~reverse; signal STORE
OP_E5: nia=ia+d[7];                                                     /* TPROT, the only one of this family here */
  if d[8]\=2 then do; d[2]="E5"d2x(d[8]-1,2); signal OPEX; end
  if amwp//2 then do; pcode=2; signal PGM; end
  ea=(r[d[5]]+d[6])//16777216; k=(r[d[9]]+d[10])%16//16; x=self~real(ea); if x<0 then do; cc=3; signal DONE; end
  z=keys~subchar(self~absolute(x)%2048+1)~c2d; if k=0 | z%16=k then cc=0; else cc=1+(z%8)//2; signal DONE
/* TR and TRT look at those bytes of the table that they need, and at no others: a table at the end of storage may be shorter than 256.
   The PL/I (F) compiler has one like that. The whole table is only the quick way; where it is not to be had, it goes byte after byte. */
OP_DC: nia=ia+d[7]
  n=d[8]; ea=(r[d[5]]+d[6])//16777216; eb=(r[d[9]]+d[10])//16777216
  v=self~f(ea,n); if v==.nil then signal PGM
  k=(eb-ea+16777216)//16777216; if k<n | k>16777216-256 then w=.nil; else w=self~f(eb,256)
  if w\==.nil then do; v=v~translate(w); signal STORE; end
  nullify=0; w=""                                           /* what the quick way met does not count. The table may lie in what is being translated. Nothing is stored before every byte is there */
  do i=1 to n
    x=eb+v~subchar(i)~c2d; k=(x-ea+16777216)//16777216
    if k<i-1 then b=w~subchar(k+1); else do; b=self~f(x,1); if b==.nil then signal PGM; end; w=w||b
  end
  v=w; signal STORE
OP_DD: nia=ia+d[7]
  n=d[8]; ea=(r[d[5]]+d[6])//16777216; eb=(r[d[9]]+d[10])//16777216
  v=self~f(ea,n); if v==.nil then signal PGM; w=self~f(eb,256)
  if w\==.nil then do; v=v~translate(w); k=v~verify("00"x); end
  else do; nullify=0; k=0; w=""; do i=1 to n until b\=="00"x; b=self~f(eb+v~subchar(i)~c2d,1); if b==.nil then signal PGM; w=w||b; if b\=="00"x then k=i; end; v=w; end
  if k=0 then do; cc=0; signal DONE; end
  t=v~subchar(k)~c2d; r[2]=r[2]%16777216*16777216+(ea+k-1)//16777216; r[3]=r[3]%256*256+t; cc=1+(k=n); signal DONE
OP_0E: nia=ia+d[7]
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
OP_0F: nia=ia+d[7]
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
  x=.S370Bytes~whole(h); if s="B"|s="D" then x=-x
  if x>2147483647|x<-2147483648 then do; pcode=9; y=x//4294967296; if y<0 then y=y+4294967296; r[d[3]]=y; signal PGM; end
  if x<0 then x=x+4294967296; r[d[3]]=x; signal DONE
OP_F0: OP_F1: OP_F2: OP_F3: OP_F8: OP_F9: OP_FA: OP_FB: OP_FC: OP_FD: nia=ia+d[7]
  n=d[3]; k=d[4]; ea=(r[d[5]]+d[6])//16777216; eb=(r[d[9]]+d[10])//16777216; op=d[2]
  if op=="OP_F0" then do; k=0; w=""; end
  else do; w=self~f(eb,k); if w==.nil then signal PGM; end
  v=self~f(ea,n); if v==.nil then signal PGM
  t=self~decimal(op,v,w,n,k,eb,d[4]-1)                     /* bytes, condition code or -1, program code or 0 */
  if t[3]\=0 then if t[1]=="" then do; pcode=t[3]; signal PGM; end
  if t[1]\=="" then if \self~s(ea,t[1]) then signal PGM
  if t[2]>=0 then cc=t[2]
  if t[3]\=0 then do; pcode=t[3]; signal PGM; end; signal DONE
OP_DE: OP_DF: nia=ia+d[7]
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
OP_24: OP_25: OP_26: OP_27: OP_29: OP_2A: OP_2B: OP_2C: OP_2D: OP_2E: OP_2F: OP_34: OP_35: OP_36: OP_37: OP_39: OP_3A: OP_3B: OP_3C: OP_3D: OP_3E: OP_3F: nia=ia+d[7]
OP_67: OP_69: OP_6A: OP_6B: OP_6C: OP_6D: OP_6E: OP_6F: OP_79: OP_7A: OP_7B: OP_7C: OP_7D: OP_7E: OP_7F:
  op=d[2]~right(2); if op<<"40" then do; k=d[4]; if k>7 | k//2=0 then do; pcode=6; signal PGM; end; w=f[k]; end; else k=1
  if d[3]>7 | d[3]//2=0 then do; pcode=6; signal PGM; end
  b=""; if wordpos(op,"25 26 36 37")>0 then do; if k//4\=1 then do; pcode=6; signal PGM; end; b=f[k+2]; end
  if wordpos(op,"26 27 36 37 67")>0 then if d[3]//4\=1 then do; pcode=6; signal PGM; end
  a2=""; if wordpos(op,"26 36 37")>0 then a2=f[d[3]+2]
  t=.S370Float~do(op,f[d[3]]||a2,w||b,pm)                  /* bytes or "", condition code or -1, program code or 0 */
  if t[1]~length=16 then do; f[d[3]]=t[1]~left(8); f[d[3]+2]=t[1]~right(8); end; else if t[1]\=="" then f[d[3]]=t[1]||f[d[3]]~substr(t[1]~length+1)
  if t[2]>=0 then cc=t[2]; if t[3]\=0 then do; pcode=t[3]; signal PGM; end; signal DONE
OP_28: nia=ia+d[7]; f[d[3]]=f[d[4]]; signal DONE
OP_38: nia=ia+d[7]; f[d[3]]=f[d[4]]~left(4)||f[d[3]]~right(4); signal DONE
OP_68: f[d[3]]=w; signal DONE
OP_78: f[d[3]]=w||f[d[3]]~right(4); signal DONE
OP_60: v=f[d[3]]; signal STORE
OP_70: v=f[d[3]]~left(4); signal STORE
OP_20: OP_21: OP_22: OP_23: OP_30: OP_31: OP_32: OP_33: nia=ia+d[7]
  n=8; if d[2]~subchar(4)="3" then n=4; x=f[d[4]]~left(n); s=x~subchar(1)>>="80"x
  select case d[2]~right(1); when 0 then s=0; when 1 then s=1; when 2 then nop; otherwise s=\s; end
  h=bitand(x~subchar(1),"7F"x); if s then h=bitor(h,"80"x); x=x~overlay(h,1); f[d[3]]=x||f[d[3]]~substr(n+1)
  if x~substr(2)==copies("00"x,n-1) then cc=0; else cc=2-s; signal DONE

/* control */
OP_0A: nia=ia+d[7]; r1=d2c(d[8],1); ia=nia
  if ecm then mem~replaceAt("00"x||d2c(d[7],1)||"00"x||r1,self~absolute(136)+1,4)
  self~swapPsw(32,96,d[8],nia,d[7]%2); signal NEXT
OP_04: nia=ia+d[7]; x=r[d[3]]%16777216; cc=(x%16)//4; pm=x//16; signal DONE
OP_44:
  if ea//2 then do; pcode=6; signal PGM; end
  w=self~f(ea,6); if w==.nil then do; w=self~f(ea,2); if w==.nil then signal PGM; if w~subchar(1)>>="40"x then signal PGM; w=w||"00000000"x; end
  if w~subchar(1)=="44"x then do; pcode=3; signal PGM; end
  if d[3]\=1 then w=w~overlay(bitor(w~subchar(2),d2c(r[d[3]],1)),2)
  d=exd[w]; if d==.nil then do; d=self~decode(w,1); if exd~items>5000 then exd=.directory~new; exd[w]=d; end
  signal value d[1]
OP_AC: OP_AD:                                              /* STNSM, STOSM: masks off, masks on */
  if amwp//2 then do; pcode=2; signal PGM; end
  v=bc[smask+1]; q=sd[ea%2048+1]; if q\==.nil then mem~replaceAt(v,ea+q,1); else if \self~s(ea,v) then signal PGM
  if d[2]=="OP_AC" then x=bitand(v,d[9]); else x=bitor(v,d[9]); if x==v then signal DONE
  if self~newMask(nm[x]) then signal DONE; signal PGM
OP_80: OP_82: OP_08: OP_09: OP_B6: OP_B7: OP_B1: OP_AE: OP_9C: OP_9D: OP_9E: OP_9F: OP_B2: nia=ia+d[7]
  if amwp//2 then if d[2]\=="OP_B2" | (d[8]\=5 & d[8]\=34) then do; pcode=2; signal PGM; end      /* STCK and IPM are for everybody */
  if d[2]=="OP_82" then do
    if ea//8\=0 then do; pcode=6; signal PGM; end
    q=ft[ea%2048+1]; if q\==.nil then w=mem~substr(q+ea//2048,8); else do; w=self~f(ea,8); if w==.nil then signal PGM; end
    if self~loadPsw(w) then do; nia=ia; il=0; pcode=6; signal PGM; end
    signal NEXT
  end
  t=self~control(d,ea,nia)
  if t=1 then signal DONE
  if t=2 then signal REFUSE
  signal PGM
OP_83: nia=ia+d[7]                                         /* DIAGNOSE is for whoever built the machine: here the way to the coupling facility, S370Sysplex.cls */
  if coupling==.nil then if ea=3073 & \(amwp//2) then do; if \self~s((r[d[3]]//16777216+15)//16777216,"04"x) then signal PGM; cc=3; signal DONE; end      /* who asks whether there is a sysplex gets an answer: there is none */
  if coupling==.nil then do; ic=ic-1; reason="DIAGNOSE" d[11]~c2x "at" d2x(ia,6); return "REFUSED"; end
  if amwp//2 then do; pcode=2; signal PGM; end
  t=coupling~couple(self,ea,r[d[3]]//16777216); if t<0 then do; pcode=-t; signal PGM; end
  cc=t; signal DONE
OP_BA:
  if ea//4\=0 then do; pcode=6; signal PGM; end
  q=ft[ea%2048+1]; if q\==.nil then w=mem~substr(q+ea//2048,4); else do; w=self~f(ea,4); if w==.nil then signal PGM; end
  x=nm[w]; if x\=r[d[3]] then do; r[d[3]]=x; cc=1; signal DONE; end
  q=sd[ea%2048+1]; if q\==.nil then mem~replaceAt(cw[r[d[4]]],ea+q,4); else if \self~s(ea,cw[r[d[4]]]) then signal PGM; cc=0; signal DONE
OP_BB:
  if ea//8\=0 | d[3]//2=0 | d[4]//2=0 then do; pcode=6; signal PGM; end
  q=ft[ea%2048+1]; if q\==.nil then w=mem~substr(q+ea//2048,8); else do; w=self~f(ea,8); if w==.nil then signal PGM; end
  x=nm[w~left(4)]; y=nm[w~right(4)]; if x=r[d[3]] then if y=r[d[3]+1] then do
    v=cw[r[d[4]]]||cw[r[d[4]+1]]; q=sd[ea%2048+1]; if q\==.nil then mem~replaceAt(v,ea+q,8); else if \self~s(ea,v) then signal PGM; cc=0; signal DONE
  end
  r[d[3]]=x; r[d[3]+1]=y; cc=1; signal DONE
OP_AF:
  if d[8]>15 then do; pcode=6; signal PGM; end
  if \((c[9]%(2**(15-d[8])))//2) then signal DONE
  mem~replaceAt("00"x||d2c(d[8],1),self~absolute(148)+1,2); mem~replaceAt("00"x||d2c(ea,3),self~absolute(156)+1,4); pcode=64; signal PGM

/* the ends that are not DONE */
SPECX: nia=ia+d[7]; pcode=6; signal PGM
OPEX: nia=ia+d[7]
  k=d[11]~left(2)~c2x "at" d2x(ia,6); if odd[k]==.nil then odd[k]=1; else odd[k]=odd[k]+1; pcode=1; signal PGM
REFUSE:
  ic=ic-1; reason=d[2] d[11]~c2x "at" d2x(ia,6); return "REFUSED"
PGM:
  if il=="" then il=d[7]
  if nullify then at=ia; else at=nia
  if ecm then do
    mem~replaceAt("00"x||d2c(il,1)||d2c(pcode,2),self~absolute(140)+1,4)
    if pcode>15 & pcode<19 then mem~replaceAt(d2c(tea,4),self~absolute(144)+1,4)
  end
  if trace\==.nil then trace~interrupt("PGM",pcode,ia,self)
  self~swapPsw(40,104,pcode,at,il%2); nullify=0; il=""; signal NEXT

/* what the stored operations of S370Paths.cls share: B_FIRST and B_LATE have taken the count back, B_STEP has not */
B_FIRST: B_LATE: ic=ic+1
B_STEP: signal value d[15]

EVENT:
  if ic>=limit then do; if held then self~takeBack; return "LIMIT"; end
  t=self~event; if t\=="" then do; if held then self~takeBack; return t; end
  signal NEXT2

/* TIO and a branch back to it, until the channel is ready: MVS does that 600,000 times while it is loaded. Nothing can change before the next event or
   before the next work of a channel is due, so all these turns are counted at once: the same number of instructions, the same clock, the same state.
   Only with the block engine, so that stepping stays the thing it is compared with */
::method stare private
  expose engine trace r ia ic skew stop channels
  if engine==.nil | trace\==.nil | ia//2048>2040 then return
  x=self~f(ia+4,4); if x==.nil then return; if x~left(1)\=="47"x then return; x=x~c2x~substr(3); if x2d(x~left(1))%2//2=0 then return            /* BC with the bit for busy */
  t=x2d(x~right(3)); do n over .array~of(x2d(x~subchar(2)),x2d(x~subchar(3))); if n>0 then t=t+r[n+1]; end; if t//16777216\=ia then return
  k=min((channels~nextDue-skew-ic-1)%2,(stop-ic)%2); if k>0 then ic=ic+2*k

/* old PSW out, new PSW in */
::method swapPsw
  expose mem
  use arg old,new,code,at,ilc
  mem~replaceAt(self~pswString(code,at,ilc),self~absolute(old)+1,8); self~changed(self~absolute(old),8)
  return self~loadPsw(mem~substr(self~absolute(new)+1,8))

/* interrupts, timers and channel work; sets the next moment to look */
::method event
  expose ic skew stop limit amwp smask ecm c channels extpend ctmr ctmrIc ckc itIc mem ia trace horizon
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
      if code<0 then if (y%32)//2 then if extpend~hasItem(32) then do; code=32; extpend~removeItem(32); end       /* the first of the lines from other machines */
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
      if horizon>0 then if next>horizon then do; self~napFor=next-max(now,horizon); if horizon>now then skew=skew+horizon-now; return "SLEEP"; end      /* others share this clock */
      if next-now>600000000 then if \channels~busy then return "IDLE"        /* nothing for a minute: ask the operator */
      if self~paced then if next-now>50000 then do; self~napFor=next-now; return "NAP"; end      /* let the clock on the wall catch up */
      skew=skew+next-now; iterate
    end
    stop=min(limit,next-skew); if stop<=ic then stop=ic+1
    return ""
  end
/* privileged instructions: 1 done, 0 program interruption, 2 refused */
::method control
  expose mem r c keys prefix ecm smask pkey amwp cc pm ic pcode tea ctmr ctmrIc ckc skew channels cpuid dat todbase nullify cva
  use arg d,ea,nia
  op=d[2]~right(2); a=d[3]; b=d[4]
  select case op
    when "80" then do; w=self~f(ea,1); if w==.nil then return 0; return self~newMask(self~class~numbers[w]); end
    when "08" then do
      if r[b]//16\=0 then do; pcode=6; return 0; end
      x=self~absolute(r[b]//16777216)%2048+1; keys~replaceAt(d2c((r[a]//256)%2*2,1),x,1); self~forget(x); return 1
    end
    when "09" then do
      if r[b]//16\=0 then do; pcode=6; return 0; end
      k=keys~subchar(self~absolute(r[b]//16777216)%2048+1)~c2d; if \ecm then k=k%8*8; r[a]=r[a]%256*256+k; return 1
    end
    when "B7" then do
      if ea//4\=0 then do; pcode=6; return 0; end
      n=(b-a+16)//16+1; w=self~f(ea,n*4); if w==.nil then return 0
      k=a; do i=1 to n*4 by 4; c[k]=self~class~numbers[w~substr(i,4)]; k=k+1; if k>16 then k=1; end; self~setctx; return 1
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
    when "9D" then do; cc=channels~test(ea//65536,self,ic+skew,d[8]//2); if cc=2 then if d[8]//2=0 then self~stare; return 1; end
    when "9E" then do; cc=channels~halt(ea//65536,self,ic+skew); return 1; end
    when "9F" then do; cc=channels~testChannel(ea//65536); return 1; end
    otherwise nop
  end
  /* the last byte of the code: B200 and so on, as a number */
  if d[8]=10 then do; pkey=(ea//256)%16; self~setctx(1); return 1; end
  select case d[8]
    when 0,1 then do; if ea=0 then cc=0; else cc=3; return 1; end       /* channel set 0 is ours */
    when 2 then return self~s(ea,cpuid)
    when 3 then do; x=channels~channelId((ea%256)//256); if x=="" then do; cc=3; return 1; end; mem~replaceAt(x,self~absolute(168)+1,4); cc=0; return 1; end
    when 4 then do; w=self~f(ea,8); if w==.nil then return 0; todbase=0; todbase=w~c2d-self~tod; cc=0; self~setctx; return 1; end
    when 5 then do; v=d2c(self~tod,8); if \self~s(ea,v) then return 0; cc=0; return 1; end
    when 6 then do; w=self~f(ea,8); if w==.nil then return 0; ckc=w~c2d; self~setctx; return 1; end
    when 7 then return self~s(ea,d2c(ckc,8))
    when 8 then do; w=self~f(ea,8); if w==.nil then return 0; ctmr=w~c2d(8); ctmrIc=ic+skew; self~setctx; return 1; end
    when 9 then return self~s(ea,d2c(self~cpuTimer,8))
    when 11 then do; r[3]=r[3]%256*256+pkey*16; return 1; end
    when 13 then do; self~flush; return 1; end
    when 16 then do; w=self~f(ea,4); if w==.nil then return 0; prefix=self~class~numbers[w]//16777216%4096*4096; self~flush; return 1; end
    when 17 then return self~s(ea,d2c(prefix,4))
    when 18 then return self~s(ea,"0000"x)
    when 19 then do; x=self~absolute(ea)%2048+1; k=keys~subchar(x)~c2d; cc=(k%2)//4; keys~replaceAt(d2c(k%8*8+(k%2//2)*2,1),x,1); self~forget(x); return 1; end
    when 41,42,43 then do             /* the extended key instructions: a block of 4096 bytes has both its keys treated alike */
      q=d[11]~subchar(4)~c2d; i=q%16+1; x=self~absolute((r[q//16+1]//16777216)%4096*4096)%2048+1; k=c2d(bitor(keys~subchar(x),keys~subchar(x+1)))
      if d[8]=41 then do; r[i]=r[i]%256*256+k; return 1; end
      if d[8]=42 then do; cc=(k%2)//4; k=k%8*8+(k%2//2)*2; end; else k=(r[i]//256)%2*2
      keys~replaceAt(d2c(k,1)~copies(2),x,2); self~forget(x); self~forget(x+1); return 1
    end
    when 34 then do; k=d[11]~subchar(4)~c2d%16+1; r[k]=(cc*16+pm)*16777216+r[k]//16777216; return 1; end
    when 33 then do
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
  e=self~class~numbers[mem~substr(self~absolute(a)+1,4)]; px=(v//ss)%ps
  if px*16%(ss%ps)>e%268435456 then return -1
  return (e//16777216)%8*8+px*2
::method external; expose extpend; use arg code; if \extpend~hasItem(code) then extpend~append(code); self~setctx
::method within private; use arg v,w; if v=w then return 1; return bitand(self~class~bytes[v+1],bitxor(self~class~bytes[w+1],"FF"x))=="00"x        /* mask v allows nothing that w does not */
::method newMask private
  expose smask ecm dat pcode
  use arg v
  if ecm then do; if bitand(d2c(v,1),"B8"x)\=="00"x then do; smask=v; pcode=6; return 0; end; dat=(v%4)//2; end
  quiet=self~within(v,smask); smask=v; self~setctx(quiet); return 1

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
  if op\=="OP_F8" then do; a=a~strip("L","0"); if a=="" then a=0; if sa="B"|sa="D" then a=-a; end
  if op=="OP_F0" then do                                   /* SRP */
    if round>9 then return .array~of("",-1,7)
    s=shift//64; if s>31 then do; s=64-s; x=(abs(a)+round*10**(s-1))%(10**s); if a<0 then x=-x; end; else x=a*10**s
    neg=a<0
  end
  else do
    sb=b~right(1); b=b~left(b~length-1); if \b~datatype("W") | sb~datatype("W") then return .array~of("",-1,7)
    b=b~strip("L","0"); if b=="" then b=0; if sb="B"|sb="D" then b=-b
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
::requires "S370Bytes.cls"
