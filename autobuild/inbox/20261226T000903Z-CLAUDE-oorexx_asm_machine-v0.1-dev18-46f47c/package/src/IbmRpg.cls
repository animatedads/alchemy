/* IbmRpg.cls - RPG III, as RPG/400 has it: the source of an RPG program (CRTRPGPGM) becomes the source of an MI program.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The columns are IBM's.  What comes out is text for QPRCRTPG, with the specification as a comment behind the first instruction it
 * became.  The cycle is there too, for a program without a primary file.  What is not known here is refused by its name. */
::requires "AsmMachineCore.cls"
::requires "IbmMi.cls"
::options digits 70

::class RpgTranslator public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-26"
::method operationList class
  return "ADD ANDxx BEGSR BITOF BITON CABxx CALL CASxx CAT CHECK CHEKR CLEAR COMP DEFN DIV DO DOUxx DOWxx DSPLY ELSE END ENDCS ENDDO ENDIF ENDSL ENDSR EXSR GOTO IFxx ITER LEAVE LOKUP MHHZO MHLZO MLHZO MLLZO MOVE MOVEA MOVEL MULT MVR OCUR ORxx OTHER PARM PLIST RETRN SCAN SELEC SETOF SETON SORTA SQRT SUB SUBST TAG TESTB TESTN TESTZ WHxx XFOOT XLATE Z-ADD Z-SUB"
/* lines: the source; first: the number of its first line in the file.  -> an array of lines of MI */
::method translate
  expose name line fields order decls code note here numbered label stack subs inSub ends jumps tags indicators lists programs calls messages monitors names data plists at ops looping again hasPssr errorTo
  use arg lines,name,first=1
  line=first; signal on syntax name refused; name=name~upper
  fields=.directory~new; order=.array~new; decls=.array~new; note=""; here=""; numbered=.directory~new; label=0; stack=.array~new; subs=.directory~new; inSub=""; ends=.false; jumps=.array~new; tags=.directory~new
  indicators=.directory~new; lists=.array~new; programs=.directory~new; calls=0; messages=.false; monitors=.array~new; names=0; data=.array~new; plists=.directory~new; looping=0; again=.array~new; errorTo=""
  ops=self~specifications(lines,first)
  if ops~items=0 then call fault "NO_CODE","there is no calculation in this program"
  hasPssr=.false; self~definitions
  main=.array~new; detail=.array~new; total=.array~new; routines=.array~new; code=detail; section=1; at=1
  do while at<=ops~items
    c=ops[at]; line=c~line; at=at+1; s=1; if c~level\=="" & c~level\=="SR" then s=2; if c~op=="BEGSR" | inSub\=="" | c~level=="SR" then s=3
    if s<section & \(c~op=="PLIST" | c~op=="PARM" | c~op=="DEFN") then call fault "BAD_DIRECTIVE","a" word("detail total",s) "calculation stands behind" word("- total subroutine",section) "calculations","The order is: detail, total with L0 to LR in columns 7 and 8, subroutines."
    if s>section then do; self~closed; section=s; code=word("- T S",s); if s=2 then code=total; else code=routines; end
    if s=3 & inSub=="" & c~op\=="BEGSR" & wordpos(c~op,"PLIST PARM DEFN")=0 then call fault "BAD_DIRECTIVE",c~op "stands outside of a subroutine, behind one"
    self~operation(c)
  end
  self~closed; if inSub\=="" then call fault "BAD_DIRECTIVE","the subroutine" inSub "has no ENDSR"
  do j over jumps; line=j[2]; t=tags[j[1]]; if t==.nil then call fault "UNDEFINED_LABEL","a branch leads to" j[1]", and there is no such TAG"; if t\=="" & t\==j[3] then call fault "BAD_DIRECTIVE","a branch leads to" j[1]", into the subroutine" t; end
  do s over subs~allIndexes~sort; if subs[s]>0 then do; line=subs[s]; call fault "UNDEFINED_LABEL","there is no BEGSR" s; end; end
  line=first
  if \ends then call fault "NO_END","nothing ends this program: it sets on neither LR nor RT nor H1 to H9, and has no RETRN","SETON LR in columns 54 to 59, or MOVE *ON *INLR.  The RPG cycle begins again and again until then."
  code=main; self~cycle(detail,total,routines)
  self~declarations
  out=.array~new; out~append("/* QPRCRTPG:" name "*/"); out~appendAll(decls)
  do n over numbered~allIndexes~sort; if n~left(2)==".C" then out~append("DCL DD" n "CHAR("numbered[n]") AUTO;"); end
  out~appendAll(lists); out~append("DCL EXCM .SIZE EXCID(H'0C0A') BP(.@END) IGN;"); out~appendAll(monitors)
  if errorTo\=="" then out~append("DCL EXCM .ANY EXCID(H'0000') BP(.@ERROR) IMD;")
  out~appendAll(main); out~append("PEND;")
  return out
refused:
  f=faultFrom(condition("O"))
  if f~line=0 then do; f~line=line; k=line-first+1; if k>0 & k<=lines~items then f~source=lines[k]~strip; end
  raise syntax 93.900 array(f)
/* ---- specifications ---- */
::method specifications private
  expose line fields order data waiting
  use arg lines,first
  ops=.array~new; n=first-1; raw=.false; conditions=.nil; level=""; waiting=.array~new; ds=.nil; open=""
  do l over lines
    n=n+1; line=n
    if raw then do; if l~left(3)=="** " | l~strip=="**" then data~append(.array~new); else data[data~items]~append(l); iterate; end
    if l="" then iterate
    if l~left(3)=="** " | l~strip=="**" then do; raw=.true; data~append(.array~new); iterate; end
    if l~pos("09"x)>0 then call fault "BAD_DIRECTIVE","there is a tabulator in this line","RPG goes by columns; only blanks fill them."
    if l~substr(7,1)=="*" then iterate
    if l~length>80 then call fault "BAD_DIRECTIVE","this line has" l~length "characters; a record of the source has 80"
    t=l~substr(6,1)~upper
    if l~substr(7,1)=="/" then do; w=l~substr(8)~word(1)~upper; if wordpos(w,"TITLE EJECT SPACE")>0 then iterate; call fault "NOT_MODELLED","the compiler directive /"w; end
    if open\=="" & t\=="I" then call fault "BAD_DIRECTIVE","the constant" open[1] "does not end"
    select case t
      when "C" then do
        c=.RpgOperation~new; c~line=n; v=l~substr(7,2)~strip~upper; g=.array~new
        do k=9 to 15 by 3; x=l~substr(k,3)~upper; if x="" then iterate; if x~left(1)\==" " & x~left(1)\=="N" then call fault "BAD_OPERAND","'"||x"' is no indicator","Column" k "is blank or N, and the indicator stands in" k+1 "and" k+2"."; g~append(.array~of("I",x~left(1)=="N",x~substr(2)~strip)); end
        if v=="AN" | v=="OR" then do
          if conditions==.nil then call fault "BAD_DIRECTIVE",v "in columns 7 and 8 has no line before it that it belongs to"
          if g~items=0 then call fault "BAD_DIRECTIVE",v "in columns 7 and 8 needs indicators"
          if v=="OR" then conditions~append(g); else conditions[conditions~items]~appendAll(g)
        end
        else do; if conditions\==.nil then call fault "BAD_DIRECTIVE","the line before has indicators and no operation"; conditions=.array~of(g); level=v; if v\=="" & v\=="SR" & v\=="LR" & \(v~left(1)=="L" & v~right(1)~datatype("W")) then call fault "BAD_OPERAND","'"v"' in columns 7 and 8","L0 to L9, LR, SR, AN, OR or blank."; end
        c~op=l~substr(28,5)~strip~upper; if c~op=="" then do; if g~items=0 then call fault "BAD_DIRECTIVE","there is no operation in columns 28 to 32"; iterate; end
        c~conditions=conditions; if conditions[1]~items=0 then c~conditions=.nil; conditions=.nil; c~level=level
        c~one=self~upper(l~substr(18,10)); c~two=self~upper(l~substr(33,10)); c~result=l~substr(43,6)~strip~upper; c~length=l~substr(49,3)~strip; c~decimals=l~substr(52,1)~strip; c~adjust=l~substr(53,1)~strip~upper
        c~hi=l~substr(54,2)~strip~upper; c~lo=l~substr(56,2)~strip~upper; c~eq=l~substr(58,2)~strip~upper
        c~text=("C" l~substr(7,11)~space c~one c~op c~two c~result c~length c~decimals c~adjust l~substr(54,6)~space)~space
        ops~append(c)
      end
      when "H" then if l~substr(7,68)~strip\=="" then call fault "NOT_MODELLED","entries in the control specification:" l~substr(7,68)~strip
      when "E" then self~extension(l)
      when "I" then do
        if open\=="" then do; x=self~piece(l~substr(21,22)); open[2]=open[2]||x[1]; if \x[2] then do; self~constant(open[1],"'"open[2]"'"); open=""; end; iterate; end
        if l~substr(19,2)~upper=="DS" & l~substr(43,16)="" | l~substr(19,2)~upper=="DS" & l~substr(43,1)=" " & l~substr(53,6)="" then do; ds=self~structure(l); iterate; end
        if l~substr(43,1)~upper=="C" & l~substr(44,9)="" then do
          x=l~substr(21,22)~strip; k=l~substr(53,6)~strip~upper; if x~left(1)=="'" & x~right(1)=="-" then do; open=.array~of(k,x~substr(2,x~length-2)); iterate; end
          self~constant(k,x); iterate
        end
        if ds==.nil then call fault "NOT_MODELLED","input specifications of a file","Modelled: data structures and named constants."
        self~subfield(ds,l)
      end
      when "F" then call fault "NOT_MODELLED","a file:" l~substr(7,8)~strip,"This release has the calculations; files come next."
      when "O" then call fault "NOT_MODELLED","output specifications","This release has the calculations; files come next."
      when "L" then call fault "NOT_MODELLED","line counter specifications"
      otherwise call fault "BAD_DIRECTIVE","'"t"' in column 6 is no specification","H, F, E, L, I, C or O; a comment has * in column 7."
    end
  end
  if conditions\==.nil then call fault "BAD_DIRECTIVE","the last line has indicators and no operation"
  if open\=="" then call fault "BAD_DIRECTIVE","the constant" open[1] "does not end"
  return ops
::method upper private                     /* not inside quotes */
  use arg t
  t=t~strip("T"); o=""; quote=.false
  do c over t~makearray(""); if c=="'" then quote=\quote; if quote then o=o||c; else o=o||c~upper; end
  return o~strip("L")
::method piece private                     /* a further line of a constant -> its characters, and whether more comes */
  use arg x
  x=x~strip; if x~left(1)\=="'" then call fault "BAD_OPERAND","a constant goes on with '"; x=x~substr(2); if x~right(1)=="'" then return .array~of(x~left(x~length-1),.false); if x~right(1)=="-" then return .array~of(x~left(x~length-1),.true)
  call fault "BAD_OPERAND","a constant ends with ' or goes on with -"
::method nameOk private
  use arg n,most=6
  if n~length>most | n=="" | n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789#@$")>0 | n~left(1)~datatype("W") then call fault "BAD_OPERAND","'"n"' is no name","Up to" most "characters: letters, digits, #, @ and $, and no digit first."
  return n
::method constant private
  use arg n,t
  f=self~define(self~nameOk(n),"K",0,0); f~value=t
::method define private                    /* one name, one definition; the same one can stand twice */
  expose fields order
  use arg n,type,length,decimals,elements=0
  f=fields[n]
  if f\==.nil then do; if f~type\==type | f~length\=length | f~decimals\=decimals | f~elements\=elements then call fault "LABEL_TWICE",n "is defined twice, and not in the same way"; return f; end
  f=.RpgField~new; f~name=n; f~type=type; f~length=length+0; f~decimals=decimals+0; f~elements=elements; fields[n]=f; order~append(f); return f
::method numberIn private
  use arg t,what,low,high
  t=t~strip; if \t~datatype("W") then call fault "BAD_OPERAND",what "is '"t"', which is no number"; if t<low | t>high then call fault "BAD_OPERAND",what "is" t+0"; it can be" low "to" high
  return t+0
::method shape private                     /* length and decimals -> type */
  use arg n,length,decimals
  if decimals=="" then do; self~numberIn(length,"the length of" n,1,256); return "C"; end
  self~numberIn(decimals,"the number of decimal places of" n,0,9); self~numberIn(length,"the length of" n,1,30); if decimals>length then call fault "BAD_OPERAND",n "has more decimal places than digits"
  return "N"
