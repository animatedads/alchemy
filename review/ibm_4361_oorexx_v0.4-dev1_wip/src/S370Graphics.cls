/* S370Graphics.cls - what a graphics terminal adds to the panel: programmed symbols (3279-S3G) and a vector plane (3179-G, 3192-G).
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026.
   Load PS, Object Data and the Character Sets reply follow IBM GA23-0059-4. The codes of the drawing orders are those of GOCA;
   that book leaves them to the product manuals, so they are not yet checked against an IBM terminal or program. */
::options digits 20
::class S370Graphics public
::constant module_version "0.4-dev12"
::constant module_lastChanged "2026-12-27"
::attribute vectors get
::attribute cellHeight get
::attribute shapes get
::attribute unknown get
::method for class                                         /* the layers of a model, or .nil */
  use arg model,rows,columns
  m=model~translate
  if m~pos("3179")=1 | m~pos("3192")=1 | m~pos("3472")=1 then return self~new(rows,columns,1)
  if m~pos("3279")=1 & m~right(1)="G" then return self~new(rows,columns,0)
  return .nil
::method init
  expose rows columns vectors sets cellHeight shapes unknown held x y color width style area current
  use arg rows,columns,vectors
  cellHeight=16; if rows>24 then cellHeight=12; sets=.directory~new; unknown=.directory~new; held=""; self~clear
::method clear                                             /* an erase takes the drawing away; loaded symbols stay */
  expose shapes x y color width style area
  shapes=.array~new; x=0; y=0; color=0; width=1; style=0; area=.nil
::method symbolSet; expose sets; use arg lcid; return sets[lcid~c2x]
/* a structured field; .nil when it is not for this layer */
::method field
  expose vectors held
  use arg s
  if s~subchar(3)=="06"x then do; self~load(s); return ""; end
  if \vectors then return .nil
  if s~substr(3,2)=="0F0F"x | s~substr(3,2)=="0F10"x then do    /* Object Data, Object Picture: flags say first and last piece */
    span=s~subchar(6)~c2d%64; if s~subchar(7)\=="00"x then return ""
    if span>1 then held=""; held=held||s~substr(8); if span//2 then do; self~draw(held); held=""; end; return ""
  end
  if s~substr(3,2)=="0F11"x then return ""                 /* Object Control */
  return .nil
/* LOAD PROGRAMMED SYMBOLS, format 1: 18 bytes a symbol; two hold the left column, sixteen the other eight */
::method load private
  expose sets
  use arg s
  f=s~subchar(4)~c2d; lcid=s~subchar(5)~c2x; code=s~subchar(6)~c2d; rws=s~subchar(7)~c2d; p=8; plane=0
  if f>127 then do; n=s~subchar(8)~c2d; if n>5 then plane=s~subchar(13)~c2d; p=8+n; end
  if lcid=="FF" then return
  set=sets[lcid]; if set==.nil then do; set=.directory~new; sets[lcid]=set; end
  if f%64//2 & (plane=0 | plane=1) then set~empty
  if f//32\=1 then do; .traceOutput~lineout("3270 Load PS: format" f//32 "is not read"); return; end
  do while p+17<=s~length
    d=s~substr(p,18); p=p+18; k=code~d2x(2); g=set[k]; if g==.nil then do; g=.directory~new; set[k]=g; end
    g[plane]=self~unslice(d); code=code+1
  end
::method unslice private                                   /* to 16 rows of 9 dots, as strings of 0 and 1 */
  use arg d
  c=d~left(2)~c2x~x2b; r=.array~new; do i=1 to 16; r~append(c~subchar(i)||d~subchar(i+2)~c2x~x2b); end; return r
/* the replies that make a program try graphics: loadable symbol sets, and for a vector terminal the graphic ones */
::method queryReplies
  expose vectors cellHeight
  h=d2c(cellHeight); d="001000"x||"02B90025"x
  if vectors then n=2; else n=6
  do i=2 to n+1; g="80"x; if i>3 & \vectors | i=3 then g="C0"x; d=d||d2c(i)||g||"FF"x||"00000000"x; end
  s="B200"x||"09"x||h||"40000000"x||"07"x||d; out=self~reply("85"x,s)
  if \vectors then return out
  return out||self~reply("B0"x,"00000000"x)||self~reply("B1"x,"0000"x||"01"x||"02D00180"x)||self~reply("B2"x,"0008000102030405060708"x)||self~reply("B4"x,"001000F4F1F1F2F2F3F3F4F4F5F5F6F6F7F7"x)
::method reply private; use arg code,data; return d2c(data~length+4,2)||"81"x||code||data

