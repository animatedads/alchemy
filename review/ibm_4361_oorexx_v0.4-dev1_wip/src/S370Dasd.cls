/* S370Dasd.cls - count-key-data disks (3330, 3350, 3380, 3390) on CKD_C370 image files.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026. The rules for the end of a track and for the file mask
   are those worked out in IBM370DASD.cls of Safety30 (code: ChatGPT).
   The image file is never written: a changed track stays in the machine. Tracks that shall be there at the next load as well go to a file of
   their own, tools/diskchanges.rex, and   disk 0390 volume=... changes=FILE   lays them over the image. */
::options digits 20

::class S370Volume public
::attribute heads get
::attribute cylinders get
::attribute trackSize get
::attribute changed get
::attribute path get
::attribute disks get                                      /* the drives this volume is on: more than one, and machines share it */
::attribute holder                                         /* the drive that has reserved it */
::attribute waiting get                                    /* drives that were told busy, and shall hear when it is free */
::attribute touched                                        /* tracks written since somebody looked, S370Timeline.cls */
::constant module_version "0.4-dev20"
::constant module_lastChanged "2026-12-28"
::method init
  expose file heads trackSize type cylinders l1 cache changed path plainEnd
  use arg path
  self~setUp; file=.stream~new(path); if file~open("read binary shared")\=="READY:" then raise syntax 40.900 array("cannot open volume" path)
  h=file~charin(1,1024); if h~left(8)\=="CKD_C370" then raise syntax 40.900 array("not a CKD_C370 image" path)
  heads=self~le(h,9); trackSize=self~le(h,13); type=h~subchar(17)~c2x; cylinders=self~le(h,553); plainEnd=h~subchar(557)~c2d; n=self~le(h,517)
  l1=file~charin(1025,n*4); cache=.directory~new; changed=.directory~new; self~touched=.directory~new
::method setUp private; expose disks waiting; disks=.array~new; waiting=.array~new; self~holder=.nil
::method free                                              /* the reservation is over: those who came in vain get their device end */
  expose waiting
  self~holder=.nil; w=waiting; waiting=.array~new; do d over w; if d~machine\==.nil then d~signal("04"x); end
