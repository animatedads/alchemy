/* AsmState.cls - a machine frozen into text, and a fresh machine from that text.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Follows the rules of the estate's KL10_STATE and IBM4361_STATE:
 *   - a versioned contract, record by record, not a dump of ooRexx objects;
 *   - whatever could change how the program goes on is in it, or the machine refuses to freeze;
 *   - the tape, notes and earlier refusals are history and stay out: two machines in the same state give the
 *     same bytes, however they came there;
 *   - a digest over all records, and nothing is accepted that is unknown, repeated, missing or changed.
 * Without a device the text is ASM_MACHINE_STATE 1, byte for byte as before; with devices it is ASM_MACHINE_STATE 2.
 *   state=.AsmState~new; state~freeze(machine)~save(path); machine2=state~load(path); twin=state~twin(machine) */
::requires "AsmMachines.cls"
::options digits 45

::class AsmFrozenState public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::attribute encoded get
::attribute recordCount get
::attribute digest get
::method init
  expose encoded recordCount digest
  use strict arg encoded,recordCount,digest
::method save
  expose encoded
  use strict arg path
  s=.stream~new(path); s~open("write replace")
  if s~state\="READY" then call fault "NO_FILE","cannot write" path
  s~charout(encoded); s~close
  return self

::class AsmState public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::constant schemaId "ASM_MACHINE_STATE/1"
::method isState class
  use arg text
  return text~left(20)=="ASM_MACHINE_STATE 1"||"0A"x | text~left(20)=="ASM_MACHINE_STATE 2"||"0A"x
::method freeze
  use strict arg machine
  if \machine~isA(.AsmMachine) then call fault "NOT_FREEZABLE","that is not an assembly machine"
  if machine~program==.nil then call fault "NOT_FREEZABLE","no program is loaded"
  o=.array~new; cpu=machine~cpu; env=machine~environment; program=machine~program
  chip=cpu~instructionSet~chip
  if cpu~class\==.AsmMachines~newCpu(chip)~class then call fault "NOT_FREEZABLE","the CPU module" cpu~class~id "has no codec in" self~schemaId
  schema="STANDARD"
  if env~class\==.AsmMachines~newEnvironment(cpu)~class then do
    if \env~hasMethod("STATESCHEMA") then call fault "NOT_FREEZABLE","the environment" env~class~id "has no codec: it does not answer stateSchema","Give it stateSchema, frozenOptions and restoreOptions, keep everything else in set(), and pass a fresh one to load or thaw."
    schema=env~stateSchema
  end
  o~append("ASM_MACHINE_STATE" 1+(machine~devices~items>0))
  o~append("CHIP" chip); o~append("ENVIRONMENT" self~token(schema)); o~append("MACHINE" machine~steps machine~tapeLimit)
  self~options(o,"CPU",cpu); self~options(o,"ENV",env)
  self~values(o,"CPU",cpu); self~values(o,"ENV",env)
  i=0
  do m over machine~memories
    i=i+1; kind=self~memoryKind(m)
    o~append("MEMORY" i kind self~token(m~space) m~addressBits)
    if kind="cache" then self~values(o,"MEM"i,m)
    do r over self~inOrder(m~regions,"BASE")
      if r~device\==.nil then iterate                  /* its DEVICE record maps it */
      o~append("REGION" i d2x(r~base) r~top-r~base r~perm self~token(r~name))
    end
    do page over m~pagesInUse
      raw=m~peek(page,256); k=raw~substr(257)
      if k~pos("1")>0 then o~append("PAGE" i d2x(page) c2x(raw~left(256)) b2x(k))
    end
  end
  i=0
  do d over machine~devices
    i=i+1; w=machine~windowOf(d)
    o~append("DEVICE" i self~token(d~stateSchema) self~token(w[1]~space) d2x(w[2]~base) w[2]~top-w[2]~base)
    self~options(o,"DEV"i,d); self~values(o,"DEV"i,d)
  end
  o~append("PROGRAM" d2x(program~entry) self~token(program~entryName) program~startsProcess program~source~items program~listing~items)
  n=0
  do t over program~source; n=n+1; o~append("SOURCE" n self~token(t)); end
  do s over program~segments; o~append("SEGMENT" d2x(s~base) s~size self~token(s~perm) self~token(s~name) self~token(s~space)); end
  do n over program~symbols~allIndexes~sort; o~append("SYMBOL" self~token(n) d2x(program~symbols[n]) self~token(program~spaces[n])); end
  do f over program~functions; o~append("FUNCTION" self~token(f[1]) d2x(f[2]) f[3]); end
  do l over program~listing
    b="reserved"
    if \l~bytes~isA(.AsmReserve) then b=self~token(l~bytes)
    o~append("LINE" l~number d2x(l~address) l~length l~isCode self~token(l~space) self~token(l~group) self~token(l~label) b)
  end
  o~append("COUNT" o~items+1)
  h=sha256(o)
  o~append("STATESHA256" h); o~append("END")
  return .AsmFrozenState~new(o~makestring("L","0A"x)||"0A"x,o~items,h)