/* ---- the vector plane ---- drawing orders. 0,0 is the middle, x to the right, y up, 720 by 384 */
::method draw
  expose x y color width style area shapes unknown
  use arg s
  p=1
  do while p<=s~length
    op=s~subchar(p)~c2x
    if op="00" | op="FF" then do; p=p+1; iterate; end
    n=s~subchar(p)~c2d
    if n<128 & (n%8)//2 then do; v=s~substr(p+1,1); p=p+2; end                          /* short orders have one operand */
    else do; k=s~substr(p+1,1)~c2d; v=s~substr(p+2,k); p=p+2+k; end
    select case op
      when "0A" then color=v~c2d
      when "26" then color=v~c2d//256                                                  /* extended colour */
      when "18" then style=v~c2d
      when "19" then width=v~c2d
      when "21" then do; x=self~at(v,1); y=self~at(v,3); end
      when "C1","81" then self~line(v,op="C1")
      when "E1","A1" then self~near(v,op="E1")
      when "C5","85" then self~fillet(v,op="C5")
      when "C7","87" then do; if op="C7" then do; x=self~at(v,1); y=self~at(v,3); v=v~substr(5); end; r=v~subchar(1)~c2d+v~subchar(2)~c2d/256; self~add("circle",x y r); end
      when "C0","80" then do; if op="C0" then do; x=self~at(v,1); y=self~at(v,3); v=v~substr(5); end; a=self~at(v,3); b=self~at(v,5); self~add("line",x y a y a b x b x y); end
      when "C3","83" then do; if op="C3" then do; x=self~at(v,1); y=self~at(v,3); v=v~substr(5); end; self~add("text",x y v~c2x); end
      when "68" then area=.array~new
      when "60" then do; a=area; area=.nil; if a\==.nil then do; t=""; do z over a; t=t z; end; self~add("area",t~strip); end; end
      when "70","71","3E","01","04","0C","28","34","35","38","39","22","33","37","29","08","43","49" then nop       /* segment heads, comments, attributes without an effect here */
      otherwise if unknown[op]==.nil then unknown[op]=1; else unknown[op]=unknown[op]+1
    end
  end
::method at private; use arg v,i; return v~substr(i,2)~c2d(2)
::method add private
  expose shapes color width style area
  use arg kind,what
  if area\==.nil & kind="line" then do; area~append("M" what); return; end
  shapes~append(.array~of(kind,color,width,style,what))
::method line private
  expose x y
  use arg v,own
  i=1; if own then do; x=self~at(v,1); y=self~at(v,3); i=5; end; t=x y
  do i=i to v~length-3 by 4; x=self~at(v,i); y=self~at(v,i+2); t=t x y; end; self~add("line",t)
::method near private                                      /* relative line: one byte each way */
  expose x y
  use arg v,own
  i=1; if own then do; x=self~at(v,1); y=self~at(v,3); i=5; end; t=x y
  do i=i to v~length-1 by 2; x=x+v~substr(i,1)~c2d(1); y=y+v~substr(i+1,1)~c2d(1); t=t x y; end; self~add("line",t)
::method fillet private                                    /* a curve that touches the lines between the points */
  expose x y
  use arg v,own
  i=1; if own then do; x=self~at(v,1); y=self~at(v,3); i=5; end; t=x y
  do i=i to v~length-3 by 4; x=self~at(v,i); y=self~at(v,i+2); t=t x y; end; self~add("curve",t)
/* ---- the whole panel as a picture ---- */
::class S370PanelPicture public
::method svg class
  use arg panel
  sp=panel~space; g=panel~graphics; h=16; if g\==.nil then h=g~cellHeight; w=sp~columns*9; t=sp~rows*h; cp=.CodePage3270Registry~forName("37")
  o=.mutablebuffer~new; o~append("<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0" w t"' width='"w*1.5"' height='"t*1.5"' shape-rendering='crispEdges'><rect width='100%' height='100%' fill='#000'/>")
  if g\==.nil then do s over g~shapes; o~append(self~shape(s,w,t)); end
  do a=0 to sp~size-1
    b=sp~byteAt(a); if b=="00"x | b=="40"x then iterate
    f=sp~fieldAt(a); if f\==.nil then if f~nonDisplay then iterate
    e=sp~characterAttributesAt(a); c=self~attribute(e,f,"42"); lc=self~attribute(e,f,"43"); hi=self~attribute(e,f,"41")
    if c="" | c="00" then do; c="F4"; if f\==.nil then do; k=f~attribute~c2d; p=k%32//2; i=(k%4//4)=2; if p then c=word("F5 F7",i+1); else c=word("F4 F2",i+1); end; end
    px=a//sp~columns*9; py=a%sp~columns*h; set=.nil; if g\==.nil then if lc\="" then set=g~symbolSet(x2c(lc))
    if set\==.nil then do; m=set[b~c2x]; if m\==.nil then do; o~append(self~symbol(m,px,py,h,self~colour(c))); iterate; end; end
    ch=cp~decode(b)~changestr("&","&amp;")~changestr("<","&lt;"); if hi="F2" then o~append("<rect x='"px"' y='"py"' width='9' height='"h"' fill='"self~colour(c)"'/>")
    fill=self~colour(c); if hi="F2" then fill="#000"; o~append("<text x='"px"' y='"py+h-4"' fill='"fill"' font-family='monospace' font-size='"h-3"' textLength='9'>"ch"</text>")
  end
  o~append("</svg>"); return o~string