::method type; expose type; return "33"type
::method serial; do r over self~track(0,0); if r[3]~left(4)=="E5D6D3F1"x then return .S370Text~toAscii(r[3]~substr(5,6))~strip; end; return ""
::method forget; expose changed; changed~empty             /* back to the image */
/* The file:  IBM4361_TRACKS/1 LENGTH CRC SERIAL line-end, then for each track  NUMBER CRC-OF-THE-IMAGE'S-TRACK LENGTH line-end BYTES */
::method keepTracks                                        /* the changed tracks, or only those that differ from BEFORE, the changed tracks of an earlier time */
  expose changed heads
  use arg to,before=(.directory~new)
  b=.mutablebuffer~new; n=0
  do t over changed~allIndexes~sort
    s=self~class~packTrack(changed[t]); if before[t]\==.nil then if self~class~packTrack(before[t])==s then iterate
    h=changed~remove(t); o=self~class~packTrack(self~track(t%heads,t//heads)); changed[t]=h; if o==s then iterate; b~append(t crc32(o) s~length||"0a"x||s); n=n+1
  end
  call SysFileDelete to; f=.stream~new(to); f~open("write replace"); f~charout("IBM4361_TRACKS/1" b~length crc32(b~string) self~serial||"0a"x); f~charout(b~string); f~close; return n
::method lay                                               /* tracks from such a file over the image */
  expose changed heads
  use arg from
  f=.stream~new(from); if f~open("read binary shared")\=="READY:" then raise syntax 40.900 array("cannot open the changed tracks" from); all=f~charin(1,f~chars); f~close
  e=all~pos("0a"x); parse value all~left(e-1) with schema size sum name .; b=all~substr(e+1); if schema\=="IBM4361_TRACKS/1" then raise syntax 40.900 array("these are no changed tracks:" from)
  if b~length\=size | crc32(b)\==sum then raise syntax 40.900 array("the changed tracks are damaged:" from); if name\==self~serial then raise syntax 40.900 array("changed tracks of volume" name "are not for" self~serial)
  p=1; do while p<=b~length
    e=b~pos("0a"x,p); parse value b~substr(p,e-p) with t was len .
    if crc32(self~class~packTrack(self~track(t%heads,t//heads)))\==was then raise syntax 40.900 array("track" t "of" name "is not the one these changes were made on:" from)
    changed[t]=self~class~unpackTrack(b~substr(e+1,len)); p=e+1+len
  end
::method packTrack class; use arg t; b=.mutablebuffer~new; do r over t; do i=1 to 3; b~append(r[i]~length||":"||r[i]); end; end; return b~string
::method unpackTrack class
  use arg s; t=.array~new; r=.array~new; p=1
  do while p<=s~length; e=s~pos(":",p); n=s~substr(p,e-p); r~append(s~substr(e+1,n)); p=e+1+n; if r~items=3 then do; t~append(r); r=.array~new; end; end; return t
::method le private; use arg s,p; return s~substr(p,4)~reverse~c2d
::method track                                             /* array of records: count, key, data; the first is record 0 */
  expose heads cache changed
  use arg c,h
  n=c*heads+h; t=changed[n]; if t\==.nil then return t
  t=cache[n]; if t\==.nil then return t
  raw=self~read(n); t=.array~new; p=6
  do while p+7<=raw~length
    x=raw~substr(p,8); if x=="FFFFFFFFFFFFFFFF"x then leave
    k=x~subchar(6)~c2d; d=x~right(2)~c2d; t~append(.array~of(x,raw~substr(p+8,k),raw~substr(p+8+k,d))); p=p+8+k+d
  end
  if cache~items>400 then cache=.directory~new
  cache[n]=t; return t
::method update                                            /* the caller is about to change this track */
  expose heads changed
  use arg c,h
  n=c*heads+h; self~touched[n]=1; if changed[n]\==.nil then return changed[n]
  t=.array~new; do x over self~track(c,h); t~append(x~copy); end; changed[n]=t; return t
/* a track the image does not store has a form of its own: 0 record 0 and an end of file, 1 record 0 only, 2 twelve empty 4 KB records */
::method unstored private
  use arg h,form
  id=h~right(4); s=h||id||"00000008"x||copies("00"x,8)
  if form=0 then s=s||id||"01000000"x
  if form=2 then do i=1 to 12; s=s||id||d2c(i,1)||"001000"x||copies("00"x,4096); end
  return s||copies("FF"x,8)
::method read private
  expose file l1 heads plainEnd
  use arg n
  a=self~le(l1,(n%256)*4+1); h="00"x||d2c(n%heads,2)||d2c(n//heads,2)
  if a=0 then return self~unstored(h,plainEnd)
  e=file~charin(a+(n//256)*8+1,8); p=self~le(e,1); len=e~substr(5,2)~reverse~c2d
  if p=0 | len<6 then return self~unstored(h,len)
  s=file~charin(p+1,len); k=s~subchar(1)~c2d
  if k=0 then return s
  if k=1 then return "00"x||s~substr(2,4)||.MySQLDeflate~decompressZlib(s~substr(6))
  raise syntax 40.900 array("this image packs tracks in a way that is not read here" k)

::class S370Disk public subclass S370Device
::attribute volume get
::constant module_version "0.4-dev20"
::constant module_lastChanged "2026-12-28"
::method init
  expose volume type cyl head pos state mask xmark found sector t joint
  use arg volume,unit
  self~init:super; joint=volume~hasMethod("DISKS"); if joint then volume~disks~append(self)       /* a plain volume is enough; then nobody shares it */
  type=volume~type; cyl=0; head=0; pos=0; state="INDEX"; mask=0; xmark=0; found=0; sector=0; t=volume~track(0,0)
::method delay; return 2000
::method state
  expose volume type cyl head pos state mask xmark found sector joint
  d=self~state:super; if joint then do; d["reserved"]=(volume~holder==self); d["owed"]=volume~waiting~hasItem(self); end; d["type"]=type; d["path"]=filespec("name",volume~path)
  d["cyl"]=cyl; d["head"]=head; d["pos"]=pos; d["state"]=state; d["mask"]=mask; d["xmark"]=xmark; d["found"]=found; d["sector"]=sector; return d
::method restore
  expose volume type cyl head pos state mask xmark found sector joint
  use arg d
  if joint then do; if d["reserved"]=1 then volume~holder=self; if d["owed"]=1 then if \volume~waiting~hasItem(self) then volume~waiting~append(self); end
  self~restore:super(d); if d["type"]\==type | d["path"]\==filespec("name",volume~path) then raise syntax 40.900 array("another volume than the one frozen" self~number d["path"] volume~path)
  w=.S370Bytes; cyl=w~whole(d["cyl"]); head=w~whole(d["head"]); pos=w~whole(d["pos"]); state=d["state"]; mask=w~whole(d["mask"]); xmark=w~whole(d["xmark"]); found=w~whole(d["found"]); sector=w~whole(d["sector"])
::method settled; expose volume cyl head t; t=volume~track(cyl,head)
::method begin; expose mask xmark found; mask=0; xmark=0; found=0
::method shared; expose volume joint; if joint then return volume~disks~items>1; return .false
::method barred
  expose volume joint
  if \joint then return .false
  if volume~holder==.nil then return .false; if volume~holder==self then return .false
  if \volume~waiting~hasItem(self) then volume~waiting~append(self); return .true
::method letGo; expose volume joint; if \joint then return; if volume~waiting~hasItem(self) then volume~waiting~removeItem(self); if volume~holder==self then volume~free
::method place private                                     /* go to a track */
  expose volume cyl head pos state t
  use arg cyl,head
  t=volume~track(cyl,head); pos=0; state="INDEX"
/* the next record's count field; .false and sense bytes set at the end */
::method nextCount private
  expose volume cyl head pos state t mask xmark
  use arg multi,zero
  do forever
    pos=pos+1
    if pos<=t~items then do; if pos=1 & \zero then iterate; state="COUNT"; return .true; end
    if multi then do
      if (mask%8)//4=3 then do; self~sense="0004"x~left(24,"00"x); return .false; end
      if head+1>=volume~heads then do; self~sense="0020"x~left(24,"00"x); return .false; end
      self~place(cyl,head+1); xmark=0
    end
    else do
      if xmark then do; self~sense="0008"x~left(24,"00"x); return .false; end
      xmark=1; pos=0
    end
  end
::method failed private; return .array~of(14,"",0,.true)
::method execute
  expose volume type cyl head pos state t mask xmark found sector joint
  use arg cmd,data,count
  base=cmd; multi=0; if joint then if volume~disks~items>1 then t=volume~track(cyl,head)              /* another machine may have written on this track since */
  select case cmd
    when 3 then return self~ok(count)                                                  /* NOP */
    when 4 then return self~senseNow
    when 7,11,27 then do                                                               /* SEEK, SEEK CYLINDER, SEEK HEAD */
      if data~length<6 then return self~check("80"x)
      c=data~substr(3,2)~c2d; h=data~substr(5,2)~c2d; if cmd=27 then c=cyl
      if data~left(2)\=="0000"x | c>=volume~cylinders | h>=volume~heads then return self~check("80"x)
      self~place(c,h); xmark=0; return self~ok(6)
    end
    when 19 then do; self~place(0,0); return self~ok(count); end                       /* RECALIBRATE */
    when 31 then do; mask=data~subchar(1)~c2d; return self~ok(1); end                  /* SET FILE MASK */
    when 35 then do; sector=data~subchar(1)~c2d; return self~ok(1); end                /* SET SECTOR */
    when 34 then return .array~of(12,d2c(sector,1),1)                                  /* READ SECTOR */
    when 8 then nop
    when 23 then return self~ok(count)                                                 /* RESTORE */
    when 180 then do; if joint then volume~holder=self; return self~senseNow; end                    /* RESERVE; with another holder it would not have come this far */
    when 148 then do; self~letGo; return self~senseNow; end       /* RELEASE */
    when 228 then return .array~of(12,self~identity,self~identity~length)              /* SENSE ID */
    when 100 then do; r=self~characteristics; if r=="" then return self~check("80"x); return .array~of(12,r,64); end       /* READ DEVICE CHARACTERISTICS: 3380 and 3390, older disks refuse it */
    otherwise nop
  end
  if cmd>127 then do; multi=1; base=cmd-128; end
  select case base
    when 26 then do                                                                    /* READ HOME ADDRESS */
      if multi then if \self~advanceTrack then return self~failed
      pos=0; state="INDEX"; return .array~of(12,"00"x||d2c(cyl,2)||d2c(head,2),5)
    end
    when 22 then do                                                                    /* READ RECORD ZERO */
      if multi then if \self~advanceTrack then return self~failed
      pos=1; state="DATA"; x=t[1]; x=x[1]||x[2]||x[3]; return .array~of(12,x,x~length)
    end
    when 18 then do; if \self~nextCount(multi,0) then return self~failed; x=self~countField; return .array~of(12,x,8); end
    when 49,81,113 then do                                                             /* SEARCH ID: equal, high, equal or high */
      if \self~nextCount(multi,1) then return self~failed
      return self~compare(self~countField~left(5),data,base%32,5)
    end
    when 41,73,105 then do                                                             /* SEARCH KEY */
      if state\=="COUNT" then if \self~nextCount(multi,0) then return self~failed
      state="KEY"; k=t[pos][2]; if k~length=0 then return self~ok(0)
      return self~compare(k,data,base%32,k~length)
    end
    when 57 then do                                                                    /* SEARCH HOME ADDRESS */
      if multi then if \self~advanceTrack then return self~failed
      pos=0; state="INDEX"; return self~compare(d2c(cyl,2)||d2c(head,2),data,1,4)
    end
    when 6,2 then do                                                                   /* READ DATA, READ IPL */
      if cmd=2 then self~place(0,0)
      if state\=="COUNT" & state\=="KEY" then if \self~nextCount(multi,0) then return self~failed
      state="DATA"; return self~given(self~whole)
    end
    when 14 then do                                                                    /* READ KEY AND DATA */
      if state\=="COUNT" then if \self~nextCount(multi,0) then return self~failed
      state="DATA"; k=t[pos][2]; n=t[pos][3]~length; return self~given(k||self~whole,n)
    end
    when 30 then do                                                                    /* READ COUNT, KEY AND DATA */
      if \self~nextCount(multi,0) then return self~failed
      state="DATA"; k=self~countField||t[pos][2]; n=t[pos][3]~length; return self~given(k||self~whole,n)
    end
    when 5,13 then do                                                                  /* WRITE DATA, WRITE KEY AND DATA */
      if multi then return self~check("80"x)
      if (mask%64)=1 then return self~check("0004"x)
      if base=5 then if state\=="COUNT" & state\=="KEY" then return self~check("80"x)
      if base=13 then if state\=="COUNT" then return self~check("80"x)
      t=volume~update(cyl,head); x=t[pos]; k=0; if base=13 then do; k=x[2]~length; x[2]=data~left(min(k,data~length))~left(k,"00"x); end
      n=x[3]~length; x[3]=data~substr(k+1)~left(n,"00"x); state="DATA"
      do while self~overflows                              /* the record goes on where the next track begins */
        self~place(cyl,head+1); t=volume~update(cyl,head); pos=2; state="DATA"; x=t[2]; m=x[3]~length; x[3]=data~substr(k+n+1)~left(m,"00"x); n=n+m
      end
      u=12; if n=0 then u=13; return .array~of(u,"",k+n)
    end
    when 29 then do                                                                    /* WRITE COUNT, KEY AND DATA */
      if multi then return self~check("80"x)
      if mask%64=1 | mask%64=0 & mask=0 & .false then return self~check("0004"x)
      t=volume~update(cyl,head); h=data~left(8,"00"x); k=h~subchar(6)~c2d; n=h~right(2)~c2d
      do while t~items>pos; t~delete(t~last); end
      size=0; do x over t; size=size+40+x[2]~length+x[3]~length; end
      if size+40+k+n>volume~trackSize then return self~check("0040"x)
      t~append(.array~of(h,data~substr(9,k),data~substr(9+k,n))); pos=t~items; state="DATA"; return .array~of(12,"",8+k+n)
    end
    when 21 then do                                                                    /* WRITE RECORD ZERO */
      t=volume~update(cyl,head); h=data~left(8,"00"x); k=h~subchar(6)~c2d; n=h~right(2)~c2d
      t~empty; t~append(.array~of(h,data~substr(9,k),data~substr(9+k,n))); pos=1; state="DATA"; return .array~of(12,"",8+k+n)
    end
    when 17 then do; t=volume~update(cyl,head); do while t~items>pos; t~delete(t~last); end; return self~ok(count); end      /* ERASE */
    otherwise do; .traceOutput~say("disk" self~number "command" d2x(cmd,2) "not known"); return self~check("80"x); end
  end
/* track overflow: a set first bit in the count field says that the record goes on as record 1 of the next track */
::method overflows private; expose t pos; return t[pos][1]~subchar(1)>>="80"x
::method countField private; expose t pos; s=t[pos][1]; return s~overlay(bitand(s~subchar(1),"7F"x),1)
::method whole private
  expose volume t pos cyl head state
  s=t[pos][3]
  do while self~overflows
    if head+1>=volume~heads then leave
    self~place(cyl,head+1); pos=2; state="DATA"; if t~items<2 then leave; s=s||t[2][3]
  end
  return s
::method given private                                     /* a record without data is an end of file: unit exception */
  use arg s,n=(s~length); u=12; if n=0 then u=13; return .array~of(u,s,s~length)
::method compare private
  use arg have,want,rule,n
  want=want~left(min(n,want~length)); have=have~left(want~length)
  select case rule
    when 1 then hit=have==want
    when 2 then hit=have>>want
    otherwise hit=have>>=want
  end
  return .array~of(12+64*hit,"",n)
::method advanceTrack private
  expose volume cyl head mask
  if (mask%8)//4=3 then do; self~sense="0004"x~left(24,"00"x); return .false; end
  if head+1>=volume~heads then do; self~sense="0020"x~left(24,"00"x); return .false; end
  self~place(cyl,head+1); return .true
::method identity
  expose type
  select case type
    when "3390" then return "FF399062339002"x
    when "3380" then return "FF388005338002"x
    when "3350" then return "FF383002335000"x
    otherwise return "FF383002333001"x
  end
/* The 64 bytes: fields after IBM's RDCBK (z/VM control blocks). The control unit and device are those of SENSE ID; no feature is claimed that is not here,
   where the witness names a 2107 with a cache. The track: 1499 cells of 32 bytes on a 3380, 1729 cells of 34 on a 3390, and the factors of their capacity formula.
   Cylinders beyond the last model size are alternate ones. An answer needs no work on the track, so the position stays. */
::method characteristics private
  expose volume type
  select case type
    when "3390" then do; full=1113; class="2026"; track="E0 00E5A2 0594 02 2213090674"; logs="2626"; unit="0000 DFEE 0001 06"; end
    when "3380" then do; full=885; class="200E"; track="DE 00BB60 0440 01 2001EC00EC"; logs="0E0E"; unit="0900 BB74 0001 00"; end
    otherwise return ""
  end
  all=volume~cylinders; n=all; do k=1 while k*full<=all; n=k*full; end; first=0; spare=0; if all-n>2 then n=all; if all>n then do; first=n; spare=(all-n)*volume~heads; end
  o=self~identity~substr(2)||"00000000"x||x2c(class)||d2c(n,2)||d2c(volume~heads,2)||x2c(track)||d2c(first,2)||d2c(spare,2)
  o=o~left(40,"00"x)||x2c(logs)||x2c(unit); return o~left(60,"00"x)||d2c(n,4)
::routine crc32 public
  use arg s
  a=0; do i=1 to s~length by 6; a=(a*31+s~substr(i,6)~c2d)//999999999989; end; return a
::requires "S370Channel.cls"
::requires "MySQLDeflate.cls"
::requires "S370Bytes.cls"