::method save
  use strict arg machine,path
  return self~freeze(machine)~save(path)
::method twin                              /* a second machine in the same state, for another future */
  use strict arg machine
  return self~thaw(self~freeze(machine)~encoded)
::method load
  use arg path,environment=.nil
  s=.stream~new(path)
  if s~query("exists")=="" then call fault "NO_FILE","there is no file" path
  s~open("read"); t=s~charin(1,s~chars); s~close
  return self~thaw(t,environment)
/* names and texts: =text when it is one plain word, #hex otherwise */
::method token private
  use arg t
  t=t~string
  if t\=="" then if t~verify(xrange("21"x,"7E"x))=0 then return "="t
  return "#"c2x(t)
::method untoken private
  use arg t
  if t~left(1)=="=" then return t~substr(2)
  if t~left(1)\=="#" then self~wrong("a text starts with neither = nor #")
  h=t~substr(2)
  if h=="" then return ""
  if \h~datatype("X") | h~length//2\=0 then self~wrong("a text is not hexadecimal")
  return x2c(h)
::method wrong private
  use arg text
  call fault "BAD_STATE",text,"The file is damaged, or was not written by this version."
::method memoryKind private
  use arg m
  if m~class==.PagedMemory then return "paged"
  if m~class==.SparseMemory then return "sparse"
  if m~class==.CacheMemory then if m~inner~class==.PagedMemory then return "cache"
  call fault "NOT_FREEZABLE","the memory module" m~class~id "has no codec in" self~schemaId
::method options private
  use arg o,who,module
  d=module~frozenOptions
  do k over d~allIndexes~sort; o~append("OPTION" who self~token(k) self~token(d[k])); end
::method values private
  use arg o,who,module
  do k over module~stateKeys~sort
    v=module~at(k)
    if v==.nil then iterate
    if k=="BUS" then if module~isA(.AsmDevice) then iterate      /* the last transfer is history */
    if v~isA(.AsmFrame) then self~frames(o,v)
    else if \v~isA(.String) then call fault "NOT_FREEZABLE","the state" k "of" module~moduleName "is a" v~class~id", and there is no codec for that"
    else o~append("SET" who self~token(k) self~token(v))
  end
::method frames private                    /* who called whom, the outermost first */
  use arg o,f
  a=.array~new
  do while f\==.nil; a~append(f); f=f~parent; end
  do i=a~items to 1 by -1
    f=a[i]; n=a~items-i+1
    t="FRAME" n f~returnAddress f~sp f~line; if f~lastBack\==.nil then t=t f~lastBack
    o~append(t)
    do s over f~saved; o~append("SAVED" n self~token(s[1]) s[2] self~token(s[3])); end
  end
::method inOrder private
  use arg list,by
  d=.directory~new; keys=.array~new
  do x over list; k=x~send(by)~right(25,"0"); d[k]=x; keys~append(k); end
  out=.array~new
  do k over keys~sort; out~append(d[k]); end
  return out
