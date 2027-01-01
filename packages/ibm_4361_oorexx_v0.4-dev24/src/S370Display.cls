/* S370Display.cls - a channel-attached 3270 display. It holds a panel, not a stream of characters: the program writes a whole
   screen of fields, the person fills it in without the machine, one key gives the changed fields back.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026. The model of the panel, its orders and its answers are
   PresentationSpace3270 and DataStream3270 of oorexx_terminal_machine (code: ChatGPT), used and not copied.

   A connection shows the panel:  show(bytes)  gets every write as command and data, for a terminal that has its own model;
   the other side answers with  entered(record)  (attention key, cursor, changed fields) or, in this process, with
   panel~type(row,column,text) and press("ENTER"). */
::options digits 20
::class S370Display public subclass S370Device
::constant module_version "0.4-dev24"
::constant module_lastChanged "2026-12-28"
::attribute panel get
::attribute resumed private
::method init
  expose panel pending aid
  use arg options
  self~init:super; self~resumed=0; model=options["model"]; if model==.nil then model="3278-2"; panel=.S370Panel~new(model); pending=""; aid="60"x
::method connected; if self~connection==.nil then return .false; return self~connection~present(self)
/* somebody has switched the terminal on, or off */
::method switchedOn
  expose panel pending aid
  if self~resumed then do; self~resumed=0; self~connection~show(self,panel~image); return; end       /* the session of a saved machine goes on */
  panel~reset; pending=""; aid="60"x; self~signal("04"x)
::method state; expose panel pending aid; d=self~state:super; d["pending"]=pending; d["aid"]=aid; if self~connected | self~resumed then d["panel"]=panel~image; return d
::method restore
  expose panel pending aid
  use arg d
  self~restore:super(d); if d["pending"]\==.nil then do; pending=d["pending"]; aid=d["aid"]; end; panel~reset
  self~resumed=d["panel"]\==.nil; if self~resumed then panel~write(d["panel"])
::method execute
  expose panel pending aid
  use arg cmd,data,count
  if cmd=4 then return self~senseNow
  if cmd=3 then return self~ok(count)
  if \self~connected then return self~refuse("40"x)
  select case cmd
    when 1 then w="F1"x; when 5 then w="F5"x; when 13 then w="7E"x; when 15 then w="6F"x; when 17 then w="F3"x
    when 11 then return self~ok(count)                                                 /* SELECT */
    when 2 then do; r=panel~readBuffer(aid); return .array~of(12,r,r~length); end
    when 6,14 then do
      r=pending; pending=""; if r=="" then r=panel~readModified(aid,cmd=14); return .array~of(12,r,r~length)
    end
    otherwise return self~check("80"x)
  end
  answer=panel~write(w||data); self~connection~show(self,w||data)
  if self~connection~answers then return .array~of(12,"",count)                        /* that terminal answers queries itself */
  if answer\=="" then do; pending=answer; aid=answer~left(1); self~signal; end         /* a query is answered at once, like a key */
  return .array~of(12,"",count)
::method entered                                           /* a terminal with its own model sends what was keyed */
  expose panel pending aid
  use arg record
  if record~length=0 then return; aid=record~left(1); panel~take(record); pending=record; self~signal
::method press                                             /* a key, with the panel of this machine */
  expose panel pending aid
  use arg key
  a=.S370Panel~aidOf(key); aid=a; if wordpos(key~translate,"CLEAR PA1 PA2 PA3")>0 then do; pending=a; if key~translate="CLEAR" then panel~blank; end; else pending=panel~readModified(a,0)
  self~signal

/* the panel: character grid, programmed symbols and a vector plane, as far as the model has them */
::class S370Panel public
::attribute model get
::attribute space get
::attribute graphics get
::attribute generation get
::method init
  expose model space stream graphics generation
  use arg model
  parse value model with type "-" rest; size=rest~strip~right(1); if \size~datatype("W") then size=2
  select case size; when 3 then do; r=32; c=80; end; when 4 then do; r=43; c=80; end; when 5 then do; r=27; c=132; end; otherwise do; r=24; c=80; end; end
  space=.PresentationSpace3270~new(r,c); stream=.DataStream3270~new(space); graphics=.S370Graphics~for(model,r,c); generation=0
::method reset; expose graphics; self~blank; if graphics\==.nil then graphics~clear
::method blank; expose space generation; space~clear; generation=generation+1
::method aidOf class
  use arg key
  k=key~translate; names="ENTER CLEAR PA1 PA2 PA3 PF1 PF2 PF3 PF4 PF5 PF6 PF7 PF8 PF9 PF10 PF11 PF12 PF13 PF14 PF15 PF16 PF17 PF18 PF19 PF20 PF21 PF22 PF23 PF24"
  codes="7D6D6C6E6BF1F2F3F4F5F6F7F8F97A7B7CC1C2C3C4C5C6C7C8C94A4B4C"x; n=wordpos(k,names); if n=0 then raise syntax 93.900 array("no such key",key); return codes~subchar(n)
