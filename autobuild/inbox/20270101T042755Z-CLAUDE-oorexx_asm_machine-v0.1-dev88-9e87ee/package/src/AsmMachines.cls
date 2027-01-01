/* AsmMachines.cls - the catalogue: which chips exist and how to put a machine together.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * A new chip is one more line in chips(), one .isa file and one class file. */
::requires "AsmMachineCore.cls"
::requires "AsmEnvironment.cls"
::requires "M68000.cls"
::requires "X86_64.cls"
::requires "RiscV32.cls"
::requires "Ch32V003.cls"
::requires "ArmV4T.cls"
::requires "Mos6502.cls"
::requires "Z80.cls"
::requires "Mcs51.cls"
::requires "Avr.cls"
::requires "CortexM.cls"
::requires "IbmMi.cls"
::requires "Ppc64.cls"
::requires "IbmLanguages.cls"
::requires "FpgaDevice.cls"
::options digits 45

::class AsmMachines public
::constant module_version "0.1-dev62"
::constant module_lastChanged "2026-12-29"
::method chips class
  return .array~of("x86-64","m68000","riscv32","ch32v003","armv4t","mos6502","z80","mcs51","atmega328p","atmega2560","stm32f103cb","ibm-mi","ppc64")
::method realChip class
  use arg name
  n=name~lower~translate("-","_")
  if wordpos(n,"x86-64 x64 amd64 intel64 x86")>0 then return "x86-64"
  if wordpos(n,"m68000 68000 68k m68k mc68000")>0 then return "m68000"
  if wordpos(n,"riscv32 rv32imac rv32ima rv32im rv32i rv32 riscv risc-v")>0 then return "riscv32"
  if wordpos(n,"ch32v003 rv32ec")>0 then return "ch32v003"
  if wordpos(n,"armv4t arm7tdmi arm arm7 thumb")>0 then return "armv4t"
  if wordpos(n,"mos6502 6502")>0 then return "mos6502"
  if wordpos(n,"z80 zilog-z80")>0 then return "z80"
  if wordpos(n,"mcs51 8051 8052 80c51 i8051")>0 then return "mcs51"
  if wordpos(n,"atmega328p atmega328 m328p avr uno nano")>0 then return "atmega328p"
  if wordpos(n,"atmega2560 m2560 mega")>0 then return "atmega2560"
  if wordpos(n,"stm32f103cb stm32f103 stm32f103c8 bluepill")>0 then return "stm32f103cb"
  if wordpos(n,"ppc64 powerpc64 ppc power power64 powerpc ppc64be")>0 then return "ppc64"
  if wordpos(n,"ibm-mi mi as400 as/400 ibmi")>0 | .IbmLanguages~isLanguage(n) then return "ibm-mi"
  call fault "UNKNOWN_CHIP","there is no chip module for" name,"Chips:" self~chips~toString("L",", ")
::method isaDirectory class
  s=.context~package~name
  s=s~left(s~lastPos("/")-1)
  return s"/../isa/"
::method fpgaPrimitives class                   /* the published primitives of all FPGA families */
  s=.context~package~name
  s=s~left(s~lastPos("/")-1)"/../fpga/"
  return .FpgaCells~new(.array~of(s"ice40.cells",s"gowin.cells"))
::method newFpga class                     /* a netlist -> a device for machine~attach */
  use arg text,clocksPerUnit=1,words=.false
  return .FpgaDevice~new(text,self~fpgaPrimitives,clocksPerUnit,words)
::method newDevice class                   /* for AsmState: a device from its schema and options */
  use arg schema,options
  if schema==.AvrSoc~stateSchemaName then return .AvrSoc~new(self~chipFile(options["chip"]),options)
  if schema==.Stm32Soc~stateSchemaName then return .Stm32Soc~new(self~chipFile(options["chip"]),options)
  if schema\==.FpgaDevice~stateSchemaName then return .nil
  d=self~newFpga(options["text"],options["clocksPerUnit"],options["words"])
  d~patience=options["patience"]
  return d
::method publishedSet class
  use arg name
  n=self~realChip(name); if n~left(6)=="atmega" then n="avr8"; if n~left(5)=="stm32" then n="armv7m"
  return .instructionSet~new(self~isaDirectory||n".isa")
::method chipFile class                     /* the description of a whole chip */
  use arg name
  return .SocFile~new(self~isaDirectory"../soc/"self~realChip(name)".soc")
::method newCpu class
  use arg name
  n=self~realChip(name); set=self~publishedSet(n)
  select
    when n="m68000" then return .M68000~new(set)
    when n="riscv32" then return .RiscV32~new(set)
    when n="ch32v003" then return .Ch32V003~new(set)
    when n="armv4t" then return .ArmV4T~new(set)
    when n="mos6502" then return .Mos6502~new(set)
    when n="z80" then return .Z80~new(set)
    when n="mcs51" then return .Mcs51~new(set)
    when n~left(6)=="atmega" then return .Avr~new(set,self~chipFile(n))
    when n="ibm-mi" then return .MiCpu~new(set)
    when n="ppc64" then return .Ppc64~new(set)
    when n~left(5)=="stm32" then return .CortexM~new(set,self~chipFile(n))
    otherwise return .X86_64~new(set)
  end