::method thaw                              /* text -> a fresh machine, ready for its next step */
  use arg text,environment=.nil,checked=.false     /* checked: the carrier has already compared a digest */
  if \self~class~isState(text) then self~wrong("this is not" self~schemaId)
  a=text~makearray("0A"x)
  n=a~items
  if n<5 | text~right(1)\=="0A"x then self~wrong("the state is cut short")
  if a[n]\=="END" | a[n-1]~word(1)\=="STATESHA256" | a[n-1]~words\=2 then self~wrong("the state has no end")
  h=a[n-1]~word(2); a~delete(n); a~delete(n-1)
  if \checked then if sha256(a)\==h then self~wrong("the digest does not agree: a record was changed")
  if a[a~items]\=="COUNT" a~items then self~wrong("the number of records is not" a~items)
  signal on syntax name broken
  return self~rebuild(a,environment)
broken:
  co=condition("O"); f=faultFrom(co)
  if f~code=="INTERNAL_ERROR" then self~wrong("a record cannot be read:" co~message)
  raise syntax 93.900 array(f)
::method rebuild private
  use arg a,environment
  once=.set~new; sets=.directory~new; frames=.array~new; memories=.array~new; regions=.array~new; pages=.array~new; settings=.array~new; devices=.array~new
  program=.AsmProgram~new; chip=""; lines=0; sources=0
  do i=2 to a~items-1
    l=a[i]; tag=l~word(1); w=l~words
    select case tag
      when "CHIP", "ENVIRONMENT", "MACHINE", "PROGRAM" then do
        if once~hasIndex(tag) then self~wrong(tag "is there twice")
        once~put(tag)
        select case tag
          when "CHIP" then parse var l . chip
          when "ENVIRONMENT" then schema=self~untoken(l~word(2))
          when "MACHINE" then parse var l . steps tapeLimit
          otherwise do; parse var l . e name process sources lines; program~entry=x2d(e); program~entryName=self~untoken(name); program~startsProcess=process; end
        end
      end
      when "OPTION" then settings~append(l)
      when "SET" then do
        self~fresh(once,l~subword(1,3))
        who=l~word(2)
        if sets[who]==.nil then sets[who]=.directory~new
        sets[who][self~untoken(l~word(3))]=self~untoken(l~word(4))
      end
      when "FRAME" then do
        if l~word(2)\=frames~items+1 then self~wrong("the calls are out of order")
        b=.nil; if l~words>5 then b=l~word(6)
        frames~append(.array~of(l~word(3),l~word(4),l~word(5),.array~new,b))
      end
      when "SAVED" then do
        if l~word(2)\=frames~items then self~wrong("a saved register belongs to no call")
        frames[frames~items][4]~append(.array~of(self~untoken(l~word(3)),l~word(4),self~untoken(l~word(5))))
      end
      when "MEMORY" then do
        if l~word(2)\=memories~items+1 then self~wrong("the memories are out of order")
        if wordpos(l~word(3),"paged sparse cache")=0 then self~wrong("the memory" l~word(3) "is unknown")
        m=.AsmMachines~newMemory(l~word(3)); m~space=self~untoken(l~word(4)); m~addressBits=l~word(5)
        memories~append(m)
      end
      when "REGION" then do; self~fresh(once,l~subword(1,3)); regions~append(l); end
      when "DEVICE" then do
        if a[1]~word(2)<2 then self~wrong("a device needs ASM_MACHINE_STATE 2")
        if l~word(2)\=devices~items+1 | w\=6 then self~wrong("the devices are out of order")
        devices~append(l)
      end
      when "PAGE" then do
        self~fresh(once,l~subword(1,3))
        if l~word(4)~length\=512 | l~word(5)~length\=64 then self~wrong("a page has the wrong size")
        pages~append(l)
      end
      when "SOURCE" then do
        if l~word(2)\=program~source~items+1 then self~wrong("the source is out of order")
        program~source~append(self~untoken(l~word(3)))
      end
      when "SEGMENT" then program~segments~append(.AsmSegment~new(x2d(l~word(2)),l~word(3),self~untoken(l~word(4)),self~untoken(l~word(5)),"","",self~untoken(l~word(6))))
      when "SYMBOL" then do
        n=self~untoken(l~word(2)); self~fresh(once,"SYMBOL" n)
        program~symbols[n]=x2d(l~word(3)); program~spaces[n]=self~untoken(l~word(4))
      end
      when "FUNCTION" then program~functions~append(.array~of(self~untoken(l~word(2)),x2d(l~word(3)),l~word(4)))
      when "LINE" then do
        x=.AsmLine~new(l~word(2),""); x~address=x2d(l~word(3)); x~length=l~word(4); x~isCode=l~word(5)
        x~space=self~untoken(l~word(6)); x~group=self~untoken(l~word(7)); x~label=self~untoken(l~word(8))
        if l~word(9)=="reserved" then x~bytes=.AsmReserve~new(x~length)
        else x~bytes=self~untoken(l~word(9))
        program~listing~append(x)
        if x~isCode then program~mark(x~address,x~number)
      end
      otherwise self~wrong("the record" tag "is unknown")
    end
  end
  do t over .array~of("CHIP","ENVIRONMENT","MACHINE","PROGRAM"); if \once~hasIndex(t) then self~wrong(t "is missing"); end
  if program~source~items\=sources | program~listing~items\=lines then self~wrong("part of the program is missing")
  program~chip=chip
  cpu=.AsmMachines~newCpu(chip)
  if schema=="STANDARD" then environment=.AsmMachines~newEnvironment(cpu)
  else do
    if environment==.nil then call fault "BAD_STATE","this state needs the environment" schema,"Pass a fresh one: load(path,environment)."
    if \environment~hasMethod("STATESCHEMA") then self~wrong("the environment given has no stateSchema")
    if environment~stateSchema\==schema then self~wrong("the state needs the environment" schema", not" environment~stateSchema)
  end
  machine=.AsmMachine~new(cpu,memories,environment,tapeLimit)
  modules=.directory~new; modules["CPU"]=cpu; modules["ENV"]=environment
  do i=1 to memories~items; modules["MEM"i]=memories[i]; end
  do l over regions; memories[l~word(2)]~map(x2d(l~word(3)),l~word(4),l~word(5),self~untoken(l~word(6))); end
  given=.directory~new
  do l over settings
    if given[l~word(2)]==.nil then given[l~word(2)]=.directory~new
    given[l~word(2)][self~untoken(l~word(3))]=self~untoken(l~word(4))
  end
  do l over devices
    who="DEV"l~word(2); schema=self~untoken(l~word(3)); d=.nil
    if given[who]\==.nil then d=.AsmMachines~newDevice(schema,given[who])
    if d==.nil then self~wrong("there is no codec for the device" schema)
    machine~attach(d,x2d(l~word(5)),self~untoken(l~word(4)),l~word(6),.false)
    modules[who]=d
  end
  do l over pages; memories[l~word(2)]~change(x2d(l~word(3)),x2c(l~word(4))||x2b(l~word(5))); end
  do who over sets~allIndexes; if modules[who]==.nil then self~wrong("there is no module" who); end
  do who over modules~allIndexes
    m=modules[who]
    if \m~isA(.AsmMemory), \m~isA(.AsmDevice) then do k over m~stateKeys; m~putBack(k,.nil); end
    if sets[who]\==.nil then do k over sets[who]~allIndexes; m~restore(k,sets[who][k]); end
  end
  do who over .array~of("CPU","ENV"); if given[who]\==.nil then modules[who]~restoreOptions(given[who]); end
  f=.nil
  do x over frames; f=.AsmFrame~new(f,x[1],x[2],x[4],x[3],x[5]); end
  if f\==.nil then cpu~restore("FRAMES",f)
  return machine~adopt(program,steps)