::method extension private                 /* E: an array */
  expose waiting
  use arg l
  if l~substr(11,16)\="" then call fault "NOT_MODELLED","an array that is read from a file or written to one"
  a=.nil
  do x over .array~of(.array~of(l~substr(27,6),l~substr(40,3),l~substr(43,1),l~substr(44,1),l~substr(45,1)),.array~of(l~substr(46,6),l~substr(52,3),l~substr(55,1),l~substr(56,1),l~substr(57,1)))
    n=x[1]~strip~upper; if n=="" then iterate
    self~nameOk(n); if n~left(3)=="TAB" then call fault "NOT_MODELLED","the table" n,"Modelled: arrays, whose names do not begin with TAB."
    if x[3]\=" " & x[3]~upper\=="P" then call fault "NOT_MODELLED","the format" x[3] "for the array" n
    k=self~numberIn(l~substr(36,4),"the number of elements of" n,1,9999); f=self~define(n,self~shape(n,x[2]~strip,x[4]~strip),x[2]~strip,x[4]~strip~left(1)~translate("0"," "),k); f~sequence=x[5]~upper~strip; if x[3]~upper=="P" then f~store="P"
    if f~sequence\=="" & "AD"~pos(f~sequence)=0 then call fault "BAD_OPERAND","the sequence of" n "is A, D or blank"
    if a\==.nil then do; if a~perRecord>0 then a~partner=f; f~perRecord=0; end
    else do; a=f; if l~substr(33,3)\="" then do; f~perRecord=self~numberIn(l~substr(33,3),"the entries per record of" n,1,999); waiting~append(f); end; end
  end
::method structure private                 /* I: the line of a data structure */
  expose names
  use arg l
  if l~substr(17,1)\=" " then call fault "NOT_MODELLED","a data structure that is described outside of the program"
  o=l~substr(18,1)~upper; if o\==" " & o\=="I" then call fault "NOT_MODELLED","a data structure with" o "in column 18"
  n=l~substr(7,6)~strip~upper; if n=="" then do; names=names+1; n=".DS"names; end; else self~nameOk(n)
  k=l~substr(48,4)~strip; if k=="" then k=0; else k=self~numberIn(k,"the length of" n,1,9999)
  f=self~define(n,"D",k,0); f~all=(o=="I"); f~occurs=0; x=l~substr(44,4)~strip; if x\=="" then f~occurs=self~numberIn(x,"the number of occurrences of" n,1,9999)
  return f
::method subfield private
  use arg ds,l
  n=l~substr(53,6)~strip~upper; if n~left(1)=="*" | l~substr(44,1)=="*" then call fault "NOT_MODELLED","the subfield" l~substr(44,15)~strip,"Subfields have places here, from and to."
  self~nameOk(n); a=self~numberIn(l~substr(44,4),"the first place of" n,1,9999); b=self~numberIn(l~substr(48,4),"the last place of" n,1,9999); if b<a then call fault "BAD_OPERAND",n "goes from" a "to" b
  size=b-a+1; q=l~substr(52,1)~strip; s=l~substr(43,1)~upper; if s\==" " & s\=="P" & s\=="B" then call fault "NOT_MODELLED","the format" s "for" n
  if s\==" " & q=="" then call fault "BAD_OPERAND",n "is" s", and has no decimal places in column 52"
  if ds~length<b then ds~length=b; f=self~fieldOf(n)
  if f\==.nil then if f~elements>0 & f~owner==.nil then do                      /* an array laid out in the structure */
    each=size/f~elements; f~store=s~translate("S"," "); if f~type=="C" then f~store=""; if each\=f~size then call fault "BAD_OPERAND","the array" n "takes" f~elements*f~size "bytes, and has" size "here"
  end; else f=.nil
  if f==.nil then do
    length=size; if s=="P" then length=2*size-1; if s=="B" then do; if wordpos(size,"2 4")=0 then call fault "BAD_OPERAND",n "is binary and has" size "bytes; 2 or 4"; if q\==0 then call fault "NOT_MODELLED","the binary field" n "with decimal places"; length=word("4 9",size/2); end
    if self~fieldOf(n)\==.nil then call fault "LABEL_TWICE",n "is defined twice"
    f=self~define(n,self~shape(n~strip,min(length,word("30 256",1+(q==""))),q),length,word(q 0,1)); if f~type=="N" then f~store=s~translate("S"," ")
  end
  f~owner=ds; f~from=a; if l~substr(8,1)~upper=="I" then do; f~value=l~substr(21,22)~strip; if f~value=="" then f~value=word("BLANK 0",1+(f~type=="N")); end; else if ds~all then f~value=word("BLANK 0",1+(f~type=="N"))
::method fieldOf private
  expose fields
  use arg n
  return fields[n]
/* ---- what the calculations define ---- */
::method definitions private
  expose ops line plists fields hasPssr waiting data
  list=.nil
  do c over ops
    line=c~line; n=c~result
    if c~op=="PLIST" then do; if plists[c~one]\==.nil then call fault "LABEL_TWICE","there are two parameter lists" c~one; list=.array~new; if c~one=="" then call fault "BAD_OPERAND","PLIST needs its name in factor 1"; plists[c~one]=list; iterate; end
    if c~op=="CALL" then do; list=.array~new; c~parms=list; iterate; end
    if c~op=="PARM" then do; if list==.nil then call fault "BAD_DIRECTIVE","PARM belongs to no CALL and no PLIST"; if n=="" then call fault "BAD_OPERAND","PARM needs a result field"; list~append(c); end; else if c~op\=="DEFN" then list=.nil
    if c~op=="BEGSR" & c~one=="*PSSR" then hasPssr=.true
    if c~op=="DEFN" then do
      if c~one\=="*LIKE" then call fault "NOT_MODELLED","DEFN with" c~one,"Modelled: *LIKE."; iterate
    end
    if c~length=="" then do; if c~decimals\=="" then call fault "BAD_OPERAND","column 52 has decimal places, and there is no length"; iterate; end
    if n=="" then call fault "BAD_OPERAND","there is a length, and no result field"
    if n~pos(",")>0 | n~left(1)=="*" then call fault "BAD_OPERAND",n "cannot be defined here"
    self~defineField(n,c~length,c~decimals)
  end
  do c over ops
    if c~op\=="DEFN" then iterate
    line=c~line; f=fields[c~two]; if c~two~left(3)=="*IN" then do; f=.RpgField~new; f~type="C"; f~length=1; f~decimals=0; end
    if f==.nil then call fault "UNDEFINED_LABEL",c~two "is not defined"; if f~type=="K" then call fault "BAD_OPERAND","DEFN *LIKE takes a field"
    n=f~length; x=c~length~space(0); if x\=="" then do; if \x~datatype("W") then call fault "BAD_OPERAND","DEFN with the length" x; if "+-"~pos(x~left(1))>0 then n=n+x; else n=x; end
    q=f~decimals; if f~type\=="N" then q=""; self~defineField(c~result,n,q)
  end
  /* the data behind ** go to the arrays that wait for them, in their order */
  if waiting~items\=data~items then call fault "BAD_DIRECTIVE","there are" waiting~items "arrays with entries per record, and" data~items "parts behind **","Each array of the compiler's has its own ** line."
  do k=1 to waiting~items
    a=waiting[k]; b=a~partner; v=.array~new; w=.array~new
    do r over data[k]; p=1; do a~perRecord while v~items<a~elements; v~append(r~substr(p,a~length)); p=p+a~length; if b\==.nil then do; w~append(r~substr(p,b~length)); p=p+b~length; end; end; end
    if data[k]~items>(a~elements+a~perRecord-1)%a~perRecord then call fault "BAD_DIRECTIVE","there are more records behind ** than" a~name "takes"
    a~value=v; if b\==.nil then b~value=w
  end
  if plists["*ENTRY"]\==.nil then do c over plists["*ENTRY"]
    line=c~line; f=fields[c~result]; if f==.nil then call fault "UNDEFINED_LABEL","the parameter" c~result "is not defined"
    if f~owner\==.nil then call fault "BAD_OPERAND","the parameter" f~name "lies in a data structure","Pass the data structure."; if f~type=="K" then call fault "BAD_OPERAND","the parameter" f~name "is a constant"
    if f~parm then call fault "LABEL_TWICE",f~name "is a parameter twice"; f~parm=.true
  end
::method defineField private
  expose fields
  use arg n,length,decimals
  f=fields[n]; type=self~shape(self~nameOk(n),length,decimals); if decimals=="" then decimals=0
  if f\==.nil then if f~elements>0 then do; if f~type==type & f~length=length & f~decimals=decimals then return; call fault "LABEL_TWICE",n "is an array, and defined as a field"; end
  if f\==.nil then if f~type=="D" & type=="C" & f~length=length then return
  self~define(n,type,length,decimals)
::method declarations private
  expose order decls plists numbered indicators
  own=.array~new
  own~append('DCL DD .INS CHAR(99) STAT INIT("'copies("0",99)'");'); own~append("DCL DD .IN(99) CHAR(1) DEF(.INS);")
  do i over indicators~allIndexes~sort; if i~datatype("W") then own~append("DCL DD .IN"i "CHAR(1) DEF(.INS) POS("i+0");"); else own~append("DCL DD .IN"i 'CHAR(1) STAT INIT("0");'); end
  do f over order
    if f~type\=="D" then iterate
    total=f~length; bytes=copies("40"x,f~length)
    if f~length=0 then call fault "BAD_DIRECTIVE","the data structure" f~name~changestr(".DS","") "has no length"
    do g over order; if g~owner==f & g~value\==.nil then bytes=bytes~overlay(self~image(g),g~from); end
    if f~parm then own~append("DCL DD" f~name "CHAR("total") PARM;")
    else if f~occurs>0 then do; own~append("DCL DD .O."f~name "CHAR("total*f~occurs") STAT INIT("self~bytes(bytes~copies(f~occurs))");"); own~append("DCL SPCPTR .Q."f~name "INIT(.O."f~name");"); own~append("DCL DD .K."f~name "BIN(4) STAT INIT(1);"); own~append("DCL DD" f~name "CHAR("total") BAS(.Q."f~name");"); end
    else own~append("DCL DD" f~name "CHAR("total") STAT INIT("self~bytes(bytes)");")
  end
  do f over order
    if f~type=="D" | f~type=="K" then iterate
    where="STAT"; if f~parm then where="PARM"; if f~owner\==.nil then do; where="DEF("f~owner~name") POS("f~from")"; if f~owner~occurs>0 then where="BAS(.Q."f~owner~name") POS("f~from")"; end
    if f~elements>0 then do
      t="DCL DD .A."f~name "CHAR("f~elements*f~size")" where; if where=="STAT" then t=t "INIT("self~bytes(self~image(f))")"; own~append(t";")
      if f~owner==.nil then where="DEF(.A."f~name")"; own~append("DCL DD" f~name"("f~elements")" f~declared where";"); iterate
    end
    t="DCL DD" f~name f~declared where; if where=="STAT" then t=t word('INIT("_") INIT(P_0_)',1+(f~type=="N"))~translate(" ","_")~changestr("P 0 ","P'0'"); own~append(t";")
  end
  if plists["*ENTRY"]\==.nil then do; if plists["*ENTRY"]~items>0 then do; p=.array~new; do c over plists["*ENTRY"]; f=self~fieldOf(c~result); if f~elements>0 then p~append(".A."f~name); else p~append(f~name); end; own~append("DCL OL .PARMS ("p~toString("L",", ")") PARM EXT MIN(0);"); end; end
  own~appendAll(decls); decls=own
::method image private                     /* the first bytes of a field or an array */
  use arg f
  if f~elements>0 & f~owner==.nil | f~value~isA(.array) then do
    o=.mutableBuffer~new; v=f~value; k=0
    do f~elements; k=k+1; x=.nil; if v\==.nil then x=v[k]; if x==.nil then o~append(f~encoded(0,"")); else if f~type=="C" then o~append(f~encoded(0,x)); else o~append(f~encoded(self~punched(x,f),"")); end
    return o~string
  end
  n=max(1,f~elements); v=f~value; if v=="BLANK" then return copies("40"x,n*f~size)
  if v~left(1)=="'" then do; if f~type=="N" then call fault "BAD_OPERAND",f~name "is a number, and its first value is" v; v=v~substr(2,v~length-2)~changestr("''","'"); if v~length>f~length then call fault "BAD_OPERAND","the first value of" f~name "is longer than the field"; return f~encoded(0,v)~copies(n); end
  if v~left(2)=="X'" & f~type=="C" then return v~substr(3,v~length-3)~x2c~left(f~length,"40"x)~copies(n)
  if v~datatype("N") & f~type=="N" then return f~encoded(v+0,"")~copies(n)
  call fault "NOT_MODELLED","the first value" v "for" f~name
::method punched private                   /* digits, the last one perhaps with the sign: J is -1, } is -0 */
  use arg x,f
  x=x~translate("0"," "); s=x~right(1)~upper; sign=1; k="}JKLMNOPQR"~pos(s); if k>0 then do; sign=-1; x=x~left(x~length-1)||(k-1); end; else do; k="{ABCDEFGHI"~pos(s); if k>0 then x=x~left(x~length-1)||(k-1); end
  if \x~datatype("W") | x~verify("0123456789")>0 then call fault "BAD_OPERAND","'"||x"' behind ** is no number for" f~name
  return sign*x/10**f~decimals
::method bytes private                     /* a constant of MI */
  use arg b
  if b~verify("40"x)=0 then return '" "'
  return "X'"||b~c2x"'"
