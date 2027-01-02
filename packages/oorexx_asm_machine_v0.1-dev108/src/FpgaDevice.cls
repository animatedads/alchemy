/* FpgaDevice.cls - an FPGA at a window of addresses: the fabric, its bus, its pins, and its place on the tape.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *
 *   fpga=.FpgaDevice~new(text,cells)            text: a netlist, see FpgaFabric.cls
 *   machine~attach(fpga,address,space)          any chip, any of its memories
 *
 * The bus is Wishbone B4, classic cycles (OpenCores, public domain).  The design is the slave; the ports are found by
 * their published names, with the usual prefixes: clk_i rst_i cyc_i stb_i we_i adr_i dat_i dat_o sel_i ack_o err_o rty_o,
 * also wb_adr_i, i_wb_addr and the like.  Needed: stb_i or cyc_i, ack_o, and data.  Every other port is a pin: set an
 * input by hand or leave it unknown.
 *
 * Time: every clock of the chip, or every instruction where the chip file has no clocks, is clocksPerUnit clocks of
 * the design.  A transfer takes the clocks the design needs, and they count.  A run is repeatable to the last clock.
 *
 * State, all of it on the tape:  Q the flip-flops, Rn.a a word of block RAM, PIN.name an input, CLOCKS, SEEN the
 * chip's own clock at the last step, BUS the last transfer in words. */
::requires "FpgaFabric.cls"
::options digits 45

::class FpgaDevice public subclass AsmDevice
::constant module_version "0.1-dev44"
::constant module_lastChanged "2026-12-28"
::attribute fabric get
::attribute text get
::attribute wordBytes get                  /* width of the data port */
::attribute patience                       /* clocks to wait for an answer */
::method stateSchemaName class
  return "FPGA_WISHBONE/1"
::method stateSchema
  return self~class~stateSchemaName
::method init
  expose fabric text clocksPerUnit words patience stale used order
  use arg text,cells,clocksPerUnit=1,words=.false
  if \clocksPerUnit~datatype("W") | clocksPerUnit<0 | clocksPerUnit>1000 then call fault "BAD_OPTION","clocks for each unit of time are 0 to 1000, not" clocksPerUnit
  fabric=.FpgaFabric~new(text,cells); fabric~owner=self
  self~init:super("the FPGA" fabric~name,"fpga")
  patience=1000; stale=.false; used=0
  self~ports
  order=fabric~stateNames
  self~registersByName
  self~set("Q",fabric~state); self~set("CLOCKS",0); self~set("SEEN",0)

/* ---------- which port is which ---------- */
::method ports private
  expose fabric clk rst cyc stb we adr datIn datOut sel ack err rty wordBytes pins outs adrLow windowBits words
  clk=0; rst=0; cyc=0; stb=0; we=0; ack=0; err=0; rty=0
  adr=.array~new; datIn=.array~new; datOut=.array~new; sel=.array~new; adrLow=.array~new
  pins=.directory~new; outs=.directory~new
  do n over fabric~inputs
    parse value bitName(n) with base "0"x i
    if n==fabric~clockName then do; clk=fabric~netOf(n); iterate; end
    select case self~role(base)
      when "clk_i" then do; clk=fabric~netOf(n); end
      when "rst_i" then rst=self~single(n,rst)
      when "cyc_i" then cyc=self~single(n,cyc)
      when "stb_i" then stb=self~single(n,stb)
      when "we_i" then we=self~single(n,we)
      when "adr_i" then do; if i=="" then i=0; adr~append(fabric~netOf(n)); adrLow~append(i); end
      when "dat_i" then self~into(datIn,n,i)
      when "sel_i" then self~into(sel,n,i)
      otherwise self~vector(pins,base,n,i)
    end
  end
  do n over fabric~outputs
    parse value bitName(n) with base "0"x i
    select case self~role(base)
      when "ack_o" then ack=self~single(n,ack)
      when "err_o" then err=self~single(n,err)
      when "rty_o" then rty=self~single(n,rty)
      when "dat_o" then self~into(datOut,n,i)
      when "stall_o" then nop
      otherwise self~vector(outs,base,n,i)
    end
  end
  h="The names are those of Wishbone B4: clk_i rst_i cyc_i stb_i we_i adr_i dat_i sel_i, and dat_o ack_o."
  if stb=0 & cyc=0 then call fault "NO_BUS","the design" fabric~name "has no strobe: neither stb_i nor cyc_i",h
  if ack=0 then call fault "NO_BUS","the design" fabric~name "has no ack_o, so nobody could tell when a transfer is over",h
  if datIn~items=0 & datOut~items=0 then call fault "NO_BUS","the design" fabric~name "has neither dat_i nor dat_o",h
  if datIn~items>0 & we=0 then call fault "NO_BUS","the design" fabric~name "takes data and has no we_i",h
  w=max(datIn~items,datOut~items)
  if wordpos(w,"8 16 32 64")=0 then call fault "NO_BUS","the data port has" w "bits; 8, 16, 32 and 64 are possible"
  if datIn~items>0 & datOut~items>0 & datIn~items\=datOut~items then call fault "NO_BUS","dat_i has" datIn~items "bits and dat_o has" datOut~items
  wordBytes=w%8
  do list over .array~of(datIn,datOut,sel)
    do i=1 to list~items; if list[i]==.nil then call fault "NO_BUS","bit" i-1 "of a port is missing"; end
  end
  if sel~items>0 & sel~items\=wordBytes then call fault "NO_BUS","sel_i has" sel~items "bits, and the data port has" wordBytes "bytes"
  windowBits=0
  do i over adrLow; if i>63 then call fault "NO_BUS","adr_i has a bit" i; end
  do i over adrLow; windowBits=max(windowBits,i+1); end
