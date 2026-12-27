/* Native graphics witness; no host traffic or capability claims. */
s=.DataStream3270~new
/* 06 Load PS: extended type 3, LCID 40, char C1, RWS 2,
 * four-byte parameter block, row-loaded 4x4 matrix. */
load="068340C10204000404F090"x
record="F3"x||d2c(load~length+2,2)||load
r=s~applyHostRecord(record)
call check r~ok,"3270 load PS accepted"
r=s~applyHostRecord("F102284340C1"x)
call check r~ok,"3270 select symbol via SA"
g=s~programmedGlyphAt(0)
call check g<>.nil,"selected glyph exists"
call check g[1]=4 & g[2]=4 & g[3]=="1111000010010000","row bitmap"
bitmap=s~programmedSymbolsPBM(4,4)
call check bitmap~ok,"3270 symbol-only PBM"
call check bitmap~value~pos("P1"||"0A"x||"320 96"||"0A"x||"1 1 1 1 0 ")=1,"3270 PBM dimensions and first pixels"
g[3]="changed"
call check s~programmedGlyphAt(0)[3]=="1111000010010000","detached glyph"
r=s~applyHostRecord("F3"x||d2c(load~length+1,2)||load~left(load~length-1))
call check \r~ok,"short PS refused"
call check s~programmedGlyphAt(0)[3]=="1111000010010000","refusal preserves glyph"
r=s~applyHostRecord("F5021D0C284340C1"x)
call check r~ok,"non-display field write"
call check s~programmedGlyphAt(1)==.nil,"non-display masks glyph"
r=s~applyHostRecord("F3000501FF02"x)
call check r~ok,"legacy query"
reply=s~drainStructuredReply
call check reply~pos("8191"x)=0,"no speculative graphics query"
/* Basic type-1, single plane PSA physical RWS 02, 9x16. */
load="0641424102"x||"8000FF"x||copies("00"x,15)
r=s~applyHostRecord("F3"x||d2c(load~length+2,2)||load)
call check r~ok,"type1 basic Load PS"
r=s~applyHostRecord("F50228434241"x)
call check r~ok,"type1 glyph selected"
glyph=s~programmedGlyphAt(0)
call check glyph<>.nil,"type1 glyph exists"
call check glyph[1]=9 & glyph[2]=16,"type1 geometry"
call check glyph[3]~left(9)=="111111111" & glyph[3]~substr(10,9)=="000000000","type1 vertical plus horizontal slices"
g=.Graphics5292~new
/* Background black, red line (0,0) -> (4,4), display enabled. */
r=g~consumeBlock("FFA340B041A04040404040444044929395"x)
call check r~ok,"5292 graphic block"
call check g~visible,"graphics visible"
do i=0 to 4
  call check g~pixel(i,i)=1,"red diagonal"
end
call check g~pixel(1,2)=0,"background"
/* A1 scanline: 6 pixels, binary pattern 101010, at x10 y10. */
r=g~consumeBlock("FFB042A1404A404A6A9295"x)
call check r~ok,"5292 scanline"
call check g~pixel(10,10)=2 & g~pixel(11,10)=0 & g~pixel(14,10)=2,"scanline bit mask"
r=g~consumeBlock("FFB342A1404A404A6A9295"x)
call check r~ok & g~pixel(10,10)=0,"XOR clears selected pixels"
r=g~consumeBlock("FFB343B44168409295"x)
call check r~ok,"5292 palette load"
before=g~raster
r=g~consumeBlock("FFA342A0404095"x)
call check \r~ok,"bad coordinate rejected"
call check g~raster==before,"atomic block refusal"
r=g~consumeBlock("FF9495"x)
call check r~ok & \g~visible,"display off retains raster"
call check g~raster==before,"graphics retained"
ppm=g~ppm
call check ppm~left(15)=="P6"||"0A"x||"480 288"||"0A"x||"255"||"0A"x,"PPM header"
call check ppm~length=15+480*288*3,"PPM size"
/* Palette index 1 is now 5/7 red; original diagonal indexes remain 1. */
call check ppm~substr(16+287*480*3,3)=="B60000"x,"PPM palette applied to existing pixels"
m=.DataStream5250Machine~new(.PresentationSpace5250~new)
r=m~consumeGraphicsBlock("FF9395"x)
call check r~ok & m~graphicsVisible,"5250 machine graphics entry"
call check m~graphicsRaster~length=480*288,"5250 plane geometry"
say "PASS TERMINAL GRAPHICS"
exit 0
check:
  use arg truth,label
  if \truth then do; say "FAIL:" label; exit 1; end
  return
::requires "DataStream3270.cls"
::requires "DataStream5250.cls"