/* ---- output ---- */
::method emit private
  expose code note here
  use arg t
  t=here~left(max(10,here~length+1))||t; here=""
  if note\=="" then do; t=t~left(max(64,t~length+1))"/*" note~changestr("*/","* /") "*/"; note=""; end
  code~append(t)
::method place private
  expose here
  use arg l
  if l\=="" then here=here||l":"
::method once private
  expose numbered decls
  use arg name,t
  if numbered["d"name]==.nil then do; numbered["d"name]=1; decls~append(t); end
  return name
::method fresh private                     /* labels .@n, binary .Bn, characters .Cn(length), decimal .Nn.d with 31 digits, zoned .Zn.m.d with their bytes .Zn.m.dC */
  expose numbered label
  use arg kind,m=0,q=0
  if kind=="@" then do; label=label+1; return ".@"label; end
  if kind=="N" then kind="N"q"."; if kind=="Z" then kind="Z"m"."q"."
  n=numbered["n"kind]; if n==.nil then n=0; n=n+1; numbered["n"kind]=n; n="."kind||n
  select case kind~left(1)
    when "C" then do; if numbered[n]==.nil then numbered[n]=m; else numbered[n]=max(m,numbered[n]); end
    when "B" then self~once(n,"DCL DD" n "BIN(4) AUTO;")
    when "N" then self~once(n,"DCL DD" n "PKD(31,"q") AUTO;")
    otherwise do; self~once(n,"DCL DD" n "ZND("m","q") AUTO;"); self~once(n"C","DCL DD" n"C CHAR("m") DEF("n");"); end
  end
  return n
::method quoted private
  use arg t
  if t=="" then t=" "
  if t~verify("'""","M")=0 & t~length<200 then return '"'t'"'
  return "X'"c2x(toEbcdic(t))"'"
::method indicator private                 /* the variable of an indicator */
  expose indicators
  use arg i
  if i=="L0" then call fault "BAD_OPERAND","L0 is always on, and nothing sets it"
  if i~datatype("W") & i~length=2 & i>0 then nop
  else if i=="LR" | i=="RT" | "HL"~pos(i~left(1))>0 & i~length=2 & i~right(1)~datatype("W") & i~right(1)>0 then nop
  else call fault "NOT_MODELLED","the indicator" i,"Modelled: 01 to 99, H1 to H9, L1 to L9, LR and RT."
  indicators[i]=1; return ".IN"i
::method ending private                    /* does setting this one end the program some time? */
  expose ends
  use arg i
  if i=="LR" | i=="RT" | i~left(1)=="H" then ends=.true
/* ---- values ---- */
::method value private                     /* a factor or a result field -> RpgValue, or .nil when blank */
  expose fields looping
  use arg t,receiver=.false
  t=t~strip; if t=="" then return .nil
  if t~left(1)=="'" then do; if t~length<3 | t~right(1)\=="'" then call fault "BAD_OPERAND",t "is no literal"; x=t~substr(2,t~length-2)~changestr("''","'"); v=.RpgValue~characters(self~quoted(x),x~length); v~constant=x; return v; end
  if t~left(2)=="X'" & t~right(1)=="'" then do; x=t~substr(3,t~length-3); if \x~datatype("X") | x~length//2=1 then call fault "BAD_OPERAND",t "is not pairs of hexadecimal digits"; v=.RpgValue~characters("X'"||x"'",x~length/2); v~hex=x; return v; end
  if t~verify("0123456789+-.")=0 then do; if \t~datatype("N") then call fault "BAD_OPERAND",t "is no number"; u=t~translate(" ","+-")~space(0); q=0; p=u~pos("."); if p>0 then q=u~length-p; v=.RpgValue~number("P'"||(t+0)"'",u~length-(p>0),q); v~constant=t+0; return v; end
  if t~left(1)=="*" then do
    if t~left(4)=="*ALL" then do; if t=="*ALL" then call fault "BAD_OPERAND","*ALL needs its characters"; x=t~substr(5)~strip; if x~left(1)\=="'" | x~right(1)\=="'" then call fault "BAD_OPERAND",t; v=.RpgValue~figurative("*ALL"); v~constant=x~substr(2,x~length-2); return v; end
    if wordpos(t,"*BLANK *BLANKS *ZERO *ZEROS *HIVAL *LOVAL *ON *OFF")>0 then return .RpgValue~figurative(t~strip("T","S"))
    if t=="*IN" then do; v=.RpgValue~characters(".IN",1); if looping>0 then v~text=".IN(.X)"; else v~elements=99; v~bytes=".INS"; return v; end
    if t~left(4)=="*IN," then do; v=.RpgValue~characters("",1); v~bytes=".INS"; v~elements=99; v~index=self~index(t~substr(5),99,"*IN"); v~text=".IN("v~index")"; v~whole=.false; return v; end
    if t~left(3)=="*IN" & t~length=5 then do; if receiver then self~ending(t~right(2)); return .RpgValue~characters(self~indicator(t~right(2)),1); end
    call fault "NOT_MODELLED","the name" t
  end
  if wordpos(t,"UDATE UDAY UMONTH UYEAR PAGE")>0 & fields[t]==.nil then call fault "NOT_MODELLED",t,"A date from outside would make the run different every day; pass it as a parameter."
  parse var t n "," i; f=fields[n]; if f==.nil then call fault "UNDEFINED_LABEL",n "is not defined","The result field of a calculation is defined by its length in columns 49 to 51."
  if f~type=="K" then do; if receiver then call fault "BAD_OPERAND",n "is a constant"; if f~value=="" then call fault "BAD_OPERAND",n "has no value"; return self~value(f~value); end
  if f~type=="D" then do; if i\=="" then call fault "BAD_OPERAND",n "is a data structure and has no index"; v=.RpgValue~characters(n,f~length); v~field=f; return v; end
  if f~type=="N" then v=.RpgValue~number(n,f~length,f~decimals); else v=.RpgValue~characters(n,f~length)
  v~field=f; v~store=f~store
  if f~elements=0 then do; if t~pos(",")>0 then call fault "BAD_OPERAND",n "is no array"; return v; end
  v~elements=f~elements; v~bytes=".A."n
  if t~pos(",")=0 then do; if looping>0 then do; v~text=n"(.X)"; v~whole=.false; v~looped=.true; end; else v~whole=.true; return v; end
  v~index=self~index(i,f~elements,n); v~text=n"("v~index")"; v~whole=.false; return v
::method index private
  use arg i,most,n
  i=i~strip; if i~datatype("W") then do; if i<1 | i>most then call fault "OUTSIDE_ARRAY",n "has" most "elements, and" i "is none of them"; return i+0; end
  v=self~value(i); if v==.nil then call fault "BAD_OPERAND",n "has an index that is blank"; if v~kind\=="N" | v~decimals\=0 | v~whole then call fault "BAD_OPERAND","the index" i "of" n "is no whole number"
  if v~constant\==.nil then return self~index(v~constant,most,n)
  b=self~fresh("B"); self~emit("CPYNV" b"," v~text";"); return b
::method need private
  use arg t,c,what,receiver=.false
  v=self~value(t,receiver); if v==.nil then call fault "BAD_OPERAND",c~op "needs" what
  return v
::method number private                    /* a numeric value that is no whole array */
  use arg t,c,what,receiver=.false
  v=self~need(t,c,what,receiver); if v~kind=="F" then if v~name=="*ZERO" then do; v=.RpgValue~number("P'0'",1,0); v~constant=0; end; else if v~name=="*HIVAL" | v~name=="*LOVAL" then return v
  if v~kind\=="N" then call fault "BAD_OPERAND",c~op":" t "is no number"
  if v~whole then call fault "BAD_OPERAND",c~op":" t "is a whole array","ARR,X is one element."
  return v
::method text private                      /* characters, one field */
  use arg t,c,what,receiver=.false
  v=self~need(t,c,what,receiver); if v~kind\=="C" then call fault "BAD_OPERAND",c~op":" t "is not characters"
  if v~whole then call fault "BAD_OPERAND",c~op":" t "is a whole array","ARR,X is one element."
  return v
::method pieces private                    /* NAME:N */
  use arg t
  p=0; if t~left(1)=="'" then do; p=2; do while p<=t~length; if t~substr(p,2)=="''" then p=p+2; else if t~substr(p,1)=="'" then leave; else p=p+1; end; end
  q=t~pos(":",p+1); if q=0 then return .array~of(t,""); if q=t~length then call fault "BAD_OPERAND","there is nothing behind : in" t
  return .array~of(t~left(q-1)~strip,t~substr(q+1)~strip)
::method plain private                     /* characters that a part can be taken of: a variable that is no element */
  use arg v
  if v~constant==.nil & v~hex==.nil & v~index=="" & v~text~pos("(")=0 then return v~text
  t=self~fresh("C",v~length); self~emit("CPYBLAP" t"," v~text', " ";'); return t
::method image2 private                    /* the digits of a number as characters; magnitude: without the sign */
  use arg v,magnitude=.false
  if v~constant\==.nil then do; d=(abs(v~constant)*10**v~decimals)~format(,0)~right(v~digits,"0"); if v~constant<0 & \magnitude then return "X'"||toEbcdic(d~left(d~length-1))~c2x||"D"d~right(1)"'"; return '"'d'"'; end
  z=self~fresh("Z",v~digits,v~decimals); self~emit(word("CPYNV EXTRMAG",1+magnitude) z"," v~text";"); return z"C"
::method pattern private                   /* a figurative constant as characters */
  use arg v
  select case v~name; when "*BLANK" then return '" "'; when "*ZERO","*OFF" then return '"0"'; when "*ON" then return '"1"'; when "*HIVAL" then return "X'FF'"; when "*LOVAL" then return "X'00'"; otherwise return self~quoted(v~constant); end
::method nines private
  use arg v,like
  return "P'"word("- +",1+(v~name=="*HIVAL"))~strip("L","+")||(copies(9,like~digits)/10**like~decimals)"'"
/* ---- results ---- */
::method calculate private                 /* an instruction whose receiver is a result field; a binary field takes 4 or 9 digits */
  use arg how,r,rest,adjust=.false
  how=how||word("  (R)",1)~copies(adjust)
  if r~store=="B" then do; t=self~once(".D"r~digits,"DCL DD .D"r~digits "PKD("r~digits",0) AUTO;"); self~emit(how t"," rest";"); self~emit("CPYNV" r~text"," t";"); return; end
  self~emit(how r~text"," rest";")
::method indicate private                  /* the resulting indicators, from an instruction that compares */
  use arg c,what,rest="",wanted="HI LO EQ"
  d=.directory~new
  if c~hi\=="" then d[c~hi]="H"; if c~lo\=="" then do; if d[c~lo]==.nil then d[c~lo]=""; d[c~lo]=d[c~lo]"L"; end; if c~eq\=="" then do; if d[c~eq]==.nil then d[c~eq]=""; d[c~eq]=d[c~eq]"E"; end
  if d~items=0 then return .false
  t=""; do i over d~allIndexes~sort; if d[i]=="HLE" then do; self~emit("CPYBLA" self~indicator(i)', "1";'); iterate; end; t=t"," word("HI LO EQ NEQ NLO NHI",wordpos(d[i],"H L E HL HE LE"))"("self~indicator(i)")"; self~ending(i); end
  if t\=="" then self~emit(what"(I)" rest "/" t~substr(3)";"); return .true
::method signs private                     /* + - 0 of a numeric result */
  use arg c,r
  self~indicate(c,"CMPNV",r~text", 0")
::method set private
  use arg i,v
  if i\=="" then do; if v then self~ending(i); self~emit("CPYBLA" self~indicator(i)', "'v'";'); end
::method allOff private
  use arg c
  d=.set~new; do i over .array~of(c~hi,c~lo,c~eq); if i\=="" & \d~hasIndex(i) then do; d~put(i); self~set(i,0); end; end
::method none private                      /* no resulting indicators, no half adjust */
  use arg c,adjust=""
  if c~hi c~lo c~eq~strip\="" then call fault "BAD_OPERAND",c~op "takes no resulting indicators here"
  if c~adjust\=="" & adjust~pos(c~adjust)=0 then call fault "BAD_OPERAND",c~op "with" c~adjust "in column 53"
::method column53 private
  use arg c,allowed
  if c~adjust\=="" & allowed~pos(c~adjust)=0 then call fault "BAD_OPERAND",c~op "with" c~adjust "in column 53"
  return c~adjust\==""
/* ---- conditions ---- */
::method unless private                    /* groups joined by OR, each a list joined by AND: goes to the label when none holds */
  use arg groups,no
  yes=self~fresh("@")
  do g=1 to groups~items
    last=(g=groups~items); if last then away=no; else away=self~fresh("@")
    do x over groups[g]
      if x[1]=="I" then do; if x[3]=="L0" then do; if x[2] then self~emit("B" away";"); iterate; end; self~emit("CMPBLA(B)" self~indicator(x[3])', "1" /' word("NEQ EQ",1+x[2])"("away");"); end
      else self~compared(x[2],x[3],"B",word("NEQ EQ NHI NLO LO HI",wordpos(x[3],"EQ NE GT LT GE LE"))"("away")")
    end
    if \last then do; self~emit("B" yes";"); self~place(away); end
  end
  if groups~items>1 then self~place(yes)