::method role private                      /* the published name behind the habits of designers */
  use arg n
  n=n~lower
  if n~left(2)=="i_" | n~left(2)=="o_" then n=n~substr(3)"_"n~left(1)
  if n~left(4)=="wbs_" then n=n~substr(5)
  else if n~left(3)=="wb_" then n=n~substr(4)
  select case n
    when "clk", "clock", "clock_i" then return "clk_i"
    when "rst", "reset", "reset_i" then return "rst_i"
    when "addr_i" then return "adr_i"
    when "data_i" then return "dat_i"
    when "data_o" then return "dat_o"
    otherwise return n
  end
::method single private
  expose fabric
  use arg n,was
  if was>0 then call fault "NO_BUS","two ports could be" self~role(n)
  return fabric~netOf(n)
::method into private
  expose fabric
  use arg list,n,i
  if i=="" then i=0
  if list[i+1]\==.nil then call fault "NO_BUS","two ports could be" n
  list[i+1]=fabric~netOf(n)
::method vector private                    /* a pin or output of one or more bits */
  expose fabric
  use arg where,base,n,i
  if i=="" then i=0
  if where[base]==.nil then where[base]=.array~new
  where[base][i+1]=fabric~netOf(n)
::method registersByName private           /* flip-flops that carry a name a person gave */
  expose order registers bitOf
  registers=.directory~new; bitOf=.array~new; k=0
  do n over order
    k=k+1
    if n~left(1)=="$" | n~pos(".$")>0 | n~pos("_SB_")>0 | n~pos("_DFF")>0 | n~pos("_LUT")>0 | n~pos("_MUX2")>0 then iterate    /* made up by the synthesis */
    if n~pos("_RDATA")+n~pos("_WADDR")+n~pos("_WDATA")+n~pos("_WCLKE")+n~pos("_RADDR")>0 then iterate
    p=n~lastPos("["); i=0; base=n
    if p>0 then if n~right(1)=="]" then if n~substr(p+1,n~length-p-1)~datatype("W") then do; base=n~left(p-1); i=n~substr(p+1,n~length-p-1); end
    if i<0 | i>255 then iterate
    if registers[base]==.nil then registers[base]=.array~new
    registers[base][i+1]=k; bitOf[k]=base
  end

/* ---------- the contract ---------- */
::method windowSize
  expose windowBits wordBytes words
  if windowBits=0 then return wordBytes
  if words then return wordBytes*2**windowBits
  return max(wordBytes,2**windowBits)
::method frozenOptions
  expose text clocksPerUnit words patience
  d=.directory~new; d["text"]=text; d["clocksPerUnit"]=clocksPerUnit; d["words"]=words; d["patience"]=patience
  return d
::method connected
  expose little
  t=self~machine~cpu~instructionSet~byteOrder~lower
  little=(t~word(1)=="little" | t~pos("little")=1)
