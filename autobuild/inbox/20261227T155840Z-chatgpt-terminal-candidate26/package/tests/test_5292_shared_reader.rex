/* Native shared 5292 reader witness: authored regression, not a hardware oracle. */
g=.Graphics5292~new
r=g~consumeBlock("FF93954040404040404040"x,.true)
call check r~ok & g~visible,"IBM 11-byte padded block"
before=g~raster
r=g~consumeBlock("FF94954140404040404040"x,.true)
call check \r~ok & g~visible & g~raster==before,"non-pad tail refused atomically"
r=g~consumeBlock("FF9395"x,.true)
call check \r~ok,"short wire block refused"
p=.Pen5292~new
p~background(0)~color(1)~mix("XOR")~lines(0,0,4,0,4,4)
do b over p~blocks
  call check g~consumeBlock(b,.true)~ok,"XOR polyline"
end
call check g~pixel(4,0)=1 & g~pixel(0,0)=1 & g~pixel(4,4)=1,"draw shared corner once"
p=.Pen5292~new
p~color(2)~mix("REPLACE")~lines(0,10,1,11,2,10)
do b over p~blocks
  call check g~consumeBlock(b,.true)~ok,"tie line"
end
call check g~pixel(1,11)=2,"slope tie"
p=.Pen5292~new
p~color(3)~style(2,2,2,2)~styleOffset(2,1)~fill("INSIDE","RIGHT",0)~box(10,20,12,12)
do b over p~blocks
  call check g~consumeBlock(b,.true)~ok,"hatched polygon"
end
call check g~pixel(12,20)=3,"style offset left of reference"
call check g~pixel(10,20)=0,"hatched fill gap"
/* Malformed continuation rolls back staged pixel writes. */
before=g~raster
r=g~consumeBlock("FFA3479395414040404040"x,.true)
call check \r~ok & g~raster==before,"background rollback on bad padding"
r=g~consumeBlock("FFB0419040404040404040"x,.true)
call check r~ok & g~graphicsMode,"90 at padded order boundary"
r=g~consumeBlock("9540404040404040404040"x,.true)
call check r~ok & \g~graphicsMode,"continued 95 termination"
/* A variable order spanning blocks. */
p=.Pen5292~new
coords=.array~new
do x=0 to 140
  coords~append(x); coords~append(40)
end
p~style(15,0,15,0)~color(5)~lines(coords)
blocks=p~blocks
call check blocks~items>1,"multiblock fixture"
do b over blocks
  call check g~consumeBlock(b,.true)~ok,"continued variable order"
end
call check \g~graphicsMode & g~pixel(140,40)=5 & g~pixel(0,40)=5,"continuation completes"
r=g~consumeBlock("FFFF404040404040404040"x,.true)
call check r~ok & r~value["AID"]=="6F38"x & \g~graphicsMode,"FFFF reset evidence"
m=.DataStream5250Machine~new(.PresentationSpace5250~new)
b="04110008FF93954040404040404040"x
call check \m~consumeGraphicsWrite(b,"IBM-3179-2")~ok,"non-graphics device refused"
r=m~consumeGraphicsWrite(b,"IBM-5292-2")
call check r~ok & m~graphicsVisible & r~value["AID"]=="6F3C"x,"profile WTD and raw pacing evidence"
call check \m~consumeGraphicsWrite("04110000C1"x,"IBM-5292-2")~ok,"text WTD not sent to picture"
say "PASS 5292 SHARED READER"
exit 0
check:
  use arg ok,label
  if \ok then do; say "FAIL:" label; exit 1; end
  return
::requires "DataStream5250.cls"
::requires "Graphics5292.cls"
