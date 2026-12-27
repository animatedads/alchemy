/* Native graphics foundations. No transport or input authority.
 * 3270: GA23-0059-07 section 5.13 (uncompressed row-loading PS).
 * 5250: SA21-9247-6 section 2, 5292 Model 2 graphics orders.
 */
::class ProgrammedSymbols3270 public
::method init
  expose stores ids
  stores=.directory~new; ids=.directory~new
::method load
  expose stores ids
  use arg sf
  if sf~length<7 then return .TerminalResult~failure("3270_PS_SHORT")
  if sf~substr(3,1)<>"06"x then return .TerminalResult~failure("3270_PS_ID")
  declared=sf~substr(1,2)~c2d
  if declared<>0 & declared<>sf~length then return .TerminalResult~failure("3270_PS_LENGTH")
  flags=sf~substr(4,1)~c2d
  if flags<>1 & flags<>65 & flags<>129 & flags<>193 & flags<>131 & flags<>195 then return .TerminalResult~failure("3270_PS_FORMAT")
  lcid=sf~substr(5,1)~c2d; first=sf~substr(6,1)~c2d; rws=sf~substr(7,1)~c2d
  if lcid<64 | lcid>239 | first<65 | first>254 | rws<2 | rws>7 then return .TerminalResult~failure("3270_PS_RANGE")
  type=flags//32; clear=(flags%64)//2
  if flags>=128 then do
    if sf~length<11 then return .TerminalResult~failure("3270_PS_SHORT")
    if sf~substr(8,2)<>"0400"x then return .TerminalResult~failure("3270_PS_PARAMETERS")
    w=sf~substr(10,1)~c2d; h=sf~substr(11,1)~c2d
    data=sf~substr(12)
  end
  else do
    w=9; h=16; data=sf~substr(8)
  end
  if w<1 | w>16 | h<1 | h>16 then return .TerminalResult~failure("3270_PS_DIMENSIONS")
  if type=1 then do
    if w<>9 | h<>16 then return .TerminalResult~failure("3270_PS_TYPE1_GEOMETRY")
    stride=18
  end
  else stride=(w*h+7)%8
  count=data~length%stride
  if data~length//stride<>0 | first+count>255 then return .TerminalResult~failure("3270_PS_DATA_LENGTH")
  key=rws~string
  previous=stores[key]
  if previous==.nil | clear=1 then next=.directory~new
  else next=previous~copy
  do j=0 to count-1
    raw=data~substr(j*stride+1,stride)
    if type=1 then do
      vertical=x2b(raw~substr(1,2)~c2x)
      bits=""
      do row=1 to 16
        bits||=vertical~substr(row,1)||x2b(raw~substr(row+2,1)~c2x)
      end
    end
    else bits=x2b(raw~c2x)~left(w*h)
    next[(first+j)~string]=.array~of(w,h,bits)
  end
  /* LCID association is one-to-one. Other physical slots remain stored. */
  do old over ids~allIndexes
    if ids[old]==key | old==lcid~string then ids~remove(old)
  end
  stores[key]=next; ids[lcid~string]=key
  return .TerminalResult~success(count)
::method glyph
  expose stores ids
  use arg lcid,code
  key=ids[lcid~string]
  if key==.nil then return .nil
  g=stores[key][code~string]
  if g==.nil then return .nil
  return g~copy

/* 5292 pixel plane. Lower-left origin; color index bytes, not display text.
 * The first executable subset is one complete graphics transaction. Each
 * unsupported/truncated order refuses the whole transaction. */
::class Graphics5292 public
::method init
  expose pixels visible pen palette mix
  pixels=copies("00"x,480*288); visible=.false; pen=7; mix=3
  palette=.array~of("000000"x,"FF0000"x,"00FF00"x,"0000FF"x,"FF00FF"x,"FFFF00"x,"00FFFF"x,"FFFFFF"x)
::method visible
  expose visible
  return visible
::method pixel
  expose pixels
  use arg x,y
  if \x~datatype("W") | \y~datatype("W") then return .nil
  if x<0 | x>=480 | y<0 | y>=288 then return .nil
  return pixels~substr(y*480+x+1,1)~c2d
::method raster
  expose pixels
  return pixels
::method ppm
  expose pixels palette
  out="P6"||"0A"x||"480 288"||"0A"x||"255"||"0A"x
  do y=287 to 0 by -1
    row=""
    do x=0 to 479
      row||=palette[pixels~substr(y*480+x+1,1)~c2d+1]
    end
    out||=row
  end
  return out
