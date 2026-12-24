/* FpgaFabric.cls - a configured FPGA, interpreted: look-up tables, flip-flops, carry chains and block RAM.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *
 * A design is a flat netlist in Berkeley BLIF with the usual extensions (.gate .subckt .param .conn), as synthesis
 * programs write it.  The primitives of a maker come from the published .cells files in the folder fpga, which are the
 * single authority as the .isa files are for a chip.  .names and .latch of plain BLIF always work.
 *
 * A net is 0, 1 or 2; 2 means nobody can say.  A 2 may be pessimistic, a 0 or 1 is never wrong.
 * The fabric knows nothing about processors, buses or tapes: FpgaDevice.cls connects it. */
::requires "AsmMachineCore.cls"
::options digits 45

::class FpgaCells public                   /* the published primitives */
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::attribute families get
::method init
  expose cells families
  use arg sources                          /* array of paths, or of arrays of lines */
  cells=.directory~new; families=.array~new
  do s over sources
    if \s~isA(.array) then do
      f=.stream~new(s)
      if f~open("read")\="READY:" then call fault "NO_CELL_FILE","cannot read the primitives in" s
      s=f~arrayin; f~close
    end
    family=""
    do l over s
      parse var l kind name rest
      if kind=="" | kind~left(1)=="#" then iterate
      select case kind
        when "family:" then do; family=name; families~append(family); end
        when "title:", "source:" then nop
        otherwise do
          if cells[name]\==.nil then call fault "BAD_CELL_FILE",name "is there twice"
          cells[name]=.array~of(kind,name,rest~space,family)
        end
      end
    end
  end
::method at
  expose cells
  use arg name
  return cells[name]
::method names
  expose cells
  return cells~allIndexes~sort

::class FpgaFabric public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::attribute name get                       /* .model */
::attribute family get                     /* of the primitives used, or "plain BLIF" */
::attribute luts get
::attribute tables get
::attribute rams get                       /* array of FpgaRam */
::attribute inputs get                     /* names, in the order of the file */
::attribute outputs get
::attribute clockName get                  /* the port that clocks it, or "" */
::attribute notes get                      /* what a reader should know */
::attribute owner                          /* told about every word of block RAM that changes: ramWord(key,value) */
::constant mostBytes 8000000
::constant mostCells 30000

::method init
  expose name family luts tables rams inputs outputs clockName notes owner cells index netName v driver nodes ffs alias ternaries ran
  use arg text,cells
  name=""; family="plain BLIF"; luts=0; tables=0; rams=.array~new; inputs=.array~new; outputs=.array~new
  clockName=""; notes=.array~new; owner=.nil; ternaries=.directory~new
  index=.directory~new; netName=.array~new; v=.array~new; driver=.array~new; alias=.array~new
  nodes=.array~new; ffs=.array~new; ran=.false
  if text~length>self~mostBytes then call fault "TOO_LARGE","the netlist has" text~length "bytes, and" self~mostBytes "are read"
  v[self~net("$false")]=0; v[self~net("$true")]=1; v[self~net("$undef")]=2       /* the first three nets, in this order */
  do i=1 to 3; driver[i]="a constant"; end
  self~read(text)
  if name=="" then call fault "BAD_NETLIST","there is no .model in it","Yosys writes one with: write_blif -gates -attr -param FILE"
  self~order
  self~findClock
  self~start

/* ---------- reading ---------- */
::method net private                       /* its number; made on first use */
  expose index netName v
  use arg n
  i=index[n]
  if i==.nil then do
    i=netName~items+1; index[n]=i; netName[i]=n; v[i]=2
  end
  return i
::method drives private
  expose driver netName
  use arg n,what
  i=self~net(n)
  if i<=3 then return i                    /* yosys defines its constants with .names */
  if driver[i]\==.nil then call fault "TWO_DRIVERS","the net" n "is driven by" driver[i] "and by" what
  driver[i]=what
  return i
