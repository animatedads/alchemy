/* IbmMi.cls - IBM's Machine Interface (System/38, AS/400, IBM i) as a CPU module: a published instruction set with no registers.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6); dev10, after IBM's manual and listings: Claude (Fable 5.2).
 * The instruction stream has IBM's 16-bit words, as the listing of the MI compiler shows them.  What an operand is stands in the object
 * definition table (ODT).  IBM's own layout of that table is not used here; this one is 80 bytes for each object:
 *   0 kind: 1 scalar 2 pointer 3 constant 4 branch point 5 entry point 6 operand list 7 exception monitor      1 type: 0 signed binary 2 zoned 3 packed 4 characters
 *   10 unsigned binary; of a pointer 0 any 1 space 2 instruction     2 length(2)    4 digits  5 of them behind the point
 *   6 1: based on the pointer 8(2)   2: on whatever pointer stands before it   12 address, or offset from the base (4)   16 elements (4)
 *   20 bytes from one element to the next (4)   24 number of the first element (4)   32 name (48)
 * A pointer is 16 bytes, on a multiple of 16, with a tag in a memory of its own (TAG, one byte for each 16).  Whoever writes over any of
 * them by other means takes the tag away, and then it is no pointer any more.
 * Characters are EBCDIC (code page 37).  Refusals name the message that the real machine sends (MCH). */
::requires "AsmPlain.cls"
::options digits 70

::class MiCpu public subclass AsmPlainCpu
::constant module_version "0.1-dev14"
::constant module_lastChanged "2026-12-24"
::constant stream 65536
::constant table 131072
::constant record 80
::constant stride 2097152                  /* 200000: from one program to the next; each has its stream, table, constants and storage */
::constant image 1441792                   /* 160000: the first values of the automatic storage of a program */
::constant automatic 1507328               /* 170000: automatic storage, one frame for each invocation */
::method init
  expose byCode cache version
  use arg set
  set~chip="ibm-mi"
  self~init:super("IBM Machine Interface",set,32)
  byCode=.directory~new; cache=.directory~new; version=-1
  do p over set~instructions; do f over p~forms; byCode[x2d(f~encoding)]=f; end; end
::method spaces
  return .array~of("","TAG")
::method connected
  expose tags
  tags=self~machine~memoryNamed("TAG")
::method reachedBy
  return "only instructions that set pointers write there"
::method registerSize
  use arg n
  if n=="" then return 16
  o=self~named(n); if o==.nil then return 16
  return o~length
::method stackPointer
  return ""
::method preserved
  return .array~new
::method resultValue
  return .nil
::method reset
  use arg entry,stackTop,returnAddress
  self~set("PC",entry); self~set("FRAMES",.nil); self~set("EXCID",0); self~set("EXCAT",0); self~set("EXCDATA",""); self~set("EXCKIND",0); self~set("HSTACK","")
  self~set("PGM",0); self~set("AUTO",self~automatic); self~set("CALLS",""); self~set("HOW","C"); self~set("EXCSRC","0 1"); self~set("GIVEN",0); self~set("SAVED","")
/* ---- the objects of the program; they take the place of registers ---- */
::method object
  expose cache version
  use arg n,base=(self~at("PGM"))
  if self~memory~codeVersion\==version then do; cache~empty; version=self~memory~codeVersion; end
  a=base+self~table+self~record*n
  if cache[a]\==.nil then return cache[a]
  if self~memory~regionAt(a)==.nil then call fault "BAD_OPERAND","names the object" n", and the table ends before it"
  o=.MiObject~new(n,self~memory~peek(a,self~record)~left(self~record))
  if o~kind=0 then call fault "BAD_OPERAND","names the object" n", which there is not"
  cache[a]=o
  return o
::method option                            /* a creation option of QPRCRTPG: 1 IGNDEC 2 IGNBIN 3 NOSUBSCR 4 UNCON 5 NOSUBSTR 6 CLRPSSA */
  use arg k
  return c2d(self~memory~peek(self~at("PGM")+self~table+1,1)~left(1))%(2**(k-1))//2=1
::method head private                      /* the first record of the table: what the program is; -> bytes from, how many, as a number */
  use arg base,from,n
  return c2d(self~memory~peek(base+self~table+from,n)~left(n))
::method programName                       /* of the program at a base address, or "" when there is none */
  use arg base=(self~at("PGM"))
  if self~memory~regionAt(base+self~table)==.nil then return ""
  return self~memory~peek(base+self~table+32,30)~left(30)~strip("T","00"x)
::method objects
  use arg base=(self~at("PGM"))
  a=.array~new; n=0
  do forever
    n=n+1; at=base+self~table+self~record*n
    if self~memory~regionAt(at)==.nil then return a
    if self~memory~peek(at,1)~left(1)=="00"x then return a
    a~append(self~object(n,base))
  end
::method named
  use arg name
  do o over self~objects; if o~name==name then return o; end
  do o over self~objects; if o~name==name~upper then return o; end
  return .nil
::method registerNames
  a=.array~new
  do o over self~objects; if o~kind=1 | o~kind=2 then if o~name~pos("$")\=1 then a~append(o~name); end
  return a
::method parseRegister
  use arg t
  if self~memory==.nil then return .nil
  o=self~named(t~strip); if o==.nil then return .nil
  if o~kind>3 then return .nil
  return .array~of(o~name,o~length,.false)
::method placeOf                           /* for "why": the memory and the address where it is now */
  use arg name
  o=self~named(name); p=self~addressOf(o); if p==.nil then p=0
  return .array~of(self~memory,p)
::method placeName                         /* a variable in the automatic storage has its name while its program runs */
  use arg space,address
  if space\=="" | address<self~automatic | address>=self~stride then return ""
  a=address-self~at("AUTO")-64; if a<0 then return ""
  do o over self~objects; if o~based=3 & o~kind<3 then if a>=o~place & a<o~place+max(o~length,o~elements*o~each) then do; if a=o~place then return o~name; return o~name"+"a-o~place; end; end
  return ""
::method addressOf private                 /* quietly: .nil when its pointer is not set */
  use arg o
  if o~based=0 then return o~place
  if o~based=3 then return self~at("AUTO")+64+o~place
  if o~based=2 then return .nil
  b=self~object(o~base); p=self~addressOf(b); if p==.nil then return .nil
  if self~tagAt(p)=0 then return .nil
  return c2d(self~memory~peek(p+8,8)~left(8))+o~place
::method register
  use arg name
  o=self~named(name); a=self~addressOf(o)
  if a==.nil then return .array~of(0,copies("0",o~length))
  if self~memory~regionAt(a)==.nil then return .array~of(0,copies("0",o~length))
  raw=self~memory~peek(a,o~length)
  return .array~of(c2d(raw~left(o~length)),raw~substr(o~length+1)~reverse)
::method valueFrom                         /* text of a person -> as it is; setRegister knows the type */
  use arg v
  return v
::method setRegister
  use arg name,v
  o=self~named(name); a=self~addressOf(o)
  if a==.nil then call fault "BAD_VALUE",name "has no place yet: its pointer is not set"
  if o~kind\=1 then call fault "BAD_VALUE",name "is not a scalar"
  parse upper value v~string~strip with x "'" d "'" more
  if x=="X" & more=="" & d~datatype("X") then do      /* the bytes themselves, also those that are no number */
    d=x2c(d); if d~length\=o~length then call fault "BAD_VALUE",v "has" d~length "bytes, and" name "is" o~typeText", which has" o~length
    self~put_(a,d); return
  end
  if o~type=4 then self~put_(a,toEbcdic(v~string~strip("B","'"))~left(o~length,"40"x))
  else do
    if \v~datatype("N") then call fault "BAD_VALUE",v "is not a number, and" name "is" o~typeText
    self~put_(a,o~coded(v,0))
  end
::method changeWords                       /* its own state in words for the trace: "" is not shown, .nil is shown as it is */
  use arg k,old,new
  if k="PGM" then return "in" self~programName(new)
  if wordpos(k,"AUTO CALLS HOW EXCKIND EXCDATA EXCSRC HSTACK GIVEN SAVED")>0 | wordpos(k~left(3),"ACT DFR")>0 then return ""
  if k="EXCID" then do; if new=0 then return ""; return "exception MCH"mch(new); end
  if k="EXCAT" then return ""
  return .nil
::method people                            /* lines: name, type, value */
  a=.array~new
  do o over self~objects
    if o~kind>3 | o~name~left(1)=="$" then iterate
    a~append(o~name~left(max(12,o~name~length)) o~typeText~left(12) self~textOf(o))
  end
  if self~depth>1 | self~at("PGM")\=0 then do
    t=self~programName; do v=self~depth-1 to 1 by -1; t=t "<-" self~programName(self~frame(v)[3]); end
    a~append("program     " left("",12) t)
  end
  shown="MCH"mch(self~at("EXCID")); e=self~at("EXCDATA"); if e\=="" then if x2c(e)~substr(5,4)\=="00000000"x then shown="X'"d2x(self~at("EXCID"),4)"'"
  if self~at("EXCID")\=0 then a~append("exception   " left(shown,12) "handled; it came from the instruction at" self~machine~where(self~at("EXCAT")))
  return a
::method results                           /* what the caller finds in his variables afterwards */
  a=.array~new; if self~at("PGM")\=0 then return a
  do o over self~objects
    if o~kind\=1 | o~based\=1 then iterate
    if self~object(o~base)~place>=.MiJob~pointers then if self~object(o~base)~based=0 then a~append(o~name "=" self~textOf(o))
  end
  return a
::method textOf private
  use arg o
  p=self~addressOf(o)
  if o~based=2 then return "(BAS(*): it is where a pointer says)"
  if p==.nil then return "(its pointer is not set)"
  if self~memory~regionAt(p)==.nil then return "(no storage there)"
  raw=self~memory~peek(p,o~length); d=raw~left(o~length)
  if o~kind=2 then do
    t=self~tagAt(p); if t=0 then return "(not set)"
    if t=3 then do; if self~depth=1 then return "invocation pointer: this program"; return "invocation pointer: number" c2d(d~right(8)); end
    if t=4 then do; if c2d(d~right(8))=0 then return "system pointer to a program that is not here"; return "system pointer to the program" self~programName(c2d(d~right(8))-self~stream); end
    return word("space instruction",t) "pointer to" self~machine~where(c2d(d~right(8)))
  end
  if raw~substr(o~length+1)~pos("0")>0 then return "?"
  if o~type=4 then do; t="'"fromEbcdic(d)"'"; if t~length>60 then t=t~left(57)"..."; return t; end
  v=o~decoded(d); if v=="" then return "X'"c2x(d)"', which is no number"
  if o~fraction>0 then return v~format(,o~fraction)
  return v
::method tagAt private
  expose tags
  use arg a
  if a//16\=0 then return 0
  r=tags~peek(a%16,1); if r~right(1)=="0" then return 0
  return c2d(r~left(1))
::method put_ private                      /* bytes; a pointer that is touched loses its tag */
  expose tags
  use arg a,d,k=""
  self~memory~write(a,d,k)
  do q=a%16 to (a+d~length-1)%16; if self~tagAt(16*q)\=0 then tags~write(q,"00"x); end
::method putPointer
  expose tags
  use arg a,kind,to
  if a//16\=0 then call fault "POINTER_ALIGNMENT","a pointer at" self~machine~where(a)", which is not a multiple of 16","The machine sends MCH0602. Declare it with BDRY(16)."
  self~put_(a,copies("00"x,8)d2c(to,8)); tags~write(a%16,d2c(kind))
::method putFirst                          /* before the first step, by the loader */
  expose tags
  use arg a,kind,to
  self~memory~poke(a,copies("00"x,8)d2c(to,8)); tags~poke(a%16,d2c(kind))
/* ---- decoding ---- */
::method decode
  expose byCode
  use arg address
  if self~memory~regionAt(address)==.nil then call fault "EXECUTE_DATA","runs past the end of the program","Is RTX * missing?"
  raw=self~memory~fetchCode(address,40); w=.array~new
  do i=1 to raw~length-1 by 2; w~append(c2d(raw~substr(i,2))); end
  if w~items=0 then call fault "EXECUTE_DATA","runs past the end of the program"
  c=w[1]; if c%8192//2=1 then c=c-8192                /* an entry or a label stands here */
  opt=0; if c%4096//2=1 then do; opt=c%256//16; c=c-opt*256; end
  f=byCode[c]; if f==.nil then call fault "ILLEGAL_INSTRUCTION","the operation code" d2x(c,4) "is not one of those published here"
  branch=opt%4; round=opt%2//2; short=opt//2; i=.AsmInstruction~new(address); i~form=f; i~mnemonic=f~instruction~mnemonic; i~op="OP_"i~mnemonic
  if branch=1 then call fault "ILLEGAL_INSTRUCTION","the operation code" d2x(w[1],4) "has a form that there is not"
  at=2; groups=.array~new
  if branch>1 then do
    x=w[2]; at=3
    do k=3 to 0 by -1; g=x%16**k//16; if g=0 then leave; if wordpos(g,"1 2 4 7 9 10 12 15")=0 then call fault "ILLEGAL_INSTRUCTION","the extender" d2x(x,4) "names a condition that there is not"; groups~append(g); end
  end
  a=.array~new; t=""; kinds=f~operands; base=address-address//self~stride
  do k=1 to kinds~items
    if k=2 & short then do; a~append(a[1]); iterate; end
    x=self~operand(w,at,kinds[k],base); at=x[1]; a~append(x[2]); t=t"," x[3]
  end
  targets=.array~new; u=""
  do g over groups
    x=self~operand(w,at,word("C b",branch-1),base); at=x[1]; targets~append(.array~of(g,x[2]))
    u=u"," condWord(g,f)"("||x[3]")"
  end
  form=copies("S",short)copies("R",round)word("- I B",max(1,branch))~strip("B","-")
  i~length=2*(at-1); i~bytes=raw~left(i~length); i~operands=a; i~rep=.array~of(branch,targets,round)
  i~text=i~mnemonic; if form\=="" then i~text=i~text"("form")"
  i~text=(i~text strip2(t))~strip; if u\=="" then i~text=i~text "/" strip2(u)
  return i
