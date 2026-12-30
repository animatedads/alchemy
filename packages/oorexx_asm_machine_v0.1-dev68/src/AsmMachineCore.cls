/* AsmMachineCore.cls - the chip-independent half of the assembly machine.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *
 *   AsmMachine   one CPU module + one memory module + one environment module, and the tape
 *   AsmModule    what every module is: named state, changed only through set(), so that every
 *                change lands on the tape and can be taken back
 *   AsmCpu       the contract a chip fulfils
 *   AsmMemory    the contract a memory fulfils; SparseMemory, PagedMemory and CacheMemory do
 *   AsmDevice    the contract of anything that answers at a window of addresses, an FPGA for example
 *   AsmFault     a refusal with a code, a sentence and a hint
 *
 * No chip name and no byte order appears in this file.
 */
::options digits 45

/* ---------- numbers: unsigned integers, n is a size in bytes ---------- */
::routine pow256 public
  use arg n
  select
    when n=1 then return 256
    when n=2 then return 65536
    when n=4 then return 4294967296
    when n=8 then return 18446744073709551616
    otherwise return 256**n
  end
::routine wrap public                      /* any integer to n unsigned bytes */
  use arg v,n
  m=pow256(n)
  if v>=0 then if v<m then return v
  v=v//m
  if v<0 then v=v+m
  return v
::routine signed public                    /* n unsigned bytes read as two's complement */
  use arg v,n
  m=pow256(n)
  if v>=m%2 then return v-m
  return v
::routine band public
  use arg a,b,n
  return c2d(bitand(d2c(a,n),d2c(b,n)))
::routine bor public
  use arg a,b,n
  return c2d(bitor(d2c(a,n),d2c(b,n)))
::routine bxor public
  use arg a,b,n
  return c2d(bitxor(d2c(a,n),d2c(b,n)))
::routine hexOf public
  use arg v,n
  return d2x(v,n*2)

/* ---------- refusals ---------- */
::routine fault public
  use arg code,message,hint=""
  raise syntax 93.900 array(.AsmFault~new(code,message,hint))

::class AsmFault public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::attribute code
::attribute message
::attribute hint
::attribute line
::attribute source
::attribute step
::attribute address
::method init
  expose code message hint line source step address
  use arg code,message,hint=""
  line=0; source=""; step=0; address=""
::method string
  expose code message
  return code":" message

/* The fault inside a trapped condition; anything else is a defect of this package and says so. */
::routine faultFrom public
  use arg co
  if co~additional~isA(.array) then if co~additional~items>0 then do
    x=co~additional[1]
    if x~isA(.AsmFault) then return x
  end
  text=co~message
  if text==.nil then text=co~errortext
  where=""
  if co~traceback~isA(.list) then if co~traceback~items>0 then where=co~traceback~makearray[1]~strip
  return .AsmFault~new("INTERNAL_ERROR","the emulator itself failed:" co~code text "at" where,"This is a defect of oorexx_asm_machine, not of the program. Please report it with the program.")

/* ---------- every module ---------- */
::class AsmModule public
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-29"
::attribute moduleName
::attribute machine
::method init
  expose state event moduleName machine
  use arg moduleName
  state=.directory~new
  event=.nil
  machine=.nil
::attribute event
::method at                                /* architectural state by name */
  expose state
  use arg key
  return state[key]
::method set                               /* the only way state may change */
  expose state event
  use arg key,new
  if event\==.nil then do
    event~append(self); event~append(key); event~append(state[key]); event~append(new)
  end
  if new==.nil then state~remove(key)
  else state[key]=new
/* For speed (dev63): the directory of the state itself.  It is for reading.  A chip that writes it directly (a short way for
   its usual instructions) must record every change in the event exactly as set does, or the tape and a step back are wrong;
   its test compares the events of the short way with those of set, instruction by instruction. */
::method stateDirectory
  expose state
  return state
::method putBack                           /* used by the tape in both directions */
  expose state
  use arg key,value
  if value==.nil then state~remove(key)
  else state[key]=value
::method stateKeys
  expose state
  return state~allIndexes
/* For AsmState.cls: what a module keeps beside its state and must have again after a freeze. */
::method frozenOptions                     /* directory of names and texts */
  return .directory~new
::method restoreOptions
  use arg options
::method restore                           /* state from a frozen machine: no tape, no protection */
  expose state
  use arg key,value
  state[key]=value

/* ---------- memory ---------- */
::class AsmRegion public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::attribute base get
::attribute top get                        /* first address after the region */
::attribute perm get                       /* some of r w x */
::attribute name get
::attribute device                         /* what answers here instead of memory, or .nil */
::method init
  expose base top perm name device
  use arg base,size,perm,name
  top=base+size; device=.nil

/* A memory is bytes at addresses.  Byte order belongs to the CPU, never to the memory.
 * A subclass supplies loadRaw and storeRaw; protection, "was it ever written", the tape and
 * the refusals are here once for all memories.
 *   loadRaw(address,count)          -> count data characters followed by count "0"/"1" characters,
 *                                      1 where the byte has been given a value
 *   storeRaw(address,data||known)   the same layout                                              */
::class AsmMemory public subclass AsmModule
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::attribute addressBits
::attribute known get                      /* the known characters of the last read */
::attribute codeVersion get                /* changes whenever an executable byte may have changed */
::attribute space                          /* its name on a chip with several memories, else "" */
::method init
  expose regions addressBits known codeVersion last allPerm space
  use arg name="memory",addressBits=64
  self~init:super(name)
  regions=.array~new; known=""; codeVersion=0; last=.nil; allPerm=""; space=""