::method bad private
  use arg at,text
  f=.AsmFault~new("BAD_NETLIST",text); f~line=at
  raise syntax 93.900 array(f)
::method read private
  expose name inputs outputs nodes ffs rams luts
  use arg text
  if text~verify(xrange("20"x,"FF"x)"0A0D09"x)>0 then self~bad(0,"the file holds control characters: it is not text")
  text=text~translate(" ","09"x)
  whole=""; at=0; from=1; cover=.nil; cell=.nil; ended=.false; count=0
  do l over text~changestr("0D"x,"")~makearray("0A"x)
    at=at+1
    if whole=="" then from=at
    if l~right(1)=="\" then do; whole=whole||l~left(l~length-1)" "; iterate; end
    l=(whole||l)~strip; whole=""
    if l=="" | l~left(1)=="#" then iterate
    if l~left(1)\=="." then do
      if cover==.nil then self~bad(from,"a row of a truth table stands outside .names")
      cover[3]~append(l); iterate
    end
    parse var l tag rest
    if tag==".param" | tag==".attr" | tag==".cname" then do
      if tag==".param" & cell\==.nil then do; parse var rest k x; cell[3][k]=x~strip~strip("B",'"'); end
      iterate
    end
    if cover\==.nil then do; self~names(cover); cover=.nil; end
    if cell\==.nil then do; self~primitive(cell); cell=.nil; end
    if tag==".end" then do; ended=.true; iterate; end
    if tag==".model" then do
      if name\=="" then self~bad(from,"a second .model" rest": the design must be flat")
      name=rest~strip; if name=="" then name="design"
      iterate
    end
    if name=="" | ended then self~bad(from,tag "stands outside the model")
    count=count+1
    if count>self~mostCells then call fault "TOO_LARGE","the design has more than" self~mostCells "cells"
    select case tag
      when ".inputs" then do n over rest~space~makearray(" "); inputs~append(n); self~drives(n,"the port" n); end
      when ".outputs" then do n over rest~space~makearray(" "); outputs~append(n); self~net(n); end
      when ".names" then cover=.array~of(from,rest~space~makearray(" "),.array~new)
      when ".conn", ".barbuf" then do
        parse var rest a b more
        if b=="" | more\=="" then self~bad(from,tag "joins two nets")
        self~wire(a,b)
      end
      when ".gate", ".subckt" then do
        parse var rest type rest
        pins=.directory~new
        do p over rest~space~makearray(" ")
          parse var p k "=" n
          if k=="" then self~bad(from,"the connection" p "cannot be read")
          if pins[k]\==.nil then self~bad(from,"the pin" k "is there twice")
          if n\=="" then pins[k]=n
        end
        cell=.array~of(from,type,.directory~new,pins)
      end
      when ".latch" then self~latch(from,rest)
      otherwise self~bad(from,tag "is not known in a netlist")
    end
  end
  if whole\=="" then self~bad(from,"the file ends inside a line")
  if cover\==.nil then self~names(cover)
  if cell\==.nil then self~primitive(cell)
::method wire private                      /* b is another name of a */
  expose alias
  use arg a,b
  o=self~drives(b,"the net" a); alias[o]=self~net(a)
  self~node(o,.array~of(alias[o]),"01")
::method node private                      /* one look-up table: output, input nets lowest first, its bits lowest first */
  expose nodes netName
  use arg o,in,bits
  nodes~append(.array~of(o,in,self~ternary(bits)))
::method ternary private                   /* 2**k bits -> 3**k characters: every mixture of 0, 1 and unknown */
  expose ternaries
  use arg bits
  if bits~length=1 then return bits
  t=ternaries[bits]
  if t\==.nil then return t
  h=bits~length%2
  a=self~ternary(bits~left(h)); b=self~ternary(bits~substr(h+1))
  if a==b then m=a
  else do
    m=.mutablebuffer~new
    do i=1 to a~length
      c=a~subchar(i)
      if c==b~subchar(i) then m~append(c)
      else m~append("2")
    end
    m=m~string
  end
  t=a||b||m
  ternaries[bits]=t
  return t
