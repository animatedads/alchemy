/* S370Channel.cls - block multiplexer channels of the IBM 4361 machine, and what every device answers.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026.

   A channel program runs in one go when it is started; its end is seen only when its time has come. That keeps a run
   repeatable: the same start gives the same interrupts at the same instruction. A device that has to wait for a person
   answers "WAIT" and the program stays where it is.
   Device contract:  execute(command, data) -> .array of unit status, bytes read, bytes taken or offered in all */
::options digits 20

::class S370Channels public
::attribute log
::attribute counts get
::attribute work get
::attribute hurry                                         /* instructions until a channel program ends, instead of the device's own time */
::constant module_version "0.4-dev1"
::constant module_lastChanged "2026-12-27"
::method init
  expose devices work ready log counts next
  devices=.directory~new; work=.directory~new; ready=.directory~new; log=.nil; counts=.directory~new; next=999999999999999999; self~hurry=.nil
::method pciTime; if self~hurry\==.nil then return 200; return 3000
::method attach; expose devices; use arg number,device; devices[number]=device; device~number=number; return device
::method state; expose work ready next counts; d=.directory~new; d["work"]=work; d["ready"]=ready; d["counts"]=counts; return d
::method restore; expose work ready next counts; use arg d; work=d["work"]; ready=d["ready"]; counts=d["counts"]; next=0; self~reckon
::method device; expose devices; use arg number; return devices[number]
::method numbers; expose devices; return devices~allIndexes~sort
::method busy                                              /* something will still happen without a person */
  expose work ready
  if ready~items>0 then return .true
  do p over work~allItems; if p["due"]<999999999999999999 then return .true; end; return .false
::method nextDue; expose next; return next
::method note private
  expose counts
  use arg k
  if counts[k]==.nil then counts[k]=1; else counts[k]=counts[k]+1

/* the first 24 bytes and the program behind them; answers the ending status word */
::method ipl
  expose devices work
  use arg n,cpu
  dev=devices[n]; if dev==.nil then raise syntax 40.900 array("no device to load from",n)
  dev~begin; a=dev~execute(2,"",24); cpu~load(0,a[2]~left(24,"00"x))
  p=.directory~new; p["key"]="00"x; p["at"]=8; p["pci"]=0; p["due"]=0
  self~drive(n,p,cpu,0); csw=p["csw"]; work~remove(n); self~reckon; return csw
/* SIO: condition code */
::method start
  expose devices work ready next
  use arg n,cpu,now
  n=d2x(n,4)
  dev=devices[n]; if dev==.nil then do; self~note("SIO 3"); return 3; end
  if work[n]\==.nil then do; self~note("SIO 2"); return 2; end
  if ready[n]\==.nil then do                               /* an old status goes first */
    cpu~load(cpu~absolute(64),ready[n]); ready~remove(n); self~note("SIO 1"); return 1
  end
  if \dev~online then do; self~note("SIO 3"); return 3; end
  caw=cpu~peek(cpu~absolute(72),4); at=caw~right(3)~c2d
  p=.directory~new; p["key"]=caw~subchar(1); p["at"]=at; p["pci"]=0; p["due"]=now
  dev~begin
  self~drive(n,p,cpu,now); self~note("SIO 0")
  return 0