::method powerOn                           /* reset for two clocks, with the bus at rest */
  expose rst fabric
  self~busAtRest
  if rst>0 then do
    fabric~drive(rst,1); fabric~settle
    fabric~tick; fabric~tick
    fabric~drive(rst,0)
  end
  fabric~settle
  self~set("Q",fabric~state)
::method busAtRest private                 /* a master at rest holds everything at 0 */
  expose cyc stb we adr datIn sel fabric rst
  do i over .array~of(cyc,stb,we,rst); if i>0 then fabric~drive(i,0); end
  do list over .array~of(adr,datIn,sel); do i over list; fabric~drive(i,0); end; end
::method begin
  expose used
  used=0
::method elapsed
  expose used clocksPerUnit fabric stale
  c=self~machine~cpu~at("CYCLES")
  if c==.nil then n=clocksPerUnit
  else do
    n=(c-self~at("SEEN"))*clocksPerUnit; self~set("SEEN",c)
  end
  n=n-used; used=0
  if n<=0 then return
  self~fresh
  stale=.true
  do n
    if \fabric~tick then leave             /* nothing moved, so nothing will */
  end
  self~keep(n)
::method keep private                      /* what the clocks did, onto the tape */
  expose fabric stale
  use arg n
  q=fabric~state
  if q\==self~at("Q") then self~set("Q",q)
  if n>0 then self~set("CLOCKS",self~at("CLOCKS")+n)
  stale=.false
::method ramWord                           /* the fabric reports a word of block RAM */
  use arg key,value
  self~set(key,value)
::method putBack
  expose fabric stale
  use arg key,value
  self~putBack:super(key,value)
  if key~left(1)=="R" then fabric~restoreWord(key,value)
  if wordpos(key,"CLOCKS SEEN BUS")=0 then stale=.true
::method restore
  use arg key,value
  if \self~accepts(key,value) then call fault "BAD_STATE","the FPGA has no state" key "like that"
  self~putBack(key,value)
::method fresh private                     /* the fabric follows the state, after a move on the tape */
  expose fabric stale pins
  if \stale then return
  fabric~restoreState(self~at("Q"))
  self~busAtRest
  do p over pins~allIndexes
    t=self~at("PIN."p); if t==.nil then t=""
    do i=1 to pins[p]~items; if pins[p][i]\==.nil then fabric~drive(pins[p][i],t~substr(i,1,"2")); end
  end
  fabric~settle
  stale=.false
::method accepts
  expose fabric pins order
  use arg key,value
  if key~left(4)=="PIN." then do
    p=key~substr(5)
    if pins[p]==.nil then return .false
    if value==.nil then return .true
    return value~length==pins[p]~last & value~verify("012")=0
  end
  if key=="BUS" then return .true
  if value==.nil then return key~left(1)=="R" & self~ramKey(key)
  select case key
    when "Q" then return value~length=order~items & value~verify("012")=0
    when "CLOCKS", "SEEN" then do; if \value~datatype("W") then return .false; return value>=0; end
    otherwise return self~ramKey(key) & value~length=16 & value~verify("012")=0
  end
::method ramKey private
  expose fabric
  use arg key
  parse var key "R" n "." a
  if \n~datatype("W") | \a~datatype("W") then return .false
  return key=="R"n"."a & n>=1 & n<=fabric~rams~items & a>=0 & a<=255

/* ---------- Wishbone B4, classic single transfers ---------- */
::method busRead                           /* data characters, then known characters */
  expose wordBytes
  use arg offset,count
  data=.mutablebuffer~new; known=.mutablebuffer~new
  do while count>0
    lane=offset//wordBytes; n=min(count,wordBytes-lane)
    got=self~transfer(offset-lane,lane,n,.nil)
    do i=lane to lane+n-1
      b=got~substr(8*self~laneOf(i)+1,8)               /* lowest bit first */
      if b~pos("2")>0 then do; data~append("00"x); known~append("0"); end
      else do; data~append(x2c(b2x(b~reverse))); known~append("1"); end
    end
    offset=offset+n; count=count-n
  end
  return data~string||known~string