::method names private                     /* .names: a cover in rows */
  expose luts
  use arg c
  at=c[1]; list=c[2]; rows=c[3]; k=list~items-1
  if k<0 then self~bad(at,".names has no output")
  if k>8 then call fault "NOT_MODELLED",".names with" k "inputs on line" at"; 8 is the most","Map the design to look-up tables first, in Yosys: abc -lut 4"
  o=self~drives(list[k+1],".names on line" at)
  if o<=3 then return
  if k=0 then do
    b="0"
    do r over rows; if r~strip=="1" then b="1"; else if r~strip\=="0" then self~bad(at,"a constant is 0 or 1"); end
    self~node(o,.array~new,b)
    return
  end
  bits=.nil
  do r over rows
    parse var r p x more
    if p~length\=k | p~verify("01-")>0 | more\=="" | (x\=="0" & x\=="1") then self~bad(at,"the row" r "does not fit" k "inputs")
    if bits==.nil then do; on=x; bits=.mutablebuffer~new(copies(1-on,2**k)); end
    if x\==on then self~bad(at,"rows for 0 and for 1 are mixed")
    do i=0 to 2**k-1
      do j=1 to k
        c=p~subchar(j)
        if c\=="-" then if i%(2**(j-1))//2\=c then iterate i
      end
      bits~overlay(on,i+1)
    end
  end
  if bits==.nil then bits=copies("0",2**k)
  bits=bits~string
  in=.array~new
  do j=1 to k; in~append(self~net(list[j])); end
  if bits=="01" then do; self~alias(o,in[1]); end
  luts=luts+(bits\=="01")
  self~node(o,in,bits)
::method alias private
  expose alias
  use arg o,i
  alias[o]=i
::method latch private                     /* .latch in out [type clock] [init] */
  expose ffs
  use arg at,rest
  w=rest~space~makearray(" "); n=w~items
  if n<2 | n>5 then self~bad(at,".latch cannot be read")
  init=3; type="re"; clock=""
  if n=3 | n=5 then init=w[n]
  if n>=4 then do; type=w[3]; clock=w[4]; end
  if wordpos(init,"0 1 2 3")=0 then self~bad(at,"a latch starts with 0, 1, 2 or 3")
  if clock=="" | clock=="NIL" then call fault "NOT_MODELLED","the latch on line" at "has no clock"
  if type\=="re" & type\=="fe" then call fault "NOT_MODELLED","the latch on line" at "is not edge-triggered"
  if init>1 then init=2
  f=.FpgaFlipFlop~new
  f~fall=(type=="fe"); f~clock=self~net(clock); f~d=self~net(w[1]); f~q=self~drives(w[2],"the latch on line" at); f~start=init
  ffs~append(f)
::method pin private                       /* the net of an input pin of a primitive */
  use arg cell,p,missing="$false"
  n=cell[4][p]
  if n==.nil then n=missing
  return self~net(n)