/* run the program on, until it ends or has to wait */
::method drive
  expose devices work next log
  use arg n,p,cpu,now
  dev=devices[n]; at=p["at"]; steps=0
  do forever
    steps=steps+1; if steps>200000 then raise syntax 40.900 array("channel program does not end",n)
    if at//8\=0 then do; self~finish(n,p,0,"20"x,0,at,now); return; end
    ccw=cpu~peek(cpu~absolute(at),8); cmd=ccw~subchar(1)~c2d
    if cmd//16=8 then do                                   /* TIC */
      at=ccw~substr(2,3)~c2d; iterate
    end
    flags=ccw~subchar(5)~c2d; count=ccw~right(2)~c2d
    if count=0 then do; self~finish(n,p,0,"20"x,0,at+8,now); return; end
    pci=(flags%8)//2
    parts=.array~new; self~addParts(parts,ccw~substr(2,3)~c2d,count,(flags%4)//2,(flags%16)//2,cpu); last=at; total=count; words=.array~of(.array~of(at,count))
    do while flags>127                                     /* data chaining */
      last=last+8; ccw=cpu~peek(cpu~absolute(last),8)
      if ccw~subchar(1)~c2d//16=8 then do; last=ccw~substr(2,3)~c2d-8; iterate; end
      flags=ccw~subchar(5)~c2d; count=ccw~right(2)~c2d; total=total+count; words~append(.array~of(last,count)); if (flags%8)//2 then pci=1
      self~addParts(parts,ccw~substr(2,3)~c2d,count,(flags%4)//2,(flags%16)//2,cpu)
    end
    reads=cmd//4=2 | cmd//16=4 | cmd//16=12; out=""
    key=p["key"]~c2d%16; shut=0
    if \reads then do part over parts; x=cpu~channelFetch(part[1],part[2],key); if x==.nil then do; shut=1; leave; end; out=out||x; end
    if shut then do; self~finish(n,p,0,"10"x,count,last+8,now); return; end
    a=dev~execute(cmd,out,total)
    if a=="WAIT" then do; p["at"]=at; work[n]=p; p["due"]=999999999999999999; if log\==.nil then log~io(n,cmd,out,"WAIT",at,ccw); return; end
    if log\==.nil then log~io(n,cmd,out,a,at,ccw)
    unit=a[1]; data=a[2]; used=a[3]; moved=min(used,total)
    if reads then do
      pos=1; left=moved
      do part over parts while left>0
        k=min(part[2],left); if \part[3] then if \cpu~channelStore(part[1],data~substr(pos,k),key) then do; shut=1; leave; end; pos=pos+k; left=left-k
      end
    end
    if shut then do; self~finish(n,p,unit,"10"x,left,last+8,now); return; end
    left=moved; do word over words                         /* the command word the transfer has reached, and what is left of it */
      last=word[1]; rest=word[2]-left; if rest>=0 then leave; left=-rest
    end
    rest=max(rest,0); chan=0
    if used\=total then if (flags%32)//2=0 then if a[4]\==.true then chan=64          /* incorrect length, unless SLI or a control order */
    if bitand(d2c(unit,1),"A3"x)\=="00"x & unit\=76 | chan\=0 then do; if pci then p["pci"]=1; self~finish(n,p,unit,d2c(chan,1),rest,last+8,now); return; end
    if pci & (flags%64)//2=0 then p["pci"]=1
    if (flags%64)//2=0 then do; self~finish(n,p,unit,d2c(chan,1),rest,last+8,now); return; end
    if pci then do                                         /* tell the program now, and go on a little later: it may lengthen the chain */
      self~pciStatus(n,p,last+8,rest); p["at"]=last+8; if unit=76 then p["at"]=last+16
      p["due"]=now+self~pciTime; p["run"]=1; work[n]=p; self~reckon; return
    end
    at=last+8; if unit=76 then at=at+8                     /* command chaining; status modifier skips one */
  end
::method addParts private                                  /* where the data lie: address, length, skip */
  use arg parts,a,n,ida,skip,cpu
  if \ida then do
    do while n>0                                           /* the prefix page may lie elsewhere */
      if a%4096>0 & cpu~prefix=0 then k=n; else k=min(n,4096-a//4096)
      parts~append(.array~of(cpu~absolute(a),k,skip)); a=a+k; n=n-k
    end
    return
  end
  do while n>0
    x=cpu~peek(cpu~absolute(a),4)~c2d//16777216; k=min(n,2048-x//2048); parts~append(.array~of(cpu~absolute(x),k,skip)); n=n-k; a=a+4
  end
::method finish private
  expose devices work next log
  use arg n,p,unit,chan,rest,at,now
  if p["pci"] then chan=bitor(chan,"80"x)
  if log\==.nil then log~ended(n,unit,chan,rest,at)
  p["csw"]=p["key"]||d2c(at//16777216,3)||d2c(unit,1)||chan||d2c(rest,2); if self~hurry\==.nil then p["due"]=now+self~hurry; else p["due"]=now+devices[n]~delay; work[n]=p
  self~reckon
::method pciStatus private
  expose ready
  use arg n,p,at,rest
  if ready[n]==.nil then ready[n]=p["key"]||d2c(at,3)||"0080"x||d2c(rest,2)
::method reckon private
  expose work next
  next=999999999999999999; do p over work~allItems; next=min(next,p["due"]); end
::method advance                                           /* what is due becomes a pending interrupt */
  expose work ready next devices
  use arg now,cpu
  if now<next then return
  do n over work~allIndexes
    p=work[n]; if p["due"]>now then iterate
    work~remove(n)
    if p["csw"]==.nil then do; self~drive(n,p,cpu,now); iterate; end          /* it paused after a PCI */
    if ready[n]\==.nil then if ready[n]~subchar(6)>>="80"x then p["csw"]=p["csw"]~overlay(bitor(p["csw"]~subchar(6),"80"x),6)
    ready[n]=p["csw"]
  end
  self~reckon
::method resume                                            /* a person did something at device n */
  expose work
  use arg n,cpu
  p=work[n]; if p\==.nil then if p["due"]=999999999999999999 then do; work~remove(n); self~drive(n,p,cpu,cpu~now); return; end
  self~attention(n,cpu)
::method attention; expose ready; use arg n,cpu; if ready[n]==.nil then ready[n]="0000000080000000"x; cpu~setctx
::method pending                                           /* the device whose interrupt may come now, or -1 */
  expose ready
  use arg ecm,smask,cr2
  if ready~items=0 then return -1
  best=-1
  do n over ready~allIndexes
    ch=x2d(n)%256
    if ecm then open=(smask%2)//2 & (ch<32) & (cr2%(2**(31-ch)))//2
    else if ch<6 then open=(smask%(2**(7-ch)))//2; else open=(smask%2)//2 & (cr2%(2**(31-ch)))//2
    if open then if best<0 | x2d(n)<best then best=x2d(n)
  end
  return best
::method take; expose ready; use arg number; n=d2x(number,4); s=ready[n]; ready~remove(n); return s
::method test                                              /* TIO, and CLRIO when clear=1 */
  expose devices work ready
  use arg n,cpu,now,clear
  n=d2x(n,4)
  if devices[n]==.nil then return 3
  self~advance(now,cpu)
  if ready[n]\==.nil then do; cpu~load(cpu~absolute(64),ready[n]); ready~remove(n); return 1; end
  if work[n]\==.nil then do; if clear=1 then do; work~remove(n); self~reckon; return 0; end; return 2; end
  if \devices[n]~online then return 3
  return 0
::method halt
  expose devices work next
  use arg n,cpu,now
  n=d2x(n,4)
  if devices[n]==.nil then return 3
  p=work[n]; if p==.nil then return 0
  if p["csw"]==.nil then do; self~finish(n,p,12,"00"x,0,p["at"]+8,now); end
  cpu~load(cpu~absolute(68),"0000"x); return 1
::method testChannel
  expose devices ready
  use arg n
  n=d2x(n,4)
  ch=n~left(2); do d over ready~allIndexes; if d~left(2)=ch then return 1; end
  if self~channelId(x2d(ch))=="" then return 3
  return 0
::method channelId                                         /* STIDC: channel 0 is a byte multiplexer, the others are block multiplexers */
  expose devices
  use arg ch
  do n over devices~allIndexes; if x2d(n)%256=ch then do; if ch=0 then return "10000000"x; return "20000000"x; end; end
  return ""

::class S370Device public
::attribute number
::attribute online
::attribute sense
::method init; self~online=.true; self~sense=copies("00"x,24)
::method begin                                             /* a new channel program starts */
::method delay; return 300
::method state; d=.directory~new; d["online"]=self~online; d["sense"]=self~sense; return d
::method restore; use arg d; self~online=d["online"]; self~sense=d["sense"]
::method settled                                           /* after everything was restored */
::method ok; use arg n=0; return .array~of(12,"",n,.true)
::method check; use arg bytes; self~sense=bytes~left(24,"00"x); return .array~of(14,"",0,.true)
::method senseNow; s=self~sense; self~sense=copies("00"x,24); return .array~of(12,s,24)

/* a printer or punch: takes everything */
::class S370Output public subclass S370Device
::attribute lines
::method init; self~init:super; self~lines=.array~new
::method execute
  use arg cmd,data,count
  if cmd=4 then return self~senseNow
  if cmd//4=1 then do; self~lines~append(data); return .array~of(12,"",count); end
  return self~ok(count)
/* a card reader without cards */
::class S370Reader public subclass S370Device
::method execute
  use arg cmd,data,count
  if cmd=4 then return self~senseNow
  if cmd//4=2 then return self~check("40"x)
  return self~ok(count)
/* a tape drive without a tape */
::class S370Tape public subclass S370Device
::method execute
  use arg cmd,data,count
  if cmd=4 then return self~senseNow
  if cmd=3 then return self~ok(count)
  return self~check("4000"x)
/* a communications controller or line with nobody at the other end */
::class S370Line public subclass S370Device
::method execute; use arg cmd,data,count; if cmd=4 then return self~senseNow; if cmd//4=3 then return self~ok(count); return self~check("40"x)
/* a display that nobody has connected */
::class S370Display public subclass S370Device
::method init; self~init:super; self~online=.false
::method execute; use arg cmd,data,count; if cmd=4 then return self~senseNow; return self~check("40"x)

/* the console typewriter 3215 */
::class S370Console public subclass S370Device
::attribute lines
::attribute input
::attribute listener
::method init; self~init:super; self~lines=.array~new; self~input=.queue~new; self~listener=.nil
::method execute
  use arg cmd,data,count
  select case cmd
    when 4 then return self~senseNow
    when 1,9 then do
      text=data~translate(.S370Text~ascii,xrange("00"x,"FF"x)); self~lines~append(text); if self~listener\==.nil then self~listener~line(text)
      return .array~of(12,"",count)
    end
    when 10 then do
      if self~input~items=0 then return "WAIT"
      s=self~input~pull; return .array~of(12,s,s~length)
    end
    otherwise return self~ok(count)
  end
::method state; d=self~state:super; d["lines"]=self~lines; d["input"]=self~input; return d
::method restore; use arg d; self~restore:super(d); self~lines=d["lines"]; self~input=d["input"]
::method reply; use arg s; self~input~queue(s~translate(.S370Text~ebcdic,xrange("00"x,"FF"x)))

/* EBCDIC code page 037, as far as a console needs it */
::class S370Text public
::method ascii class
  expose ascii
  if \var("ascii") then self~build
  return ascii
::method ebcdic class
  expose ebcdic
  if \var("ebcdic") then self~build
  return ebcdic
::method build class private
  expose ascii ebcdic
  e="40 4B 4C 4D 4E 4F 50 5A 5B 5C 5D 5E 5F 60 61 6B 6C 6D 6E 6F 79 7A 7B 7C 7D 7E 7F C0 D0 E0 A1"
  a=" .<(+|&!$*);^-/,%_>?`:#@'=""{}\~"
  ascii=copies(".",256); ebcdic=copies("6F"x,256)
  do i=1 to e~words; self~pair(x2d(e~word(i)),a~subchar(i)); end
  do s over .array~of("81 abcdefghi","91 jklmnopqr","A2 stuvwxyz","C1 ABCDEFGHI","D1 JKLMNOPQR","E2 STUVWXYZ","F0 0123456789")
    parse var s h t; do i=1 to t~length; self~pair(x2d(h)+i-1,t~subchar(i)); end
  end
::method pair class private
  expose ascii ebcdic
  use arg n,ch
  ascii=ascii~overlay(ch,n+1); ebcdic=ebcdic~overlay(d2c(n),ch~c2d+1)