::method busWrite
  expose wordBytes
  use arg offset,data,known
  if known=="" then known=copies("1",data~length)
  at=1; count=data~length
  do while count>0
    lane=offset//wordBytes; n=min(count,wordBytes-lane)
    bits=copies("0",8*wordBytes)
    do i=0 to n-1
      if known~subchar(at+i)=="1" then b=x2b(c2x(data~subchar(at+i)))~reverse
      else b="22222222"
      bits=bits~overlay(b,8*self~laneOf(lane+i)+1)
    end
    self~transfer(offset-lane,lane,n,bits)
    offset=offset+n; count=count-n; at=at+n
  end
::method laneOf private                    /* which eight wires carry the byte at this offset of a word */
  expose little wordBytes
  use arg i
  if little then return i
  return wordBytes-1-i
::method transfer private                  /* one cycle; returns dat_o, lowest bit first */
  expose fabric cyc stb we adr adrLow datIn datOut sel ack err rty wordBytes words patience stale used
  use arg offset,lane,n,bits
  write=(bits\==.nil)
  if write & datIn~items=0 then call fault "NO_BUS","writes to" self~moduleName", which has no dat_i"
  if \write & datOut~items=0 then call fault "NO_BUS","reads from" self~moduleName", which has no dat_o"
  if n<wordBytes & sel~items=0 & write then call fault "NO_BYTE_SELECT","writes" n "byte(s) to" self~moduleName", whose" 8*wordBytes"-bit port has no sel_i","Write whole words of" wordBytes "bytes, or give the design sel_i."
  self~fresh
  stale=.true
  if words then a=offset%wordBytes
  else a=offset
  do i=1 to adr~items; fabric~drive(adr[i],a%(2**adrLow[i])//2); end
  do i=0 to sel~items-1; fabric~drive(sel[i+1],0); end
  if sel~items>0 then do i=lane to lane+n-1; fabric~drive(sel[self~laneOf(i)+1],1); end
  if write then do i=1 to datIn~items; fabric~drive(datIn[i],bits~subchar(i)); end
  if we>0 then fabric~drive(we,write)
  if cyc>0 then fabric~drive(cyc,1)
  if stb>0 then fabric~drive(stb,1)
  fabric~settle
  clocks=1
  do forever                               /* the answer is taken at the rising edge that ends the cycle */
    a=fabric~value(ack)
    if err>0 then if fabric~value(err)==1 then call fault "BUS_ERROR",self~moduleName "answers" self~verb_(write) "at offset 0x"d2x(offset) "with err_o"
    if rty>0 then if fabric~value(rty)==1 then call fault "NOT_MODELLED",self~moduleName "asks for a retry with rty_o, and that is not modelled"
    if a==1 then leave
    if a==2 then call fault "UNINITIALISED",self~moduleName "answers with an ack_o nobody can tell","It depends on something that was never given a value: a pin that is not set, or a register without reset."
    if clocks>=patience then call fault "BUS_TIMEOUT",self~moduleName "did not answer" self~verb_(write) "at offset 0x"d2x(offset) "within" patience "clocks"
    if \fabric~tick then call fault "BUS_TIMEOUT",self~moduleName "does not answer" self~verb_(write) "at offset 0x"d2x(offset)": after" clocks "clock(s) nothing in it moves any more","Is there anything at that address in the design?"
    clocks=clocks+1
  end
  got=.mutablebuffer~new
  if \write then do i over datOut; got~append(fabric~value(i)); end
  fabric~tick
  self~busAtRest
  fabric~settle
  used=used+clocks
  if write then shown=bits; else shown=got~string
  t=""
  do i=lane to lane+n-1
    x=byteText(shown~substr(8*self~laneOf(i)+1,8))
    t=t||x
  end
  self~keep(clocks)
  self~set("BUS",self~verb_(write) t "at 0x"d2x(offset+lane) "in" clocks "clock"copies("s",clocks>1))
  return got~string
::method verb_ private
  use arg write
  if write then return "write"
  return "read"

/* ---------- for people ---------- */
::method setRegister                       /* a pin, by hand */
  expose pins fabric stale
  use arg name,value
  if pins[name]==.nil then do
    h="It has none."; if pins~items>0 then h="Pins:" pins~allIndexes~sort~toString("L"," ")
    call fault "NO_SUCH_PIN",name "is not an input pin of" self~moduleName,h
  end
  n=pins[name]~last
  if value=="?" then t=copies("2",n)
  else do
    if \value~datatype("W") then call fault "BAD_VALUE",value "is not a whole number"
    if value<0 | value>=2**n then call fault "BAD_VALUE",name "has" n "bit(s), and" value "does not fit"
    t=""
    do n; t=t||value//2; value=value%2; end
  end
  self~set("PIN."name,t)
  stale=.true
  self~fresh
  stale=.true
  self~keep(0)                             /* an asynchronous reset acts at once */
::method pinNames
  expose pins
  return pins~allIndexes~sort
::method outputNames
  expose outs
  return outs~allIndexes~sort
::method registerNames
  expose registers
  return registers~allIndexes~sort
::method named                             /* a register, output or pin: a number, or bits with ? in them */
  expose registers pins outs fabric
  use arg name
  if registers[name]\==.nil then return self~valueIn(name,self~at("Q"))
  where=outs[name]; if where==.nil then where=pins[name]
  if where==.nil then return .nil
  self~fresh
  t=""
  do i=1 to where~last; if where[i]==.nil then t=t"0"; else t=t||fabric~value(where[i]); end
  return numberText(t)
::method valueIn private
  expose registers
  use arg name,q
  r=registers[name]; t=""
  do i=1 to r~last; if r[i]==.nil then t=t"0"; else t=t||q~subchar(r[i]); end
  return numberText(t)
::method changedIn
  expose registers outs
  use arg name,key,old,new
  if key==("PIN."name) then return .true
  if key\=="Q" | old==.nil | new==.nil then return .false
  if registers[name]==.nil then return .false
  return self~valueIn(name,old)\==self~valueIn(name,new)
::method changeText
  expose bitOf
  use arg key,old,new
  if key=="Q" then do
    seen=.set~new; t=""
    do i=1 to new~length
      if old~subchar(i)==new~subchar(i) then iterate
      n=bitOf[i]
      if n==.nil then iterate
      if seen~hasIndex(n) then iterate
      seen~put(n)
      if t\=="" then t=t", "
      t=t||n self~valueIn(n,old) "->" self~valueIn(n,new)
    end
    return t
  end
  if key=="BUS" then return "bus" new
  if key~left(4)=="PIN." then do
    if old==.nil then old="2"
    return "pin" key~substr(5) numberText(old) "->" numberText(new)
  end
  if key~left(1)=="R" then do
    if old==.nil then do; parse var key "R" n "." a; old=self~fabric~rams[n]~start[a+1]; end
    parse var key "R" n "." a
    return "block RAM" n "word" a":" numberText(old) "->" numberText(new)
  end
  return ""
::method describe                          /* lines for a person */
  expose fabric adr wordBytes
  a=.array~new
  a~append(fabric~name":" fabric~family", " fabric~luts "look-up tables," fabric~tables "fixed cells," fabric~flipFlops "flip-flops," fabric~rams~items "block RAMs")
  a~append("Wishbone B4 slave," 8*wordBytes "bits," self~windowSize "bytes of addresses, clock" fabric~clockName)
  if self~pinNames~items>0 then a~append("Input pins:" self~pinNames~toString("L"," "))
  if self~outputNames~items>0 then a~append("Outputs:" self~outputNames~toString("L"," "))
  if self~registerNames~items>0 then a~append("Registers by name:" self~registerNames~toString("L"," "))
  do n over fabric~notes; a~append("Note:" n); end
  return a
::method statistics
  return self~moduleName":" self~at("CLOCKS") "clocks"

::routine bitName private                  /* "adr_i[3]" -> adr_i and 3; any other name is a name */
  use arg n
  p=n~lastPos("[")
  if p>1 then if n~right(1)=="]" then do
    i=n~substr(p+1,n~length-p-1)
    if i~datatype("W") then if i>=0 & i<=1023 & i~length<5 then return n~left(p-1)||"00"x||i~trunc
  end
  return n"0"x
::routine numberText public                /* bits, lowest first -> a number, or binary with ? where unknown */
  use arg t
  if t~pos("2")=0 then do
    if t~length>400 then return "0x"b2x(t~reverse)
    return x2d(b2x(t~reverse))
  end
  if t~verify("2")=0 then return "?"
  return t~reverse~translate("?","2")"b"
::routine byteText private
  use arg b
  if b~pos("2")>0 then return "??"
  return b2x(b~reverse)