::method newAssembler class
  use arg cpu
  select
    when cpu~isA(.M68000) then return .M68000Assembler~new(cpu~instructionSet)
    when cpu~isA(.Ch32V003) then return .Ch32V003Assembler~new(cpu)
    when cpu~isA(.RiscV32) then return .RiscV32Assembler~new(cpu)
    when cpu~isA(.ArmV4T) then return .ArmV4TAssembler~new(cpu)
    when cpu~isA(.Mos6502) then return .Mos6502Assembler~new(cpu)
    when cpu~isA(.Z80) then return .Z80Assembler~new(cpu)
    when cpu~isA(.Mcs51) then return .Mcs51Assembler~new(cpu)
    when cpu~isA(.Avr) then return .AvrAssembler~new(cpu)
    when cpu~isA(.CortexM) then return .CortexMAssembler~new(cpu)
    when cpu~isA(.MiCpu) then return .MiAssembler~new(cpu)
    when cpu~isA(.Ppc64) then return .Ppc64Assembler~new(cpu)
    otherwise return .X86_64Assembler~new(cpu)
  end
::method newEnvironment class
  use arg cpu,input=""
  select
    when cpu~isA(.M68000) then return .Easy68kEnvironment~new(input)
    when cpu~isA(.Ch32V003) then return .Ch32Board~new(input)
    when cpu~isA(.RiscV32) then return .LinuxCalls~new("Linux system calls",.array~of("A7","A0","A1","A2"),.array~of(63,64,93,94),input)
    when cpu~isA(.ArmV4T) then return .LinuxCalls~new("Linux system calls",.array~of("R7","R0","R1","R2"),.array~of(3,4,1,248),input)
    when cpu~isA(.Mos6502) then return .KernalEnvironment~new(input)
    when cpu~isA(.Z80) then return .CpmEnvironment~new(input)
    when cpu~isA(.Mcs51) then return .Mcs51Board~new(input)
    when cpu~isA(.Avr) then return .AvrBoard~new(input)
    when cpu~isA(.CortexM) then return .CortexBoard~new(input)
    when cpu~isA(.MiCpu) then return .MiJob~new(input)
    when cpu~isA(.Ppc64) then return .LinuxCalls~new("Linux system calls",.array~of("R0","R3","R4","R5","R6","R7","R8"),.array~of(3,4,1,234),input,"open 5 close 6 unlink 10 lseek 19 brk 45 mmap 90 munmap 91 getpid 20 getuid 24 getgid 47 geteuid 49 getegid 50 ioctl 54 fcntl 55 mprotect 125 readv 145 writev 146 mremap 163 rt_sigaction 173 rt_sigprocmask 174 fork 2 execve 11 kill 37 pipe 42 clone 120 pipe2 317 vfork 189 tkill 208 tgkill 250 madvise 205 gettid 207 sched_getaffinity 223 set_tid_address 232 clock_gettime 246 getrandom 359 _llseek 140 chdir 12 access 33 rename 38 mkdir 39 rmdir 40 readlink 85 stat 106 lstat 107 fstat 108 getcwd 182 getdents64 202 newfstatat 291 link 9 chmod 15 dup 41 umask 60 dup2 63 getppid 64 getrlimit 76 symlink 83 truncate 92 ftruncate 93 fchmod 94 fsync 118 uname 122 fdatasync 148 nanosleep 162 pread64 179 pwrite64 180 ugetrlimit 190 clock_nanosleep 248 dup3 316 prlimit64 325","8B R1")
    otherwise return .LinuxEnvironment~new(input)
  end
::method newMemory class
  use arg name="paged"
  select
    when name="paged" then return .PagedMemory~new
    when name="sparse" then return .SparseMemory~new
    when name="cache" then return .CacheMemory~new(.PagedMemory~new)
    otherwise call fault "UNKNOWN_MEMORY","there is no memory module" name,"Memories: paged, sparse, cache"
  end
::method newMemories class                 /* one for each memory the chip has */
  use arg cpu,name="paged"
  a=.array~new
  do cpu~spaces~items; a~append(self~newMemory(name)); end
  return a
/* source text -> a loaded machine, ready for its first step */
::method build class
  use arg chip,source,input="",memory="paged",selfModify=.false,tapeLimit=50000
  if self~realChip(chip)=="ibm-mi" then do; if \.IbmLanguages~isLanguage(chip) then chip="ibm-mi"; source=.IbmLanguages~translate(source,chip); end      /* CL and other languages become Machine Interface */
  cpu=self~newCpu(chip)
  program=self~newAssembler(cpu)~assemble(source)
  if selfModify then do s over program~segments; s~perm="rwx"; end
  return self~machineFor(cpu,program,input,memory,tapeLimit)
::method machineFor class                  /* a program that is ready: assembled, or read from a file */
  use arg cpu,program,input="",memory="paged",tapeLimit=50000,arguments=.nil,strings=.nil,door=.nil      /* arguments and environment of a started process, where the surroundings have them; and the door of a host, which then stands before the program is loaded */
  if memory~isA(.String) then memory=self~newMemories(cpu,memory)
  e=self~newEnvironment(cpu,input)
  if arguments\==.nil | strings\==.nil then do
    if \e~hasMethod("ARGUMENTS=") then call fault "NOT_MODELLED","arguments for a program in these surroundings","Modelled for the Linux system calls of ppc64."
    if arguments\==.nil then e~arguments=arguments; if strings\==.nil then e~strings=strings
  end
  if door\==.nil then do
    if \e~hasMethod("DOOR=") then call fault "NOT_MODELLED","a door of a host in these surroundings","Modelled for the Linux system calls."
    e~door=door
  end
  return .AsmMachine~new(cpu,memory,e,tapeLimit)~load(program)