::method write                                             /* a host record; answers what the terminal has to say by itself, or "" */
  expose space stream graphics generation
  use arg record
  generation=generation+1
  if record~left(1)=="F3"x then return self~structured(record~substr(2))
  marks=.array~new
  if record~left(1)=="F1"x then do
    if record~substr(2,1)~c2d//2=0 then do x over space~fields; if x~modified then marks~append(x); end        /* the program keeps the marks of changed fields */
    if record~length>2 then if record~subchar(3)\=="11"x then record=record~left(2)||"11"x||.Address3270~encode(space~cursor)||record~substr(3)     /* a write goes on at the cursor */
  end
  r=stream~applyHostRecord(record); do x over marks; x~modified=.true; end
  if \r~ok then .traceOutput~lineout("3270 panel:" r~code r~detail)
  if graphics\==.nil then if record~left(1)\=="F1"x then graphics~clear
  return ""
::method structured private                                /* structured fields one by one: graphics here, the rest to the stream */
  expose stream graphics
  use arg s
  answer=""; p=1
  do while p+2<=s~length
    n=s~substr(p,2)~c2d; if n=0 then n=s~length-p+1; if n<3 then leave; x=s~substr(p,n); p=p+n
    if x~subchar(3)=="03"x then do; self~reset; iterate; end                                       /* Erase/Reset: the characters and the drawing go */
    if graphics\==.nil then do; a=graphics~field(x); if a\==.nil then do; answer=answer||a; iterate; end; end
    r=stream~applyHostRecord("F3"x||x); if \r~ok then .traceOutput~lineout("3270 structured field:" r~code r~detail)
    a=stream~drainStructuredReply; if a\=="" then do; if graphics\==.nil then a=a||graphics~queryReplies; answer=answer||a; end
  end
  return answer
::method image                                             /* the characters, fields and cursor as one write; not the graphics */
  expose stream space
  codes=.Address3270~sixBitTable; was=.array~new
  do f over space~fields                                   /* the mark of a changed field is a bit of its attribute, but the stream keeps it apart: put it there for the image */
    b=f~attribute~c2d//64; if b//2=(f~modified=1) then iterate; c=b-b//2+(f~modified=1); was~append(.array~of(f,f~attribute,f~modified)); f~setBasicAttribute(codes~subchar(c+1))
  end
  r=stream~buildReadBuffer("60"x); if \r~isA(.string) then r=r~value; do x over was; x[1]~setBasicAttribute(x[2]); x[1]~modified=x[3]; end
  return "F5C2"x||"114040"x||r~substr(4)||"11"x||.Address3270~encode(space~cursor)||"13"x
::method readBuffer; expose stream; use arg aid; return stream~buildReadBuffer(aid)
::method readModified
  expose stream space
  use arg aid,all; r=stream~buildReadModified(aid,all)
  if space~fields~items=0 then if r~length>6 then r=r~left(3)||r~substr(7)~changestr("00"x,"")          /* without fields there is no order in it, only the characters */
  return r
::method take                                              /* bring this panel to what the terminal has */
  expose space generation
  use arg record
  if record~left(1)=="6D"x then do; self~blank; return; end
  if record~left(1)=="88"x | record~length<3 then return
  generation=generation+1; space~cursor=.Address3270~decode(record~substr(2,2)); p=4
  if space~fields~items=0 & record~length>3 then if record~subchar(4)\=="11"x then do; do i=4 to record~length; space~putByte(i-4,record~subchar(i)); end; return; end      /* without fields: only characters */
  do while p<=record~length
    if record~subchar(p)\=="11"x then leave
    a=.Address3270~decode(record~substr(p+1,2)); e=record~pos("11"x,p+3); if e=0 then e=record~length+1; v=record~substr(p+3,e-p-3); p=e
    fd=space~fieldAt(a); if fd\==.nil then do; n=space~fieldDataBytes(fd)~length; v=v~left(n,"00"x); fd~modified=.true; end
    do i=1 to v~length; space~putByte((a+i-1)//space~size,v~subchar(i)); end
  end
/* the person's side, inside this process */
::method type                                              /* into the input field at a place, or at the cursor */
  expose space generation
  use arg row,column,text
  generation=generation+1
  if space~fields~items=0 then do                          /* a screen without fields: one types anywhere */
    b=.CodePage3270Registry~forName("37")~encode(text); at=space~linearAddress(row,column); do i=1 to b~length; space~putByte(at+i-1,b~subchar(i)); end; space~cursor=(at+b~length)//space~size; return .true
  end
  r=space~setInputTextAt(row,column,text,.CodePage3270Registry~forName("37")); if r~ok then space~cursor=space~linearAddress(row,column)+text~length
  return r~ok
::method typeHere; expose space; use arg text; return self~type(space~rowForAddress(space~cursor),space~columnForAddress(space~cursor),text)
::method rows                                              /* the screen as lines; what is not to be seen is blank */
  expose space generation text textOf                      /* working it out takes 85 ms, so it is kept until something changes the screen */
  if \var("textOf") then textOf=-1; if textOf\=generation then do; text=space~text(.CodePage3270Registry~forName("37"))~translate(" ","00"x); textOf=generation; end; return text~makearray("0a"x)
::method has; use arg text; do l over self~rows; if l~pos(text)>0 then return .true; end; return .false
::requires "S370Channel.cls"
::requires "S370Graphics.cls"
::requires "DataStream3270.cls"