::method coordinate private
  use arg bytes,p
  if p+3>bytes~length then return .nil
  a=bytes~substr(p,1)~c2d; b=bytes~substr(p+1,1)~c2d
  c=bytes~substr(p+2,1)~c2d; d=bytes~substr(p+3,1)~c2d
  if a<64 | a>79 | b<64 | b>127 | c<64 | c>79 | d<64 | d>127 then return .nil
  x=(a-64)*64+b-64; y=(c-64)*64+d-64
  if x>=480 | y>=288 then return .nil
  return .array~of(x,y)
::method putPixel private
  use arg plane,x,y,color,fn
  offset=y*480+x+1; value=d2c(color)
  if fn=1 then value=bitor(plane~substr(offset,1),value)
  if fn=2 then value=bitxor(plane~substr(offset,1),value)
  return plane~overlay(value,offset)
::method line private
  use arg plane,x,y,x2,y2,color,fn
  dx=abs(x2-x); dy=-abs(y2-y)
  sx=1; if x>x2 then sx=-1
  sy=1; if y>y2 then sy=-1
  err=dx+dy
  do forever
    plane=self~putPixel(plane,x,y,color,fn)
    if x=x2 & y=y2 then leave
    e=2*err
    if e>=dy then do; err+=dy; x+=sx; end
    if e<=dx then do; err+=dx; y+=sy; end
  end
  return plane
