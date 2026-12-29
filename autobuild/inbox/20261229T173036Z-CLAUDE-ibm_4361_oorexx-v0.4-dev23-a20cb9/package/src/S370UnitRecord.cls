/* S370UnitRecord.cls - console typewriter, printers, card readers and punches, tapes, lines.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026.
   A device knows its channel commands. Where cards come from and paper goes is the business of its connection. */
::options digits 20

/* console typewriter 3215. Connection: line(text) for what it types; the person's side calls type(text) */
::class S370Console public subclass S370Device
::constant module_version "0.4-dev23"
::constant module_lastChanged "2026-12-27"
::attribute input get
::method init; expose input; use arg options; self~init:super; input=.queue~new
::method execute
  expose input
  use arg cmd,data,count
  select case cmd
    when 4 then return self~senseNow
    when 1,9 then do; if self~connection\==.nil then self~connection~line(.S370Text~toAscii(data)); return .array~of(12,"",count); end
    when 10 then do; if input~items=0 then return "WAIT"; s=input~pull; return .array~of(12,s,s~length); end
    otherwise return self~ok(count)
  end
::method type; expose input; use arg text; input~queue(.S370Text~toEbcdic(text)); self~machine~channels~resume(self~number,self~machine~cpu)
::method waiting; w=self~machine~channels~work[self~number]; return w\==.nil                    /* the guest is reading */
::method state; expose input; d=self~state:super; d["input"]=input; return d
::method restore; expose input; use arg d; self~restore:super(d); input=d["input"]

/* printers 1403, 3211: connection line(text), space(lines), page() */
::class S370Printer public subclass S370Device
::method init; use arg options; self~init:super
::method execute
  use arg cmd,data,count
  if cmd=4 then return self~senseNow
  if self~connection==.nil then return self~refuse("40"x)
  if cmd//4=1 then if cmd<>x2d("FB") then if cmd<>x2d("F3") then if cmd<>x2d("63") then do     /* 01 09 11 19 89: write, then move the paper */
    self~connection~line(.S370Text~toAscii(data)); self~move(cmd); return .array~of(12,"",count)
  end
  if cmd//4=3 then if cmd<>3 then self~move(cmd)           /* 0B 13 1B 8B: move at once */
  return self~ok(count)
::method move private
  use arg cmd
  n=cmd%8//16; if cmd>127 then do; if n=1 then self~connection~page; else self~connection~space(1); end; else self~connection~space(n)

/* a punch: connection line(text) */
::class S370Punch public subclass S370Device
::method init; use arg options; self~init:super
::method execute
  use arg cmd,data,count
  if cmd=4 then return self~senseNow
  if self~connection==.nil then return self~refuse("40"x)
  if cmd//4=1 then do; self~connection~line(.S370Text~toAscii(data)); self~connection~space(1); return .array~of(12,"",count); end
  return self~ok(count)

/* a card reader 2501, 3505. deck(array of cards) puts cards in; at their end one unit exception, then it is not ready */
::class S370Reader public subclass S370Device
::method init; expose hopper; use arg options; self~init:super; hopper=.queue~new
::method deck
  expose hopper
  use arg cards
  empty=hopper~items=0
  self~fill(cards); if empty then self~signal("04"x)
::method fill                                              /* the same before the machine is started */
  expose hopper
  use arg cards
  do c over cards; hopper~queue(c~left(80,"40"x)); end; hopper~queue("END")
::method execute
  expose hopper
  use arg cmd,data,count
  if cmd=4 then return self~senseNow
  if cmd//4<>2 then return self~ok(count)
  if hopper~items=0 then return self~refuse("40"x)
  c=hopper~pull; if c=="END" then return .array~of(13,"",0,.true)
  return .array~of(12,c,80)
::method state; expose hopper; d=self~state:super; d["hopper"]=hopper; return d
::method restore; expose hopper; use arg d; self~restore:super(d); hopper=d["hopper"]