::method relation private                  /* IFxx -> xx */
  use arg c,n
  x=c~op~substr(n+1); if wordpos(x,"EQ NE GT LT GE LE")=0 then call fault "NOT_MODELLED","the operation" c~op,"Modelled:" .RpgTranslator~operationList
  return x
::method compared private                  /* the comparison of an operation's two factors */
  expose line
  use arg c,x,how,to
  was=line; line=c~line; a=self~need(c~one,c,"factor 1"); b=self~need(c~two,c,"factor 2"); r=self~comparison(a,b,c)
  self~emit(r[1]"("how")" r[2] "/" to";"); line=was
::method comparison private
  use arg a,b,c
  if a~whole | b~whole then call fault "BAD_OPERAND",c~op "compares a whole array"
  if a~kind=="F" & b~kind=="F" then call fault "BAD_OPERAND",c~op "compares two figurative constants"
  if a~kind=="F" then return .array~of(self~pair(b,a)[1],self~pair(b,a)[3]"," self~pair(b,a)[2]||self~pair(b,a)[4])
  if b~kind=="F" then do; p=self~pair(a,b); return .array~of(p[1],p[2]"," p[3]||p[4]); end
  if a~kind\==b~kind then call fault "BAD_OPERAND",c~op "compares a number with characters:" c~one "and" c~two,"Both must be numbers, or both characters."
  if a~kind=="N" then return .array~of("CMPNV",a~text"," b~text)
  return .array~of("CMPBLAP",a~text"," b~text', " "')
::method pair private                      /* a value and a figurative constant: instruction, both texts, the pad */
  use arg a,f
  if a~kind=="N" then do; select case f~name; when "*ZERO" then return .array~of("CMPNV",a~text,"0",""); when "*HIVAL","*LOVAL" then return .array~of("CMPNV",a~text,self~nines(f,a),""); otherwise call fault "BAD_OPERAND","compares a number with" f~name; end; end
  t=self~pattern(f); if f~name=="*ALL" then return .array~of("CMPBLAP",a~text,self~quoted(f~constant~copies(a~length%f~constant~length+1)~left(a~length)),', " "')
  return .array~of("CMPBLAP",a~text,t,"," t)
/* ---- one operation ---- */
::method operation private
  expose line note at ops stack looping numbered inSub code
  use arg c
  if wordpos(c~op,"PLIST PARM DEFN")>0 then return
  do k over numbered~allIndexes; if k~left(1)=="n" then numbered[k]=0; end
  note=c~line c~text~space; o=c~op; skip=""
  if c~level~left(1)=="L" & c~level\=="L0" then do; skip=self~fresh("@"); self~emit("CMPBLA(B)" self~indicator(c~level)', "1" / NEQ('skip");"); end
  if wordpos(o,"TAG BEGSR ENDSR ELSE OTHER")>0 | wordpos(o~left(2),"WH AN OR")>0 & o~length=4 | o~left(3)=="AND" & o~length=5 then do; if c~conditions\==.nil then call fault "BAD_DIRECTIVE",o "takes no conditioning indicators"; end
  opens=(o=="DO" | o=="SELEC" | wordpos(o~left(2),"IF")>0 & o~length=4 | wordpos(o~left(3),"DOU DOW")>0 & o~length=5)
  if skip\=="" & (opens | wordpos(o~left(3),"END ELS OTH")>0) then call fault "NOT_MODELLED",o "in a total calculation of the level" c~level,"Put the group into a subroutine and call it there."
  if opens then do; end=self~fresh("@"); if c~conditions\==.nil then self~unless(c~conditions,end); self~open(c,end); return; end
  if o~left(3)=="END" & o\=="ENDSR" then do; self~close(c); return; end
  if c~conditions\==.nil then do; if skip=="" then skip=self~fresh("@"); self~unless(c~conditions,skip); end
  /* an operation with a whole array as its result is done for each element */
  if wordpos(o,"ADD SUB MULT DIV SQRT Z-ADD Z-SUB MOVE MOVEL MHHZO MHLZO MLHZO MLLZO")>0 then do
    f=self~fieldOf(c~result); whole=(c~result=="*IN"); if f\==.nil then whole=(f~elements>0)      /* no comma: a whole array */
    if whole then do; self~elementwise(c); self~place(skip); return; end
  end
  select
    when wordpos(o,"ADD SUB MULT DIV Z-ADD Z-SUB")>0 then self~arithmetic(c)
    when o=="MVR" then self~remainder(c)
    when o=="SQRT" then self~root(c)
    when o=="XFOOT" then self~xfoot(c)
    when o=="MOVE" | o=="MOVEL" then self~move(c)
    when o=="MOVEA" then self~moveArray(c)
    when wordpos(o,"MHHZO MHLZO MLHZO MLLZO")>0 then self~moveZone(c)
    when o=="COMP" then do; a=self~need(c~one,c,"factor 1"); b=self~need(c~two,c,"factor 2"); x=self~comparison(a,b,c); if \self~indicate(c,x[1],x[2]) then call fault "BAD_OPERAND","COMP needs a resulting indicator"; end
    when o=="SETON" | o=="SETOF" then do; self~column53(c,""); if c~hi c~lo c~eq="" then call fault "BAD_OPERAND",o "needs an indicator in columns 54 to 59"; do i over .array~of(c~hi,c~lo,c~eq); self~set(i,o=="SETON"); end; end
    when o=="GOTO" then self~emit("B" self~jump(c~two)";")
    when o=="TAG" then do; self~tag(c~one); end
    when o~left(3)=="CAB" then do
      x=c~op~substr(4); a=self~need(c~one,c,"factor 1"); b=self~need(c~two,c,"factor 2"); y=self~comparison(a,b,c); self~indicate(c,y[1],y[2])
      if x=="" then do; if c~result=="" then call fault "BAD_OPERAND","CAB without a relation needs a TAG in the result field"; self~emit("B" self~jump(c~result)";"); end
      else do; self~relation(c,3); if c~result\=="" then self~emit(y[1]"(B)" y[2] "/" word("EQ NEQ HI LO NLO NHI",wordpos(x,"EQ NE GT LT GE LE"))"("self~jump(c~result)");"); end
    end
    when o~left(3)=="CAS" then do; self~cas(c,skip); return; end
    when o=="ITER" | o=="LEAVE" then do; k=stack~items; do while k>0; if stack[k][1]=="DO" then leave; k=k-1; end; if k=0 then call fault "BAD_DIRECTIVE",o "is in no DO group"; self~emit("B" stack[k][word("4 3",1+(o=="LEAVE"))]";"); end
    when o=="ELSE" then do; f=self~top(c,"IF"); if f[5]=="" then call fault "BAD_DIRECTIVE","there are two ELSE for one IF"; self~emit("B" f[3]";"); self~place(f[5]); f[5]=""; end
    when o~left(2)=="WH" & o~length=4 then do; f=self~top(c,"SELEC"); if f[5]=="" then call fault "BAD_DIRECTIVE","a WH stands behind OTHER"; if f[6] then self~emit("B" f[3]";"); f[6]=.true; self~place(f[5]); f[5]=self~fresh("@"); self~unless(self~group(c,2),f[5]); end
    when o=="OTHER" then do; f=self~top(c,"SELEC"); if \f[6] then call fault "BAD_DIRECTIVE","OTHER stands before the first WH"; self~emit("B" f[3]";"); self~place(f[5]); f[5]=""; end
    when o=="EXSR" then self~perform(c~two)
    when o=="BEGSR" then self~begin(c)
    when o=="ENDSR" then self~finish(c)
    when o=="RETRN" then do; self~returns; end
    when o=="CALL" then self~doCall(c)
    when o=="DSPLY" then self~display(c)
    when o=="CLEAR" then self~clear(c)
    when o=="OCUR" then self~occurrence(c)
    when o=="LOKUP" then self~lookup(c)
    when o=="SORTA" then self~sortArray(c)
    when o=="CAT" then self~join(c)
    when o=="SUBST" then self~part(c)
    when o=="SCAN" then self~scan(c)
    when o=="CHECK" | o=="CHEKR" then self~check(c)
    when o=="XLATE" then self~translateText(c)
    when o=="TESTN" then self~testNumber(c)
    when o=="TESTZ" then self~testZone(c)
    when o=="TESTB" | o=="BITON" | o=="BITOF" then self~bits(c)
    otherwise do
      if wordpos(o~left(3),"AND")>0 | o~left(2)=="OR" & o~length=4 then call fault "BAD_DIRECTIVE",o "stands behind no IF, DOU, DOW or WH"
      if wordpos(o,"READ READE READP REDPE CHAIN SETLL SETGT WRITE UPDAT DELET EXCPT EXFMT OPEN CLOSE FEOD KLIST KFLD ACQ REL NEXT POST FORCE UNLCK COMIT ROLBK READC IN OUT")>0 then call fault "NOT_MODELLED","the operation" o", which works on files","This release has the calculations; files come next."
      call fault "NOT_MODELLED","the operation" o,"Modelled:" .RpgTranslator~operationList
    end
  end
  self~place(skip)
::method elementwise private
  expose looping note
  use arg c
  if c~hi c~lo c~eq\="" then call fault "BAD_OPERAND",c~op "with a whole array takes no resulting indicators"
  n=9999; do t over .array~of(c~one,c~two,c~result); g=self~fieldOf(t); if g\==.nil then if g~elements>0 then n=min(n,g~elements); if t=="*IN" then n=min(n,99); end
  r=self~value(c~result,.true)
  f=self~value(c~two); if c~op~left(4)=="MOVE" & f~kind=="F" & r~kind=="C" then if self~pattern(f)~length<4 | f~name=="*HIVAL" | f~name=="*LOVAL" then do; self~emit("CPYBREP" r~bytes"," self~pattern(f)";"); return; end
  self~once(".X","DCL DD .X BIN(4) AUTO;"); self~emit("CPYNV .X, 1;"); top=self~fresh("@"); self~place(top); looping=n
  select
    when c~op=="SQRT" then self~root(c)
    when c~op~left(4)=="MOVE" then self~move(c)
    when c~op~left(1)=="M" & c~op\=="MULT" then self~moveZone(c)
    otherwise self~arithmetic(c)
  end
  looping=0; self~emit("ADDN(S) .X, 1;"); self~emit("CMPNV(B) .X," n "/ NHI("top");")
/* ---- arithmetic ---- */
::method arithmetic private
  expose at ops
  use arg c
  h=self~column53(c,"H"); r=self~number(c~result,c,"a result field",.true); b=self~number(c~two,c,"factor 2")
  if b~kind=="F" then b=.RpgValue~number(self~nines(b,r),r~digits,r~decimals)
  if c~op=="Z-ADD" then self~calculate("CPYNV",r,b~text,h)
  else if c~op=="Z-SUB" then do; if h then self~calculate("SUBN",r,"0," b~text,h); else self~calculate("NEG",r,b~text); end
  else do
    if c~one=="" then a=r; else a=self~number(c~one,c,"factor 1")
    if a~kind=="F" then call fault "BAD_OPERAND",c~op "calculates with" c~one
    if c~op=="DIV" then do; x=ops[at]; if x\==.nil then if x~op=="MVR" then do
      if h then call fault "BAD_OPERAND","DIV with H, and MVR behind it"; if a~decimals>9 | b~decimals>9 then call fault "NOT_MODELLED","MVR of these factors"
      q=max(a~decimals,b~decimals+r~decimals); m=self~once(".MA","DCL DD .MA PKD(31,9) AUTO;"); n=self~once(".MB","DCL DD .MB PKD(31,9) AUTO;"); self~emit("CPYNV .MA," a~text";"); self~emit("CPYNV .MB," b~text";"); x~parms=.array~of(r~text,q)
    end; end
    self~calculate(word("ADDN SUBN MULT DIV",wordpos(c~op,"ADD SUB MULT DIV")),r,a~text"," b~text,h)
  end
  self~signs(c,r)
::method remainder private                 /* MVR: what the DIV before left over; it has the sign of the dividend */
  use arg c
  if c~parms==.nil then call fault "BAD_DIRECTIVE","MVR does not stand right behind DIV"; self~column53(c,""); if c~one c~two\="" then call fault "BAD_OPERAND","MVR takes no factors"
  r=self~number(c~result,c,"a result field",.true); n=self~fresh("N",31,c~parms[2]); self~emit("MULT" n"," c~parms[1]", .MB;"); self~calculate("SUBN",r,".MA," n); self~signs(c,r)
