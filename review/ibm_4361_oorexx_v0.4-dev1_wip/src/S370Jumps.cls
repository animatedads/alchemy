/* S370Jumps.cls - behaviours that are learned once and then jumped over.
   Idea and architecture: Tom Dyer, 27 December 2026: run in profile mode first; for every start of a behaviour that has an end, store the
   state to jump to under a key; then switch between learning, step by step, and operating, by jumps. Code: Claude (Opus 5.6).

   A behaviour is a run of instructions from one place on. Its key is the place and everything the run reads that it did not write
   itself: registers, condition code, storage. Its result is every register and byte it wrote, and where it ended. The same place with the same
   inputs can only end the same way, so the machine with jumps comes to the same state as the one that steps: byte for byte.
     - a behaviour ends before an instruction that is not in the table below (supervisor calls, control, input-output, floating point)
     - from one start, it ends before an instruction whose input has been too many different things (a clock, a counter)
     - the learner keeps score, and publish hands over only the starts that repeated themselves often enough to pay for the looking
     - a jump is not taken over the moment of an interruption or a timer; S370Cpu sees to that
     - code is checked by the block of storage it is in and by the count of changes to code in that block

   l=.S370Learner~new(cpu); cpu~trace=l   learning        cpu~trace=.nil; l~publish   operating, by jumps        cpu~forgetJumps

   Inputs form a tree at the decoded instruction of the start: d[12] when published. d[13]: tree, times begun, instructions repeated, places to end before, 1 for no start.
     input: 1 kind (0 storage, 1-16 register, 17 condition code, 18 program mask) 2 lookaside entry 3 offset 4 length 5 value 6 next 7 another value 8 instruction
     end:   1 99  2 instructions  3 address  4 registers  5 storage  6 inputs of a longer one  7 condition code or -1  8 code blocks  */
::options digits 20
::class S370Learner public
::constant module_version "0.4-dev21"
::constant module_lastChanged "2026-12-27"
::attribute most                                           /* instructions in one behaviour */
::attribute few                                            /* fewer are not worth a jump */
::attribute values                                         /* so many values of one input, and it counts as changing */
::attribute learned get
::attribute known get
::attribute changing get
::attribute pays                                           /* instructions repeated for each time looked, at least */
::attribute published get
::method init
  expose cpu on learned known changing kind starts published
  use arg cpu
  self~most=2000; self~few=6; self~values=40; self~pays=5; starts=.array~new; published=0; on=0; learned=0; known=0; changing=0
  /* what an instruction reads and writes, by its code. R1 R2 read, W1 writes R1, M the storage operand is read, S it is written, O sets the condition code */
  kind=.array~new(256)
  self~put("05 0D","link"); self~put("06","count"); self~put("07","branch"); self~put("10 11 12 13","R2 W1 O"); self~put("18","R2 W1")
  self~put("14 16 17 1A 1B 1E 1F","R1 R2 W1 O"); self~put("15 19","R1 R2 O"); self~put("1C 1D","R1 Q1 R2 W1 V1")
  self~put("40","R1 S2"); self~put("42","R1 S1"); self~put("50","R1 S4"); self~put("4E","R1 S8"); self~put("43","R1 M1 W1"); self~put("41","W1"); self~put("44","execute")
  self~put("45 4D","link"); self~put("46","count"); self~put("47","branch"); self~put("48","M2 W1"); self~put("49","R1 M2 O"); self~put("4A 4B","R1 M2 W1 O"); self~put("4C","R1 M2 W1")
  self~put("4F","M8 W1"); self~put("54 56 57 5A 5B 5E 5F","R1 M4 W1 O"); self~put("55 59","R1 M4 O"); self~put("58","M4 W1"); self~put("5C 5D","R1 Q1 M4 W1 V1")
  self~put("86 87","index"); self~put("88 89","R1 W1"); self~put("8A 8B","R1 W1 O"); self~put("8C 8D","R1 Q1 W1 V1"); self~put("8E 8F","R1 Q1 W1 V1 O")
  self~put("90","store"); self~put("98","load"); self~put("91 95","M1 O"); self~put("92","S1"); self~put("94 96 97","M1 S1 O")
  self~put("BA","R1 R2 M4 S4 W1 O"); self~put("BD BE BF","mask"); self~put("D1 D3","MM SS"); self~put("D2","NN SS"); self~put("D4 D6 D7","MM NN SS O"); self~put("D5","MM NN O")
  self~put("F1 F2 F3","KK SK"); self~put("F8","KK SK O"); self~put("F9","JJ KK O"); self~put("FA FB FC FD","JJ KK SK O")
