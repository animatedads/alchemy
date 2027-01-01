/* AsmEnvironment.cls - what surrounds the program: how it starts, what the system calls do,
 * where output goes.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The third interchangeable module.  Input is a byte string given beforehand, output is kept
 * as state, so a run is repeatable and stepping back also takes back what was printed. */
::requires "AsmMachineCore.cls"
::options digits 45

::class AsmEnvironment public subclass AsmModule
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::attribute cpu
::attribute memory
::attribute returnAddress get
::attribute stackTop get
::attribute stackSize
::attribute asFunction get                 /* was the program called, or started as a process? */
::attribute moreInput                      /* can the host give more input later (dev64)?  Then an empty read waits: see awaited */
::method init
  expose returnAddress stackTop stackSize asFunction
  use arg name,stackTop,returnAddress,input=""
  self~init:super(name)
  stackSize=65536; asFunction=.true; self~moreInput=.false
  self~set("INPUT",input); self~set("OUTPUT","")
::method exitAdvice abstract
::method failed                            /* did the last system call fail?  Only surroundings that can fail say yes */
  return .false
::method frozenOptions
  expose returnAddress stackTop stackSize asFunction
  d=.directory~new
  d["returnAddress"]=returnAddress; d["stackTop"]=stackTop; d["stackSize"]=stackSize; d["asFunction"]=asFunction
  return d
::method restoreOptions
  expose returnAddress stackTop stackSize asFunction
  use arg options
  returnAddress=options["returnAddress"]; stackTop=options["stackTop"]; stackSize=options["stackSize"]; asFunction=options["asFunction"]
::method adopted                           /* a frozen program goes on here; prepare is not called for it */
  use arg program
::method again                             /* the program is called once more: only an environment that keeps a job between calls can do it */
  call fault "NOT_MODELLED","a second call of the program in these surroundings","Modelled for the Machine Interface: the job keeps the static storage of its programs."
::method prepare
  expose stackTop stackSize returnAddress asFunction
  use arg program
  self~memory~map(stackTop-stackSize,stackSize,"rw","the stack")
  self~cpu~reset(program~entry,stackTop,returnAddress)
::method output
  return self~at("OUTPUT")
::method exitCode
  return self~at("EXIT")
::method print
  use arg text
  self~set("OUTPUT",self~at("OUTPUT")||text)
::method take                              /* up to n bytes of input */
  use arg n
  i=self~at("INPUT")
  self~set("INPUT",i~substr(n+1))
  return i~left(min(n,i~length))
/* A read that finds no input (dev64).  When the host has said that more can come (moreInput), the read is refused with
   WAITS_INPUT and, as with every refusal, nothing has changed: the host gives bytes with giveInput of the machine and runs
   again, and the same read is done.  What was given is kept: a run that is stepped back and goes forward again reads the same
   bytes without the host.  Without moreInput nothing is different: the read gets no bytes, the end of the input. */
::method awaited
  expose inputLog
  use arg n
  if n=0 | \self~moreInput then return
  if self~at("INPUT")\=="" then return
  if var("inputLog") then do                 /* a run that was stepped back reads what the host gave before, in the same order */
    t=self~at("TAKEN"); if t==.nil then t=0
    if inputLog~length>t then do; self~set("INPUT",inputLog~substr(t+1)); return; end
  end
  call fault "WAITS_INPUT","reads the standard input, and there are no bytes yet","Give them with giveInput of the machine and run again: the same read is done. For the end of the input set moreInput of the surroundings to .false and give an empty text."
::method counted                           /* so many bytes of the input were read (kept in the state, so stepping back knows it) */
  use arg n
  if n=0 | \self~moreInput then return
  t=self~at("TAKEN"); if t==.nil then t=0
  self~set("TAKEN",t+n)
::method give                              /* the name the AS/400 platform agreed to (REQ-00017059): the same as giveInput of the machine */
  use strict arg text
  self~machine~giveInput(text)
::method moreBytes                         /* from giveInput of the machine */
  expose inputLog
  use arg text
  if \var("inputLog") then do; t=self~at("TAKEN"); if t==.nil then t=0; inputLog=copies("00"x,t)||self~at("INPUT"); end
  inputLog=inputLog||text
  self~set("INPUT",self~at("INPUT")||text)
::method takeLine
  i=self~at("INPUT")
  if i=="" then call fault "END_OF_INPUT","asks for input, and there is none left","Give input with --input or --stdin."
  parse var i line "0A"x rest
  self~set("INPUT",rest)
  return line~strip("T","0D"x)
::method needed                            /* a register the system reads */
  use arg reg,n,why
  v=self~cpu~register(reg)
  if v[2]~left(n)~pos("0")>0 then self~cpu~uninitialised(reg "("why")")
  return v[1]//pow256(n)

/* Linux on x86-64, SYSCALL.  main is called like a C function; _start begins a process. */
::class LinuxEnvironment public subclass AsmEnvironment
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::method init
  use arg input=""
  self~init:super("Linux system calls",x2d("7FFFFFFF0000"),x2d("7FFFFFFFF000"),input)
::method exitAdvice
  return "MOV EAX,60, EDI = exit code, SYSCALL"