::method consumeBlock
  expose pixels visible pen palette mix
  use arg bytes
  if bytes~length<2 | bytes~length>256 then return .TerminalResult~failure("5292_BLOCK_LENGTH")
  if bytes~substr(1,1)<>"FF"x then return .TerminalResult~failure("5292_BEGIN_EXPECTED")
  plane=pixels; shown=visible; color=pen; fn=mix; colors=palette~copy; p=2
  do while p<=bytes~length
    op=bytes~substr(p,1); p+=1
    select
      when op=="95"x then do
        if p<=bytes~length then return .TerminalResult~failure("5292_TRAILING_DATA")
        pixels=plane; visible=shown; pen=color; palette=colors; mix=fn
        return .TerminalResult~success
      end
      when op=="93"x then shown=.true
      when op=="94"x then shown=.false
      when op=="B0"x | op=="A3"x then do
        if p>bytes~length then return .TerminalResult~failure("5292_SHORT_COLOR")
        n=bytes~substr(p,1)~c2d; p+=1
        if n<64 | n>71 then return .TerminalResult~failure("5292_BAD_COLOR")
        if op=="B0"x then color=n-64
        else do
          fill=copies(d2c(n-64),480*288)
          select
            when fn=1 then plane=bitor(plane,fill)
            when fn=2 then plane=bitxor(plane,fill)
            otherwise plane=fill
          end
        end
      end
      when op=="B3"x then do
        if p>bytes~length then return .TerminalResult~failure("5292_SHORT_FUNCTION")
        fn=bytes~substr(p,1)~c2d-64; p+=1
        if fn<1 | fn>3 then return .TerminalResult~failure("5292_BAD_FUNCTION")
      end
      when op=="B4"x then do
        count=0
        do while p<=bytes~length
          if bytes~substr(p,1)=="92"x then leave
          if p+2>bytes~length then return .TerminalResult~failure("5292_SHORT_PALETTE")
          idx=bytes~substr(p,1)~c2d-64
          rg=bytes~substr(p+1,1)~c2d-64
          b=bytes~substr(p+2,1)~c2d-64
          if idx<1 | idx>7 | rg<0 | rg>63 | b<0 | b>63 | b//8<>0 then return .TerminalResult~failure("5292_BAD_PALETTE")
          colors[idx+1]=d2c(((rg%8)*255+3)%7)||d2c(((rg//8)*255+3)%7)||d2c(((b%8)*255+3)%7)
          p+=3; count+=1
        end
        if count=0 | p>bytes~length then return .TerminalResult~failure("5292_PALETTE_INCOMPLETE")
        p+=1
      end
      when op=="A1"x then do
        point=self~coordinate(bytes,p)
        if point==.nil then return .TerminalResult~failure("5292_BAD_COORDINATE")
        x=point[1]; y=point[2]; p+=4; count=0
        do while p<=bytes~length
          if bytes~substr(p,1)=="92"x then leave
          n=bytes~substr(p,1)~c2d-64
          if n<0 | n>63 then return .TerminalResult~failure("5292_BAD_SCANLINE")
          do bit=5 to 0 by -1
            if (n%(2**bit))//2=1 then do
              if x>=480 then return .TerminalResult~failure("5292_SCANLINE_RANGE")
              plane=self~putPixel(plane,x,y,color,fn)
            end
            x+=1
          end
          p+=1; count+=1
        end
        if count=0 | p>bytes~length then return .TerminalResult~failure("5292_SCANLINE_INCOMPLETE")
        p+=1
      end
      when op=="A0"x then do
        last=.nil; count=0
        do while p<=bytes~length
          if bytes~substr(p,1)=="92"x then leave
          point=self~coordinate(bytes,p)
          if point==.nil then return .TerminalResult~failure("5292_BAD_COORDINATE")
          if last<>.nil then plane=self~line(plane,last[1],last[2],point[1],point[2],color,fn)
          last=point; count+=1; p+=4
        end
        if p>bytes~length | count<2 then return .TerminalResult~failure("5292_POLYLINE_INCOMPLETE")
        p+=1
      end
      otherwise return .TerminalResult~failure("5292_ORDER_UNSUPPORTED",op~c2x)
    end
  end
  return .TerminalResult~failure("5292_END_EXPECTED")


/* Diagnostic 3270 immediate-mode graphics picture subset.
 * Header and bitmap orders witnessed in published 3270 Graphics example;
 * line orders and signed coordinates follow the GOCA reference. Unsupported
 * segment properties and orders are deliberately refused.
 */
::class Graphics3270 public
::attribute width get
::attribute height get
::method init
  expose width height rows
  use arg width,height
  self~clear
::method clear
  expose width height rows
  rows=.array~new
  blank=copies("00"x,width)
  do i=1 to height; rows~append(blank); end
::method pixel
  expose width height rows
  use arg x,y
  if \x~datatype("W") | \y~datatype("W") then return .nil
  if x<0 | x>=width | y<0 | y>=height then return .nil
  return rows[y+1]~substr(x+1,1)~c2d
::method ppm
  expose width height rows
  palette=.array~of("000000"x,"0000FF"x,"FF0000"x,"FF00FF"x,"00FF00"x,"00FFFF"x,"FFFF00"x,"FFFFFF"x)
  out="P6"||"0A"x||width||" "||height||"0A"x||"255"||"0A"x
  do row over rows
    rgb=""
    do x=1 to width; rgb||=palette[row~substr(x,1)~c2d+1]; end
    out||=rgb
  end
  return out
::method signed private
  use arg b
  n=b~c2d
  if n>=32768 then n-=65536
  return n
::method point private
  expose width height
  use arg b
  x=self~signed(b~substr(1,2))+width%2
  y=height%2-self~signed(b~substr(3,2))
  if x<0 | x>=width | y<0 | y>=height then return .nil
  return .array~of(x,y)
::method paint private
  use arg plane,x,y,color,mix
  r=plane[y+1]; c=d2c(color)
  if mix=4 then c=bitxor(r~substr(x+1,1),c)
  plane[y+1]=r~overlay(c,x+1)
::method line private
  use arg plane,x,y,x2,y2,color,mix
  dx=abs(x2-x); dy=-abs(y2-y)
  sx=1; if x>x2 then sx=-1
  sy=1; if y>y2 then sy=-1
  err=dx+dy
  do forever
    self~paint(plane,x,y,color,mix)
    if x=x2 & y=y2 then leave
    e=2*err
    if e>=dy then do; err+=dy; x+=sx; end
    if e<=dx then do; err+=dx; y+=sy; end
  end
::method applyPicture
  expose rows
  use arg sf
  if sf~length<21 then return .TerminalResult~failure("3270_GFX_PICTURE_SHORT")
  declared=sf~substr(1,2)~c2d
  if declared<>0 & declared<>sf~length then return .TerminalResult~failure("3270_GFX_PICTURE_LENGTH")
  if sf~substr(3,5)<>"0F1000C000"x then return .TerminalResult~failure("3270_GFX_PICTURE_PROFILE")
  plane=rows~copy
  p=8
  do while p<=sf~length
    if p+13>sf~length then return .TerminalResult~failure("3270_GFX_SEGMENT_SHORT")
    if sf~substr(p,2)<>"700C"x then return .TerminalResult~failure("3270_GFX_SEGMENT_HEADER")
    if sf~substr(p+6,2)<>"7468"x | sf~substr(p+10,4)<>"00000000"x then return .TerminalResult~failure("3270_GFX_SEGMENT_PROPERTIES")
    n=sf~substr(p+8,2)~c2d
    if p+13+n>sf~length then return .TerminalResult~failure("3270_GFX_SEGMENT_LENGTH")
    result=self~orders(plane,sf~substr(p+14,n))
    if \result~ok then return result
    p+=14+n
  end
  rows=plane
  return .TerminalResult~success
::method orders private
  expose width height
  use arg plane,data
  point=.array~of(width%2,height%2); color=7; mix=2
  image=.nil; p=1
  do while p<=data~length
    op=data~substr(p,1); p+=1
    if op=="00"x & image==.nil then iterate
    if p>data~length then return .TerminalResult~failure("3270_GFX_ORDER_SHORT",op~c2x)
    n=data~substr(p,1)~c2d; p+=1
    if op=="0A"x | op=="0C"x then do
      if image<>.nil then return .TerminalResult~failure("3270_GFX_IMAGE_ACTIVE")
      if op=="0A"x then do
        if n>7 then return .TerminalResult~failure("3270_GFX_COLOR",n)
        color=n; if color=0 then color=7
      end
      else do
        if n<>0 & n<>2 & n<>4 then return .TerminalResult~failure("3270_GFX_MIX",n)
        mix=n; if mix=0 then mix=2
      end
      iterate
    end
    if p+n-1>data~length then return .TerminalResult~failure("3270_GFX_ORDER_LENGTH",op~c2x)
    parm=data~substr(p,n); p+=n
    if image<>.nil & op<>"92"x & op<>"93"x then return .TerminalResult~failure("3270_GFX_IMAGE_ACTIVE")
    select
      when op=="21"x then do
        if n<>4 then return .TerminalResult~failure("3270_GFX_POSITION_LENGTH")
        point=self~point(parm)
        if point==.nil then return .TerminalResult~failure("3270_GFX_POSITION_RANGE")
      end
      when op=="81"x | op=="C1"x then do
        if n//4<>0 | n<4 then return .TerminalResult~failure("3270_GFX_LINE_LENGTH")
        q=1
        if op=="C1"x then do
          point=self~point(parm~substr(1,4)); q=5
          if point==.nil then return .TerminalResult~failure("3270_GFX_POSITION_RANGE")
        end
        do while q<=n
          dest=self~point(parm~substr(q,4))
          if dest==.nil then return .TerminalResult~failure("3270_GFX_POSITION_RANGE")
          self~line(plane,point[1],point[2],dest[1],dest[2],color,mix)
          point=dest; q+=4
        end
      end
      when op=="91"x then do
        if n<>6 | parm~substr(1,2)<>"0000"x | mix<>4 then return .TerminalResult~failure("3270_GFX_IMAGE_PROFILE")
        w=parm~substr(3,2)~c2d; h=parm~substr(5,2)~c2d
        if w<1 | h<1 | point[1]+w>width | point[2]+h>height then return .TerminalResult~failure("3270_GFX_IMAGE_RANGE")
        image=.array~of(point[1],point[2],w,h,0)
      end
      when op=="92"x then do
        if image==.nil then return .TerminalResult~failure("3270_GFX_IMAGE_NOT_STARTED")
        if n<>(image[3]+7)%8 | image[5]>=image[4] then return .TerminalResult~failure("3270_GFX_IMAGE_ROW")
        bits=x2b(parm~c2x)
        do x=0 to image[3]-1
          if bits~substr(x+1,1)="1" then self~paint(plane,image[1]+x,image[2]+image[5],color,mix)
        end
        image[5]+=1
      end
      when op=="93"x then do
        if image==.nil then return .TerminalResult~failure("3270_GFX_IMAGE_NOT_STARTED")
        if n<>2 | parm<>"0000"x | image[5]<>image[4] then return .TerminalResult~failure("3270_GFX_IMAGE_END")
        image=.nil
      end
      otherwise return .TerminalResult~failure("3270_GFX_ORDER_UNSUPPORTED",op~c2x)
    end
  end
  if image<>.nil then return .TerminalResult~failure("3270_GFX_IMAGE_INCOMPLETE")
  return .TerminalResult~success


::requires "TerminalCore.cls"