::method put private; expose kind; use arg codes,what; if what~pos("D1")>0 then nop; do c over codes~makearray(" "); kind[x2d(c)+1]=what~makearray(" "); end
/* ---- before every instruction ---- */
::method note
  expose cpu on kind path n regs seen writes blocks codes start from ccOut lo r d cuts starts
  use arg ia,d,r,cpu
  k=kind[d[11]~subchar(1)~c2d+1]
  if on then if k==.nil | n>=self~most then self~finish(ia); else if cuts\==.nil then if cuts[ia]\==.nil then self~finish(ia)
  if k==.nil then return
  if \on then do
    x=d[13]; if x==.nil then do; x=.array~of(.nil,0,0,.nil,0); d[13]=x; starts~append(d); end; if x[5] then return
    on=1; n=0; path=.array~new; regs=.array~new(18); seen=.directory~new; writes=.array~new; blocks=.directory~new; codes=.array~new; start=d; from=ia; ccOut=0; cuts=x[4]; self~input(18,0,0,0,cpu~pm)
  end
  lo=ia; b=ia%2048+1; if blocks[b]==.nil then do; q=cpu~entry(b); blocks[b]=1; codes~append(b); codes~append(q); codes~append(cpu~codeCount(q)); end
  if k~items=1 then if \self~special(k[1],ia) then do; on=0; return; end; else nop; else self~plain(k)
  if on then n=n+1
/* operating gets the starts that pay; to be called after learning, and again after more of it */
::method publish
  expose starts published cpu
  cpu~learnt=.true; published=0; keep=.array~new
  do d over starts; x=d[13]; if x[1]\==.nil then keep~append(d); if x[2]>1 then if x[3]/x[2]>=self~pays then do; d[12]=x[1]; published=published+1; iterate; end; d[12]=.nil; end
  starts=keep; return published
::method interrupt; expose on; use arg kind; if kind="PGM" then on=0                    /* the last instruction did not end as noted */
::method event; expose on cpu; if on then self~finish(cpu~ia)                                    /* channels may store now */
::method plain private
  expose r d cpu regs ccOut
  use arg k
  if d[2]=="OP_17" | d[2]=="OP_1B" | d[2]=="OP_1F" then if d[3]=d[4] then do; regs[d[3]]=1; ccOut=1; return; end                 /* a register cleared */
  f=d[11]~subchar(1)~c2d; i=0
  if f>63 then do; self~address; i=self~where(d[5],d[6],0); if f<128 then i=(i+r[d[4]])//16777216; if f>191 then do; self~reg(d[9]); j=self~where(d[9],d[10],0); end; end
  put=.nil; w1=0; v1=0
  do x over k
    select case x
      when "R1" then self~reg(d[3]); when "R2" then self~reg(d[4]); when "Q1" then self~reg(d[3]+1); when "W1" then w1=1; when "V1" then v1=1; when "O" then ccOut=1
      when "M1" then self~read(i,1); when "M2" then self~read(i,2); when "M4" then self~read(i,4); when "M8" then self~read(i,8)
      when "S1" then put=1; when "S2" then put=2; when "S4" then put=4; when "S8" then put=8
      when "MM" then self~read(i,d[8]); when "NN" then self~read(j,d[8]); when "SS" then put=d[8]
      when "KK" then self~read(j,d[4]); when "JJ" then self~read(i,d[3]); when "SK" then put=d[3]
    end
  end
  if w1 then regs[d[3]]=1; if v1 then regs[d[3]+1]=1; if put\==.nil then self~written(i,put)