::method primitive private
  expose cells family luts tables ffs rams notes
  use arg cell
  at=cell[1]; type=cell[2]; params=cell[3]; pins=cell[4]
  c=cells~at(type)
  if c==.nil then do
    h="Families:" cells~families~toString("L",", ")"."
    if type~left(1)=="$" then h="That is a cell from inside Yosys: finish the synthesis with synth_ice40 or synth_gowin first."
    call fault "UNKNOWN_CELL","line" at "uses" type", which is in no file of published primitives",h
  end
  kind=c[1]; spec=c[3]
  if kind=="REFUSE" then call fault "NOT_MODELLED",type "on line" at":" spec
  if family=="plain BLIF" then family=c[4]
  else if family\==c[4] then call fault "MIXED_FAMILIES","line" at "uses" type "of" c[4]", and the design is for" family
  what=type "on line" at
  select case kind
    when "LUT", "TABLE" then do
      w=spec~makearray(" "); in=.array~new
      do i=2 to w~items-1; in~append(self~pin(cell,w[i])); end
      k=in~items
      if kind=="TABLE" then do; bits=w[w~items]; tables=tables+1; end
      else do
        bits=self~parameter(at,params[w[w~items]],2**k,"0")~reverse; luts=luts+1
        if bits~pos("x")>0 then self~bad(at,w[w~items] "holds an x")
      end
      if pins[w[1]]==.nil then return                 /* nobody looks at it */
      self~node(self~drives(pins[w[1]],what),in,bits)
    end
    when "WIRE" then do
      parse var spec o i
      if o=="-" then return
      if pins[o]\==.nil then self~wire(self~nameOfNet(self~pin(cell,i)),pins[o])
    end
    when "FF" then do
      parse var spec q edge clock d start options
      f=.FpgaFlipFlop~new
      f~fall=(edge=="fall"); f~clock=self~pin(cell,clock); f~d=self~pin(cell,d); f~start=start
      if params["INIT"]\==.nil then f~start=self~parameter(at,params["INIT"],1,start)~translate("2","x")
      do o over options~makearray(" ")
        parse var o k "=" p
        select case k
          when "enable" then f~enable=self~pin(cell,p,"$true")
          when "sync0" then do; f~sync=self~pin(cell,p); f~to=0; end
          when "sync1" then do; f~sync=self~pin(cell,p); f~to=1; end
          when "async0" then do; f~async=self~pin(cell,p); f~to=0; end
          when "async1" then do; f~async=self~pin(cell,p); f~to=1; end
          when "enablefirst" then f~enableFirst=.true
          otherwise call fault "BAD_CELL_FILE",type "has the option" k
        end
      end
      if pins[q]==.nil then return
      f~q=self~drives(pins[q],what)
      ffs~append(f)
    end
    when "RAM4K" then do
      parse var spec redge rclock wedge wclock
      r=.FpgaRam~new(rams~items+1)
      r~readFall=(redge=="fall"); r~writeFall=(wedge=="fall")
      r~readClock=self~pin(cell,rclock); r~writeClock=self~pin(cell,wclock)
      r~readMode=self~small(at,params["READ_MODE"]); r~writeMode=self~small(at,params["WRITE_MODE"])
      r~re=self~pin(cell,"RE"); r~rce=self~pin(cell,"RCLKE","$true"); r~we=self~pin(cell,"WE"); r~wce=self~pin(cell,"WCLKE","$true")
      do i=0 to 10; r~raddr~append(self~pin(cell,"RADDR["i"]")); r~waddr~append(self~pin(cell,"WADDR["i"]")); end
      do i=0 to 15
        r~mask~append(self~pin(cell,"MASK["i"]")); r~wdata~append(self~pin(cell,"WDATA["i"]"))
        p=pins["RDATA["i"]"]
        if p==.nil then r~rdata~append(0)
        else r~rdata~append(self~drives(p,what))
      end
      do i=0 to 15
        t=self~parameter(at,params["INIT_"d2x(i)],256,"0")~reverse~translate("2","x")
        do j=0 to 15; r~start~append(t~substr(16*j+1,16)); end
      end
      rams~append(r)
    end
    otherwise call fault "BAD_CELL_FILE","the kind" kind "of" type "is unknown"
  end
::method nameOfNet private
  expose netName
  use arg i
  return netName[i]
::method parameter private                 /* binary, highest bit first, exactly n characters */
  use arg at,t,n,fill
  if t==.nil then return copies(fill,n)
  t=t~lower
  if t~pos("'")>0 then do                  /* 16'hFFFF or 1'b0 */
    parse var t "'" base +1 t
    if base=="h" then do; if \t~datatype("X") then self~bad(at,"a parameter is not a number"); t=x2b(t); end
    else if base\=="b" then self~bad(at,"a parameter is written in base" base)
  end
  if t~verify("01x")>0 then self~bad(at,"a parameter is not binary:" t~left(20))
  if t~length>n then do
    if t~left(t~length-n)~pos("1")>0 then self~bad(at,"a parameter has more than" n "bits")
    return t~right(n)
  end
  return t~right(n,"0")
