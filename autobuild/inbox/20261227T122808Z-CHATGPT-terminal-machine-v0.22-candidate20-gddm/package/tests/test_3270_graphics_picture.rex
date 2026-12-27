s=.DataStream3270~new
/* Native graphics 0F10 immediate, a 70 segment, and GOCA line orders. */
size=s~graphicsSize; w=size[1]; h=size[2]; cx=w%2; cy=h%2
ord="0A022104"||"FFF6000A"||"8104"||"000A000A"||"8104"||"000AFFF6"||"C108"||"000AFFF6FFF6000A"
r=s~applyHostRecord(picture(ord~x2c))
call check r~ok,"vector picture accepted:" r~code r~detail
call check s~graphicsPixel(cx-10,cy-10)=2,"red start"
call check s~graphicsPixel(cx,cy-10)=2,"red top edge"
call check s~graphicsPixel(cx+10,cy)=2,"red right edge"
call check s~graphicsPixel(cx,cy)=2,"red diagonal"
call check s~graphicsPixel(cx-20,cy-20)=0,"untouched pixel"
/* XOR image: two overlapping blue and green 8x2 scanlines. */
ord="0C040A01210400200020"||"9106000000080002"||"9201AA92015593020000"||"0A04210400200020"||"9106000000080002"||"9201AA92015593020000"
r=s~applyHostRecord(picture(ord~x2c))
call check r~ok,"bitmap picture accepted:" r~code r~detail
call check s~graphicsPixel(cx+32,cy-32)=5,"cyan pixel"
call check s~graphicsPixel(cx+33,cy-32)=0,"clear mask bit"
call check s~graphicsPixel(cx+33,cy-31)=5,"next scanline"
/* A later invalid order must not commit earlier drawing. */
ord="0A072104000000008104001000007F00"
r=s~applyHostRecord(picture(ord~x2c))
call check \r~ok,"unknown order refused"
call check s~graphicsPixel(cx+5,cy)=0,"partial segment not committed"
ppm=s~graphicsPPM
header="P6"||"0A"x||w||" "||h||"0A"x||"255"||"0A"x
call check ppm~left(header~length)==header,"PPM header"
call check ppm~length=header~length+w*h*3,"PPM byte size"
call check ppm~substr(header~length+((cy-32)*w+cx+32)*3+1,3)=="00FFFF"x,"PPM cyan"
r=s~applyHostRecord("F300040300"x)
call check r~ok & s~graphicsPixel(cx,cy)=0,"Erase/reset clears picture"
/* Prove same native data stream reaches the wire through Telnet EOR with
 * IAC escaping of negative coordinate bytes. */
wire=.TN3270Wire~new
r=wire~feed(.TelnetCodec~frameRecord(picture("0A022104FFF6000A8104000A000A"x)))
call check r~items=1 & r[1]~ok,"wire picture accepted"
call check wire~stream~graphicsPixel(cx,cy-10)=2,"wire graphics render"
say "PASS 3270 GRAPHICS PICTURE"
exit 0
picture:
  use arg orders
  seg="700C"x||"E3C5E2E3"x||"7468"x||d2c(orders~length,2)||"00000000"x||orders
  sf="0F1000C000"x||seg
  return "F3"x||d2c(sf~length+2,2)||sf
check:
  use arg truth,label
  if \truth then do; say "FAIL:" label; exit 1; end
  return
::requires "TN3270Wire.cls"
