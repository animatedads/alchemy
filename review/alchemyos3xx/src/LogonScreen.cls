/* LogonScreen.cls - a logon screen from a map: as the bytes for a 3270, and as the copy member TK5MLOG that NETSOL of TK5 takes.
   Architecture: Tom Dyer (AlchemyOS3xx, based on TK5). Code: Claude (Opus 5.6), 28 December 2026.
   The way in, a copy member with the labels TK5MDEV, TK5MDATE, TK5MTIME, TK5MINP and TK5MLOGL, is that of Rob Prins in TK5.CNTL(TK5$LOGO). */
::options digits 20
::class LogonScreen public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-28"
::attribute parts get                                      /* row, column, colour, text */
::method init
  expose parts
  use arg path
  parts=.array~new; f=.stream~new(path); if f~query("exists")=="" then raise syntax 40.900 array("no such map" path)
  do l over f~arrayin
    if l="" | l~left(1)="#" then iterate; big=l~word(1)="banner"; slot=""; if l~word(1)="slot" then do; slot=l~word(2); l=l~subword(3); end; if big then l=l~subword(2); parse var l row column colour text; text=text~strip
    if \row~datatype("W") | \column~datatype("W") | wordpos(colour,"low high blue red pink green turquoise yellow white")=0 then raise syntax 40.900 array("not a line of a map:" l)
    if \big then do; self~put(row,column,colour,text,slot); iterate; end
    do i=1 to 7; s=""; do c over text~makearray(""); s=s||self~class~letter(c)[i]" "; end; b=s~verify(" "); if b>0 then self~put(row+i-1,column+b-1,colour,s~strip); end
  end
  f~close
::method put private
  expose parts
  use arg row,column,colour,text,slot=""                   /* a slot is empty; whoever sends the screen fills it, under this label */
  if column<2 | column+text~length>80 | row<1 | row>24 then raise syntax 40.900 array("does not fit:" row column text)
  if row<3 | (row>=22 & row<24) | (row=24 & column<60) then raise syntax 40.900 array("this place belongs to NETSOL:" row column text)
  parts~append(.array~of(row,column,colour,text,slot))
/* letters of 5 by 7, made of themselves, as on the separator pages of JES2 */
::method letter class
  use arg c
  g=.local~entry("LogonScreen.LETTERS"); if g==.nil then do; g=.directory~new
    do l over .array~of("A 0E 11 11 1F 11 11 11","L 10 10 10 10 10 10 1F","C 0E 11 10 10 10 11 0E","H 11 11 11 1F 11 11 11","E 1F 10 10 1E 10 10 1F","M 11 1B 15 15 11 11 11","Y 11 11 0A 04 04 04 04","O 0E 11 11 11 11 11 0E","S 0F 10 10 0E 01 01 1E","3 1E 01 01 0E 01 01 1E","7 1F 01 02 04 08 08 08","0 0E 11 13 15 19 11 0E","6 0E 10 10 1E 11 11 0E","9 0E 11 11 0F 01 01 0E","x 00 00 11 0A 04 0A 11","/ 01 01 02 04 08 10 10")
      parse var l n rest; a=.array~new; do h over rest~makearray(" "); a~append(x2b(h)~right(5)~translate(n" ","10")); end; g[n]=a; end; .local~setentry("LogonScreen.LETTERS",g); end
  if g[c]==.nil then raise syntax 40.900 array("no such letter:" c); return g[c]