::method small private                     /* a mode, 0 to 3; written in binary or as a digit */
  use arg at,t
  if t==.nil then return 0
  if wordpos(t,"0 1 2 3")>0 then return t
  b=self~parameter(at,t,32,"0")
  m=x2d(b2x(b))
  if m>3 then self~bad(at,"a RAM mode is 0 to 3")
  return m

/* ---------- putting the look-up tables into an order in which each is ready when it is reached ---------- */
::method order private
  expose nodes driver netName notes outputs ffs rams on ot oa ob oc od oi wide
  from=.array~new; wait=.array~new; users=.array~new; n=nodes~items
  do i=1 to n; from[nodes[i][1]]=i; end
  loose=0; looseName=""
  do i=1 to n
    c=0
    do x over nodes[i][2]
      if driver[x]==.nil then do; loose=loose+1; looseName=netName[x]; end
      f=from[x]
      if f\==.nil then do
        c=c+1
        if users[f]==.nil then users[f]=.array~new
        users[f]~append(i)
      end
    end
    wait[i]=c
  end
  do f over ffs; if driver[f~d]==.nil then do; loose=loose+1; looseName=netName[f~d]; end; end
  if loose>0 then notes~append(loose "input(s) hang on nets that nothing drives, for example" looseName". They count as unknown.")
  todo=.array~new
  do i=1 to n; if wait[i]=0 then todo~append(i); end
  on=0; ot=.array~new; oa=.array~new; ob=.array~new; oc=.array~new; od=.array~new; oi=.array~new; wide=.array~new
  at=1
  do while at<=todo~items
    i=todo[at]; at=at+1
    o=nodes[i][1]; in=nodes[i][2]
    on=on+1; oi[on]=o; ot[on]=nodes[i][3]; k=in~items
    oa[on]=1; ob[on]=1; oc[on]=1; od[on]=1             /* net 1 is always 0 */
    if k>4 then do; wide[on]=in; od[on]=0; end
    else do
      if k>0 then oa[on]=in[1]
      if k>1 then ob[on]=in[2]
      if k>2 then oc[on]=in[3]
      if k>3 then od[on]=in[4]
    end
    if users[i]\==.nil then do u over users[i]
      wait[u]=wait[u]-1
      if wait[u]=0 then todo~append(u)
    end
  end
  if on<n then do i=1 to n
    if wait[i]>0 then call fault "COMBINATIONAL_LOOP",(n-on) "look-up tables feed themselves without a flip-flop between, or wait for one that does;" netName[nodes[i][1]] "is one of them"
  end
::method source private                    /* through wires to where a net begins */
  expose alias
  use arg i
  do 1000
    if alias[i]==.nil then return i
    i=alias[i]
  end
  call fault "COMBINATIONAL_LOOP","a wire leads back to itself"
