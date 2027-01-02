/* IbmMi.cls - IBM's Machine Interface (System/38, AS/400, IBM i) as a CPU module: a published instruction set with no registers.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6); dev10 to dev13, after IBM's manual and listings: Claude (Fable 5.2); dev14 to dev18: Claude (Opus 5.6);
 * dev19 and dev20, the data management (MIFILEIO), pages and the job date: Claude (Fable 5.2).
 * The instruction stream has IBM's 16-bit words, as the listing of the Machine Interface compiler shows them.  What an operand is stands in the object
 * definition table (ODT).  IBM's own layout of that table is not used here; this one is 80 bytes for each object:
 *   0 kind: 1 scalar 2 pointer 3 constant 4 branch point 5 entry point 6 operand list 7 exception monitor      1 type: 0 signed binary 2 zoned 3 packed 4 characters
 *   10 unsigned binary; of a pointer 0 any 1 space 2 instruction     2 length(2)    4 digits  5 of them behind the point
 *   6 1: based on the pointer 8(2)   2: on whatever pointer stands before it   10 length, the byte before those at 2   12 address, or offset from the base (4)   16 elements (4)
 *   20 bytes from one element to the next (4)   24 number of the first element (4)   32 name (48)
 * A pointer is 16 bytes, on a multiple of 16, with a tag in a memory of its own (TAG, one byte for each 16).  Whoever writes over any of
 * them by other means takes the tag away, and then it is no pointer any more.
 * Characters are EBCDIC (code page 37).  Refusals name the message that the real machine sends (MCH). */
::requires "AsmPlain.cls"
::requires "IbmRpgRun.cls"
::options digits 70

::class MiCpu public subclass AsmPlainCpu
::constant module_version "0.1-dev109"
::constant module_lastChanged "2027-01-02"
::constant stream 65536                    /* 10000: the instruction stream of a program, up to its object table */
::constant table 1048576                   /* 100000: the object table, 1 MB: 13,105 objects */
::constant record 80
::constant stride 16777216                 /* 1000000: from one program to the next; each has its stream, table, constants and storage.  127 programs */
::constant image 8388608                   /* 800000: the first values of the automatic storage of a program, 2 MB */
::constant imageRoom 2097152
::constant area 4294967296                 /* 1 0000 0000: the spaces of system objects, each at a multiple of slot */
::constant slot 16777216                   /* 100 0000: a space has at most 16 MB */
::constant pco 2147483648                   /* 8000 0000: the process communication object; its first pointer leads to the table of entry points */
::constant sept 2147549184                  /* 8001 0000: that table, 6440 system pointers */
::constant system 2399141888                /* 8F00 0000: programs of the operating system that are modelled, one every 256 bytes; there is no code there */
::constant automatic 10485760              /* A00000: automatic storage, one frame for each invocation, 6 MB */
::method init
  expose byCode cache version now overrides shortWay shortTaken
  use arg set
  shortWay=.true; shortTaken=0
  set~chip="ibm-mi"
  self~init:super("IBM Machine Interface",set,32)
  byCode=.directory~new; cache=.directory~new; overrides=.directory~new; version=-1; now=0
  do p over set~instructions; do f over p~forms; byCode[x2d(f~encoding)]=f; end; end
::attribute shortTaken get                 /* how many instructions went the short way */
::attribute shortWay                       /* .true: arithmetic on plain numbers goes the short way (dev52).  .false: every instruction goes the general way; the state is the same */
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
  self~set("PGM",0); self~set("AUTO",self~automatic); self~set("CALLS",""); self~set("HOW","C"); self~set("EXCSRC","0 1"); self~set("GIVEN",0); self~set("SAVED",""); self~set("MORE",0)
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
::method option                            /* a creation option of QPRCRTPG: 1 IGNDEC 2 IGNBIN 3 NOSUBSCR 4 UNCON 5 NOSUBSTR 6 CLRPSSA; 8, 9 only by OVRPGATR */
  expose now
  use arg k
  if self~head(self~at("PGM"),16,1)=1 then do     /* the program has OVRPGATR: what stands before this instruction decides */
    n=0; which=word("4 3 1 1 2 0 0 5 6",k); do x over self~overridden(self~at("PGM")); if x[1]>now then leave; if x[2]=which then n=x[3]; end
    if n>0 then select case which
      when 1 then if n<4 then return (k=3 & n=2 | k=4 & n=3)
      when 5,6 then return n=2
      when 2 then if n<3 then return n=2
      otherwise if n<3 then return n=1
    end
  end
  if k>7 then return .false
  return c2d(self~memory~peek(self~at("PGM")+self~table+1,1)~left(1))%(2**(k-1))//2=1
::method overridden private                /* the OVRPGATR of a program in their order: address, attribute, modifier */
  expose overrides
  use arg base
  if overrides["V"base]\==self~memory~codeVersion then do
    a=.array~new; at=base+self~stream+4
    do while self~memory~regionAt(at)\==.nil
      i=self~decode(at); if i~mnemonic=="OVRPGATR" then a~append(.array~of(at,i~operands[1][2],i~operands[2][2])); at=at+i~length
      if i~mnemonic=="END" then leave
    end
    overrides["V"base]=self~memory~codeVersion; overrides[base]=a
  end
  return overrides[base]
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
  if space=="" & address>=self~area then do; t=self~objectText(address); if t~word(1)=="the" then do; n=(address-self~area)//self~slot; if n>0 then t=t"+"n; return t~subword(2); end; return ""; end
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
  raw=self~seen(a,o~length)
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
  if k~left(2)="DB" then do
    if k~pos(".")=0 | k="DBS" then return ""
    parse var k 3 id "." r; n=""; do w over self~at("FILES")~makearray(" "); parse var w . "/" x ":" . ":" y ":"; if y==id & n=="" then n=x; end
    if new~left(1)=="-" then return "record" r "of" n "is deleted"; if old==.nil then return "record" r "of" n "is written"; return "record" r "of" n "is changed"
  end
  if k="EXCAT" | k="LOG" | k="FILES" | k="OBJS" | k="MORE" | k~left(1)="X" & k~pos(".")>0 | wordpos(k~left(3),"LEN")>0 then return ""
  if k~left(3)="OBJ" & k~length>3 then do
    if new==.nil then return ""
    if new~left(1)=="-" then return "the" self~objectName(old) "is destroyed"
    if old==.nil then return "the" self~objectName(new) "is created"
    if new~word(5)\=old~word(5) then return "the" self~objectName(new) "has" new~word(5) "bytes"
    return ""
  end
  if k~left(3)="ORD" then do; if new==.nil then return ""; o=self~at("OBJ"k~substr(4)); if o==.nil then return ""; if o~left(1)=="-" then return ""; return "the" self~objectName(o) "has" new~length%6 word("entries entry",1+(new~length=6)); end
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
  if p>=self~area then do; t=self~at("OBJ"||(p-self~area)%self~slot); if t==.nil then t="-"; if t~left(1)="-" then return "(the space is destroyed)"; if (p-self~area)//self~slot+o~length>t~word(5) then return "(beyond the end of the space)"; end
  raw=self~seen(p,o~length); d=raw~left(o~length)
  if o~kind=2 then do
    t=self~tagAt(p); if t=0 then return "(not set)"
    if t=3 then do; if self~depth=1 then return "invocation pointer: this program"; return "invocation pointer: number" c2d(d~right(8)); end
    if t=4 then if self~systemProgramName(c2d(d~right(8)))\=="" then return "system pointer to" self~systemProgramName(c2d(d~right(8)))", a program of the system"
    if t=4 then if c2d(d~right(8))>=self~area then return "system pointer to" self~objectText(c2d(d~right(8)))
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
  if a>=self~area then self~within(a,d~length,k)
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
      if i<1 | n<1 | i+n-1>o~length then if self~option(5) then call fault "UNDEFINED_RESULT","takes" n "byte(s) from place" i "of" o~name", which has" o~length,"Strings are not constrained here (*NOSUBSTR or OVRPGATR 2, 2), and IBM calls the result undefined."
      if i<1 | n<1 | i+n-1>o~length then call fault "OUTSIDE_STRING","takes" n "byte(s) from place" i "of" o~name", which has" o~length,"The machine sends MCH0603."
      a=a+i-1
    end
    else do
      if i<o~first | i>=o~first+o~elements then if self~option(3) then if b=0 | o~based=3 then call fault "UNDEFINED_RESULT","takes element" i "of" o~name", which has" o~first "to" o~first+o~elements-1,"Subscripts are not constrained here (*NOSUBSCR or OVRPGATR 1, 2), and IBM calls the result undefined. Behind a pointer the element is taken."
      if \self~option(4), \self~option(3) then if i<o~first | i>=o~first+o~elements then call fault "OUTSIDE_ARRAY","takes element" i "of" o~name", which has" o~first "to" o~first+o~elements-1,"The machine sends MCH0603."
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
  p=self~place(x); d=self~fetched(p[1],p[2])
  return .array~of(d,self~given)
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
  expose now shortWay shortTaken
  use arg i
  signal on syntax name monitored
  now=i~address
  self~set("PC",i~address+i~length)
  p=i~rep[4]; if p==.nil then p=self~planned(i)
  if p\==0 then if shortWay then if self~quick(p) then do; shortTaken=shortTaken+1; return; end
  .message~new(self,i~op,"A",.array~of(i~operands,i))~send
  return
monitored:                                 /* an exception: the first monitor that names it, in the order of declaration */
  f=faultFrom(condition("O")); id=self~exceptionOf(f~code)
  if id\==.nil then do; before=self~jobLog; self~logged("MCH"mch(id),f~message,i~address); if self~deliver(id,"00000000"x,"",i~address,f)\=="" then return; f~hint=(f~hint before)~strip; end
  raise syntax 93.900 array(f)
/* ---- the short way for arithmetic on plain numbers (dev52) ----
 * The instructions that a compiled program spends its time in are CPYNV, CMPNV, ADDN, SUBN, MULT, REM and their like on numbers that lie
 * in the storage of the program.  For them the operands are looked at once, when the instruction is first met; after that an instruction
 * reads its numbers, computes and writes, without the general way through place, bytes, number and result.
 * The short way does only the case where nothing is wrong.  Whatever else it meets - a byte without a value, a digit that is none, a number
 * that does not fit, an element outside its array, a pointer under the receiver, storage that is not plain - it gives up before anything is
 * changed, and the general way does the instruction and says what is wrong in its own words.  So both ways give the same state. */
::method planned private                 /* -> what the short way needs for this instruction, or 0 when it has none.  k, round, branches or indicators, are they indicators, operands */
  expose fast plainPages
  use arg i
  if \var("fast") then do; fast=(self~memory~class==.PagedMemory | self~memory~class==.SparseMemory); plainPages=.directory~new; end
  r=i~rep; plan=0
  if fast then do
    k=wordpos(i~mnemonic,"CPYNV ADDN SUBN MULT CMPNV NEG EXTRMAG REM DIV CMPBLA"); a=i~operands
    if k>0 then do
      plan=.array~of(k,r[3],.nil,r[1]=2); ok=.true
      do x over a; d=self~described1(x,k=10); if d==.nil then ok=.false; plan~append(d); end
      if k\=5 & k\=10 then if ok then do; if a[1][1]\=="O" then ok=.false; else if a[1][2]~kind\=1 then ok=.false; end
      go=.array~new
      if ok then do t over r[2]
        if t[2]==.nil then do; ok=.false; leave; end
        o=t[2][2]; n=t[1]; not=(n>8); if not then n=word("1 2 4 7",wordpos(n,"9 10 12 15"))
        if t[2][1]\=="O" then ok=.false
        else if r[1]=2 then do; d=self~described1(t[2],.true); if d==.nil then ok=.false; else if o~kind\=1 then ok=.false; else go~append(.array~of(n,not,d)); end
        else if o~kind\=4 & o~kind\=5 then ok=.false
        else go~append(.array~of(n,not,o~place))
      end
      if go~items>0 then plan[3]=go
      if \ok then plan=0
    end
  end
  r[4]=plan
  return plan
::method described1 private                /* one operand for the short way: I value | O object, where (0 static, 3 automatic), place, length, type, index, ones; .nil: not for the short way */
  use arg x,chars=.false
  if x==.nil then return .nil
  if x[1]=="I" then return x
  o=x[2]; if o~kind\=1 & o~kind\=3 then return .nil
  if \chars then if wordpos(o~type,"0 10 2 3")=0 then return .nil
  if x[3]\=0 | x[5]\==.nil then return .nil
  if o~based\=0 & o~based\=3 then return .nil
  index=.nil; n=o~length
  if x[4]\==.nil then do
    index=self~described1(x[4]); if index==.nil then return .nil
    if index[1]=="O" then if index[7]\==.nil | index[6]=2 | index[6]=3 then return .nil
  end
  d=.array~of("O",o,o~based,o~place,n,o~type,index,copies("1",n),.nil,10**o~fraction)
  if o~based=0 & index==.nil then if self~plainAt(o~place,n,.false) then do; d[9]="r"; if self~plainAt(o~place,n,.true) then d[9]="w"; end       /* 9: it never moves, and its storage is plain: checked once */
  return d
::method plainAt private                 /* may the short way read (w: write) these bytes?  Plain storage of one region, no device, no code */
  expose plainPages
  use arg a,n,w
  if \var("plainPages") then plainPages=.directory~new
  if a+n>self~area then return .false
  q=a%4096; h=plainPages[q]
  if h\==.nil then if (a+n-1)%4096=q then return \w | h=="w"
  r=self~memory~regionAt(a); if r==.nil then return .false
  if a+n>r~top | r~device\==.nil then return .false
  p=r~perm; if p~pos("x")>0 | p~pos("r")=0 then return .false
  h="r"; if p~pos("w")>0 then h="w"
  if r~base<=4096*q then if r~top>=4096*q+4096 then plainPages[q]=h          /* the whole page is of this kind: remembered */
  return \w | h=="w"
::method whereQuick private                 /* the address of an operand of the short way, or .nil */
  use arg d
  a=d[4]; if d[3]=3 then a=a+self~at("AUTO")+64
  if d[7]\==.nil then do
    k=self~quickNumber(d[7]); if k==.nil then return .nil
    o=d[2]; if k<o~first then return .nil; if k>=o~first+o~elements then return .nil
    a=a+(k-o~first)*o~each
  end
  return a
::method quickNumber private                 /* the number in an operand, or .nil when the general way must look at it */
  expose plainPages
  use arg d
  if d[1]=="I" then return d[2]
  n=d[5]
  if d[9]==.nil then do
    if d[7]==.nil then do; a=d[4]; if d[3]=3 then a=a+self~at("AUTO")+64; end
    else do; a=self~whereQuick(d); if a==.nil then return .nil; end
    q=a%4096; if plainPages[q]==.nil | (a+n-1)%4096\=q then if \self~plainAt(a,n,.false) then return .nil
    raw=self~memory~loadRaw(a,n)
  end
  else raw=self~memory~loadRaw(d[4],n)
  if raw~pos("0",n+1)>0 then return .nil
  t=d[6]; if t=0 then return c2d(raw~left(n),n); if t=10 then return c2d(raw~left(n))
  if t=3 then do                             /* packed: as MiObject~decoded reads it */
    h=c2x(raw~left(n)); s=h~right(1); h=h~left(2*n-1)
    if h~verify("0123456789")>0 then return .nil; if s~datatype("W") then return .nil
    if d[2]~digits//2=0 then if h~left(1)\=="0" then return .nil
    if s=="D" | s=="B" then return -(h/d[10]); return h/d[10]
  end
  v=d[2]~decoded(raw~left(n)); if v=="" then return .nil
  return v
::method fitsAligned private                 /* the limit of 31 digits of a decimal sum or comparison; what has more goes the general way */
  use arg x,y,v,w
  q=-1; if x[1]=="O" then if x[2]~digits>31 then return .false; if y[1]=="O" then if y[2]~digits>31 then return .false
  if x[1]=="O" then if x[6]=2 | x[6]=3 then q=x[2]~fraction
  if y[1]=="O" then if y[6]=2 | y[6]=3 then q=max(q,y[2]~fraction)
  if q<0 then return .true
  whole=abs(v)%1; if whole>0 then if whole~length+q>31 then return .false
  whole=abs(w)%1; if whole>0 then if whole~length+q>31 then return .false
  return .true