::method address private; expose d; f=d[11]~subchar(1)~c2d; if f<128 then self~reg(d[4]); self~reg(d[5])
::method where private; expose r; use arg b,x; return (r[b]+x)//16777216
::method special private
  expose r d cpu regs ccOut on
  use arg k,ia
  select case k
    when "R2" then self~reg(d[4]); when "W1" then do; self~address; regs[d[3]]=1; end; when "S1" then do; self~address; self~written(self~where(d[5],d[6]),1); end
    when "link" then do; self~cc; if d[7]=2 then do; if d[4]\=1 then self~reg(d[4]); end; else self~address; regs[d[3]]=1; end
    when "count" then do; self~reg(d[3]); if d[7]=2 then do; if d[4]\=1 then self~reg(d[4]); end; else self~address; regs[d[3]]=1; end
    when "branch" then do; if d[3]\=1 & d[3]\=16 then self~cc; if d[7]=2 then do; if d[4]\=1 then self~reg(d[4]); end; else self~address; end
    when "index" then do; self~reg(d[3]); self~reg(d[4]); x=d[4]; if x//2 then x=x+1; self~reg(x); self~reg(d[5]); regs[d[3]]=1; end
    when "store" then do; self~reg(d[5]); x=d[3]; c=(d[4]-d[3]+16)//16+1; do c; self~reg(x); x=x+1; if x>16 then x=1; end; self~written(self~where(d[5],d[6]),c*4); end
    when "load" then do; self~reg(d[5]); c=(d[4]-d[3]+16)//16+1; self~read(self~where(d[5],d[6]),c*4); x=d[3]; do c; regs[x]=1; x=x+1; if x>16 then x=1; end; end
    when "mask" then do
      self~reg(d[5]); self~reg(d[3]); c=x2b(d2x(d[4]-1,1))~countstr("1"); if c=0 then return .false; i=self~where(d[5],d[6]); o=d[11]~subchar(1)
      if o=="BE"x then self~written(i,c); else do; self~read(i,c); ccOut=1; if o=="BF"x then regs[d[3]]=1; end
    end
    when "execute" then do                                 /* the instruction executed: its bytes are an input */
      self~address; if d[3]\=1 then self~reg(d[3]); i=(r[d[4]]+r[d[5]]+d[6])//16777216; if i//2 then return .false
      b=cpu~f(i,1); if b==.nil then return .false; c=2; if b>>="40"x then c=4; if b>>="C0"x then c=6; self~read(i,c); b=cpu~f(i,c); if b==.nil then return .false
      if d[3]\=1 then b=b~overlay(bitor(b~subchar(2),d2c(r[d[3]],1)),2)
      keep=d; d=cpu~decode(b~left(6,"00"x)); o=b~subchar(1)~c2x; ok=.false
      if wordpos(o,"91 92 94 95 96 97 90 98 D1 D2 D3 D4 D5 D6 D7 F1 F2 F3 F8 F9 FA FB 1A 18 40 42 50 58")>0 then do; k=self~kindOf(o); if k~items=1 then ok=self~special(k[1],ia); else do; self~plain(k); ok=.true; end; end
      d=keep; return ok
    end
    otherwise return .false
  end
  return .true