::method findClock private                 /* one clock, from a port; anything else is not this simple world */
  expose ffs rams netName clockName driver nodes outputs clockNet alias rise fall readRise readFall writeRise writeFall
  clockNet=0; rise=.array~new; fall=.array~new; readRise=.array~new; readFall=.array~new; writeRise=.array~new; writeFall=.array~new
  use_=.array~new
  do f over ffs; use_~append(f~clock); if f~fall then fall~append(f); else rise~append(f); end
  do r over rams
    use_~append(r~readClock); use_~append(r~writeClock)
    if r~readFall then readFall~append(r); else readRise~append(r)
    if r~writeFall then writeFall~append(r); else writeRise~append(r)
  end
  do c over use_
    s=self~source(c)
    if s<=3 then iterate                               /* tied off: it never moves */
    if driver[s]~string~left(8)\=="the port" then call fault "NOT_MODELLED","the clock" netName[c] "is made inside the design" self~by(s),"One clock from outside, with clock enables, is modelled."
    if clockNet=0 then clockNet=s
    else if clockNet\==s then call fault "NOT_MODELLED","the design has two clocks," netName[clockNet] "and" netName[s],"One clock from outside, with clock enables, is modelled."
  end
  rise=self~grouped(rise); fall=self~grouped(fall)
  if clockNet>0 then do
    clockName=netName[clockNet]
    do n over nodes
      if alias[n[1]]\==.nil then iterate
      do x over n[2]
        if self~source(x)==clockNet then self~clockAsData(netName[n[1]])
      end
    end
    do f over ffs
      do x over .array~of(f~d,f~enable,f~sync,f~async); if x>0 then if self~source(x)==clockNet then self~clockAsData("the flip-flop" netName[f~q]); end
    end
    do r over rams
      do list over .array~of(.array~of(r~re,r~rce,r~we,r~wce),r~raddr,r~waddr,r~mask,r~wdata)
        do x over list; if self~source(x)==clockNet then self~clockAsData("block RAM" r~number); end
      end
    end
    do o over outputs; if self~source(self~net(o))==clockNet then self~clockAsData("the port" o); end
  end
::method clockAsData private
  expose clockName
  use arg what
  call fault "NOT_MODELLED","the clock" clockName "is used as data for" what,"Its two halves are not modelled apart; use it as a clock only."
::method grouped private                   /* flip-flops as five lists: next-state table, q, d, enable, set or reset */
  use arg list
  t=.array~new; q=.array~new; d=.array~new; e=.array~new; s=.array~new; made=.directory~new
  do f over list
    q~append(f~q); d~append(f~d)
    if f~enable>0 then e~append(f~enable); else e~append(2)        /* net 2 is always 1 */
    select
      when f~sync>0 then s~append(f~sync)
      when f~async>0 then s~append(f~async)              /* held at the edge: the edge does nothing, even if it ends the holding */
      otherwise s~append(1)
    end
    kind=f~enableFirst||f~to
    if made[kind]==.nil then made[kind]=nextStates(f~enableFirst,f~to)
    t~append(made[kind])
  end
  return .array~of(t,q,d,e,s)
::method by private
  expose driver
  use arg s
  if driver[s]==.nil then return "(nothing drives it)"
  return "(by" driver[s]")"

/* ---------- running ---------- */
::method start                             /* as configuration leaves it */
  expose ffs rams v clockNet
  do f over ffs; v[f~q]=f~start; end
  do r over rams
    r~reset; w=r~unknownWord
    do i=1 to 16; if r~rdata[i]>0 then v[r~rdata[i]]=w~subchar(i); end
  end
  if clockNet>0 then v[clockNet]=0
  self~settle
::method evaluate private                  /* every look-up table once, in order */
  expose v on ot oa ob oc od oi wide
  do i=1 to on
    if od[i]\==0 then v[oi[i]]=ot[i]~subchar(1+v[oa[i]]+3*v[ob[i]]+9*v[oc[i]]+27*v[od[i]])
    else do
      a=1; m=1
      do x over wide[i]; a=a+m*v[x]; m=m*3; end
      v[oi[i]]=ot[i]~subchar(a)
    end
  end
::method settle                            /* all nets follow the inputs, flip-flops and RAM */
  expose ffs v asyncs
  if \var("ASYNCS") then do
    asyncs=.array~new
    do f over ffs; if f~async>0 then asyncs~append(f); end
  end
  do 100
    self~evaluate
    if asyncs~items=0 then return
    change=.array~new
    do f over asyncs                       /* sets and resets that need no clock, all looked at before any acts */
      a=v[f~async]; q=v[f~q]
      if a==0 | q==f~to then iterate
      if a==1 then n=f~to
      else n=2
      if n\==q then do; change~append(f~q); change~append(n); end
    end
    if change~items=0 then return
    do i=1 to change~items by 2; v[change[i]]=change[i+1]; end
  end
  call fault "COMBINATIONAL_LOOP","an asynchronous set or reset does not come to rest"