/* a tape drive 3420. mount(S370Reel); without a reel it is not ready */
::class S370Tape public subclass S370Device
::attribute reel get
::method init; expose reel; use arg options; self~init:super; reel=.nil
::method mount; expose reel; use arg reel; self~signal("04"x)
::method execute
  expose reel
  use arg cmd,data,count
  if cmd=4 then do; s=self~sense; if reel~isNil then s=bitor(s,"0000"x||s~substr(3)); else s=bitor(s,"0040"x); self~sense=copies("00"x,24); return .array~of(12,s,24); end
  if cmd=3 then return self~ok(count)
  if reel~isNil then return self~refuse("4000"x)
  select case cmd
    when 1 then do; if reel~protected then return self~check("80"x); reel~write(data); return .array~of(12,"",count); end
    when 2 then do; b=reel~read; if b==.nil then return self~check("0800"x); if b=="" then return .array~of(13,"",0,.true); return .array~of(12,b,b~length); end
    when 7 then do; reel~rewind; return self~ok(count); end                            /* rewind */
    when 15 then do; reel~rewind; reel~save; reel=.nil; return self~ok(count); end     /* rewind and unload */
    when 23 then return self~ok(count)                                                 /* erase gap */
    when 31 then do; if reel~protected then return self~check("80"x); reel~write(""); return self~ok(count); end                /* tape mark */
    when 39 then return self~end(reel~backBlock)
    when 47 then return self~end(reel~backFile)
    when 55 then return self~end(reel~nextBlock)
    when 63 then return self~end(reel~nextFile)
    when 12 then do; r=reel~backBlock; if r=0 then return self~check("0008"x); if r=2 then return .array~of(13,"",0,.true); b=reel~here; return .array~of(12,b~reverse,b~length); end
    otherwise if cmd//8=3 then return self~ok(count)                                   /* mode set */
  end
  return self~check("80"x)
::method end private; use arg r; if r=0 then return self~check("0008"x); if r=2 then return .array~of(13,"",0,.true); return self~ok(0)          /* 0 load point, 2 tape mark */
/* the blocks of an AWSTAPE file; an empty string is a tape mark */
::class S370Reel public
::attribute path get
::attribute protected get
::method init
  expose path protected blocks at changed
  use arg path,protected=.false
  blocks=.array~new; at=1; changed=0; f=.stream~new(path); if f~query("exists")=="" then return
  f~open("read binary"); s=f~charin(1,f~chars); f~close; p=1; b=""
  do while p+5<=s~length
    n=s~substr(p,2)~reverse~c2d; g=s~subchar(p+4)~c2d; if g%64//2 then blocks~append(""); else do; if g>127 then b=""; b=b||s~substr(p+6,n); if g%32//2 then blocks~append(b); end; p=p+6+n
  end
::method read; expose blocks at; if at>blocks~items then return .nil; b=blocks[at]; at=at+1; return b
::method here; expose blocks at; return blocks[at]
::method write; expose blocks at changed; use arg b; do while blocks~items>=at; blocks~delete(blocks~last); end; blocks~append(b); at=at+1; changed=1
::method rewind; expose at; at=1
::method backBlock; expose blocks at; if at=1 then return 0; at=at-1; return 1+(blocks[at]=="")
::method nextBlock; expose blocks at; if at>blocks~items then return 0; at=at+1; return 1+(blocks[at-1]=="")
::method backFile; do forever; r=self~backBlock; if r\=1 then return r//2; end
::method nextFile; do forever; r=self~nextBlock; if r=0 then return 0; if r=2 then return 1; end
::method save
  expose path blocks changed
  if \changed then return
  o=.mutablebuffer~new; last=0
  do b over blocks; g="A000"x; if b=="" then g="4000"x; o~append(d2c(b~length,2)~reverse||d2c(last,2)~reverse||g||b); last=b~length; end
  call SysFileDelete path; f=.stream~new(path); f~open("write replace"); f~charout(o~string); f~close; changed=0

/* a line of a communications controller. Nobody calls: ENABLE waits, as it does on a line without a caller */
::class S370Line public subclass S370Device
::method init; use arg options; self~init:super
::method execute
  use arg cmd,data,count
  select case cmd
    when 4 then return self~senseNow
    when 39 then return "WAIT"                                                         /* ENABLE */
    when 2,10,6 then return "WAIT"                                                     /* READ, PREPARE, INHIBIT */
    otherwise return self~ok(count)
  end
::requires "S370Channel.cls"
