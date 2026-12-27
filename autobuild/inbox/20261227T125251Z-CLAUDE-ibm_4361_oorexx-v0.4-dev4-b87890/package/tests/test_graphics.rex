/* The 3270 graphics demo of TK5 (Sample Operating System, ctca_demo) on this machine: loaded from cards, drawn with programmed
   symbols in three planes, compared dot by dot with the bitmap the symbols were made from.  rexx test_graphics.rex CTCA_DEMO-FOLDER [SVG]
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg demo svg .
c=.S370Configuration~new("SOS"); c~processor["serial"]="004711"; c~processor["model"]="3145"; c~folders["deck"]=demo
c~add("display","00C0","model=3279-S3G connect=panel:")~add("reader","010C")~add("reader","020C")~add("reader","030C")
c~add("reader","000C","connect=deck:rdr/sample_operating_system_version_2.00.ipldeck,rdr/t3270lgo.deck,rdr/terminal_0C0.card,logo/sos3270.pss")
do n over .array~of("000E","010E","020E","030E"); c~add("printer",n,"connect=spool:/dev/null"); end
again=.S370Configuration~new; f="/tmp/sosconf."random(1,99999); s=.stream~new(f); s~open("write replace"); s~charout(c~asText); s~close; again=.S370Configuration~read(f); again~folders["deck"]=demo
if again~asText\==c~asText then do; say "FAIL: a configuration written and read is another one"; exit 1; end; call SysFileDelete f
m=again~build; m~connection("00C0")~on=.true; d=m~channels~device("00C0"); p=d~panel; m~load("000C"); m~run(4000000)
if \p~has("3270 Console -- Test Program") then do; say "FAIL: no panel"; exit 1; end
if svg\="" then do; s=.stream~new(svg); s~open("write replace"); s~charout(.S370PanelPicture~svg(p)); s~close; end
s=.stream~new(demo"/logo/sos3270.bmp"); s~open("read binary"); b=s~charin(1,s~chars); s~close; at=b~substr(11,4)~reverse~c2d; w=b~substr(19,4)~reverse~c2d; h=b~substr(23,4)~reverse~c2d; line=(w*4+31)%32*4
sp=p~space; first=sp~size; left=999; do a=0 to sp~size-1; if sp~characterAttributesAt(a)["43"]=="B4"x then do; first=min(first,a%80); left=min(left,a//80); end; end
if first=sp~size then do; say "FAIL: no graphic symbols on the panel"; exit 1; end
lit=0; same=0; differ=0; colours=.directory~new
do y=0 to h-1; row=b~substr(at+(h-1-y)*line+1,line)~c2x
  do x=0 to w-1; ref=row~substr(x+1,1); a=(first+y%16)*80+left+x%9; n=0; set=p~graphics~symbolSet("B4"x); g=set[sp~byteAt(a)~c2x]
    if sp~characterAttributesAt(a)["43"]=="B4"x then if g\==.nil then do z over .array~of(1,2,4); if g[z]\==.nil then n=n+z*g[z][y//16+1]~subchar(x//9+1); end
    k="bitmap colour" x2d(ref) "is drawn as" n; if colours[k]==.nil then colours[k]=0; colours[k]=colours[k]+1
    if (n>0)=(ref\=0) then same=same+1; else differ=differ+1; if n>0 then lit=lit+1; end
end
do k over colours~allIndexes~sort; say " " k":" colours[k] "dots"; end
say lit "dots drawn," differ "of" same+differ "not as in the bitmap"; ok=differ=0 & lit>0
if \d~panel~typeHere("hello from ooRexx") then do; say "FAIL: the cursor is not in an input field"; ok=0; end
d~press("ENTER"); m~run(3000000); do l over p~rows; if l~pos("something ==>")>0 | l~pos("User entered")>0 then say " |" l~strip; end
if \p~has("User entered:  hello") & \p~has("User entered: hello") then if \p~has("entered:"||"hello") then ok=ok & (p~rows~makestring~caselessPos("hello from ooRexx",1)>0)
say word("FAIL PASS",ok+1); exit \ok
::requires "S370Configuration.cls"