::method reads; expose kind; use arg d; return kind[d[11]~subchar(1)~c2d+1]
::method kindOf private; expose kind; use arg o; return kind[x2d(o)+1]
/* ---- inputs ---- each noted when it is read first, unless the run has written it */
::method input private; expose path lo; use arg k,a,o,l,v; path~append(.array~of(k,a,o,l,v,.nil,.nil,lo))
::method reg private; expose regs r; use arg k; if k=17 then return; if regs[k]==.nil then do; regs[k]=0; self~input(k,0,0,0,r[k]); end
::method cc private; expose ccOut regs cpu; if ccOut=0 then if regs[17]==.nil then do; regs[17]=0; self~input(17,0,0,0,cpu~cc); end
::method read private
  expose seen writes cpu on
  use arg a,l
  if seen[a"."l]\==.nil then return; seen[a"."l]=1
  parts=.array~of(.array~of(a,a+l-1))
  do w over writes; if w[1]>a+l-1 | w[2]<a then iterate
    rest=.array~new; do p over parts; if w[1]>p[2] | w[2]<p[1] then do; rest~append(p); iterate; end
      if p[1]<w[1] then rest~append(.array~of(p[1],w[1]-1)); if p[2]>w[2] then rest~append(.array~of(w[2]+1,p[2])); end
    parts=rest
  end
  do p over parts
    x=p[1]; do while x<=p[2]
      c=min(p[2]-x+1,2048-x//2048); v=cpu~f(x,c); if v==.nil then do; on=0; return; end
      self~input(0,(x//16777216)%2048+1,x//2048,c,v); x=x+c
    end
  end
::method written private                                   /* ranges that touch become one */
  expose writes
  use arg a,l
  e=a+l-1; i=1
  do while i<=writes~items; w=writes[i]; if w[1]<=e+1 & w[2]>=a-1 then do; a=min(a,w[1]); e=max(e,w[2]); writes~delete(i); end; else i=i+1; end
  writes~append(.array~of(a,e))
/* ---- the end: put it into the tree ---- */
::method finish private
  expose cpu on path n regs writes codes start ccOut r learned known changing from
  use arg ia
  on=0; if n<self~few | path~items>600 then do; s=start[13]; s[2]=s[2]+1; if s[2]>20 & s[3]=0 then s[5]=1; return; end
  rs=.array~new; do i=1 to 16; if regs[i]==1 then do; rs~append(i); rs~append(cpu~gpr(i-1)); end; end
  ws=.array~new; do w over writes; x=w[1]; do while x<=w[2]; c=min(w[2]-x+1,2048-x//2048); v=cpu~f(x,c); if v==.nil then return; ws~append((x//16777216)%2048+1); ws~append(x//2048); ws~append(c); ws~append(v); x=x+c; end; end
  cc=-1; if ccOut then cc=cpu~cc
  end=.array~of(99,n,ia,rs,ws,.nil,cc,codes)
  s=start[13]; s[2]=s[2]+1; at=s; slot=1
  do p over path
    z=at[slot]; if z\==.nil then if z[1]=99 then do; at=z; slot=6; z=z[6]; end
    if z==.nil then do; at[slot]=p; at=p; slot=6; iterate; end
    if z[1]\=p[1] | z[2]\=p[2] | z[3]\=p[3] | z[4]\=p[4] then do; s[1]=.nil; return; end      /* the order of inputs has changed: begin again */
    c=1; do while z[5]\==p[5]
      if z[7]==.nil then do
        if c>=self~values then do; changing=changing+1; if p[8]=from then s[5]=1; else do; if s[4]==.nil then s[4]=.directory~new; s[4][p[8]]=1; end; s[1]=.nil; return; end
        z[7]=p; z=p; leave
      end
      z=z[7]; c=c+1
    end
    at=z; slot=6
  end
  z=at[slot]
  if z==.nil then do; at[slot]=end; learned=learned+1; end
  else if z[1]=99 then do
    if z[2]=n & z[3]=ia & same(z[8],codes) then do; known=known+1; s[3]=s[3]+n; end; else do; end[6]=z[6]; at[slot]=end; learned=learned+1; end; end
  else do; end[6]=z; at[slot]=end; learned=learned+1; end
::routine same; use arg a,b; if a~items\=b~items then return .false; do i=1 to a~items; if a[i]\==b[i] then return .false; end; return .true