::method root private                      /* Newton's steps from above with 12 decimal places, until one does not go down */
  use arg c
  h=self~column53(c,"H"); if c~one\=="" then call fault "BAD_OPERAND","SQRT takes no factor 1"; r=self~number(c~result,c,"a result field",.true); a=self~number(c~two,c,"factor 2"); if a~kind=="F" then call fault "BAD_OPERAND","SQRT of" c~two
  if a~digits-a~decimals>18 then call fault "NOT_MODELLED","SQRT of a number with" a~digits "digits"
  x=self~fresh("N",31,12); y=self~fresh("N",31,12); s=self~fresh("N",31,12); ok=self~fresh("@"); top=self~fresh("@"); done=self~fresh("@"); big=self~fresh("@")
  self~emit("CPYNV" x"," a~text";"); self~emit("CMPNV(B)" x", 0 / NLO("ok");"); self~fail(c,"RPG0101","Negative argument for a square root.",""); self~place(ok); self~emit("CPYNV" s"," x";"); self~emit("CMPNV(B)" x", 0 / EQ("done");")
  self~emit("CMPNV(B)" x", 1 / NLO("top");"); self~emit("CPYNV" x", 1;"); self~place(top); self~emit("DIV" y"," s"," x";"); self~emit("ADDN(S)" y"," x";"); self~emit("DIV(S)" y", 2;"); self~emit("CMPNV(B)" y"," x "/ NLO("done");"); self~emit("CPYNV" x"," y";"); self~emit("B" top";")
  self~place(done); self~calculate("CPYNV",r,x,h); self~signs(c,r)
::method xfoot private
  use arg c
  h=self~column53(c,"H"); r=self~number(c~result,c,"a result field",.true); a=self~need(c~two,c,"factor 2"); if \a~whole | a~kind\=="N" then call fault "BAD_OPERAND","XFOOT adds up a numeric array"
  s=self~fresh("N",31,a~decimals); i=self~fresh("B"); top=self~fresh("@"); self~emit("CPYNV" s", 0;"); self~emit("CPYNV" i", 1;"); self~place(top); self~emit("ADDN(S)" s"," a~field~name"("i");"); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," a~elements "/ NHI("top");"); self~calculate("CPYNV",r,s,h); self~signs(c,r)
/* ---- moves ---- */
::method move private
  use arg c
  pad=self~column53(c,"P"); if c~one\=="" then call fault "BAD_OPERAND",c~op "takes no factor 1"; f=self~need(c~two,c,"factor 2"); r=self~need(c~result,c,"a result field",.true); self~moveValue(f,r,c~op=="MOVE",pad,c)
  if r~kind=="N" then self~signs(c,r)
  else if c~hi c~lo\="" then call fault "BAD_OPERAND",c~op "to characters has an indicator for blank only, in columns 58 and 59"; else if c~eq\=="" then self~emit("CMPBLAP(I)" r~text', " ", " " / EQ('self~indicator(c~eq)");")
::method moveValue private                 /* IBM: MOVE from the right, MOVEL from the left, as many as the shorter one has; the sign of a number lies in its last digit */
  use arg f,r,right,pad,c
  if f~whole | r~whole then call fault "BAD_OPERAND",c~op "moves a whole array into one field, or the other way","MOVEA."
  if f~kind=="F" then do
    if r~kind=="C" then do; if f~name=="*ALL" then self~emit("CPYBLA" r~text"," self~quoted(f~constant~copies(r~length%f~constant~length+1)~left(r~length))";"); else self~emit("CPYBREP" r~text"," self~pattern(f)";"); return; end
    select case f~name; when "*ZERO" then self~emit("CPYNV" r~text", 0;"); when "*HIVAL","*LOVAL" then self~emit("CPYNV" r~text"," self~nines(f,r)";"); otherwise call fault "BAD_OPERAND",c~op "moves" f~name "into a number"; end; return
  end
  how=word("CPYBLA CPYBRA",1+right)
  if r~kind=="C" then do; if f~kind=="N" then x=self~image2(f); else x=f~text; if pad then self~emit(how"P" r~text"," x', " ";'); else self~emit(how r~text"," x";"); return; end
  m=f~digits; if f~kind=="C" then m=f~length; n=r~digits; z=self~fresh("Z",n,r~decimals)
  if m<n then if pad then self~emit("CPYNV" z", 0;"); else self~emit("CPYNV" z"," r~text";")
  if f~kind=="N" then do
    if f~constant==.nil & m=n & f~decimals=r~decimals then do; self~emit("CPYNV" r~text"," f~text";"); return; end
    if right | m=n then self~emit(how z"C," self~image2(f)";")
    else do; self~emit("CPYBLA" z"C," self~image2(f,m<n)";"); if m>n then do; plus=self~fresh("@"); self~emit("CMPNV(B)" f~text", 0 / NLO("plus");"); self~emit("NEG(S)" z";"); self~place(plus); end; end
  end
  else do                                      /* characters into a number: the low half of each byte; a high half D in the last one is a minus */
    k=min(m,n); t=self~fresh("C",k); if m<n & \right then signed=.false; else signed=.true
    self~emit(how t"(1:"k")," f~text";"); if signed then do; s=self~fresh("C",1); self~emit("CPYBRA" s"(1:1)," f~text";"); self~emit("AND" s"(1:1)," s"(1:1), X'F0';"); end
    self~emit("OR" t"(1:"k")," t"(1:"k"), X'"copies("F0",k)"';"); self~emit(how z"C," t"(1:"k");")
    if signed then do; plus=self~fresh("@"); self~emit("CMPBLA(B)" s"(1:1), X'D0' / NEQ("plus");"); self~emit("NEG(S)" z";"); self~place(plus); end
  end
  self~emit("CPYNV" r~text"," z";")
::method stretch private                   /* the bytes of an array from an element on, or of a field */
  use arg v
  if v~elements=0 then return self~plain(v)
  all=v~elements*v~length
  if v~whole | v~index=1 then return v~bytes
  if v~index~datatype("W") then do; from=(v~index-1)*v~length+1; return v~bytes"("from":"all-from+1")"; end
  b=self~fresh("B"); n=self~fresh("B"); self~emit("SUBN" b"," v~index", 1;"); self~emit("MULT(S)" b"," v~length";"); self~emit("SUBN" n"," all"," b";"); self~emit("ADDN(S)" b", 1;"); return v~bytes"("||b":"n")"
::method moveArray private
  use arg c
  pad=self~column53(c,"P"); self~none(c,"P"); f=self~need(c~two,c,"factor 2"); r=self~need(c~result,c,"a result field",.true)
  if f~elements=0 & r~elements=0 then call fault "BAD_OPERAND","MOVEA needs an array in factor 2 or the result field"
  if f~elements>0 & r~elements>0 then if f~bytes==r~bytes then call fault "BAD_OPERAND","MOVEA moves an array into itself"
  if f~kind=="N" | r~kind\=="C" then call fault "NOT_MODELLED","MOVEA with numbers","Modelled: arrays and fields of characters, and *IN."
  if r~bytes==".INS" then self~ending("")
  to=self~stretch(r); if f~kind=="F" then do; self~emit("CPYBREP" to"," self~pattern(f)";"); return; end
  if f~constant\==.nil | f~hex\==.nil then from=f~text; else from=self~stretch(f)
  if pad then self~emit("CPYBLAP" to"," from', " ";'); else self~emit("CPYBLA" to"," from";")
::method moveZone private                  /* MLHZO: from the low, the last place, to the high, the first one */
  use arg c
  self~column53(c,""); f=self~text(c~two,c,"factor 2"); r=self~text(c~result,c,"a result field",.true); w=self~plain(r); s=self~plain(f)
  from=1; if c~op~substr(2,1)=="L" then from=f~length; to=1; if c~op~substr(3,1)=="L" then to=r~length
  self~emit("CPYHEXZZ" w"("to":1)," s"("from":1);"); if w\==r~text then self~emit("CPYBLA" r~text"," w";")
::method clear private
  use arg c
  self~none(c); if c~one c~two\="" then call fault "NOT_MODELLED","CLEAR with factors"
  r=self~need(c~result,c,"a result field",.true); if r~field~isA(.RpgField) then if r~field~type=="D" then do; self~clearStructure(r~field); return; end
  if r~whole then do; if r~kind=="C" then do; self~emit("CPYBREP" r~bytes"," word('"_" "0"',1+(r~bytes==".INS"))~translate(" ","_")";"); return; end; d=.RpgOperation~new; d~op="Z-ADD"; d~one=""; d~two="0"; d~result=c~result; d~line=c~line; self~elementwise(d); return; end
  if r~kind=="N" then self~emit("CPYNV" r~text", 0;"); else self~emit("CPYBREP" r~text"," word('"_" "0"',1+(r~text~left(3)==".IN"))~translate(" ","_")";")
::method clearStructure private
  expose order
  use arg f
  self~emit("CPYBREP" f~name', " ";')
  do g over order; if g~owner\==f | g~type\=="N" then iterate; if g~elements>0 then do; d=.RpgOperation~new; d~op="Z-ADD"; d~one=""; d~two="0"; d~result=g~name; self~elementwise(d); end; else self~emit("CPYNV" g~name", 0;"); end
/* ---- groups ---- */
::method group private                     /* IFxx and the ANDxx and ORxx behind it */
  expose at ops note
  use arg c,n
  groups=.array~of(.array~of(.array~of("X",c,self~relation(c,n))))
  do while at<=ops~items
    x=ops[at]; if x~op~left(3)=="AND" & x~op~length=5 then k=3; else if x~op~left(2)=="OR" & x~op~length=4 then k=2; else leave
    if x~conditions\==.nil then call fault "BAD_DIRECTIVE",x~op "takes no conditioning indicators"
    at=at+1; y=.array~of("X",x,self~relation(x,k)); if k=3 then groups[groups~items]~append(y); else groups~append(.array~of(y))
  end
  return groups
::method open private                      /* a frame: kind, line, end, where ITER goes, where a false condition goes, more */
  expose stack
  use arg c,end
  o=c~op; again=self~fresh("@"); top=self~fresh("@")
  select
    when o~left(2)=="IF" then do; no=self~fresh("@"); self~unless(self~group(c,2),no); stack~append(.array~of("IF",c~line,end,"",no,.nil)); end
    when o=="SELEC" then stack~append(.array~of("SELEC",c~line,end,"",self~fresh("@"),.false))
    when o~left(3)=="DOW" then do; self~place(top); self~unless(self~group(c,3),end); stack~append(.array~of("DO",c~line,end,again,top,.nil)); end
    when o~left(3)=="DOU" then do; g=self~group(c,3); self~place(top); stack~append(.array~of("DO",c~line,end,again,top,g)); end
    otherwise do                               /* DO: the index is compared with the limit before every pass */
      if c~result=="" then do; n=".I"c~line; self~once(n,"DCL DD" n "PKD(15,0) AUTO;"); x=n; end; else do; r=self~number(c~result,c,"a result field",.true); if r~decimals\=0 then call fault "BAD_OPERAND","DO counts with" c~result", which has decimal places"; x=r~text; if r~index\=="" & \r~index~datatype("W") then call fault "NOT_MODELLED","DO counts with" c~result; end
      a="1"; if c~one\=="" then a=self~number(c~one,c,"factor 1")~text; self~emit("CPYNV" x"," a";"); self~place(top)
      b="1"; if c~two\=="" then b=self~number(c~two,c,"factor 2")~text; self~emit("CMPNV(B)" x"," b "/ HI("end");"); stack~append(.array~of("DO",c~line,end,again,top,x))
    end
  end
::method top private
  expose stack
  use arg c,kind
  f=.nil; if stack~items>0 then f=stack[stack~items]
  if f==.nil then call fault "BAD_DIRECTIVE",c~op "belongs to no" kind
  if f[1]\==kind then call fault "BAD_DIRECTIVE",c~op "stands in the" f[1] "group that began on line" f[2]
  return f
::method close private
  expose stack
  use arg c
  if stack~items=0 then call fault "BAD_DIRECTIVE",c~op "ends nothing"
  f=stack[stack~items]; kind=f[1]; if c~op\=="END" then if c~op\=="END"word("DO IF SL CS",wordpos(kind,"DO IF SELEC CAS")) then call fault "BAD_DIRECTIVE",c~op "stands where the" kind "group ends that began on line" f[2]
  if c~conditions\==.nil & kind\=="DO" then call fault "BAD_DIRECTIVE",c~op "takes no conditioning indicators here"
  stack~delete(stack~items); if c~two\=="" & (kind\=="DO" | \f[6]~isA(.string)) then call fault "BAD_OPERAND",c~op "takes no factor 2 here"
  if kind=="DO" then do
    self~place(f[4]); if c~conditions\==.nil then self~unless(c~conditions,f[3])
    if f[6]~isA(.string) then do; b="1"; if c~two\=="" then b=self~number(c~two,c,"factor 2")~text; self~emit("ADDN(S)" f[6]"," b";"); self~emit("B" f[5]";"); end
    else if f[6]==.nil then self~emit("B" f[5]";")
    else self~unless(f[6],f[5])
  end
  else self~place(f[5])
  self~place(f[3])
::method closed private                    /* at the end of a section every group is closed */
  expose stack line
  if stack~items>0 then do; f=stack[stack~items]; line=f[2]; call fault "BAD_DIRECTIVE","the" f[1] "group has no END"; end