::method attribute class private; use arg e,f,k; v=e[k]; if v\==.nil then if v\=="00"x then return v~c2x; if f\==.nil then do; v=f~extendedAttribute(x2c(k)); if v\==.nil then return v~c2x; end; return ""
::method colour class                                      /* F1 blue, F2 red, F3 pink, F4 green, F5 turquoise, F6 yellow, F7 white */
  use arg c
  n=c~right(1); if \n~datatype("W") then n=7; return word("#66ff66 #6688ff #ff5555 #ff77cc #55ff55 #55ffee #ffee55 #ffffff",n+1)
::method symbol class private                              /* rows of dots; three planes make seven colours: 1 blue 2 red 4 green */
  use arg m,px,py,h,fill
  s=""; mix=.array~of("#6688ff","#ff5555","#ff77cc","#55ff55","#55ffee","#ffee55","#ffffff"); by=.directory~new
  do r=1 to h
    if m[0]\==.nil then do; l=m[0][r]; p=1; do while p<10; q=l~pos("1",p); if q=0 then leave; e=l~pos("0",q); if e=0 then e=10; s=s"M"px+q-1 py+r-1"h"e-q"v1h-"e-q"z"; p=e; end; end
    else do q=1 to 9
      n=0; do z over .array~of(1,2,4); if m[z]\==.nil then n=n+z*m[z][r]~subchar(q); end
      if n>0 then do; k=mix[n]; if by[k]==.nil then by[k]=""; by[k]=by[k]"M"px+q-1 py+r-1"h1v1h-1z"; end
    end
  end
  o=""; if s\=="" then o="<path fill='"fill"' d='"s"'/>"; do k over by~allIndexes~sort; o=o"<path fill='"k"' d='"by[k]"'/>"; end; return o
::method shape class private
  use arg s,w,t
  c=self~colour(d2x(s[2]//8)); st="stroke='"c"' stroke-width='"max(1,s[3])"' fill='none'"; if s[4]>0 & s[4]<7 then st=st "stroke-dasharray='"word("2,4 6,3 8,3,2,3 2,8 10,4 8,3,2,3,2,3",s[4])"'"
  v=s[5]
  select case s[1]
    when "circle" then do; parse var v x y r; return "<circle cx='"w/2+x"' cy='"t/2-y"' r='"r"'" st"/>"; end
    when "text" then do; parse var v x y h; return "<text x='"w/2+x"' y='"t/2-y"' fill='"c"' font-family='monospace' font-size='14'>"||.S370Text~toAscii(x2c(h))~changestr("&","&amp;")~changestr("<","&lt;")"</text>"; end
    when "area" then do; d=""; do while v\=""; parse var v "M" one "M" rest; d=d self~way(one,w,t,"L")"Z"; if rest="" then leave; v="M" rest; end; return "<path fill='"c"' stroke='"c"' d='"d"'/>"; end
    when "curve" then return "<path" st "d='"self~way(v,w,t,"T")"'/>"
    otherwise return "<path" st "d='"self~way(v,w,t,"L")"'/>"
  end
::method way class private
  use arg v,w,t,step
  d=""; n=v~words; do i=1 to n-1 by 2; k="M"; if i>1 then k="L"; px=w/2+v~word(i); py=t/2-v~word(i+1)
    if step="T" & i>1 & i<n-2 then do; mx=(px+w/2+v~word(i+2))/2; my=(py+t/2-v~word(i+3))/2; if i+3=n then do; mx=w/2+v~word(i+2); my=t/2-v~word(i+3); i=i+2; end; d=d "Q"px py mx my; end; else d=d k||px py; end
  return d
::requires "S370Channel.cls"
::requires "DataStream3270.cls"
