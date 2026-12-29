/* S370Paths.cls - stored operations: paths the guest takes often, each translated once into ooRexx that goes from its start to its end in one go.
   Idea and architecture: Tom Dyer, 27 December 2026: profile first, find the starts and ends of behaviour, store them under a key, then
   switch between learning, step by step, and operating, by jumps. Code: Claude (Opus 5.6).

   Learning:   p=.S370Paths~new; p~learn(cpu); cpu~run(n); cpu~trace=.nil; p~save(path)
   Operating:  p=.S370Paths~load(path); p~install   before the machine is made; afterwards  machine~cpu~paths=p

   The key of a path is its address and the bytes of its code. A path starts where a branch often goes to and follows what was seen, inside one
   2048-byte block. In the translation every place where things may go another way leaves to the stepping processor: another
   branch, a translation of an address that is not at hand, an overflow, a store into its own code. All results before that
   place are in the registers and in storage, in order, so leaving is always safe. The condition code is worked out only when somebody
   looks at it or the path is left. A path is not begun when an interruption or a timer may come before its end. */
::options digits 20
::class S370Paths public
::constant module_version "0.4-dev21"
::constant module_lastChanged "2026-12-27"
::attribute hot                                            /* so often a branch must have come here */
::attribute most                                           /* instructions in a path */
::attribute table get                                      /* address -> array of paths: label, instructions, code ranges */
::attribute lines
::method init; expose table lines; self~hot=40; self~most=90; table=.directory~new; lines=.array~new
::method items; expose table; n=0; do x over table~allItems; n=n+x~items; end; return n
/* ---- learning ---- */
::method learn; expose cpu rec next came; use arg cpu; rec=.nil; next=-1; came=.directory~new; cpu~trace=self
::method note
  expose cpu rec next came
  use arg ia,d,r,cpu
  if rec\==.nil then do
    s=rec[1]; if ia=s[1] then do; self~store(ia,1); end
    else if ia%2048\=s[1]%2048 | rec~items>=self~most then self~store(ia,0); else if \self~can(d) then self~store(ia,0); else do; rec~append(.array~of(ia,d)); next=ia+d[7]; return; end
  end
  if ia\=next then do; x=d[16]; if x==.nil then x=0; x=x+1; d[16]=x; if x>=self~hot then came[ia]=x; if x=self~hot then if self~can(d) then rec=.array~of(.array~of(ia,d)); end
  next=ia+d[7]
::method event
::method interrupt; expose rec next; use arg kind; if rec\==.nil then do; rec[1][2][16]=self~hot-1; rec=.nil; end; next=-1
::method can class; expose set; use arg d; if \var("set") then do; set=.set~new
    do c over "05 06 07 10 11 12 13 14 15 16 17 18 19 1A 1B 1E 1F 40 41 42 43 45 46 47 48 49 4A 4B 4C 50 54 55 56 57 58 59 5A 5B 5E 5F 86 87 88 89 8A 90 91 92 94 95 96 97 98 BE BF D2 D4 D5 D6 D7"~makearray(" "); set~put(x2c(c)); end; end
  return set~hasIndex(d[11]~subchar(1)) & d[1]\=="SPECX" & d[1]\=="OPEX"
::method can; use arg d; return self~class~can(d)
/* keep only the paths that were worth most in the learning run: instructions times how often their start was come to. A large collection
   slows the interpreter down, because all its text is walked over at each collection of garbage. */
::method keep
  expose table lines cpu
  use arg n
  a=.array~new; do s over table~allIndexes; x=table[s]; k=self~times(s); do y over x; a~append(right(k*y[2]%x~items,12,0) y[1]); end; end
  a=a~sortWith(.DescendingComparator~new); ok=.set~new; do i=1 to min(n,a~items); ok~put(a[i]~word(2)); end
  do s over table~allIndexes; b=.array~new; do y over table[s]; if ok~hasIndex(y[1]) then b~append(y); end; if b~items=0 then table~remove(s); else table[s]=b; end
  b=.array~new; on=.false; do l over lines; if l~left(2)=="B_" then on=ok~hasIndex(l~makearray(":")[1]~changestr("_L","")); if on then b~append(l); end; lines=b
::method times private; expose came; use arg s; k=came[s]; if k==.nil then return 1; return k