::method cas private
  expose stack
  use arg c,skip
  f=.nil; if stack~items>0 then f=stack[stack~items]
  if f\==.nil then if f[1]\=="CAS" then f=.nil
  if f==.nil then do; f=.array~of("CAS",c~line,self~fresh("@"),"","",.nil); stack~append(f); end
  x=c~op~substr(4); if skip=="" then skip=self~fresh("@")
  if c~one c~two\="" | x\=="" then do
    a=self~need(c~one,c,"factor 1"); b=self~need(c~two,c,"factor 2"); y=self~comparison(a,b,c); self~indicate(c,y[1],y[2])
    if x\=="" then do; self~relation(c,3); self~emit(y[1]"(B)" y[2] "/" word("NEQ EQ NHI NLO LO HI",wordpos(x,"EQ NE GT LT GE LE"))"("skip");"); end
  end
  self~perform(c~result); self~emit("B" f[3]";"); self~place(skip)
::method jump private
  expose jumps line inSub
  use arg l
  if l=="" then call fault "BAD_OPERAND","a branch needs a TAG"; jumps~append(.array~of(l,line,inSub)); return ".T."l
::method tag private
  expose tags inSub
  use arg l
  self~nameOk(l); if tags[l]\==.nil then call fault "LABEL_TWICE","the TAG" l "stands in the program twice"; tags[l]=inSub; self~place(".T."l)
/* ---- subroutines ---- */
::method perform private
  expose subs line decls
  use arg n
  if n=="" then call fault "BAD_OPERAND","a subroutine needs its name"
  self~known(n,line); n=n~strip("L","*"); self~emit("CALLI .S."n", *, .R."n";")
::method known private
  expose subs decls
  use arg n,l
  if subs[n]==.nil then do; subs[n]=l; decls~append("DCL INSPTR .R."n~strip("L","*")";"); end
::method begin private
  expose subs inSub
  use arg c
  if inSub\=="" then call fault "BAD_DIRECTIVE","BEGSR stands inside the subroutine" inSub; n=c~one; if n\=="*PSSR" & n\=="*INZSR" then self~nameOk(n)
  if subs[n]\==.nil then if subs[n]=0 then call fault "LABEL_TWICE","there are two subroutines" n
  self~known(n,0); subs[n]=0; inSub=n; self~emit("ENTRY .S."n~strip("L","*") "INT;")
::method finish private
  expose inSub hasPssr
  use arg c
  if inSub=="" then call fault "BAD_DIRECTIVE","ENDSR stands outside of a subroutine"; self~closed; if c~one\=="" then self~tag(c~one)
  if c~two\=="" & inSub\=="*PSSR" then call fault "BAD_OPERAND","ENDSR takes a point of return for *PSSR only"
  if inSub=="*PSSR" then do                    /* after an error: go on where factor 2 says; after EXSR: go back */
    to=c~two; if to=="" then to="*CANCL"; k=wordpos(to,"*CANCL *DETC *GETIN *TOTC"); if k=0 then call fault "NOT_MODELLED","ENDSR with" to,"Modelled: *CANCL *DETC *GETIN *TOTC, or blank."
    back=self~fresh("@"); self~once(".ERROR",'DCL DD .ERROR CHAR(1) STAT INIT("0");'); self~emit('CMPBLA(B) .ERROR, "1" / NEQ('back");"); self~emit('CPYBLA .ERROR, "0";'); if k>1 then self~emit("MODEXCPD .ANY, X'A000', X'01';"); self~emit("B" word(".@CANCEL .@DETAIL .@TOP .@TOTAL",k)";"); self~place(back)
  end
  self~emit("B .R."inSub~strip("L","*")";"); inSub=""
::method returns private
  expose ends
  ends=.true; self~emit("B .@RETRN;")
/* ---- the cycle ---- */
::method cycle private                     /* IBM's program cycle without a primary file */
  expose code note name plists indicators subs hasPssr errorTo messages lists
  use arg detail,total,routines
  called=(name\=="MAIN"); entry=.array~new; if plists["*ENTRY"]\==.nil then entry=plists["*ENTRY"]; halts=.array~new; do i over indicators~allIndexes~sort; if i~left(1)=="H" then halts~append(i); end
  if called | hasPssr then errorTo=".@ERROR"
  t="ENTRY *"; if entry~items>0 then t=t "(.PARMS)"; self~emit(t "EXT;")
  if called then do; self~once(".STATE",'DCL DD .STATE CHAR(1) STAT INIT("N");'); note="0 the cycle: did the call before end with LR?"; self~emit('CMPBLA(B) .STATE, "E" / EQ(.@FRESH);'); self~place(".@OPEN"); end
  if indicators["RT"]\==.nil then self~emit('CPYBLA .INRT, "0";')
  do p over entry; if p~one\=="" then do; note=p~line p~text~space; self~hand(p,p~result,p~one); end; end
  if subs["*INZSR"]\==.nil then do; if called then self~emit('CMPBLA(B) .STATE, "R" / EQ(.@BEGUN);'); note="0 the cycle: *INZSR"; self~emit("CALLI .S.INZSR, *, .R.INZSR;"); if called then self~place(".@BEGUN"); end
  if total~items>0 then do; note="0 the cycle: the first pass has no total calculations, unless LR is on"; if indicators["LR"]\==.nil then self~emit('CMPBLA(B) .INLR, "1" / NEQ(.@DETAIL);'); else self~emit("B .@DETAIL;"); end
  self~place(".@TOP"); if halts~items>0 then note="0 the cycle: a halt indicator"
  do h over halts; self~emit("CMPBLA(B)" self~indicator(h)', "1" / EQ(.@CANCEL);'); end
  lr=(indicators["LR"]\==.nil)
  if lr then do; note="0 the cycle: LR"; to=".@END"; if total~items>0 then to=".@LAST"; self~emit('CMPBLA(B) .INLR, "1" / EQ('to");"); end
  if indicators["RT"]\==.nil then do; note="0 the cycle: RT"; self~emit('CMPBLA(B) .INRT, "1" / EQ(.@BACK);'); end
  self~place(".@TOTAL")
  if total~items>0 then do; code~appendAll(self~labelled(total)); if lr then do; note="0 the cycle: LR"; self~emit('CMPBLA(B) .INLR, "1" / EQ(.@END);'); end; end
  self~place(".@DETAIL"); code~appendAll(self~labelled(detail)); note="0 the cycle begins again"; self~emit("B .@TOP;")
  if lr & total~items>0 then do; self~place(".@LAST"); do k=1 to 9; if indicators["L"k]\==.nil then self~emit("CPYBLA .INL"k', "1";'); end; self~emit("B .@TOTAL;"); end
  self~place(".@RETRN"); do h over halts; self~emit("CMPBLA(B)" self~indicator(h)', "1" / EQ(.@CANCEL);'); end
  if lr then self~emit('CMPBLA(B) .INLR, "1" / EQ(.@END);')
  self~place(".@BACK"); self~takeBack(entry); if called then self~emit('CPYBLA .STATE, "R";'); self~emit("RTX *;")
  self~place(".@END"); self~takeBack(entry); if called then self~emit('CPYBLA .STATE, "E";'); self~emit("RTX *;")
  if errorTo\=="" then do; self~place(".@ERROR"); note="0 an error that no indicator took"; self~emit("MODEXCPD .ANY, X'2000', X'01';"); if hasPssr then do; self~once(".ERROR",'DCL DD .ERROR CHAR(1) STAT INIT("0");'); self~emit('CPYBLA .ERROR, "1";'); self~emit("CALLI .S.PSSR, *, .R.PSSR;"); end; end
  self~place(".@CANCEL"); note="0 the program is given up, and its caller gets RPG9001"; if called then self~emit('CPYBLA .STATE, "E";'); self~message("RPG9001","The RPG program" name "ended with an error.",1); self~emit("RTX *;")
  if called then do; self~place(".@FRESH"); note="0 after LR everything has its first value again"; self~fresher; self~emit('CPYBLA .STATE, "N";'); self~emit("B .@OPEN;"); end
  code~appendAll(self~labelled(routines))
::method labelled private                  /* labels that wait stand before the first instruction of a list */
  expose here
  use arg a
  if here=="" | a~items=0 then return a
  if a[1]~strip~word(1)=="ENTRY" then self~emit("RTX *;"); else do; b=a~copy; l=here; here=""; x=b[1]; p=x~verify(" "); if x~left(1)==" " then b[1]=l~left(max(10,l~length+1))||x~substr(p); else b[1]=l||x; return b; end
  return a
::method takeBack private                  /* factor 2 of the parameters goes into their result fields */
  expose note
  use arg entry
  do p over entry; if p~two\=="" then do; note=p~line p~text~space; self~hand(p,p~two,p~result); end; end
::method hand private                      /* a parameter from one field to another: characters from the left and padded, numbers as Z-ADD */
  use arg c,from,to
  f=self~need(from,c,"a field"); r=self~need(to,c,"a field",.true); if f~whole | r~whole then call fault "NOT_MODELLED","PARM moves a whole array"
  if f~kind=="N" & r~kind=="N" then self~calculate("CPYNV",r,f~text); else if f~kind=="F" | f~kind=="C" & r~kind=="C" then self~moveValue(f,r,.false,.true,c); else call fault "BAD_OPERAND","PARM moves" from "to" to", a number and characters"
::method fresher private                   /* the storage of the program as at the beginning */
  expose order indicators hasPssr numbered
  self~emit('CPYBREP .INS, "0";'); do i over indicators~allIndexes~sort; if \i~datatype("W") then self~emit("CPYBLA .IN"i', "0";'); end
  do f over order
    if f~parm | f~type=="K" | f~owner\==.nil then iterate
    if f~type=="D" then do; b=copies("40"x,f~length); do g over order; if g~owner==f & g~value\==.nil then b=b~overlay(self~image(g),g~from); end; if f~occurs>0 then do; self~put(".O."f~name,b~copies(f~occurs)); self~emit("SETSPP .Q."f~name", .O."f~name";"); self~emit("CPYNV .K."f~name", 1;"); end; else self~put(f~name,b); iterate; end
    if f~elements>0 then do; self~put(".A."f~name,self~image(f)); iterate; end
    if f~type=="N" then self~emit("CPYNV" f~name", 0;"); else self~emit("CPYBREP" f~name', " ";')
  end
::method put private
  use arg n,b
  if b~verify("40"x)=0 then self~emit("CPYBREP" n', " ";'); else self~emit("CPYBLA" n", X'"||b~c2x"';")
/* ---- errors and messages ---- */
::method fail private                      /* an error of the program: the indicator in 56 and 57, or a message that an error routine can take */
  use arg c,id,t,done
  if c~lo\=="" & done\=="" then do; self~set(c~lo,1); self~emit("B" done";"); return; end
  self~message(id,t,0)
::method messageAreas private
  expose messages lists decls
  if messages then return
  messages=.true; self~program("QMHSNDPM")
  do x over .array~of('ID CHAR(7)','FILE CHAR(20)','TEXT CHAR(80)','SIZE BIN(4)','TYPE CHAR(10)','TO CHAR(10)','UP BIN(4)','KEY CHAR(4)','ERR BIN(4)')
    parse var x n t; if n=="ERR" then t=t "AUTO INIT(0)"; else t=t "AUTO"; decls~append("DCL DD .M."n t";")
  end
  lists~append("DCL OL .MESSAGE (.M.ID, .M.FILE, .M.TEXT, .M.SIZE, .M.TYPE, .M.TO, .M.UP, .M.KEY, .M.ERR) ARG;")
::method message private
  use arg id,t,up
  self~messageAreas; self~emit('CPYBLA .M.ID, "'id'";'); self~emit('CPYBLAP .M.FILE, "QRPGMSG   *LIBL", " ";'); self~emit('CPYBLAP .M.TEXT,' self~quoted(t)', " ";'); self~emit("CPYNV .M.SIZE," t~length";"); self~emit('CPYBLAP .M.TYPE, "*ESCAPE", " ";'); self~emit('CPYBLAP .M.TO, "*", " ";'); self~emit("CPYNV .M.UP," up";"); self~emit("CALLX .P.QMHSNDPM, .MESSAGE, *;")
