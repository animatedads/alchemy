/* S370Guest.cls - what the guest system says about itself: reads MVS control blocks, changes nothing.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026. */
::options digits 20
::class S370Guest public
::constant module_version "0.4-dev13"
::constant module_lastChanged "2026-12-27"
::method units class                                       /* number -> directory: at, type, volume, status */
  use arg cpu
  d=.directory~new; s=cpu~memory~substr(1,4194304); digits="F0F1F2F3F4F5F6F7F8F9C1C2C3C4C5C6"x; p=1
  do forever
    p=s~pos("FF"x,p); if p=0 | p>s~length-40 then leave; a=p-2; p=p+1; if a<1 | (a-1)//4\=0 then iterate
    n=s~substr(a+4,2); if n>>="1000"x then iterate; h=n~c2x~right(3); name=s~substr(a+13,3); if name~translate(xrange("0","9")"ABCDEF",digits)\==h then iterate
    if d["0"h]\==.nil then iterate; v=.S370Text~toAscii(s~substr(a+28,6)); if \v~datatype("S") then v=""
    x=.directory~new; x["at"]=a-1; x["type"]=s~substr(a+16,4)~c2x; x["volume"]=v~strip; x["status"]=word("offline online",s~subchar(a+3)~c2d%128+1); d["0"h]=x
  end
  return d
::method kind class                                        /* the device class and unit of a UCB type */
  use arg type
  c=type~substr(5,2); t=type~right(2)
  select case c
    when "20" then return "disk"; when "80" then return "tape"; when "10" then return "display"; when "41" then return "channel-to-channel"; when "40" then return "line"
    when "08" then return "unit-record"; otherwise return "class" c
  end
::requires "S370Channel.cls"