/* ---- the collection as a file ---- */
::method save
  expose table lines
  use arg path
  call SysFileDelete path; o=.stream~new(path); o~open("write replace"); o~lineout("S370PATHS/2" .S370Cpu~behaviour)
  do s over table~allIndexes~sort; do x over table[s]; t="PATH" d2x(s,6) x[1] x[2]; do c over x[3]; t=t d2x(c[1],6)":"c[2]; end; o~lineout(t); end; end
  o~lineout("CODE"); do l over lines; o~lineout(l); end; o~close
::method load class
  use arg path
  s=.stream~new(path); if s~query("exists")=="" then raise syntax 40.900 array("no paths" path)
  me=self~new; code=.false; do l over s~arrayin
    if code then do; me~lines~append(l); iterate; end; if l=="CODE" then do; code=.true; iterate; end
    parse var l kind at label n rest
    if kind="S370PATHS/1" then raise syntax 40.900 array("these paths are of an older version, learn them again:" path); if kind="S370PATHS/2" then do; if at\=.S370Cpu~behaviour then raise syntax 40.900 array("these paths are for version" at); iterate; end
    c=.array~new; do x over rest~makearray(" "); parse var x h ":" b; c~append(.array~of(x2d(h),b)); end
    h=x2d(at); if me~table[h]==.nil then me~table[h]=.array~new; me~table[h]~append(.array~of(label,n,c))
  end
  s~close; return me
/* give the processor class a run that knows the paths; processors made from now on have it */
::method install
  expose lines
  src=.S370Cpu~method("RUN")~source; i=0; do k=1 to src~items; if src[k]~strip=="B_NONE:" then i=k; end
  if i>0 then src=src~section(1,i-1); src~append("B_NONE:"); src~append("  signal NEXT"); src~appendAll(lines); if src[1]~strip\=="numeric digits 20" then src~insert("  numeric digits 20",exposeEnd(src)); .S370Cpu~define("RUN",src)