::method display private                   /* DSPLY: up to 52 characters; a number right adjusted, without its leading zeros */
  use arg c
  self~none(c); if c~result\=="" then call fault "NOT_MODELLED","DSPLY with a result field, which waits for an answer"; if wordpos(c~two,"*EXT QSYSOPR")=0 & c~two\=="" & c~two\=="'QSYSOPR'" then call fault "NOT_MODELLED","DSPLY to" c~two
  v=self~need(c~one,c,"factor 1"); if v~kind=="F" | v~whole then call fault "BAD_OPERAND","DSPLY shows a field, a literal or an element"; self~messageAreas
  self~emit('CPYBREP .M.TEXT, " ";'); self~emit('CPYBLA .M.TEXT(1:7), "DSPLY";')
  if v~kind=="C" then self~emit('CPYBLAP .M.TEXT(8:52),' v~text', " ";')
  else do
    x=self~image2(v,.true); if v~constant\==.nil then self~emit("CPYBLA .M.TEXT(8:"v~digits")," x";"); else do; if v~digits>1 then self~emit("TSTRPLC" x"(1:"v~digits-1'), " ";'); self~emit("CPYBLA .M.TEXT(8:"v~digits")," x";"); end
    plus=self~fresh("@"); if v~constant==.nil then self~emit("CMPNV(B)" v~text", 0 / NLO("plus");"); minus=(v~constant==.nil); if \minus then minus=(v~constant<0); if minus then self~emit("CPYBLA .M.TEXT("8+v~digits':1), "-";'); self~place(plus)
  end
  self~emit('CPYBREP .M.ID, " ";'); self~emit('CPYBREP .M.FILE, " ";'); self~emit("CPYNV .M.SIZE, 60;"); self~emit('CPYBLAP .M.TYPE, "*INFO", " ";'); self~emit('CPYBLAP .M.TO, "*EXT", " ";'); self~emit("CPYNV .M.UP, 0;"); self~emit("CALLX .P.QMHSNDPM, .MESSAGE, *;")
/* ---- calls ---- */
::method program private
  expose programs decls
  use arg p
  if programs[p]==.nil then do; programs[p]=1; decls~append('DCL SYSPTR .P.'p 'INIT("'p'", TYPE(PGM));'); end
::method doCall private
  expose plists calls lists monitors decls line note
  use arg c
  self~column53(c,""); if c~hi\=="" then call fault "BAD_OPERAND","CALL has no indicator in columns 54 and 55"; if c~eq\=="" then call fault "NOT_MODELLED","CALL with an indicator for LR in columns 58 and 59"
  p=c~parms; if c~result\=="" then do; if p~items>0 then call fault "BAD_OPERAND","CALL names a PLIST, and PARM stands behind it"; p=plists[c~result]; if p==.nil then call fault "UNDEFINED_LABEL","there is no PLIST" c~result; end
  calls=calls+1; k=calls; args=.array~new
  do x over p
    line=x~line; r=self~need(x~result,x,"a result field",.true); if r~index\=="" | r~text~left(3)==".IN" then call fault "NOT_MODELLED","PARM passes" x~result; if r~elements>0 then args~append(r~bytes); else args~append(r~text)
    if x~two\=="" then do; note=x~line x~text~space; self~hand(x,x~two,x~result); end
  end
  line=c~line; list="*"; if args~items>0 then do; list=".ARGS"k; lists~append("DCL OL" list "("args~toString("L",", ")") ARG;"); end
  v=self~need(c~two,c,"the name of a program"); if v~kind\=="C" then call fault "BAD_OPERAND","CALL" c~two; note=c~line c~text~space
  if c~lo\=="" then do; self~set(c~lo,0); m=".MON"k; bad=self~fresh("@"); done=self~fresh("@"); monitors~append("DCL EXCM" m "EXCID(H'0000') BP("bad") SKP;"); self~emit("MODEXCPD" m", X'A000', X'01';"); end
  if v~constant\==.nil then do; n=v~constant~strip~upper; if n~pos("/")>0 then n=n~substr(n~lastPos("/")+1); if n=="" | n~length>10 then call fault "BAD_OPERAND","'"n"' is no name of a program"; self~program(n); self~emit("CALLX .P."n"," list", *;"); end
  else do; self~once(".NAME","DCL DD .NAME CHAR(34) AUTO;"); self~once(".CALLED","DCL SYSPTR .CALLED;"); self~emit("CPYBREP .NAME, X'00';"); self~emit("CPYBLA .NAME(1:2), X'0201';"); self~emit("CPYBLAP .NAME(3:30)," v~text', " ";'); self~emit("RSLVSP .CALLED, .NAME, *, *;"); self~emit("CALLX .CALLED," list", *;"); end
  if c~lo\=="" then self~emit("MODEXCPD" m", X'2000', X'01';")
  do x over p; if x~one\=="" then do; note=x~line x~text~space; line=x~line; self~hand(x,x~result,x~one); end; end
  if c~lo\=="" then do; self~emit("B" done";"); self~place(bad); self~emit("MODEXCPD" m", X'2000', X'01';"); self~set(c~lo,1); self~place(done); end
/* ---- arrays and structures ---- */
::method occurrence private
  use arg c
  self~column53(c,""); if c~hi c~eq\="" then call fault "BAD_OPERAND","OCUR has an indicator in columns 56 and 57 only"
  v=self~need(c~two,c,"factor 2"); f=v~field; if f==.nil | \f~isA(.RpgField) then call fault "BAD_OPERAND","OCUR needs a data structure"; if f~type\=="D" | f~occurs=0 then call fault "BAD_OPERAND",c~two "has no occurrences"
  if c~lo\=="" then self~set(c~lo,0); done=self~fresh("@")
  if c~one\=="" then do
    x=self~need(c~one,c,"factor 1"); t=x~text; if x~field~isA(.RpgField) then if x~field~type=="D" then do; if x~field~occurs=0 then call fault "BAD_OPERAND",c~one "has no occurrences"; t=".K."c~one; end; else if x~kind\=="N" | x~decimals\=0 then call fault "BAD_OPERAND","OCUR:" c~one "is no whole number"
    b=self~fresh("B"); bad=self~fresh("@"); ok=self~fresh("@"); self~emit("CPYNV" b"," t";"); self~emit("CMPNV(B)" b", 1 / LO("bad");"); self~emit("CMPNV(B)" b"," f~occurs "/ NHI("ok");"); self~place(bad); self~fail(c,"RPG0122","OCUR goes outside of the data structure.",done); self~place(ok)
    self~emit("CPYNV .K."f~name"," b";"); self~emit("SUBN(S)" b", 1;"); self~emit("MULT(S)" b"," f~length";"); self~emit("SETSPP .Q."f~name", .O."f~name";"); self~emit("ADDSPP .Q."f~name", .Q."f~name"," b";")
  end
  if c~result\=="" then do; r=self~number(c~result,c,"a result field",.true); self~calculate("CPYNV",r,".K."f~name); end
  self~place(done)
::method lookup private                    /* LOKUP: the first equal element from a place on; or the nearest higher or lower one of a sorted array */
  use arg c
  self~column53(c,""); if c~result\=="" then call fault "NOT_MODELLED","LOKUP with a result field, for tables"; if c~hi\=="" & c~lo\=="" then call fault "BAD_OPERAND","LOKUP looks for high or for low, not both"; if c~hi c~lo c~eq="" then call fault "BAD_OPERAND","LOKUP needs a resulting indicator"
  a=self~need(c~one,c,"factor 1"); if a~kind=="F" then call fault "NOT_MODELLED","LOKUP of" c~one; r=self~need(c~two,c,"factor 2"); if r~elements=0 | r~bytes==".INS" then call fault "BAD_OPERAND","LOKUP looks into an array"
  f=r~field; if a~whole then call fault "BAD_OPERAND","LOKUP looks for a whole array"; if a~kind\==r~kind then call fault "BAD_OPERAND","LOKUP looks for" c~one "in" f~name", a number and characters"
  if c~hi c~lo\="" & f~sequence=="" then call fault "BAD_OPERAND","LOKUP for high or low needs an array with A or D in column 45 of its E line"
  if a~kind=="C" & a~length\=f~length then call fault "BAD_OPERAND","LOKUP looks for" a~length "characters, and the elements have" f~length
  i=self~fresh("B"); hit=self~fresh("B"); top=self~fresh("@"); next=self~fresh("@"); equal=self~fresh("@"); near=self~fresh("@"); out=self~fresh("@"); no=self~fresh("@")
  if r~index=="" then self~emit("CPYNV" i", 1;"); else do; self~emit("CPYNV" i"," r~index";"); end
  self~allOff(c); self~emit("CPYNV" hit", 0;")
  if a~kind=="N" then test="CMPNV(B)" f~name"("i")," a~text "/"; else test="CMPBLAP(B)" f~name"("i")," a~text', " " /'
  self~place(top); if c~eq\=="" then self~emit(test "EQ("equal");")
  if c~hi c~lo\="" then do; high=(c~hi\==""); self~emit(test word("NLO NHI",1+high)"("next");"); self~emit("CPYNV" hit"," i";"); if high=(f~sequence=="A") then self~emit("B" near";"); end
  self~place(next); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," f~elements "/ NHI("top");")
  keep=""; parse value c~two with . "," w; w=w~strip; if w\=="" & \w~datatype("W") then do; w=self~value(w); if w~constant==.nil then keep=w; end
  if c~hi c~lo\="" then do; self~emit("CMPNV(B)" hit", 0 / EQ("no");"); self~place(near); self~set(c~hi||c~lo,1); if keep\=="" then self~calculate("CPYNV",keep,hit); self~emit("B" out";"); end
  self~place(no); if keep\=="" then self~calculate("CPYNV",keep,"1"); self~emit("B" out";")
  if c~eq\=="" then do; self~place(equal); self~set(c~eq,1); if keep\=="" then self~calculate("CPYNV",keep,i); end
  self~place(out)
::method sortArray private                 /* each element goes down to its place */
  use arg c
  self~none(c); if c~one c~result\="" then call fault "BAD_OPERAND","SORTA takes factor 2 only"; a=self~need(c~two,c,"factor 2"); if \a~whole | a~bytes==".INS" then call fault "BAD_OPERAND","SORTA sorts a whole array, and not *IN"
  n=a~elements; if n=1 then return; f=a~field~name; i=self~fresh("B"); j=self~fresh("B"); k=self~fresh("B"); one=self~fresh("@"); two=self~fresh("@"); next=self~fresh("@"); stay=word("NHI NLO",1+(a~field~sequence=="D"))
  self~emit("CPYNV" i", 2;"); self~place(one); self~emit("CPYNV" j"," i";"); self~place(two); self~emit("SUBN" k"," j", 1;")
  if a~kind=="N" then do; x=self~fresh("N",31,a~decimals); self~emit("CMPNV(B)" f"("k")," f"("j") /" stay"("next");"); self~emit("CPYNV" x"," f"("k");"); self~emit("CPYNV" f"("k")," f"("j");"); self~emit("CPYNV" f"("j")," x";"); end
  else do; self~emit("CMPBLA(B)" f"("k")," f"("j") /" stay"("next");"); self~emit("EXCHBY" f"("k")," f"("j");"); end
  self~emit("CPYNV" j"," k";"); self~emit("CMPNV(B)" j", 1 / HI("two");"); self~place(next); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," n "/ NHI("one");")
/* ---- characters ---- */
::method whole private                     /* a place, a length or a number of blanks -> a number or a binary variable */
  use arg t,c
  if t~datatype("W") then return t+0
  v=self~number(t,c,"a number"); if v~decimals\=0 | v~kind=="F" then call fault "BAD_OPERAND",c~op":" t "is no whole number"; if v~constant\==.nil then return v~constant
  b=self~fresh("B"); self~emit("CPYNV" b"," v~text";"); return b
::method from private                      /* the part of characters from a place on, with a length or up to the end -> text, place, length */
  use arg v,start,length,c,done
  t=self~plain(v); m=v~length; s=1; if start\=="" then s=self~whole(start,c); n=""; if length\=="" then n=self~whole(length,c)
  if s~datatype("W") & (n=="" | n~datatype("W")) then do; if n=="" then n=m-s+1; if s<1 | n<1 | s+n-1>m then do; self~fail(c,"RPG0100","A place or length is outside of the string.",done); return .array~of(t"(1:1)",1,1); end; if s=1 & n=m then return .array~of(t,1,m); return .array~of(t"("s":"n")",s,n); end
  bad=self~fresh("@"); ok=self~fresh("@"); e=self~fresh("B"); self~emit("CMPNV(B)" s", 1 / LO("bad");")
  if n=="" then do; n=self~fresh("B"); self~emit("SUBN" n"," m+1"," s";"); self~emit("CMPNV(B)" n", 1 / NLO("ok");"); end
  else do; self~emit("CMPNV(B)" n", 1 / LO("bad");"); self~emit("ADDN" e"," s"," n";"); self~emit("CMPNV(B)" e"," m+1 "/ NHI("ok");"); end
  self~place(bad); self~fail(c,"RPG0100","A place or length is outside of the string.",done); self~place(ok); return .array~of(t"("s":"n")",s,n)
