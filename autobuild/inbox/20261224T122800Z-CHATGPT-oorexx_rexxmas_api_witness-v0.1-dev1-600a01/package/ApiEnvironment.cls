/* Synthetic C library calls, never native library calls.
   Architecture Tom Dyer; ooRexx implementation ChatGPT.
   All mutable values live in the machine's taped AsmModule state. */
::requires "AsmMachines.cls"
::options digits 45
::class ApiMemory public subclass PagedMemory
::attribute api
::method check
  use arg address,count,want
  if self~api\==.nil then self~api~checkHeap(address,count)
  return self~check:super(address,count,want)

::class ApiEnvironment public subclass LinuxEnvironment
::constant heapBase 1610612736
::constant heapSize 1048576
::method init
  use arg failName="",failOrdinal=0
  self~init:super()
  self~set("NEXT",self~heapBase)
  self~set("BLOCKS",0)
  self~set("CALLS",0)
  self~set("FAIL.NAME",failName)
  self~set("FAIL.ORDINAL",failOrdinal)
::method prepare
  use arg program
  self~prepare:super(program)
  self~memory~map(self~heapBase,self~heapSize,"rw","dummy C heap")
::method checkHeap
  use arg address,count
  if count=0 then return
  if address>=self~heapBase+self~heapSize | address+count<=self~heapBase then return
  do i=1 to self~at("BLOCKS")
    parse value self~at("BLOCK."i) with base len live
    if address>=base & address<base+max(1,len) then do
      if live=0 then call fault "API_USE_AFTER_FREE","access to freed allocation" base
      if address+count>base+len then call fault "API_HEAP_BOUNDS","access crosses allocation at" base "of" len "bytes"
      return
    end
  end
  call fault "API_HEAP_BOUNDS","access outside live allocations at" address
::method exactBlock
  use arg address
  do i=1 to self~at("BLOCKS")
    parse value self~at("BLOCK."i) with base len live
    if address=base then do
      if live=0 then call fault "API_DOUBLE_FREE","allocation already freed at" address
      return i
    end
  end
  call fault "API_INVALID_FREE","not an allocation base" address
::method allocation
  use arg n,zero=.false
  base=self~at("NEXT")
  if n>self~heapSize | base+max(n,1)>self~heapBase+self~heapSize then return 0
  i=self~at("BLOCKS")+1
  self~set("BLOCKS",i)
  self~set("BLOCK."i,base n 1)
  /* Guard spacing avoids a one-past pointer becoming the next block's start. */
  self~set("NEXT",base+16*((max(n,1)+15)%16)+16)
  if zero & n>0 then self~memory~write(base,copies("00"x,n))
  return base
::method release
  use arg address
  if address=0 then return
  i=self~exactBlock(address)
  parse value self~at("BLOCK."i) with base len live
  self~set("BLOCK."i,base len 0)
::method arg
  use arg reg,n=8
  return self~needed(reg,n,"dummy C API argument")
::method checkedCount
  use arg n
  if n>self~heapSize then call fault "API_LIMIT","dummy byte operation exceeds 1 MiB"
  return n
::method byteString
  use arg address
  s=""
  do i=0 to self~heapSize-1
    b=self~memory~read(address+i,1)
    if self~memory~known\=="1" then call fault "API_UNINITIALISED","string reads uninitialised byte at" address+i
    if b=="00"x then return s
    s=s||b
  end
  call fault "API_LIMIT","unterminated string exceeded limit"
::method trap
  id=self~needed("RAX",8,"dummy API number")
  if id<9000 | id>9009 then do
    self~trap:super
    return
  end
  name=word("malloc calloc realloc free memcpy memmove memset strlen strcpy strcat",id-8999)
  ordinal=self~at("ORD."name)
  if ordinal==.nil then ordinal=0
  ordinal=ordinal+1
  self~set("ORD."name,ordinal)
  seq=self~at("CALLS")+1
  self~set("CALLS",seq)
  fail=(name==self~at("FAIL.NAME") & ordinal=self~at("FAIL.ORDINAL"))
  a=self~arg("RDI")
  r=0
  select
    when name="malloc" then do
      if \fail then r=self~allocation(a)
    end
    when name="calloc" then do
      n=a*self~arg("RSI")
      if \fail then if n<2**64 then r=self~allocation(n,.true)
    end
    when name="realloc" then do
      n=self~arg("RSI")
      if a\=0 then do
        i=self~exactBlock(a)
        parse value self~at("BLOCK."i) with base oldLen live
      end
      if \fail then do
        /* LP64 profile: realloc(p,0) frees p and returns NULL. */
        if n=0 & a\=0 then self~release(a)
        else do
          r=self~allocation(n)
          if r\=0 & a\=0 then do
            ncopy=min(n,oldLen)
            if ncopy>0 then do
              d=self~memory~read(a,ncopy)
              k=self~memory~known
              self~memory~write(r,d,k)
            end
            self~release(a)
          end
        end
      end
    end
    when name="free" then self~release(a)
    when name="memcpy" | name="memmove" then do
      b=self~arg("RSI"); n=self~checkedCount(self~arg("RDX"))
      if n>0 then do
        if name="memcpy" & a<b+n & b<a+n then call fault "API_MEMCPY_OVERLAP","source and destination overlap"
        d=self~memory~read(b,n); k=self~memory~known
        self~memory~write(a,d,k)
      end
      r=a
    end
    when name="memset" then do
      b=self~arg("RSI",4); n=self~checkedCount(self~arg("RDX"))
      if n>0 then self~memory~write(a,copies(d2c(b//256),n))
      r=a
    end
    when name="strlen" then r=self~byteString(a)~length
    when name="strcpy" | name="strcat" then do
      b=self~arg("RSI"); s=self~byteString(b)
      dest=a
      if name="strcat" then dest=a+self~byteString(a)~length
      n=s~length+1
      if dest<b+n & b<dest+n then call fault "API_STRING_OVERLAP","source and destination overlap"
      self~memory~write(dest,s||"00"x)
      r=a
    end
    otherwise call fault "API_UNSUPPORTED",name
  end
  self~set("CALL."seq,name ordinal a r fail)
  self~cpu~setRegister("RAX",r)
::method callTrace
  t=""
  do i=1 to self~at("CALLS")
    if i>1 then t=t||";"
    t=t||self~at("CALL."i)
  end
  return t
::method heapSnapshot
  out=""
  do i=1 to self~at("BLOCKS")
    block=self~at("BLOCK."i)
    parse var block base len live
    out=out||block||":"||c2x(self~memory~peek(base,len))||";"
  end
  return out
::method liveBlocks
  n=0
  do i=1 to self~at("BLOCKS")
    parse value self~at("BLOCK."i) with base len live
    n=n+live
  end
  return n