::method operand private                   /* -> next place, what it is, text */
  use arg w,at,kind,pgm
  x=w[at]; if x==.nil then call fault "EXECUTE_DATA","an instruction runs past the end of the program"
  if x=0 then return .array~of(at+1,.nil,"*")
  z=x%8192
  if z=1 | z=5 then do                        /* the value itself, 13 bits */
    v=x//8192; if z=5 then v=v-8192
    s=v; if wordpos(kind,"c k a x")>0 then s="X'"d2x((v+8192)//256,2)"'"
    return .array~of(at+1,.array~of("I",v),s)
  end
  o=self~object(x//8192,pgm); base=0; index=.nil; long=.nil; n=at+1; t=o~name
  if z>=4 then do; p=w[n]; if p==.nil then call fault "EXECUTE_DATA","an instruction runs past the end of the program"; base=p; n=n+1; t=self~object(base,pgm)~name"->"t; end
  if z=2 | z=6 | z=3 | z=7 then do
    q=self~operand(w,n,"n",pgm); index=q[2]; n=q[1]; t=t"("q[3]
    if z=3 | z=7 then do; q=self~operand(w,n,"n",pgm); long=q[2]; n=q[1]; t=t":"q[3]; end
    t=t")"
  end
  return .array~of(n,.array~of("O",o,base,index,long),t)
/* ---- where an operand is, and its value ---- */
::method place private                     /* array: address, length */
  use arg x,what="an operand"
  o=x[2]
  if o~kind>3 then call fault "BAD_OPERAND",o~name "is" word("a_branch_point an_entry_point an_operand_list an_exception_monitor",o~kind-3)~translate(" ","_")", not" what
  if x[3]\=0 then b=self~pointer(self~directly(self~object(x[3])),1,self~object(x[3])~name)
  else if o~based=1 then b=self~pointer(self~directly(self~object(o~base)),1,self~object(o~base)~name)
  else if o~based=2 then call fault "BAD_OPERAND",o~name "is declared with BAS(*) and needs a pointer before it: PTR->"o~name
  else if o~based=3 then b=self~at("AUTO")+64
  else b=0
  a=b+o~place; n=o~length
  if x[4]\==.nil then do
    i=self~number(x[4])
    if x[5]\==.nil then do                    /* part of a string */
      n=self~number(x[5])
      if i<1 | n<1 | i+n-1>o~length then if self~option(5) then call fault "UNDEFINED_RESULT","takes" n "byte(s) from place" i "of" o~name", which has" o~length,"The program was created with *NOSUBSTR, and IBM calls the result undefined."
      if i<1 | n<1 | i+n-1>o~length then call fault "OUTSIDE_STRING","takes" n "byte(s) from place" i "of" o~name", which has" o~length,"The machine sends MCH0603."
      a=a+i-1
    end
    else do
      if i<o~first | i>=o~first+o~elements then if self~option(3) then call fault "UNDEFINED_RESULT","takes element" i "of" o~name", which has" o~first "to" o~first+o~elements-1,"The program was created with *NOSUBSCR, and IBM calls the result undefined."
      if \self~option(4) then if i<o~first | i>=o~first+o~elements then call fault "OUTSIDE_ARRAY","takes element" i "of" o~name", which has" o~first "to" o~first+o~elements-1,"The machine sends MCH0603."
      a=a+(i-o~first)*o~each
    end
  end
  return .array~of(a,n)
::method directly private
  use arg o
  if o~based=0 then return o~place
  if o~based=3 then return self~at("AUTO")+64+o~place
  if o~based=2 then call fault "BAD_OPERAND","the pointer" o~name "has no place of its own"
  return self~pointer(self~directly(self~object(o~base)),1,self~object(o~base)~name)+o~place
::method pointer private                   /* the address in a pointer, when it is one */
  use arg a,kind,name
  if a//16\=0 then call fault "POINTER_ALIGNMENT","the pointer" name "is at" self~machine~where(a)", which is not a multiple of 16","The machine sends MCH0602."
  t=self~tagAt(a)
  if t=0 then do
    raw=self~memory~peek(a,16)
    if raw~right(16)~pos("1")=0 then if name~left(3)=="$P." then call fault "PARAMETER_REFERENCE","uses the parameter" name~substr(4)", and no argument was passed for it","The machine sends MCH0801. CALLI with an argument list gives a parameter its storage."
    if raw~right(16)~pos("1")=0 then call fault "POINTER_NOT_SET","uses the pointer" name", which was never set","The machine sends MCH3601. SETSPP or INIT gives a space pointer its value."
    call fault "POINTER_NOT_SET","uses" name", and its 16 bytes are no pointer any more: they were written as ordinary data","The machine sends MCH3601. CPYBWP copies pointers; CPYBLA copies only their bytes."
  end
  if t\=kind then call fault "POINTER_TYPE","uses" name "as" word("a_space an_instruction an_invocation a_system",kind)~translate(" ","_") "pointer, and it is" word("a_space an_instruction an_invocation a_system",t)~translate(" ","_") "pointer","The machine sends MCH3602."
  return c2d(self~memory~peek(a,16)~left(16)~right(8))
::method bytes private                     /* data and known characters */
  use arg x
  if x[1]=="I" then return .array~of(d2c((x[2]+8192)//256),"1")
  p=self~place(x); d=self~memory~read(p[1],p[2])
  return .array~of(d,self~memory~known)
::method needed private                    /* bytes that something is computed from */
  use arg x
  b=self~bytes(x); if b[2]~pos("0")>0 then self~uninitialised(x[2]~name)
  return b[1]
::method number private
  use arg x
  if x[1]=="I" then return x[2]
  o=x[2]; if o~kind=2 | o~type=4 then call fault "BAD_OPERAND",o~name "is" o~typeText", and a number is needed"
  d=self~needed(x); v=o~decoded(d)
  if v=="" then if self~option(1) then v=o~decoded(o~forgiven(d))       /* *IGNDEC: a wrong digit is 0, a wrong sign is + */
  if v=="" then call fault "DECIMAL_DATA",o~name "holds X'"c2x(d)"', which is no" o~typeText "number","The machine sends MCH1202. Were characters or another type copied there?"
  return v
::method result private                    /* a number goes into its place; then conditions */
  use arg x,v,i
  o=x[2]; if o~kind\=1 | o~type=4 then call fault "BAD_OPERAND",o~name "is" o~typeText", and cannot take a number"
  p=self~place(x); d=o~coded(v,i~rep[3],.true); self~put_(p[1],d)
  if \o~holds(v,i~rep[3]) then if \(self~option(2) & o~type\=2 & o~type\=3) then call tooBig v,o~typeText     /* the receiver has what is left */
  w=o~decoded(d)
  self~conditions(i,1*(w>0)+2*(w<0)+4*(w=0))
::method conditions private                /* g: 1 high or positive, 2 low or negative, 4 equal or zero */
  use arg i,g
  parse value i~rep[1] with branch; if branch=0 then return
  go=.nil
  do t over i~rep[2]
    n=t[1]; yes=(n=g)
    if n>8 then yes=(word("1 2 4 7",wordpos(n,"9 10 12 15"))\=g)
    if branch=2 then do
      o=t[2][2]; p=self~place(t[2])
      if o~type=4 then self~put_(p[1],word("F0 F1",yes+1)~x2c~copies(1)~left(p[2],word("F0 F1",yes+1)~x2c)); else self~put_(p[1],o~coded(yes,0))
    end
    else if yes then if go==.nil then go=t[2]
  end
  if go\==.nil then self~set("PC",self~target(go))
::method target private
  use arg x
  o=x[2]
  if o~kind=4 | o~kind=5 then return o~place
  if o~kind=2 then return self~pointer(self~place(x)[1],2,o~name)
  call fault "BAD_OPERAND",o~name "is no place to branch to"
/* ---- running ---- */
::method execute
  use arg i
  signal on syntax name monitored
  self~set("PC",i~address+i~length)
  .message~new(self,i~op,"A",.array~of(i~operands,i))~send
  return
monitored:                                 /* an exception: the first monitor that names it, in the order of declaration */
  f=faultFrom(condition("O")); id=self~exceptionOf(f~code)
  if id\==.nil then if self~deliver(id,"00000000"x,"",i~address,f)\=="" then return
  raise syntax 93.900 array(f)
/* An exception goes to the monitors of the invocation where it happened, in the order of declaration; the first that names it takes it.
 * RSG hands it to the invocation before.  -> H a handler has control, IGN, DFR, or "" */
::method deliver private
  use arg id,cv,spec,at,f,from=1,level=(self~depth)
  top=self~depth
  do v=level to 1 by -1
    now=at; if v<top then now=self~frame(v)[1]          /* what an earlier invocation is doing: its CALLX */
    how=self~offer(v,id,cv,spec,now,f,from,at top); from=1
    if how\=="RSG" then return how
  end
  return ""
::method offer private                     /* to the monitors of one invocation */
  use arg level,id,cv,spec,at,f,from,source
  k=0; top=self~depth; base=self~at("PGM"); if level<top then base=self~frame(level)[3]
  do o over self~monitors(base)
    k=k+1; if k<from then iterate
    fits=.false; do n over o~ids; if n=0 | n=id | n//256=0 & n%256=id%256 then fits=.true; end
    if \fits then iterate
    if o~base=1 then do; m=o~cv; if m~length>cv~length then iterate; if m\==cv~left(m~length) then iterate; end
    data=d2c(id,2)||d2c(cv~length,2)||cv~left(32,"00"x)||spec
    does=o~type; v=self~at(self~own("ACT",o~number,level)); if v\==.nil then if v\=="" then does=v-1      /* MODEXCPD changed it */
    select case does
      when 0 then do
        if o~digits=2 then do                 /* the handler is a program: it runs as a new invocation */
          b=self~program(self~pointer(self~object(o~place,base)~place,4,self~object(o~place,base)~name),self~object(o~place,base)~name); self~fits(b,.array~new)
          self~push(source~word(1),0); self~invoke(b,.array~new,"H")
          self~set("EXCKIND",3)
        end
        else do
          do while self~depth>level; self~pop; end      /* the invocations after this one are at their end */
          if o~digits=1 then do; self~set("EXCKIND",2); self~set("HSTACK",(at self~at("HSTACK"))~strip); end; else self~set("EXCKIND",1)
          self~set("PC",o~place)
        end
        self~set("EXCID",id); self~set("EXCAT",at); self~set("EXCDATA",c2x(data)); self~set("EXCSRC",source level)
        return "H"
      end
      when 1 then iterate                     /* SKP */
      when 2 then do; if f\==.nil then if level=1 then f~hint=("The monitor" o~name "hands it to the caller of the program (RSG)."  f~hint)~strip; return "RSG"; end
      otherwise do
        how=word("ignore defer",does-2)
        if f\==.nil then if f~code\=="SIZE" | level<top then do; f~hint=("The monitor" o~name "would" how "it, and IBM's text does not say what the instruction leaves behind. Only a size error is modelled so." f~hint)~strip; return ""; end
        if does=4 then self~set(self~own("DFR",o~number,level),c2x(data) at)
        return how~left(3)~upper~changestr("DEF","DFR")
      end
    end
  end
  return ""
/* ---- invocations: the running one is the last; the frames of those before it are kept as text ---- */
::method depth
  return self~at("CALLS")~words+1
::method frame private                     /* of invocation v: what it is doing, where it goes on, its program, ... */
  use arg v
  return self~at("CALLS")~word(v)~makearray(",")
::method own private                       /* the name of what belongs to a monitor in one invocation */
  use arg what,n,level=(self~depth)
  if level=1 then return what||n
  return what||level"."n
::method kept private
  return .array~of("PGM","AUTO","HOW","EXCKIND","EXCID","EXCAT","EXCDATA","EXCSRC","HSTACK","GIVEN","SAVED")
::method push private
  use arg at,back
  t=at","back; do x over self~kept; t=t","self~at(x)~translate("/"," "); end
  self~set("CALLS",(self~at("CALLS") t)~strip)
::method pop private                       /* the running invocation ends -> where the one before it goes on */
  self~parametersBack
  c=self~at("CALLS"); x=c~word(c~words)~makearray(","); self~set("CALLS",c~subword(1,c~words-1)); n=2
  do k over self~kept; n=n+1; v=x[n]; if v==.nil then v=""; v=v~translate(" ","/"); if self~at(k)\==v then self~set(k,v); end
  return x[2]
::method parameters private                /* the pointers behind the external parameters of a program */
  use arg base
  if self~head(base,12,2)=0 then return .array~new
  return self~members(self~object(self~head(base,2,2),base))
::method program private                   /* the base address of the program that a system pointer points to */
  use arg v,name
  if v=0 then call fault "OBJECT_NOT_FOUND","uses" name", and the program it names is not here","The machine sends MCH3401. Put its source behind this one, after /* QPRCRTPG: ITSNAME */."
  return v-self~stream
::method programAt private                 /* the same from an operand of CALLX: a system pointer, or a space pointer to a template */
  use arg x
  p=self~place(x)[1]; if self~tagAt(p)=1 then p=self~pointer(p,1,x[2]~name)+16
  return self~program(self~pointer(p,4,x[2]~name),x[2]~name)
::method passed private                    /* arguments: address, tag, bytes, known, name */
  use arg x
  g=.array~new; if x==.nil then return g
  do n over self~members(x[2])
    o=self~object(n); a=self~place(.array~of("O",o,0,.nil,.nil),"something with storage")[1]; t=-1; d=""; k=""
    if o~kind=2 then do; t=self~tagAt(a); d=self~memory~peek(a,16); k=d~substr(17); d=d~left(16); end
    g~append(.array~of(a,t,d,k,o~name))
  end
  return g
::method fits private                      /* do these arguments fit that program? */
  use arg base,g
  most=self~head(base,12,2); least=self~head(base,14,2)
  if g~items>most | g~items<least then do; n=most; if least<most then n=least "to" most; call fault "ARGUMENT_LIST","passes" g~items "argument(s) to" self~programName(base)", which takes" n,"The machine sends MCH0802."; end
  taken=self~parameters(base)
  do k=1 to g~items
    if self~object(taken[k],base)~name~left(3)\=="$P." & g[k][2]=-1 then call fault "ARGUMENT_LIST","passes" g[k][5]", which is no pointer, for the pointer" self~object(taken[k],base)~name "of" self~programName(base),"The machine sends MCH0802."
  end
::method invoke private                    /* a program begins: parameters, automatic storage, entry */
  expose tags
  use arg base,g,how
  most=self~head(base,12,2); slots=base+.MiJob~pointers; busy=(base=0 | self~at("PGM")=base & how\=="X")
  if \busy then do v=1 to self~depth-1; if self~frame(v)[3]=base then busy=.true; end
  t=""; if busy & most>0 then do; d=self~memory~peek(slots,16*most); t=c2x(d~left(16*most))":"d~substr(16*most+1)":"; do k=0 to most-1; t=t||self~tagAt(slots+16*k); end; end
  auto=self~at("AUTO"); if how\=="X" then auto=auto+self~frameSize(self~at("PGM"))
  if auto+self~frameSize(base)>self~stride then call fault "AUTOMATIC_STORAGE","needs more automatic storage than the" self~stride-self~automatic "bytes there are; there are" self~depth "invocations","The machine sends MCH4429. Does a program call itself without an end?"
  self~set("PGM",base); self~set("AUTO",auto); self~set("HOW",how); self~set("SAVED",t); self~set("GIVEN",g~items)
  self~set("EXCKIND",0); self~set("EXCID",0); self~set("EXCDATA",""); self~set("HSTACK","")
  do o over self~monitors(base); do x over .array~of("ACT","DFR"); v=self~at(self~own(x,o~number)); if v\==.nil then if v\=="" then self~set(self~own(x,o~number),""); end; end
  self~startAutomatic
  taken=self~parameters(base)
  do k=1 to most
    slot=slots+16*(k-1)
    if k>g~items then do; self~put_(slot,copies("00"x,16),copies("0",16)); iterate; end
    if self~object(taken[k])~name~left(3)=="$P." then self~putPointer(slot,1,g[k][1])
    else do; self~put_(slot,g[k][3],g[k][4]); if g[k][2]>0 then tags~write(slot%16,d2c(g[k][2])); end
  end
  self~set("PC",self~head(base,8,4))
::method frameSize private                 /* 64 bytes of header, then the automatic storage */
  use arg base
  return 64+self~head(base,4,4)
::method startAutomatic                    /* first values, new for every invocation */
  base=self~at("PGM"); n=self~head(base,4,4); if n=0 then return
  at=self~at("AUTO")+64; d=self~memory~peek(base+self~image,n); self~put_(at,d~left(n),d~substr(n+1))
  do o over self~objects
    if o~based\=3 | o~kind\=2 | o~start=0 then iterate
    if o~type=4 then do; v=o~start-2147483648; if v>0 then v=(v-1)*self~stride+self~stream; self~putPointer(at+o~place,4,v); iterate; end
    x=self~object(o~start); if x~kind=4 then self~putPointer(at+o~place,2,x~place); else self~putPointer(at+o~place,1,self~directly(x))
  end
::method parametersBack private                   /* a program that was called while it was running gets its parameters back */
  expose tags
  t=self~at("SAVED"); if t=="" then return
  parse var t d ":" k ":" was; slots=self~at("PGM")+.MiJob~pointers; self~put_(slots,x2c(d),k)
  do j=1 to was~length; if was~subchar(j)\=="0" then tags~write(slots%16+j-1,d2c(was~subchar(j))); end
  self~set("SAVED","")
::method finish private                    /* RTX, or the end of the program */
  if self~at("HOW")=="H" then call fault "RETURN_INSTRUCTION","returns from a program that handles an exception","The machine sends MCH4401. Such a handler ends with RTNEXCP."
  if self~depth>1 then self~set("PC",self~pop)
  else do; self~parametersBack; if self~at("PGM")\=0 then self~set("PGM",0); self~set("PC",self~environment~returnAddress); end
::method op_callx
  use arg a,i
  b=self~programAt(a[1]); g=self~passed(a[2]); self~fits(b,g); self~push(i~address,i~address+i~length); self~invoke(b,g,"C")
::method op_xctl                           /* the running invocation is replaced */
  use arg a
  b=self~programAt(a[1]); g=self~passed(a[2]); self~fits(b,g)
  if self~at("HOW")=="H" | self~at("HSTACK")\=="" then call fault "RETURN_INSTRUCTION","transfers control while an exception is being handled","The machine sends MCH4401."
  from=self~at("AUTO"); do x over g; if x[1]>=from & x[1]<from+self~frameSize(self~at("PGM")) then call fault "UNDEFINED_RESULT","passes" x[5]", which is automatic storage that ends with this program","IBM: automatic objects cannot be passed by XCTL."; end
  self~parametersBack; self~invoke(b,g,"X")
::method op_stpllen; use arg a,i; self~result(a[1],self~at("GIVEN"),i)
::method op_rslvsp                         /* a program by its name; libraries are not modelled */
  use arg a
  p=self~place(a[1])[1]; if a[3]\==.nil | a[4]\==.nil then call fault "NOT_MODELLED","resolves in a certain library, or with authority","Write * for the third and fourth operand."
  if a[2]==.nil then do; self~program(self~pointer(p,4,a[1][2]~name),a[1][2]~name); return; end
  t=self~needed(a[2]); if t~length<34 then call fault "SCALAR_VALUE","gives a name of" t~length "bytes; 34 are needed: type 2, name 30, authority 2","The machine sends MCH5003."
  if t~left(2)\=="0201"x then call fault "NOT_MODELLED","looks for an object of the type X'"c2x(t~left(2))"'","Modelled: X'0201', a program."
  n=fromEbcdic(t~substr(3,30))~strip; b=0
  do while self~programName(b)\==""; if self~programName(b)==n then do; self~putPointer(p,4,b+self~stream); return; end; b=b+self~stride; end
  call fault "OBJECT_NOT_FOUND","looks for the program" n", which is not here","The machine sends MCH3401. Put its source behind this one, after /* QPRCRTPG:" n "*/."
::method raw private                       /* bytes of a template; every one must have a value */
  use arg address,n,what
  if n=0 then return ""
  d=self~memory~read(address,n); if self~memory~known~pos("0")>0 then self~uninitialised(what)
  return d
::method numberOf private                  /* the number of the instruction at an address, counted from 1 */
  use arg at
  a=at-at//self~stride+self~stream+4; n=1
  do while a<at; a=a+self~decode(a)~length; n=n+1; end
  return n
::method template private                  /* exception data into the space of the program, in the layout of RETEXCPD */
  use arg t,data,at,source
  if t//16\=0 then call fault "BOUNDARY_ALIGNMENT","the template at" self~machine~where(t) "does not lie on a multiple of 16","The machine sends MCH0602. Declare it with BDRY(16)."
  n=c2d(self~raw(t,4,"the length of the template"),4); if n<8 then call fault "TEMPLATE_LENGTH","gives a template of" n "bytes; 8 are the least","The machine sends MCH5603."
  if data=="" then do; self~put_(t+4,d2c(0,4)); return; end
  spec=data~substr(37); fill=(-spec~length)//16; if fill<0 then fill=fill+16
  body=data~left(36)||"00000000"x||spec||copies("00"x,fill)
  all=d2c(8+body~length+46,4)||body||copies("00"x,32)||d2c(self~numberOf(source~word(1)),2)||d2c(self~numberOf(at),2)||copies("00"x,10)
  if n>4 then self~put_(t+4,all~left(min(n-4,all~length)))
  p=t+8+body~length
  if n>=p-t+32 then do; if source~word(2)<=self~depth then self~putPointer(p,3,source~word(2)); self~putPointer(p+16,3,source~word(3)); end
::method invocation private                /* the number behind an invocation pointer */
  use arg t,what
  if self~tagAt(t)\=3 then call fault "INVOCATION_ADDRESS",what "holds no invocation pointer","The machine sends MCH2203. MATINVAT gives the pointer to the own invocation; exception data carries one too."
  v=c2d(self~memory~peek(t+8,8)~left(8)); if v>self~depth then call fault "INVOCATION_ADDRESS",what "points to an invocation that has ended","The machine sends MCH2203."
  return v
::method op_matinvat
  use arg a
  if a[2]\==.nil then call fault "NOT_MODELLED","asks for another invocation than its own","Write * as the second operand."
  sel=self~pointer(self~place(a[3])[1],1,a[3][2]~name)
  if c2d(self~raw(sel,4,"the selection"))\=1 | c2d(self~raw(sel+16,4,"the selection"))\=1 then call fault "NOT_MODELLED","asks for other attributes of the invocation than its pointer","Modelled: one attribute, number 1."
  t=self~pointer(self~place(a[1])[1],1,a[1][2]~name); self~putPointer(t+c2d(self~raw(sel+24,4,"the selection")),3,self~depth)
::method op_retexcpd
  use arg a
  want=c2d(self~pad(a[2])); k=self~at("EXCKIND")
  if k=0 | k\=want+1 then call fault "NO_EXCEPTION","retrieves exception data for" word("a_branch_point an_internal_entry an_external_entry",min(3,want+1))~translate(" ","_") "handler, and none is handling an exception","X'00' is for a branch point, X'01' for a handler that is a routine, X'02' for one that is a program."
  self~template(self~pointer(self~place(a[1])[1],1,a[1][2]~name),x2c(self~at("EXCDATA")),self~at("EXCAT"),self~at("EXCSRC"))
::method op_rtnexcp
  use arg a
  t=self~pointer(self~place(a[1])[1],1,a[1][2]~name); st=self~at("HSTACK")
  outside=(self~at("HOW")=="H")
  if st="" & \outside then call fault "RETURN_INSTRUCTION","returns from an exception, and no handler that is a routine is running","The machine sends MCH4401. A branch point handler just branches on."
  v=self~invocation(t,"the template of RTNEXCP"); d=self~depth
  if self~raw(t+16,1,"the template")\=="00"x then call fault "TEMPLATE_VALUE","byte 17 of the template of RTNEXCP is not zero","The machine sends MCH5601."
  act=c2d(self~raw(t+17,1,"the action"))
  if act>2 then call fault "NOT_MODELLED","returns from an exception with the action X'"d2x(act,2)"'","Modelled: X'00' do the instruction again, X'01' go on behind it, X'02' go on behind RTNEXCP."
  if v<d & act<2 then do                      /* to an earlier invocation: what it was doing, again or done */
    if act=0 then if \outside | v\=self~at("EXCSRC")~word(3) then call fault "TEMPLATE_VALUE","does the instruction of invocation" v "again, which did not have this handler","The machine sends MCH5601."
    at=self~frame(v)[1]; do while self~depth>v; self~pop; end
  end
  else do
    if st="" then call fault "RETURN_INSTRUCTION","returns to its own invocation from a handler that is a program","The machine sends MCH4401. The exception data has the pointer to the invocation that failed."
    at=st~word(1); self~set("HSTACK",st~subword(2)); if st~words=1 then self~set("EXCKIND",3*outside)
  end
  if act=0 then self~set("PC",at); else if act=1 then self~set("PC",at+self~decode(at)~length)
::method op_sigexcp
  use arg a,i
  t=self~pointer(self~place(a[1])[1],1,a[1][2]~name); v=self~invocation(t,"the template of SIGEXCP")
  base=self~at("PGM"); if v<self~depth then base=self~frame(v)[3]; count=self~monitors(base)~items
  opt=c2d(self~raw(t+16,1,"the signal option")); from=1
  if opt%32//2=1 then do; from=c2d(self~raw(t+18,2,"the first monitor")); if from<1 | from>count then call fault "TEMPLATE_VALUE","begins the search at monitor" from", and there are" count,"The machine sends MCH5601."; end
  if opt%128=1 then do                       /* the exception that this program handles goes on to another invocation */
    if self~at("EXCKIND")\=3 then call fault "RETURN_INSTRUCTION","signals an exception again, and is no program that handles one","IBM: resignal is valid only for an external exception handler."
    x=x2c(self~at("EXCDATA")); how=self~deliver(c2d(x~left(2)),x~substr(5,c2d(x~substr(3,2))),x~substr(37),i~address,.nil,from,v)
    if how=="" then call fault "SIGNALLED","signals the exception X'"c2x(x~left(2))"' again, and no monitor takes it","On the machine it goes to the default handler of the process."
    if how\=="H" then self~conditions(i,word("2 4",1+(how=="DFR"))); return
  end
  d=self~pointer(self~place(a[2])[1],1,a[2][2]~name); n=c2d(self~raw(d,4,"the length of the exception data"))
  if n<48 then call fault "TEMPLATE_LENGTH","signals with" n "bytes of exception data; 48 are the least","The machine sends MCH5603."
  id=c2d(self~raw(d+8,2,"the exception number")); cl=c2d(self~raw(d+10,2,"the length of the compare value"))
  if cl>32 then call fault "TEMPLATE_VALUE","signals with a compare value of" cl "bytes; 32 are the most","The machine sends MCH5601."
  cv=self~raw(d+12,cl,"the compare value"); spec=self~raw(d+48,n-48,"the exception data"); if cv==toEbcdic("MCH") then cv="00000000"x
  how=self~deliver(id,cv,spec,i~address,.nil,from,v)
  if how=="H" then return
  if how=="" then do
    if opt%64//2=0 then call fault "SIGNALLED","signals the exception X'"d2x(id,4)"', and no monitor of this program takes it","On the machine it goes to the default handler of the process."
    how="IGN"
  end
  self~conditions(i,word("2 4",1+(how=="DFR")))
::method op_testexcp
  use arg a,i
  o=a[2][2]; v=self~at(self~own("DFR",o~number)); t=self~pointer(self~place(a[1])[1],1,a[1][2]~name)
  if v==.nil then v=""
  if v=="" then do; self~template(t,"",0,"0 1"); self~conditions(i,1); return; end
  self~template(t,x2c(v~word(1)),v~word(2),v~word(2) self~depth self~depth); self~conditions(i,4)
::method exceptionOf private               /* the refusal of this emulator -> the exception of the machine */
  use arg code
  names="OBJECT_NOT_FOUND AUTOMATIC_STORAGE PARAMETER_REFERENCE ARGUMENT_LIST INVOCATION_ADDRESS TEMPLATE_VALUE TEMPLATE_LENGTH RETURN_INSTRUCTION SPACE UNMAPPED_ADDRESS POINTER_ALIGNMENT BOUNDARY_ALIGNMENT OUTSIDE_ARRAY OUTSIDE_STRING CONVERSION DECIMAL_DATA DECIMAL_POINT_ALIGNMENT LENGTH_CONFORMANCE SIZE DIVIDE_BY_ZERO POINTER_NOT_SET POINTER_TYPE OPERAND_LENGTH RETURN_POINT SCALAR_VALUE"
  k=wordpos(code,names); if k=0 then return .nil
  return word("2201 2C1D 0801 0802 1603 3801 3803 2C01 0601 0601 0602 0602 0603 0603 0C01 0C02 0C03 0C08 0C0A 0C0B 2401 2402 2A0A 2C02 3203",k)~x2d
::method monitors private
  use arg base=(self~at("PGM"))
  a=.array~new; do o over self~objects(base); if o~kind=7 then a~append(o); end
  return a
::method op_cpynv; use arg a,i; self~result(a[1],self~number(a[2]),i)
::method aligned private                   /* two numbers for a decimal sum or comparison: 31 digits are the most after alignment */
  use arg x,y
  v=self~number(x); w=self~number(y); q=0; decimal=.false
  do o over .array~of(x,y); if o[1]=="O" then if o[2]~type=2 | o[2]~type=3 then do; decimal=.true; q=max(q,o[2]~fraction); end; end
  if decimal then do n over .array~of(v,w)
    whole=abs(n)%1; if whole>0 then if whole~length+q>31 then call fault "DECIMAL_POINT_ALIGNMENT",n "needs" whole~length+q "digits when it is aligned to" q "digits behind the point; 31 are the most","The machine sends MCH1203."
  end
  return .array~of(v,w)
::method op_addn; use arg a,i; n=self~aligned(a[2],a[3]); self~result(a[1],n[1]+n[2],i)
::method op_subn; use arg a,i; n=self~aligned(a[2],a[3]); self~result(a[1],n[1]-n[2],i)
::method op_mult; use arg a,i; self~result(a[1],self~number(a[2])*self~number(a[3]),i)
::method divisor private
  use arg x
  v=self~number(x); if v=0 then call fault "DIVIDE_BY_ZERO","divides by 0","The machine sends MCH1211."
  return v
::method op_div; use arg a,i; v=self~number(a[2]); self~result(a[1],v/self~divisor(a[3]),i)
::method op_rem                            /* the sign is that of the dividend; the quotient is whole */
  use arg a,i
  v=self~number(a[2]); w=self~divisor(a[3]); self~result(a[1],v//w,i)
::method op_neg; use arg a,i; self~result(a[1],-self~number(a[2]),i)
::method op_extrmag; use arg a,i; self~result(a[1],abs(self~number(a[2])),i)
::method op_scale
  use arg a,i
  k=self~number(a[3]); x=a[2]; v=self~number(x)      /* a shift of digits, in a field that is like the source */
  if x[1]=="I" then do; type=0; len=2; digits=0; frac=0; what="BIN(2)"; end
  else do; o=x[2]; type=o~type; len=o~length; digits=o~digits; frac=o~fraction; what=o~typeText; end
  if type=0 | type=10 then do
    most=8*len-1-(type=0)
    if abs(k)>most then call fault "SCALAR_VALUE","scales" what "by 2 to the power" k", outside -"most "to" most,"The machine sends MCH5003. A binary number is scaled by powers of 2, a decimal one by powers of 10."
    if k>=0 then v=v*2**k
    else do
      if v<0 then if v//(2**(-k))\=0 then call fault "NOT_MODELLED","scales the negative binary number" v "to the right, and bits are lost","IBM's text does not say which way that rounds."
      v=v%(2**(-k))
    end
    low=0; high=256**len-1; if type=0 then do; low=-(256**len%2); high=256**len%2-1; end
    if v<low | v>high then call tooBig v,"the field of the source," what
  end
  else do
    if abs(k)>31 then call fault "SCALAR_VALUE","scales by 10 to the power" k", outside -31 to 31","The machine sends MCH5003."
    d=abs(v)*10**frac; sign=(v<0)
    if k>=0 then d=d*10**k; else d=d%(10**(-k))
    if d>=10**digits then call tooBig word("- +",2-sign)~strip("B","+")||(d/10**frac),"the field of the source," what
    v=d/10**frac; if sign then v=-v
  end
  self~result(a[1],v,i)
::method op_cmpnv; use arg a,i; n=self~aligned(a[1],a[2]); v=n[1]; w=n[2]; self~conditions(i,1*(v>w)+2*(v<w)+4*(v=w))
::method op_cpybla
  use arg a
  p=self~place(a[1]); b=self~bytes(a[2]); n=min(p[2],b[1]~length)
  self~put_(p[1],b[1]~left(n),b[2]~left(n))
::method pad private
  use arg x
  if x[1]=="I" then return d2c((x[2]+8192)//256)
  return self~needed(x)~left(1)
::method op_cpyblap
  use arg a
  p=self~place(a[1]); b=self~bytes(a[2]); self~put_(p[1],b[1]~left(p[2],self~pad(a[3])),b[2]~left(p[2],"1"))
::method op_cpybrep
  use arg a
  p=self~place(a[1]); b=self~needed(a[2]); self~put_(p[1],b~copies(p[2]%b~length+1)~left(p[2]))
::method compare private
  use arg x,y,i
  self~conditions(i,1*(x>>y)+2*(x<<y)+4*(x==y))
::method op_cmpbla; use arg a,i; x=self~needed(a[1]); y=self~needed(a[2]); n=min(x~length,y~length); self~compare(x~left(n),y~left(n),i)
::method op_cmpblap; use arg a,i; x=self~needed(a[1]); y=self~needed(a[2]); n=max(x~length,y~length); z=self~pad(a[3]); self~compare(x~left(n,z),y~left(n,z),i)
::method op_cat; use arg a; p=self~place(a[1]); x=self~bytes(a[2]); y=self~bytes(a[3]); self~put_(p[1],(x[1]y[1])~left(p[2],"40"x),(x[2]y[2])~left(p[2],"1"))
::method op_scan; use arg a,i; x=self~needed(a[2]); y=self~needed(a[3]); self~result(a[1],x~pos(y),i)
::method op_verify; use arg a,i; x=self~needed(a[2]); y=self~needed(a[3]); self~result(a[1],x~verify(y),i)
::method op_exchby
  use arg a
  p=self~place(a[1]); q=self~place(a[2]); x=self~bytes(a[1]); y=self~bytes(a[2])
  if p[2]\=q[2] then call fault "BAD_OPERAND","exchanges" p[2] "with" q[2] "bytes: both must have the same length"
  self~put_(p[1],y[1],y[2]); self~put_(q[1],x[1],x[2])
::method logic private
  use arg how,a,i
  x=self~needed(a[2]); y=x; if a~items>2 then y=self~needed(a[3])
  n=max(x~length,y~length); x=x~left(n,"00"x); y=y~left(n,"00"x)
  select case how
    when "AND" then z=bitand(x,y)
    when "OR" then z=bitor(x,y)
    when "XOR" then z=bitxor(x,y)
    otherwise z=bitxor(x,copies("FF"x,n))
  end
  p=self~place(a[1]); z=z~left(p[2],"00"x); self~put_(p[1],z); self~conditions(i,4*(z~verify("00"x)=0))
::method op_and; use arg a,i; self~logic("AND",a,i)
::method op_or; use arg a,i; self~logic("OR",a,i)
::method op_xor; use arg a,i; self~logic("XOR",a,i)
::method op_not; use arg a,i; self~logic("NOT",a,i)
::method op_cvthc
  use arg a
  p=self~place(a[1]); d=c2x(self~needed(a[2]))
  if d~length>p[2] then call fault "LENGTH_CONFORMANCE","writes" d~length "digits into" p[2] "bytes","The machine sends MCH1208. The receiver needs twice the length of the source; where it is longer, zeros follow."
  self~put_(p[1],toEbcdic(d~left(p[2],"0")))
::method op_cvtch
  use arg a
  p=self~place(a[1]); d=self~needed(a[2])
  if d~length>2*p[2] then call fault "LENGTH_CONFORMANCE","takes" d~length "digits for" p[2] "bytes","The machine sends MCH1208. The source may have twice the length of the receiver; where it is shorter, zeros follow."
  d=fromEbcdic(d~left(2*p[2],"F0"x))
  if d~verify("0123456789ABCDEF")>0 then call fault "CONVERSION","'"d"' has something in it that is no hexadecimal digit","The machine sends MCH1201 or a conversion exception."
  self~put_(p[1],x2c(d))
::method described private                 /* 7 bytes -> an object of that type */
  use arg x
  d=self~needed(x); if d~length\=7 then call fault "BAD_OPERAND","needs 7 bytes that describe a scalar"
  t=c2d(d~left(1)); n=c2d(d~substr(2,2))
  o=.MiObject~plain(t,n)
  if o==.nil then call fault "BAD_OPERAND","X'"c2x(d)"' describes no number that is modelled"
  return o
::method op_cvtnc
  use arg a,i
  o=self~described(a[3]); p=self~place(a[1]); d=o~coded(self~number(a[2]),0)
  if d~length>p[2] then call fault "SCALAR_VALUE","makes" d~length "bytes for a receiver of" p[2],"The machine sends MCH5003."
  self~put_(p[1],d)
::method op_cvtcn
  use arg a,i
  o=self~described(a[3]); d=self~needed(a[2]); if d~length<o~length then call fault "SCALAR_VALUE","takes" d~length "bytes for a number of" o~length,"The machine sends MCH5003."
  d=d~left(o~length); if o~type=2 then if d~right(1)=="40"x then d=d~left(d~length-1)"F0"x      /* a blank at the end of a zoned number: + and 0 */
  v=o~decoded(d); if v=="" then call fault "DECIMAL_DATA","X'"c2x(d)"' is no" o~typeText "number","The machine sends MCH1202."
  self~result(a[1],v,i)
::method op_setspp; use arg a; to=self~place(a[2],"something with an address")[1]; self~putPointer(self~place(a[1])[1],1,to)
::method moved private
  use arg a,sign
  p=self~pointer(self~place(a[2])[1],1,a[2][2]~name); self~putPointer(self~place(a[1])[1],1,p+sign*self~number(a[3]))
::method op_addspp; use arg a; self~moved(a,1)
::method op_subspp; use arg a; self~moved(a,-1)
::method op_cpybwp                         /* whole 16s that lie alike keep their tags */
  expose tags
  use arg a
  p=self~place(a[1])
  if a[2]==.nil then do                       /* no source: the receiver is a pointer that is not set */
    if p[1]//16\=0 | p[2]<16 then call fault "BAD_OPERAND","CPYBWP with * needs a pointer as its receiver"
    self~put_(p[1],copies("00"x,16),copies("0",16)); return
  end
  q=self~place(a[2]); n=min(p[2],q[2]); d=self~memory~read(q[1],n); k=self~memory~known; was=.array~new
  if p[1]//16\=q[1]//16 then call fault "BOUNDARY_ALIGNMENT","copies with pointers between places that do not lie alike in their 16 bytes:" self~machine~where(q[1]) "and" self~machine~where(p[1]),"The machine sends MCH0602. CPYBLA copies bytes wherever they lie, without pointers."
  do x=q[1]+(-q[1])//16+16*(q[1]//16>0) to q[1]+n-16 by 16; t=self~tagAt(x); if t\=0 then was~append(.array~of(p[1]+x-q[1],t)); end
  self~put_(p[1],d,k)
  do w over was; tags~write(w[1]%16,d2c(w[2])); end
::method op_setip; use arg a; self~putPointer(self~place(a[1])[1],2,self~target(a[2]))
::method op_b; use arg a; self~set("PC",self~target(a[1]))
::method members private                   /* the numbers of the objects in an operand list */
  use arg list
  a=.array~new; raw=self~memory~peek(list~place,2*list~elements)~left(2*list~elements)
  do k=1 to list~elements; a~append(c2d(raw~substr(2*k-1,2))); end
  return a
::method op_modexcpd                       /* what a monitor does can be changed while the program runs */
  use arg a
  mon=a[1][2]; if c2d(self~pad(a[3]))\=1 then call fault "NOT_MODELLED","modifies a monitor with another option than X'01'","X'01' changes what the monitor does; X'02' would change its compare value."
  x=a[2]
  if x[1]=="O" then if x[2]~kind=2 then do
    t=self~pointer(self~place(x)[1],1,x[2]~name); if c2d(self~raw(t,4,"the length of the template"))<10 then call fault "TEMPLATE_LENGTH","gives a template of fewer than 10 bytes to MODEXCPD","The machine sends MCH5603."
    flags=self~raw(t+8,1,"the control flags")
  end
  if \var("FLAGS") then flags=self~needed(x)~left(1)
  k=wordpos(c2d(flags)%32,"5 1 2 0 4"); if k=0 then call fault "TEMPLATE_VALUE","gives the action" c2d(flags)%32 "to a monitor","The machine sends MCH5601. X'A000' handle, X'2000' skip, X'4000' to the caller, X'0000' ignore, X'8000' defer."
  self~set(self~own("ACT",mon~number),k); self~set(self~own("DFR",mon~number),"")
::method op_calli
  expose tags
  use arg a,i
  if a[2]\==.nil then do                   /* each parameter gets the place of its argument */
    e=a[1][2]; given=self~members(a[2][2]); taken=.array~new; if e~kind=5 then if e~base\=0 then taken=self~members(self~object(e~base))
    if given~items\=taken~items then call fault "ARGUMENT_LIST","passes" given~items "argument(s) to" e~name", which takes" taken~items,"The machine sends MCH0802. ENTRY" e~name "(LIST) INT; names the parameter list."
    do k=1 to given~items
      ao=self~object(given[k]); po=self~object(taken[k]); slot=po~place
      if po~name~left(3)=="$P." | ao~kind\=2 then do      /* a scalar: the parameter is the argument's own storage */
        if po~name~left(3)\=="$P." then call fault "ARGUMENT_LIST","passes" ao~name", which is no pointer, for the pointer" po~name,"The machine sends MCH0802."
        self~putPointer(slot,1,self~place(.array~of("O",ao,0,.nil,.nil),"something with storage")[1])
      end
      else do                                  /* a pointer for a pointer: its value and its kind */
        from=self~directly(ao); t=self~tagAt(from); d=self~memory~read(from,16); known=self~memory~known
        self~put_(slot,d,known); tags~write(slot%16,d2c(t))
      end
    end
  end
  to=self~target(a[1]); self~putPointer(self~place(a[3])[1],2,i~address+i~length); self~set("PC",to)
/* ---- dev11: bytes from the right, tables, bits, logical sums, pointers and their spaces ---- */
::method op_cpybra
  use arg a
  p=self~place(a[1]); b=self~bytes(a[2]); n=min(p[2],b[1]~length); self~put_(p[1]+p[2]-n,b[1]~right(n),b[2]~right(n))
::method op_cpybrap
  use arg a
  p=self~place(a[1]); b=self~bytes(a[2]); z=self~pad(a[3]); self~put_(p[1],b[1]~right(p[2],z),b[2]~right(p[2],"1"))
::method op_cmpbra; use arg a,i; x=self~needed(a[1]); y=self~needed(a[2]); n=min(x~length,y~length); self~compare(x~right(n),y~right(n),i)
::method op_cmpbrap; use arg a,i; x=self~needed(a[1]); y=self~needed(a[2]); n=max(x~length,y~length); z=self~pad(a[3]); self~compare(x~right(n,z),y~right(n,z),i)
::method op_cpybola; use arg a; self~op_cpybla(a)         /* the source is read whole before anything is written */
::method op_cpybolap; use arg a; self~op_cpyblap(a)
::method op_triml
  use arg a,i
  t=self~needed(a[2]); c=self~pad(a[3]); n=t~length; do while n>0; if t~subchar(n)\==c then leave; n=n-1; end
  self~result(a[1],n,i)
::method op_xlate
  use arg a
  p=self~place(a[1]); t=self~needed(a[2]); if t~length\=p[2] then call fault "BAD_OPERAND","translates" t~length "bytes into" p[2]": source and receiver must have the same length"
  from=xrange("00"x,"FF"x); if a[3]\==.nil then from=self~needed(a[3]); to=self~needed(a[4]); out=.mutablebuffer~new
  do j=1 to t~length; c=t~subchar(j); k=from~pos(c); if k>0 & k<=to~length then c=to~subchar(k); out~append(c); end
  self~put_(p[1],out~string)
::method op_xlatewt                        /* byte by byte, so that operands that lie over each other behave as on the machine */
  use arg a
  p=self~place(a[1]); if a[3][1]=="I" then call fault "BAD_OPERAND","XLATEWT needs a table with an address"
  table=self~place(a[3]); fixed=.nil; if a[2][1]=="I" then fixed=self~needed(a[2]); else q=self~place(a[2])
  n=p[2]; if fixed\==.nil then n=min(n,fixed~length); else n=min(n,q[2])
  do j=1 to n
    if fixed\==.nil then c=fixed~subchar(j); else do; c=self~memory~read(q[1]+j-1,1); if self~memory~known\=="1" then self~uninitialised(a[2][2]~name); end
    k=c2d(c); if a[3][2]~kind=3 & k>=table[2] then call fault "UNDEFINED_RESULT","translates X'"c2x(c)"' with a constant table of" table[2] "bytes","IBM calls the character that comes out unpredictable."
    d=self~memory~read(table[1]+k,1); if self~memory~known\=="1" then self~uninitialised("the table" a[3][2]~name "at place" k+1)
    self~put_(p[1]+j-1,d)
  end
::method op_tstrplc
  use arg a
  p=self~place(a[1]); t=self~needed(a[1]); c=self~pad(a[2]); out=""
  do j=1 to t~length; b=t~subchar(j); if b>="F1"x & b<="F9"x then leave; out=out||c; end
  self~put_(p[1],out||t~substr(out~length+1))
::method bitAt private                     /* the number of a bit, checked against a string of bytes */
  use arg x,t
  k=self~number(x); if k<0 | k>=8*t~length then call fault "SCALAR_VALUE","names bit" k "of a string that has bits 0 to" 8*t~length-1,"The machine sends MCH5003."
  return k
::method op_tstbts; use arg a,i; t=self~needed(a[1]); k=self~bitAt(a[2],t); self~conditions(i,word("4 1",1+x2b(c2x(t))~subchar(k+1)))
::method op_setbts; use arg a; p=self~place(a[1]); t=self~needed(a[1]); k=self~bitAt(a[2],t); self~put_(p[1],x2c(b2x(x2b(c2x(t))~overlay("1",k+1))))
::method op_clrbts; use arg a; p=self~place(a[1]); t=self~needed(a[1]); k=self~bitAt(a[2],t); self~put_(p[1],x2c(b2x(x2b(c2x(t))~overlay("0",k+1))))
::method field private                     /* offset and length of a bit field, by IBM's limits */
  use arg x,y,bits,m
  o=self~number(x); n=self~number(y)
  if o<0 | n<1 | n>32 then call fault "BAD_OPERAND",m "takes an offset that is not negative and a length of 1 to 32 bits, not" o "and" n
  if o+n>bits then call fault "OPERAND_LENGTH",m "takes bits" o "to" o+n-1 "of a string that has" bits,"The machine sends MCH4210."
  return .array~of(o,n)
::method bitsOut private                   /* bits from a source into a receiver of at most 4 bytes; arithmetic keeps the sign */
  use arg a,arithmetic,m
  p=self~place(a[1]); if p[2]>4 then call fault "BAD_OPERAND",m "has a receiver of" p[2] "bytes; 4 are the most"
  t=x2b(c2x(self~needed(a[2]))); f=self~field(a[3],a[4],t~length,m); b=t~substr(f[1]+1,f[2]); fill="0"; if arithmetic then fill=b~left(1)
  self~put_(p[1],x2c(b2x(b~right(8*p[2],fill))))
::method op_cpybtl; use arg a; self~bitsOut(a,.false,"CPYBTL")
::method op_cpybta; use arg a; self~bitsOut(a,.true,"CPYBTA")
::method bitsIn private
  use arg a,arithmetic,m
  p=self~place(a[1]); t=x2b(c2x(self~needed(a[1]))); src=self~needed(a[4]); if src~length>4 then call fault "BAD_OPERAND",m "has a source of" src~length "bytes; 4 are the most"
  f=self~field(a[2],a[3],t~length,m); b=x2b(c2x(src)); fill="0"; if arithmetic then fill=b~left(1)
  self~put_(p[1],x2c(b2x(t~overlay(b~right(f[2],fill),f[1]+1))))
::method op_cpybbtl; use arg a; self~bitsIn(a,.false,"CPYBBTL")
::method op_cpybbta; use arg a; self~bitsIn(a,.true,"CPYBBTA")
::method shifted private                   /* the receiver is a window at the left end of the source; the bits move under it */
  use arg a,how
  p=self~place(a[1]); t=x2b(c2x(self~needed(a[2]))); n=t~length
  if a[3][1]=="I" then k=a[3][2]; else k=c2d(self~needed(a[3])~left(2)); if k<0 then k=k+8192
  out=.mutablebuffer~new; sign=t~left(1)
  do j=0 to 8*p[2]-1
    if how=="L" then m=j+k; else m=j-k
    if m<0 then do; if how=="A" then out~append(sign); else out~append("0"); end
    else if m<n then out~append(t~subchar(m+1)); else out~append("0")
  end
  self~put_(p[1],x2c(b2x(out~string)))
::method op_cpybtlls; use arg a; self~shifted(a,"L")
::method op_cpybtrls; use arg a; self~shifted(a,"R")
::method op_cpybtras; use arg a; self~shifted(a,"A")
::method op_divrem                         /* the quotient as its receiver holds it; the remainder is what that leaves */
  use arg a,i
  v=self~number(a[2]); w=self~divisor(a[3]); o=a[1][2]; if o~kind\=1 | o~type=4 then call fault "BAD_OPERAND",o~name "is" o~typeText", and cannot take a number"
  q=o~decoded(o~coded(v/w,i~rep[3],.true)); if \o~holds(v/w,i~rep[3]) then q=v/w
  rest=v-q*w; if o~holds(v/w,i~rep[3]) then do; keep=i~rep; i~rep=.array~of(0,.array~new,0); self~result(a[4],rest,i); i~rep=keep; end
  self~result(a[1],v/w,i)
::method logical private                   /* sums of unsigned strings of bytes, byte by byte from the right */
  use arg a,i,minus
  p=self~place(a[1]); x=self~needed(a[2]); y=self~needed(a[3])
  if x~length\=y~length then do
    if a[2][1]=="I" then x=x~left(y~length,"00"x); else if a[3][1]=="I" then y=y~left(x~length,"00"x)
    else call fault "BAD_OPERAND","takes" x~length "and" y~length "bytes: the two must have the same length"
  end
  if x~length>256 then call fault "BAD_OPERAND","takes" x~length "bytes; 256 are the most"
  if minus then y=bitxor(y,copies("FF"x,y~length)); carry=minus; out=""
  do j=x~length to 1 by -1; t=c2d(x~subchar(j))+c2d(y~subchar(j))+carry; carry=t%256; out=d2c(t//256)||out; end
  zero=(out~verify("00"x)=0); self~put_(p[1],out~left(p[2],"00"x)); self~conditions(i,word("2 7 4 1",1+carry+2*zero))
::method op_addlc; use arg a,i; self~logical(a,i,0)
::method op_sublc; use arg a,i; self~logical(a,i,1)
::method spaceOf private                   /* the storage an address lies in: its space */
  use arg address,what
  g=self~memory~regionAt(address); if g==.nil then call fault "UNMAPPED_ADDRESS",what "points to" self~machine~where(address)", where no space is","The machine sends MCH0601."
  return g
::method op_setsppfp; use arg a; v=self~pointer(self~place(a[2])[1],1,a[2][2]~name); self~putPointer(self~place(a[1])[1],1,v)
::method op_setsppo
  use arg a
  at=self~place(a[1])[1]; g=self~spaceOf(self~pointer(at,1,a[1][2]~name),a[1][2]~name); k=self~number(a[2])
  if k<0 | k>=16777216 then call fault "SPACE","sets the offset" k "in a space pointer","The machine sends MCH0601. An offset is 0 to 16,777,215."
  self~putPointer(at,1,g~base+k)
::method op_stsppo; use arg a,i; v=self~pointer(self~place(a[2])[1],1,a[2][2]~name); g=self~spaceOf(v,a[2][2]~name); self~result(a[1],v-g~base,i)
::method op_subsppfo; use arg a,i; v=self~pointer(self~place(a[2])[1],1,a[2][2]~name); w=self~pointer(self~place(a[3])[1],1,a[3][2]~name); self~result(a[1],v-w,i)
::method op_cmpptre
  use arg a,i
  x=self~place(a[1])[1]; y=self~place(a[2])[1]; t=self~tagAt(x); u=self~tagAt(y); same=(t=u)
  if same & t\=0 then same=(self~memory~peek(x,16)~left(16)==self~memory~peek(y,16)~left(16))
  self~conditions(i,word("1 4",1+same))
::method op_cmpptrt
  use arg a,i
  t=word("0 2 4 5 1",1+self~tagAt(self~place(a[1])[1])); want=0; if a[2]\==.nil then want=c2d(self~pad(a[2]))
  self~conditions(i,word("1 4",1+(t=want)))
::method spaces2 private                   /* high, low or equal in one space; unequal in two */
  use arg x,y,i
  if self~memory~regionAt(x)\==self~memory~regionAt(y) | self~memory~regionAt(x)==.nil then g=7; else g=1*(x>y)+2*(x<y)+4*(x=y)
  self~conditions(i,g)
::method op_cmpspad; use arg a,i; self~spaces2(self~place(a[1],"something with an address")[1],self~place(a[2],"something with an address")[1],i)
::method op_cmppspad
  use arg a,i
  x=self~pointer(self~place(a[1])[1],1,a[1][2]~name); y=self~place(a[2],"something with an address")[1]; if a[2][2]~kind=2 then y=self~pointer(y,1,a[2][2]~name)
  self~spaces2(x,y,i)
::method nibble private
  use arg a,from,to
  p=self~place(a[1]); t=c2x(self~needed(a[2])~left(1)); d=c2x(self~needed(a[1])~left(1)); self~put_(p[1],x2c(d~overlay(t~subchar(from),to)))
::method op_cpyhexnn; use arg a; self~nibble(a,2,2)
::method op_cpyhexnz; use arg a; self~nibble(a,2,1)
::method op_cpyhexzn; use arg a; self~nibble(a,1,2)
::method op_cpyhexzz; use arg a; self~nibble(a,1,1)
::method op_end                            /* what PEND makes: reached, it returns like RTX * */
  self~finish
::method op_rtx
  use arg a
  if a[1]\==.nil then do; v=self~number(a[1]); if v\=0 then call fault "RETURN_POINT","returns to point" v "of a return list, and the caller gave none","The machine sends MCH4402. RTX * returns to the instruction after the call."; end
  self~finish

/* ---------- one object of the table ---------- */
::class MiObject public
::constant module_version "0.1-dev14"
::constant module_lastChanged "2026-12-24"
::attribute number get
::attribute kind get
::attribute type get
::attribute length get
::attribute digits get
::attribute fraction get
::attribute based get
::attribute base get
::attribute place get
::attribute elements get
::attribute each get
::attribute first get
::attribute name get
::attribute ids get                        /* of an exception monitor: the numbers it takes */
::attribute cv get                         /* and its compare value */
::attribute start get                      /* of an automatic pointer: the object that INIT names; of a system pointer 80000000 and the program */
::method init
  expose number kind type length digits fraction based base place elements each first name ids cv start
  use arg number,r
  start=c2d(r~substr(29,4))
  cv=""; if c2d(r~left(1))=7 then do; cv=r~substr(49,c2d(r~subchar(48))); r=r~left(47)copies("00"x,33); end
  ids=.array~new; if c2d(r~left(1))=7 then do; raw=r~substr(3,2)r~substr(21,8); do j=1 to min(5,c2d(r~substr(17,4))); ids~append(c2d(raw~substr(2*j-1,2))); end; end
  f=c2d(r~left(1)); kind=f; type=c2d(r~subchar(2)); length=c2d(r~substr(3,2)); digits=c2d(r~subchar(5)); fraction=c2d(r~subchar(6)); based=c2d(r~subchar(7))
  base=c2d(r~substr(9,2)); place=c2d(r~substr(13,4),4); elements=c2d(r~substr(17,4)); each=c2d(r~substr(21,4)); first=c2d(r~substr(25,4),4); name=r~substr(33)~strip("T")~strip("T","00"x)
::method plain class                       /* a scalar without a place, from type and length word */
  use arg type,n
  if wordpos(type,"0 10")>0 then do; if n\=2 & n\=4 then return .nil; size=n; d=0; f=0; end
  else if wordpos(type,"2 3")>0 then do
    d=n//256; f=n%256; if d<1 | d>31 | f>d then return .nil
    size=d; if type=3 then size=d%2+1
  end
  else return .nil
  return self~new(0,d2c(1)d2c(type)d2c(size,2)d2c(d)d2c(f)copies("00"x,26)"$")
::method typeText
  expose kind type length digits fraction
  if kind=2 then return word("PTR SPCPTR INSPTR INVPTR SYSPTR",type+1)
  select case type
    when 0 then return "BIN("length")"
    when 10 then return "BIN("length")_UNSGND"~translate(" ","_")
    when 2 then return "ZND("digits","fraction")"
    when 3 then return "PKD("digits","fraction")"
    otherwise return "CHAR("length")"
  end
::method decoded                           /* bytes -> number, or "" when they are none */
  expose type length digits fraction
  use arg d
  if type=0 then return c2d(d,length)
  if type=10 then return c2d(d)
  h=c2x(d)
  if type=3 then do; s=h~right(1); n=h~left(h~length-1); if digits//2=0 then if n~left(1)\=="0" then return ""; end
  else do
    s=h~substr(h~length-1,1); n=""
    do i=1 to digits; n=n||h~substr(2*i,1); if i<digits then if h~substr(2*i-1,1)\=="F" then return ""; end
  end
  if n~verify("0123456789")>0 | s~datatype("W") then return ""
  v=(n/10**fraction)+0
  if s=="D" | s=="B" then v=-v
  return v+0
::method holds                             /* does the number fit without losing digits at the front? */
  expose type length digits fraction
  use arg v,round
  sign=(v<0); v=abs(v)*10**fraction; if round then v=v+.5; v=v%1
  if type=0 | type=10 then do
    if sign then v=-v; low=0; if type=0 then low=-(256**length%2); high=256**length-1; if type=0 then high=256**length%2-1
    return v>=low & v<=high
  end
  return v~length<=digits
::method forgiven                          /* bytes of a decimal number with every wrong digit 0 and a wrong sign + */
  expose type digits
  use arg d
  h=c2x(d); n=""; z=h~length
  if type=3 then do; s=h~right(1); n=h~left(z-1)~translate("000000","ABCDEF"); if s~datatype("W") then s="F"; if digits//2=0 then n="0"n~substr(2); return x2c(n||s); end
  do i=1 to z%2; g=h~substr(2*i,1)~translate("000000","ABCDEF"); if i<z%2 then n=n"F"g; else do; s=h~substr(2*i-1,1); if s~datatype("W") then s="F"; n=n||s||g; end; end
  return x2c(n)
::method coded                             /* number -> bytes; what does not fit at the front is a refusal, or is cut off when asked */
  expose type length digits fraction
  use arg v,round,cut=.false
  sign=(v<0); v=abs(v)*10**fraction
  if round then v=v+.5
  v=v%1
  if type=0 | type=10 then do
    if sign then v=-v; low=0; if type=0 then low=-(256**length%2); high=256**length-1; if type=0 then high=256**length%2-1
    if v<low | v>high then do; if \cut then call tooBig v,self~typeText; v=v//256**length; if v<0 then v=v+256**length; if type=0 then if v>=256**length%2 then v=v-256**length; end
    return d2c(v,length)
  end
  if v~length>digits then do; if cut then v=v~right(digits); else if sign then call tooBig "-"shown(v,fraction),self~typeText; else call tooBig shown(v,fraction),self~typeText; end
  if v=0 then sign=0
  v=v~right(digits,"0"); s="F"; if sign then s="D"
  if type=3 then return x2c((v||s)~right(2*length,"0"))
  h=""; do i=1 to digits; if i<digits then h=h"F"; else h=h||s; h=h||v~subchar(i); end
  return x2c(h)
::routine mch private                     /* 0C02 -> 1202: each byte in decimal */
  use arg n
  return right(n%256,2,"0")right(n//256,2,"0")
::routine shown private
  use arg v,f
  return v/10**f
::routine tooBig private
  use arg v,t
  call fault "SIZE",v "does not fit into" t": digits at the front would be lost","The machine sends MCH1210. Give the receiver more digits before the point."
::routine strip2 private
  use arg t
  return t~strip("L",",")~strip
::routine condWord private                /* the word for a group, as this instruction calls it */
  use arg g,f
  n=g; if g>8 then n=word("1 2 4 7",wordpos(g,"9 10 12 15"))
  k=wordpos(n,"1 2 4 7"); s=f~sizes; a=""
  do c over word("HI,POS,ZC LO,NEG,NTZNTC,IGN EQ,ZER,ZNTC,DFR,SGN UNOR,NAN,NTZC,UNEQ",k)~makearray(","); if a=="" | s~hasItem(c) then a=c; if s~hasItem(c) then leave; end
  if g>8 then a="N"a
  return a
::routine toEbcdic public
  use arg t
  return t~translate("405A7F7B5B6C507D4D5D5C4E6B604B61F0F1F2F3F4F5F6F7F8F97A5E4C7E6E6F7CC1C2C3C4C5C6C7C8C9D1D2D3D4D5D6D7D8D9E2E3E4E5E6E7E8E9BAE0BBB06D79818283848586878889919293949596979899A2A3A4A5A6A7A8A9C04FD0A1"x,xrange("20"x,"7E"x))
::routine fromEbcdic public                /* what is no letter, digit or sign becomes a dot */
  use arg t
  all=xrange("00"x,"FF"x); to=copies(".",256)~overlay(" ",65)
  signs="405A7F7B5B6C507D4D5D5C4E6B604B61F0F1F2F3F4F5F6F7F8F97A5E4C7E6E6F7CC1C2C3C4C5C6C7C8C9D1D2D3D4D5D6D7D8D9E2E3E4E5E6E7E8E9BAE0BBB06D79818283848586878889919293949596979899A2A3A4A5A6A7A8A9C04FD0A1"x
  do i=1 to 95; to=to~overlay(d2c(31+i),c2d(signs~subchar(i))+1); end
  return t~translate(to,all)

/* ---------- the job around the program: it calls it with its own variables ---------- */
::class MiJob public subclass AsmEnvironment
::constant module_version "0.1-dev14"
::constant module_lastChanged "2026-12-24"
::constant pointers 327680                 /* 50000: the pointers to the arguments */
::constant arguments 393216                /* 60000: and the arguments, 4096 bytes each */
::method init
  use arg input=""
  self~init:super("the job that calls the program",0,x2d("7FFF0000"),input)
::method exitAdvice
  return "RTX *"
::method prepare
  use arg program
  cpu=self~cpu; m=self~memory; parts=1; do s over program~segments; parts=max(parts,1+s~base%.MiCpu~stride); end
  cpu~machine~memoryNamed("TAG")~map(0,131072*parts,"rw","the tags of pointers")
  cpu~reset(program~entry,0,self~returnAddress)
  k=0
  do s over program~segments; if s~name=="the parameters" then k=s~size%16; end
  do i=0 to k-1; cpu~putFirst(self~pointers+16*i,1,self~arguments+4096*i); end
  cpu~set("GIVEN",k)
  do x over program~functions; cpu~putFirst(x[2],x[3],m~loadRaw(x[2]+8,8)~left(8)~c2d); end       /* INIT of pointers */
  cpu~startAutomatic

/* ---------- the compiler: the source of QPRCRTPG ---------- */
::class MiAssembler public
::constant module_version "0.1-dev14"
::constant module_lastChanged "2026-12-24"
::constant static 262144                   /* 40000 */
::constant constants 196608                /* 30000 */
::method init
  expose cpu set
  use arg cpu
  set=cpu~instructionSet
::method assemble                          /* one program, or several: each ends with PEND, and each after the first has its name in a QPRCRTPG comment */
  expose program line names automatic
  use arg text
  if text~isA(.array) then lines=text
  else lines=text~changestr("0D"x,"")~makearray
  program=.AsmProgram~new; program~source=lines; line=0
  signal on syntax name refused
  /* a comment of the form QPRCRTPG: PAYROLL *IGNDEC *IGNBIN has the name and the option template that QPRCRTPG takes beside the source */
  parts=.array~of(.array~new); names=.array~of(""); flags=.array~of(0); ended=.false
  do s over self~statements(lines)
    if ended then do; parts~append(.array~new); names~append(""); flags~append(0); ended=.false; end
    n=parts~items; line=s[1]; if s~items=2 then do; parts[n]~append(s); ended=(s[2]~upper=="PEND"); iterate; end
    t=s[3]; t=t~substr(t~upper~pos("QPRCRTPG:")+9)
    do w over t~upper~space~makearray(" ")
      if w~left(1)\=="*" then do
        if w~length>30 then call fault "BAD_DIRECTIVE",w "is no name of a program: 30 characters are the most"
        do k=1 to n; if names[k]==w then call fault "LABEL_TWICE","there are two programs" w; end
        names[n]=w; iterate
      end
      k=wordpos(w,"*IGNDEC *IGNBIN *NOSUBSCR *UNCON *NOSUBSTR *CLRPSSA *CLRPASA")
      if k=0 then do; if wordpos(w,"*NOIGNDEC *NOIGNBIN *SUBSCR *SUBSTR *NOCLRPSSA *NOCLRPASA")=0 then call fault "BAD_DIRECTIVE",w "is no creation option that is modelled","Modelled: *IGNDEC *IGNBIN *NOSUBSCR *UNCON *NOSUBSTR *CLRPSSA *CLRPASA, and their opposites *NOIGNDEC *NOIGNBIN *SUBSCR *SUBSTR *NOCLRPSSA *NOCLRPASA."; iterate; end
      if flags[n]%(2**(k-1))//2=0 then flags[n]=flags[n]+2**(k-1)
    end
  end
  if names[1]=="" then names[1]="MAIN"
  if parts~items>1023 then call fault "DOES_NOT_FIT","more than 1023 programs"
  do k=2 to parts~items; if names[k]=="" then do; if parts[k]~items>0 then line=parts[k][1][1]; call fault "BAD_DIRECTIVE","something stands after PEND","A further program begins with its name: /* QPRCRTPG: NAME */"; end; end
  automatic=.false; line=0
  do k=1 to parts~items; self~compile(lines,parts[k],flags[k],k); end
  if automatic | parts~items>1 then program~segments~append(.AsmSegment~new(.MiCpu~automatic,.MiCpu~stride-.MiCpu~automatic,"rw","the automatic storage","","",""))
  return program
refused:
  f=faultFrom(condition("O"))
  if f~line=0 then f~line=line
  if line>0 then f~source=lines[line]~strip
  raise syntax 93.900 array(f)
::method compile private
  expose entries flags current monitors written table byName stream program line place labels waiting arguments fixed pointers final here laterBased entryAt names origin prefix autoPlace nextConstant outerList least automatic
  use arg lines,statements,flags,part
  origin=(part-1)*.MiCpu~stride; prefix=""; suffix=""; if part>1 then do; prefix=names[part]":"; suffix=" of" names[part]; end
  autoPlace=0; nextConstant=origin+self~constants; outerList=0; least=0
  table=.array~new; byName=.directory~new; place=origin+self~static; labels=.array~new; waiting=.array~new; arguments=0; pointers=.array~new; laterBased=.array~new; entryAt=.nil
  fixed=.array~new; code=.array~new; ended=.false; monitors=.array~new; entries=.array~new
  do s over statements
    line=s[1]; t=s[2]
    do forever                                 /* a label belongs to the next instruction; one without a name is for a relative target */
      do while t~left(1)==":"; t=t~substr(2)~strip; end
      if self~labelOf(t)=="" then leave
      n=self~labelOf(t); t=t~substr(t~pos(":")+1)~strip; o=self~add(n,4); labels~append(o)
    end
    if t=="" then iterate
    parse upper var t w rest
    w=w~translate(" ","(")~word(1)
    select
      when w="DCL" then do; if labels~items>0 then call fault "BAD_LABEL","the label" labels[1]~name "stands before a declaration"; self~declare(t~subword(2)); end
      when w="ENTRY" then self~entry(t~subword(2))
      when w="PEND" then do; ended=.true; written=code~items; code~append(.array~of(line,"END",labels,entryAt,.true)); labels=.array~new; entryAt=.nil; end
      when w="TITLE" | w="RESET" | w="BRK" | w="SPACE" | w="EJECT" then nop
      otherwise do; code~append(.array~of(line,t,labels,entryAt)); labels=.array~new; if entryAt\==.nil then entryAt=.nil; end
    end
  end
  line=lines~items; if statements~items>0 then line=statements[statements~items][1]
  if \ended then call fault "BAD_DIRECTIVE","the program does not end with PEND;","The last statement of an MI program is PEND."
  if written=0 then call fault "NO_CODE","there is no instruction in this program"
  do l over laterBased; line=l[1]; l[2]~base=self~find(l[3])~number; if self~find(l[3])~kind\=2 then call fault "BAD_OPERAND",l[2]~name "is based on" l[3]", which is no pointer"; end
  do e over entries; line=e[1]; l=self~find(e[3]); if l~kind\=6 then call fault "BAD_OPERAND",e[3] "is no operand list"; e[2]~base=l~number; end
  do o over table; if o~waits then do; line=o~line; call fault "BAD_OPERAND",o~name~changestr("$P.","") "is declared with PARM, and no parameter list names it","DCL OL LIST (" || o~name~changestr("$P.","") || ") PARM EXT; for the caller of the program, PARM INT; for a routine inside."; end; end
  /* =+2 and =-1: the instruction that is meant gets a label that nobody sees */
  do k=1 to code~items
    t=code[k][2]; line=code[k][1]; q=""
    do j=1 to t~length-2
      c=t~subchar(j); if q\=="" then do; if c==q then q=""; iterate; end; if c=="'" | c=='"' then do; q=c; iterate; end
      if c\=="=" | pos(t~subchar(j+1),"+-")=0 | j=1 then iterate
      if pos(t~subchar(j-1)," (,")=0 then iterate
      n=""; do m=j+2 to t~length; if t~subchar(m)~datatype("W") then n=n||t~subchar(m); else leave; end
      if n=="" then iterate
      to=k+(t~subchar(j+1)n)
      if to<1 | to>code~items then call fault "BAD_LABEL","="t~subchar(j+1)n "leads out of the program","A relative target counts instructions from this one."
      if byName["$="to]==.nil then do; o=.MiDeclared~new; o~number=table~items+1; o~kind=4; o~name="$="to; o~line=line; table~append(o); byName["$="to]=o; code[to][3]~append(o); end
    end
  end
  /* two rounds: the second knows every place */
  do round=1 to 2
    final=(round=2); here=origin+.MiCpu~stream+4; stream=.mutablebuffer~new; called=.false
    current=0
    do c over code
      current=current+1; line=c[1]; do o over c[3]; o~place=here; end; if c[4]\==.nil then c[4]~place=here
      /* the mark of an instruction that control can reach from elsewhere: a label, an entry, the way back from CALLI */
      marked=(c[3]~items>0)|(c[4]\==.nil)|called; called=(c[2]~word(1)~translate(" ","(")~word(1)~upper=="CALLI")
      if c~items=5 then b=d2c(608+8192*marked,2); else b=self~instruction(c[2],marked)
      if final then do
        x=.AsmLine~new(line,lines[line]); x~address=here; x~length=b~length; x~bytes=b; x~isCode=.true; x~group="code/rx"; if c[3]~items>0 then x~label=c[3][1]~name
        program~listing~append(x); program~mark(here,line); do o over c[3]; program~symbols[prefix||o~name]=here; program~spaces[prefix||o~name]=""; end
      end
      stream~append(b); here=here+b~length
    end
  end
  do m over monitors; line=m[1]; o=self~find(m[3])
    if m[2]~digits=0 then if o~kind\=4 then call fault "BAD_OPERAND","the monitor" m[2]~name "branches to" m[3]", which is no label"
    if m[2]~digits=1 then if o~kind\=5 | o~type\=0 then call fault "BAD_OPERAND","the monitor" m[2]~name "calls" m[3]", which is no internal entry point","ENTRY" m[3] "INT;"
    if m[2]~digits=2 then do; if o~kind\=2 | o~type\=4 | o~based\=0 then call fault "BAD_OPERAND","the monitor" m[2]~name "calls" m[3]", which is no system pointer in static storage","DCL SYSPTR" m[3] "INIT(""NAME"", TYPE(PGM));"; m[2]~place=o~number; iterate; end
    m[2]~place=o~place
  end
  line=0; e=.nil
  do o over table; if o~kind=5 & o~type=1 then if e==.nil then e=o; end
  if part=1 then program~entryName="the first instruction"
  if e==.nil then do; start=origin+.MiCpu~stream+4; f=.AsmFault~new("NO_ENTRY","there is no ENTRY statement with EXT"suffix"; the program begins at its first instruction"); program~notes~append(f); end
  else do; start=e~place; if part=1 then program~entryName=e~name; end
  if part=1 then program~entry=start
  do p over pointers                          /* INIT of automatic pointers: every invocation sets them anew */
    if p[1]~based\=3 then iterate
    line=p[1]~line; if p[2]=4 then do; p[1]~start=2147483648+self~partOf(p[3]); iterate; end
    o=self~find(p[3]); if p[2]=2 then do; if o~kind\=4 then call fault "BAD_OPERAND",p[3] "is no label"; end; else if o~kind>3 | o~based=1 | o~based=2 then call fault "BAD_OPERAND",p[3] "has no storage of its own"
    p[1]~start=o~number
  end
  line=0; autoSize=autoPlace+(-autoPlace)//16+16*(autoPlace//16>0)
  t=stream~string
  program~segments~append(.AsmSegment~new(origin+.MiCpu~stream,t~length+4,"rx","the instruction stream"suffix,d2c(t~length+4,4)t,copies("1",t~length+4),""))
  t="00"x||d2c(flags)||d2c(outerList,2)||d2c(autoSize,4)||d2c(start,4)||d2c(arguments,2)||d2c(least,2)||copies("00"x,16)||names[part]~left(30,"00"x)~left(48,"00"x); do o over table; t=t||o~coded; end; t=t||copies("00"x,.MiCpu~record)
  program~segments~append(.AsmSegment~new(origin+.MiCpu~table,t~length,"r","the object table"suffix,t,copies("1",t~length),""))
  self~storage(origin+self~constants,"r","the constants"suffix,.true)
  self~storage(origin+self~static,"rw","the storage of the program"suffix,.false)
  if autoSize>0 then do
    if autoSize>65536 then call fault "DOES_NOT_FIT","the program needs" autoSize "bytes of automatic storage; 65536 are the most here"
    from=origin+.MiCpu~image; d=.mutablebuffer~new(copies("00"x,autoSize)); k=.mutablebuffer~new(copies(word("0 1",1+flags%64//2),autoSize)); automatic=.true
    do x over fixed; if x[1]>=from & x[1]<from+65536 then do; d~overlay(x[2],x[1]-from+1); k~overlay(copies("1",x[2]~length),x[1]-from+1); end; end
    program~segments~append(.AsmSegment~new(from,autoSize,"r","the first values of automatic storage"suffix,d~string,k~string,""))
  end
  if arguments>0 then do
    program~segments~append(.AsmSegment~new(origin+.MiJob~pointers,16*arguments,"rw","the parameters"suffix,copies("00"x,16*arguments),copies("0",16*arguments),""))
    if part=1 then do k=1 to arguments
      size=0; do o over table; if o~kind=1 & o~based=1 then if table[o~base]~place=.MiJob~pointers+16*(k-1) & table[o~base]~based=0 then size=max(size,o~place+max(1,o~elements)*max(o~each,o~length)); end
      if size>4096 then call fault "DOES_NOT_FIT","an argument of" size "bytes; 4096 are the most here"
      if size>0 then program~segments~append(.AsmSegment~new(.MiJob~arguments+4096*(k-1),size,"rw","argument" k,copies("00"x,size),copies("0",size),""))
    end
  end
  do o over table
    if o~kind>3 | o~based>0 & o~kind\=1 | o~based=1 & part>1 then iterate
    if o~based=0 then a=o~place
    else if o~based=1 then do; if o~place\=0 then iterate; b=table[o~base]; if b~based\=0 | b~place<.MiJob~pointers then iterate; a=.MiJob~arguments+256*(b~place-.MiJob~pointers); end
    else iterate
    if o~name~left(1)\=="$" then do; program~symbols[prefix||o~name]=a; program~spaces[prefix||o~name]=""; end
  end
  do p over pointers; if p[1]~based\=3 then program~functions~append(.array~of("INIT" prefix||p[1]~name,p[1]~place,p[2])); end
::method partOf private                    /* the number of a program in this source, or 0 */
  expose names
  use arg name
  do k=1 to names~items; if names[k]==name then return k; end
  return 0
::method storage private                   /* what has a fixed place, with its first values */
  expose fixed program pointers table place flags
  use arg from,perm,name,constant
  top=from; if constant then do o over table; if o~kind=6 then top=max(top,o~place+max(2,2*o~elements)); end
  do o over table; if o~based=0 & (o~kind=1 | o~kind=2 | o~kind=3) & (o~kind=3)=constant & o~place>=from & o~place<from+65536 then top=max(top,o~place+max(o~length,o~elements*o~each)); end
  if top=from then return
  if top-from>65536 then call fault "DOES_NOT_FIT","the program needs" top-from "bytes of storage; 65536 are the most here"
  top=top+(-(top-from))//16+16*((top-from)//16>0)
  d=.mutablebuffer~new(copies("00"x,top-from)); k=.mutablebuffer~new(copies(word("0 1",1+(flags%32//2=1 & \constant)),top-from))
  do x over fixed
    if x[1]<from | x[1]>=from+65536 then iterate
    d~overlay(x[2],x[1]-from+1); k~overlay(copies("1",x[2]~length),x[1]-from+1)
  end
  do p over pointers; if p[1]~based\=3 & p[1]~place>=from & p[1]~place<from+65536 then do; d~overlay(copies("00"x,8)d2c(self~addressOf(p[1],p[3]),8),p[1]~place-from+1); k~overlay(copies("1",16),p[1]~place-from+1); end; end
  program~segments~append(.AsmSegment~new(from,top-from,perm,name,d~string,k~string,""))
::method addressOf private
  expose line
  use arg p,name
  if p~type=4 then do; k=self~partOf(name); if k=0 then return 0; return (k-1)*.MiCpu~stride+.MiCpu~stream; end
  o=self~find(name)
  if p~type=2 then do; if o~kind\=4 then call fault "BAD_OPERAND",name "is no label"; return o~place; end
  if o~based\=0 | o~kind>3 then call fault "BAD_OPERAND",name "has no fixed place, so" p~name "cannot start with its address"
  return o~place
/* ---- text ---- */
::method statements private                /* array of (line, text without comments) */
  use arg lines
  out=.array~new; t=.mutablebuffer~new; quote=""; comment=.false; first=0; n=0
  do l over lines
    n=n+1; i=1; l=l~translate(" ","09"x)
    do while i<=l~length
      c=l~subchar(i); two=l~substr(i,2)
      if comment then do; if two=="*/" then do; comment=.false; i=i+1; t~append(" "); if said~upper~pos("QPRCRTPG:")>0 then out~append(.array~of(opened,"",said)); end; else said=said||c; i=i+1; iterate; end
      if quote\=="" then do; t~append(c); if c==quote then quote=""; i=i+1; iterate; end
      if two=="/*" then do; comment=.true; opened=n; said=""; i=i+2; iterate; end
      if c=="'" | c=='"' then quote=c
      if c==";" then do; if t~string\="" then out~append(.array~of(first,t~string~strip)); t=.mutablebuffer~new; first=0; end
      else do; t~append(c); if first=0 & c\=" " then first=n; end
      i=i+1
    end
    if quote\=="" then do; f=.AsmFault~new("BAD_OPERAND","a quote is not closed"); f~line=n; raise syntax 93.900 array(f); end
    t~append(" "); if comment then said=said" "
  end
  if comment then do; f=.AsmFault~new("BAD_DIRECTIVE","a comment is not closed"); f~line=opened; raise syntax 93.900 array(f); end
  if t~string\="" then do; f=.AsmFault~new("BAD_DIRECTIVE","the last statement has no ; at its end"); f~line=first; raise syntax 93.900 array(f); end
  return out
::method labelOf private
  use arg t
  p=t~pos(":"); if p<2 then return ""
  n=t~left(p-1)~strip; if n~pos("'")>0 | n~pos('"')>0 | n~words\=1 | n~pos("(")>0 then return ""
  self~checkName(n)
  return n
::method checkName private
  use arg n
  if n=="" | n~length>48 | n~verify("/,;():<+'%""","M")>0 | n~words\=1 | pos(n~left(1),"0123456789-")>0 then call fault "BAD_LABEL","'"n"' cannot be a name","A name has 1 to 48 characters, does not begin with a digit or a hyphen, and has none of / , ; ( ) : < + ' % in it."
::method pieces private                    /* a, b(c,d), e -> parts at commas outside brackets and quotes; also at blanks when asked */
  use arg t,atBlanks=.false
  out=.array~new; depth=0; q=""; from=1
  do i=1 to t~length
    c=t~subchar(i)
    if q\=="" then do; if c==q then q=""; iterate; end
    if c=="'" | c=='"' then q=c
    if c="(" then depth=depth+1; if c=")" then depth=depth-1
    if depth<0 then leave
    if depth=0 then if \atBlanks & c=="," | atBlanks & c==" " then do; out~append(t~substr(from,i-from)~strip); from=i+1; end
  end
  if depth\=0 then call fault "BAD_OPERAND","brackets do not match in '"t"'"
  out~append(t~substr(from)~strip)
  return out
/* ---- declarations ---- */
::method add private
  expose table byName line
  use arg name,kind
  if name\=="" & name\=="*" then do
    self~checkName(name)
    if byName[name]\==.nil then call fault "LABEL_TWICE",name "is already declared on line" byName[name]~line
  end
  o=.MiDeclared~new; o~number=table~items+1; o~kind=kind; o~name=name; o~line=line; table~append(o)
  if name\=="" & name\=="*" then byName[name]=o
  return o
::method find private
  expose byName
  use arg name
  if byName[name]\==.nil then return byName[name]
  h=""; do n over byName~allIndexes; if n~caselessEquals(name) then h="There is" n": upper and lower case are different."; end
  call fault "UNDEFINED_LABEL",name "is not declared",h
::method settle private                    /* a place in the storage of the program */
  expose place
  use arg size,boundary
  place=place+(-place)//boundary+boundary*(place//boundary>0); a=place; place=place+size
  return a
::method declare private
  expose arguments pointers laterBased fixed table byName line origin autoPlace
  use arg t
  parse var t what rest
  what=what~upper; rest=rest~strip
  /* NAME, NAME (dimension), or NAME(dimension) */
  p=1; do while p<=rest~length; c=rest~subchar(p); if c==" " | c=="(" then leave; p=p+1; end
  name=rest~left(p-1); rest=rest~substr(p)~strip; dimension=""
  if what="DD" | wordpos(what,"SPCPTR INSPTR SYSPTR PTR")>0 then if rest~left(1)="(" then do; parse var rest "(" dimension ")" rest; end
  if what="EXCM" then do; self~monitor(name,rest); return; end
  kind=wordpos(what,"DD SPCPTR INSPTR PTR CON OL SYSPTR")
  if kind=0 then call fault "NOT_MODELLED","declares" what,"Modelled: DD, SPCPTR, INSPTR, SYSPTR, PTR, CON, OL, EXCM."
  if name=="" then call fault "BAD_DIRECTIVE","DCL" what "needs a name"
  if what="OL" then do; self~list(name,rest); return; end
  if name=="*" then name="$"table~items+1
  o=self~add(name,word("1 2 2 2 3 6 2",kind)); o~type=0; o~length=2; typed=.false; unsigned=.false; init=.nil; base=""; over=""; pos=1; own=.false; auto=.false; parm=.false; scalarParm=.false; boundary=1; step=0
  if o~kind=2 then do; o~type=wordpos(what,"SPCPTR INSPTR - SYSPTR"); o~length=16; boundary=16; typed=.true; end
  o~elements=1; o~first=1
  if dimension\="" then do
    parse var dimension lo ":" hi; if hi="" then do; hi=lo; lo=1; end
    if \lo~datatype("W") | \hi~datatype("W") then call fault "BAD_DIRECTIVE","'"dimension"' is not a size of an array"
    if hi<lo then call fault "BAD_DIRECTIVE","'"dimension"' is not a size of an array"
    o~first=lo+0; o~elements=hi-lo+1
  end
  i=0
  do a over self~joined(rest)
    parse var a k "(" v; k=k~strip~upper; v=v~strip; has=(a~pos("(")>0); if has then v=v~left(v~length-1)~strip
    select
      when wordpos(k,"BIN PKD ZND CHAR FLT")>0 & o~kind\=2 then do
        typed=.true; self~typed(o,k,v,has)
      end
      when k="UNSGND" then unsigned=.true
      when k="INIT" then init=v
      when k="BAS" then base=v
      when k="DEF" then over=v
      when k="POS" then do; if \v~datatype("W") then call fault "BAD_DIRECTIVE","POS needs a number"; pos=v; end
      when k="AEO" then do; if \v~datatype("W") then call fault "BAD_DIRECTIVE","AEO needs a number"; step=v; end
      when k="BDRY" then do; if wordpos(v,"1 2 4 8 16")=0 then call fault "BAD_DIRECTIVE","BDRY can be 1, 2, 4, 8 or 16"; boundary=max(boundary,v); end
      when k="PARM" & o~kind=2 then parm=.true
      when k="PARM" & o~kind=1 then scalarParm=.true
      when k="AUTO" then auto=.true
      when wordpos(k,"STAT DIR INT")>0 then own=.true
      when wordpos(k,"BASPCO EXT PARM")>0 then call fault "NOT_MODELLED","declares" name "with" k
      otherwise call fault "BAD_DIRECTIVE","'"a"' is not known in a declaration"
    end
  end
  if unsigned then do; if o~type\=0 | o~kind=2 then call fault "BAD_DIRECTIVE","only BIN can be UNSGND"; o~type=10; end
  o~each=max(step,o~length)
  size=o~elements*o~each
  select
    when o~kind=3 then do; o~place=self~constantPlace(o~length); if init==.nil then call fault "BAD_DIRECTIVE","the constant" name "needs INIT"; end
    when parm then do; o~place=-1; o~based=0; o~waits=.true; end
    when scalarParm then do               /* a scalar parameter is the argument's storage: it lies behind a pointer that nobody sees */
      h=.MiDeclared~new; h~number=table~items+1; h~kind=2; h~type=1; h~length=16; h~each=16; h~name="$P."name; h~line=line; h~place=-1; h~waits=.true; table~append(h); byName["$P."name]=h
      o~based=1; o~base=h~number; o~place=0
    end
    when over\=="" then do
      d=byName[over]; if d==.nil then call fault "UNDEFINED_LABEL",name "lies over" over", which is not declared yet"
      if d~kind>2 then call fault "BAD_OPERAND",name "lies over" over", which has no storage"
      if pos<1 | pos-1+size>d~elements*d~each then call fault "OUTSIDE_STRING",name "needs" size "bytes from place" pos "of" over", which has" d~elements*d~each
      o~place=d~place+pos-1; o~based=d~based; o~base=d~base; if d~late\==.nil then do; o~late=d~late; laterBased~append(.array~of(line,o,d~late)); end
    end
    when base=="*" then do; o~based=2; o~place=pos-1; end
    when base\=="" then do; o~based=1; o~place=pos-1; o~late=base; laterBased~append(.array~of(line,o,base)); end
    when auto then do; o~based=3; autoPlace=autoPlace+(-autoPlace)//boundary+boundary*(autoPlace//boundary>0); o~place=autoPlace; autoPlace=autoPlace+size; end
    otherwise o~place=self~settle(size,boundary)
  end
  if auto then if o~based\=3 then call fault "BAD_DIRECTIVE",name "cannot be AUTO: it has no storage of its own"
  if init\==.nil then do
    if o~based=1 | o~based=2 | parm then call fault "BAD_DIRECTIVE",name "has no storage of its own that could be filled by INIT"
    if o~kind=2 then do; if o~type=0 then call fault "BAD_DIRECTIVE","INIT needs SPCPTR, INSPTR or SYSPTR"; if o~type=4 then init=self~systemName(init); pointers~append(.array~of(o,o~type,init)); end
    else do
      n=0
      do v over self~pieces(init)
        n=n+1; if n>o~elements then call fault "BAD_DIRECTIVE","INIT gives more values than" name "has elements"
        if v~left(1)="*" then call fault "NOT_MODELLED","repeats values in INIT"
        fixed~append(.array~of(o~place+(o~based=3)*(origin+.MiCpu~image)+(n-1)*o~each,self~value(o,v)))
      end
    end
  end
::method systemName private                /* "NAME", CTX("LIBRARY"), TYPE(PGM) -> NAME */
  use arg t
  p=self~pieces(t); x=self~literal(p[1]); if x==.nil then x=.array~of("",""); if x[1]\=="C" then call fault "BAD_DIRECTIVE","INIT of a system pointer needs the name of a program, not" p[1],"INIT(""PAYROLL"", TYPE(PGM))"
  do k=2 to p~items
    parse upper value p[k] with w "(" v ")"
    if w~strip="CTX" then iterate
    if w~strip\="TYPE" | v~strip\="PGM" then call fault "NOT_MODELLED","points to a system object with" p[k],"Modelled: TYPE(PGM); the library in CTX is read and not used."
  end
  return fromEbcdic(x[2])~strip~upper
::method monitor private                   /* an exception monitor: number, branch point, what to do */
  expose monitors line
  use arg name,rest
  ids=.array~new; to=""; does=0; cv=0; cvb=""; routine=0
  do a over self~joined(rest)
    parse var a k "(" v; k=k~strip~upper; v=v~strip; if a~pos("(")>0 then v=v~left(v~length-1)~strip
    select
      when k="EXCID" then do
        do v over self~pieces(v)
          x=self~literal(v); if x==.nil then x=.array~of("","")
          if x[1]\=="N" | x[3]\=="BIN" then call fault "BAD_DIRECTIVE","EXCID needs a number, not '"v"'","MCH1202 is written H'0C02': each half in hexadecimal."
          id=x[2]; if id<0 | id>65535 then call fault "BAD_DIRECTIVE","EXCID has 2 bytes, and" v "does not fit"
          ids~append(id)
        end
        if ids~items>5 then call fault "DOES_NOT_FIT","a monitor with" ids~items "numbers; 5 are the most here"
      end
      when k="BP" then to=v
      when k="CV" then do; x=self~literal(v); if x==.nil then x=.array~of("",""); if x[1]\=="C" then call fault "BAD_DIRECTIVE","CV needs a string, not" v
        /* the machine's own exceptions compare as four bytes of zero, which the system shows as MCH; a longer value never fits */
        cv=1; cvb=x[2]; if cvb==toEbcdic("MCH") then cvb="000000"x; if cvb~length>32 then call fault "BAD_DIRECTIVE","a compare value has 1 to 32 bytes"; end
      when k="IMD" then does=0
      when k="SKP" then does=1
      when k="RSG" then does=2
      when k="IGN" then does=3
      when k="DFR" then does=4
      when k="INT" then do; to=v; routine=1; end
      when k="EXT" then do; to=v; routine=2; end
      otherwise call fault "BAD_DIRECTIVE","'"a"' is not known in the declaration of a monitor"
    end
  end
  if ids~items=0 then call fault "BAD_DIRECTIVE","the monitor" name "names no exception: EXCID(H'0C02')"
  if to=="" then call fault "BAD_DIRECTIVE","the monitor" name "names no place to go on: BP(LABEL)"
  if name=="*" then name="$monitor"monitors~items+1
  count=ids~items; do while ids~items<5; ids~append(0); end; e=ids[2]*65536+ids[3]; g=ids[4]*65536+ids[5]
  o=self~add(name,7); o~each=e; o~first=g; o~type=does; o~length=ids[1]; o~elements=count; o~base=cv; o~cv=cvb; o~digits=routine; monitors~append(.array~of(line,o,to))
::method joined private                    /* PKD (7,2) and PKD(7,2) are the same */
  use arg t
  out=.array~new
  do x over self~pieces(t,.true)
    if x=="" then iterate
    if x~left(1)="(" & out~items>0 then out[out~items]=out[out~items]x
    else out~append(x)
  end
  return out
::method typed private
  use arg o,k,v,has
  v=v~space(0)
  select case k
    when "BIN" then do; if \has then v=2; if v\=2 & v\=4 then call fault "BAD_DIRECTIVE","BIN can have 2 or 4 bytes, not" v; o~type=0; o~length=v; end
    when "FLT" then call fault "NOT_MODELLED","declares floating point","Modelled: BIN, PKD, ZND, CHAR."
    when "CHAR" then do
      if \has then v=1; if \v~datatype("W") then call fault "BAD_DIRECTIVE","'"v"' is no length of a string"
      if v<1 | v>32767 then call fault "BAD_DIRECTIVE","a string has 1 to 32767 bytes, not" v; o~type=4; o~length=v
    end
    otherwise do
      parse var v d "," f; if f="" then f=0
      if \d~datatype("W") | \f~datatype("W") then call fault "BAD_DIRECTIVE",k"("v") needs digits, and digits behind the point"
      if d<1 | d>31 | f<0 | f>d then call fault "BAD_DIRECTIVE",k"("v"): 1 to 31 digits, and not more of them behind the point"
      o~digits=d; o~fraction=f; o~type=2; o~length=d; if k="PKD" then do; o~type=3; o~length=d%2+1; end
    end
  end
::method constantPlace private
  expose nextConstant
  use arg n
  a=nextConstant; nextConstant=nextConstant+n
  return a
::method list private
  expose arguments table byName fixed origin outerList least
  use arg name,rest
  parse var rest "(" names ")" how
  o=self~add(name,6); how=how~upper~space
  parm=(wordpos("PARM",how)>0); arg=(wordpos("ARG",how)>0); outer=(wordpos("EXT",how)>0)
  if \parm & \arg then call fault "BAD_DIRECTIVE","the operand list" name "is neither PARM nor ARG"
  k=0; numbers=""
  do n over self~pieces(names)
    x=byName[n]; if x==.nil then call fault "UNDEFINED_LABEL",n "is not declared; what is in an operand list is declared before it"
    if parm then do
      if byName["$P."n]\==.nil then x=byName["$P."n]
      if x~kind\=2 | \x~waits then call fault "BAD_OPERAND",n "is in the parameter list, and is not declared with PARM"
      if outer then x~place=origin+.MiJob~pointers+16*k; else x~place=self~settle(16,16)       /* of a routine inside: a pointer in the program's storage */
      x~waits=.false
    end
    else if x~kind>3 then call fault "BAD_OPERAND",n "is in the argument list, and has no storage"
    numbers=numbers||d2c(x~number,2); k=k+1
  end
  if k>255 then call fault "DOES_NOT_FIT","an operand list with" k "names; 255 are the most"
  o~elements=k; o~place=self~constantPlace(max(2,2*k)); if k>0 then fixed~append(.array~of(o~place,numbers))
  if parm & outer then do; if arguments>0 then call fault "BAD_DIRECTIVE","there is more than one list of external parameters"; arguments=k; outerList=o~number; least=k
    if how~pos("MIN(")>0 then do; parse var how "MIN(" least ")"; if \least~datatype("W") then call fault "BAD_DIRECTIVE","MIN needs a number"; if least<0 | least>k then call fault "BAD_DIRECTIVE","MIN("least") does not fit" k "parameter(s)"; least=least+0; end
  end
::method entry private
  expose entryAt entries line
  use arg t
  parse var t name rest
  if name~pos("(")>0 then parse var t name "(" rest
  up=t~upper; o=self~add(name~strip,5); o~type=(up~wordpos("EXT")>0); o~length=1
  parse var t . "(" listed ")" .; if o~type=0 & listed\="" then entries~append(.array~of(line,o,listed~strip))
  entryAt=o
/* ---- values ---- */
::method value private                     /* text of a constant -> the bytes of that object */
  use arg o,t
  x=self~literal(t); if x==.nil then call fault "BAD_OPERAND","'"t"' is no constant"
  if o~type=4 then do; if x[1]\=="C" then call fault "BAD_OPERAND","'"t"' is a number, and" o~name "is a string"; return x[2]~left(o~length,"40"x); end
  if x[1]=="C" then do; if x[2]~length\=o~length then call fault "BAD_OPERAND","'"t"' is a string, and" o~name "is a number"; return x[2]; end
  return .MiObject~new(o~number,o~coded)~coded(x[2],0)
::method literal private                   /* array: "N" number type digits fraction, or "C" bytes; .nil when it is none */
  use arg t
  t=t~strip; u=t~upper
  if t~datatype("W") & t~verify("+-0123456789")=0 then do
    if t<-2147483648 | t>4294967295 then call fault "OUT_OF_RANGE","the integer" t "needs more than 4 bytes"
    return .array~of("N",t+0,"BIN",4,0)
  end
  if t~datatype("N") then call fault "BAD_OPERAND",t "is not a constant of MI","A number with a point is written P'"t"' or Z'"t"'."
  parse var t k "'" v; q="'"; if t~pos("""")>0 & (t~pos("'")=0 | t~pos("""")<t~pos("'")) then do; parse var t k """" v; q=""""; end
  if t~right(1)\==q | t~length<2 then return .nil
  v=v~left(v~length-1); k=k~upper~strip; if v=="" then call fault "BAD_OPERAND","the constant" t "is empty"
  select case k
    when "","C" then return .array~of("C",toEbcdic(v))
    when "X" then do; if \v~datatype("X") | v~length//2=1 then call fault "BAD_OPERAND",t "is not pairs of hexadecimal digits"; return .array~of("C",x2c(v)); end
    when "H" then do; if \v~datatype("X") | v~length>8 then call fault "BAD_OPERAND",t "is no number of up to 4 bytes"; return .array~of("N",x2d(v),"BIN",4,0); end
    when "P","Z" then do
      if \v~datatype("N") | v~verify("+-.0123456789")>0 then call fault "BAD_OPERAND",t "is no decimal number"
      parse value v~strip("L","+")~strip("L","-") with a "." b
      a=a~strip("L","0")
      if (a||b)~length>31 then call fault "OUT_OF_RANGE",t "has more than 31 digits"
      return .array~of("N",v+0,word("PKD ZND",1+(k="Z")),max(1,(a||b)~length),b~length)
    end
    when "F","E","XF","XE" then call fault "NOT_MODELLED","the floating-point constant" t
    otherwise return .nil
  end
::method constant private                  /* a constant that the instruction names gets an object of its own */
  expose byName fixed
  use arg t,x
  n="$"t
  if byName[n]==.nil then do
    o=self~quiet(n)
    if x[1]=="C" then do; o~type=4; o~length=x[2]~length; d=x[2]; end
    else if x[3]=="BIN" then self~typed(o,"BIN",4,.true)
    else self~typed(o,x[3],x[4]","||x[5],.true)
    o~each=o~length; o~elements=1; o~place=self~constantPlace(o~length)
    if x[1]=="N" then do; if x[3]=="BIN" & x[2]>2147483647 then o~type=10; d=.MiObject~new(0,o~coded)~coded(x[2],0); end
    fixed~append(.array~of(o~place,d))
  end
  return byName[n]
::method quiet private
  expose table byName line
  use arg n
  o=.MiDeclared~new; o~number=table~items+1; o~kind=3; o~name=n~left(48)~strip; o~line=line; o~first=1; table~append(o); byName[n]=o
  return o
/* ---- instructions ---- */
::method instruction private               /* text -> words */
  expose set final
  use arg t,marked
  /* the conditions stand behind a / that is not in quotes or brackets */
  q=""; depth=0; cut=0
  do i=1 to t~length; c=t~subchar(i); if q\=="" then do; if c==q then q=""; iterate; end; if c=="'" | c=='"' then q=c; if c="(" then depth=depth+1; if c=")" then depth=depth-1; if c="/" & depth=0 then do; cut=i; leave; end; end
  after=""; if cut>0 then do; after=t~substr(cut+1)~strip; t=t~left(cut-1)~strip; end
  parse var t m rest; form=""
  if m~pos("(")>0 then do; parse var t m "(" form ")" rest; end
  else if rest~strip~left(1)="(" then do; parse var rest "(" form ")" rest; end
  m=m~strip~upper; form=form~upper~space(0); rest=rest~strip
  if m=="END" then call fault "UNKNOWN_INSTRUCTION","END is not written in a program","PEND ends the program and makes the instruction END."
  p=set~published(m)
  if p==.nil then do
    why=set~refusal(m); if why\==.nil then call fault "NOT_ON_THIS_CHIP",m why
    call fault "UNKNOWN_INSTRUCTION",m "is not an instruction of the" set~title,set~suggest(m)
  end
  f=p~forms[1]; allowed=f~sizes[1]; word_=x2d(f~encoding); kinds=f~operands~copy
  if form~verify("BIRS")>0 | form~pos("B")>0 & form~pos("I")>0 then call fault "NO_SUCH_FORM",m"("form"): the optional forms are B branch, I indicator, R round and S short"
  do i=1 to form~length; if allowed~pos(form~subchar(i))=0 then call fault "NO_SUCH_FORM",m "has no form" form~subchar(i); end
  short=(form~pos("S")>0); opt=256*short+512*(form~pos("R")>0)
  branch=form~pos("B")>0; indicator=form~pos("I")>0
  if branch then opt=opt+3072; if indicator then opt=opt+2048
  if \branch & \indicator then if allowed~pos("B")>0 then if f~sizes~items>1 then if wordpos(f~sizes[2],"HI EQ ZER")>0 & m\=="SCAN" & m\=="VERIFY" & wordpos(m,"AND OR XOR NOT")=0 then call fault "BAD_OPERAND",m "only tests, so it needs its conditions:" m"(B) or" m"(I), then /" f~sizes[2]"(...)"
  if (branch | indicator) & after=="" then call fault "BAD_OPERAND",m"("form") needs its conditions: /" f~sizes[2]"(...)"
  if after\=="" & \branch & \indicator then call fault "BAD_OPERAND","conditions stand behind the /, and" m "is not written" m"(B) or" m"(I)"
  if short then kinds~delete(2)
  a=.array~new; if rest\=="" then a=self~pieces(rest)
  if a~items\=kinds~items then call fault "BAD_OPERAND",m "takes" kinds~items "operand(s), and" a~items "are written",m":" p~summary
  w=word_+opt+8192*marked; b=d2c(w,2)
  tail=""; ext=0
  if after\=="" then do
    names=f~sizes~copy; names~delete(1); n=0; used=.set~new
    do x over self~pieces(after)
      parse var x k "(" v; k=k~strip~upper; v=v~strip; if v~right(1)\=")" then call fault "BAD_OPERAND","'"||x"' is not a condition with its target, like HI(LABEL)"
      v=v~left(v~length-1)~strip
      g=self~group(k,names,m); n=n+1; if n>4 then call fault "BAD_OPERAND","at most 4 conditions can be named"
      if used~hasIndex(g//8) & g<8 then call fault "BAD_OPERAND","the condition" k "is named twice"; used~put(g//8)
      ext=ext+g*16**(4-n)
      if branch then tail=tail||self~operand(v,"b",m); else tail=tail||self~operand(v,"C",m)
    end
    b=b||d2c(ext,2)
  end
  do i=1 to kinds~items; b=b||self~operand(a[i],kinds[i],m); end
  return b||tail
::method group private                     /* a word for a condition -> its number */
  use arg k,names,m
  x=k; not=0
  if names~hasItem(k)=.false then if k~left(1)="N" then if names~hasItem(k~substr(2)) then do; x=k~substr(2); not=1; end
  g=0; do i=1 to 4; if wordpos(x,word("HI,POS,ZC LO,NEG,NTZNTC,IGN EQ,ZER,ZNTC,DFR,SGN UNOR,NAN,NTZC,UNEQ",i)~translate(" ",","))>0 then g=word("1 2 4 7",i); end
  if \names~hasItem(x) then do
    alias=word("HI LO NLO NHI NEQ EQ EQ",max(1,wordpos(k,"GT LT GE LE NE EQUAL E"))); h=""
    if wordpos(k,"GT LT GE LE NE")>0 then h="Write" alias"."
    call fault "NO_SUCH_CONDITION","there is no condition" k "in MI",(h "The conditions of" m "are" names~toString("L",", ")", and with N in front their opposites.")~strip
  end
  if not then if wordpos(x,"IGN DFR")>0 then call fault "NO_SUCH_CONDITION",x "cannot be negated: there is no" k,"IBM's syntax takes N before every condition but IGN and DFR."
  if not then return word("9 10 12 15",wordpos(g,"1 2 4 7"))
  return g
::method operand private                   /* text -> words */
  expose byName final here current
  use arg t,kind,m
  if t=="*" then do; if wordpos(kind,"l r z x 0")=0 then call fault "BAD_OPERAND",m "needs an operand where * is written"; return "0000"x; end
  if t=="" then call fault "BAD_OPERAND","an operand of" m "is missing"
  if kind=="b" & t~left(1)="=" then do            /* so many instructions on or back; the place has a label of its own */
    o=byName["$="current+t~substr(2)]; if o==.nil then call fault "BAD_OPERAND","'"t"' is no number of instructions, like =+2 or =-1"
    return d2c(o~number,2)
  end
  base=0
  p=t~pos("->"); if p>0 then do; base=self~find(t~left(p-1)~strip)~number; if self~find(t~left(p-1)~strip)~kind\=2 then call fault "BAD_OPERAND",t~left(p-1)~strip "is no pointer"; t=t~substr(p+2)~strip; end
  if kind=="0" then call fault "NOT_MODELLED",m "with" t,"Write * here: lists of return points are not modelled."
  x=self~literal(t)
  if x\==.nil then do
    if base\=0 then call fault "BAD_OPERAND","a constant has no pointer"
    if wordpos(kind,"n c k 7 o a r s x")=0 | wordpos(kind,"n r")>0 & x[1]=="C" then call fault "BAD_OPERAND",m "cannot take" t "here",self~wanted(kind)
    if wordpos(kind,"c k a x")>0 & x[1]=="N" then call fault "BAD_OPERAND",m "takes a string here, not" t,"One byte is written X'"d2x(max(0,x[2]//256),2)"'."
    if x[1]=="C" then if x[2]~length=1 & kind\=="o" & kind\=="7" then return d2c(8192+c2d(x[2]),2)
    if wordpos(kind,"n r s")>0 & x[3]=="BIN" then if x[2]>=-4096 & x[2]<8192 then do; if x[2]>=0 then return d2c(8192+x[2],2); return d2c(40960+8192+x[2],2); end
    return d2c(self~constant(t,x)~number,2)
  end
  sub=""; if t~right(1)=")" then do; parse var t t "(" sub; sub=sub~left(sub~length-1)~strip; t=t~strip; if sub=="" then call fault "BAD_OPERAND","nothing stands in the brackets behind" t; end
  o=self~find(t); self~suits(o,kind,m)
  z=0; more=""
  if base\=0 then do; if o~based=0 then call fault "BAD_OPERAND",t "is not based, so it takes no pointer"; z=4; more=d2c(base,2); end
  else if o~based=2 then call fault "BAD_OPERAND",t "is declared with BAS(*) and needs a pointer before it: PTR->"t
  if sub\=="" then do
    parse var sub i ":" n
    if n\=="" then do; if o~type\=4 | o~kind=2 then call fault "BAD_OPERAND",t "is no string, so it has no parts"; z=z+3; more=more||self~operand(i~strip,"n",m)self~operand(n~strip,"n",m); end
    else do; if o~elements=1 then call fault "BAD_OPERAND",t "is no array","A part of a string is" t"("i":length)."; z=z+2; more=more||self~operand(i~strip,"n",m); end
  end
  else if o~elements>1 & o~kind=1 then call fault "BAD_OPERAND",t "is an array; one element is" t"(1)"
  return d2c(8192*z+o~number,2)more
::method wanted private
  use arg kind
  if kind=="x" then return "Here belongs a character string or *."
  if kind=="Y" | kind=="y" then return "Here belongs a system pointer: DCL SYSPTR NAME INIT(""PROGRAM"", TYPE(PGM));"
  if kind=="m" then return "Here belongs an exception monitor: DCL EXCM NAME ..."
  if kind=="s" then return "Here belongs a number of bits: a number, BIN(2) UNSGND or CHAR(2)."
  k=wordpos(kind,"n c k 7 o N C p P i b l a A e r z")
  return "Here belongs" word("a_number a_string_or_a_number one_byte seven_bytes an_object a_numeric_variable a_variable a_space_pointer a_pointer an_instruction_pointer a_label nothing a_character_string a_character_variable an_internal_entry_point:_ENTRY_NAME_INT; a_binary_number_or_* a_pointer_or_*",max(1,k))~translate(" ","_")"."
::method suits private
  use arg o,kind,m
  number=(o~kind=1 | o~kind=3) & o~type\=4
  select case kind
    when "n","r" then ok=number
    when "a","x" then ok=((o~kind=1 | o~kind=3) & o~type=4)
    when "s" then ok=(o~kind=1 | o~kind=3)
    when "A" then ok=(o~kind=1 & o~type=4)
    when "e" then ok=(o~kind=5 & o~type=0)
    when "z" then ok=(o~kind=2 | o~kind=1)
    when "m" then ok=(o~kind=7)
    when "y" then ok=(o~kind=2 & wordpos(o~type,"0 1 4")>0)
    when "Y" then ok=(o~kind=2 & wordpos(o~type,"0 4")>0)
    when "l" then ok=(o~kind=6)
    when "N" then ok=(number & o~kind=1)
    when "c","k","7" then ok=(o~kind=1 | o~kind=3)
    when "C" then ok=(o~kind=1)
    when "p" then ok=(o~kind=2 & o~type=1)
    when "i" then ok=(o~kind=2 & o~type=2)
    when "P" then ok=(o~kind=2 | o~kind=1)
    when "o" then ok=(o~kind<4)
    when "b" then ok=(o~kind=4 | o~kind=2 & o~type=2)
    otherwise ok=.false
  end
  if \ok then call fault "BAD_OPERAND",m "cannot take" o~name "here, which is" o~what,self~wanted(kind)

::class MiDeclared private
::constant module_version "0.1-dev14"
::constant module_lastChanged "2026-12-24"
::attribute number
::attribute kind
::attribute type
::attribute length
::attribute digits
::attribute fraction
::attribute based
::attribute base
::attribute place
::attribute elements
::attribute each
::attribute first
::attribute name
::attribute line
::attribute late                           /* the name of its pointer, which may be declared later */
::attribute waits                          /* PARM, and not yet in a list */
::attribute cv                             /* the compare value of a monitor */
::attribute start                          /* what the INIT of an automatic pointer names */
::method init
  expose number kind type length digits fraction based base place elements each first name line late waits cv start
  start=0; cv=""; number=0; kind=0; type=0; length=0; digits=0; fraction=0; based=0; base=0; place=0; elements=1; each=0; first=1; name=""; line=0; late=.nil; waits=.false
::method coded
  expose number kind type length digits fraction based base place elements each first name cv start
  tail=name~left(48); if kind=7 then tail=name~left(15)||d2c(cv~length)||cv~left(32,"00"x)
  return (d2c(kind)d2c(type)d2c(length,2)d2c(digits)d2c(fraction)d2c(based)"00"x||d2c(base,2)"0000"x||d2c(place,4)d2c(elements,4)d2c(each,4)d2c(first,4)d2c(start,4)||tail)
::method what
  expose kind type length digits fraction
  if kind=4 then return "a label"
  if kind=5 then return "an entry point"
  if kind=6 then return "an operand list"
  if kind=7 then return "an exception monitor"
  return .MiObject~new(0,self~coded)~typeText