::method join private                      /* CAT */
  use arg c
  pad=self~column53(c,"P"); self~none(c,"P"); p=self~pieces(c~two); b=self~text(p[1],c,"factor 2"); r=self~text(c~result,c,"a result field",.true); a=r; if c~one\=="" then a=self~text(c~one,c,"factor 1")
  w=self~once(".JOIN","DCL DD .JOIN CHAR(1024) AUTO;"); self~emit('CPYBREP .JOIN, " ";'); self~emit("CPYBLA .JOIN," a~text";"); n=r~length
  if p[2]=="" then do; k=a~length+1; if k<=n then self~emit("CPYBLA .JOIN("k":"||b~length")," b~text";"); e=k+b~length-1; end
  else do
    g=self~whole(p[2],c); k=self~fresh("B"); e=self~fresh("B"); self~emit("TRIML" k"," self~plain(a)', " ";')
    if \g~datatype("W") then do; plus=self~fresh("@"); self~emit("CMPNV(B)" g", 0 / NLO("plus");"); self~emit("CPYNV" g", 0;"); self~place(plus); self~emit("ADDN(S)" k"," g";"); g=0; end
    self~emit("ADDN(S)" k"," max(0,g)+1";"); self~emit("CPYBLA .JOIN("k":"||b~length")," b~text";"); self~emit("ADDN" e"," k"," b~length-1";")
  end
  if pad then do; self~emit("CPYBLA" r~text", .JOIN;"); return; end
  if e~datatype("W") then do; self~emit("CPYBLA" r~text", .JOIN(1:"min(e,n)");"); return; end
  ok=self~fresh("@"); self~emit("CMPNV(B)" e"," n "/ NHI("ok");"); self~emit("CPYNV" e"," n";"); self~place(ok); self~emit("CPYBLA" r~text", .JOIN(1:"e");")
::method part private                      /* SUBST */
  use arg c
  pad=self~column53(c,"P"); if c~hi c~eq\="" then call fault "BAD_OPERAND","SUBST has an indicator in columns 56 and 57 only"; if c~lo\=="" then self~set(c~lo,0); done=self~fresh("@")
  p=self~pieces(c~two); v=self~text(p[1],c,"factor 2"); r=self~text(c~result,c,"a result field",.true); x=self~from(v,p[2],c~one,c,done); if pad then self~emit("CPYBLAP" r~text"," x[1]', " ";'); else self~emit("CPYBLA" r~text"," x[1]";"); self~place(done)
::method found private                     /* a place in the result field and the indicator for equal */
  use arg c,b
  if c~result\=="" then do; r=self~number(c~result,c,"a result field",.true); self~calculate("CPYNV",r,b); end
  if c~eq\=="" then self~emit("CMPNV(I)" b", 0 / NEQ("self~indicator(c~eq)");")
  if c~result=="" & c~eq=="" then call fault "BAD_OPERAND",c~op "needs a result field or an indicator in columns 58 and 59"
::method scan private
  use arg c
  self~column53(c,""); if c~hi\=="" then call fault "BAD_OPERAND","SCAN has no indicator in columns 54 and 55"; if c~lo\=="" then self~set(c~lo,0); done=self~fresh("@")
  p=self~pieces(c~one); a=self~text(p[1],c,"factor 1"); q=self~pieces(c~two); v=self~text(q[1],c,"factor 2"); if c~result\=="" then if self~value(c~result)~whole then call fault "NOT_MODELLED","SCAN with a whole array as its result"
  what=a~text; if p[2]\=="" then what=self~from(a,"",p[2],c,done)[1]; x=self~from(v,q[2],"",c,done); b=self~fresh("B"); self~emit("SCAN" b"," x[1]"," what";"); self~shift(b,x[2]); self~found(c,b); self~place(done)
::method shift private                     /* a place in a part -> the place in the whole; 0 stays 0 */
  use arg b,s
  if s==1 then return
  z=self~fresh("@"); self~emit("CMPNV(B)" b", 0 / EQ("z");"); self~emit("ADDN(S)" b"," s";"); self~emit("SUBN(S)" b", 1;"); self~place(z)
::method check private
  use arg c
  self~column53(c,""); if c~hi\=="" then call fault "BAD_OPERAND",c~op "has no indicator in columns 54 and 55"; if c~lo\=="" then self~set(c~lo,0); done=self~fresh("@")
  a=self~text(c~one,c,"factor 1"); q=self~pieces(c~two); v=self~text(q[1],c,"factor 2"); if c~result\=="" then if self~value(c~result)~whole then call fault "NOT_MODELLED",c~op "with a whole array as its result"
  b=self~fresh("B")
  if c~op=="CHECK" then do; x=self~from(v,q[2],"",c,done); self~emit("VERIFY" b"," x[1]"," a~text";"); self~shift(b,x[2]); end
  else do                                      /* CHEKR: from the right, beginning at the place that is given */
    t=self~plain(v); s=v~length; if q[2]\=="" then do; self~from(v,q[2],"",c,done); s=self~whole(q[2],c); end
    h=self~fresh("B"); top=self~fresh("@"); hit=self~fresh("@"); self~emit("CPYNV" b"," s";"); self~place(top); self~emit("VERIFY(B)" h"," t"("||b":1)," a~text "/ POS("hit");"); self~emit("SUBN(S)" b", 1;"); self~emit("CMPNV(B)" b", 0 / HI("top");"); self~place(hit)
  end
  self~found(c,b); self~place(done)
::method translateText private             /* XLATE from:to source:place */
  use arg c
  pad=self~column53(c,"P"); if c~hi c~eq\="" then call fault "BAD_OPERAND","XLATE has an indicator in columns 56 and 57 only"; if c~lo\=="" then self~set(c~lo,0); done=self~fresh("@")
  p=self~pieces(c~one); if p[2]=="" then call fault "BAD_OPERAND","XLATE needs FROM:TO in factor 1"; a=self~text(p[1],c,"factor 1"); b=self~text(p[2],c,"factor 1"); if b~length<a~length then call fault "BAD_OPERAND","XLATE has" a~length "characters in FROM and" b~length "in TO"
  q=self~pieces(c~two); v=self~text(q[1],c,"factor 2"); r=self~text(c~result,c,"a result field",.true); m=v~length; to=self~plain(b); if b~length>a~length then to=to"(1:"a~length")"
  t=self~plain(v); w=self~fresh("C",m); self~emit("CPYBLA" w"(1:"m")," t";"); x=self~from(v,q[2],"",c,done); part=x[1]~substr(x[1]~pos("(")+1); if x[1]~pos("(")=0 then part="1:"m")"; self~emit("XLATE" w"("part"," t"("part"," self~plain(a)"," to";")
  if pad then self~emit("CPYBLAP" r~text"," w"(1:"m'), " ";'); else self~emit("CPYBLA" r~text"," w"(1:"m");"); self~place(done)
::method testNumber private                /* TESTN: digits, the last one also with a sign; blanks before them; all blank */
  use arg c
  self~column53(c,""); if c~hi c~lo c~eq="" then call fault "BAD_OPERAND","TESTN needs a resulting indicator"; r=self~text(c~result,c,"a result field"); n=r~length
  self~allOff(c)
  t=self~fresh("C",n); p=self~fresh("B"); l=self~fresh("B"); out=self~fresh("@"); some=self~fresh("@"); zoned=self~fresh("@"); self~emit("CPYBLA" t"(1:"n")," r~text";")
  self~emit("VERIFY(B)" p"," t"(1:"n'), " " / POS('some");"); self~set(c~eq,1); self~emit("B" out";"); self~place(some)
  self~emit("VERIFY(B)" l"," t"("n':1), "0123456789ABCDEFGHIJKLMNOPQR{}" / POS('out");"); self~emit("CPYBLA" t"("n':1), "0";'); self~emit("SUBN" l"," n+1"," p";"); self~emit("VERIFY(B)" l"," t"("p":"l'), "0123456789" / POS('out");")
  lead=self~fresh("@"); self~emit("CMPNV(B)" p", 1 / HI("lead");"); self~set(c~hi,1); self~emit("B" out";"); self~place(lead); self~set(c~lo,1); self~place(out)
::method testZone private
  use arg c
  self~column53(c,""); if c~hi c~lo c~eq="" then call fault "BAD_OPERAND","TESTZ needs a resulting indicator"; r=self~text(c~result,c,"a result field"); self~allOff(c)
  b=self~fresh("B"); t=self~plain(r); minus=self~fresh("@"); other=self~fresh("@"); out=self~fresh("@"); self~emit("VERIFY(B)" b"," t'(1:1), "&{ABCDEFGHI" / POS('minus");"); self~set(c~hi,1); self~emit("B" out";"); self~place(minus)
  self~emit("VERIFY(B)" b"," t'(1:1), "-}JKLMNOPQR" / POS('other");"); self~set(c~lo,1); self~emit("B" out";"); self~place(other); self~set(c~eq,1); self~place(out)
::method bits private                      /* the bits have numbers, 0 is the left one */
  use arg c
  self~column53(c,""); r=self~text(c~result,c,"a result field",.true); if r~length\=1 then call fault "BAD_OPERAND",c~op "works on one byte"; f=self~text(c~two,c,"factor 2"); m=f~text
  if f~constant\==.nil then do; if f~constant~verify("01234567")>0 then call fault "BAD_OPERAND",c~op "has the bits" c~two,"Numbers from 0 to 7."; x="00"x; do d over f~constant~makearray(""); x=x~bitOr(d2c(2**(7-d))); end; m="X'"||x~c2x"'"; end; else if f~length\=1 then call fault "BAD_OPERAND",c~op":" c~two "is longer than one byte"
  if c~op\=="TESTB" then self~none(c)
  if c~op=="BITON" then do; self~emit("OR" r~text"," r~text"," m";"); return; end
  w=self~fresh("C",1); w1=w"(1:1)"
  if c~op=="BITOF" then do; self~emit("OR" w1"," r~text"," m";"); self~emit("XOR" r~text"," w1"," m";"); return; end
  if c~hi c~lo c~eq="" then call fault "BAD_OPERAND","TESTB needs a resulting indicator"; self~allOff(c)
  off=self~fresh("@"); on=self~fresh("@"); out=self~fresh("@"); self~emit("AND" w1"," r~text"," m";"); self~emit("CMPBLA(B)" w1", X'00' / EQ("off");"); self~emit("CMPBLA(B)" w1"," m "/ EQ("on");"); self~set(c~lo,1); self~emit("B" out";"); self~place(off); self~set(c~hi,1); self~emit("B" out";"); self~place(on); self~set(c~eq,1); self~place(out)

::class RpgOperation private               /* a calculation */
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-26"
::attribute line
::attribute text
::attribute level
::attribute conditions
::attribute one
::attribute op
::attribute two
::attribute result
::attribute length
::attribute decimals
::attribute adjust
::attribute hi
::attribute lo
::attribute eq
::attribute parms
::method init
  expose level conditions length decimals adjust hi lo eq parms text
  level=""; conditions=.nil; length=""; decimals=""; adjust=""; hi=""; lo=""; eq=""; parms=.nil; text=""

::class RpgField private                   /* N a number, C characters, D a data structure, K a constant */
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-26"
::attribute name
::attribute type
::attribute length
::attribute decimals
::attribute elements
::attribute store                          /* P packed, S zoned, B binary */
::attribute sequence
::attribute perRecord
::attribute partner
::attribute owner
::attribute from
::attribute occurs
::attribute all
::attribute value
::attribute parm
::method init
  expose store sequence perRecord partner owner occurs all value parm
  store="P"; sequence=""; perRecord=0; partner=.nil; owner=.nil; occurs=0; all=.false; value=.nil; parm=.false
::method size                              /* bytes of one element */
  expose type length store
  if type\=="N" then return length
  if store=="S" then return length; if store=="B" then return 2+2*(length>4)
  return length%2+1
::method declared
  expose type length decimals store
  if type=="C" then return "CHAR("length")"
  if store=="B" then return "BIN("2+2*(length>4)")"
  return word("PKD ZND",1+(store=="S"))"("length","decimals")"
::method encoded                           /* its bytes for a value */
  expose type length decimals store
  use arg number,text
  if type=="C" then return toEbcdic(text)~left(length,"40"x)
  if store=="B" then return d2c(number,2+2*(length>4))
  d=(abs(number)*10**decimals)~trunc~right(length,"0"); if abs(number)*10**decimals>=10**length then call fault "BAD_OPERAND","the first value" number "does not fit"
  if store=="S" then return x2c("F"||d~makearray("")~toString("L","F"))~bitAnd(copies("FF"x,length-1)||word("FF"x "DF"x,1+(number<0)))
  return x2c((d||word("F D",1+(number<0)))~right(2*(length%2+1),"0"))

::class RpgValue private                   /* what a factor stands for: N a number, C characters, F a figurative constant */
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-26"
::attribute kind
::attribute text
::attribute name
::attribute digits
::attribute decimals
::attribute length
::attribute constant
::attribute hex
::attribute store
::attribute field
::attribute elements                       /* of its array, or 0 */
::attribute bytes                          /* the storage of its array */
::attribute index
::attribute whole
::attribute looped
::method init
  expose kind text name digits decimals length constant hex store field elements bytes index whole looped
  use arg kind,text
  name=""; digits=0; decimals=0; length=0; constant=.nil; hex=.nil; store="P"; field=.nil; elements=0; bytes=""; index=""; whole=.false; looped=.false
::method number class
  use arg t,m,q
  v=self~new("N",t); v~digits=m; v~decimals=q; return v
::method characters class
  use arg t,n
  v=self~new("C",t); v~length=n; return v
::method figurative class
  use arg n
  v=self~new("F",n); v~name=n; return v