::method colour class; use arg c; return .directory~of(.array~of("blue","F1"),.array~of("red","F2"),.array~of("pink","F3"),.array~of("green","F4"),.array~of("turquoise","F5"),.array~of("yellow","F6"),.array~of("white","F7"))[c]
::method member                                            /* the copy member, one card a line */
  expose parts
  o=.array~new
  o~append("* The logon screen of AlchemyOS3xx, based on that of TK5"); o~append("* Architecture: Tom Dyer. Made by mklogon.rex, Claude (Opus 5.6)"); o~append("         PUSH  PRINT"); o~append("         PRINT OFF"); o~append("TK5MLOG  DS    0D")
  c=.CardWriter~new(o); c~op("$WCC","(RESETKBD,MDT)","TK5MLOGW")
  c~at(1,1); c~op("$SF","(SKIP,HI)"); c~text("Terminal"); c~at(1,11); c~op("$SF","(SKIP,HI)"); c~op("DC","CL8' '","TK5MDEV"); c~at(1,66); c~op("$SF","(SKIP,HI)"); c~text("Date"); c~at(1,72); c~op("$SF","(SKIP,HI)"); c~op("DC","CL8' '","TK5MDATE")
  c~at(2,1); c~op("$SF","(SKIP,HI)"); c~at(2,66); c~op("$SF","(SKIP,HI)"); c~text("Time"); c~at(2,72); c~op("$SF","(SKIP,HI)"); c~op("DC","CL8' '","TK5MTIME")
  do p over parts                                          /* every part is a field of its own */
    hi="HI"; if p[3]="low" then hi=""; a="(SKIP,HI)"; if hi="" then a="(SKIP)"; c~at(p[1],p[2]-1); c~op("$SF",a)
    k=self~class~colour(p[3]); if k\==.nil then c~op("DC","X'2842"k"'"); if p[5]\=="" then c~op("DC","CL"p[4]~length"' '",p[5]); else c~text(p[4]); if k\==.nil then c~op("DC","X'280000'")
  end
  c~at(22,80); c~op("$SF","(SKIP,HI)"); c~text("Logon ===>"); c~at(23,11); c~op("$SF","(UNPROT,HI)"); c~op("$IC",""); c~op("DC","CL128' '","TK5MINP"); c~at(24,59); c~op("$SF","(SKIP,HI)"); c~at(24,80); c~op("$SF","(SKIP,HI)")
  o~append("TK5MLOGL EQU   *-TK5MLOG"); o~append("         POP   PRINT"); return o
::method record                                            /* the same as bytes, to look at it without MVS: erase write. SLOTS=1 with the slots filled */
  expose parts
  use arg slots=0
  s="F5C3"x; a=.Address3270; f="1DF8"x; e=.S370Text
  s=s||at(1,1)||f||e~toEbcdic("Terminal")||at(1,11)||f||e~toEbcdic("CUU0C0")||at(1,66)||f||e~toEbcdic("Date")||at(1,72)||f||e~toEbcdic("28.12.26")||at(2,1)||f||at(2,66)||f||e~toEbcdic("Time")||at(2,72)||f||e~toEbcdic("12:00:00")
  do p over parts; x=f; if p[3]="low" then x="1DF0"x; k=self~class~colour(p[3]); q=""; r=""; if k\==.nil then do; q=x2c("2842"k); r="280000"x; end; s=s||at(p[1],p[2]-1)||x||q||e~toEbcdic(word("text blank",1+(p[5]\=="" & \slots))~changestr("text",p[4])~changestr("blank",copies(" ",p[4]~length)))||r; end
  return s||at(22,80)||f||e~toEbcdic("Logon ===>")||at(23,11)||"1DC8"x||"13"x||at(24,59)||f||at(24,80)||f
at: return "11"x||.Address3270~encode((arg(1)-1)*80+arg(2)-1)
/* cards of the assembler */
::class CardWriter
::method init; expose o; use arg o
::method op; expose o; use arg op,operand,label=""; o~append((label~left(8) op~left(5) operand)~strip("T"))
::method at; use arg r,c; self~op("$SBA","("r","c")")
::method text; use arg t; do while t\==""; self~op("DC","C'"t~left(40)~strip("T","00"x)~left(min(40,t~length))~changestr("'","''")~changestr("&","&&")"'"); t=t~substr(41); end
::requires "S370Channel.cls"
::requires "DataStream3270.cls"