::method fresh private
  use arg once,key
  if once~hasIndex(key) then self~wrong(key "is there twice")
  once~put(key)

/* SHA-256 of an array of lines, each ended by a line feed */
::routine sha256 public
  use arg lines
  out=.array~new
  signal on syntax name slow
  signal on failure name slow
  signal on error name slow
  address system "sha256sum" with input using (lines) output using (out)
  if out~items>0 then do
    h=out[1]~word(1)~upper
    if h~length=64 then if h~datatype("X") then return h
  end
slow:
  return sha256Slowly(lines~makestring("L","0A"x)||"0A"x)
::routine sha256Slowly public              /* the same in ooRexx alone, where the host has no sha256sum */
  use arg t
  numeric digits 20
  k="428a2f98 71374491 b5c0fbcf e9b5dba5 3956c25b 59f111f1 923f82a4 ab1c5ed5 d807aa98 12835b01 243185be 550c7dc3 72be5d74 80deb1fe 9bdc06a7 c19bf174 e49b69c1 efbe4786 0fc19dc6 240ca1cc 2de92c6f 4a7484aa 5cb0a9dc 76f988da 983e5152 a831c66d b00327c8 bf597fc7 c6e00bf3 d5a79147 06ca6351 14292967 27b70a85 2e1b2138 4d2c6dfc 53380d13 650a7354 766a0abb 81c2c92e 92722c85 a2bfe8a1 a81a664b c24b8b70 c76c51a3 d192e819 d6990624 f40e3585 106aa070 19a4c116 1e376c08 2748774c 34b0bcb5 391c0cb3 4ed8aa4a 5b9cca4f 682e6ff3 748f82ee 78a5636f 84c87814 8cc70208 90befffa a4506ceb bef9a3f7 c67178f2"
  ks=.array~new
  do x over k~makearray(" "); ks~append(x2d(x)); end
  h=.array~new
  do x over "6a09e667 bb67ae85 3c6ef372 a54ff53a 510e527f 9b05688c 1f83d9ab 5be0cd19"~makearray(" "); h~append(x2d(x)); end
  long=t~length; t=t"80"x; t=t||copies("00"x,(56-t~length//64+64)//64)d2c(long*8,8); m=4294967296
  do at=1 to t~length by 64
    w=.array~new(64)
    do i=1 to 16; w[i]=c2d(t~substr(at+4*i-4,4)); end
    do i=17 to 64
      x=w[i-15]; y=w[i-2]
      w[i]=(w[i-16]+c2d(bitxor(bitxor(turn(x,7),turn(x,18)),d2c(x%8,4)))+w[i-7]+c2d(bitxor(bitxor(turn(y,17),turn(y,19)),d2c(y%1024,4))))//m
    end
    a=h[1]; b=h[2]; c=h[3]; d=h[4]; e=h[5]; f=h[6]; g=h[7]; z=h[8]
    do i=1 to 64
      ec=d2c(e,4); ac=d2c(a,4); bc=d2c(b,4); cc=d2c(c,4)
      p=(z+c2d(bitxor(bitxor(turn(e,6),turn(e,11)),turn(e,25)))+c2d(bitxor(bitand(ec,d2c(f,4)),bitand(bitxor(ec,"FFFFFFFF"x),d2c(g,4))))+ks[i]+w[i])//m
      q=c2d(bitxor(bitxor(turn(a,2),turn(a,13)),turn(a,22)))+c2d(bitxor(bitxor(bitand(ac,bc),bitand(ac,cc)),bitand(bc,cc)))
      z=g; g=f; f=e; e=(d+p)//m; d=c; c=b; b=a; a=(p+q)//m
    end
    do i=1 to 8; h[i]=(h[i]+value(.array~of("a","b","c","d","e","f","g","z")[i]))//m; end
  end
  o=""
  do i=1 to 8; o=o||d2x(h[i],8); end
  return o
::routine turn private
  use arg v,n
  p=2**n
  return d2c(v%p+v//p*(4294967296%p),4)