::method lastRegion                        /* where the last access was */
  expose last
  return last
::method loadRaw abstract
::method storeRaw abstract
::method map
  expose regions last
  use arg base,size,perm,name
  new=.AsmRegion~new(base,size,perm,name)
  do r over regions
    if base<r~top then if r~base<new~top then call fault "MAP_OVERLAP","region" name "overlaps region" r~name
  end
  regions~append(new)
  last=new
  return new
::method regions
  expose regions
  return regions~copy
::method regionAt
  expose regions last
  use arg address
  if last\==.nil then if address>=last~base then if address<last~top then return last
  do r over regions
    if address>=r~base then if address<r~top then do
      last=r
      return r
    end
  end
  return .nil
::method check
  use arg address,count,want
  r=self~regionAt(address)
  if r==.nil then call fault "UNMAPPED_ADDRESS",self~verb(want) count "byte(s) at" self~where(address)", where there is no memory",(self~elsewhere(address) self~nearest(address))~strip
  if address+count>r~top then do
    n=self~regionAt(r~top)
    if n==.nil then call fault "UNMAPPED_ADDRESS",self~verb(want) count "byte(s) at" self~where(address)":" (address+count-r~top) "of them are past the end of" r~name
    self~check(r~top,address+count-r~top,want)
  end
  if pos(want,r~perm)=0 then do
    if want="w" then if pos("x",r~perm)>0 then call fault "WRITE_TO_CODE","writes" count "byte(s) at" self~where(address)", which is program code","If the program is meant to change itself, run it with --selfmod."
    if want="w" then call fault "WRITE_READ_ONLY","writes" count "byte(s) at" self~where(address)" in" r~name", which is read-only"
    if want="x" then call fault "EXECUTE_DATA","runs into" self~where(address)" in" r~name", which is data, not instructions","Is a jump, an exit or a return missing before the data?"
    call fault "PROTECTED",self~verb(want) self~where(address)" in" r~name", which does not allow it"
  end
  return r
::method verb private
  use arg want
  if want="r" then return "reads"
  if want="w" then return "writes"
  return "runs"
::method where
  expose space
  use arg address
  if self~machine==.nil then return "0x"d2x(address)
  return self~machine~where(address,space)
::method elsewhere                         /* the same number in another memory, when it has a name there */
  expose space
  use arg address
  if space=="" | self~machine==.nil then return ""
  return self~machine~elsewhere(address,space)
::method nearest private
  expose regions
  use arg address
  best=.nil; gap=0
  do r over regions
    if address<r~base then g=r~base-address
    else g=address-r~top+1
    if best==.nil then do; best=r; gap=g; end
    else if g<gap then do; best=r; gap=g; end
  end
  if best==.nil then return ""
  if gap>4096 then return "No memory is near that address. Was the register ever given an address?"
  if address<best~base then return "It is" gap "byte(s) before the start of" best~name"."
  return "It is" gap "byte(s) past the last byte of" best~name"."
::method read                              /* checked; returns data characters, sets known */
  expose known
  use arg address,count,want="r"
  r=self~check(address,count,want)
  if address+count>r~top then self~noDevice(r~top,address+count-r~top)
  if r~device\==.nil then do                   /* a real transfer: reading may change the device */
    raw=self~whole(r,address,count)~device~busRead(address-r~base,count)
    known=raw~substr(count+1)
    return raw~left(count)
  end
  raw=self~loadRaw(address,count)
  known=raw~substr(count+1)
  return raw~left(count)
::method write                             /* checked and taped */
  expose codeVersion
  use arg address,data,knownBits=""
  count=data~length
  if knownBits=="" then knownBits=copies("1",count)
  r=self~check(address,count,"w")
  if address+count>r~top then self~noDevice(r~top,address+count-r~top)
  if r~device\==.nil then do
    self~whole(r,address,count)~device~busWrite(address-r~base,data,knownBits)
    return
  end
  if pos("x",r~perm)>0 then codeVersion=codeVersion+1
  self~change(address,data||knownBits)
::method whole private                     /* a transfer lies in one window, or it is refused */
  use arg r,address,count
  if address+count>r~top then call fault "DEVICE_EDGE","one transfer of" count "bytes at" self~where(address) "runs past the end of" r~name
  return r
::method noDevice private                  /* the rest of an access that began in memory */
  use arg address,count
  do while count>0
    r=self~regionAt(address)
    if r==.nil then return
    if r~device\==.nil then call fault "DEVICE_EDGE","one transfer begins in memory and ends in" r~name", at" self~where(address)
    count=count-(r~top-address); address=r~top
  end
::method change
  use arg address,new
  e=self~event
  if e\==.nil then do
    e~append(self); e~append(address); e~append(self~loadRaw(address,new~length%2)); e~append(new)
  end
  self~storeRaw(address,new)
::method putBack
  expose codeVersion
  use arg address,raw
  if \address~datatype("W") then do
    self~putBack:super(address,raw)
    return
  end
  self~storeRaw(address,raw)
  codeVersion=codeVersion+1
::method poke                              /* loader and front panel: no protection */
  expose codeVersion
  use arg address,data,knownBits=""
  if knownBits=="" then knownBits=copies("1",data~length)
  self~noDevice(address,data~length)
  codeVersion=codeVersion+1
  self~change(address,data||knownBits)
::method peek                              /* front panel: no protection, no side effect */
  use arg address,count
  return self~loadRaw(address,count)