::method tick                              /* one period of the clock; .true when anything moved */
  expose rise fall readRise readFall writeRise writeFall clockNet v
  if clockNet=0 then return .false
  moved=self~edge(rise,readRise,writeRise,1)
  if fall[1]~items+readFall~items+writeFall~items>0 then if self~edge(fall,readFall,writeFall,0) then moved=.true
  return moved
::method edge private                      /* all inputs are taken first, then all outputs move */
  expose v owner
  use arg group,reads,writes,level
  new=.array~new; moved=.false; n=group[1]~items
  if n>0 then do
    t=group[1]; q=group[2]; d=group[3]; e=group[4]; s=group[5]
    do i=1 to n
      new[i]=t[i]~subchar(1+v[q[i]]+3*v[d[i]]+9*v[e[i]]+27*v[s[i]])
    end
  end
  got=.array~new
  do r over reads; got~append(r~reading(v)); end
  do r over writes; if r~writing(v,owner) then moved=.true; end
  do i=1 to n
    if v[q[i]]\==new[i] then do; v[q[i]]=new[i]; moved=.true; end
  end
  k=0
  do r over reads
    k=k+1; w=got[k]
    if w==.nil then iterate
    do i=1 to 16
      x=r~rdata[i]
      if x>0 then if v[x]\==w~subchar(i) then do; v[x]=w~subchar(i); moved=.true; end
    end
  end
  if moved then self~settle
  return moved

/* ---------- state, and looking in ---------- */
::method netOf                             /* number of a net, 0 when there is none */
  expose index
  use arg n
  i=index[n]
  if i==.nil then return 0
  return i
::method value
  expose v
  use arg i
  return v[i]
::method drive                             /* from outside; settle afterwards */
  expose v
  use arg i,x
  v[i]=x
::method flipFlops
  expose ffs
  return ffs~items
::method state                             /* flip-flops in the order of the file, then the output registers of the RAMs */
  expose ffs rams v
  t=.mutablebuffer~new
  do f over ffs; t~append(v[f~q]); end
  do r over rams; do i over r~rdata; if i>0 then t~append(v[i]); end; end
  return t~string
::method stateNames
  expose ffs rams netName
  a=.array~new
  do f over ffs; a~append(netName[f~q]); end
  do r over rams; do i over r~rdata; if i>0 then a~append(netName[i]); end; end
  return a
::method restoreState                      /* settle afterwards */
  expose ffs rams v
  use arg t
  k=0
  do f over ffs; k=k+1; v[f~q]=t~subchar(k); end
  do r over rams; r~forget; do i over r~rdata; if i>0 then do; k=k+1; v[i]=t~subchar(k); end; end; end
::method ramWord                           /* "R1.17" -> 16 characters, lowest bit first */
  expose rams
  use arg key
  parse var key "R" n "." a
  return rams[n]~words[a+1]
::method restoreWord
  expose rams
  use arg key,value
  parse var key "R" n "." a
  if value==.nil then value=rams[n]~start[a+1]
  rams[n]~words[a+1]=value; rams[n]~forget

/* 81 characters: the next q for every q, d, enable and set/reset, each 0, 1 or unknown, q the fastest */
::routine nextStates private
  use arg enableFirst,to
  t=""
  do s=0 to 2; do e=0 to 2; do d=0 to 2; do q=0 to 2
    n=d
    do step over (enableFirst~?("s e","e s"))~makearray(" ")
      if step=="s" then do
        if s=1 then n=to
        else if s=2 then if n\=to then n=2
      end
      else do
        if e=0 then n=q
        else if e=2 then if n\=q then n=2
      end
    end
    t=t||n
  end; end; end; end
  return t