::method quickBytes private                 /* the bytes of an operand, or .nil */
  use arg d
  if d[1]=="I" then return d2c((d[2]+8192)//256)
  a=self~whereQuick(d); if a==.nil then return .nil
  n=d[5]; if \self~plainAt(a,n,.false) then return .nil
  raw=self~memory~loadRaw(a,n); if raw~pos("0",n+1)>0 then return .nil
  return raw~left(n)
::method quickPlace private                 /* where the short way may write an operand, or .nil: plain storage, and no pointer lies there */
  expose tags plainPages
  use arg d
  n=d[5]
  if d[9]=="w" then a=d[4]
  else do
    if d[7]==.nil then do; a=d[4]; if d[3]=3 then a=a+self~at("AUTO")+64; end
    else do; a=self~whereQuick(d); if a==.nil then return .nil; end
    k=a%4096; if plainPages[k]\=="w" | (a+n-1)%4096\=k then if \self~plainAt(a,n,.true) then return .nil
  end
  q=a%16; m=(a+n-1)%16-q+1; t=tags~loadRaw(q,m)
  if t~left(m)\==copies("00"x,m) then do j=1 to m; if t~subchar(m+j)=="1" then if t~subchar(j)\=="00"x then return .nil; end
  return a
::method quick private                 /* -> .true: the instruction is done.  .false: nothing was changed */
  use arg p
  k=p[1]; a=.nil
  select case k
    when 1,6,7 then do; v=self~quickNumber(p[6]); if v==.nil then return .false; if k=6 then v=-v; else if k=7 then v=abs(v); end
    when 5 then do
      v=self~quickNumber(p[5]); if v==.nil then return .false; w=self~quickNumber(p[6]); if w==.nil then return .false
      if \self~fitsAligned(p[5],p[6],v,w) then return .false
      g=1*(v>w)+2*(v<w)+4*(v=w)
    end
    when 10 then do
      x=self~quickBytes(p[5]); if x==.nil then return .false; y=self~quickBytes(p[6]); if y==.nil then return .false
      n=min(x~length,y~length); x=x~left(n); y=y~left(n); g=1*(x>>y)+2*(x<<y)+4*(x==y)
    end
    otherwise
      v=self~quickNumber(p[6]); if v==.nil then return .false; w=self~quickNumber(p[7]); if w==.nil then return .false
      select case k
        when 2 then do; if \self~fitsAligned(p[6],p[7],v,w) then return .false; v=v+w; end
        when 3 then do; if \self~fitsAligned(p[6],p[7],v,w) then return .false; v=v-w; end
        when 4 then do; if p[6][1]=="O" then if p[6][2]~digits>31 then return .false; if p[7][1]=="O" then if p[7][2]~digits>31 then return .false; v=v*w; end
        when 8 then do; if w=0 then return .false; v=v//w; end
        otherwise if w=0 then return .false; v=v/w
      end
  end
  if k\=5 & k\=10 then do                    /* a number for the receiver */
    d=p[5]; o=d[2]
    if d[6]=3 then do                        /* packed: what holds and coded of MiObject do, in one go */
      u=abs(v)*d[10]; if p[2] then u=u+.5; u=u%1; if u~length>o~digits then return .false
      if v<0 & u\=0 then b=x2c((u~right(o~digits,"0")"D")~right(2*d[5],"0")); else b=x2c((u~right(o~digits,"0")"F")~right(2*d[5],"0"))
    end
    else do; if \o~holds(v,p[2]) then return .false; b=o~coded(v,p[2],.true); end
    a=self~quickPlace(d); if a==.nil then return .false
    if p[3]\==.nil then do; w=o~decoded(b); g=1*(w>0)+2*(w<0)+4*(w=0); end
  end
  go=p[3]
  if go==.nil then do; if a\==.nil then self~memory~change(a,b||d[8]); return .true; end
  if \p[4] then do                           /* branches: the first that holds */
    if a\==.nil then self~memory~change(a,b||d[8])
    do t over go; if (t[1]=g)\=t[2] then do; self~set("PC",t[3]); leave; end; end
    return .true
  end
  todo=.array~new                            /* indicators: every one gets its answer; all places are looked at before the first is written */
  do t over go
    yes=((t[1]=g)\=t[2]); e=t[3]; at=self~quickPlace(e); if at==.nil then return .false
    if e[6]=4 then c=copies(word("F0 F1",yes+1)~x2c,e[5])
    else do; if \e[2]~holds(yes,0) then return .false; c=e[2]~coded(yes,0); end
    todo~append(at); todo~append(c||e[8])
  end
  if a\==.nil then self~memory~change(a,b||d[8])
  do n=1 to todo~items by 2; self~memory~change(todo[n],todo[n+1]); end
  return .true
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
  return .array~of("PGM","AUTO","HOW","EXCKIND","EXCID","EXCAT","EXCDATA","EXCSRC","HSTACK","GIVEN","SAVED","MORE")
::method push private
  use arg at,back
  t=at","back; do x over self~kept; t=t","self~at(x)~translate("/"," "); end
  self~set("CALLS",(self~at("CALLS") t)~strip)
::method pop private                       /* the running invocation ends -> where the one before it goes on */
  self~parametersBack
  c=self~at("CALLS"); x=c~word(c~words)~makearray(","); self~set("CALLS",c~subword(1,c~words-1)); n=2; self~forget(c~words)
  do k over self~kept; n=n+1; v=x[n]; if v==.nil then v=""; v=v~translate(" ","/"); if self~at(k)\==v then self~set(k,v); end
  return x[2]
::method parameters private                /* the pointers behind the external parameters of a program */
  use arg base
  if self~head(base,12,2)=0 then return .array~new
  return self~members(self~object(self~head(base,2,2),base))
::method systemPrograms class              /* name and place in the table of entry points; 0: the place is not known here, and a pointer to it is found by name */
  return .array~of("QMHSNDM 4268","QMHSNDPM 0","QCMDEXC 0","MIFILEIO 0","GDDM 0","MICMDVAL 0","MIRPGRT 0","QSNDDTAQ 0","QRCVDTAQ 0","QCLRDTAQ 0","QUSCRTUS 0","QUSPTRUS 0","QUSRTVUS 0","QUSCHGUS 0","QUSDLTUS 0","QMHRMVPM 0","QMHRCVPM 0")
::method systemNumber class
  use arg name
  do k=1 to self~systemPrograms~items; if self~systemPrograms[k]~word(1)==name then return k; end
  return 0
::method systemProgramName private         /* the address of a system pointer -> QMHSNDM, or "" */
  use arg v
  if v<self~system | v>=self~area then return ""
  k=1+(v-self~system)%256; if k>.MiCpu~systemPrograms~items then do; h=self~hostNames~word(k-.MiCpu~systemPrograms~items); if h=="" then return ""; return "HOST:"h; end      /* a program of the host */
  return .MiCpu~systemPrograms[k]~word(1)
::method program private                   /* the base address of the program that a system pointer points to */
  use arg v,name
  if v>=self~area then call fault "OBJECT_TYPE","uses" name", and it points to" self~objectText(v)", which is no program","The machine sends MCH3603."
  if self~systemProgramName(v)~left(5)=="HOST:" then call fault "OBJECT_NOT_FOUND","uses" name", and the program" self~systemProgramName(v)~substr(6) "that it names is not here","The machine sends MCH3401. A program of the host can be called with CALLX."
  if self~systemProgramName(v)\=="" then call fault "NOT_MODELLED","uses" name", and it points to" self~systemProgramName(v)", a program of the system","The programs of the system can be called with CALLX."
  if v=0 then call fault "OBJECT_NOT_FOUND","uses" name", and it points to no program","The machine sends MCH3401."
  return v-self~stream
::method programAt private                 /* the same from an operand of CALLX: a system pointer, or a space pointer to a template */
  use arg x
  p=self~place(x)[1]; if self~tagAt(p)=1 then p=self~pointer(p,1,x[2]~name)+16
  return self~program(self~pointer(p,4,x[2]~name),x[2]~name)
::method passed private                    /* arguments: address, tag, bytes, known, name */
  use arg x
  g=.array~new; if x==.nil then return g
  m=self~members(x[2]); v=self~at(self~own("LEN",x[2]~number)); if v\==.nil then m=m~section(1,v)      /* SETALLEN */
  do n over m
    o=self~object(n); a=self~place(.array~of("O",o,0,.nil,.nil),"something with storage")[1]; t=-1; d=""; k=""
    if o~kind=2 then do; t=self~tagAt(a); d=self~memory~peek(a,16); k=d~substr(17); d=d~left(16); end
    g~append(.array~of(a,t,d,k,o~name,o))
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
  auto=self~at("AUTO"); if how\=="X" then auto=auto+self~frameSize(self~at("PGM"))+self~at("MORE")
  if self~depth>=4096 then call fault "AUTOMATIC_STORAGE","is invocation" self~depth+1", one in another; 4096 are the most here","The machine goes on until its automatic storage is full, and sends MCH4429 then. Does a program call itself without an end?"
  if auto+self~frameSize(base)>self~stride then call fault "AUTOMATIC_STORAGE","needs more automatic storage than the" self~stride-self~automatic "bytes there are; there are" self~depth "invocations","The machine sends MCH4429. Does a program call itself without an end?"
  self~set("PGM",base); self~set("AUTO",auto); self~set("HOW",how); self~set("SAVED",t); self~set("GIVEN",g~items)
  self~set("EXCKIND",0); self~set("EXCID",0); self~set("EXCDATA",""); self~set("HSTACK",""); if self~at("MORE")\=0 then self~set("MORE",0)
  do k over self~stateKeys; if k~left(3)="LEN" then if self~depth=1 & k~pos(".")=0 | k~pos("LEN"self~depth".")=1 then self~set(k,.nil); end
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
    if o~type=4 then do; v=o~start-2147483648; if v>4095 then v=self~system+256*(v-4096); else if v>0 then v=(v-1)*self~stride+self~stream; self~putPointer(at+o~place,4,v); iterate; end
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
  p=self~place(a[1])[1]
  if p>=self~sept & p<self~sept+103040 then if self~tagAt(p)=0 then call fault "NOT_MODELLED","calls entry" 1+(p-self~sept)%16 "of the system entry point table","Entries that are modelled:" self~entriesKnown
  if self~tagAt(p)=4 then do; n=self~systemProgramName(self~pointer(p,4,a[1][2]~name)); if n\=="" then do; g=self~passed(a[2]); if n~left(5)=="HOST:" then self~hostProgram(n~substr(6),g,i); else if n=="QMHSNDM" then self~sendMessage(g,i); else if n=="QCMDEXC" then self~runCommand(g,i); else if n=="MIFILEIO" then self~fileIo(g,i); else if n=="MIRPGRT" then self~runRpgHelp(g); else if n~right(4)=="DTAQ" then self~dataQueue(n,g,i); else if n~left(3)=="QUS" then self~userSpace(n,g,i); else if n=="QMHRMVPM" then self~removeMessages(g,i); else if n=="QMHRCVPM" then self~receiveMessage(g,i); else if n=="GDDM" then self~graphicsCall(g,i); else if n=="MICMDVAL" then self~commandValue(g); else self~sendProgramMessage(g,i); return; end; end
  b=self~programAt(a[1]); g=self~passed(a[2]); self~fits(b,g); self~push(i~address,i~address+i~length); self~invoke(b,g,"C")
/* ---- programs of the operating system, done by this emulator: their parameters are those of IBM's API manual ---- */
::method entriesKnown private
  t=""; do x over .MiCpu~systemPrograms; if x~word(2)>0 then t=t x~word(2) x~word(1); end; return t~strip
::method argument private                  /* the address that an argument gives */
  use arg g,k
  x=g[k]; if x[2]=-1 then return x[1]
  if x[2]\=1 then call fault "POINTER_NOT_SET","passes" x[5]", which points to no storage, as parameter" k,"The machine sends MCH3601."
  return c2d(x[3]~right(8))
::method textArgument private
  use arg g,k,n
  if n=0 then return ""
  return fromEbcdic(self~raw(self~argument(g,k),n,"parameter" k", passed with" g[k][5]))
::method numberArgument private
  use arg g,k
  return c2d(self~raw(self~argument(g,k),4,"parameter" k", passed with" g[k][5]),4)
::method noError private                   /* the error code structure: if it has room, it says that nothing went wrong */
  use arg g,k
  n=self~numberArgument(g,k); if n<0 | n>0 & n<8 then call fault "NOT_MODELLED","gives an error code structure of" n "bytes","0, or 8 and more. On the machine CPF3CF1 comes."
  if n>0 then self~put_(self~argument(g,k)+4,d2c(0,4))
::method messageText private               /* identifier, file, data -> what is shown */
  use arg id,data
  if id="" | id="CPF9897" then return data~strip("T")
  if id="CPF9898" then return data~strip("T")"."
  return id data~strip("T")
::method sendMessage private               /* QMHSNDM: to a message queue */
  use arg g,i
  if g~items\=10 then call fault "ARGUMENT_LIST","passes" g~items "argument(s) to QMHSNDM, which takes 10","The machine sends MCH0802."
  type=self~textArgument(g,5,10)~strip; if wordpos(type,"*INFO *COMP *DIAG")=0 then call fault "NOT_MODELLED","sends a message of the type" type "with QMHSNDM","Modelled: *INFO *COMP *DIAG; nobody is here who could reply."
  n=self~numberArgument(g,4); if n<0 | n>32767 then call fault "NOT_MODELLED","sends a message of" n "bytes"
  t=self~messageText(self~textArgument(g,1,7)~strip,self~textArgument(g,3,n)); self~noError(g,10)
  self~environment~print(t||"0A"x); self~put_(self~argument(g,9),"00000001"x)
/* The APIs of user spaces: an object of the type X'1934' like any space that CRTS makes, known by its name in QTEMP or QGPL: one name, one space.
 * An error goes to the error code structure when the program passes one that has room, and is an escape message otherwise. */
::method userSpace private
  use arg op,g,i
  at=wordpos(op,"QUSCRTUS QUSPTRUS QUSRTVUS QUSCHGUS QUSDLTUS"); least=word("6 2 4 5 2",at); most=word("11 3 5 6 2",at)
  if g~items<least | g~items>most then call fault "ARGUMENT_LIST","passes" g~items "argument(s) to" op", which takes" least "to" most,"On the machine CPF3C36 comes."
  w=self~environment~programs; known=.false; if w\==.nil then known=(w~knows(op)==1); if known then do; self~hostProgram(op,g,i); return; end
  n=self~textArgument(g,1,20); lib=n~substr(11,10)~strip; n=n~left(10)~strip; e=word("8 3 5 6 2",at); if g~items<e then e=0
  allowed="QTEMP QGPL *LIBL *CURLIB"; if op=="QUSCRTUS" then allowed="QTEMP QGPL *CURLIB"
  if wordpos(lib,allowed)=0 then call fault "NOT_MODELLED",op "with the library" lib,"The libraries here are QTEMP and QGPL."
  if n=="" | n~left(1)=="*" | n~pos("*")>0 then call fault "NOT_MODELLED",op "with the name" n
  k=self~at("US" n)
  if op=="QUSCRTUS" then do
    size=self~numberArgument(g,3); if size<1 | size>16776704 then call fault "NOT_MODELLED","creates a user space of" size "bytes","1 to 16,776,704. On the machine an error comes."
    again=.false; if g~items>6 then do; r=self~textArgument(g,7,10)~strip; if wordpos(r,"*YES *NO")=0 then call fault "NOT_MODELLED","QUSCRTUS with" r "as its parameter for replacing"; again=(r=="*YES"); end
    if k\==.nil & \again then do; self~apiError(g,e,"CPF9870","Object" n "type *USRSPC already exists in library" lib".",n~left(10)lib~left(10)"*USRSPC",i); return; end
    if k\==.nil then self~set("OBJ"k,"-"self~at("OBJ"k))
    k=self~at("OBJS"); if k==.nil then k=0; if k>65535 then call fault "NOT_MODELLED","creates more than 65536 objects"
    self~set("OBJS",k+1); self~set("OBJ"k,"1934" c2x(toEbcdic(n~left(30))) "40000000 00000000" size c2x(self~raw(self~argument(g,4),1,"parameter 4, the initial value")) "00000000"); self~set("US" n,k); self~apiFine(g,e); return
  end
  if k==.nil then do; self~apiError(g,e,"CPF9801","Object" n "in library" lib "not found.",n~left(10)lib~left(10),i); return; end
  base=self~area+k*self~slot; size=self~at("OBJ"k)~word(5)
  select case op
    when "QUSDLTUS" then do; self~set("OBJ"k,"-"self~at("OBJ"k)); self~set("US" n,.nil); end
    when "QUSPTRUS" then self~putPointer(g[2][1],1,base)      /* the pointer itself is the parameter */
    otherwise do
      from=self~numberArgument(g,2); many=self~numberArgument(g,3); if from<1 | many<1 | from+many-1>size then call fault "NOT_MODELLED",op "from" from "on for" many "bytes, and the space has" size,"On the machine an error comes."
      if op=="QUSRTVUS" then self~put_(self~argument(g,4),self~raw(base+from-1,many,"the user space" n))
      else do; x=self~textArgument(g,5,1); if wordpos(x,"0 1 2")=0 then call fault "NOT_MODELLED","QUSCHGUS with" x "as its fifth parameter"; self~put_(base+from-1,self~raw(self~argument(g,4),many,"parameter 4, the data")); end
    end
  end
  self~apiFine(g,e)
::method apiFine private
  use arg g,e
  if e>0 then self~noError(g,e)
::method apiError private                  /* bytes provided, bytes available, message, reserved, its data */
  use arg g,e,id,text,data,i
  n=0; if e>0 then n=self~numberArgument(g,e); if n<0 | n>0 & n<8 then call fault "NOT_MODELLED","gives an error code structure of" n "bytes","0, or 8 and more. On the machine CPF3CF1 comes."
  if n=0 then do; self~escape(id,text,data,self~depth,i); return; end
  x=d2c(16+data~length,4); if n>8 then x=x||(toEbcdic(id)"00"x||toEbcdic(data))~left(min(n-8,8+data~length)); self~put_(self~argument(g,e)+4,x)
/* QSNDDTAQ, QRCVDTAQ and QCLRDTAQ: data queues.  One job is here, so nobody puts an entry into an empty queue while a program waits:
 * with a time to wait the answer is at once what it would be after that time, and a wait without an end is refused. */
::method dataQueue private
  use arg op,g,i
  least=word("4 5 2",wordpos(op,"QSNDDTAQ QRCVDTAQ QCLRDTAQ")); if g~items<least then call fault "ARGUMENT_LIST","passes" g~items "argument(s) to" op", which takes" least "and more","The machine sends MCH0802."
  w=self~environment~programs; known=.false; if w\==.nil then known=(w~knows(op)==1); q=self~textArgument(g,1,10)~strip
  if known | self~environment~commander\==.nil & self~at("DQ" q)==.nil then do; self~hostProgram(op,g,i); return; end      /* the host has data queues of its own, or it runs the commands and made this one */
  lib=self~textArgument(g,2,10)~strip; if wordpos(lib,"QTEMP QGPL *LIBL *CURLIB")=0 then call fault "NOT_MODELLED",op "with the library" lib,"The libraries here are QTEMP and QGPL."
  d=self~at("DQ" q); if d==.nil then do; self~escape("CPF9801","Object" q "in library" lib "not found.",q~left(10)lib~left(10),self~depth,i); return; end
  parse var d sq max kl; list=self~at("QE" q); if list==.nil then list=""
  if op=="QCLRDTAQ" then do; if g~items>2 then call fault "NOT_MODELLED","QCLRDTAQ with a key"; self~set("QE" q,""); return; end
  if op=="QSNDDTAQ" then do
    if g~items\=4 & g~items\=6 then call fault "NOT_MODELLED","QSNDDTAQ with" g~items "parameters"; n=self~packedArgument(g,3,3); if n<0 | n>max then do; self~escape("CPF2498","Invalid length. MAXLEN for data queue" q "in" lib "is" max".",q~left(10)lib~left(10),self~depth,i); return; end
    given=0; if g~items=6 then given=self~packedArgument(g,5,2); if given\=kl then call fault "NOT_MODELLED","QSNDDTAQ with a key of" given "bytes for the queue" q", whose KEYLEN is" kl,"On the machine an error comes."
    key=""; if kl>0 then key=self~raw(self~argument(g,6),kl,"parameter 6, the key")~c2x; data=""; if n>0 then data=self~raw(self~argument(g,4),n,"parameter 4, the data")~c2x; self~set("QE" q,(list key"."data)~strip); return
  end
  if g~items\=5 & g~items\=10 then call fault "NOT_MODELLED","QRCVDTAQ with" g~items "parameters","Modelled: 5, and 10 with a key and without information on the sender."
  at=0; key=""; rel=""
  if g~items=10 then do; rel=self~textArgument(g,6,2)~strip; given=self~packedArgument(g,7,2); if self~packedArgument(g,9,2)\=0 then call fault "NOT_MODELLED","QRCVDTAQ with information on the sender"; if given\=kl then call fault "NOT_MODELLED","QRCVDTAQ with a key of" given "bytes for the queue" q", whose KEYLEN is" kl,"On the machine an error comes."; if kl>0 then key=self~raw(self~argument(g,8),kl,"parameter 8, the key")~c2x; end
  else if kl>0 then call fault "NOT_MODELLED","QRCVDTAQ without a key from the queue" q", which is *KEYED"
  select
    when list=="" then nop
    when kl>0 then do                            /* the queue is in the order of its keys, and equal keys in the order of arrival */
      if wordpos(rel,"EQ GE GT")=0 then call fault "NOT_MODELLED","QRCVDTAQ with the key order" rel,"Modelled: EQ, GE and GT."
      best=""; do j=1 to list~words; parse value list~word(j) with k "."; fits=(k==key); if rel=="GE" then fits=(k>>=key); if rel=="GT" then fits=(k>>key); if fits then if at=0 | k<<best then do; at=j; best=k; end; end
    end
    when sq=="*LIFO" then at=list~words
    otherwise at=1
  end
  if at=0 then do; wait=self~packedArgument(g,5,3); if wait<0 then call fault "NOT_MODELLED","waits without an end for an entry of the queue" q,"One job is here: nobody would put an entry into it."; self~put_(self~argument(g,3),"00000F"x); return; end
  parse value list~word(at) with k "." data; n=data~length%2; self~set("QE" q,list~delword(at,1)~strip~space); self~put_(self~argument(g,3),x2c(n~right(5,"0")"F")); if n>0 then self~put_(self~argument(g,4),x2c(data)); if kl>0 then self~put_(self~argument(g,8),x2c(k))
::method packedArgument private            /* a packed number of so many bytes, without decimal positions */
  use arg g,k,bytes
  n=.MiObject~plain(3,2*bytes-1)~decoded(self~raw(self~argument(g,k),bytes,"parameter" k", passed with" g[k][5])); if n=="" then call fault "DECIMAL_DATA","passes" g[k][5] "as parameter" k", which is no packed number","The machine sends MCH1202."; return n
::method runCommand private                /* QCMDEXC: a command as text, and its length as decimal 15 5 */
  use arg g,i
  if g~items\=2 then call fault "ARGUMENT_LIST","passes" g~items "argument(s) to QCMDEXC; 2 are modelled","The machine sends MCH0802."
  o=.MiObject~plain(3,5*256+15); n=o~decoded(self~raw(self~argument(g,2),8,"parameter 2, the length of the command")); if n=="" then call fault "DECIMAL_DATA","passes a length to QCMDEXC that is no decimal number of 15 5","The machine sends MCH1202."
  if n<1 | n>32702 | \n~datatype("W") then call fault "NOT_MODELLED","runs a command of" n "characters"
  t=self~textArgument(g,1,n)~strip; parse var t verb rest; verb=verb~upper; p=.directory~new; k=0; x=""; depth=0; quote=.false
  hosts=(wordpos(verb,"DLTF CHKOBJ CRTPF CHGJOB")=0); if verb=="CHGJOB" & t~upper~pos("DATE(")=0 then hosts=.true
  if verb=="CRTPF" then do; u=t~upper; k=u~pos("("); do while k>0; j=k-1; do while j>0 & u~substr(max(j,1),1)\==" "; j=j-1; end; if wordpos(u~substr(j+1,k-j-1),"FILE RCDLEN TEXT")=0 & u~left(k)~countStr("'")//2=0 & u~left(k-1)~countStr("(")=u~left(k-1)~countStr(")") then hosts=.true; k=u~pos("(",k+1); end; end      /* CRTPF with a parameter that is not modelled here, as SRCFILE: the host's */      /* CHGJOB with DATE is done here; with anything else it is the host's */
  if hosts then if self~environment~commander\==.nil then do; self~hostCommand(t,i,self~raw(self~argument(g,1),n,"parameter 1, the command")); return; end
  do c over (rest" ")~makearray("")            /* at blanks outside brackets and quotes */
    if c=="'" then quote=\quote; if \quote then do; if c=="(" then depth=depth+1; if c==")" then depth=depth-1; end
    if c==" " & depth=0 & \quote then do; if x=="" then iterate; parse var x w "("; if x~pos("(")>1 then p[w~upper]=x~substr(w~length+2,x~length-w~length-2)~strip; else do; k=k+1; p[k]=x; end; x=""; iterate; end
    x=x||c
  end
  if verb=="CRTDTAQ" | verb=="DLTDTAQ" then do         /* data queues, in QTEMP or QGPL: one name, one queue.  DQ name: sequence, MAXLEN, KEYLEN; QE name: the entries, key.data in hexadecimal */
    q=p["DTAQ"]; if q==.nil then q=p[1]; if q==.nil then call fault "NOT_MODELLED",verb "without DTAQ"; q=q~upper; if q~pos("/")>0 then parse var q . "/" q; old=self~at("DQ" q)
    if verb=="DLTDTAQ" then do; if old==.nil then self~escape("CPF2105","Object" q "in *LIBL type *DTAQ not found.",q,self~depth,i); else do; self~set("DQ" q,.nil); self~set("QE" q,.nil); end; return; end
    do w over p~allIndexes; if \w~datatype("W") then if wordpos(w,"DTAQ MAXLEN SEQ KEYLEN TEXT FORCE AUT SENDERID TYPE SIZE AUTORCL")=0 then call fault "NOT_MODELLED","CRTDTAQ with the parameter" w; end
    if old\==.nil then call fault "NOT_MODELLED","CRTDTAQ of" q", which is there"
    ty=p["TYPE"]; if ty==.nil then ty="*STD"; who=p["SENDERID"]; if who==.nil then who="*NO"; n=p["MAXLEN"]; sq=p["SEQ"]; if sq==.nil then sq="*FIFO"; sq=sq~upper; kl=p["KEYLEN"]; if kl==.nil then kl=0
    if ty~upper\=="*STD" | who~upper\=="*NO" | n==.nil then call fault "NOT_MODELLED","CRTDTAQ without MAXLEN, with SENDERID(*YES) or with another TYPE than *STD"; if \n~datatype("W") | n<1 | n>64512 then call fault "BAD_OPERAND","CRTDTAQ MAXLEN("n")","1 to 64512."
    if wordpos(sq,"*FIFO *LIFO *KEYED")=0 | \kl~datatype("W") | (sq=="*KEYED")\=(kl>0) | kl>256 then call fault "BAD_OPERAND","CRTDTAQ SEQ("sq") KEYLEN("kl")"
    self~set("DQ" q,sq n~trunc kl~trunc); self~set("QE" q,""); return
  end
  if verb=="CRTDTAARA" | verb=="DLTDTAARA" then do     /* data areas of characters, in QTEMP or QGPL: one name, one area */
    q=p["DTAARA"]; if q==.nil then q=p[1]; if q==.nil then call fault "NOT_MODELLED",verb "without DTAARA"; q=q~upper; if q~pos("/")>0 then parse var q . "/" q; old=self~at("DA" q)
    if verb=="DLTDTAARA" then do; if old==.nil then self~escape("CPF2105","Object" q "in *LIBL type *DTAARA not found.",q,self~depth,i); else do; self~set("DA" q,.nil); self~set("DT" q,.nil); end; return; end
    if old\==.nil then do; self~escape("CPF1023","Data area" q "exists.",q,self~depth,i); return; end
    t=p["TYPE"]; if t==.nil then t=""; n=p["LEN"]
    if t~upper=="*DEC" then do                   /* a number: packed, as the machine keeps it.  IBM: 15 digits and 5 decimal positions when LEN is not given */
      if n==.nil then n="15 5"; n=n~translate(" ","()")~space; parse var n d f x; if f=="" then f=0; if \d~datatype("W") | \f~datatype("W") | x\=="" then call fault "NOT_MODELLED","CRTDTAARA with LEN("n")"; if d<1 | d>24 | f<0 | f>9 | f>d then call fault "BAD_OPERAND","CRTDTAARA TYPE(*DEC) LEN("n")","1 to 24 digits, and 0 to 9 decimal positions."
      v=p["VALUE"]; if v==.nil then v=0; v=v~strip("B","'"); if \v~datatype("N") then call fault "BAD_OPERAND","CRTDTAARA TYPE(*DEC) VALUE("v")"; numeric digits 40; u=abs(v)*10**f; if \u~datatype("W") | u>=10**d then call fault "BAD_OPERAND","CRTDTAARA TYPE(*DEC) LEN("n") VALUE("v")"; u=u~trunc; w=d%2*2+1
      self~set("DA" q,u~right(w,"0")||word("F D",1+(v<0))); self~set("DT" q,d"."f); return
    end
    if t~upper\=="*CHAR" | n==.nil then call fault "NOT_MODELLED","CRTDTAARA without TYPE(*CHAR) and LEN"; if \n~datatype("W") | n<1 | n>2000 then call fault "NOT_MODELLED","CRTDTAARA with LEN("n")"; v=p["VALUE"]; if v==.nil then v=""; self~set("DA" q,toEbcdic(v~strip("B","'"))~left(n,"40"x)~c2x); return
  end
  names=""; if wordpos(verb,"DLTF CHKOBJ CRTPF CHGJOB")>0 then names=word("FILE OBJ_OBJTYPE FILE_RCDLEN_TEXT DATE",wordpos(verb,"DLTF CHKOBJ CRTPF CHGJOB"))~translate(" ","_"); if names=="" then call fault "NOT_MODELLED","runs the command" verb,"Modelled: CRTPF DLTF CHKOBJ, and CHGJOB with DATE. Other commands go to the commander of the host, when it gave one: machine~environment~commander."
  do j=1 to k; w=word("FILE_- OBJ_OBJTYPE FILE_- -",wordpos(verb,"DLTF CHKOBJ CRTPF CHGJOB"))~translate(" ","_")~word(j); if w=="" | w=="-" then call fault "NOT_MODELLED",verb "with" p[j] "in place" j; p[w]=p[j]; p~remove(j); end
  do w over p~allIndexes; if wordpos(w,names)=0 then call fault "NOT_MODELLED",verb "with the parameter" w,"Modelled:" names; end
  if verb=="CHGJOB" then do; d=p["DATE"]; if d==.nil then call fault "NOT_MODELLED","CHGJOB without DATE"; d=d~strip("B","'"); if d~length\=6 | d~verify("0123456789")>0 then call fault "NOT_MODELLED","CHGJOB with the date" d,"Six digits: month, day, year."; self~set("DATE",d~right(2)d~left(4)); return; end
  q=p[names~word(1)]; if q==.nil then call fault "NOT_MODELLED",verb "without" names~word(1),"On the machine CPF0001 comes, after a message that names the parameter."
  q=q~upper; lib="*LIBL"; if q~pos("/")>0 then parse var q lib "/" q; if lib=="*CURLIB" | lib=="*LIBL" & verb=="CRTPF" then lib="QGPL"
  if wordpos(lib,"QTEMP QGPL *LIBL")=0 then call fault "NOT_MODELLED","looks into the library" lib,"The libraries here are QTEMP and QGPL."
  files=self~at("FILES"); if files==.nil then files=""; at=0
  do j=1 to files~words; parse value files~word(j) with l "/" m ":"; if m==q & (l==lib | lib=="*LIBL") then do; at=j; leave; end; end
  data=q~left(10)lib~left(10)
  select case verb
    when "CHKOBJ" then do
      type=p["OBJTYPE"]; if type==.nil then type=""; type=type~upper; if wordpos(type,"*FILE *PGM")=0 then call fault "NOT_MODELLED","CHKOBJ for the type" type,"Modelled: *FILE and *PGM."
      found=(at>0); if type=="*PGM" then do; found=(.MiCpu~systemNumber(q)>0); b=0; do while \found; if self~programName(b)=="" then leave; found=(self~programName(b)==q); b=b+self~stride; end; end
      if \found then self~escape("CPF9801","Object" q "in library" lib "not found.",data,self~depth,i)
    end
    when "DLTF" then if at=0 then self~escape("CPF2105","Object" q "in" lib "type *FILE not found.",data,self~depth,i); else do; parse value files~word(at) with . ":" . ":" id2 ":"; rest=files~delword(at,1)~strip; parse value files~word(at) with . ":" . ":" . ":" . ":" . ":" s2; if s2=="" then do w2 over rest~makearray(" "); parse var w2 . ":" . ":" i2 ":"; if i2==id2 then call fault "NOT_MODELLED","deletes the file" q", and a logical file stands over it"; end; self~set("FILES",rest); end
    otherwise do
      n=p["RCDLEN"]; if n==.nil then call fault "NOT_MODELLED","CRTPF without RCDLEN","Files with their fields described in DDS are not modelled."; if \n~datatype("W") | n<1 | n>32766 then call fault "NOT_MODELLED","CRTPF with RCDLEN("n")"
      if at>0 then self~escape("CPF7302","File" q "not created in library" lib".",data,self~depth,i); else do; id=self~at("DBS"); if id==.nil then id=0; self~set("DBS",id+1); self~set("FILES",(files lib"/"q":"n~trunc":"id":-:N")~strip); end      /* on the machine the diagnostic CPF5813 comes before it */
    end
  end
/* ---- A command that this machine does not model goes to the host, as a screen goes to the workstation: machine~environment~commander, an object
 * with command(text) -> a directory, or .nil when all went well.  ID: empty, or the identifier of an escape message, which is sent to the program
 * that ran the command, so that MONMSG works; TEXT and DATA belong to it.  VALUES: a directory, parameter -> text, for commands that give
 * something back; the program fetches them with MICMDVAL.  What the host did is its own: a step back does not take it back. ---- */
::method hostCommand private
  use arg text,i,bytes
  /* a commander with COMMANDBYTES gets the command as it stands in storage, EBCDIC: a key or data in it can be any byte */
  if self~environment~commander~hasMethod("COMMANDBYTES") then a=self~environment~commander~commandBytes(bytes); else a=self~environment~commander~command(text)
  if a==.nil then a=.directory~new
  if \a~isA(.directory) then call fault "BAD_OPERAND","the commander of the host gives no directory for the command" text~word(1)
  v=a["VALUES"]; t=""
  if v\==.nil then do
    if \v~isA(.directory) then call fault "BAD_OPERAND","the commander of the host gives no directory of values for the command" text~word(1)
    do n over v~allIndexes~sort
      if n~words\=1 | n~length>10 then call fault "BAD_OPERAND","the commander of the host gives a value for '"n"', which is no name of a parameter"
      x=v[n]~string; if x~length>512 then call fault "NOT_MODELLED","a value of" x~length "characters from the commander of the host, for" n; t=t n~upper"="c2x(x)
    end
  end
  v=a["BYTES"]                               /* values that are bytes for the variable, not text: they are not translated */
  if v\==.nil then do
    if \v~isA(.directory) then call fault "BAD_OPERAND","the commander of the host gives no directory of bytes for the command" text~word(1)
    do n over v~allIndexes~sort
      if n~words\=1 | n~length>10 then call fault "BAD_OPERAND","the commander of the host gives bytes for '"n"', which is no name of a parameter"
      if a["VALUES"]\==.nil then if a["VALUES"]~hasIndex(n) then call fault "BAD_OPERAND","the commander of the host gives" n "as a value and as bytes"
      x=v[n]~string; if x~length>512 then call fault "NOT_MODELLED",x~length "bytes from the commander of the host, for" n; t=t n~upper":"c2x(x)
    end
  end
  if t\=="" | self~at("CMDVALUES")\==.nil then do; if t=="" then self~set("CMDVALUES",.nil); else self~set("CMDVALUES",t~strip); end
  id=a["ID"]; if id==.nil then return; id=id~strip~upper; if id=="" then return
  if id~length\=7 | \id~right(4)~datatype("X") | id~left(3)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")>0 then call fault "BAD_OPERAND","the commander of the host answers with '"id"', which is no message identifier","Three characters and four hexadecimal digits, such as CPF9801; or nothing when the command went well."
  m=a["TEXT"]; if m==.nil then m="The command" text~word(1) "failed."; d=a["DATA"]; if d==.nil then d=""
  self~escape(id,m,d,self~depth,i)
/* MICMDVAL: what the last command of the host gave back for a parameter.  Arguments: the name of the parameter in 10 characters, 512 characters for
 * the value, its length in 4 bytes binary, a result in 4 bytes binary: 0 there is a value, 1 there is none. */
::method commandValue private
  use arg g
  if g~items\=4 then call fault "ARGUMENT_LIST","passes" g~items "argument(s) to MICMDVAL, which takes 4"
  n=self~textArgument(g,1,10)~strip~upper; all=self~at("CMDVALUES"); if all==.nil then all=""
  do w over all~makearray(" ")
    p=w~verify("=:","M"); k=w~left(p-1); if k\==n then iterate
    x=x2c(w~substr(p+1)); if w~substr(p,1)==":" then x=x~left(512,"00"x); else x=toEbcdic(x~left(512)); self~put_(self~argument(g,2),x); x=x2c(w~substr(p+1)); self~put_(self~argument(g,3),d2c(x~length,4)); self~put_(self~argument(g,4),d2c(0,4)); return
  end
  self~put_(self~argument(g,4),d2c(1,4))
/* ---- GDDM: graphics.  The first parameter is the name of the routine in 8 characters, then the parameters of that routine, as IBM's GDDM
 * Reference for the AS/400 has them.  A program that is called gets addresses only, so the compiler adds one parameter at the end, 256 characters:
 * GDDM1 and a word for each parameter before it: C8 characters, B4 binary, P7.2 packed, Z5.0 zoned, and *10 behind it for an array of 10.
 * The pictures are not here: the host gives the job an object, machine~environment~graphics, with signature(name) and call(name, values). ---- */
/* ---- a program of the host: CALL of a program that is not in the source.  The host's object gets the name and, for each parameter, the bytes
 * of what the caller passes, as they stand in storage and in the length that the caller declared.  It answers .nil, or a directory:
 * PARAMETERS, an array in which an entry that is no .nil is the new bytes of that parameter; and ID, TEXT, DATA for an escape message,
 * which the caller gets as it gets one from any program.  What the host does is outside of the machine: a step back does not undo it. */
::method hostNames private                 /* the programs that are not in the source, in the order of their pointers: those that the source names, then those that were looked for */
  h=self~at("HOSTPGMS"); if h\==.nil then return h
  h=""; pg=self~machine~program; if pg\==.nil then h=pg~outside~toString("L"," ")
  return h
::method hostPointer private               /* the value of a system pointer to a program that is not in the source */
  use arg n
  h=self~hostNames; k=wordpos(n,h); if k=0 then do; h=(h n)~strip; k=h~words; end; self~set("HOSTPGMS",h)
  v=self~system+256*(.MiCpu~systemPrograms~items+k-1); if v>=self~area then call fault "NOT_MODELLED","uses the program" n", which is not in the source, and more such programs are in use than there is room for"
  return v
::method hostProgram private
  use arg name,g,i
  w=self~environment~programs; known=.false; proc=(name~left(5)=="PROC:")
  if proc then do                               /* a procedure of the host: a prototype with EXTPROC of something that is in no source */
    name=name~substr(6); if w\==.nil then if w~hasMethod("KNOWSPROCEDURE") then known=(w~knowsProcedure(name)==1)
    if \known then call fault "OBJECT_NOT_FOUND","calls the procedure" name", which is in no source here, and the host does not have it","On the machine the program would not be made: CRTPGM finds no such procedure. The host can have it: machine~environment~programs with knowsProcedure(name) and callProcedure(name, parameters)."
  end
  else if w\==.nil then known=(w~knows(name)==1)
  if \known then call fault "OBJECT_NOT_FOUND","calls the program" name", which is not here","The machine sends MCH3401. Put its source behind this one, after /* QPRCRTPG:" name "*/. Or the host has it: machine~environment~programs, an object with knows(name) and call(name, parameters)."
  values=.array~new; sizes=.array~new
  do x over g
    o=x[6]; n=16; if o~kind\=2 then do; n=o~length; if o~elements>1 then n=n*o~elements; end
    if n<1 then call fault "NOT_MODELLED","passes" x[5] "to the program" name "of the host, and its length is not known here"
    values~append(self~memory~peek(x[1],n)~left(n)); sizes~append(n)      /* peek gives the tags behind the bytes */
  end
  if proc then a=w~callProcedure(name,values); else a=w~call(name,values)
  if a==.nil then return
  if \a~isA(.directory) then call fault "BAD_OPERAND","calls the program" name "of the host, which answers with no directory","A directory with PARAMETERS, an array of bytes, and for an escape message ID, TEXT and DATA; or .nil."
  back=a["PARAMETERS"]
  if back\==.nil then do
    if \back~isA(.array) then call fault "BAD_OPERAND","calls the program" name "of the host, whose PARAMETERS are no array"
    if back~size>values~items then call fault "BAD_OPERAND","calls the program" name "of the host with" values~items "parameter(s), and it gives" back~size "back"
    do k=1 to back~size
      v=back[k]; if v==.nil then iterate; v=v~string
      if v~length>sizes[k] then call fault "DOES_NOT_FIT","calls the program" name "of the host, which gives" v~length "bytes back for parameter" k", and the caller passed" sizes[k]
      self~put_(g[k][1],v)
    end
  end
  id=a["ID"]; if id\==.nil then do
    id=id~string~upper; if id~length\=7 | \id~right(4)~datatype("X") then call fault "BAD_OPERAND","calls the program" name "of the host, which gives the message '"id"'","Seven characters, as CPF9801."
    t=a["TEXT"]; if t==.nil then t=id; d=a["DATA"]; if d==.nil then d=""
    self~escape(id,t~string,d~string,self~depth,i)
  end
::method graphicsCall private
  use arg g,i
  if g~items<2 then call fault "ARGUMENT_LIST","passes" g~items "argument(s) to GDDM","The name of a routine, its parameters, and at the end the description of the parameters, which the RPG compiler here adds."
  d=self~textArgument(g,g~items,256)~space; if d~word(1)\=="GDDM1" | d~words\=g~items then call fault "ARGUMENT_LIST","calls GDDM without the description of its parameters at the end","256 characters: GDDM1, and for each parameter C8, B4, P7.2 or Z5.0, with *n for an array. CALL 'GDDM' in RPG adds it."
  p=d~word(2); if p~left(1)\=="C" then call fault "BAD_OPERAND","the first parameter of GDDM is no character field","The name of the routine, in 8 characters."
  name=self~textArgument(g,1,min(8,p~substr(2)))~strip~upper; w=self~environment~graphics
  if w==.nil then call fault "NOT_MODELLED","calls the GDDM routine" name", and the host gave the job no graphics","machine~environment~graphics is an object with signature(name) and call(name, values). The screen designer has one: Gddm400."
  known=.true; if w~hasMethod("KNOWS") then known=w~knows(name); else if w~class~hasMethod("KNOWS") then known=w~class~knows(name)
  if \known then call fault "NOT_MODELLED","calls the GDDM routine" name", which the graphics of the host do not have"
  sig=w~signature(name)~space; n=g~items-2; if sig~words\=n then call fault "ARGUMENT_LIST","calls the GDDM routine" name "with" n "parameter(s); it takes" sig~words
  values=.array~new(n); how=.array~new
  do k=1 to n
    t=sig~word(k)~upper; parse value d~word(k+2) with ty 2 spec "*" count; many=(count\==""); if \many then count=1; parse var spec dg "." q; if q=="" then q=0
    base=t~left(1); out=(t~right(1)=="O" & t~length>1); arr=(t~pos("A")>1); what="parameter" k+1 "of" name
    if arr\==many then call fault "BAD_OPERAND",what "is" word("one_value an_array",1+arr)~translate(" ","_")", and the program passes" word("one_field an_array",1+many)~translate(" ","_")
    select
      when base=="I" then do; if ty\=="B" | dg\=4 then call fault "BAD_OPERAND",what "is an integer, and the program passes" self~graphicsType(ty,dg,q),"An integer of GDDM is 4 bytes binary: in RPG a subfield of a data structure with B and 9 digits, 0 decimal positions."; size=4; end
      when base=="F" then do
        if pos(ty,"PZ")=0 then call fault "BAD_OPERAND",what "is a number, and the program passes" self~graphicsType(ty,dg,q),"A number of GDDM is a packed or zoned field in RPG."
        if dg>15 | q>9 then call fault "BAD_OPERAND",what "is a number, and the program passes" self~graphicsType(ty,dg,q),"1 to 15 digits, 0 to 9 decimal positions."
        size=dg; if ty=="P" then size=dg%2+1
      end
      when base=="C" then do; if ty\=="C" then call fault "BAD_OPERAND",what "is characters, and the program passes" self~graphicsType(ty,dg,q); size=dg; end
      otherwise call fault "NOT_MODELLED","the kind" t "of" what", from the graphics of the host","Known: I F C, IA FA CA for arrays, and O behind it for output."
    end
    at=self~argument(g,k+1); list=.array~new
    do j=0 to count-1
      if out then do; list~append(0); iterate; end
      raw=self~raw(at+j*size,size,what", passed with" g[k+1][5])
      select
        when ty=="B" then v=c2d(raw,4)
        when ty=="C" then v=fromEbcdic(raw)
        otherwise v=.MiObject~plain(word("3 2",1+(ty=="Z")),q*256+dg)~decoded(raw); if v=="" then call fault "DECIMAL_DATA","passes" what", which holds no decimal number","The machine sends MCH1202."
      end
      list~append(v)
    end
    if arr then values[k]=list; else values[k]=list[1]
    how[k]=.array~of(out,arr,ty,dg,q,size,at,count)
  end
  signal on syntax name hostSays                 /* a routine that waits for a key raises SYNTAX 93.900 with WAITING: the step is undone and made again */
  back=w~call(name,values); if back==.nil then back=values
  signal off syntax
  do k=1 to n
    h=how[k]; if \h[1] then iterate
    v=back[k]; if \h[2] then v=.array~of(v); if \v~isA(.array) then call fault "BAD_OPERAND","the graphics of the host give no array for parameter" k+1 "of" name
    if v~items\=h[8] then call fault "BAD_OPERAND","the graphics of the host give" v~items "value(s) for parameter" k+1 "of" name", which has" h[8]
    do j=0 to h[8]-1
      x=v[j+1]
      select
        when h[3]=="C" then b=toEbcdic(x~left(h[4]))
        when \x~datatype("N") then call fault "BAD_OPERAND","the graphics of the host give '"||x"' for parameter" k+1 "of" name", which is a number"
        when h[3]=="B" then do; if x\=x%1 | x<-2147483648 | x>2147483647 then call fault "BAD_OPERAND","the graphics of the host give" x "for parameter" k+1 "of" name", which is an integer"; b=d2c(x%1,4); end
        otherwise
          y=(x~abs*10**h[5])~format(,0); if y>=10**h[4] then call fault "BAD_OPERAND","the graphics of the host give" x "for parameter" k+1 "of" name", which has" h[4] "digits and" h[5] "decimal positions"
          y=y~right(h[4],"0")
          if h[3]=="Z" then do; b=""; do c over y~makearray(""); b=b||x2c("F"c); end; if x<0 then b=b~left(h[4]-1)||x2c("D"y~right(1)); end
          else b=x2c((y||word("F D",1+(x<0)))~right(2*(h[4]%2+1),"0"))
      end
      self~put_(h[7]+j*h[6],b)
    end
  end
  return
hostSays:                                        /* "GDDM NAME: why" is the host's refusal of the routine; anything else goes on as it is */
  co=condition("O"); t=""; if co~additional\==.nil then if co~additional~items>0 then t=co~additional[1]
  if t~isA(.string) then if t~left(5)=="GDDM " then call fault "BAD_OPERAND","calls a GDDM routine that the graphics of the host refuse:" t~substr(6)
  raise propagate
::method graphicsType private              /* a word of the description as a person says it */
  use arg ty,dg,q
  if ty=="C" then return dg "characters"; if ty=="B" then return dg "bytes binary"
  return word("packed zoned",1+(ty=="Z")) "("dg","q")"
/* ---- MIFILEIO: data management.  Its interface is this emulator's own; on the machine a program goes through an open data path.
 * Arguments: the operation in 10 characters, the control block, the record, the key, a result in 4 bytes binary.
 * Control block: 1 file, 11 library, 21 the record where it stands, 25 S before all, B before that record, A behind it, E behind all, 26 open, 27 the record
 * that is held for update, 31 key fields used, 33 record length, 37 I U or O, 38 and 40 lines before and after, 42 the record number last used, 46 K by key;
 * for a printer: 47 the line it stands on, 49 the overflow line, 51 the lines of a page, 53 overflow came, 54 and 56 skip to a line before and after, 59 the next line.
 * The operation DATE gives the job date as month, day, year in the record; it is 21 June 1988 until CHGJOB DATE changes it.
 * Result: 0 done, 1 no record, 2 SETLL found the key itself, 11 key twice, 12 not open, 13 nothing read before, 15 another record length.
 * 16 another job holds the record.  This emulator has one job; a host with more says which records are held, in the state key DBn.HELD (AS/400 platform, REQ-00016581).
 * COBOL makes FILE STATUS 9D of it, or the escape CPF5027 when the file has no FILE STATUS. ---- */
/* ---- A display file through MIFILEIO: EXFMT, DSPWRITE, DSPREAD.  The record: the fields of the format, and 99 indicators behind the longest
 * record of the file.  The key: the name of the record format.  The screen itself is not here: a workstation that the host gave to the job
 * takes the fields and answers, or, without one, the lines of the input do.  Result: 0 done, 1 the workstation is gone. ---- */
::method screenIo private
  use arg g,op,i
  cb=self~argument(g,2); b=self~raw(cb,64,"parameter 2, the control block of the file"); q=fromEbcdic(b~left(10))~strip; whole=c2d(b~substr(33,2))
  pressed=0; sub=(op~left(3)=="SFL"); kraw=self~raw(self~argument(g,4),10+4*sub,"parameter 4, the name of the record format"); fmt=fromEbcdic(kraw~left(10))~strip
  all=self~at("DSPFS"); def=""; known=.false; defs=.directory~new
  if all\==.nil then do l over all~makearray("0A"x); if l~word(1)\=="QGPL/"q then iterate; known=.true; do w over l~subword(2)~makearray(" "); defs[w~left(w~pos(":")-1)]=w; end; end
  if \known then do; self~escape("CPF4101","File" q "in library *LIBL not found or inline data file missing.",q~left(10)"*LIBL"~left(10),self~depth,i); return; end
  def=defs[fmt]; if def==.nil then call fault "BAD_OPERAND","the display file" q "has no record format" fmt
  parse var def . ":" len ":" fl ":" kl ":" sf; if whole<len+99 then call fault "BAD_OPERAND","the record of" q "has" whole "bytes, and the format" fmt "with its indicators needs" len+99
  at=self~argument(g,3); rec=self~raw(at,whole,"parameter 3, the record and the indicators"); ind=whole-99; out=.directory~new
  fields=.array~new; if fl\=="-" then fields=fl~makearray(","); keys=.array~new; if kl\=="-" then keys=kl~makearray(",")
  if sub then do; self~subfileIo(g,op,q,fmt,defs,sf,len,whole,rec,at,c2d(kraw~substr(11,4))); return; end
  base=""; sfields=.array~new
  if sf~left(2)=="C," then do                    /* a subfile control format: the records of its subfile are state of the job */
    parse var sf . "," srec "," siz "," . "," clr "," inz "," queue; base="SFL" q"/"srec; parse value defs[srec] with . ":" . ":" sfl ":" . ":" skind; if sfl\=="-" then sfields=sfl~makearray(",")
    if op\=="DSPREAD" then do
      list=self~at(base); if list==.nil then list=""
      if self~holds(clr,rec,ind) then do; do r over list~makearray(" "); self~set(base r,.nil); end; self~set(base,.nil); self~set(base "AT",.nil); list=""; end
      if self~holds(inz,rec,ind) & skind~right(2)==",M" then do      /* a message subfile: all messages of the queue, in one operation */
        do r over list~makearray(" "); self~set(base r,.nil); self~set(base r "TEXT",.nil); end; list=""; q9=""; do f over fields; if f~left(f~pos(".")-1)==queue then q9=self~screenText(rec,f); end; r=0
        do m over self~messagesFor(q9); r=r+1; img=copies("F0"x,whole); do f over sfields; parse var f nm "." . "." d "." . "." . "." from; if d=4 then img=img~overlay(d2c(m[1],4),from); else img=img~overlay(toEbcdic(q9~left(d)),from); end; self~set(base r,c2x(img)"0"); self~set(base r "TEXT",c2x(m[2])); list=list r; end
        list=list~strip; self~set(base,list)
      end
      else if self~holds(inz,rec,ind) then do
        img=copies("F0"x,whole); do f over sfields; parse var f . "." ty "." d "." . "." . "." from; if ty=="A" then img=img~overlay(copies("40"x,d),from); end
        list=""; do r=1 to siz; self~set(base r,c2x(img)"0"); list=list r; end; list=list~strip; self~set(base,list)
      end
      rows=.directory~new
      do r over list~makearray(" ")
        v=self~at(base r); v=x2c(v~left(v~length-1)); d=.directory~new
        do f over sfields; parse var f nm "." . "." . "." . "." us "." .; if pos(us,"OBH")>0 then d[nm]=self~screenText(v,f); end
        do k=1 to 99; if v~subchar(ind+k)=="F1"x then d["IN"k~right(2,"0")]=1; end
        t=self~at(base r "TEXT"); if t\==.nil then do; d=.directory~new; d["MESSAGE"]=t~x2c; end
        rows[r]=d
      end
      out["SUBFILE"]=rows
    end
  end
  if op\=="DSPREAD" then do
    do f over fields
      parse var f nm "." . "." . "." . "." us "." .; if pos(us,"OBH")=0 then iterate
      out[nm]=self~screenText(rec,f)
    end
    do k=1 to 99; if rec~subchar(ind+k)=="F1"x then out["IN"k~right(2,"0")]=1; end
  end
  verb=word("EXFMT WRITE READ",wordpos(op,"EXFMT DSPWRITE DSPREAD")); w=self~environment~workstation
  if w\==.nil then a=w~exchange(q,fmt,verb,out)
  else a=self~environment~scripted(q,fmt,verb,out)
  if \a~isA(.directory) then call fault "BAD_OPERAND","the workstation gives no directory for" verb "of" fmt
  if a["END"]==1 then do; self~put_(self~argument(g,5),d2c(1,4)); return; end
  if op\=="DSPWRITE" then do
    aid=a["AID"]; if aid==.nil then aid="ENTER"; aid=aid~upper; data=.true; if aid~left(1)=="F" & aid~substr(2)~datatype("W") then pressed=aid~substr(2); if aid=="ROLLUP" then aid="PAGEDOWN"; if aid=="ROLLDOWN" then aid="PAGEUP"
    do k over keys; if k~right(2)\=="00" then rec=rec~overlay("F0"x,ind+k~right(2)); end
    if aid\=="ENTER" then do
      hit=.false
      do k over keys
        if k~left(2)=="PG" then do; if aid==word("PAGEUP PAGEDOWN",1+(k~left(4)=="PGDN")) then do; hit=.true; rec=rec~overlay("F1"x,ind+k~right(2)); end; iterate; end
        if aid=="F"||(k~substr(3,2)~trunc) then do; hit=.true; if k~right(2)\=="00" then rec=rec~overlay("F1"x,ind+k~right(2)); if k~left(2)=="CA" then data=.false; end      /* 00: a key without a response indicator */
      end
      if \hit then call fault "BAD_OPERAND","the workstation answers with the key" aid", and the format" fmt "of" q "has no such key","The keys of a format are CAnn, CFnn, PAGEUP and PAGEDOWN in its DDS; the answer names one as F1 to F24, PAGEUP, PAGEDOWN or ENTER."
    end
    if data then do f over fields                 /* a CA key brings no data; a CF key and ENTER bring the input fields */
      parse var f nm "." ty "." . "." . "." us "." .; if pos(us,"IB")=0 then iterate
      v=a[nm]; if v==.nil then do; if us=="B" then iterate; if ty=="A" then v=""; else v=0; end
      rec=self~screenInput(rec,f,v)
    end
    ch=a["CHANGED"]
    if ch\==.nil & data then do                   /* the records of the subfile that were typed into: READC gives them */
      if base=="" then call fault "BAD_OPERAND","the workstation gives changed records for" fmt", which is no subfile control format"
      if \ch~isA(.directory) then call fault "BAD_OPERAND","the workstation gives no directory of changed records for" fmt
      do r over ch~allIndexes
        v=self~at(base r); if v==.nil then call fault "BAD_OPERAND","the workstation changed the record" r "of the subfile" srec", which is not there"
        img=x2c(v~left(v~length-1)); t=ch[r]; if \t~isA(.directory) then call fault "BAD_OPERAND","the workstation gives no directory for the changed record" r
        do n over t~allIndexes
          hit=""; do f over sfields; parse var f nm "." . "." . "." . "." us "." .; if nm==n~upper then hit=f; end
          if hit=="" then call fault "BAD_OPERAND","the workstation changed the field" n "of the subfile record" srec", which has no such field"
          parse var hit . "." . "." . "." . "." us "." .; if pos(us,"IB")=0 then call fault "BAD_OPERAND","the workstation changed the field" n "of" srec", which is no input field"
          img=self~screenInput(img,hit,t[n])
        end
        self~set(base r,c2x(img)"1")
      end
    end
  end
  self~put_(at,rec); self~put_(self~argument(g,5),d2c(0,4))
  if op\=="DSPWRITE" then do; code="F1"; select; when pressed>12 then code=d2x(176+pressed-12); when pressed>0 then code=d2x(48+pressed); when aid=="PAGEUP" then code="F4"; when aid=="PAGEDOWN" then code="F5"; when aid=="HELP" then code="F3"; when aid=="CLEAR" then code="BD"; otherwise nop; end; self~put_(cb+58,x2c(code)); end      /* byte 59: the key as the 5250 sends it, the attention identifier */
  if op\=="DSPWRITE" then self~put_(cb+48,d2c(pressed,2))                /* bytes 49 and 50 of the control block: the command key of the answer, 1 to 24, or 0 */
/* The records of a subfile: SFLWRITE, SFLCHAIN, SFLUPDATE, SFLREADC.  They are kept in the job, so the tape takes them back; the workstation is not
 * asked.  The key: the name of the subfile record, and behind it the relative record number in 4 bytes binary.
 * Result: 0 done, 1 no such record (SFLCHAIN) or no changed record (SFLREADC), 13 the subfile is full, 14 nothing read before, 21 the number is there already. */
::method subfileIo private
  use arg g,op,q,fmt,defs,sf,len,whole,rec,at,rrn
  if sf~left(2)\=="S," then call fault "BAD_OPERAND",fmt "of the display file" q "is no subfile record","A subfile record has the keyword SFL in its DDS."
  parse var sf . "," nx "," .; siz=0; pag=0
  do w over defs~allItems; parse var w . ":" . ":" . ":" . ":" c "," r "," s "," p "," .; if c=="C" & r==fmt then do; siz=s; pag=p; end; end
  base="SFL" q"/"fmt; list=self~at(base); if list==.nil then list=""; ind=whole-99; status=0
  select
    when op=="SFLWRITE" then do
      if rrn<1 | rrn>9999 then call fault "BAD_OPERAND","writes the record" rrn "of the subfile" fmt,"A relative record number of a subfile is 1 to 9999."
      select
        when wordpos(rrn,list)>0 then status=21
        when siz=pag & rrn>siz then status=13      /* a subfile whose size is not its page grows, up to 9999 */
        otherwise
          if sf~right(2)==",M" then do             /* one message: its key, and the name of the queue */
            parse value defs[fmt] with . ":" . ":" fl ":"; key=0; q9=""; do f over fl~makearray(","); parse var f . "." . "." d "." . "." . "." from; if d=4 then key=c2d(rec~substr(from,4)); else q9=fromEbcdic(rec~substr(from,min(d,256))); end
            hit=.nil; do m over self~messagesFor(q9); if m[1]=key then hit=m[2]; end; if hit==.nil then call fault "NOT_MODELLED","writes a record of the message subfile" fmt", and the queue" q9~strip "has no message with that key"; self~set(base rrn "TEXT",c2x(hit))
          end
          self~set(base rrn,c2x(rec)||self~holds(nx,rec,ind)); new=""; put=.false
          do r over list~makearray(" "); if \put & r>rrn then do; new=new rrn; put=.true; end; new=new r; end; if \put then new=new rrn
          self~set(base,new~strip)
      end
    end
    when op=="SFLCHAIN" then do
      v=.nil; if rrn>=1 then v=self~at(base rrn)
      if v==.nil then status=1
      else do; self~put_(at,rec~overlay(x2c(v~left(2*len)),1)); self~set(base "AT",rrn); end
    end
    when op=="SFLUPDATE" then do
      cur=self~at(base "AT"); if cur==.nil then status=14
      else if self~at(base cur)==.nil then status=14
      else self~set(base cur,c2x(rec)||self~holds(nx,rec,ind))
    end
    otherwise
      hit=0; do r over list~makearray(" "); if self~at(base r)~right(1)=="1" then do; hit=r; leave; end; end
      if hit=0 then status=1
      else do
        v=self~at(base hit); self~set(base hit,v~left(v~length-1)"0"); self~put_(at,rec~overlay(x2c(v~left(2*len)),1))
        self~put_(self~argument(g,4)+10,d2c(hit,4)); self~set(base "AT",hit)
      end
  end
  self~put_(self~argument(g,5),d2c(status,4))
::method holds private                     /* does the condition of a DDS keyword hold for these indicators?  - not there, * always, 40+N41 */
  use arg cond,rec,ind
  if cond=="-" | cond=="" then return 0; if cond=="*" then return 1
  do w over cond~makearray("+")
    on=(rec~subchar(ind+w~right(2))=="F1"x); if (w~left(1)=="N")==on then return 0
  end
  return 1
::method screenText private                /* a field of a record as the workstation gets it: characters, or a number with point and sign */
  use arg rec,f
  parse var f . "." ty "." d "." dec "." . "." from
  v=rec~substr(from,d); if ty=="A" then return fromEbcdic(v)
  t=""; do c over v~makearray(""); t=t||c2x(c)~right(1); end; t=t~translate("0123456789012345","0123456789ABCDEF"); if dec>0 then t=t~left(d-dec)"."t~right(dec); t=t~strip("L","0"); if t=="" | t~left(1)=="." then t="0"t; if v~right(1)~c2x~left(1)=="D" then t="-"t
  return t
::method screenInput private               /* what the workstation gives for a field -> the record with it */
  use arg rec,f,v
  parse var f nm "." ty "." d "." dec "." . "." from
  if ty=="A" then do; if v~length>d then call fault "BAD_OPERAND","the workstation gives" v~length "characters for" nm", which has" d; return rec~overlay(toEbcdic(v~left(d)),from); end
  if \v~datatype("N") then call fault "NOT_MODELLED","'"v"' from the workstation for the numeric field" nm,"The answer for a numeric field is a number, such as 12 or -3.50."
  x=v*10**dec; if x\=x%1 | x~abs%1>=10**d then call fault "BAD_OPERAND","the workstation gives" v "for" nm", which has" d "digits and" dec "decimal positions"
  t=(x~abs%1)~right(d,"0"); z=""; do c over t~makearray(""); z=z||x2c("F"c); end; if x<0 then z=z~left(d-1)||x2c("D"t~right(1))
  return rec~overlay(z,from)
/* ---- MIRPGRT: what a compiled RPG program calls while it runs (IbmRpgRun.cls).  One block of 700 bytes: 1 operation, 11 and 21 forms,
 * 31 status, 35 39 43 the lengths of A, B and the result, 51 A, 251 B, 451 the result.  Every number in it is BIN(4) or PKD(63,q). ---- */
::method runRpgHelp private
  use arg g
  numeric digits 40
  sax=(g~items>0); if sax then do; sax=fromEbcdic(self~raw(self~argument(g,1),3,"the block of MIRPGRT")); if sax=="SQL" then do; self~sqlServe(g); return; end; sax=(sax=="SAX"); end; if g~items=5 & \sax then do; self~xmlInto(g); return; end
  if g~items\=1 & g~items\=2 & g~items\=3 & \sax then call fault "ARGUMENT_LIST","passes" g~items "argument(s) to MIRPGRT, which takes 1 to 5"
  at=self~argument(g,1); b=self~raw(at,450,"the block of MIRPGRT"); r=.RpgRuntime; op=fromEbcdic(b~substr(1,10))~strip; f1=fromEbcdic(b~substr(11,10))~strip("T"); f2=fromEbcdic(b~substr(21,10))~strip
  if op=="WIDEDOWN" | op=="WIDEUP" then do       /* UCS-2 <-> CCSID 37: so many characters, from parameter 2 to 3; WIDEUP puts blanks behind them */
    la=c2d(b~substr(35,4),4); lb=c2d(b~substr(39,4),4); if op=="WIDEDOWN" then x=.RpgWide~down(self~raw(self~argument(g,2),2*la,"a UCS-2 field")); else x=.RpgWide~up(self~raw(self~argument(g,2),max(1,la),"characters")~left(la)~left(lb,"40"x)); if x\=="" then self~put_(self~argument(g,3),x); return
  end
  if op=="SORT" then do; self~put_(at+30,d2c(self~sortedAtOnce(self~argument(g,2),c2d(b~substr(35,4),4),c2d(b~substr(39,4),4),fromEbcdic(b~substr(51,200)~strip("T","40"x))),4)); return; end
  la=c2d(b~substr(35,4),4); lb=c2d(b~substr(39,4),4); a=b~substr(51,200); c=b~substr(251,200); status=0; out=.nil; n=0
  kind=f1~left(1); form=f1~substr(2)~strip("T")
  select case op
    when "DTREAD" then do; x=r~read(kind,r~form(kind,form),fromEbcdic(a~left(max(0,min(200,la))))); if x=="" then status=112; else out=toEbcdic(x); end
    when "DTWRITE" then do; x=r~write(kind,r~form(kind,form),fromEbcdic(a~left(word("10 8 26",pos(kind,"DTS"))))); if x~left(1)==" " & x~length=4 then status=x~strip; else do; out=toEbcdic(x); n=x~length; end; end
    when "DTADD" then do; x=r~add(kind,fromEbcdic(a~left(word("10 8 26",pos(kind,"DTS")))),form,self~packedOf(c,0)); if x~left(1)==" " then status=x~strip; else out=toEbcdic(x); end
    when "DTDIFF" then do; l=word("10 8 26",pos(kind,"DTS")); out=self~packedAs(r~difference(kind,fromEbcdic(a~left(l)),fromEbcdic(c~left(l)),form),0); end
    when "DTNOW" then do; t=self~environment~clockNow; x=t~left(4)"-"t~substr(5,2)"-"t~substr(7,2); y=t~substr(9,2)"."t~substr(11,2)"."t~substr(13,2); select case kind; when "D" then out=toEbcdic(x); when "T" then out=toEbcdic(y); otherwise out=toEbcdic(x"-"y".000000"); end; end
    when "FFROM" then out=r~toFloat(self~packedOf(a,f2))
    when "FREAD" then do                          /* characters to floating point: a sign, digits with a point, and an exponent */
      t=fromEbcdic(a~left(max(0,min(200,la))))~space(0)~upper~changestr(",","."); e=0; if t~pos("E")>0 then parse var t t "E" e; if t==""|\t~datatype("N")|\e~datatype("W") then status=105; else do; if abs(e)>400 then status=103; else out=r~toFloat(t*("1E"||(e+0))); if out=="" then do; out=.nil; status=103; end; end
    end
    when "WIDEN" then out=r~toFloat(r~ofFloat(a~left(4))); when "NARROW" then do; out=r~toFloat(r~ofFloat(a~left(8)),4); if out=="" then do; out=.nil; status=103; end; end
    when "FADD","FSUB","FMUL","FDIV","FPOW","FCMP" then do
      numeric digits 900; x=r~ofFloat(a~left(8)); y=r~ofFloat(c~left(8))
      select case op
        when "FCMP" then do; n=sign(x-y); op=""; end; when "FADD" then z=x+y; when "FSUB" then z=x-y; when "FMUL" then z=x*y
        when "FDIV" then if y=0 then do; status=102; op=""; end; else z=x/y
        otherwise z=r~power(x,y); if z=="" then do; status=103; op=""; end
      end
      if op\=="" then do; out=r~toFloat(z); if out=="" then do; out=.nil; status=103; end; end
    end
    when "FSQRT" then do; z=r~root(r~ofFloat(a~left(8))); if z=="" then status=101; else out=r~toFloat(z); end
    when "FTO" then do                            /* to decimal: 17 digits are all that the number has.  When 15 of them, which the machine guarantees, lead to another result, IBM's pages do not settle it */
      numeric digits 900; x=r~ofFloat(a~left(8)); u=self~cutTo(x,17,f2,kind=="H"); v=self~cutTo(x,15,f2,kind=="H")
      if abs(u)>=10**(63-f2) then status=103; else do; if u\=v then call fault "NOT_MODELLED","makes a decimal number with" f2 "decimal positions of the floating-point number" r~floatText(a~left(8)),"Its 15th and its 17th digit lead to" v "and" u". Half adjust it, or take more decimal positions."; out=self~packedAs(u,f2); end
    end
    when "FTEXT" then do; x=a~left(8); if f1~strip=="4" then x=r~toFloat(r~ofFloat(x),4); x=r~floatText(x); out=toEbcdic(x); n=x~length; end
    when "BITS" then do                           /* characters: AND fills the shorter one with X'FF', OR and XOR with X'00' */
      l=max(la,lb); pad=word("00 FF",1+(f1=="AND"))~x2c; x=a~left(la)~left(l,pad); y=c~left(lb)~left(l,pad)
      select case f1; when "AND" then out=x~bitAnd(y); when "OR" then out=x~bitOr(y); when "XOR" then out=x~bitXor(y); otherwise out=a~left(la)~bitXor(copies("FF"x,la)); end; n=out~length
    end
    when "DAIN","DAOUT","DAUNLOCK" then do         /* data areas: what there is and which are locked is state of the job.  412: output without a lock */
      w=fromEbcdic(a~left(10))~strip; v=self~at("DA" w); held=(self~at("DL" w)==1); lock=(f1~strip=="LOCK"); n=c2d(self~raw(self~argument(g,3),4,"a length"),4); if w=="*LDA" then do; if v==.nil then v=copies("40",1024); held=.true; end
      select
        when v==.nil then status=401
        when op=="DAUNLOCK" then self~set("DL" w,0)
        when v~length%2<n & w\=="*LDA" | v~length%2\=n & w\=="*LDA" then status=411
        when w\=="*LDA" & word("C N"self~at("DT" w),1+(self~at("DT" w)\==.nil))\==f2 then status=411      /* characters and numbers, and other digits, do not match */
        when op=="DAIN" then do; self~put_(self~argument(g,2),x2c(v~left(2*n))); if lock & w\=="*LDA" then self~set("DL" w,1); end
        when \held then status=412
        otherwise self~set("DA" w,(self~raw(self~argument(g,2),n,"the data area")~c2x)||v~substr(2*n+1)); if \lock then self~set("DL" w,0)
      end
      n=0
    end
    /* XML-SAX: the events stand in the state of this machine, one level for each XML-SAX that runs */
    when "SAXOPEN" then do; v=self~at("SXD"); if v==.nil then v=0; v=v+1; self~set("SXD",v); l=.RpgSax~new(self~textArgument(g,2,c2d(b~substr(35,4),4)),self)~events; do k=1 to l~items; self~set("SX"v"."k,l[k]); end; self~set("SXN"v,l~items); self~set("SXI"v,0); self~set("SXC"v,0); end
    when "SAXSTOP" then do; v=self~at("SXD"); self~set("SXI"v,self~at("SXN"v)); self~set("SXC"v,301); end      /* IBM: 301, the handler gave back something that is not zero */
    when "SAXNEXT" then do
      v=self~at("SXD"); k=self~at("SXI"v)+1; if k>self~at("SXN"v) then do; do k=1 to self~at("SXN"v); self~set("SX"v"."k,.nil); end; self~set("SXD",v-1); w=self~at("SXC"v); self~put_(self~argument(g,3),d2c(0,4)); self~put_(self~argument(g,5),d2c(w,4)); if w>0 then status=351; end
      else do; self~set("SXI"v,k); parse value self~at("SX"v"."k) with e l x h; if e=.RpgSax~exception then self~set("SXC"v,x); self~put_(self~argument(g,3),d2c(e,4)); self~put_(self~argument(g,4),d2c(l,4)); self~put_(self~argument(g,5),d2c(x,4)); if h\=="" then self~put_(self~argument(g,2),h~x2c); end
      n=0
    end
    when "REPLY" then do; t=self~environment~reply; if t==.nil then t=""; t=t~left(min(200,t~length)); n=t~length; if n>0 then out=toEbcdic(t); end
    when "DUMP" then self~environment~dumps~append(fromEbcdic(a)~strip)
    otherwise call fault "NOT_MODELLED","the operation" op "of MIRPGRT"
  end
  if out\==.nil then self~put_(at+450,out); self~put_(at+42,d2c(n,4)); self~put_(at+30,d2c(status,4))
::method xmlInto private                   /* the block, the document, the map of the target, the options, the storage of the target */
  use arg g
  at=self~argument(g,1); b=self~raw(at,50,"the block of MIRPGRT"); n=c2d(b~substr(31,4),4); opt=self~textArgument(g,4,n+1); map=self~textArgument(g,3,c2d(b~substr(43,4),4)); doc=self~textArgument(g,2,c2d(b~substr(35,4),4)); top=c2d(b~substr(39,4),4)
  parse var map . many size .; to=self~argument(g,5); was=self~memory~peek(to,max(1,many)*size)~left(max(1,many)*size)
  skip=-1; if fromEbcdic(b~left(7))=="XMLPART" then do; skip=top; top=max(1,many); end; a=.RpgXml~new(doc,opt,map,was,top,self,skip)~result; self~put_(at+30,d2c(a[1],4)); self~put_(at+42,d2c(a[2],4)); if a[3]\==.nil then self~put_(to,a[3])
::method ebcdicOf; return toEbcdic(arg(1))
::method cutTo private                     /* a number rounded to so many digits, then cut or half adjusted to q decimal positions */
  use arg x,digits,q,half
  numeric digits digits; x=x+0; numeric digits 900
  y=x*10**q; s=sign(y); y=abs(y); if half then y=y+0.5; return s*(y%1)/10**q
::method packedOf private                  /* PKD(31,q) at the beginning of these bytes -> the number */
  use arg b,q
  h=b~left(32)~c2x; v=h~left(63); if v~verify("0123456789")>0 then call fault "DECIMAL_DATA","gives MIRPGRT X'"h"', which is no packed number"; if h~right(1)=="D" then v=-v; return v/10**q
::method packedAs private
  use arg v,q
  numeric digits 70
  return x2c((abs(v)*10**q)~format(,0)~strip~right(63,"0")||word("F D",1+(v<0)))
::method fileIo private
  use arg g,i
  if g~items\=5 then call fault "ARGUMENT_LIST","passes" g~items "argument(s) to MIFILEIO, which takes 5"
  first=self~textArgument(g,1,10)~strip; if wordpos(first,"EXFMT DSPWRITE DSPREAD SFLWRITE SFLCHAIN SFLUPDATE SFLREADC")>0 then do; self~screenIo(g,first,i); return; end
  op=self~textArgument(g,1,10)~strip; if op=="TIME" then do; self~put_(self~argument(g,3),toEbcdic(self~environment~systemTime)); self~put_(self~argument(g,5),d2c(0,4)); return; end; if op=="DATE" then do; d=self~at("DATE"); if d==.nil then d="880621"; self~put_(self~argument(g,3),toEbcdic(d~substr(3)d~left(2))); self~put_(self~argument(g,5),d2c(0,4)); return; end; cb=self~argument(g,2); b=self~raw(cb,64,"parameter 2, the control block of the file"); q=fromEbcdic(b~left(10))~strip; lib=fromEbcdic(b~substr(11,10))~strip; n=c2d(b~substr(33,2))
  free=.false; if wordpos(op,"READN READEN READPN READPEN CHAINN READEKN READPEKN")>0 then do; free=.true; op=op~left(op~length-1); end
  same=.false; if op=="READEK" | op=="READPEK" then do; same=.true; op=op~left(op~length-1); end      /* no search argument (dev66): the key asked for is the whole key of the current record */      /* the extender N of RPG (dev55): the record is read and not locked, so a record that another job holds is read too */
  if op=="PRINT" then do                               /* pos: the line that the next one goes to; at: the line that the printer stands on */
    t=fromEbcdic(self~raw(self~argument(g,3),n,"parameter 3, the line"))~strip("T"); at=c2d(b~substr(47,2)); top=c2d(b~substr(49,2)); len=c2d(b~substr(51,2)); flag=b~subchar(53); told=b~subchar(58); pos=c2d(b~substr(59,2)); o=""
    k=c2d(b~substr(54,2)); if k>0 then do; if k<pos then do; o=o||"0C"x; at=1; told="F0"x; end; pos=k; end
    pos=pos+c2d(b~substr(38,2)); if pos>len then do; o=o||"0C"x; at=1; told="F0"x; pos=1; end
    pos=max(pos,at); o=o||copies("0A"x,pos-at)||t||"0A"x; at=pos+1; p=pos; pos=pos+c2d(b~substr(40,2))
    if told\=="F1"x & max(p,pos-1)>=top then do; flag="F1"x; told="F1"x; end
    k=c2d(b~substr(56,2)); if k>0 then do; if k<=p then do; o=o||"0C"x; at=1; told="F0"x; end; pos=k; end
    self~environment~print(o); self~put_(cb+46,d2c(at,2)); self~put_(cb+52,flag); self~put_(cb+57,told||d2c(pos,2)); self~put_(self~argument(g,5),d2c(0,4)); return
  end
  if op=="CLOSE" then do; self~put_(cb+25,"F0"x); self~put_(self~argument(g,5),d2c(0,4)); return; end
  files=self~at("FILES"); if files==.nil then files=""; w=""
  do l over word("QTEMP_QGPL" lib,1+(lib\=="*LIBL"))~translate(" ","_")~makearray(" "); do x over files~makearray(" "); if w=="" & x~left(x~pos(":")-1)==l"/"q then w=x; end; end
  if w=="" then do; self~escape("CPF4101","File" q "in library" lib "not found or inline data file missing.",q~left(10)lib~left(10),self~depth,i); return; end
  parse var w . ":" len ":" id ":" keys ":" unique ":" sel ":" map ":" link; if sel=="" then sel="-"; if map=="" then map="-"; byKey=(b~subchar(46)=="D2"x & keys\=="-"); status=0
  if op=="OPEN" then do; if n\=len then status=15; else self~put_(cb+20,d2c(0,4)||"E2F1"x||d2c(0,4)); self~put_(self~argument(g,5),d2c(status,4)); return; end
  if b~subchar(26)\=="F1"x then do; self~put_(self~argument(g,5),d2c(12,4)); return; end
  if link\=="" & wordpos(op,"WRITE UPDATE DELETE")>0 then call fault "BAD_OPERAND","does" op "to the join" q,"IBM: a join logical file is for reading only."
  count=self~at("DB"id); if count==.nil then count=0; cur=c2d(b~substr(21,4)); at=b~subchar(25); lock=c2d(b~substr(27,4)); used=c2d(b~substr(31,2)); rrn=0
  list=.array~new; if link\=="" then do r over self~joinedRecords(id,count,link); x=self~recordAt(id,r,link); if self~inFile(x,sel) then list~append(self~sortKey(x,keys,byKey,0)"."r~right(10,"0")); end
  else do r=1 to count; x=self~at("DB"id"."r); if x\==.nil then if x~left(1)\=="-" then if self~inFile(x,sel) then list~append(self~sortKey(x,keys,byKey,0)"."r~right(10,"0")); end; list=list~sort
  here=""; if at=="C1"x | at=="C2"x then do; x=self~recordAt(id,cur,link); if x==.nil then at="E2"x; else here=self~sortKey(x~strip("L","-"),keys,byKey,0)"."cur~right(10,"0"); end
  key=""; if same then do
    if \byKey then call fault "NOT_MODELLED",op "on a file without a key"
    used=0; if here\=="" then key=here~left(here~length-11)
  end
  else if wordpos(op,"CHAIN SETLL SETGT READE READPE")>0 then do
    if byKey then do; kl=0; f=0; do s over keys~makearray(","); f=f+1; if used>0 & f>used then leave; kl=kl+s~word(1)~translate(" ",".")~word(2); end; d=self~raw(self~argument(g,4),kl,"parameter 4, the key"); f=0; p=1
      do s over keys~makearray(","); f=f+1; if used>0 & f>used then leave; parse var s . "." bytes "." type; key=key||self~comparable(d~substr(p,bytes),type); p=p+bytes; end
    end
    else if op=="CHAIN" then key=c2d(self~raw(self~argument(g,4),4,"parameter 4, the record number")); else call fault "NOT_MODELLED",op "on a file without a key"
  end
  e=""                                                  /* the record that is taken, as its line of the list */
  select case op
    when "START" then at="E2"x
    when "END" then at="C5"x
    when "READ","READE" then do
      if same & here=="" then nop                         /* no current record: no record has its key */
      else if at=="E2"x then do; if list~items>0 then e=list[1]; end
      else if at\=="C5"x then do x over list; if e=="" then if x>>here | at=="C2"x & x==here then e=x; end
      if e\=="" & op=="READE" then if self~sortKey(self~recordAt(id,e~right(10)~trunc,link),keys,byKey,used)\==key then e=""
      if e=="" then do; status=1; if op=="READ" then at="C5"x; end
    end
    when "READP","READPE" then do
      if same & here=="" then nop
      else if at=="C5"x then do; if list~items>0 then e=list[list~items]; end
      else if at\=="E2"x then do x over list; if x<<here then e=x; end
      if e=="" then do; status=1; if \same then at="E2"x; end
      else if op=="READPE" then if self~sortKey(self~recordAt(id,e~right(10)~trunc,link),keys,byKey,used)\==key then do; e=""; status=1; end      /* the record before has another key: no record, and the place stays (READPE, dev61) */
    end
    when "CHAIN" then do
      if byKey then do x over list; if e=="" then if self~sortKey(self~recordAt(id,x~right(10)~trunc,link),keys,byKey,used)==key then e=x; end
      else do x over list; if x~right(10)~trunc=key then e=x; end
      if e=="" then status=1
    end
    when "SETLL","SETGT" then do
      t=""; do x over list; if t=="" then do; k=self~sortKey(self~recordAt(id,x~right(10)~trunc,link),keys,byKey,used); if k>>key | op=="SETLL" & k==key then do; t=x; if k==key then status=2; end; end; end
      if t=="" then do; status=1; at="C5"x; end; else do; at="C2"x; cur=t~right(10)~trunc; end
    end
    when "WRITE","UPDATE" then do
      if op=="UPDATE" & lock=0 then status=13
      else do
        d=self~raw(self~argument(g,3),len,"parameter 3, the record")~c2x; r=lock; if op=="WRITE" then r=count+1
        if map\=="-" then do; old=""; if op=="UPDATE" then old=self~at("DB"id"."r); d=self~intoPhysical(d,map,old); end
        /* every file over these records that is UNIQUE has a say, the physical one and the logical ones, for the records that it has */
        do w2 over files~makearray(" "); parse var w2 . ":" . ":" id2 ":" keys2 ":" u2 ":" sel2 ":" .; if id2\==id | u2\=="U" then iterate; if sel2=="" then sel2="-"; if \self~inFile(d,sel2) then iterate
          k=self~sortKey(d,keys2,.true,0); do r2=1 to count; if r2=r then iterate; x=self~at("DB"id"."r2); if x==.nil then iterate; if x~left(1)=="-" then iterate; if self~inFile(x,sel2) then if self~sortKey(x,keys2,.true,0)==k then status=11; end; end
        if status=0 then do; if op=="WRITE" then self~set("DB"id,r); self~set("DB"id"."r,d); rrn=r; lock=0; end
      end
    end
    when "DELETE" then if lock=0 then status=13; else do; self~set("DB"id"."lock,"-"self~at("DB"id"."lock)); rrn=lock; lock=0; end
    otherwise call fault "NOT_MODELLED","the operation" op "of MIFILEIO"
  end
  /* a record that another job holds: the host says which, in the state key DBn.HELD, record numbers with blanks between them.  A file that is open
     for update cannot take such a record: result 16, nothing is read, and the file stands where it stood */
  if e\=="" & b~subchar(37)=="E4"x & \free then do; h=self~at("DB"id".HELD"); if h\==.nil then if wordpos(e~right(10)~trunc,h)>0 then do; status=16; e=""; end; end
  if e\=="" then do; cur=e~right(10)~trunc; at="C1"x; rrn=cur; lock=0; if b~subchar(37)=="E4"x & \free then lock=cur; d=self~recordAt(id,cur,link); if map\=="-" then d=self~ofPhysical(d,map); self~put_(self~argument(g,3),x2c(d)); end
  self~put_(cb+20,d2c(cur,4)||at||"F1"x||d2c(lock,4)); if rrn>0 then self~put_(cb+41,d2c(rrn,4)); self~put_(self~argument(g,5),d2c(status,4))
/* ---- joins: a record of the first file with one of the second behind it; its number is 65536 times the one of the first, and the one of the second, 0 for none ---- */
::method recordAt private
  use arg id,r,link
  if link=="" then return self~at("DB"id"."r); parse var link two "|" . "|" . "|" . "|" none; a=self~at("DB"id"."r%65536); if a==.nil then return .nil
  if r//65536=0 then return a||none; b=self~at("DB"two"."r//65536); if b==.nil then return .nil; if b~left(1)=="-" & a~left(1)\=="-" then a="-"a; return a||b~strip("L","-")
::method joinedRecords private
  use arg id,count,link
  parse var link two "|" how "|" . "|" pairs "|" .; many=self~at("DB"two); if many==.nil then many=0; if many>65535 | count>65535 then call fault "NOT_MODELLED","joins files with more than 65535 records"
  out=.array~new; pairs=pairs~makearray(","); there=.array~new
  do r2=1 to many; x=self~at("DB"two"."r2); if x==.nil then iterate; if x~left(1)=="-" then iterate; k=""; do p over pairs; parse var p . "." bytes "." type "." from; k=k||self~comparable(x2c(x~substr(2*from-1,2*bytes)),type)"|"; end; there~append(.array~of(r2,k)); end
  do r=1 to count; x=self~at("DB"id"."r); if x==.nil then iterate; if x~left(1)=="-" then iterate; k=""; do p over pairs; parse var p from "." bytes "." type "." .; k=k||self~comparable(x2c(x~substr(2*from-1,2*bytes)),type)"|"; end
    any=.false; do t over there; if t[2]==k then do; any=.true; out~append(r*65536+t[1]); end; end; if \any & how=="D" then out~append(r*65536); end
  return out
/* ---- logical files: which records they have (select and omit), and where the fields of their record stand in the physical file ---- */
::method inFile private
  use arg x,sel
  if sel=="-" then return .true; last="O"
  do g over sel~makearray(";"); last=g~left(1); all=.true
    do c over g~substr(2)~makearray("&"); if all then all=self~meets(x,c); end; if all then return last=="S"
  end
  return last=="O"                         /* IBM: without ALL the rest is treated the other way round than the last one */
::method meets private
  use arg x,c
  parse var c from "." bytes "." type "." op "." vals; a=self~comparable(x2c(x~substr(2*from-1,2*bytes)),type); b=.array~new
  do v over vals~makearray(","); if v~left(1)=="@" then v=x~substr(2*v~substr(2)-1,2*bytes); b~append(self~comparable(x2c(v),type)); end
  select case op
    when "EQ" then return a==b[1]; when "NE" then return a\==b[1]; when "LT" then return a<<b[1]; when "GT" then return a>>b[1]; when "LE" then return a<<=b[1]; when "GE" then return a>>=b[1]
    when "RANGE" then return a>>=b[1] & a<<=b[2]
    otherwise do v over b; if a==v then return .true; end; return .false
  end
::method ofPhysical private                /* a record of the physical file as the logical one has it */
  use arg x,map
  d=""; do m over map~makearray(","); if m~left(1)=="~" then iterate; parse var m from "." bytes; d=d||x~substr(2*from-1,2*bytes); end; return d
::method intoPhysical private              /* the way back.  A field that the logical file has not keeps its value in an update, and in a new record it is blank or zero */
  use arg d,map,old
  x=old; p=1
  do m over map~makearray(",")
    if m~left(1)=="~" then do; if old\=="" then iterate; parse var m 2 from "." bytes "." type; select case type; when "S" then h=copies("F0",bytes); when "P" then h="0F"~right(2*bytes,"0"); when "B" then h=copies("00",bytes); otherwise h=copies("40",bytes); end; end
    else do; parse var m from "." bytes; h=d~substr(p,2*bytes); p=p+2*bytes; end
    x=x~overlay(h,2*from-1,2*bytes)
  end
  return x
::method sortKey private                   /* a record in hexadecimal -> text that sorts as its key does; without a key every record is alike */
  use arg x,keys,byKey,used
  if \byKey then return ""
  d=x2c(x); t=""; f=0
  do s over keys~makearray(","); f=f+1; if used>0 & f>used then leave; parse var s from "." bytes "." type; t=t||self~comparable(d~substr(from,bytes),type); end
  return t
::method comparable private                /* the bytes of a key field: characters as they are, numbers by their value */
  use arg d,type
  /* a D behind the type: the key goes down (DESCEND in the DDS).  The text is the same, with every character turned round, so that what sorted first sorts last */
  if type~length=2 & type~right(1)=="D" then return self~comparable(d,type~left(1))~translate(xrange("00"x,"FF"x)~reverse,xrange("00"x,"FF"x))
  h=d~c2x; if type=="A" then return h
  v=""; z=h~subchar(max(1,h~length-1))
  select case type
    when "P" then do; v=h~left(h~length-1); if v~verify("0123456789")>0 | "ABCDEF"~pos(h~right(1))=0 then v=""; else if h~right(1)=="D" | h~right(1)=="B" then v=-v; end
    when "S" then do; do k=2 to h~length by 2; v=v||h~subchar(k); end; if v~verify("0123456789")>0 then v=""; else if z=="D" | z=="B" then v=-v; end
    otherwise v=c2d(d,d~length)
  end
  n=2*d~length+3; if v=="" then return "9"h~left(n+1,"0")
  if v<0 then return "0"||(10**n+v)~right(n+1,"0"); return "1"||(v~trunc)~right(n+1,"0")
::method sendProgramMessage private        /* QMHSNDPM: to the job, or as an exception to an invocation */
  use arg g,i
  if g~items\=9 then call fault "ARGUMENT_LIST","passes" g~items "argument(s) to QMHSNDPM; 9 are modelled","The machine sends MCH0802."
  type=self~textArgument(g,5,10)~strip; if wordpos(type,"*INFO *COMP *DIAG *STATUS *ESCAPE")=0 then call fault "NOT_MODELLED","sends a message of the type" type "with QMHSNDPM","Modelled: *INFO *COMP *DIAG *STATUS *ESCAPE."
  id=self~textArgument(g,1,7)~strip; n=self~numberArgument(g,4); if n<0 | n>32767 then call fault "NOT_MODELLED","sends a message of" n "bytes"
  data=self~textArgument(g,3,n); to=self~textArgument(g,6,10)~strip; k=self~numberArgument(g,7)
  if to=="*EXT" & type=="*ESCAPE" then call fault "NOT_MODELLED","sends an escape message to *EXT","IBM: that is not possible."
  from=self~depth; if to=="*CTLBDY" & k=1 then to="*PGMBDY"      /* a program of its own activation group */
  if to\=="*EXT" & to\=="*" & to\=="*PGMBDY" then do; if to~left(1)=="*" then call fault "NOT_MODELLED","sends to the call stack entry" to,"Modelled: *, *PGMBDY, *EXT and the name of a program."; from=self~levelOf(to); if from=0 then do; self~apiError(g,9,"CPF2479","Call stack entry not found.",to~left(10),i); return; end; end
  if to\=="*EXT" & (k<0 | k>from) then call fault "NOT_MODELLED","sends to" k "programs before this one, and there are" from
  self~noError(g,9); key=1; if to\=="*EXT" & type\=="*STATUS" & type\=="*ESCAPE" then key=self~keep(from-k,type,id,data); self~put_(self~argument(g,8),d2c(key,4))
  t=self~messageText(id,data); if type\=="*ESCAPE" then do; self~environment~print(t||"0A"x); return; end
  if id="" then call fault "NOT_MODELLED","sends an escape message without an identifier","IBM: an escape message needs one, CPF9898 for instance."
  if id~length\=7 | id~right(4)~datatype("X")=0 then call fault "NOT_MODELLED","sends the message" id", which is no identifier like CPF9898"
  self~escape(id,t,data,from-k,i)
/* ---- program message queues: each invocation has one.  The state PMQ has a word for each message, oldest first:
 * level of the invocation, key, type, identifier, program that sent it, 0 new or 1 old, data.  They go when their invocation ends.
 * A procedure of an RPG program has no invocation of its own here, so it has no queue of its own either. ---- */
::method keep private                      /* a message into the queue of invocation v -> its key */
  use arg v,type,id,data
  k=self~at("PMQK"); if k==.nil then k=0; k=k+1; self~set("PMQK",k); w=self~at("PMQ"); if w==.nil then w=""
  if id="" then id="-"; self~set("PMQ",(w v","k","type","id","self~programName",0,"c2x(data))~strip); return k
::method forget private                    /* what belongs to the invocations from v+1 on */
  use arg v
  w=self~at("PMQ"); if w==.nil then return; if w=="" then return
  t=""; do x over w~makearray(" "); if x~left(x~pos(",")-1)<=v then t=t x; end; t=t~strip; if t\==w then self~set("PMQ",t)
::method levelOf private                   /* the newest invocation of the program with that name, or 0 */
  use arg n
  n=n~strip~upper; if self~programName==n then return self~depth
  do v=self~depth-1 to 1 by -1; if self~programName(self~frame(v)[3])==n then return v; end; return 0
::method queueOf private                   /* parameters k and k+1, entry and counter -> the level, or 0 when it is not there */
  use arg g,k,what
  to=self~textArgument(g,k,10)~strip; c=self~numberArgument(g,k+1)
  if to=="*CTLBDY" & c=1 then to="*PGMBDY"; if to=="*" | to=="*PGMBDY" then v=self~depth; else do; if to~left(1)=="*" | to=="" then call fault "NOT_MODELLED",what "the call stack entry '"to"'","Modelled: *, *PGMBDY and the name of a program."; v=self~levelOf(to); end
  if v=0 then return 0; if c<0 | c>=v then return 0; return v-c
::method removeMessages private            /* QMHRMVPM: entry, counter, key, which, error code */
  use arg g,i
  if self~hostHas("QMHRMVPM",g,i) then return
  if g~items\=5 then call fault "ARGUMENT_LIST","passes" g~items "argument(s) to QMHRMVPM; 5 are modelled"
  which=self~textArgument(g,4,10)~strip; if wordpos(which,"*ALL *BYKEY *NEW *OLD")=0 then call fault "NOT_MODELLED","QMHRMVPM with" which,"Modelled: *ALL, *BYKEY, *NEW and *OLD."
  if self~textArgument(g,1,10)~strip=="*ALLINACT" then do; if which\=="*ALL" then call fault "BAD_OPERAND","QMHRMVPM with *ALLINACT and" which; self~apiFine(g,5); return; end      /* the queues of programs that have ended are gone already */
  v=self~queueOf(g,1,"QMHRMVPM for"); if v=0 then do; self~apiError(g,5,"CPF2479","Call stack entry not found.",self~textArgument(g,1,10),i); return; end
  key=c2d(self~raw(self~argument(g,3),4,"parameter 3, the key")); w=self~at("PMQ"); if w==.nil then w=""; t=""; hit=.false
  do x over w~makearray(" "); parse var x l "," k "," . "," . "," . "," old ","; gone=(l=v); if gone then select case which; when "*BYKEY" then gone=(k=key); when "*NEW" then gone=(old=0); when "*OLD" then gone=(old=1); otherwise nop; end; if gone then hit=.true; else t=t x; end
  if which=="*BYKEY" & \hit then do; self~apiError(g,5,"CPF2410","Message key not found in message queue" self~textArgument(g,1,10)~strip".",self~textArgument(g,1,10),i); return; end
  self~set("PMQ",t~strip); self~apiFine(g,5)
::method receiveMessage private            /* QMHRCVPM: receiver, its length, format, entry, counter, type, key, wait time, action, error code */
  use arg g,i
  if self~hostHas("QMHRCVPM",g,i) then return
  if g~items\=10 then call fault "ARGUMENT_LIST","passes" g~items "argument(s) to QMHRCVPM; 10 are modelled"
  n=self~numberArgument(g,2); f=self~textArgument(g,3,8)~strip; type=self~textArgument(g,6,10)~strip; act=self~textArgument(g,9,10)~strip; kraw=self~raw(self~argument(g,7),4,"parameter 7, the key")
  if f\=="RCVM0100" then call fault "NOT_MODELLED","QMHRCVPM with the format" f,"Modelled: RCVM0100."; if n<8 then call fault "BAD_OPERAND","QMHRCVPM with a receiver of" n "bytes","IBM: 8 at the least."
  if wordpos(act,"*OLD *REMOVE *SAME")=0 then call fault "BAD_OPERAND","QMHRCVPM with the action" act; if wordpos(type,"*ANY *FIRST *LAST *NEXT *PRV *COMP *DIAG *INFO")=0 then call fault "NOT_MODELLED","QMHRCVPM for messages of the type" type,"Modelled: *ANY *FIRST *LAST *NEXT *PRV *COMP *DIAG *INFO."
  key=c2d(kraw); none=(kraw=="40404040"x); if wordpos(type,"*FIRST *LAST")>0 & \none then call fault "BAD_OPERAND","QMHRCVPM:" type "takes no key"; if wordpos(type,"*NEXT *PRV")>0 & none then call fault "BAD_OPERAND","QMHRCVPM:" type "needs a key"
  v=self~queueOf(g,4,"QMHRCVPM from"); if v=0 then do; self~apiError(g,10,"CPF2479","Call stack entry not found.",self~textArgument(g,4,10),i); return; end
  w=self~at("PMQ"); if w==.nil then w=""; hit=""; there=.false
  do x over w~makearray(" ")
    parse var x l "," k "," ty "," . "," . "," old ","; if l\=v then iterate; if k=key then there=.true
    select
      when type=="*FIRST" then if hit=="" then hit=x
      when type=="*LAST" then hit=x
      when type=="*NEXT" then if hit=="" & (key=0 | kraw==toEbcdic("*TOP") | k>key) then hit=x
      when type=="*PRV" then if key=0 | k<key then hit=x
      when \none then if k=key & (type=="*ANY" | ty==type) then hit=x
      otherwise if hit=="" & old=0 & (type=="*ANY" | ty==type) then hit=x
    end
  end
  if \none & \there & key\=0 & kraw\==toEbcdic("*TOP") then do; self~apiError(g,10,"CPF2410","Message key not found in message queue" self~textArgument(g,4,10)~strip".",self~textArgument(g,4,10),i); return; end
  at=self~argument(g,1); if hit=="" then do; self~put_(at,d2c(8,4)||d2c(0,4)); self~apiFine(g,10); return; end
  parse var hit l "," k "," ty "," id "," pg "," old "," h; d=toEbcdic(h~x2c); if id=="-" then id=""
  sev=0; if ty=="*DIAG" then sev=40; r=d2c(sev,4)||toEbcdic(id~left(7)||word("01 02 04",wordpos(ty,"*COMP *DIAG *INFO")))||d2c(k,4)||copies("40"x,7)||d2c(0,4)||d2c(37,4)||d2c(d~length,4)||d2c(d~length,4)||d
  have=8+r~length; give=min(have,n); r=d2c(give,4)||d2c(have,4)||r; if give<have & give>=44 then r=r~overlay(d2c(max(0,give-48),4),41); self~put_(at,r~left(give))
  t=""; do x over w~makearray(" "); if x==hit then do; if act=="*REMOVE" then iterate; if act=="*OLD" then x=l","k","ty","word(id "-",1)","pg",1,"h; end; t=t x; end; self~set("PMQ",t~strip); self~apiFine(g,10)
::method hostHas private                   /* a host that has the program does it itself */
  use arg n,g,i
  w=self~environment~programs; if w==.nil then return .false; if w~knows(n)\==1 then return .false; self~hostProgram(n,g,i); return .true
::method messagesFor private               /* the messages of a queue that a display file names -> an array of (key, text) */
  use arg n
  n=n~strip; if n=="*" then v=self~depth; else v=self~levelOf(n); a=.array~new; w=self~at("PMQ"); if w==.nil | v=0 then return a
  do x over w~makearray(" "); parse var x l "," k "," . "," id "," . "," . "," h; if l\=v then iterate; if id=="-" then id=""; a~append(.array~of(k,self~messageText(id,h~x2c))); end; return a
::method escape private                    /* an escape message becomes an exception of invocation v; 0: the job that called the first program */
  use arg id,t,data,v,i
  f=.AsmFault~new("MESSAGE","sends the escape message" id":" t,"An escape message" id word("from to",1+(v=self~depth)) self~programName "that no monitor took.")
  f~hint=(f~hint self~jobLog)~strip; self~logged(id,t,i~address)
  if v=0 then raise syntax 93.900 array(f)          /* to the job that called the first program */
  how=self~deliver(id~right(4)~x2d,toEbcdic(id~left(3))"00"x,toEbcdic(data),i~address,f,1,v)
  if how=="" then raise syntax 93.900 array(f)
  if how\=="H" & v<self~depth then do; do while self~depth>v; back=self~pop; end; self~set("PC",back); end
/* The job log: every exception of the machine and every escape message, in the order they came, with the program and the statement
 * of its source.  It is state, so a step back takes its entry away.  The 20 newest stay. */
::method logged private
  use arg id,t,at
  e=id "in" self~programName; w=self~statementAt(at); if w\=="" then e=e", statement" w; e=e":" t~changestr("0A"x," ")
  l=self~at("LOG"); if l==.nil then l=""; a=l~makearray("0A"x); a~append(e); do while a~items>20; a~remove(a~first); a=a~makearray; end
  self~set("LOG",a~toString("L","0A"x))
::method jobLog                            /* text for a refusal: what came before it in this job, or "" */
  l=self~at("LOG"); if l==.nil then return ""; if l=="" then return ""
  t="Before it in the job, oldest first:"; do e over l~makearray("0A"x); t=t||"0A"x"    "e; end
  return t
::method statementAt private               /* the statement of the source that an instruction came from: the translators write it behind the first instruction */
  use arg at
  signal on syntax name unknown
  n=self~machine~program~lineAt(at); if n<1 then return ""
  do k=n to max(1,n-600) by -1
    l=self~machine~program~sourceLine(k); if k<n & l~pos("PEND;")>0 then return ""
    p=l~lastPos("/*"); if p=0 then iterate
    w=l~substr(p+2)~strip; if w~right(2)=="*/" then w=w~left(w~length-2)~strip
    if w~word(1)~datatype("W") then do; if w~word(1)=0 then return ""; return w; end
  end
  return ""
unknown: return ""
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
  b=.MiCpu~systemNumber(n); if b>0 then do; self~putPointer(p,4,self~system+256*(b-1)); return; end
  /* a program that is not in the source: the host can have it.  It gets a place behind the programs of the system, so that a pointer to it is a pointer like theirs */
  w=self~environment~programs
  if w\==.nil then if w~knows(n)==1 then do; self~putPointer(p,4,self~hostPointer(n)); return; end
  call fault "OBJECT_NOT_FOUND","looks for the program" n", which is not here","The machine sends MCH3401. Put its source behind this one, after /* QPRCRTPG:" n "*/."
/* ---- EXEC SQL of ILE RPG (IbmRpgSql.cls).  Arguments: the block, what the statement is, the SQLCA, then each host variable and its indicator, or an array of
 * structures for FETCH ... FOR n ROWS.  Open cursors with their rows, prepared statements and the last answer are state of the job; the database is the host's. ---- */
::method sqlServe private
  use arg g
  numeric digits 70
  at=self~argument(g,1); n=c2d(self~raw(at+34,4,"the block of MIRPGRT"),4); a=self~raw(self~argument(g,2),n,"the description of EXEC SQL")~makearray("0A"x); verb=a[1]; cur=a[2]; opt=a[3]
  parse value a[5] with ins outs many .; maps=.array~new; do k=1 to many; maps~append(a[9+k]); end; text=a[10+many]; parse value a[4] with dyn hold scroll .; parse value a[7] with rows relative .; marks=a[6]; line=a[8]
  /* ---- what the program gives ---- */
  values=.array~new; types=.array~new; k=0; do m over maps; if m~left(1)\=="I" then leave; k=k+1; x=self~sqlValue(self~argument(g,2+2*k),m); i=c2d(self~raw(self~argument(g,3+2*k),2,"an indicator")~left(2),2); if m~word(6)=="N" & i<0 then x=.nil; values~append(x); types~append(self~sqlTypeName(m)); end
  if rows=="?" then do; rows=values[1]; values=values~section(2); types=types~section(2); marks=marks~subword(2); end; if relative=="?" then do; relative=values[1]; values=values~section(2); types=types~section(2); marks=marks~subword(2); end
  if rows\=="-" then do; if rows<1 | rows>32767 then do; self~sqlTold(g,-246,"42873","The number of rows" rows "is not valid.",0,""); return; end; parse value a[9] with most size columns; rows=min(rows,most); end
  host=self~environment~sqlHost; if host==.nil then call fault "NOT_MODELLED","reaches EXEC SQL" verb "in line" line "of its source, and there is no database","The host gives one: machine~environment~sqlHost, an object with sql(text, values, info). See IbmRpgSql.cls."
  if verb=="INSERT" & rows\=="-" then do      /* n ROWS: one structure after the other; IBM: a row that fails ends it, and SQLERRD(3) says how many there are */
    to=self~argument(g,4+2*many); sum=0; do k=1 to rows
      v=.array~new; ty=.array~new; c=columns; do while c\==""; parse var c kind l digits q off c; c=c~strip("L"); x="I" kind l digits q "- a_subfield"; v~append(self~sqlValue(to+(k-1)*size+off,x)); ty~append(self~sqlTypeName(x)); end
      r=self~sqlAsk(host,verb,text,v,ty,v~items,"",line,.nil); if r["CODE"]<0 then do; self~sqlTold(g,r["CODE"],r["STATE"],r["MESSAGE"],sum,""); return; end; sum=sum+1
    end
    self~sqlTold(g,0,"00000","",sum,""); return
  end
  count=0; warn=""; given=.nil; open=.nil; if cur\=="-" then open=self~at("SQC" cur)      /* rows, place, HOLD, SCROLL */
  select case verb
    when "OPEN" then do
      if open\==.nil then do; self~sqlTold(g,-502,"24502","Cursor" cur "already open.",0,""); return; end
      if dyn\=="-" then do; text=self~at("SQP" dyn); if text==.nil then do; self~sqlTold(g,-514,"26501","Prepared statement" dyn "not found.",0,""); return; end; text=self~sqlMarked(text,values~items); marks=copies("1 ",values~items); end
      r=self~sqlAsk(host,"SELECT",text,values,types,marks,cur,line,.nil); if r["CODE"]>=0 then do; do k=1 to r["ROWS"]~items; self~set("SQR" cur k,self~sqlPacked(r["ROWS"][k])); end; self~set("SQC" cur,r["ROWS"]~items 0 hold scroll); w=self~at("SQN"); if w==.nil then w=""; if wordpos(cur,w)=0 then self~set("SQN",(w cur)~strip); if r["CODE"]=100 then do; r["CODE"]=0; r["STATE"]="00000"; end; end
      self~sqlTold(g,r["CODE"],r["STATE"],r["MESSAGE"],0,r["WARN"]); return
    end
    when "CLOSE" then do; if open==.nil then do; self~sqlTold(g,-501,"24501","Cursor" cur "not open.",0,""); return; end; self~sqlClose(cur); self~sqlTold(g,0,"00000","",0,""); return; end
    when "FETCH" then do
      if open==.nil then do; self~sqlTold(g,-501,"24501","Cursor" cur "not open.",0,""); return; end; parse var open top place . scroll; if opt\=="NEXT" & scroll\=="SCROLL" then do; self~sqlTold(g,-225,"42872","FETCH not valid; cursor" cur "not declared with SCROLL.",0,""); return; end
      select case opt; when "NEXT" then p=place+1; when "PRIOR" then p=place-1; when "FIRST" then p=1; when "LAST" then p=max(1,top); when "BEFORE" then p=0; when "AFTER" then p=top+1; when "CURRENT" then p=place; otherwise p=place+relative; end
      p=max(0,min(top+1,p)); if opt=="BEFORE" | opt=="AFTER" then do; self~set("SQC" cur,top p subword(open,3)); self~sqlTold(g,0,"00000","",0,""); return; end
      if p<1 | p>top then do; self~set("SQC" cur,top p subword(open,3)); self~sqlTold(g,100,"02000","Row not found for" cur".",0,""); return; end
      if rows\=="-" then do      /* IBM: SQLERRD(3) the number of rows, (4) the bytes of one, (5) 100 when the last row is among them */
        to=self~argument(g,4+2*many); got=min(rows,top-p+1); do k=1 to got; x=self~sqlRow(self~at("SQR" cur p+k-1),columns,size,self~memory~peek(to+(k-1)*size,size)~left(size),k); if x[2]\==.nil then do; if k>1 then got=k-1; parse value x[2] with c st ms; if k>1 then c=0; if k=1 then do; self~sqlTold(g,c,st,ms,0,""); return; end; leave; end; self~put_(to+(k-1)*size,x[1]); if x[3]\=="" then warn="1"; end
        self~set("SQC" cur,top p+got-1 subword(open,3)); self~sqlTold(g,0,"00000","",got,warn,size,100*(p+got-1=top)); return
      end
      self~set("SQC" cur,top p subword(open,3)); given=self~sqlOpened(self~at("SQR" cur p)); count=1; code=0; state="00000"; told=""
    end
    when "PREPARE" then do; if values~items=1 then text=values[1]; else text=self~sqlLiteral(text); self~set("SQP" opt,text~strip); self~sqlTold(g,0,"00000","",0,""); return; end
    when "DIAGNOSTICS" then do
      parse value self~at("SQG") with c st n last length told; if c=="" | self~at("SQG")==.nil then parse value "0 00000 0 0 0" with c st n last length told; row=.array~new
      do w over opt~makearray(" "); select case w; when "ROW_COUNT" then row~append(n); when "MESSAGE_TEXT" then row~append(told); when "MESSAGE_LENGTH" then row~append(told~length); when "RETURNED_SQLSTATE" then row~append(st); when "DB2_RETURNED_SQLCODE" then row~append(c); when "DB2_LAST_ROW" then row~append(last); when "DB2_ROW_LENGTH" then row~append(length); otherwise row~append(c\=0); end; end
      x=self~sqlGive(g,maps,ins,row); return
    end
    otherwise do
      row=.nil; if verb=="EXECUTE" then do
        if opt=="IMMEDIATE" then do; if values~items=1 then text=values[1]; else text=self~sqlLiteral(text); text=text~strip; values=.array~new; types=.array~new; marks=""; end
        else do; text=self~at("SQP" opt); if text==.nil then do; self~sqlTold(g,-514,"26501","Prepared statement" opt "not found.",0,""); return; end; text=self~sqlMarked(text,values~items); marks=copies("1 ",values~items); end; verb=text~word(1)~upper
      end
      else if cur\=="-" then do      /* WHERE CURRENT OF */
        if open==.nil then do; self~sqlTold(g,-507,"24501","Cursor" cur "not open.",0,""); return; end; parse var open top place .; if place<1 | place>top then do; self~sqlTold(g,-508,"24504","Cursor" cur "not positioned on locked row.",0,""); return; end; row=self~sqlOpened(self~at("SQR" cur place))
      end
      r=self~sqlAsk(host,verb,text,values,types,marks,cur~changestr("-",""),line,row); code=r["CODE"]; state=r["STATE"]; told=r["MESSAGE"]; count=r["COUNT"]; warn=r["WARN"]
      if verb=="COMMIT" | verb=="ROLLBACK" then if code>=0 then do w over self~sqlCursors~makearray(" "); parse value self~at("SQC" w) with . . h .; if opt\=="HOLD" & (verb=="ROLLBACK" | h\=="HOLD") then self~sqlClose(w); end
      if outs>0 & code>=0 then do
        if r["ROWS"]~items=0 then do; code=100; state="02000"; if told=="" then told="Row not found."; end
        else if r["ROWS"]~items>1 then do; code=-811; state="21000"; told="Result of SELECT more than one row."; count=0; end
        else if code\=100 then given=r["ROWS"][1]
      end
    end
  end
  if given\==.nil then do; x=self~sqlGive(g,maps,ins,given); if x~word(1)\=="0" then do; parse var x code state told; count=0; end; else warn=warn||x~subword(2); end
  self~sqlTold(g,code,state,told,count,warn)
::method sqlCursors private                /* the names of those that are open */
  w=self~at("SQN"); if w==.nil then return ""; t=""; do x over w~makearray(" "); if self~at("SQC" x)\==.nil then t=t x; end; return t~strip
::method sqlClose private
  use arg cur
  do k=1 to self~at("SQC" cur)~word(1); self~set("SQR" cur k,.nil); end; self~set("SQC" cur,.nil)
::method sqlPacked private                 /* a row as one word: - for NULL, else the bytes in hexadecimal digits behind an X */
  use arg row
  t=""; do k=1 to row~items; x=row[k]; if x==.nil then t=t||",-"; else t=t||",X"c2x(x~string); end; return t~substr(2)
::method sqlOpened private
  use arg t
  w=t~makearray(","); a=.array~new; do k=1 to w~items; if w[k]=="-" then a~append(.nil); else a~append(w[k]~substr(2)~x2c); end; return a
::method sqlMarked private                 /* ? outside of a string -> X'01' */
  use arg t,many
  o=""; q=""; n=0; do i=1 to t~length; c=t~subchar(i); if q\=="" then do; if c==q then q=""; end; else if c=="'" | c=='"' then q=c; else if c=="?" then do; c="01"x; n=n+1; end; o=o||c; end
  if n\=many then call fault "BAD_OPERAND","gives" many "value(s) to a prepared statement with" n "question mark(s)","The machine sends SQLCODE -313 for it."; return o
::method sqlLiteral private                /* PREPARE and EXECUTE IMMEDIATE with the text itself */
  use arg t
  t=t~strip; if t~left(1)=="'" & t~right(1)=="'" then return t~substr(2,t~length-2)~changestr("''","'"); return t
::method sqlTypeName private
  use arg m
  parse var m . k size digits q .; select case k
    when "C" then return "CHAR("size")"; when "V" then return "VARCHAR("||size-digits")"; when "D" then return "DATE"; when "T" then return "TIME"; when "P" then return "DECIMAL("digits","q")"; when "S" then return "NUMERIC("digits","q")"; when "F" then return word("REAL DOUBLE",1+(size=8))
    when "B" then return word("SMALLINT INTEGER",1+(size=4)); when "I","U" then return word("SMALLINT INTEGER - BIGINT",max(1,size%2)); otherwise return "TIMESTAMP"; end
::method sqlValue private                  /* the bytes of a host variable -> text */
  use arg at,m
  parse var m . k size digits q . name; d=self~raw(at,size,"the host variable :"name)
  select case k
    when "C" then return fromEbcdic(d); when "V" then do; l=c2d(d~left(digits)); if l>size-digits then call fault "BAD_OPERAND","gives :"name "with the length" l "to EXEC SQL, and it has room for" size-digits; return fromEbcdic(d~substr(digits+1,l)); end
    when "D","T","Z" then return fromEbcdic(d); when "F" then do; x=.RpgRuntime~ofFloat(d); numeric digits 17; return x+0; end
    when "I","B" then x=c2d(d,size); when "U" then x=c2d(d)
    otherwise do; h=c2x(d); if k=="S" then do; z=h~substr(2*size-1,1); w=""; do i=2 to 2*size by 2; w=w||h~subchar(i); end; end; else do; z=h~right(1); w=h~left(2*size-1); end
      if w~verify("0123456789")>0 | pos(z,"ABCDEF")=0 then do; self~escape("RPG0907","Decimal data error in :"name "of EXEC SQL.","",self~depth,.nil); return 0; end; x=w+0; if pos(z,"BD")>0 then x=-x; end
  end
  if q=0 then return x+0; s=""; if x<0 then s="-"; x=x~abs~right(max(digits,q+1),"0"); w=x~left(x~length-q)~strip("L","0"); if w=="" then w="0"; if x=0 then s=""; return s||w"."||x~right(q)
/* text -> the bytes of a host variable: (bytes, "" or SQLCODE SQLSTATE message, "" or the length before it was cut) */
::method sqlBytes private
  use arg v,k,size,digits,q,name
  none=.array~of("","-303 22001 Host variable" name "not compatible with the value.",""); v=v~string
  select case k
    when "C","V" then do; room=size; if k=="V" then room=size-digits; cut=""; if v~length>room then do; cut=v~length; v=v~left(room); end; if k=="V" then return .array~of(d2c(v~length,digits)||toEbcdic(v)~left(room,"40"x),"",cut); return .array~of(toEbcdic(v)~left(room,"40"x),"",cut); end
    when "D","T","Z" then do; kind=k; if k=="Z" then kind="S"; x=v~strip; if kind=="S" then if x~length>=19 then do; x=x~overlay("-",11)~changestr(":","."); end; if kind=="T" then x=x~changestr(":","."); x=.RpgRuntime~read(kind,.RpgRuntime~form(kind,"*ISO"),x); if x=="" then return none; return .array~of(toEbcdic(x),"",""); end
    when "F" then do; if \v~datatype("N") then return none; x=.RpgRuntime~toFloat(v,size); if x=="" then return .array~of("","-304 22003 Conversion error in assignment to host variable" name".",""); return .array~of(x,"",""); end
    otherwise nop
  end
  if \v~datatype("N") then return none; big=.array~of("","-304 22003 Conversion error in assignment to host variable" name".","")
  if k=="I" | k=="U" | k=="B" then do; x=v*10**q; x=x~trunc; if k=="U" then do; if x<0 | x>=256**size then return big; return .array~of(d2c(x,size),"",""); end; if x>=256**size%2 | x< -(256**size%2) | k=="B" & x~abs>=10**digits then return big; return .array~of(d2c(x,size),"",""); end
  x=(v*10**q)~trunc; if x~abs>=10**digits then return big; w=x~abs~right(digits,"0"); if k=="P" then return .array~of(x2c((w||word("F D",1+(x<0)))~right(2*size,"0")),"","")
  h=""; do i=1 to digits; h=h||word("F F D",1+(i=digits)*(1+(x<0)))||w~subchar(i); end; return .array~of(x2c(h),"","")
::method sqlAsk private
  use arg host,verb,text,values,types,marks,cur,line,row
  t=""; lit=""; left=text; n=0
  do m over marks~strip~makearray(" ")
    if \m~datatype("W") then iterate; p=left~pos("01"x); if p=0 then leave; part=left~left(p-1); left=left~substr(p+1); t=t||part; lit=lit||part
    do j=1 to m; n=n+1; if j>1 then do; t=t", "; lit=lit", "; end; t=t"?"; v=values[n]; if v==.nil then lit=lit"NULL"; else if wordpos(types[n]~translate(" ","(")~word(1),"DECIMAL NUMERIC SMALLINT INTEGER BIGINT REAL DOUBLE")>0 then lit=lit||v; else lit=lit"'"v~changestr("'","''")"'"; end
  end
  t=t||left; lit=lit||left; info=.directory~new; info["VERB"]=verb; info["LITERAL"]=lit~space; info["TYPES"]=types; info["LINE"]=line; info["CURSOR"]=cur; info["POSITION"]=0; info["ROW"]=.nil; if row\==.nil then do; info["ROW"]=row; info["POSITION"]=self~at("SQC" cur)~word(2); end
  a=host~sql(t~space,values,info); if a==.nil then call fault "NOT_MODELLED","the database that the host gives has no answer to" info["LITERAL"]
  r=.directory~new; r["CODE"]=0; r["STATE"]=""; r["MESSAGE"]=""; r["COUNT"]=0; r["ROWS"]=.array~new; r["WARN"]=""; do k over r~allIndexes; if a[k]\==.nil then r[k]=a[k]; end
  if \r["CODE"]~datatype("W") then call fault "BAD_OPERAND","the database of the host answers with the SQLCODE" r["CODE"]; if r["STATE"]=="" then select; when r["CODE"]=0 then r["STATE"]="00000"; when r["CODE"]=100 then r["STATE"]="02000"; when r["CODE"]>0 then r["STATE"]="01000"; otherwise r["STATE"]="58000"; end
  return r
::method sqlGive private                   /* one row into the host variables -> 0 and what to warn of, or SQLCODE SQLSTATE message */
  use arg g,maps,ins,row
  n=0; warn=""; outs=maps~items-ins; bad=""; have=row~items; if outs>have then warn="3"; else if outs<have then warn="3"
  do k=1 to min(outs,have)
    parse value maps[ins+k] with . kind size digits q null name; to=self~argument(g,2+2*(ins+k)); ind=self~argument(g,3+2*(ins+k)); v=row[k]
    if v==.nil then do; if null\=="N" then do; bad="-305 22002 Indicator variable required for" name"."; leave; end; self~put_(ind,d2c(-1,2)); n=n+1; iterate; end
    x=self~sqlBytes(v,kind,size,digits,q,name); if x[2]\=="" then do; bad=x[2]; leave; end
    self~put_(to,x[1]); cut=0; if x[3]\=="" then do; cut=min(32767,x[3]); warn=warn"1"; end; self~put_(ind,d2c(cut,2)); n=n+1
  end
  self~put_(self~argument(g,1)+42,d2c(n,4)); if bad\=="" then return bad; return 0 warn
::method sqlRow private                    /* one row into a structure of an array -> (bytes, .nil or what is wrong, cut) */
  use arg packed,columns,size,was,no
  row=self~sqlOpened(packed); d=was; cut=""; k=0
  do while columns\==""; parse var columns kind l digits q off columns; k=k+1; v=row[k]; if v==.nil then return .array~of(d,"-305 22002 Indicator variable required.",""); x=self~sqlBytes(v,kind,l,digits,q,k); if x[2]\=="" then return .array~of(d,x[2],""); if x[3]\=="" then cut="1"; d=d~overlay(x[1],off+1); columns=columns~strip("L"); end
  return .array~of(d,.nil,cut)
::method sqlTold private                   /* the SQLCA, and what GET DIAGNOSTICS asks for */
  use arg g,code,state,told,count,warn,length=0,last=0
  w=copies(" ",11); if warn~pos("1")>0 then w=w~overlay("W",2); if warn~pos("3")>0 then w=w~overlay("W",4); if w\="" then w=w~overlay("W",1); m=told~left(min(70,told~length))
  self~put_(self~argument(g,3),toEbcdic("SQLCA   ")||d2c(136,4)||d2c(code,4)||d2c(m~length,2)||toEbcdic(m)~left(70,"40"x)||copies("40"x,8)||d2c(0,8)||d2c(count,4)||d2c(length,4)||d2c(last,4)||d2c(0,4)||toEbcdic(w)||toEbcdic(state~left(5)))
  self~set("SQG",code state count last length told)
/* SORTA in one step (dev108): elements in the order of their keys, equal ones as they stood.  -> 0, or 1 when something in them needs the
 * instructions of the program itself: a byte without a value, or a number that is none.  Nothing has changed then. */
::method sortedAtOnce private
  use arg base,from,n,how                    /* how: the bytes from one element to the next, then for each key its kind, offset, bytes, and A or D */
  numeric digits 80
  parse var how stride how; if n<2 then return 0; if from<1 | n*stride>.MiCpu~slot then return 1
  base=base+(from-1)*stride; d=self~fetched(base,n*stride); if self~given~pos("0")>0 then return 1
  list=.array~new(n); keys=how~words%4
  do j=1 to n
    k=""; at=(j-1)*stride
    do q=1 to keys
      parse value how~subword(4*q-3,4) with t o l dir; x=d~substr(at+o+1,l); down=(dir=="D")
      select case t
        when "P","S" then do
          h=c2x(x); if t=="S" then do; z=h~substr(2*l-1,1); w=""; do i=2 to 2*l by 2; w=w||h~subchar(i); if i<2*l then if h~subchar(i-1)\=="F" then return 1; end; m=l; end; else do; z=h~right(1); w=h~left(2*l-1); m=2*l-1; end
          if w~verify("0123456789")>0 | z~verify("ABCDEF")>0 then return 1; if pos(z,"BD")>0 then w=-w; if down then w=-w; k=k||(w+10**m)~right(m+1,"0")
        end
        when "B","U" then do; if t=="B" then w=c2d(x,l)+256**l; else w=c2d(x); if down then w=2*256**l-w; k=k||w~right(21,"0"); end
        otherwise do; if t~left(1)=="V" then do; i=t~substr(2); w=c2d(x~left(i)); if w>l-i then return 1; x=x~substr(i+1,w)~left(l-i,"40"x); end; if down then x=x~bitXor(copies("FF"x,x~length)); k=k||c2x(x); end
      end
    end
    list[j]=k||j~right(8,"0")
  end
  list~sort; out=.mutablebuffer~new; same=.true
  do j=1 to n; k=list[j]~right(8)+0; if k\=j then same=.false; out~append(d~substr((k-1)*stride+1,stride)); end
  if \same then self~put_(base,out~string); return 0
::method raw private                       /* bytes of a template; every one must have a value */
  use arg address,n,what
  if n=0 then return ""
  d=self~fetched(address,n); if self~given~pos("0")>0 then self~uninitialised(what)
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
  names="EDIT_DIGITS EDIT_MASK DUPLICATE_KEY OBJECT_DESTROYED OBJECT_TYPE NO_SPACE SPACE_EXTENSION SPACE_MODIFICATION OBJECT_NOT_FOUND AUTOMATIC_STORAGE PARAMETER_REFERENCE ARGUMENT_LIST INVOCATION_ADDRESS TEMPLATE_VALUE TEMPLATE_LENGTH RETURN_INSTRUCTION SPACE UNMAPPED_ADDRESS POINTER_ALIGNMENT BOUNDARY_ALIGNMENT OUTSIDE_ARRAY OUTSIDE_STRING CONVERSION DECIMAL_DATA DECIMAL_POINT_ALIGNMENT LENGTH_CONFORMANCE SIZE DIVIDE_BY_ZERO POINTER_NOT_SET POINTER_TYPE OPERAND_LENGTH RETURN_POINT SCALAR_VALUE"
  k=wordpos(code,names); if k=0 then return .nil
  return word("0C04 0C05 1801 2202 2403 0605 3601 3602 2201 2C1D 0801 0802 1603 3801 3803 2C01 0601 0601 0602 0602 0603 0603 0C01 0C02 0C03 0C08 0C0A 0C0B 2401 2402 2A0A 2C02 3203",k)~x2d
::method monitors private
  use arg base=(self~at("PGM"))
  a=.array~new; do o over self~objects(base); if o~kind=7 then a~append(o); end
  return a
::method op_cpynv; use arg a,i; self~result(a[1],self~number(a[2]),i)
::method aligned private                   /* two numbers for a decimal sum or comparison: 31 digits are the most after alignment */
  use arg x,y,to=.nil
  v=self~number(x); w=self~number(y); q=0; decimal=.false; most=31                 /* 63, when one of the fields has more than 31 digits: only a program with DCL WIDE has such fields */
  do o over .array~of(x,y); if o[1]=="O" then if o[2]~type=2 | o[2]~type=3 then do; decimal=.true; q=max(q,o[2]~fraction); if o[2]~digits>31 then most=63; end; end; if to\==.nil then if to[1]=="O" then if (to[2]~type=2 | to[2]~type=3) & to[2]~digits>31 then most=63
  if decimal then do n over .array~of(v,w)
    whole=abs(n)%1; if whole>0 then if whole~length+q>most then call fault "DECIMAL_POINT_ALIGNMENT",n "needs" whole~length+q "digits when it is aligned to" q "digits behind the point;" most "are the most","The machine sends MCH1203."
  end
  return .array~of(v,w)
::method op_addn; use arg a,i; n=self~aligned(a[2],a[3],a[1]); self~result(a[1],n[1]+n[2],i)
::method op_subn; use arg a,i; n=self~aligned(a[2],a[3],a[1]); self~result(a[1],n[1]-n[2],i)
::method op_mult; use arg a,i; numeric digits 130; self~result(a[1],self~number(a[2])*self~number(a[3]),i)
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
::method places private                    /* what was found, into a binary number or an array of them; the rest of the array gets the last value */
  use arg x,list,none,i
  o=x[2]; many=1; if x[4]==.nil then many=o~elements
  p=self~place(x)[1]
  do k=1 to many
    v=none; if k<=list~items then v=list[k]
    self~put_(p+(k-1)*o~each,o~coded(v,0,.true)); if \o~holds(v,0) then if \self~option(2) then call tooBig v,o~typeText
  end
  self~conditions(i,word("4 1",1+(list~items>0)))
::method wanted private                    /* how many places the receiver can take */
  use arg x
  if x[4]==.nil then return x[2]~elements
  return 1
::method op_scan
  use arg a,i
  x=self~needed(a[2]); y=self~needed(a[3]); l=.array~new; p=0
  if y~length>x~length then call fault "LENGTH_CONFORMANCE","looks for" y~length "bytes in" x~length,"The machine sends MCH1208."
  do self~wanted(a[1]); p=x~pos(y,p+1); if p=0 then leave; l~append(p); end
  self~places(a[1],l,0,i)
::method op_verify
  use arg a,i
  x=self~needed(a[2]); y=self~needed(a[3]); l=.array~new; p=0
  do self~wanted(a[1]); if p=x~length then leave; p=x~verify(y,"N",p+1); if p=0 then leave; l~append(p); end
  self~places(a[1],l,0,i)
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
  p=self~pointer(self~place(a[2])[1],1,a[2][2]~name); self~putPointer(self~place(a[1])[1],1,self~inReach(p,p+sign*self~number(a[3])))
::method inReach private                   /* a pointer may leave the used part of a space, and not the space; checked for the spaces of objects */
  use arg from,to
  if from>=self~area then do; k=(from-self~area)%self~slot; low=self~area+k*self~slot; o=self~at("OBJ"k); most=self~slot; if o\==.nil then if o~left(1)\=="-" then most=self~largest(o)
    if to<low | to>low+most then call fault "SPACE","moves a pointer to the offset" to-low "of a space that can have" most "bytes","The machine sends MCH0601, and the pointer stays as it was."; end
  return to
::method op_setsppd
  use arg a
  p=self~place(a[2],"something with an address")[1]; self~putPointer(self~place(a[1])[1],1,self~inReach(p,p+self~number(a[3])))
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
  q=self~place(a[2]); n=min(p[2],q[2]); d=self~fetched(q[1],n); k=self~given; was=.array~new
  if p[1]//16\=q[1]//16 then if self~option(8) then do; self~put_(p[1],d,k); return; end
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
        from=self~directly(ao); t=self~tagAt(from); d=self~fetched(from,16); known=self~given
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
    if fixed\==.nil then c=fixed~subchar(j); else do; c=self~fetched(q[1]+j-1,1); if self~given\=="1" then self~uninitialised(a[2][2]~name); end
    k=c2d(c); if a[3][2]~kind=3 & k>=table[2] then call fault "UNDEFINED_RESULT","translates X'"c2x(c)"' with a constant table of" table[2] "bytes","IBM calls the character that comes out unpredictable."
    d=self~fetched(table[1]+k,1); if self~given\=="1" then self~uninitialised("the table" a[3][2]~name "at place" k+1)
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
  if address>=self~area then do; k=(address-self~area)%self~slot; self~alive(k,what); return .AsmRegion~new(self~area+k*self~slot,self~slot,"rw","a space"); end
  g=self~memory~regionAt(address); if g==.nil then call fault "UNMAPPED_ADDRESS",what "points to" self~machine~where(address)", where no space is","The machine sends MCH0601."
  return g
::method op_setsppfp
  use arg a
  p=self~place(a[2])[1]
  if self~tagAt(p)=4 then do
    k=self~systemObject(a[2],""); if self~at("OBJ"k)~word(5)=0 then call fault "NO_SPACE","asks for the space of" self~objectName(self~at("OBJ"k))", which has none","The machine sends MCH0605."
    self~putPointer(self~place(a[1])[1],1,self~area+k*self~slot); return
  end
  v=self~pointer(self~place(a[2])[1],1,a[2][2]~name); self~putPointer(self~place(a[1])[1],1,v)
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
  if x>=self~area | y>=self~area then same=((x-self~area)%self~slot=(y-self~area)%self~slot & x>=self~area & y>=self~area); else same=(self~memory~regionAt(x)==self~memory~regionAt(y) & self~memory~regionAt(x)\==.nil)
  if \same then g=7; else g=1*(x>y)+2*(x<y)+4*(x=y)
  self~conditions(i,g)
::method op_cmpspad; use arg a,i; self~spaces2(self~place(a[1],"something with an address")[1],self~place(a[2],"something with an address")[1],i)
::method op_cmppspad
  use arg a,i
  if self~option(9) then do                    /* OVRPGATR 6, 2: a pointer that is not set is no error here */
    none=(self~tagAt(self~place(a[1])[1])=0); if a[2][2]~kind=2 then nor=(self~tagAt(self~place(a[2])[1])=0); else nor=.false
    if none | nor then do; if none & nor then self~conditions(i,4); else do
      if i~rep[2]~items>0 then do t over i~rep[2]; if wordpos(t[1],"4 7 12 15")=0 then call fault "UNDEFINED_RESULT","asks high or low, and one of the two pointers is not set","IBM: then only equal and unequal are defined."; end
      self~conditions(i,7); end; return; end
  end
  x=self~pointer(self~place(a[1])[1],1,a[1][2]~name); y=self~place(a[2],"something with an address")[1]; if a[2][2]~kind=2 then y=self~pointer(y,1,a[2][2]~name)
  self~spaces2(x,y,i)
::method nibble private
  use arg a,from,to
  p=self~place(a[1]); t=c2x(self~needed(a[2])~left(1)); d=c2x(self~needed(a[1])~left(1)); self~put_(p[1],x2c(d~overlay(t~subchar(from),to)))
::method op_cpyhexnn; use arg a; self~nibble(a,2,2)
::method op_cpyhexnz; use arg a; self~nibble(a,2,1)
::method op_cpyhexzn; use arg a; self~nibble(a,1,2)
::method op_cpyhexzz; use arg a; self~nibble(a,1,1)
/* ---- dev15: numbers in and out of text, arrays, and system objects: spaces and independent indexes ---- */
::method given private                     /* which bytes of the last transfer are known */
  expose given
  return given
::method fetched private                   /* bytes of the storage; a space of a system object ends where the machine says */
  expose given
  use arg a,n
  if a<self~area then do; d=self~memory~read(a,n); given=self~memory~known; return d; end
  self~within(a,n); r=self~seen(a,n); given=r~substr(n+1)
  return r~left(n)
::method seen private                      /* the same without a check.  A space that the machine initialised has its first value wherever nothing was written */
  use arg a,n
  r=self~memory~peek(a,n); if a<self~area then return r
  if r~pos("0",n+1)=0 then return r
  o=self~at("OBJ"||(a-self~area)%self~slot); if o==.nil then return r
  if o~left(1)=="-" then return r; if \self~filled(o) then return r
  b=.mutablebuffer~new(r); p=a-a//256
  do while p<a+n
    if self~untouched(p) then do; from=max(p,a); m=min(p+256,a+n)-from; b~overlay(copies(o~word(6)~x2c,m),from-a+1); b~overlay(copies("1",m),from-a+1+n); end
    p=p+256
  end
  return b~string
::method untouched private                 /* was nothing written yet in these 256 bytes? */
  use arg p
  return self~memory~peek(p,256)~pos("1",257)=0
::method filled private                    /* does the machine give the space its first value? */
  use arg o
  return o~word(3)~x2b~subchar(14)=="0"
::method largest private                   /* how long the space can become; 16 bytes in front of the slot's end are the machine's */
  use arg o
  if o~word(3)~x2b~subchar(2)=="0" then return o~word(5)
  b=o~word(7)~x2b; if b~subchar(1)=="1" | b~subchar(4)=="1" then return self~slot-512
  return self~slot-32
::method alive private                     /* the record of an object that is there */
  use arg k,what
  o=self~at("OBJ"k); if o==.nil then call fault "UNMAPPED_ADDRESS",what "points into no space","The machine sends MCH0601."
  if o~left(1)=="-" then call fault "OBJECT_DESTROYED",what "leads to the" self~objectName(o)", which was destroyed","The machine sends MCH3402."
  return o
::method within private                    /* an access in the space of a system object; k given: it is written */
  use arg a,n,k=.nil
  no=(a-self~area)%self~slot; at=(a-self~area)//self~slot; o=self~alive(no,"an address")
  if at+n>o~word(5) then do
    if o~word(3)~x2b~subchar(15)=="0" | at+n>self~largest(o) then call fault "SPACE","uses" n "byte(s) at the offset" at "of the" self~objectName(o)", which has" o~word(5),"The machine sends MCH0601. MODS makes a space of variable length longer."
    size=at+n; size=min(self~largest(o),size+(-size)//4096+4096*(size//4096>0)); o=self~resized(no,o,size)       /* it extends itself, here to whole pages of 4096 */
  end
  if k==.nil | \self~filled(o) then return
  if k=="" then k=copies("1",n)
  p=a-a//256
  do while p<a+n
    from=max(p,a); m=min(p+256,a+n)-from; part=k~substr(from-a+1,m)
    if part~pos("1")=0 then if self~untouched(p) | m=256 then call fault "UNINITIALISED","copies" m "bytes that were never given a value into the" self~objectName(o),"A space has a first value everywhere, and what the machine would put there instead is not defined."
    if self~untouched(p) then if m<256 | part~pos("0")>0 then self~memory~write(p,copies(o~word(6)~x2c,256))
    p=p+256
  end
::method resized private
  use arg k,o,size
  o=o~subword(1,4) size o~subword(6); self~set("OBJ"k,o)
  return o
::method emptied private                   /* the space from this offset on has nothing written in it any more */
  use arg k,from,o
  base=self~area+k*self~slot; a=base+from
  do p over self~memory~pagesInUse
    if p+256<=a | p>=base+self~slot then iterate
    if self~untouched(p) then iterate
    if p>=a then self~memory~write(p,copies("00"x,256),copies("0",256))
    else do; m=p+256-a; if self~filled(o) then self~memory~write(a,copies(o~word(6)~x2c,m)); else self~memory~write(a,copies("00"x,m),copies("0",m)); end
    do q=max(a,p) to p+255 by 16; if self~tagAt(q-q//16)\=0 then self~machine~memoryNamed("TAG")~write(q%16,"00"x); end
  end
::method objectName private                /* a record -> space WORK, index NAMES */
  use arg o
  if o~left(1)=="-" then o=o~substr(2)
  return word("space index",1+(o~left(2)=="0E")) fromEbcdic(x2c(o~word(2)))~strip
::method objectText private                /* the address of an object, or in it -> the space WORK */
  use arg a
  o=self~at("OBJ"||(a-self~area)%self~slot); if o==.nil then return "nothing"
  if o~left(1)=="-" then return "the destroyed" self~objectName(o)
  return "the" self~objectName(o)
::method systemObject private              /* a system pointer -> the number of its object, when it is one of that type */
  use arg x,type
  v=self~pointer(self~place(x)[1],4,x[2]~name)
  if v<self~area then call fault "OBJECT_TYPE","uses" x[2]~name", and it points to a program","The machine sends MCH3603."
  k=(v-self~area)%self~slot; o=self~alive(k,"the pointer" x[2]~name)
  if type\=="" & o~left(2)\==type then call fault "OBJECT_TYPE","uses" x[2]~name", and it points to the" self~objectName(o),"The machine sends MCH3603."
  return k
::method spacePointer private              /* the address in an operand that is a space pointer */
  use arg x
  return self~pointer(self~place(x)[1],1,x[2]~name)
::method created private                   /* CRTS, CRTINX: a template -> the record of a new object */
  use arg a,type
  p=self~place(a[1])[1]; if p//16\=0 then call fault "POINTER_ALIGNMENT","the pointer" a[1][2]~name "does not lie on a multiple of 16","The machine sends MCH0602."
  t=self~spacePointer(a[2]); if t//16\=0 then call fault "BOUNDARY_ALIGNMENT","the template at" self~machine~where(t) "does not lie on a multiple of 16","The machine sends MCH0602. Declare it with BDRY(16)."
  d=self~raw(t+8,56,"the creation template"); b=x2b(c2x(d~substr(33,4))); index=(type=="0E")
  sub=c2x(d~subchar(2)); if \index & sub\=="EF" then call fault "TEMPLATE_VALUE","creates a space with the subtype X'"sub"'","The machine sends MCH5601. The subtype of a space is X'EF'."
  if b~subchar(3)=="1" | b~subchar(4)=="1" then call fault "NOT_MODELLED","creates an object in" word("a_library an_access_group",1+(b~subchar(3)=="0"))~translate(" ","_"),"There are no libraries here; the bits 2 and 3 of the creation options are 0."
  if b~subchar(8)=="1" | \index & (b~subchar(7)=="1" | b~subchar(13)=="1") then call fault "NOT_MODELLED","gives the object an owner or an authority","Users and authorities are not modelled."
  if \index & b~substr(16,2)=="10" then call fault "TEMPLATE_VALUE","gives a space the protection level 10","The machine sends MCH5601."
  if \index & b~substr(16,2)\=="00" then call fault "NOT_MODELLED","protects a space from the program itself","The protection level 00 is modelled."
  zero="5-6 9-12 19-21 23-32"; if index then zero="5-7 9-13 15-20 23-32"
  do z over zero~makearray(" "); parse var z f "-" l; if b~substr(f,l-f+1)~pos("1")>0 then call fault "TEMPLATE_VALUE","sets reserved bits in the creation options X'"c2x(d~substr(33,4))"'","The machine sends MCH5601."; end
  if b~subchar(15)=="1" & b~subchar(2)=="0" & \index then call fault "TEMPLATE_VALUE","lets a space of fixed length extend itself","The machine sends MCH5601."
  if d~substr(53,4)\=="00000000"x then call fault "NOT_MODELLED","has an extension of the template","The offset at 60 is 0."
  size=c2d(d~substr(41,4),4); o=type||sub c2x(d~substr(3,30)) c2x(d~substr(33,4)) c2x(d~substr(37,4)) size c2x(d~subchar(45)) c2x(d~substr(46,4))
  if size<0 | size>self~largest(o~subword(1,2) "40000000" o~subword(4)) then call fault "TEMPLATE_VALUE","creates a space of" size "bytes","The machine sends MCH5601. A space has at most 16 MB less 32 bytes, or less 512 with that alignment."
  if size=0 then if \index & b~subchar(2)=="0" then call fault "TEMPLATE_VALUE","creates a space of fixed length with 0 bytes","The machine sends MCH5601."
  if size=0 & c2x(d~subchar(46))~x2b~left(1)=="1" then call fault "TEMPLATE_VALUE","aligns a space of 0 bytes","The machine sends MCH5601."
  return .array~of(o,p,t)
::method enrolled private                  /* the new object gets a number, and its system pointer */
  use arg o,p
  k=self~at("OBJS"); if k==.nil then k=0
  if k>65535 then call fault "NOT_MODELLED","creates more than 65536 objects"
  self~putPointer(p,4,self~area+k*self~slot); self~set("OBJS",k+1); self~set("OBJ"k,o)
  return k
::method op_crts; use arg a; x=self~created(a,"19"); self~enrolled(x[1],x[2])
::method op_dess; use arg a; k=self~systemObject(a[1],"19"); self~set("OBJ"k,"-"self~at("OBJ"k))
::method op_mods
  use arg a
  k=self~systemObject(a[1],""); o=self~at("OBJ"k); base=self~area+k*self~slot; x=a[2]
  if x[1]=="I" then form=.false; else form=(x[2]~type=4)
  if \form then do
    if x[1]=="O" then if x[2]~type\=0 & x[2]~type\=10 then call fault "BAD_OPERAND","MODS takes a binary size or a template of 28 bytes, and" x[2]~name "is" x[2]~typeText
    if o~word(3)~x2b~subchar(2)=="0" then call fault "SPACE_EXTENSION","changes the size of the" self~objectName(o)", which has a fixed length","The machine sends MCH5401. A template with both changes can do it."
    self~measured(k,o,self~number(x)); return
  end
  p=self~place(x); if p[2]<28 then call fault "BAD_OPERAND","MODS takes a template of 28 bytes, and" x[2]~name "has" p[2]
  t=self~raw(p[1],28,"the template of MODS"); s=x2b(c2x(t~left(4))); n=x2b(c2x(t~substr(5,4))); b=o~word(3)~x2b; again=(s~subchar(6)=="1")
  if s~substr(8,3)~pos("1")>0 then call fault "NOT_MODELLED","makes a second space, or changes the protection of one","The bits 7 to 9 of the selection are 0."
  if s~substr(13)~pos("1")>0 then call fault "SPACE_MODIFICATION","sets reserved bits of the selection X'"c2x(t~left(4))"'","The machine sends MCH5402."
  if s~subchar(4)=="1" then call fault "SPACE_MODIFICATION","changes the alignment of a space that exists","The machine sends MCH5402."
  if s~subchar(2)=="1" & s~subchar(1)=="0" & b~subchar(2)=="0" then call fault "SPACE_EXTENSION","changes the size of the" self~objectName(o)", which has a fixed length","The machine sends MCH5401. The change of the length attribute belongs to it."
  if s~subchar(1)=="1" then b=b~overlay(n~subchar(2),2)
  if s~subchar(5)=="1" then b=b~overlay(n~subchar(3),14)
  if s~subchar(7)=="1" then b=b~overlay(n~subchar(4),15)
  if b~subchar(15)=="1" & b~subchar(2)=="0" then call fault "SPACE_MODIFICATION","lets a space of fixed length extend itself","The machine sends MCH5402."
  size=o~word(5); if s~subchar(2)=="1" then size=c2d(t~substr(13,4),4)
  if size=0 & b~subchar(2)=="0" & o~left(2)=="19" then call fault "SPACE_MODIFICATION","gives a space the fixed length 0","The machine sends MCH5402."
  first=o~word(6); if s~subchar(3)=="1" then first=c2x(t~subchar(17))
  if \again & o~word(5)>0 & (first\==o~word(6) & self~filled(o) | b~subchar(14)\==o~word(3)~x2b~subchar(14)) then call fault "NOT_MODELLED","changes the first value for what is added later, and leaves what is there","Modelled together with the reinitialisation of the whole space, bit 5 of the selection."
  new=o~subword(1,2) b2x(b) o~word(4) o~word(5) first o~subword(7)
  if again then self~emptied(k,0,new)
  self~set("OBJ"k,new); self~measured(k,new,size)
::method measured private                  /* a space gets another size */
  use arg k,o,size
  most=self~largest(o); if o~word(3)~x2b~subchar(2)=="0" then most=self~largest(o~subword(1,2) "40000000" o~subword(4))
  if size<0 | size>most then call fault "SPACE_EXTENSION","gives the" self~objectName(o) "a size of" size "bytes; it can have" most,"The machine sends MCH5401."
  if size=o~word(5) then return
  if size<o~word(5) then self~emptied(k,size,o)
  self~resized(k,o,size)
::method materialised private              /* a template: how many bytes the program provides stands in it, and stays */
  use arg t,d,aligned=.true
  if aligned & t//16\=0 then call fault "BOUNDARY_ALIGNMENT","the template at" self~machine~where(t) "does not lie on a multiple of 16","The machine sends MCH0602. Declare it with BDRY(16)."
  n=c2d(self~raw(t,4,"the length of the template"),4); if n<8 then call fault "TEMPLATE_LENGTH","provides" n "bytes; 8 are the least","The machine sends MCH5603."
  self~put_(t+4,(d2c(8+d~length,4)d)~left(min(n-4,4+d~length)))
::method attributes private                /* the bytes 8 to 63 of a creation template, from the record of an object */
  use arg o
  return x2c(o~word(1)o~word(2)o~word(3)o~word(4))d2c(o~word(5),4)x2c(o~word(6)o~word(7))copies("00"x,7)
::method op_mats
  use arg a
  k=self~systemObject(a[2],"19"); o=self~at("OBJ"k)
  self~materialised(self~spacePointer(a[1]),self~attributes(o)||copies("00"x,48)d2c(self~largest(o),4))
::method op_matptr
  use arg a
  x=self~place(a[2])[1]; t=self~tagAt(x); r=self~spacePointer(a[1]); none=copies("00"x,32)
  if t=0 then call fault "POINTER_NOT_SET","materialises" a[2][2]~name", which is no pointer","The machine sends MCH3601."
  v=self~pointer(x,t,a[2][2]~name)
  select case t
    when 4 then self~materialised(r,"01"x||none||self~identified(v,a[2][2]~name)"FF10"x||"8000"x,.false)
    when 1 then do
      if v<self~area then call fault "NOT_MODELLED","materialises a space pointer into the storage of the program","The object that has that storage on the machine is the process control space; only spaces that the program created can be named here."
      k=(v-self~area)//self~slot; self~materialised(r,"02"x||none||self~identified(v,a[2][2]~name)d2c(k,4)"8000"x||"00"x||d2c(k,8),.false)
    end
    when 2 then self~materialised(r,"04"x||none||self~identified(v-v//self~stride+self~stream,a[2][2]~name)d2c(self~numberOf(v),4),.false)
    otherwise call fault "NOT_MODELLED","materialises an invocation pointer"
  end
::method identified private                /* type, subtype and name of the object at an address: 32 bytes */
  use arg v,name
  if v>=self~area then do; o=self~alive((v-self~area)%self~slot,"the pointer" name); return x2c(o~word(1)o~word(2)); end
  return "0201"x||toEbcdic(self~programName(self~program(v,name)))~left(30,"40"x)
::method op_setspfp                        /* a system pointer to the object that has the space, or the instruction */
  use arg a
  x=self~place(a[2])[1]; t=self~tagAt(x); if t=0 then t=1; v=self~pointer(x,t,a[2][2]~name)
  select
    when t=4 then to=v
    when t=2 then to=v-v//self~stride+self~stream
    when t=1 & v>=self~area then do; to=v-(v-self~area)//self~slot; self~alive((v-self~area)%self~slot,a[2][2]~name); end
    otherwise call fault "NOT_MODELLED","asks for the object that has the storage of the program","On the machine that is the process control space."
  end
  self~putPointer(self~place(a[1])[1],4,to)
/* An index: OBJn has its attributes, ORDn the order of its entries (6 digits for each), Xn.m the entry m: bytes, and the tags of pointers in it */
::method op_crtinx
  use arg a
  x=self~created(a,"0E"); d=self~raw(x[3]+96,5,"the index attributes"); b=x2b(c2x(d~left(1))); n=c2d(d~substr(2,2)); key=c2d(d~substr(4,2)); varies=(b~subchar(1)=="1")
  if b~subchar(8)=="1" then call fault "NOT_MODELLED","creates an index with the longer template"
  if \varies & (n<1 | n>2000) then call fault "TEMPLATE_VALUE","creates an index with entries of" n "bytes; 1 to 2000 are possible","The machine sends MCH5601."
  if b~subchar(3)=="1" then if key<1 | key>2000 | \varies & key>n then call fault "TEMPLATE_VALUE","creates an index with a key of" key "bytes","The machine sends MCH5601."
  if varies & b~subchar(4)=="1" then call fault "TEMPLATE_VALUE","creates an index with pointers in entries of variable length","The machine sends MCH5601. IBM: pointers need entries of fixed length."
  if varies then n=0; if b~subchar(3)=="0" then key=0
  k=self~enrolled(x[1] b2x(b~overlay("1",6)) n key 0 0 0,x[2]); self~set("ORD"k,"")
::method op_desinx
  use arg a
  k=self~systemObject(a[1],"0E"); self~set("OBJ"k,"-"self~at("OBJ"k)); l=self~at("ORD"k); self~set("ORD"k,.nil)
  do j=1 to l~length by 6; self~set("X"k"."l~substr(j,6),.nil); end
::method op_matinxat
  use arg a
  k=self~systemObject(a[2],"0E"); o=self~at("OBJ"k)
  self~materialised(self~spacePointer(a[1]),self~attributes(o)||copies("00"x,32)x2c(o~word(8))d2c(o~word(9),2)d2c(o~word(10),2)d2c(o~word(11),4)d2c(o~word(12),4)d2c(o~word(13),4))
  self~set("OBJ"k,o~subword(1,12) 0)
::method entry private                     /* the bytes of the entry at a place of the order */
  use arg k,l,j
  return x2c(self~at("X"k"."l~substr(6*j-5,6))~word(1))
::method bound private                     /* the first place whose entry does not come before the argument; after: that comes behind it */
  use arg k,l,arg,after
  low=1; high=l~length%6+1; n=arg~length
  do while low<high
    m=(low+high)%2; e=self~entry(k,l,m); if e~length>n then e=e~left(n)
    if after then less=(e<<=arg); else less=(e<<arg)
    if less then low=m+1; else high=m
  end
  return low
::method options private                   /* rule, argument length, argument offset, occurrence count */
  use arg t,insert=.false                     /* what the rule does not look at need not have a value */
  r=c2d(self~raw(t,2,"the option list, the rule")); n=c2d(self~raw(t+6,2,"the option list, the count"),2); l=0; o=0
  if \insert & r\=6 & r\=7 then do; l=c2d(self~raw(t+2,2,"the option list, the argument length")); if r=8 then o=c2d(self~raw(t+4,2,"the option list, the argument offset"),2); end
  if n<0 | n>4095 then call fault "TEMPLATE_VALUE","gives the occurrence count" n"; 4095 is the most","The machine sends MCH5601."
  return .array~of(r,l,o,n)
::method op_insinxen
  expose tags
  use arg a
  k=self~systemObject(a[1],"0E"); at=self~spacePointer(a[2]); t=self~spacePointer(a[3]); x=self~options(t,.true); rule=x[1]
  o=self~at("OBJ"k); b=o~word(8)~x2b; varies=(b~subchar(1)=="1"); pointers=(b~subchar(4)=="1"); key=o~word(10); done=0
  if rule<1 | rule>3 then call fault "TEMPLATE_VALUE","inserts with the rule" rule"; 1 to 3 are possible","The machine sends MCH5601."
  if (rule=1)\=(key=0) then call fault "TEMPLATE_VALUE","inserts with the rule" rule "into an index" word("with without",1+(key=0)) "keys","The machine sends MCH5601. Rule 1 is for an index without keys, 2 and 3 for one with keys."
  do j=1 to x[4]
    f=self~raw(t+10+4*(j-1),4,"the entry" j "of the option list"); n=c2d(f~left(2)); at=at+c2d(f~right(2),2)
    if \varies then if n\=o~word(9) then call fault "UNDEFINED_RESULT","inserts an entry of" n "bytes into an index whose entries have" o~word(9),"IBM's text wants the length of every entry in the option list, and does not say what another one does."
    if n<1 | n>2000 | n<key then call fault "TEMPLATE_VALUE","inserts an entry of" n "bytes","The machine sends MCH5601."
    if pointers & at//16\=0 then call fault "BOUNDARY_ALIGNMENT","inserts an entry that does not lie on a multiple of 16","The machine sends MCH0602."
    d=self~raw(at,n,"the entry" j); g=""; if pointers then do q=0 to n-1 by 16; g=g||self~tagAt(at+q); end
    l=self~at("ORD"k); what=d; if key>0 then what=d~left(key)
    p=self~bound(k,l,what,.false); same=.false
    if p<=l~length%6 then do; e=self~entry(k,l,p); if key>0 then e=e~left(key); same=(e==what); end
    if same & rule\=2 then do; if done>0 then self~put_(t+8,d2c(done,2)); call fault "DUPLICATE_KEY","inserts the entry" j", and its" word("argument key",1+(key>0)) "is already in the" self~objectName(o),"The machine sends MCH2401."; end
    v=c2x(d); if g~strip("B","0")\=="" then v=v g
    if same then self~set("X"k"."l~substr(6*p-5,6),v)
    else do
      new=right(o~word(11)+1,6,"0"); if new>999998 then call fault "NOT_MODELLED","inserts more than 999998 entries into one index"
      self~set("X"k"."new,v); self~set("ORD"k,l~left(6*p-6)||new||l~substr(6*p-5))
      long=o~word(9); if varies then long=max(long,n); o=o~subword(1,8) long o~word(10) o~word(11)+1 o~subword(12); self~set("OBJ"k,o)
    end
    done=done+1
  end
  self~put_(t+8,d2c(done,2))
::method selected private                  /* the places of the entries that an option list asks for, the nearest first */
  use arg k,o,x,from
  l=self~at("ORD"k); c=l~length%6; r=x[1]; n=x[2]; if r<1 | r>8 then call fault "TEMPLATE_VALUE","searches with the rule" r"; 1 to 8 are possible","The machine sends MCH5601."
  if r<6 | r=8 then do
    if n<1 | n>2000 | o~word(8)~x2b~subchar(1)=="0" & n>o~word(9) then call fault "TEMPLATE_VALUE","searches with an argument of" n "bytes","The machine sends MCH5601."
    if o~word(8)~x2b~subchar(4)=="1" then if from//16\=0 | r=8 & x[3]//16\=0 then call fault "BOUNDARY_ALIGNMENT","searches with an argument that does not lie on a multiple of 16","The machine sends MCH0602."
    arg=self~raw(from,n,"the search argument"); if r=8 then to=self~raw(from+x[3],n,"the second search argument")
  end
  select case r
    when 1 then do; f=self~bound(k,l,arg,.false); e=self~bound(k,l,arg,.true)-1; s=1; end
    when 2 then do; f=self~bound(k,l,arg,.true); e=c; s=1; end
    when 3 then do; f=self~bound(k,l,arg,.false)-1; e=1; s=-1; end
    when 4 then do; f=self~bound(k,l,arg,.false); e=c; s=1; end
    when 5 then do; f=self~bound(k,l,arg,.true)-1; e=1; s=-1; end
    when 6 then do; f=1; e=c; s=1; end
    when 7 then do; f=c; e=1; s=-1; end
    otherwise do; f=self~bound(k,l,arg,.false); e=self~bound(k,l,to,.true)-1; s=1; end
  end
  out=.array~new; do j=f to e by s for x[4]; out~append(j); end
  return out
::method returned private                  /* entries into the receiver, their lengths and offsets into the option list */
  expose tags
  use arg k,o,list,to,t
  l=self~at("ORD"k); pointers=(o~word(8)~x2b~subchar(4)=="1"); at=to; gap=0; out=""
  if pointers & to\==.nil then if to//16\=0 then call fault "BOUNDARY_ALIGNMENT","gets entries with pointers at a place that is not a multiple of 16","The machine sends MCH0602."
  do j over list
    e=self~at("X"k"."l~substr(6*j-5,6)); d=x2c(e~word(1)); g=e~word(2)
    if to\==.nil then do
      at=at+gap; self~put_(at,d); do q=1 to g~length; if g~subchar(q)\=="0" then tags~write(at%16+q-1,d2c(g~subchar(q))); end
      out=out||d2c(d~length,2)d2c(gap,2); gap=d~length; if pointers then gap=gap+(-gap)//16+16*(gap//16>0)
    end
  end
  self~put_(t+8,d2c(list~items,2)||out)
::method op_fndinxen
  use arg a
  k=self~systemObject(a[2],"0E"); o=self~at("OBJ"k); t=self~spacePointer(a[3]); x=self~options(t); from=0; if x[1]\=6 & x[1]\=7 then from=self~spacePointer(a[4])
  list=self~selected(k,o,x,from); self~returned(k,o,list,self~spacePointer(a[1]),t)
  if list~items>0 then self~set("OBJ"k,o~subword(1,12) o~word(13)+list~items)
::method op_rmvinxen
  use arg a
  k=self~systemObject(a[2],"0E"); o=self~at("OBJ"k); t=self~spacePointer(a[3]); x=self~options(t); from=0; if x[1]\=6 & x[1]\=7 then from=self~spacePointer(a[4])
  list=self~selected(k,o,x,from); to=.nil; if a[1]\==.nil then to=self~spacePointer(a[1])
  self~returned(k,o,list,to,t); if list~items=0 then return
  l=self~at("ORD"k); low=min(list[1],list[list~items]); n=list~items
  do j=low to low+n-1; self~set("X"k"."l~substr(6*j-5,6),.nil); end
  self~set("ORD"k,l~delstr(6*low-5,6*n)); self~set("OBJ"k,o~subword(1,11) o~word(12)+n o~word(13))
/* numbers and text */
::method op_edit                           /* a number into text, as a mask says */
  use arg a
  p=self~place(a[1]); m=self~needed(a[3]); x=a[2]; out=""; mark=0; on=.false; fill="40"x; floats=.array~of("",""); lead=0; seen=""; float=0; before=""
  if m~length>256 then call fault "EDIT_MASK","has a mask of" m~length "bytes; 256 are the most","The machine sends MCH1205."
  if x[1]=="I" then do; v=x[2]; d=abs(v)~right(5,"0"); sign="F"; if v<0 then sign="D"; end
  else if x[2]~type=0 | x[2]~type=10 then do; v=self~number(x); d=abs(v)~right(word("5 10",x[2]~length%2),"0"); sign="F"; if v<0 then sign="D"; end
  else do
    r=self~needed(x); o=x[2]; h=c2x(r)
    if o~digits//2=0 then do; if o~type=3 then r=x2c("0"h~substr(2)); end       /* IBM: the first half byte of an even number is not looked at */
    v=o~decoded(r); if v=="" then if self~option(1) then do; r=o~forgiven(r); v=o~decoded(r); end
    if v=="" then call fault "DECIMAL_DATA",o~name "holds X'"h"', which is no" o~typeText "number","The machine sends MCH1202."
    h=c2x(r); if o~type=3 then do; sign=h~right(1); d=h~left(h~length-1)~right(o~digits); end
    else do; sign=h~substr(h~length-1,1); d=""; do i=2 to h~length by 2; d=d||h~subchar(i); end; end
  end
  minus=(pos(sign,"BD")>0); eos="AE"x; i=1; if m~left(1)<<"40"x then do; eos=m~left(1); i=2; end
  used=0
  do while i<=m~length
    c=c2x(m~subchar(i)); i=i+1
    if wordpos(c,"AA AB AC AD AF B0 B1 B2 B3")=0 then call fault "EDIT_MASK","has X'"c"' at place" i-1 "of the mask, which is no control character","The machine sends MCH1205."
    /* what may stand before what, IBM's figure 1 */
    if wordpos(c,"B0 B1 B2")>0 & seen~pos("U")>0 | c=="B1" & seen\=="" then call fault "EDIT_MASK","has X'"c"' at place" i-1 "of the mask, where it cannot stand any more","The machine sends MCH1205. B1 comes before B0 and B2; B0, B1 and B2 come before AA to AD and B3."
    if c=="AF" | c=="B0" | c=="B1" | c=="B3" then do
      if c=="B1" then do; fill=m~substr(i,1); i=i+1; end
      strings=.array~new
      do word("2 1 2 1",wordpos(c,"AF B0 B1 B3")); e=m~pos(eos,i); if e=0 then call fault "EDIT_MASK","has a string that begins at place" i "of the mask and has no end","The machine sends MCH1205. X'"c2x(eos)"' ends a string."; strings~append(m~substr(i,e-i)); i=e+1; end
      t=strings[1]
      select case c
        when "AF" then out=out||strings[1+minus]
        when "B0" then do; seen=seen"C"; if on then out=out||t; else out=out||copies(fill,t~length); end
        when "B1" then do; seen=seen"F"; before=strings[1+minus]; need=max(strings[1]~length,strings[2]~length)
          if need>0 then if m~substr(i,need)\==copies("B2"x,need) then call fault "LENGTH_CONFORMANCE","has no room in the mask for a floating string of" need "byte(s): so many B2 stand behind it","The machine sends MCH1208."
          out=out||copies(fill,need); i=i+need; end
        otherwise do; seen=seen"U"; if \on then do; out=laid(out,before); on=.true; end; out=out||t; end
      end
      iterate
    end
    used=used+1; if used>d~length then call fault "EDIT_DIGITS","has more places for digits in the mask than the number has:" d~length,"The machine sends MCH1204."
    n=d~subchar(used)
    if c=="B2" then do; seen=seen"C"; if \on & n==0 then do; out=out||fill; iterate; end; end; else seen=seen"U"
    if \on then do; out=laid(out,before); on=.true; end
    z="F"; if minus & c\=="AA" & c\=="B2" then z="D"
    if c=="AC" & minus | c=="AD" & \minus then z=sign
    out=out||x2c(z||n)
  end
  if used<d~length then call fault "EDIT_DIGITS","has" used "place(s) for digits in the mask, and the number has" d~length,"The machine sends MCH1204."
  if out~length\=p[2] then call fault "LENGTH_CONFORMANCE","makes" out~length "character(s), and" a[1][2]~name "has" p[2],"The machine sends MCH1208."
  self~put_(p[1],out)
::method op_cvtefn                         /* text into a number: $-1,234.50 */
  use arg a,i
  t=self~needed(a[2]); m="5B6B4B"x; if a[3]\==.nil then do; m=self~needed(a[3]); if m~length\=3 then call fault "BAD_OPERAND","CVTEFN takes a mask of 3 characters: currency, comma, point"; end
  s=t~strip("L","40"x); n=0
  if s~left(1)==m~left(1) then s=s~substr(2)~strip("L","40"x)
  sign=""; if s~left(1)=="4E"x | s~left(1)=="60"x then do; sign=s~left(1); s=s~substr(2)~strip("L","40"x); end
  else if s~right(1)=="4E"x | s~right(1)=="60"x then do; sign=s~right(1); s=s~left(s~length-1); end
  whole=s; part=""; p=s~pos(m~subchar(3)); if p>0 then do; whole=s~left(p-1); part=s~substr(p+1); end
  digits=xrange("F0"x,"F9"x); good=(whole\=="" | part\=="") & part~verify(digits)=0
  if good & whole~pos(m~subchar(2))>0 then do
    g=whole~makearray(m~subchar(2)); good=(whole~right(1)\==m~subchar(2) & g[1]~length>=1 & g[1]~length<=3)
    do j=2 to g~items; if g[j]~length\=3 then good=.false; end
    whole=whole~changestr(m~subchar(2),"")
  end
  if good then good=(whole~verify(digits)=0 & (whole||part)~length<=63)
  if \good then call fault "CONVERSION","reads '"fromEbcdic(t)"', which is no number in this form","The machine sends MCH1201. Blanks stand only before the first digit, and commas between groups of three."
  whole=whole~translate("0123456789",digits); part=part~translate("0123456789",digits); v=(whole"."part"0")~format; if sign=="60"x then v=-v
  self~result(a[1],v,i)
::method op_search
  use arg a,i
  o=a[2][2]; f=self~needed(a[3]); at=self~number(a[4]); l=.array~new; n=self~wanted(a[1])
  if at<1 | at>o~length then call fault "SCALAR_VALUE","compares from place" at "of elements that have" o~length "byte(s)","The machine sends MCH5003."
  if at-1+f~length>o~length then call fault "LENGTH_CONFORMANCE","looks for" f~length "byte(s) from place" at "of elements that have" o~length,"The machine sends MCH1208."
  from=self~place(a[2])[1]
  do j=0 to o~elements-1
    d=self~fetched(from+j*o~each+at-1,f~length); k=self~given
    if d==f & k~pos("0")=0 then do; l~append(o~first+j); if l~items=n then leave; end
    else if k~pos("0")>0 then do; do q=1 to f~length; if k~subchar(q)=="1" & d~subchar(q)\==f~subchar(q) then iterate j; end; self~uninitialised(o~name"("o~first+j")"); end
  end
  self~places(a[1],l,o~first-1,i)
::method op_cai; use arg a,i; self~result(a[1],self~number(a[2])+(self~number(a[3])-1)*self~number(a[4]),i)
::method op_tstbum
  use arg a,i
  x=self~pad(a[1]); m=self~pad(a[2]); x=bitand(x,m); g=1; if x=="00"x then g=4; else if x==m then g=2
  self~conditions(i,g)
::method op_cmpsw
  use arg a,i
  p=self~place(a[1]); q=self~place(a[2]); x=self~needed(a[1]); y=self~needed(a[2]); w=self~needed(a[3])
  if p[2]\=q[2] | w~length\=p[2] then call fault "UNDEFINED_RESULT","compares and swaps operands of" p[2]"," q[2] "and" w~length "bytes","IBM: they must have the same length; it is not detected, and the result is undefined."
  if wordpos(p[2],"1 2 4 8")=0 then call fault "OPERAND_LENGTH","compares and swaps" p[2] "bytes; 1, 2, 4 or 8 are possible"
  if q[1]//q[2]\=0 then call fault "UNDEFINED_RESULT","swaps" a[2][2]~name", which does not lie on a multiple of" q[2],"IBM: it is not detected, and the result is undefined. Declare it with BDRY("q[2]")."
  if x==y then self~put_(q[1],w); else self~put_(p[1],y)
  self~conditions(i,word("1 4",1+(x==y)))
::method op_ovrpgatr                       /* it did its work when the program was made */
::method op_setallen
  use arg a
  o=a[1][2]; n=self~number(a[2]); if n<0 | n>o~elements then call fault "SCALAR_VALUE","sets the length" n "for the list" o~name", which has" o~elements,"The machine sends MCH5003."
  self~set(self~own("LEN",o~number),n)
::method op_modasa                         /* the automatic storage of this invocation grows or shrinks at its end */
  use arg a
  n=self~number(a[2]); more=self~at("MORE"); end=self~at("AUTO")+self~frameSize(self~at("PGM"))+more
  if n>0 then do
    n=n+(-n)//16+16*(n//16>0); if end+n>self~at("PGM")-self~at("PGM")+self~stride then call fault "AUTOMATIC_STORAGE","needs" n "more bytes of automatic storage, and there are" self~stride-end,"The machine sends MCH4429."
    self~memory~write(end,copies("00"x,n),copies("0",n)); do q=end to end+n-1 by 16; if self~tagAt(q)\=0 then self~machine~memoryNamed("TAG")~write(q%16,"00"x); end
    self~set("MORE",more+n); if a[1]\==.nil then self~putPointer(self~place(a[1])[1],1,end); return
  end
  if n=0 then do; if a[1]\==.nil then call fault "UNDEFINED_RESULT","asks for the address of 0 bytes","IBM: the value is unpredictable. Write * for the pointer."; return; end
  n=-((-n)+n//16+16*(n//16<0)); if more+n<0 then call fault "SCALAR_VALUE","takes" (-n) "bytes away from the automatic storage, and" more "were added","The machine sends MCH5003."
  self~set("MORE",more+n); if a[1]\==.nil then self~putPointer(self~place(a[1])[1],1,end+n)
::method op_end                            /* what PEND makes: reached, it returns like RTX * */
  self~finish
::method op_rtx
  use arg a
  if a[1]\==.nil then do; v=self~number(a[1]); if v\=0 then call fault "RETURN_POINT","returns to point" v "of a return list, and the caller gave none","The machine sends MCH4402. RTX * returns to the instruction after the call."; end
  self~finish

/* ---------- one object of the table ---------- */
::class MiObject public
::constant module_version "0.1-dev108"
::constant module_lastChanged "2027-01-02"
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
  f=c2d(r~left(1)); kind=f; type=c2d(r~subchar(2)); length=c2d(r~subchar(11)||r~substr(3,2)); digits=c2d(r~subchar(5)); fraction=c2d(r~subchar(6)); based=c2d(r~subchar(7))
  base=c2d(r~substr(9,2)); place=c2d(r~substr(13,4),4); elements=c2d(r~substr(17,4)); each=c2d(r~substr(21,4)); first=c2d(r~substr(25,4),4); name=r~substr(33)~strip("T")~strip("T","00"x)
::method plain class                       /* a scalar without a place, from type and length word */
  use arg type,n
  if wordpos(type,"0 10")>0 then do; if n\=2 & n\=4 then return .nil; size=n; d=0; f=0; end
  else if wordpos(type,"2 3")>0 then do
    d=n//256; f=n%256; if d<1 | d>63 | f>d then return .nil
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
  v=(n/10**fraction)
  if s=="D" | s=="B" then v=-v
  return v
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
::routine laid private                     /* the floating string right before what comes next */
  use arg out,t
  if t=="" then return out
  return out~left(out~length-t~length)t
::routine strip2 private
  use arg t
  return t~strip("L",",")~strip
::routine condWord private                /* the word for a group, as this instruction calls it */
  use arg g,f
  n=g; if g>8 then n=word("1 2 4 7",wordpos(g,"9 10 12 15"))
  k=wordpos(n,"1 2 4 7"); s=f~sizes; a=""
  do c over word("HI,POS,ZC,MXD LO,NEG,NTZNTC,IGN,ONES EQ,ZER,ZNTC,DFR,SGN,DQ UNOR,NAN,NTZC,UNEQ",k)~makearray(","); if a=="" | s~hasItem(c) then a=c; if s~hasItem(c) then leave; end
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
::constant module_version "0.1-dev109"
::constant module_lastChanged "2027-01-02"
::constant pointers 9437184                /* 900000: the pointers to the arguments */
::constant arguments 9502720               /* 910000: and the arguments, 4096 bytes each */
::attribute workstation                    /* an object of the host with exchange(file, format, operation, out) -> answer, or .nil; it is not frozen with the job */
::attribute graphics                       /* an object of the host with signature(name) and call(name, values) for GDDM, or .nil; it is not frozen with the job */
::attribute dumps get                      /* DUMP of RPG: the program and the statement, for each one that was asked for.  The pages of IBM's formatted dump are not made */
::attribute clock                          /* an object of the host with now -> "YYYYMMDDhhmmss", the date and time of the system, or .nil; it is not frozen with the job */
::method clockNow                         /* YYYYMMDDhhmmss */
  expose clock
  if clock==.nil then call fault "NOT_MODELLED","the time of the system: this machine has no clock","The host gives one: machine~environment~clock, an object whose method now returns YYYYMMDDhhmmss."
  t=clock~now
  if \t~datatype("W") | t~length\=14 then call fault "BAD_OPERAND","the clock of the host gives '"t"', which is no YYYYMMDDhhmmss"
  return t
::method systemTime                        /* for TIME of RPG: hhmmss mmddyyyy, then hhmmss mmddyy.  The date is in the job's format here: month, day, year */
  expose clock
  t=self~clockNow
  d=t~substr(1,8); h=t~substr(9,6); md=d~substr(5,4)
  return h||md||d~left(4)||h||md||d~substr(3,2)
::attribute sqlHost                        /* an object of the host with sql(text, values, info) for EXEC SQL (IbmRpgSql.cls), or .nil; it is not frozen with the job */
::attribute commander                      /* an object of the host with command(text) for commands that are not modelled here, or .nil; it is not frozen with the job */
::attribute programs                       /* an object of the host with knows(name) and call(name, parameters) for programs that are not in the source, or .nil; it is not frozen with the job */
::method init
  expose workstation graphics commander programs clock dumps sqlHost
  use arg input=""
  workstation=.nil; graphics=.nil; commander=.nil; programs=.nil; clock=.nil; sqlHost=.nil; dumps=.array~new
  self~init:super("the job that calls the program",0,x2d("7FFF0000"),input)
/* Without a workstation the screen is text: what a format shows is a line of the output, and an answer is a line of the input:
 *   SCREEN CUSTSCR CUSTFMT NAME=[Smith] IN40          ENTER; NAME=Jones; QTY=5        F3        *END                */
::method reply                             /* the answer to DSPLY: the next line of the input */
  return self~takeLine~strip("T")
::method scripted
  use arg file,format,operation,out
  if operation\=="READ" then do
    t="SCREEN" file format; do n over out~allIndexes~sort; if n=="SUBFILE" then iterate; if n~left(2)=="IN" & n~length=4 & n~right(2)~datatype("W") then t=t n; else t=t n"=["out[n]~strip("T")"]"; end
    self~print(t||"0A"x)
    rows=out["SUBFILE"]                            /* the records of a subfile: a line for each, in the order of their numbers */
    if rows\==.nil then do
      order=.array~new; do r over rows~allIndexes; order~append(r~right(5,"0")); end
      do r over order~sort; r=r~trunc; d=rows[r]; t="  SFL" r; do n over d~allIndexes~sort; if n~left(2)=="IN" & n~length=4 & n~right(2)~datatype("W") then t=t n; else t=t n"=["d[n]~strip("T")"]"; end; self~print(t||"0A"x); end
    end
  end
  a=.directory~new; if operation=="WRITE" then return a
  l=self~takeLine~strip; if l~upper=="*END" then do; a["END"]=1; return a; end
  parse var l aid ";" rest; a["AID"]=aid~strip~upper; if a["AID"]=="" then a["AID"]="ENTER"
  do while rest\==""
    parse var rest p ";" rest; if p~strip=="" then iterate
    parse var p n "=" v; n=n~strip~upper; if p~pos("=")=0 | n=="" then call fault "BAD_OPERAND","'"p~strip"' in an answer of the workstation is no NAME=value","An answer is a line of the input: ENTER; NAME=Jones; QTY=5   or a key alone: F3   or *END.  A field of record 2 of a subfile: 2:QTY=5."
    if n~pos(":")>0 then do                        /* a record of the subfile that was typed into */
      parse var n r ":" n; r=r~strip; n=n~strip; if \r~datatype("W") | n=="" then call fault "BAD_OPERAND","'"p~strip"' in an answer of the workstation is no NUMBER:NAME=value"
      if a["CHANGED"]==.nil then a["CHANGED"]=.directory~new; r=r~trunc; if a["CHANGED"][r]==.nil then a["CHANGED"][r]=.directory~new
      a["CHANGED"][r][n]=v~strip("L"); iterate
    end
    a[n]=v~strip("L")
  end
  return a
::method exitAdvice
  return "RTX *"
/* The host calls the first program once more, in the same job.  Static storage stays as it is, and so do the files, the subfiles and the
 * rest of the state of the job; automatic storage is new, as for every invocation.  An RPG program that returned with LR off goes on with
 * its fields; one that ended with LR on begins anew.  The arguments are where they were: the host can change them before. */
::method again
  use arg program
  cpu=self~cpu; k=0
  cpu~reset(program~entry,0,self~returnAddress)
  do s over program~segments; if s~name=="the parameters" then k=s~size%16; end
  do i=0 to k-1; cpu~putFirst(self~pointers+16*i,1,self~arguments+4096*i); end
  cpu~set("GIVEN",k)
  cpu~startAutomatic
::method prepare
  use arg program
  cpu=self~cpu; m=self~memory; parts=1; do s over program~segments; if s~base<.MiCpu~pco then parts=max(parts,1+s~base%.MiCpu~stride); end
  cpu~machine~memoryNamed("TAG")~map(0,(.MiCpu~stride%16)*parts,"rw","the tags of pointers")
  do s over program~segments; if s~base=.MiCpu~area then cpu~machine~memoryNamed("TAG")~map(s~base%16,s~size%16,"rw","the tags of pointers in spaces"); end
  do s over program~segments; if s~base=.MiCpu~pco | s~base=.MiCpu~sept then cpu~machine~memoryNamed("TAG")~map(s~base%16,s~size%16,"rw","the tags of the system's pointers"); end
  cpu~reset(program~entry,0,self~returnAddress)
  k=0
  do s over program~segments; if s~name=="the parameters" then k=s~size%16; end
  do i=0 to k-1; cpu~putFirst(self~pointers+16*i,1,self~arguments+4096*i); end
  cpu~set("GIVEN",k)
  files=""; n=0; ids=.directory~new              /* physical files that were made before the run */
  do l over program~source; p=l~pos("/* MIFILE:"); if p=0 then iterate; parse value l~substr(p+10) with q len keys u over sel map link .; if link=="*/" then link=""; if link\=="" then do; parse var link two "|" link; link=ids[two]"|"link; end
    if over=="*/" | over=="" then do; files=files q":"len":"n":"keys":"u; ids[q]=n; n=n+1; end
    else files=files q":"len":"ids[over]":"keys":"u":"sel":"map":"link; end      /* a logical file: the records are those of the physical one */
  if n>0 then do; cpu~set("FILES",files~strip); cpu~set("DBS",n); end
  screens=""; do l over program~source; p=l~pos("/* MIDSPF:"); if p=0 then iterate; t=l~substr(p+10)~strip; screens=screens||t~left(t~length-2)~strip||"0A"x; end; if screens\=="" then cpu~set("DSPFS",screens)
  do x over program~functions; cpu~putFirst(x[2],x[3],m~loadRaw(x[2]+8,8)~left(8)~c2d); end       /* INIT of pointers */
  cpu~startAutomatic

/* ---------- the compiler: the source of QPRCRTPG ---------- */
::class MiAssembler public
::constant module_version "0.1-dev108"
::constant module_lastChanged "2027-01-02"
::constant static 4194304                  /* 400000: the storage of a program, 4 MB */
::constant constants 2097152               /* 200000: its constants, 2 MB */
::method init
  expose cpu set
  use arg cpu
  set=cpu~instructionSet
::method assemble                          /* one program, or several: each ends with PEND, and each after the first has its name in a QPRCRTPG comment */
  expose program line names automatic objects process outside
  use arg text
  if text~isA(.array) then lines=text
  else lines=text~changestr("0D"x,"")~makearray
  program=.AsmProgram~new; program~source=lines; line=0; outside=program~outside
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
  automatic=.false; objects=.false; process=.false; line=0
  do k=1 to parts~items; self~compile(lines,parts[k],flags[k],k); end
  if automatic | parts~items>1 then program~segments~append(.AsmSegment~new(.MiCpu~automatic,.MiCpu~stride-.MiCpu~automatic,"rw","the automatic storage","","",""))
  if objects then program~segments~append(.AsmSegment~new(.MiCpu~area,65536*.MiCpu~slot,"rw","the spaces of system objects","","",""))
  if process then do                           /* the process communication object, and the table of entry points it leads to */
    program~segments~append(.AsmSegment~new(.MiCpu~pco,80,"r","the process communication object",copies("00"x,8)d2c(.MiCpu~sept,8)copies("00"x,64),copies("1",16)copies("0",64),""))
    d=.mutablebuffer~new(copies("00"x,103040)); k=.mutablebuffer~new(copies("0",103040)); program~functions~append(.array~of("PCO",.MiCpu~pco,1))
    do j=1 to .MiCpu~systemPrograms~items; e=.MiCpu~systemPrograms[j]~word(2); if e=0 then iterate
      a=16*(e-1); d~overlay(d2c(.MiCpu~system+256*(j-1),8),a+9); k~overlay(copies("1",16),a+1); program~functions~append(.array~of("SEPT" e,.MiCpu~sept+a,4)); end
    program~segments~append(.AsmSegment~new(.MiCpu~sept,103040,"r","the system entry point table",d~string,k~string,""))
  end
  return program
refused:
  f=faultFrom(condition("O"))
  if f~line=0 then f~line=line
  if line>0 then f~source=lines[line]~strip
  raise syntax 93.900 array(f)
::method compile private
  expose entries flags current monitors written table byName stream program line place labels waiting arguments fixed pointers final here laterBased entryAt names origin prefix autoPlace nextConstant outerList least automatic real overriding mapped directly processPointer
  use arg lines,statements,flags,part
  origin=(part-1)*.MiCpu~stride; prefix=""; suffix=""; if part>1 then do; prefix=names[part]":"; suffix=" of" names[part]; end
  mapped=.nil; directly=0; processPointer=.nil; overriding=0; autoPlace=0; nextConstant=origin+self~constants; outerList=0; least=0
  self~wide=0; table=.array~new; byName=.directory~new; place=origin+self~static; labels=.array~new; waiting=.array~new; arguments=0; pointers=.array~new; laterBased=.array~new; entryAt=.nil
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
  if \ended then call fault "BAD_DIRECTIVE","the program does not end with PEND;","The last statement of a Machine Interface program is PEND."
  if written=0 then call fault "NO_CODE","there is no instruction in this program"
  do l over laterBased; line=l[1]; l[2]~base=self~find(l[3])~number; if self~find(l[3])~kind\=2 then call fault "BAD_OPERAND",l[2]~name "is based on" l[3]", which is no pointer"; end
  do e over entries; line=e[1]; l=self~find(e[3]); if l~kind\=6 then call fault "BAD_OPERAND",e[3] "is no operand list"; e[2]~base=l~number; end
  do o over table; if o~waits then do; line=o~line; call fault "BAD_OPERAND",o~name~changestr("$P.","") "is declared with PARM, and no parameter list names it","DCL OL LIST (" || o~name~changestr("$P.","") || ") PARM EXT; for the caller of the program, PARM INT; for a routine inside."; end; end
  /* =+2 and =-1: the instruction that is meant gets a label that nobody sees */
  real=.array~new; at=.array~new                /* OVRPGATR is no instruction that is counted */
  entry=.nil                                   /* and ENTRY before it is the entry to what follows */
  do c over code; at~append(real~items+1); if entry\==.nil then do; c[4]=entry; entry=.nil; end; if c[2]~upper~word(1)=="OVRPGATR" then do; line=c[1]; overriding=1; if c[3]~items>0 then call fault "BAD_LABEL","OVRPGATR has a label before it, and IBM's text says that it may not be branched to","Put it before the label."; if c[4]\==.nil then do; entry=c[4]; c[4]=.nil; end; end; else real~append(c); end
  do k=1 to code~items
    t=code[k][2]; line=code[k][1]; q=""
    do j=1 to t~length-2
      c=t~subchar(j); if q\=="" then do; if c==q then q=""; iterate; end; if c=="'" | c=='"' then do; q=c; iterate; end
      if c\=="=" | pos(t~subchar(j+1),"+-")=0 | j=1 then iterate
      if pos(t~subchar(j-1)," (,")=0 then iterate
      n=""; do m=j+2 to t~length; if t~subchar(m)~datatype("W") then n=n||t~subchar(m); else leave; end
      if n=="" then iterate
      to=at[k]+(t~subchar(j+1)n)
      if to<1 | to>real~items then call fault "BAD_LABEL","="t~subchar(j+1)n "leads out of the program","A relative target counts instructions from this one."
      if byName["$="to]==.nil then do; o=.MiDeclared~new; o~number=table~items+1; o~kind=4; o~name="$="to; o~line=line; table~append(o); byName["$="to]=o; real[to][3]~append(o); end
    end
  end
  /* two rounds: the second knows every place */
  do round=1 to 2
    final=(round=2); here=origin+.MiCpu~stream+4; stream=.mutablebuffer~new; called=.false
    current=0
    do c over code
      special=(c[2]~upper~word(1)=="OVRPGATR"); if \special then current=current+1; line=c[1]; do o over c[3]; o~place=here; end; if c[4]\==.nil then c[4]~place=here
      /* the mark of an instruction that control can reach from elsewhere: a label, an entry, the way back from CALLI */
      if special then marked=.false; else do; marked=(c[3]~items>0)|(c[4]\==.nil)|called; called=(c[2]~word(1)~translate(" ","(")~word(1)~upper=="CALLI"); end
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
    line=p[1]~line; if p[2]=4 then do; n=self~partOf(p[3]); if n=0 then if .MiCpu~systemNumber(p[3])>0 then n=4095+.MiCpu~systemNumber(p[3])
      if n=0 then n=4095+.MiCpu~systemPrograms~items+self~outsideNumber(p[3])      /* not in the source: its name is kept, for a host that has it */
      p[1]~start=2147483648+n; iterate; end
    o=self~find(p[3]); if p[2]=2 then do; if o~kind\=4 then call fault "BAD_OPERAND",p[3] "is no label"; end; else if o~kind>3 | o~based=1 | o~based=2 then call fault "BAD_OPERAND",p[3] "has no storage of its own"
    p[1]~start=o~number
  end
  line=0; autoSize=autoPlace+(-autoPlace)//16+16*(autoPlace//16>0)
  t=stream~string; if part>127 then call fault "DOES_NOT_FIT","the source has more than 127 programs"
  if t~length+4>.MiCpu~table-.MiCpu~stream then call fault "DOES_NOT_FIT","the instruction stream of the program has" t~length+4 "bytes;" .MiCpu~table-.MiCpu~stream "are the most here"
  if (table~items+2)*.MiCpu~record>self~constants-.MiCpu~table then call fault "DOES_NOT_FIT","the program has" table~items "objects;" (self~constants-.MiCpu~table)%.MiCpu~record-2 "are the most here","Every variable, constant, label and work field of the program is an object."
  program~segments~append(.AsmSegment~new(origin+.MiCpu~stream,t~length+4,"rx","the instruction stream"suffix,d2c(t~length+4,4)t,copies("1",t~length+4),""))
  t="00"x||d2c(flags)||d2c(outerList,2)||d2c(autoSize,4)||d2c(start,4)||d2c(arguments,2)||d2c(least,2)||d2c(overriding)||copies("00"x,15)||names[part]~left(30,"00"x)~left(48,"00"x); do o over table; t=t||o~coded; end; t=t||copies("00"x,.MiCpu~record)
  program~segments~append(.AsmSegment~new(origin+.MiCpu~table,t~length,"r","the object table"suffix,t,copies("1",t~length),""))
  self~storage(origin+self~constants,"r","the constants"suffix,.true)
  self~storage(origin+self~static,"rw","the storage of the program"suffix,.false)
  if autoSize>0 then do
    if autoSize>.MiCpu~imageRoom then call fault "DOES_NOT_FIT","the program needs" autoSize "bytes of automatic storage;" .MiCpu~imageRoom "are the most here"
    from=origin+.MiCpu~image; d=.mutablebuffer~new(copies("00"x,autoSize)); k=.mutablebuffer~new(copies(word("0 1",1+flags%64//2),autoSize)); automatic=.true
    do x over fixed; if x[1]>=from & x[1]<from+.MiCpu~imageRoom then do; d~overlay(x[2],x[1]-from+1); k~overlay(copies("1",x[2]~length),x[1]-from+1); end; end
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
::method outsideNumber private             /* a program that is in no source here and is no program of the system: its number among such programs.  Its pointer is a pointer behind those of the system */
  expose outside
  use arg name
  do k=1 to outside~items; if outside[k]==name then return k; end
  outside~append(name); return outside~items
::method partOf private                    /* the number of a program in this source, or 0 */
  expose names
  use arg name
  do k=1 to names~items; if names[k]==name then return k; end
  return 0
::method storage private                   /* what has a fixed place, with its first values */
  expose fixed program pointers table place flags
  use arg from,perm,name,constant
  room=self~static-self~constants; if \constant then room=.MiCpu~image-self~static
  top=from; if constant then do o over table; if o~kind=6 then top=max(top,o~place+max(2,2*o~elements)); end
  do o over table; if o~based=0 & (o~kind=1 | o~kind=2 | o~kind=3) & (o~kind=3)=constant & o~place>=from & o~place<from+room then top=max(top,o~place+max(o~length,o~elements*o~each)); end
  if top=from then return
  if top-from>room then call fault "DOES_NOT_FIT","the program needs" top-from "bytes of" word("storage constants",1+constant)";" room "are the most here"
  top=top+(-(top-from))//16+16*((top-from)//16>0)
  d=.mutablebuffer~new(copies("00"x,top-from)); k=.mutablebuffer~new(copies(word("0 1",1+(flags%32//2=1 & \constant)),top-from))
  do x over fixed
    if x[1]<from | x[1]>=from+room then iterate
    d~overlay(x[2],x[1]-from+1); k~overlay(copies("1",x[2]~length),x[1]-from+1)
  end
  do p over pointers; if p[1]~based\=3 & p[1]~place>=from & p[1]~place<from+room then do; d~overlay(copies("00"x,8)d2c(self~addressOf(p[1],p[3]),8),p[1]~place-from+1); k~overlay(copies("1",16),p[1]~place-from+1); end; end
  program~segments~append(.AsmSegment~new(from,top-from,perm,name,d~string,k~string,""))
::method addressOf private
  expose line objects
  use arg p,name
  if name=="$PCO" then return .MiCpu~pco
  if p~type=4 then do; k=self~partOf(name); if k=0 then do; k=.MiCpu~systemNumber(name); if k>0 & wordpos(name,"QUSCRTUS QUSPTRUS")>0 then objects=.true; if k=0 then k=.MiCpu~systemPrograms~items+self~outsideNumber(name); return .MiCpu~system+256*(k-1); end; return (k-1)*.MiCpu~stride+.MiCpu~stream; end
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
::attribute wide private
::method declare private
  expose arguments pointers laterBased fixed table byName line origin autoPlace mapped directly processPointer process
  use arg t
  parse var t what rest
  what=what~upper; rest=rest~strip
  /* NAME, NAME (dimension), or NAME(dimension) */
  p=1; do while p<=rest~length; c=rest~subchar(p); if c==" " | c=="(" then leave; p=p+1; end
  name=rest~left(p-1); rest=rest~substr(p)~strip; dimension=""
  if what="DD" | wordpos(what,"SPCPTR INSPTR SYSPTR PTR")>0 then if rest~left(1)="(" then do; parse var rest "(" dimension ")" rest; end
  if what="EXCM" then do; self~monitor(name,rest); return; end
  if what="WIDE" & name=="" then do; self~wide=1; return; end      /* this machine's own word: decimals of up to 63 digits, as compiled ILE programs have them.  IBM's manual gives the programs of this instruction set 31 */
  kind=wordpos(what,"DD SPCPTR INSPTR PTR CON OL SYSPTR SPC")
  if kind=0 then call fault "NOT_MODELLED","declares" what,"Modelled: DD, SPCPTR, INSPTR, SYSPTR, PTR, CON, SPC, OL, EXCM."
  if name=="" then call fault "BAD_DIRECTIVE","DCL" what "needs a name"
  if what="OL" then do; self~list(name,rest); return; end
  if name=="*" then name="$"table~items+1
  o=self~add(name,word("1 2 2 2 3 6 2 8",kind)); o~type=0; o~length=2; typed=.false; unsigned=.false; init=.nil; base=""; over=""; pos=1; own=.false; auto=.false; parm=.false; scalarParm=.false; boundary=1; step=0; direct=.false; placed=.false; job=.false
  if o~kind=8 then do; o~length=1; typed=.true; end
  if o~kind=2 then do; o~type=wordpos(what,"SPCPTR INSPTR - SYSPTR"); o~length=16; boundary=16; typed=.true; end
  o~elements=1; o~first=1
  if dimension\="" then do
    parse var dimension lo ":" hi; if hi="" then do; hi=lo; lo=1; end
    if \lo~datatype("W") | \hi~datatype("W") then call fault "BAD_DIRECTIVE","'"dimension"' is not a size of an array"
    if hi<lo then call fault "BAD_DIRECTIVE","'"dimension"' is not a size of an array"
    o~first=lo~trunc; o~elements=hi-lo+1; o~array=.true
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
      when k="POS" then do; if \v~datatype("W") then call fault "BAD_DIRECTIVE","POS needs a number"; pos=v; placed=.true; end
      when k="AEO" then do; if \v~datatype("W") then call fault "BAD_DIRECTIVE","AEO needs a number"; step=v; end
      when k="BDRY" then do; if wordpos(v,"1 2 4 8 16")=0 then call fault "BAD_DIRECTIVE","BDRY can be 1, 2, 4, 8 or 16"; boundary=max(boundary,v); end
      when k="PARM" & o~kind=2 then parm=.true
      when k="PARM" & o~kind=1 then scalarParm=.true
      when k="AUTO" then auto=.true
      when wordpos(k,"STAT INT")>0 then own=.true
      when k="DIR" & o~kind<3 then direct=.true
      when k="BASPCO" & o~kind\=3 then job=.true
      when wordpos(k,"BASPCO EXT PARM DIR")>0 then call fault "NOT_MODELLED","declares" name "with" k
      otherwise call fault "BAD_DIRECTIVE","'"a"' is not known in a declaration"
    end
  end
  if unsigned then do; if o~type\=0 | o~kind=2 then call fault "BAD_DIRECTIVE","only BIN can be UNSGND"; o~type=10; end
  o~each=max(step,o~length)
  size=o~elements*o~each
  if job then do                               /* based on the process communication object: behind a pointer that nobody sees */
    if processPointer==.nil then do; h=.MiDeclared~new; h~number=table~items+1; h~kind=2; h~type=1; h~length=16; h~each=16; h~name="$PCO"; h~line=line; h~place=self~settle(16,16); table~append(h); byName["$PCO"]=h; processPointer=h; pointers~append(.array~of(h,1,"$PCO")); process=.true; end
    base="$PCO"
  end
  if o~kind=8 then do; if base=="" | base=="*" then call fault "NOT_MODELLED","declares the space" name "without a pointer","DCL SPC" name "BAS(POINTER);"; if init\==.nil | over\=="" | auto | parm then call fault "BAD_DIRECTIVE","a space has BAS or BASPCO, and nothing else"; end
  if direct then do                            /* DIR: behind the one before, in the last space that was declared */
    if mapped==.nil then call fault "BAD_DIRECTIVE",name "is declared with DIR, and no space stands before it","DCL SPC NAME BAS(POINTER);"
    if base\=="" | over\=="" | auto then call fault "BAD_DIRECTIVE",name "has DIR and another place"
    if init\==.nil then call fault "BAD_DIRECTIVE",name "has no storage of its own that could be filled by INIT"
    if placed then directly=pos-1; if o~kind=2 & \placed then directly=directly+(-directly)//16+16*(directly//16>0)
    base=mapped~late; pos=directly+1; directly=directly+size
  end
  select
    when o~kind=3 then do; o~place=self~constantPlace(o~length); if init==.nil then call fault "BAD_DIRECTIVE","the constant" name "needs INIT"; end
    when parm then do; o~place=-1; o~based=0; o~waits=.true; end
    when scalarParm then do               /* a scalar parameter is the argument's storage: it lies behind a pointer that nobody sees */
      h=.MiDeclared~new; h~number=table~items+1; h~kind=2; h~type=1; h~length=16; h~each=16; h~name="$P."name; h~line=line; h~place=-1; h~waits=.true; table~append(h); byName["$P."name]=h
      o~based=1; o~base=h~number; o~place=0
    end
    when over\=="" then do
      d=byName[over]; if d==.nil then call fault "UNDEFINED_LABEL",name "lies over" over", which is not declared yet"
      if d~kind>2 & d~kind\=8 then call fault "BAD_OPERAND",name "lies over" over", which has no storage"
      reach=size-o~each+o~length                 /* with AEO the last element ends with its own length, not with the distance to a next one */
      if pos<1 | (pos-1+reach>d~elements*d~each & d~kind\=8) then call fault "OUTSIDE_STRING",name "needs" reach "bytes from place" pos "of" over", which has" d~elements*d~each
      o~place=d~place+pos-1; o~based=d~based; o~base=d~base; if d~late\==.nil then do; o~late=d~late; laterBased~append(.array~of(line,o,d~late)); end
    end
    when base=="*" then do; o~based=2; o~place=pos-1; end
    when base\=="" then do; o~based=1; o~place=pos-1; o~late=base; laterBased~append(.array~of(line,o,base)); end
    when auto then do; o~based=3; autoPlace=autoPlace+(-autoPlace)//boundary+boundary*(autoPlace//boundary>0); o~place=autoPlace; autoPlace=autoPlace+size; end
    otherwise o~place=self~settle(size,boundary)
  end
  if o~kind=8 then do; mapped=o; directly=0; end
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
  n=fromEbcdic(x[2])~strip; if n~left(5)=="PROC:" then return n      /* a procedure of the host: its name is as it is written, open is not OPEN */
  return n~upper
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
      if v<1 | v>32767 & (self~wide\==1 | v>16773108) then call fault "BAD_DIRECTIVE","a string has 1 to 32767 bytes, not" v; o~type=4; o~length=v
    end
    otherwise do
      parse var v d "," f; if f="" then f=0
      if \d~datatype("W") | \f~datatype("W") then call fault "BAD_DIRECTIVE",k"("v") needs digits, and digits behind the point"
      if d<1 | d>31+32*(self~wide==1) | f<0 | f>d then call fault "BAD_DIRECTIVE",k"("v"): 1 to" 31+32*(self~wide==1) "digits, and not more of them behind the point"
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
  if \parm then arg=.true                      /* neither PARM nor ARG: the list of a call */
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
    if how~pos("MIN(")>0 then do; parse var how "MIN(" least ")"; if \least~datatype("W") then call fault "BAD_DIRECTIVE","MIN needs a number"; if least<0 | least>k then call fault "BAD_DIRECTIVE","MIN("least") does not fit" k "parameter(s)"; least=least~trunc; end
  end
  if arg then if how~pos("MIN(")>0 then do; parse var how "MIN(" n ")"; if \n~datatype("W") then call fault "BAD_DIRECTIVE","MIN needs a number"; if n<0 | n>k then call fault "BAD_DIRECTIVE","MIN("n") does not fit" k "argument(s)"; o~each=1; o~first=n~trunc; end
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
    return .array~of("N",t~trunc,"BIN",4,0)
  end
  if t~datatype("N") then call fault "BAD_OPERAND",t "is not a constant of Machine Interface","A number with a point is written P'"t"' or Z'"t"'."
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
      if (a||b)~length>31+32*(self~wide==1) then call fault "OUT_OF_RANGE",t "has more than" 31+32*(self~wide==1) "digits"
      return .array~of("N",v~format,word("PKD ZND",1+(k="Z")),max(1,(a||b)~length),b~length)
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
  expose set final automatic objects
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
  if m=="MODASA" then automatic=.true; if m=="CRTS" | m=="CRTINX" then objects=.true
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
  if \branch & \indicator then if allowed~pos("B")>0 then if f~sizes~items>1 then if wordpos(f~sizes[2],"HI EQ ZER")>0 & m\=="SEARCH" & m\=="SCAN" & m\=="VERIFY" & wordpos(m,"AND OR XOR NOT")=0 then call fault "BAD_OPERAND",m "only tests, so it needs its conditions:" m"(B) or" m"(I), then /" f~sizes[2]"(...)"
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
  g=0; do i=1 to 4; if wordpos(x,word("HI,POS,ZC,MXD LO,NEG,NTZNTC,IGN,ONES EQ,ZER,ZNTC,DFR,SGN,DQ UNOR,NAN,NTZC,UNEQ",i)~translate(" ",","))>0 then g=word("1 2 4 7",i); end
  if \names~hasItem(x) then do
    alias=word("HI LO NLO NHI NEQ EQ EQ",max(1,wordpos(k,"GT LT GE LE NE EQUAL E"))); h=""
    if wordpos(k,"GT LT GE LE NE")>0 then h="Write" alias"."
    call fault "NO_SUCH_CONDITION","there is no condition" k "in Machine Interface",(h "The conditions of" m "are" names~toString("L",", ")", and with N in front their opposites.")~strip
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
  p=t~pos("->"); if t~left(1)=='"' | t~left(1)=="'" then p=0       /* in a literal the two characters are characters */
  if p>0 then do; base=self~find(t~left(p-1)~strip)~number; if self~find(t~left(p-1)~strip)~kind\=2 then call fault "BAD_OPERAND",t~left(p-1)~strip "is no pointer"; t=t~substr(p+2)~strip; end
  if kind=="0" then call fault "NOT_MODELLED",m "with" t,"Write * here: lists of return points are not modelled."
  x=self~literal(t)
  if x\==.nil then do
    if base\=0 then call fault "BAD_OPERAND","a constant has no pointer"
    if wordpos(kind,"n c k 7 o a r s x q u t")=0 | wordpos(kind,"n r q u")>0 & x[1]=="C" then call fault "BAD_OPERAND",m "cannot take" t "here",self~wanted(kind)
    if wordpos(kind,"c k a x")>0 & x[1]=="N" then call fault "BAD_OPERAND",m "takes a string here, not" t,"One byte is written X'"d2x(max(0,x[2]//256),2)"'."
    if x[1]=="C" then if x[2]~length=1 & kind\=="o" & kind\=="7" then return d2c(8192+c2d(x[2]),2)
    if kind=="u" then if x[2]<0 | x[2]>4095 | x[3]\=="BIN" then call fault "BAD_OPERAND",m "takes a small number here, not" t
    if wordpos(kind,"n r s q u t")>0 & x[3]=="BIN" then if x[2]>=-4096 & x[2]<8192 then do; if x[2]>=0 then return d2c(8192+x[2],2); return d2c(40960+8192+x[2],2); end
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
    else do; if \o~array then call fault "BAD_OPERAND",t "is no array","A part of a string is" t"("i":length)."; z=z+2; more=more||self~operand(i~strip,"n",m); end
  end
  else if o~array & o~kind=1 & wordpos(kind,"R W")=0 then call fault "BAD_OPERAND",t "is an array; one element is" t"(1)"
  return d2c(8192*z+o~number,2)more
::method wanted private
  use arg kind
  if kind=="x" then return "Here belongs a character string or *."
  if kind=="Y" | kind=="y" then return "Here belongs a system pointer: DCL SYSPTR NAME INIT(""PROGRAM"", TYPE(PGM));"
  if kind=="R" then return "Here belongs a binary variable, or a whole array of them."
  if kind=="W" then return "Here belongs a whole array, without a subscript."
  if kind=="q" then return "Here belongs a constant number."
  if kind=="L" then return "Here belongs an operand list with ARG and MIN."
  if kind=="t" then return "Here belongs a binary number, or a template of 28 characters."
  if kind=="u" then return "Here belongs a number that is written out."
  if kind=="m" then return "Here belongs an exception monitor: DCL EXCM NAME ..."
  if kind=="s" then return "Here belongs a number of bits: a number, BIN(2) UNSGND or CHAR(2)."
  k=wordpos(kind,"n c k 7 o N C p P i b l a A e r z")
  return "Here belongs" word("a_number a_string_or_a_number one_byte seven_bytes an_object a_numeric_variable a_variable a_space_pointer a_pointer an_instruction_pointer a_label nothing a_character_string a_character_variable an_internal_entry_point:_ENTRY_NAME_INT; a_binary_number_or_* a_pointer_or_*",max(1,k))~translate(" ","_")"."
::method suits private
  use arg o,kind,m
  number=(o~kind=1 | o~kind=3) & o~type\=4
  select case kind
    when "n","r" then ok=number
    when "R" then ok=(o~kind=1 & (o~type=0 | o~type=10))
    when "t" then ok=(o~kind=1 | o~kind=3)
    when "W" then ok=(o~kind=1 | o~kind=3)
    when "q" then ok=(o~kind=3 & number)
    when "L" then ok=(o~kind=6 & o~each=1)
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
::constant module_version "0.1-dev108"
::constant module_lastChanged "2027-01-02"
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
::attribute array                          /* it was declared with a dimension, perhaps of 1 */
::attribute start                          /* what the INIT of an automatic pointer names */
::method init
  expose number kind type length digits fraction based base place elements each first name line late waits cv start array
  array=.false; start=0; cv=""; number=0; kind=0; type=0; length=0; digits=0; fraction=0; based=0; base=0; place=0; elements=1; each=0; first=1; name=""; line=0; late=.nil; waits=.false
::method coded
  expose number kind type length digits fraction based base place elements each first name cv start
  tail=name~left(48); if kind=7 then tail=name~left(15)||d2c(cv~length)||cv~left(32,"00"x)
  return (d2c(kind)d2c(type)d2c(length//65536,2)d2c(digits)d2c(fraction)d2c(based)"00"x||d2c(base,2)d2c(length%65536)"00"x||d2c(place,4)d2c(elements,4)d2c(each,4)d2c(first,4)d2c(start,4)||tail)
::method what
  expose kind type length digits fraction
  if kind=4 then return "a label"
  if kind=5 then return "an entry point"
  if kind=6 then return "an operand list"
  if kind=7 then return "an exception monitor"
  if kind=8 then return "a space"
  return .MiObject~new(0,self~coded)~typeText