/* a decoded instruction at this address: is there a path for the code that is here now? */
::method find
  expose table
  use arg ia,mem,q
  t=table[ia]; if t==.nil then return .nil
  do x over t; ok=.true; do c over x[3]; if mem~substr(q+c[1]//2048,c[2]~length%2)~c2x\==c[2] then do; ok=.false; leave; end; end; if ok then return x; end
  return .nil
/* ---- translating ---- */
::method store private
  expose rec table lines cpu
  use arg to,loop
  p=rec; rec=.nil; if p~items<3 then return; s=p[1][1]
  if table[s]==.nil then table[s]=.array~new; code=.array~new; b=""; from=-1; at=-1
  a=.array~new; seen=.directory~new; do x over p; if seen[x[1]]==.nil then do; seen[x[1]]=1; a~append(d2x(x[1],6) x[2][11]~c2x); end; end
  do x over a~sort; parse var x h c; h=x2d(h); if h\=at then do; if b\=="" then code~append(.array~of(from,b)); from=h; b=""; end; b=b||c; at=h+c~length%2; end; code~append(.array~of(from,b))
  do x over table[s]; if same(x[3],code) then return; end
  label="B_"d2x(s,6)"_"table[s]~items+1; t=.S370Translation~new(label,p,to,loop); lines~appendAll(t~lines); table[s]~append(.array~of(label,p~items,code))
::routine same; use arg a,b; if a~items\=b~items then return .false; do i=1 to a~items; if a[i][1]\=b[i][1] | a[i][2]\==b[i][2] then return .false; end; return .true


::routine exposeEnd; use arg a; i=1; do while a[i]~strip~right(1)=="-"; i=i+1; end; return i                /* EXPOSE stays first */

/* ---- one path to ooRexx ---- */
::class S370Translation public
::attribute lines
::method init
  expose lines cc n label known count
  use arg label,p,to,loop
  self~loop=loop; lines=.array~new; cc=.nil; known=.directory~new; count=p~items; start=p[1][1]
  self~put(label":")
  self~put("  if ia\=="start "then signal B_STEP; if dv[cbase%2048+1]\==d[14] then signal B_STEP; ic=ic-1; if ic+"count">stop then signal B_LATE")
  if loop then self~put(label"_L:")
  do n=0 to count-1; ia=p[n+1][1]; d=p[n+1][2]; if n<count-1 then next=p[n+2][1]; else next=to; self~one(ia,d,next); end
  self~settle
  if loop then self~put("  ia="start"; ic=ic+"count"; if ic+"count"<=stop then signal" label"_L; signal NEXT"); else if \self~ended then self~put("  ia="to"; ic=ic+"count"; signal NEXT")
::attribute ended
::attribute loop
::method put private; expose lines; use arg s; lines~append(s)
::method uninit
/* leave: everything before instruction n+more is done */
::method out private
  expose n cc
  use arg at,more=0
  if n+more=0 then return "signal B_FIRST"
  s="do;"; if cc\==.nil then s=s cc[5]";"; return s "ia="at"; ic=ic+"n+more"; signal NEXT; end"
::method settle private; expose cc; if cc\==.nil then self~put("  "cc[5]); cc=.nil                /* the condition code itself */
::method address private                                   /* text of an address */
  use arg x,b,disp
  s=""; if x\=17 then s="r["||x"]"; if b\=17 then if s=="" then s="r["||b"]"; else s=s"+r["||b"]"; if s=="" then return disp//16777216; if disp\=0 then s=s"+"disp; return "("s")//16777216"
::method get private                                       /* n bytes from storage to w */
  use arg at,ea,l,to="w"
  if l=1 then self~put("  ea="ea"; q=fd[ea%2048+1]; if q==.nil then" self~out(at)"; "to"=mem~subchar(ea+q)")
  else if l=4 then self~put("  ea="ea"; q=fd[ea%2048+1]; if q==.nil then" self~out(at)"; if ea//4\=0 then" self~out(at)"; "to"=mem~substr(ea+q,4)")
  else self~put("  ea="ea"; o=ea//2048; q=ft[ea%2048+1]; if q==.nil | o>"2048-l "then" self~out(at)"; "to"=mem~substr(q+o,"l")")
::method set private                                       /* v to storage */
  use arg at,ea,l,after,v="v"
  self~put("  ea="ea"; o=ea//2048; q=st[ea%2048+1]; if q==.nil | o>"2048-l "then" self~out(at))
  self~store(l,after,v)
::method store private
  use arg l,after,v
  self~put("  mem~replaceAt("v",q+o,"l"); if dc[q%2048+1]\==.nil then do; self~changed(q+o-1,"l"); if dv[cbase%2048+1]\==d[14] then" self~out(after,1)"; end")
/* conditions, never two true at once: texts for condition code 0 to 3, "" where it cannot be; 5 is what sets cc */
::method cond private
  expose cc
  use arg c0,c1,c2,c3
  s=""; c=.array~of(c0,c1,c2,c3); last=-1; do i=1 to 4; if c[i]\=="" then last=i; end
  do i=1 to 4; if c[i]=="" then iterate; if i=last then s=s "cc="i-1; else s=s "if" c[i] "then cc="i-1"; else"; end
  c[5]=s~strip; cc=c
::method test private                                      /* the text that is true when the branch is taken */
  expose cc
  use arg m
  if cc==.nil then do; t=""; do i=0 to 3; if (m%(2**(3-i)))//2 then t=t"|cc="i; end; return t~substr(2); end
  yes=.array~new; no=.array~new; do i=1 to 4; if cc[i]=="" then iterate; if (m%(2**(4-i)))//2 then yes~append(cc[i]); else no~append(cc[i]); end
  if no~items=0 then return "1"; if yes~items=0 then return "0"
  if yes~items<=no~items then return yes~makestring("L"," | "); return "\("no~makestring("L"," | ")")"
::method goes private                                      /* a branch that was taken when seen: to the place seen, or out */
  expose known
  use arg target,next,regs
  k=target":"next; ok=known[k]\==.nil; if \target~datatype("W") & \ok then do; self~put("  t="target"; if t\="next "then" self~out("t",1)); known[k]=regs; end
::method lose private; expose known; use arg k; do i over known~allIndexes; if wordpos(k,known[i])>0 then known~remove(i); end                    /* register k is another one now */
/* ---- one instruction ---- */
::method one private
  expose n cc count
  use arg ia,d,next
  self~ended=0; op=d[11]~subchar(1)~c2x; a=d[3]; b=d[4]; nia=ia+d[7]; R="r["a"]"; x="x"n; y="y"n; last=(n=count-1 & \self~loop)
  if d[7]=4 then if op<<"80" then ea=self~address(b,d[5],d[6]); else ea=self~address(17,d[5],d[6]); if d[7]=6 then do; ea=self~address(17,d[5],d[6]); eb=self~address(17,d[9],d[10]); end
  select case op
    when "18" then do; self~put("  "R"=r["||b"]"); self~lose(a); end
    when "41" then do; self~put("  "R"="ea); self~lose(a); end
    when "58" then do; self~get(ia,ea,4); self~put("  "R"=nm[w]"); self~lose(a); end
    when "48" then do; self~get(ia,ea,2); self~put("  w=nm[w]; if w>32767 then w=w+4294901760; "R"=w"); self~lose(a); end
    when "43" then do; self~get(ia,ea,1); self~put("  "R"="R"%256*256+nm[w]"); self~lose(a); end
    when "50" then do; self~put("  v=cw["R"]"); self~set(ia,ea,4,nia); end
    when "40" then do; self~put("  v=cw["R"]~right(2)"); self~set(ia,ea,2,nia); end
    when "42" then do; self~put("  v=bc["R"//256+1]"); self~set(ia,ea,1,nia); end
    when "92" then self~set(ia,ea,1,nia,"'"d2x(d[8],2)"'x")
    when "12" then do; self~put("  "||x"=r["||b"]; "R"="||x); self~lose(a); self~cond(x"=0",x">2147483647","("||x">0 & "||x"<2147483648)",""); end
    when "10" then do; self~put("  "||x"=r["||b"]; if "||x"=2147483648 then" self~out(ia)"; if "||x">2147483647 then "||x"=4294967296-"||x"; "R"="||x); self~lose(a); self~cond(x"=0","","("||x">0 & "||x"<2147483648)",""); end
    when "11" then do; self~put("  "||x"=r["||b"]; if "||x">0 then if "||x"<2147483648 then "||x"=4294967296-"||x"; "R"="||x); self~lose(a); self~cond(x"=0",x">0","",""); end
    when "13" then do; self~put("  "||x"=r["||b"]; if "||x"=2147483648 then" self~out(ia)"; if "||x">0 then "||x"=4294967296-"||x"; "R"="||x); self~lose(a); self~cond(x"=0",x">2147483647","("||x">0 & "||x"<2147483648)",""); end
    when "1A","1B","5A","5B","4A","4B" then do                       /* signed; an overflow leaves before it */
      if op>>"3F" then do; self~get(ia,ea,4-2*(op<<"50")); if op<<"50" then self~put("  y=hm[w]"); else self~put("  y=nm[w]; if y>2147483647 then y=y-4294967296"); end; else self~put("  y=r["||b"]; if y>2147483647 then y=y-4294967296")
      g="+"; if op~right(1)="B" then g="-"
      self~put("  "||x"="R"; if "||x">2147483647 then "||x"="||x"-4294967296; "||x"="||x||g"y; if "||x">2147483647 | "||x"<-2147483648 then" self~out(ia)"; if "||x"<0 then "R"="||x"+4294967296; else "R"="||x); self~lose(a); self~cond(x"=0",x"<0",x">0","")
    end
    when "1E","5E" then do; if op="5E" then do; self~get(ia,ea,4); s="nm[w]"; end; else s="r["||b"]"
      self~put("  "||x"="R"+"s"; "y"=0; if "||x">4294967295 then do; "||x"="||x"-4294967296; "y"=1; end; "R"="||x); self~lose(a); self~cond("("||x"=0 & "y"=0)","("||x">0 & "y"=0)","("||x"=0 & "y"=1)","("||x">0 & "y"=1)"); end
    when "1F","5F" then do; if op="5F" then do; self~get(ia,ea,4); s="nm[w]"; end; else s="r["||b"]"
      self~put("  "||x"="R"-"s"; "y"=1; if "||x"<0 then do; "||x"="||x"+4294967296; "y"=0; end; "R"="||x); self~lose(a); self~cond("",y"=0","("||x"=0 & "y"=1)","("||x">0 & "y"=1)"); end
    when "19","59","49" then do; if op="19" then self~put("  "y"=r["||b"]; if "y">2147483647 then "y"="y"-4294967296"); else do; self~get(ia,ea,4-2*(op="49")); if op="49" then self~put("  "y"=hm[w]"); else self~put("  "y"=nm[w]; if "y">2147483647 then "y"="y"-4294967296"); end
      self~put("  "||x"="R"; if "||x">2147483647 then "||x"="||x"-4294967296"); self~cond(x"="y,x"<"y,x">"y,""); end
    when "15","55" then do; if op="15" then self~put("  "y"=r["||b"]; "||x"="R); else do; self~get(ia,ea,4); self~put("  "y"=nm[w]; "||x"="R); end; self~cond(x"="y,x"<"y,x">"y,""); end
    when "14","16","17","54","56","57" then do
      f="bitand"; if op~right(1)="6" then f="bitor"; if op~right(1)="7" then f="bitxor"
      if op="17" & a=b then do; self~put("  "R"=0; "||x"=0"); self~lose(a); self~cond(x"=0","","",""); end
      else do; if op<<"40" then s="cw[r["||b"]]"; else do; self~get(ia,ea,4); s="w"; end; self~put("  "||x"=nm["f"(cw["R"],"s")]; "R"="||x); self~lose(a); self~cond(x"=0",x">0","",""); end
    end
    when "4C" then do; self~get(ia,ea,2); self~put("  x="R"; if x>2147483647 then x=x-4294967296; x=(x*hm[w])//4294967296; if x<0 then x=x+4294967296; "R"=x"); self~lose(a); end
    when "88" then do; k=ea; self~put("  "R"="R"%(2**(("ea")//64))"); self~lose(a); end
    when "89" then do; self~put("  k=("ea")//64; if k>31 then "R"=0; else "R"=("R"*2**k)//4294967296"); self~lose(a); end
    when "8A" then do; self~put("  k=("ea")//64; "||x"="R"; if "||x">2147483647 then do; "||x"="||x"-4294967296; if k>31 then "||x"=-1; else "||x"=-((-"||x"-1)%(2**k))-1; "R"="||x"+4294967296; end; else do; if k>31 then "||x"=0; else "||x"="||x"%(2**k); "R"="||x"; end"); self~lose(a); self~cond(x"=0",x"<0",x">0",""); end
    when "90" then do; k=(b-a+16)//16+1; s=""; i=a; do k; s=s"||cw[r["i"]]"; i=i+1; if i>16 then i=1; end; self~put("  v="s~substr(3)); self~set(ia,ea,k*4,nia); end
    when "98" then do; k=(b-a+16)//16+1; self~get(ia,ea,k*4); s=" "; i=a; do j=0 to k-1; s=s "r["i"]=nm[w~substr("j*4+1",4)];"; self~lose(i); i=i+1; if i>16 then i=1; end; self~put(s); end
    when "91" then do; self~get(ia,ea,1); m="'"d2x(d[8],2)"'x"; if d[8]=0 then do; self~put("  "||x"=0"); self~cond(x"=0","","",""); end; else do; self~put("  "||x"=bitand(w,"m")"); self~cond(x"=='00'x","("||x"\=='00'x & "||x"\=="m")","",x"=="m); end; end
    when "95" then do; self~get(ia,ea,1,x); m="'"d2x(d[8],2)"'x"; self~cond(x"=="m,x"<<"m,x">>"m,""); end
    when "94","96","97" then do; f="bitand"; if op="96" then f="bitor"; if op="97" then f="bitxor"
      self~get(ia,ea,1); self~put("  "||x"="f"(w,'"d2x(d[8],2)"'x); q=st[ea%2048+1]; if q==.nil then" self~out(ia)"; o=ea//2048"); self~cond(x"=='00'x",x"\=='00'x","",""); self~store(1,nia,x); end
    when "BF" then do; m=x2b(d2x(b-1,1)); k=m~countstr("1"); if k=0 then do; self~get(ia,ea,1); self~put("  "||x"=0"); self~cond(x"=0","","",""); end
      else do; self~get(ia,ea,k,x); s=""; j=0; do i=1 to 4; if m~subchar(i) then do; j=j+1; s=s"||"||x"~subchar("j")"; end; else s=s"||v~subchar("i")"; end; self~put("  v=cw["R"]; "R"=nm["s~substr(3)"]"); self~lose(a)
        z="'"copies("00",k)"'x"; self~cond(x"=="z,x"~subchar(1)>>='80'x","("||x"~subchar(1)<<'80'x & "||x"\=="z")",""); end; end
    when "BE" then do; m=x2b(d2x(b-1,1)); k=m~countstr("1"); if k>0 then do; s=""; do i=1 to 4; if m~subchar(i) then s=s"||z~subchar("i")"; end; self~put("  z=cw["R"]; v="s~substr(3)); self~set(ia,ea,k,nia); end; end
    when "D2" then do; l=d[8]; self~get(ia,eb,l,"v"); self~put("  eb=ea; ea="ea"; k=ea-eb; if k>0 then if k<"l "then" self~out(ia)); self~put("  o=ea//2048; q=st[ea%2048+1]; if q==.nil | o>"2048-l "then" self~out(ia)); self~store(l,nia,"v"); end
    when "D5" then do; l=d[8]; self~get(ia,ea,l,x); self~get(ia,eb,l,y); self~cond(x"=="y,x"<<"y,x">>"y,""); end
    when "D4","D6","D7" then do; l=d[8]; f="bitand"; if op="D6" then f="bitor"; if op="D7" then f="bitxor"
      self~get(ia,eb,l,"z"); self~put("  eb=ea"); self~get(ia,ea,l); self~put("  k=ea-eb; if k>0 then if k<"l "then" self~out(ia)"; o=ea//2048; q=st[ea%2048+1]; if q==.nil then" self~out(ia)"; "||x"="f"(w,z)")
      s="'"copies("00",l)"'x"; self~cond(x"=="s,x"\=="s,"",""); self~store(l,nia,x); end
    /* branches */
    when "47","07" then do
      if op="47" then do; t=ea; g=b d[5]; end; else do; t="r["||b"]//16777216"; g=b; end; m=a-1; if op="07" & b=1 then m=0
      taken=next\=nia; if m=15 then taken=.true; if m=0 then taken=.false
      if m=0 then return
      if m=15 then do; if last then do; self~settle; self~put("  ia="t"; ic=ic+"n+1"; signal NEXT"); self~ended=1; end; else self~goes(t,next,g); return; end
      if last & next\=nia then do; self~put("  if" self~test(m) "then t="t"; else t="nia); self~settle; self~put("  ia=t; ic=ic+"n+1"; signal NEXT"); self~ended=1; return; end
      if taken then do; self~put("  if \("self~test(m)") then" self~out(nia,1)); self~goes(t,next,g); end
      else self~put("  if" self~test(m) "then" self~out(t,1))
    end
    when "05","45" then do
      self~settle; h=(d[7]%2)*1073741824+nia
      if op="05" & b=1 then do; self~put("  "R"=cc*268435456+pm*16777216+"h); self~lose(a); return; end
      if op="05" then t="r["||b"]//16777216"; else t=ea; self~put("  t="t"; "R"=cc*268435456+pm*16777216+"h); self~lose(a)
      if last then do; self~put("  ia=t; ic=ic+"n+1"; signal NEXT"); self~ended=1; end; else self~put("  if t\="next "then" self~out("t",1))
    end
    when "06","46" then do
      if op="06" then do; if b=1 then t=""; else t="r["||b"]//16777216"; end; else t=ea; if t\=="" then self~put("  t="t)
      self~put("  x="R"-1; if x<0 then x=4294967295; "R"=x"); self~lose(a); if t=="" then return
      if last then do; self~settle; self~put("  if x=0 then t="nia"; ia=t; ic=ic+"n+1"; signal NEXT"); self~ended=1; return; end
      if next\=nia then do; self~put("  if x=0 then" self~out(nia,1)); self~put("  if t\="next "then" self~out("t",1)); end; else self~put("  if x\=0 then" self~out("t",1))
    end
    when "86","87" then do
      k=b; if k//2 then k=k+1
      self~put("  t="ea"; x="R"; if x>2147483647 then x=x-4294967296; y=r["||b"]; if y>2147483647 then y=y-4294967296; z=r["k"]; if z>2147483647 then z=z-4294967296")
      self~put("  x=x+y; if x>2147483647 then x=x-4294967296; if x<-2147483648 then x=x+4294967296; k=x>z; if x<0 then x=x+4294967296; "R"=x"); self~lose(a)
      g="k"; if op="87" then g="\k"
      if last then do; self~settle; self~put("  if \("g") then t="nia"; ia=t; ic=ic+"n+1"; signal NEXT"); self~ended=1; return; end
      if next\=nia then do; self~put("  if \("g") then" self~out(nia,1)); self~put("  if t\="next "then" self~out("t",1)); end; else self~put("  if" g "then" self~out("t",1))
    end
    otherwise raise syntax 40.900 array("no translation for" op)
  end
::requires "S370Cpu.cls"