::class FpgaFlipFlop
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::attribute fall
::attribute clock
::attribute d
::attribute q
::attribute start
::attribute enable
::attribute sync
::attribute async
::attribute to
::attribute enableFirst
::method init
  expose fall clock d q start enable sync async to enableFirst
  fall=.false; clock=0; d=0; q=0; start=0; enable=0; sync=0; async=0; to=0; enableFirst=.false

/* 4096 bits, 256 words of 16; narrower on each side by itself: 512x8, 1024x4, 2048x2 */
::class FpgaRam
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::attribute number get
::attribute readFall
::attribute writeFall
::attribute readClock
::attribute writeClock
::attribute readMode
::attribute writeMode
::attribute re
::attribute rce
::attribute we
::attribute wce
::attribute raddr get
::attribute waddr get
::attribute mask get
::attribute wdata get
::attribute rdata get
::attribute start get
::attribute words get
::method init
  expose number raddr waddr mask wdata rdata start words
  use arg number
  raddr=.array~new; waddr=.array~new; mask=.array~new; wdata=.array~new; rdata=.array~new; start=.array~new; words=.array~new
::method reset
  expose start words held
  words=start~copy; held=-1
::method forget                            /* the output register was changed from outside */
  expose held
  held=-1
::method address private                   /* the first n address bits as a number, or -1 */
  use arg v,list,n
  a=0; m=1
  do i=1 to n
    x=v[list[i]]
    if x==2 then return -1
    a=a+m*x; m=m*2
  end
  return a
::method unknownWord                       /* on a narrow side the wires in between are always 0 */
  expose readMode
  return .array~of("2222222222222222","2020202020202020","0200020002000200","0002000000020000")[readMode+1]
::method reading                           /* what the output register takes on this edge, or .nil */
  expose readMode raddr re rce words held
  use arg v
  if v[re]==0 | v[rce]==0 then return .nil
  a=self~address(v,raddr,8+readMode)
  if a<0 | v[re]==2 | v[rce]==2 then do; held=-1; return self~unknownWord; end
  if a=held then return .nil               /* the same word as last time, and it has not changed */
  held=a; w=words[a//256+1]
  if readMode=0 then return w
  part=a%256; wide=2**readMode; out="0000000000000000"
  do lane=0 to 16%wide-1
    if readMode=1 then p=2*lane
    else if readMode=2 then p=4*lane+1
    else p=8*lane+3
    out=out~overlay(w~subchar(wide*lane+part+1),p+1)
  end
  return out
::method writing                           /* .true when a word changed */
  expose number writeMode waddr we wce mask wdata words held
  use arg v,owner
  if v[we]==0 | v[wce]==0 then return .false
  a=self~address(v,waddr,8+writeMode)
  sure=(v[we]==1 & v[wce]==1); held=-1
  if a<0 then do                            /* it wrote somewhere: nobody can say where */
    do i=1 to 256
      if words[i]\==copies("2",16) then do
        words[i]=copies("2",16)
        if owner\==.nil then owner~ramWord("R"number"."i-1,words[i])
      end
    end
    return .true
  end
  old=words[a//256+1]; new=old; part=a%256; wide=2**writeMode
  do i=0 to 15
    if writeMode=0 then do; m=v[mask[i+1]]; x=v[wdata[i+1]]; end
    else do
      m=(i//wide\=part)
      lane=i%wide
      if writeMode=1 then p=2*lane
      else if writeMode=2 then p=4*lane+1
      else p=8*lane+3
      x=v[wdata[p+1]]
    end
    if m==1 then iterate
    if m==2 | \sure then if x\==old~subchar(i+1) then x=2
    new=new~overlay(x,i+1)
  end
  if new==old then return .false
  words[a//256+1]=new
  if owner\==.nil then owner~ramWord("R"number"."a//256,new)
  return .true