::method prepare
  expose asFunction
  use arg program
  asFunction=(program~entryName\=="_start")
  if asFunction then do
    self~prepare:super(program)
    return
  end
  self~memory~map(self~stackTop-self~stackSize,self~stackSize,"rw","the stack")
  self~memory~poke(self~stackTop-32,copies("00"x,32))    /* argc 0, no argv, no environment, no auxv */
  self~cpu~reset(program~entry,self~stackTop-32,"")
::method trap
  n=self~needed("RAX",8,"the system call number")
  select
    when n=0 then do
      if self~needed("RDI",4,"the file descriptor")\=0 then call fault "NOT_MODELLED","read from a file descriptor other than 0"
      d=self~take(self~needed("RDX",8,"the byte count"))
      if d\=="" then self~memory~write(self~needed("RSI",8,"the buffer address"),d)
      r=d~length
    end
    when n=1 then do
      fd=self~needed("RDI",4,"the file descriptor")
      if fd\=1 & fd\=2 then call fault "NOT_MODELLED","write to the file descriptor" fd
      a=self~needed("RSI",8,"the buffer address"); c=self~needed("RDX",8,"the byte count")
      if c>1048576 then call fault "UNMAPPED_ADDRESS","writes" c "bytes; that is probably not the count that was meant"
      if c>0 then do
        t=self~memory~read(a,c)
        p=self~memory~known~pos("0")
        if p>0 then self~cpu~uninitialised("the byte at" self~machine~where(a+p-1) "in output")
        self~print(t)
      end
      r=c
    end
    when n=60 | n=231 then do
      self~set("EXIT",self~needed("RDI",4,"the exit code")//256)
      r=0
    end
    otherwise call fault "NOT_MODELLED","the Linux system call number" n "is not modelled","Modelled: 0 read, 1 write, 60 exit, 231 exit_group."
  end
  self~cpu~setRegister("RAX",r)

/* EASy68K's TRAP #15 tasks, the usual teaching environment for the 68000. */
::class Easy68kEnvironment public subclass AsmEnvironment
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::method init
  use arg input=""
  self~init:super("EASy68K TRAP #15 tasks",x2d("F10000"),x2d("FFFFF0"),input)
::method exitAdvice
  return "MOVE.B #9,D0 and TRAP #15"
::method trap
  use arg v
  if v\=15 then call fault "NOT_MODELLED","TRAP #"v "has no handler here; TRAP #15 has"
  n=self~needed("D0",1,"the task number")
  select
    when n=0 | n=1 then do
      c=signed(self~needed("D1",2,"the length"),2)
      if c<0 then c=0
      a=self~needed("A1",4,"the text address")//16777216
      if c>0 then do
        t=self~memory~read(a,c); p=self~memory~known~pos("0")
        if p>0 then self~cpu~uninitialised("the byte at" self~machine~where(a+p-1) "in output")
        self~print(t)
      end
      if n=0 then self~print("0D0A"x)
    end
    when n=2 then do
      t=self~takeLine~left(80)~strip("T"); a=self~needed("A1",4,"the buffer address")//16777216
      self~memory~write(a,t||"00"x)
      self~cpu~setRegister("D1",t~length)
    end
    when n=3 then self~print(signed(self~needed("D1",4,"the number"),4))
    when n=4 then do
      t=self~takeLine
      if \t~datatype("W") then call fault "BAD_INPUT","task 4 reads a number, and the input is '"t"'"
      self~cpu~setRegister("D1",t)
    end
    when n=5 then do
      t=self~take(1)
      if t=="" then call fault "END_OF_INPUT","asks for a character, and there is none left","Give input with --input or --stdin."
      d=self~cpu~register("D1")
      self~cpu~set("D1",d[1]-d[1]//256+c2d(t)); self~cpu~set("K.D1","1"d[2]~substr(2))
    end
    when n=6 then self~print(d2c(self~needed("D1",1,"the character")))
    when n=7 then do
      d=self~cpu~register("D1")
      self~cpu~set("D1",d[1]-d[1]//256+(self~at("INPUT")\=="")); self~cpu~set("K.D1","1"d[2]~substr(2))
    end
    when n=9 then self~set("EXIT",0)
    when n=13 | n=14 then do
      a=self~needed("A1",4,"the text address")//16777216; t=""
      do forever
        c=self~memory~read(a+t~length,1)
        if self~memory~known="0" then self~cpu~uninitialised("the byte at" self~machine~where(a+t~length) "in output","Does the text end with a zero byte?")
        if c=="00"x then leave
        t=t||c
      end
      self~print(t)
      if n=13 then self~print("0D0A"x)
    end
    when n=15 then do
      b=self~needed("D2",1,"the number base")
      if b<2 | b>36 then call fault "BAD_INPUT","task 15 needs a base from 2 to 36 in D2, not" b
      x=self~needed("D1",4,"the number"); t=""
      do until x=0
        t="0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"~subchar(x//b+1)||t
        x=x%b
      end
      self~print(t)
    end
    otherwise call fault "NOT_MODELLED","task" n "of TRAP #15 is not modelled","Modelled: 0 1 2 3 4 5 6 7 9 13 14 15."
  end