::method fetchCode                         /* up to count executable bytes from address */
  use arg address,count
  r=self~check(address,1,"x")
  n=min(count,r~top-address)
  return self~loadRaw(address,n)~left(n)
::method statistics
  return ""
::method inPages                           /* helper: addresses -> their pages of 256, in order, once */
  use arg addresses
  d=.directory~new
  do a over addresses; d[(a-a//256)~right(25,"0")]=a-a//256; end
  out=.array~new
  do k over d~allIndexes~sort; out~append(d[k]); end
  return out

/* One directory entry per byte.  The plainest possible memory. */
::class SparseMemory public subclass AsmMemory
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::method init
  expose bytes
  use arg name="sparse memory",addressBits=64
  self~init:super(name,addressBits)
  bytes=.directory~new
::method pagesInUse
  expose bytes
  return self~inPages(bytes~allIndexes)
::method loadRaw
  expose bytes
  use arg address,count
  d=""; k=""
  do a=address for count
    b=bytes[a]
    if b==.nil then do; d=d||"00"x; k=k"0"; end
    else do; d=d||b; k=k"1"; end
  end
  return d||k
::method storeRaw
  expose bytes
  use arg address,raw
  n=raw~length%2
  do i=1 to n
    if raw~subchar(n+i)="1" then bytes[address+i-1]=raw~subchar(i)
    else bytes~remove(address+i-1)
  end

/* Pages of 256 bytes, allocated on first use.  Faster for wide access. */
::class PagedMemory public subclass AsmMemory
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-29"
::attribute pages get                       /* for a chip's short way (dev63): page number -> 256 bytes and their 256 marks.  The rule of stateDirectory holds here too */
::method init
  expose pages
  use arg name="paged memory",addressBits=64
  self~init:super(name,addressBits)
  pages=.directory~new
::method pagesInUse
  expose pages
  a=.array~new
  do p over pages~allIndexes; a~append(p*256); end
  return self~inPages(a)
::method loadRaw
  expose pages
  use arg address,count
  p=address%256; o=address//256
  if o+count<=256 then do
    page=pages[p]
    if page==.nil then return copies("00"x,count)||copies("0",count)
    return page~substr(o+1,count)||page~substr(o+257,count)
  end
  data=.mutablebuffer~new; known=.mutablebuffer~new; at=address; left=count        /* page by page, each byte handled once, however long */
  do while left>0
    p=at%256; o=at//256; n=min(256-o,left); page=pages[p]
    if page==.nil then do; data~append(copies("00"x,n)); known~append(copies("0",n)); end
    else do; data~append(page~substr(o+1,n)); known~append(page~substr(o+257,n)); end
    at=at+n; left=left-n
  end
  return data~string||known~string
::method storeRaw
  expose pages
  use arg address,raw
  count=raw~length%2
  p=address%256; o=address//256
  if o+count<=256 then do
    page=pages[p]
    if page==.nil then do
      page=.mutablebuffer~new(copies("00"x,256)||copies("0",256))
      pages[p]=page
    end
    page~overlay(raw~left(count),o+1)
    page~overlay(raw~substr(count+1),o+257)
    return
  end
  at=address; done=0
  do while done<count
    p=at%256; o=at//256; n=min(256-o,count-done); page=pages[p]
    if page==.nil then do; page=.mutablebuffer~new(copies("00"x,256)||copies("0",256)); pages[p]=page; end
    page~overlay(raw~substr(done+1,n),o+1); page~overlay(raw~substr(count+done+1,n),o+257)
    at=at+n; done=done+n
  end

/* Any other memory behind a direct-mapped cache that counts hits and misses.
 * The answers are those of the memory inside; only the statistics are added. */
::class CacheMemory public subclass AsmMemory
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::method init
  expose inner lineBytes lines
  use arg inner,lineBytes=64,lines=64
  self~init:super("cache of" lines "lines of" lineBytes "bytes over" inner~moduleName,inner~addressBits)
  self~set("HITS",0); self~set("MISSES",0)
::attribute inner get
::method pagesInUse
  expose inner
  return inner~pagesInUse
::method loadRaw
  expose inner
  use arg address,count
  return inner~loadRaw(address,count)
::method storeRaw
  expose inner
  use arg address,raw
  inner~storeRaw(address,raw)
::method read
  use arg address,count,want="r"
  data=self~read:super(address,count,want)
  if self~lastRegion~device==.nil then self~touch(address,count)      /* a device is never cached */
  return data
::method write
  use arg address,data,knownBits=""
  self~write:super(address,data,knownBits)
  if self~lastRegion~device==.nil then self~touch(address,data~length)
::method touch private
  expose lineBytes lines
  use arg address,count
  do n=address%lineBytes to (address+count-1)%lineBytes
    slot="LINE" n//lines
    if self~at(slot)==n then self~set("HITS",self~at("HITS")+1)
    else do
      self~set("MISSES",self~at("MISSES")+1)
      self~set(slot,n)
    end
  end
::method statistics
  return "data cache:" self~at("HITS") "hits," self~at("MISSES") "misses"

/* ---------- the contract of a device ---------- */
/* A device answers at a window of addresses.  It is a module like the others: named state, changed only through
 * set(), so that a transfer and the time that passes are taken back with the instruction that caused them. */
::class AsmDevice public subclass AsmModule
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::attribute label                          /* short, for a trace */
::method init
  expose label
  use arg name,label="device"
  self~init:super(name)
::method windowSize abstract               /* bytes it answers at */
::method busRead abstract                  /* offset, count -> data characters followed by known characters */
::method busWrite abstract                 /* offset, data, known characters */
::method setRegister abstract              /* front panel: name, value; a wire from outside, a switch */
::method connected                         /* machine and window are known */
  return
::method powerOn                           /* before the first instruction; not called after a freeze */
  return
::method begin                             /* an instruction starts */
  return
::method elapsed                           /* an instruction has been carried out */
  return
::method accepts                           /* could this value be state of this device?  For frozen machines and recordings. */
  use arg key,value
  return .false
::method stateSchema abstract              /* names the codec in a frozen machine */
::method changeText                        /* one change in words, "" when nobody wants to know */
  use arg key,old,new
  return key old "->" new
::method statistics
  return self~moduleName
::method named                             /* a name a person may ask about: its value as text, or .nil */
  use arg name
  return .nil
::method changedIn                         /* did this change touch that name? */
  use arg name,key,old,new
  return key==name

/* ---------- a decoded instruction, any chip ---------- */
::class AsmOperand public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::attribute kind                           /* chip-defined: REG MEM IMM REL ... */
::attribute size                           /* bytes */
::attribute reg
::attribute high
::attribute base
::attribute index
::attribute scale
::attribute disp
::attribute value
::attribute text
::method init
  expose kind size reg high base index scale disp value text
  use arg kind,size=0
  reg=""; high=.false; base=""; index=""; scale=1; disp=0; value=""; text=""

::class AsmInstruction public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::attribute address
::attribute length
::attribute bytes
::attribute form                           /* the line of the published instruction set */
::attribute mnemonic
::attribute op                             /* method name in the CPU */
::attribute cond
::attribute size
::attribute rep
::attribute operands
::attribute text
::method init
  expose address length bytes form mnemonic op cond size rep operands text
  use arg address
  length=0; bytes=""; form=.nil; mnemonic=""; op=""; cond=0; size=0; rep=""; operands=.array~new; text=""

/* ---------- the contract of a chip ---------- */
::class AsmCpu public subclass AsmModule
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::attribute memory
::attribute environment
::attribute instructionSet get             /* the published instruction set, see InstructionSet.cls */
::attribute addressBits
::attribute checkAbi                       /* watch the stack discipline and preserved registers */
::method init
  expose instructionSet checkAbi cache cacheVersion addressBits
  use arg name,instructionSet,addressBits
  self~init:super(name)
  checkAbi=.true
  cache=.directory~new; cacheVersion=-1
/* A chip supplies these. */
::method spaces                            /* names of its memories, the one with the program first */
  return .array~of("")
::method connected                         /* all modules are in place */
  return
::method hides                             /* why no device can answer at a window here, or "" */
  use arg space,base,size
  return ""
::method reachedBy                         /* how a program reads another of its memories */
  use arg space
  return "that is another memory"
::method pendingInterrupt                  /* asked between two instructions: an AsmInstruction that calls the handler, or .nil */
  return .nil
::method placeName                         /* what the chip itself calls an address, or "" */
  use arg space,address
  return ""
::method placeOf                           /* where a register is kept: module and key */
  use arg name
  return .array~of(self,name)
::method registerNames abstract            /* array, in display order */
::method registerSize abstract             /* bytes, by name */
::method stackPointer abstract             /* name of the stack register */
::method decode abstract                   /* address -> AsmInstruction, from bytes in memory */
::method execute abstract                  /* AsmInstruction */
::method reset abstract                    /* entry, stack top, return address or "" */
::method resultValue abstract              /* what a function returned */
::method parseRegister abstract            /* text -> array(name,size,high) or .nil */
/* The rest is common. */
::method frozenOptions
  expose checkAbi
  d=.directory~new; d["checkAbi"]=checkAbi
  return d
::method restoreOptions
  expose checkAbi
  use arg options
  checkAbi=options["checkAbi"]
::method pc
  return self~at("PC")
::method flagNames
  expose instructionSet
  return instructionSet~flags
::method register                          /* value, known characters (low byte first) */
  use arg name
  return .array~of(self~at(name),self~at("K."name))
::method setRegister                       /* front panel */
  use arg name,value
  n=self~registerSize(name)
  self~set(name,wrap(value,n)); self~set("K."name,copies("1",n))
::method clearRegisters
  do r over self~registerNames
    self~set(r,0); self~set("K."r,copies("0",self~registerSize(r)))
  end
  do f over self~flagNames
    self~set(f,"?")
  end
  self~set("FRAMES",.nil)
::method instructionAt                     /* decoded once, until the code changes */
  expose cache cacheVersion
  use arg address
  if self~memory~codeVersion\==cacheVersion then do
    cache~empty
    cacheVersion=self~memory~codeVersion
  end
  i=cache[address]
  if i==.nil then do
    i=self~decode(address)
    cache[address]=i
  end
  return i
::method flag                              /* a flag that something depends on */
  use arg name
  v=self~at(name)
  if v="?" then call fault "UNDEFINED_FLAG","depends on the" name "flag, which has no defined value here",self~flagHint(name)
  return v
::method flagHint private
  use arg name
  if self~machine==.nil then return ""
  w=self~machine~lastChange(self,name)
  if w==.nil then return "No instruction has set the flags yet."
  i=w~instruction
  if i==.nil then return ""
  return "The last instruction to touch it was" i~mnemonic "on line" w~line", and the manual leaves" name "undefined after it."
::method uninitialised
  use arg what,hint=""
  call fault "UNINITIALISED","uses" what", which was never given a value",hint
/* Return addresses, kept beside the real stack so a wrong one can be explained. */
::method pushFrame
  use arg returnAddress,sp
  self~set("FRAMES",.AsmFrame~new(self~at("FRAMES"),returnAddress,sp,self~savedRegisters,self~machine~line))
::method popFrame
  use arg found,sp,mnemonic
  if \self~checkAbi then return
  f=self~at("FRAMES")
  if f==.nil then call fault "RETURN_WITHOUT_CALL",mnemonic "has nothing to return to: this code was not called","Leave the program through the environment instead ("self~environment~exitAdvice")."
  if found\==f~returnAddress then do
    d=signed(wrap(f~sp-sp,self~registerSize(self~stackPointer)),self~registerSize(self~stackPointer))
    say_=mnemonic "would jump to" self~machine~where(found)", but the caller's return address is" self~machine~where(f~returnAddress)
    if d>0 then h="The stack still holds" d "byte(s) more than at entry: something pushed was not popped."
    else if d<0 then h="The stack holds" (-d) "byte(s) less than at entry: more was popped than pushed."
    else h="The stack pointer is right, so the return address itself was overwritten."
    call fault "BAD_RETURN",say_,h
  end
  if sp\==f~sp then call fault "BAD_RETURN",mnemonic "finds the right address at the wrong place on the stack"
  do s over f~saved
    now=self~register(s[1])
    if now[1]\==s[2] | now[2]\==s[3] then self~machine~note("ABI_REGISTER",s[1] "is not what it was when this code was called (line" f~line"). The calling convention says it must be preserved.")
  end
  self~set("FRAMES",f~parent)
::method savedRegisters private
  out=.array~new
  if \self~checkAbi then return out
  do n over self~preserved
    v=self~register(n)
    out~append(.array~of(n,v[1],v[2]))
  end
  return out
::method preserved                         /* registers a function must leave as they were */
  return .array~new

::class AsmFrame public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::attribute parent get
::attribute returnAddress get
::attribute sp get
::attribute saved get
::attribute line get
::attribute lastBack get                   /* where the last call made from this frame came back to (dev64); .nil when a chip does not keep it */
::method init
  expose parent returnAddress sp saved line lastBack
  use arg parent,returnAddress,sp,saved,line,lastBack=.nil
::method cameBack                          /* the same frame after a call made from it has returned to this address */
  expose parent returnAddress sp saved line
  use arg address
  return .AsmFrame~new(parent,returnAddress,sp,saved,line,address)

/* ---------- one step on the tape ---------- */
::class AsmStep public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-27"
::attribute number get
::attribute instruction get
::attribute line get
::attribute changes get                    /* flat: module, key, old, new, ... */
::attribute turns get                      /* virtual commands: turns of a loop that this step did in one snap, or 0 */
::method init
  expose number instruction line changes turns
  use arg number,instruction,line,changes,turns=0

/* A place on the tape.  Same role as JournalPoint of oorexx_journal_pointed_state. */
::class AsmTapePoint public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::attribute journalId get
::attribute nodeId get
::attribute step get
::attribute event get                      /* the AsmStep that led here */
::method init
  expose journalId nodeId step event
  use arg journalId,nodeId,step,event
::method string
  expose nodeId
  return nodeId

/* ---------- the machine ---------- */
::class AsmMachine public
::constant module_version "0.1-dev65"
::constant module_lastChanged "2026-12-29"
::attribute cpu get
::attribute memory get                     /* the one with the program */
::attribute memories get                   /* all, in the order the chip names them */
::attribute environment get
::attribute devices get                    /* array, in the order they were attached */
::attribute program get
::attribute status get                     /* READY RETURNED EXITED REFUSED */
::attribute fault get
::attribute lastRefusal get                /* the latest refusal; it stays when the machine is moved on the tape */
::attribute steps get                      /* where the machine stands, 0 is before the first */
::attribute tapeLimit
::attribute notes get
::attribute virtcomm                       /* virtual commands: .true, a chip does a repeated operation that it knows in one snap; .false, element by element */
::attribute snapped                        /* set by the chip during a step: turns of a loop that it did in one snap */
::attribute stopsAt                        /* a directory of addresses where somebody wants to stop, or .nil: no loop is snapped across one */
::attribute watched                        /* .true while somebody watches for a change: then no loop is snapped at all */
::method maySnap                           /* may the chip do the turns of the loop between these addresses in one snap? */
  expose devices stopsAt watched
  use arg lo,hi
  if devices~items>0 | watched then return .false       /* a device counts instructions; a watch wants every change */
  if stopsAt\==.nil then do a over stopsAt~allIndexes
    if a>=lo & a<=hi then return .false
  end
  return .true
::method init
  expose recordedOnly cpu memory memories environment devices program status fault lastRefusal steps tape recorded oldest tapeLimit notes modules controller componentId branch current event virtcomm snapped stopsAt watched
  devices=.array~new; virtcomm=.true; snapped=0; stopsAt=.nil; watched=.false
  use arg cpu,memories,environment,tapeLimit=50000
  if \memories~isA(.array) then memories=.array~of(memories)
  names=cpu~spaces
  if names~items\=memories~items then call fault "MODULES_DO_NOT_FIT",cpu~moduleName "needs" names~items "memories:" names~toString("L",", "),"it was given" memories~items
  do i=1 to names~items; memories[i]~space=names[i]; end
  memory=memories[1]
  if cpu~addressBits>memory~addressBits then call fault "MODULES_DO_NOT_FIT",cpu~moduleName "drives" cpu~addressBits "address lines,",memory~moduleName "has" memory~addressBits
  lastRefusal=.nil; recordedOnly=.false
  program=.nil; status="READY"; fault=.nil; steps=0; notes=.array~new
  tape=.directory~new; recorded=0; oldest=1; controller=.nil; componentId=""; branch=0; current=.nil; event=.nil
  modules=.array~of(cpu)
  do m over memories; modules~append(m); end
  modules~append(environment)
  do m over modules
    m~machine=self
  end
  cpu~memory=memory; cpu~environment=environment
  environment~cpu=cpu; environment~memory=memory
  cpu~connected
::method memoryNamed                       /* "" is the memory with the program */
  expose memory memories
  use arg name
  if name=="" then return memory
  do m over memories
    if m~space==name then return m
  end
  return .nil
::method attach                            /* a device at a window of one of the memories, before the first step */
  expose modules devices steps recorded cpu
  use arg device,base,space="",size="",powerOn=.true
  if \device~isA(.AsmDevice) then call fault "NOT_A_DEVICE","that does not fulfil the contract of a device"
  if powerOn then if recorded>0 then call fault "TOO_LATE","a device is attached before the first step, and the tape holds" recorded
  to=self~memoryNamed(space)
  if to==.nil then call fault "NO_SUCH_MEMORY",cpu~moduleName "has no memory" space,"It has:" cpu~spaces~toString("L",", ")
  if size=="" then size=device~windowSize
  if \base~datatype("W") | \size~datatype("W") then call fault "BAD_WINDOW","a window needs an address and a size"
  if base<0 | size<1 | base+size>256**(cpu~addressBits/8) then call fault "BAD_WINDOW",size "bytes at 0x"d2x(max(0,base)) "do not lie in the memory of this chip"
  h=cpu~hides(space,base,size)
  if h\=="" then call fault "BAD_WINDOW",h
  r=to~map(base,size,"rw",device~moduleName)
  r~device=device; device~machine=self
  modules~append(device); devices~append(device)
  device~connected
  if powerOn then device~powerOn
  return device
::method windowOf                          /* array: memory, region */
  expose memories
  use arg device
  do m over memories
    do r over m~regions; if r~device==device then return .array~of(m,r); end
  end
  return .nil
::method adoptTape                         /* steps that were made elsewhere; from now on this machine only shows them */
  expose tape recorded recordedOnly notes lastRefusal steps
  use arg list,notes,refusal
  do s over list; tape[s~number]=s; end
  recorded=steps+list~items; recordedOnly=.true; lastRefusal=refusal
  return self
::method adopt                             /* a program that is already in memory, after a freeze */
  expose program status fault lastRefusal steps tape recorded oldest notes branch environment
  use arg program,steps
  status="READY"; fault=.nil; lastRefusal=.nil; recorded=steps; oldest=steps+1; branch=branch+1
  tape~empty; notes~empty
  environment~adopted(program)
  self~settle
  return self
::method load
  expose cpu memory environment program status fault lastRefusal steps tape recorded oldest notes branch
  use arg program
  do s over program~segments
    if s~perm=="" then iterate                 /* only names, the chip has the memory anyway */
    to=self~memoryNamed(s~space)
    to~map(s~base,s~size,s~perm,s~name)
    if s~data~length>0 then to~poke(s~base,s~data,s~known)
  end
  environment~prepare(program)
  status="READY"; fault=.nil; lastRefusal=.nil; steps=0; recorded=0; oldest=1; branch=branch+1
  tape~empty; notes~empty
  return self
::method line                              /* source line of the instruction being executed */
  expose current program
  if current==.nil then return 0
  if program==.nil then return 0
  return program~lineAt(current~address)
::method where                             /* an address the way a person says it */
  expose program memory cpu
  use arg address,space=(self~memory~space)
  t=(space "0x"d2x(address))~strip
  s=""
  if program\==.nil then s=program~nameOf(address,space)
  if s=="" then s=cpu~placeName(space,address)
  if s=="" then return t
  return t "("s")"
::method elsewhere                         /* a hint: the address has a name in another memory */
  expose program memories
  use arg address,space
  if program==.nil then return ""
  do m over memories
    if m~space==space then iterate
    s=program~nameOf(address,m~space)
    if s\=="" then return m~space "has" s "at this address:" self~cpu~reachedBy(m~space)"."
  end
  return ""
::method note                              /* something wrong that does not stop the run */
  expose notes steps
  use arg code,message
  f=.AsmFault~new(code,message)
  f~line=self~line; f~step=steps+1
  do n over notes
    if n~code==code then if n~message==message then if n~line==f~line then return
  end
  notes~append(f)

/* One instruction: it is carried out completely, or refused and nothing has changed. */
::method step
  expose recordedOnly cpu status fault lastRefusal steps tape recorded oldest tapeLimit modules devices controller componentId branch current event program snapped environment quickOf cs es
  if recordedOnly then call fault "RECORDED_ONLY","this machine shows a recording and does not run","Use forward, back and goTo; ask for another run to go further."
  if status\="READY" then return .false
  /* For speed (dev63) the program counter and the end are read from the state at once, and the line and the status are worked out
     here as the methods line and settle do it.  Nothing else is different. */
  if \var("quickOf") then quickOf=.nil
  if quickOf\==cpu then do; quickOf=cpu; cs=cpu~stateDirectory; es=environment~stateDirectory; end
  event=.array~new; current=.nil; snapped=0
  before=cs["PC"]
  signal on syntax name refused
  do m over modules
    m~event=event
  end
  current=.nil
  busy=(devices~items>0)
  if busy then current=cpu~pendingInterrupt
  if current==.nil then current=cpu~instructionAt(before)
  if busy then do d over devices; d~begin; end
  cpu~execute(current)
  if busy then do d over devices; d~elapsed; end
  do m over modules
    m~event=.nil
  end
  if cs["PC"]=before then if self~onlyPc(event) then call fault "ENDLESS_LOOP","jumps to itself and changes nothing: this can never end"
  steps=steps+1
  do n=steps to recorded                       /* a different future from here: the old one goes */
    tape~remove(n)
  end
  ln=0; if program\==.nil then ln=program~lineAt(current~address)
  tape[steps]=.AsmStep~new(steps,current,ln,event,snapped)
  recorded=steps
  if recorded-oldest>=tapeLimit then do
    tape~remove(oldest)
    oldest=oldest+1
  end
  fault=.nil
  if es["EXIT"]\==.nil then status="EXITED"; else if cs["PC"]==environment~returnAddress then status="RETURNED"; else status="READY"
  if controller\==.nil then controller~participantChanged(componentId,self~journalPoint,"STEP",.nil)
  return .true
refused:
  co=condition("O")
  do m over modules
    m~event=.nil
  end
  do i=event~items-3 to 1 by -4
    event[i]~putBack(event[i+1],event[i+2])
  end
  fault=faultFrom(co)
  fault~step=steps+1; fault~address=before
  if program\==.nil then do
    fault~line=program~lineAt(before)
    fault~source=program~sourceLine(fault~line)
  end
  status="REFUSED"; lastRefusal=fault
  return .false
/* A run without the tape, for speed (Tom Dyer, 28 December 2026: "we can either elect for step for testing or performance").
 * Each instruction does exactly what a step does with it.  What is left out is the record of the step, which lets it be taken back:
 * so after a sprint the machine cannot go back before the place where the sprint ended, and the steps before the sprint are forgotten too.
 * An instruction that is refused changes nothing, as in a step: what it had changed before the refusal is put back.
 * -> the status, or STEP_LIMIT, or BREAKPOINT, as run gives them. */
::method sprint
  expose recordedOnly cpu status fault lastRefusal steps tape recorded oldest modules devices controller componentId current event program snapped stopsAt environment
  use arg limit=200000,breakpoints=.nil
  if recordedOnly then call fault "RECORDED_ONLY","this machine shows a recording and does not run","Use forward, back and goTo; ask for another run to go further."
  if breakpoints\==.nil then stopsAt=breakpoints
  if status\="READY" then return status
  do n=oldest to recorded; tape~remove(n); end
  start=steps; event=.array~new; busy=(devices~items>0); how=""
  cs=cpu~stateDirectory; es=environment~stateDirectory; back=environment~returnAddress      /* read at once (dev63); what settle does is done here in the same order */
  /* A chip that can do several instructions in one call (executeMany, dev65) is asked to, when no device and no breakpoint
     must be looked at between them.  It says how many it did; what it leaves in the list of events is its last one. */
  many=.false; if \busy then if breakpoints==.nil then many=cpu~hasMethod("executeMany")
  signal on syntax name refused
  do m over modules; m~event=event; end
  do forever
    before=cs["PC"]; event~empty; snapped=0; current=.nil; done=1
    if busy then current=cpu~pendingInterrupt
    if current==.nil then current=cpu~instructionAt(before)
    if busy then do d over devices; d~begin; end
    if many then done=cpu~executeMany(current,limit-(steps-start),back)
    else cpu~execute(current)
    if busy then do d over devices; d~elapsed; end
    if done=1 then if cs["PC"]=before then if self~onlyPc(event) then call fault "ENDLESS_LOOP","jumps to itself and changes nothing: this can never end"
    steps=steps+done
    fault=.nil
    if es["EXIT"]\==.nil then status="EXITED"; else if cs["PC"]==back then status="RETURNED"; else status="READY"
    if status\="READY" then leave
    if breakpoints\==.nil then if breakpoints~hasIndex(cpu~pc) then do; how="BREAKPOINT"; leave; end
    if steps-start>=limit then do; how="STEP_LIMIT"; leave; end
  end
  do m over modules; m~event=.nil; end
  recorded=steps; oldest=steps+1
  if controller\==.nil then controller~participantChanged(componentId,self~journalPoint,"STEP",.nil)
  if how\=="" then return how
  return status
refused:
  co=condition("O")
  do m over modules; m~event=.nil; end
  do i=event~items-3 to 1 by -4
    event[i]~putBack(event[i+1],event[i+2])
  end
  recorded=steps; oldest=steps+1
  fault=faultFrom(co)
  fault~step=steps+1; fault~address=before
  if program\==.nil then do
    fault~line=program~lineAt(before)
    fault~source=program~sourceLine(fault~line)
  end
  status="REFUSED"; lastRefusal=fault
  return status
::method onlyPc private
  expose cpu
  use arg e
  do i=1 to e~items by 4
    if e[i]\==cpu | e[i+1]\=="PC" then return .false
  end
  return .true
/* More input from the host while the program runs (dev64).  It is added behind what is there.  A machine that was refused with
   WAITS_INPUT is ready again; the next step does the read that waited. */
::method giveInput
  expose environment status fault
  use strict arg text
  environment~moreBytes(text)
  if status="REFUSED" then if fault\==.nil then if fault~code=="WAITS_INPUT" then self~settle
::method settle private                    /* status follows from the state, so it survives rewinding */
  expose environment cpu status fault
  fault=.nil
  if environment~at("EXIT")\==.nil then status="EXITED"
  else if cpu~pc==environment~returnAddress then status="RETURNED"
  else status="READY"
::method run                               /* until the end, a refusal, a breakpoint or the limit */
  expose status steps fault cpu stopsAt
  use arg limit=200000,breakpoints=.nil
  if breakpoints\==.nil then stopsAt=breakpoints
  start=steps
  do forever
    if \self~step then return status
    if status\="READY" then return status
    if breakpoints\==.nil then if breakpoints~hasIndex(cpu~pc) then return "BREAKPOINT"
    if steps-start>=limit then return "STEP_LIMIT"
  end
::method back
  expose steps tape oldest fault status
  if status="REFUSED" then do                  /* the refused instruction changed nothing */
    self~settle
    return .true
  end
  if steps<oldest then return .false
  c=tape[steps]~changes
  do i=c~items-3 to 1 by -4
    c[i]~putBack(c[i+1],c[i+2])
  end
  steps=steps-1
  self~settle
  return .true
::method forward                           /* replay from the tape, nothing is recomputed */
  expose steps recorded tape
  if steps>=recorded then return .false
  steps=steps+1
  c=tape[steps]~changes
  do i=1 to c~items by 4
    c[i]~putBack(c[i+1],c[i+3])
  end
  self~settle
  return .true
::method goTo
  expose steps oldest recorded
  use arg target
  if target<oldest-1 | target>recorded then return .false
  do while steps>target; self~back; end
  do while steps<target; self~forward; end
  return .true
::method poke                              /* change something by hand: a step of its own */
  expose recordedOnly recorded steps tape event modules status
  use arg module,key,value
  if recordedOnly then call fault "RECORDED_ONLY","this machine shows a recording and cannot be changed","Ask for another run with a fault in it."
  if status="REFUSED" then self~settle
  event=.array~new
  do m over modules; m~event=event; end
  if module~isA(.AsmMemory) then module~poke(key,value)
  else module~setRegister(key,value)
  do m over modules; m~event=.nil; end
  steps=steps+1
  do n=steps to recorded; tape~remove(n); end
  tape[steps]=.AsmStep~new(steps,.nil,0,event)
  recorded=steps
  self~settle
::method again                             /* the host calls the program once more in the same job: a step of its own.  What the environment keeps, stays */
  expose recordedOnly recorded steps tape event modules status environment program
  if recordedOnly then call fault "RECORDED_ONLY","this machine shows a recording and does not run"
  if status\=="RETURNED" then call fault "BAD_COMMAND","the program cannot be called once more: the machine is" status,"A program that has returned to its caller can be called again; one that ended the process, or was refused, cannot."
  event=.array~new
  do m over modules; m~event=event; end
  signal on syntax name notAgain
  environment~again(program)
  do m over modules; m~event=.nil; end
  steps=steps+1
  do n=steps to recorded; tape~remove(n); end
  tape[steps]=.AsmStep~new(steps,.nil,0,event)
  recorded=steps
  self~settle
  return
notAgain:
  do m over modules; m~event=.nil; end
  do i=event~items-3 to 1 by -4; event[i]~putBack(event[i+1],event[i+2]); end
  raise propagate
::method recordedSteps
  expose recorded
  return recorded
::method oldestStep
  expose oldest
  return oldest
::method tapeAt
  expose tape
  use arg n
  return tape[n]
::method lastChange                        /* the step that last wrote a register, flag or byte */
  expose steps oldest tape
  use arg module,key
  mem=module~isA(.AsmMemory); dev=module~isA(.AsmDevice)
  do n=steps to oldest by -1
    c=tape[n]~changes
    do i=1 to c~items by 4
      if c[i]\==module then iterate
      if mem then do
        if \c[i+1]~datatype("W") then iterate
        if key>=c[i+1] then if key<c[i+1]+c[i+3]~length%2 then return tape[n]
      end
      else if dev then do; if module~changedIn(key,c[i+1],c[i+2],c[i+3]) then return tape[n]; end
      else if c[i+1]==key then return tape[n]
    end
  end
  return .nil
/* The four messages of a JournalPointedState participant, so a StateOfNationController of
 * oorexx_journal_pointed_state can checkpoint and rewind a machine among other components. */
::method journalPoint
  expose steps branch tape
  if steps<self~oldestStep then return .AsmTapePoint~new("ASM",branch"."steps,steps,.nil)
  return .AsmTapePoint~new("ASM",branch"."steps,steps,tape[steps])
::method journalCanMoveTo
  expose oldest recorded tape
  use arg p
  if \p~isA(.AsmTapePoint) then return .false
  if p~step<oldest-1 | p~step>recorded then return .false
  if p~step=0 | p~event==.nil then return .true
  if p~step=oldest-1 then return .false
  return tape[p~step]==p~event                /* the same step, not another with its number */
::method journalMoveTo
  use arg p,notify=.true
  if \self~journalCanMoveTo(p) then call fault "TAPE_POINT_GONE","that point is no longer on the tape"
  self~goTo(p~step)
  return self~journalPoint
::method journalAttachController
  expose controller componentId
  use arg controller,componentId
  return self
::method journalDetachController
  expose controller componentId
  controller=.nil; componentId=""
  return self
