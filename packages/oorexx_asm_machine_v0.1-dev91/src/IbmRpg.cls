/* IbmRpg.cls - RPG III, as RPG/400 has it: the source of an RPG program (CRTRPGPGM) becomes the source of a Machine Interface program.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6); files, output and the cycle with a primary file, since dev19, and RPG IV, since dev21: Claude (Fable 5.2).
 * The columns are IBM's.  What comes out is text for QPRCRTPG, with the specification as a comment behind the first instruction it
 * became.  The cycle is there too, with a primary file or without one.  What is not known here is refused by its name. */
::requires "AsmMachineCore.cls"
::requires "IbmMi.cls"
::requires "IbmDds.cls"
::requires "IbmRpgFree.cls"
::options digits 70

::class RpgTranslator public
::constant module_version "0.1-dev91"
::constant module_lastChanged "2027-01-01"
::method operationList class
  return "ADD ANDxx BEGSR BITOF BITON CABxx CALL CASxx CAT CHAIN CHECK CHEKR CLEAR CLOSE COMP DEFN DELET DIV DO DOUxx DOWxx DSPLY ELSE END ENDCS ENDDO ENDIF ENDSL ENDSR EXCPT EXSR GOTO IFxx ITER KFLD KLIST LEAVE LOKUP MHHZO MHLZO MLHZO MLLZO MOVE MOVEA MOVEL MULT MVR OCUR OPEN ORxx OTHER PARM PLIST READ READE READP RETRN SCAN SELEC SETGT SETLL SETOF SETON SORTA SQRT SUB SUBST TAG TESTB TESTN TESTZ TIME UPDAT WHxx WRITE XFOOT XLATE Z-ADD Z-SUB"
/* lines: the source; first: the number of its first line in the file.  -> an array of lines of Machine Interface */
::method translate
  expose name line fields order decls code note here numbered label stack subs inSub ends jumps tags indicators lists programs calls messages monitors names data plists at ops looping again hasPssr errorTo files fileOrder formats outputs lastOut klists members primary tails usesDate four tk tp procs scope frames guards guarded tracked dates nomain free copyMap
  use arg lines,name,first=1,members=.nil,four=.false
  usesDate=.false; tracked=.false; dates=.set~new; procs=.directory~new; scope=""; frames=.directory~new; guards=.array~new; guarded=.false
  files=.directory~new; fileOrder=.array~new; formats=.directory~new; outputs=.array~new; lastOut=.nil; klists=.directory~new; primary=.nil; tails=.directory~new; tails[1]=""; tails[2]=""; tails[3]=""
  line=first; signal on syntax name refused; name=name~upper
  fields=.directory~new; order=.array~new; decls=.array~new; note=""; here=""; numbered=.directory~new; label=0; stack=.array~new; subs=.directory~new; inSub=""; ends=.false; jumps=.array~new; tags=.directory~new
  indicators=.directory~new; lists=.array~new; programs=.directory~new; calls=0; messages=.false; monitors=.array~new; names=0; data=.array~new; plists=.directory~new; looping=0; again=.array~new; errorTo=""
  free=.nil; copyMap=.nil
  if four then lines=self~conditional(lines,first,members)
  if four then do; if .RpgFreeForm~isFree(lines) then do; free=.RpgFreeForm~new; ops=self~specs4(free~convert(lines,name),first); end; else ops=self~specs4(self~entryInterface(lines,first),first); end; else ops=self~specifications(lines,first)
  /* NOMAIN: a module of procedures.  IBM: it has no main procedure, so no calculation stands outside of a procedure, and no cycle runs.
   * Called as a program it ends at once; its procedures are for the source that it is put behind. */
  if symbol("nomain")=="VAR" then do
    inside=.false
    do c over ops
      if c~op=="PROC" then inside=.true; else if c~op=="PROCEND" then inside=.false
      else if \inside & wordpos(c~op,"PLIST PARM DEFN KLIST KFLD KFLDX")=0 then do; line=c~line; call fault "BAD_DIRECTIVE","the source has NOMAIN, and the operation" c~op~changestr("DSPLYX","DSPLY") "stands outside of a procedure","IBM: a module with NOMAIN has no main procedure. Its calculations stand between DCL-PROC and END-PROC."; end
      else if \inside & (c~op=="PLIST" | c~op=="PARM") then do; line=c~line; call fault "BAD_DIRECTIVE","the source has NOMAIN, and it has parameters of a program","IBM: a module with NOMAIN has no main procedure."; end
    end
    if procs~items=0 then do; line=nomain; call fault "NO_CODE","the source has NOMAIN and no procedure"; end
    if outputs~items>0 | primary\==.nil then do; line=nomain; call fault "BAD_DIRECTIVE","the source has NOMAIN, and it has" word("output_records a_primary_file",1+(primary\==.nil))~translate(" ","_"),"IBM: a module with NOMAIN has no cycle."; end
    c=.RpgOperation~new; c~line=nomain; c~op="RETRN"; c~one=""; c~two=""; c~result=""; ops~insert(c,.nil)
  end
  if ops~items=0 & outputs~items=0 then call fault "NO_CODE","there is neither a calculation nor an output record in this program"
  hasPssr=.false; self~definitions
  /* with MONITOR or *PSSR in the program an error in a procedure goes back to its caller, call by call */
  do c over ops; if c~op=="MONITOR" then guarded=.true; if c~two~pos("%STATUS")>0 then tracked=.true; end; if hasPssr & procs~items>0 then guarded=.true; if guarded then tracked=.true
  main=.array~new; detail=.array~new; total=.array~new; routines=.array~new; procedures=.array~new; code=detail; section=1; at=1
  do while at<=ops~items
    c=ops[at]; line=c~line; at=at+1; s=1; if c~level\=="" & c~level\=="SR" then s=2; if c~op=="BEGSR" | inSub\=="" | c~level=="SR" then s=3; if c~op=="PROC" | scope\=="" then s=4
    if s=4 & section=4 & scope=="" & c~op\=="PROC" then call fault "BAD_DIRECTIVE",c~op "stands outside of a procedure, behind one"
    if s<section & wordpos(c~op,"PLIST PARM DEFN KLIST KFLD KFLDX")=0 then call fault "BAD_DIRECTIVE","a" word("detail total",s) "calculation stands behind" word("- total subroutine",section) "calculations","The order is: detail, total with L0 to LR in columns 7 and 8, subroutines."
    if s>section then do; self~closed; tails[section]=here; here=""; section=s; code=word("- T S",s); if s=2 then code=total; else if s=3 then code=routines; else code=procedures; end
    if s=3 & inSub=="" & c~op\=="BEGSR" & wordpos(c~op,"PLIST PARM DEFN KLIST KFLD KFLDX")=0 then call fault "BAD_DIRECTIVE",c~op "stands outside of a subroutine, behind one"
    self~operation(c)
  end
  self~closed; tails[section]=here; here=""; if inSub\=="" then call fault "BAD_DIRECTIVE","the subroutine" inSub "has no ENDSR"
  if scope\=="" then call fault "BAD_DIRECTIVE","the procedure" scope "has no END-PROC"
  do j over jumps; line=j[2]; t=tags[j[1]]; if t==.nil then call fault "UNDEFINED_LABEL","a branch leads to" j[1]", and there is no such TAG"; if t\=="" & t\==j[3] then call fault "BAD_DIRECTIVE","a branch leads to" j[1]", into the subroutine" t; end
  do s over subs~allIndexes~sort; if subs[s]>0 then do; line=subs[s]; call fault "UNDEFINED_LABEL","there is no BEGSR" s; end; end
  line=first
  if \ends then call fault "NO_END","nothing ends this program: it sets on neither LR nor RT nor H1 to H9, and has no RETRN","SETON LR in columns 54 to 59, or MOVE *ON *INLR.  The RPG cycle begins again and again until then."
  code=main; self~cycle(detail,total,routines)
  if procs~items>0 then do                       /* the procedures stand behind everything; each one ends by going back to the place that called it */
    if section=4 & tails[4]\=="" then call fault "BAD_DIRECTIVE","something stands behind the last END-PROC"
    code~appendAll(procedures)
    do pn over procs~allIndexes~sort; p=procs[pn]; self~place(".Y."p~name); k=0; do site over p~sites; k=k+1; self~emit("CMPNV(B) .TW."p~name"," k "/ EQ("site");"); end; self~emit("B .@CANCEL;"); end
  end
  if guarded then do; self~place(".@RAISE"); note="0 an error that nothing took where it happened is an error of the main part now"; self~statusField; self~emit('CPYBLA .EP, "0";'); self~messageAreas
  self~emit("CPYBLA .M.ID, .E.ID;"); self~emit('CPYBLAP .M.FILE, "QRPGMSG   *LIBL", " ";'); self~emit('CPYBLAP .M.TEXT, "An error that nothing took where it happened.", " ";'); self~emit("CPYNV .M.SIZE, 45;"); self~emit('CPYBLAP .M.TYPE, "*ESCAPE", " ";'); self~emit('CPYBLAP .M.TO, "*", " ";'); self~emit("CPYNV .M.UP, 0;"); self~emit("CALLX .P.QMHSNDPM, .MESSAGE, *;"); self~emit("B .@CANCEL;"); end
  if dates~items>0 then self~dateRoutines
  self~declarations
  temps=.array~new
  do n over numbered~allIndexes~sort; if n~left(2)==".C" then do; k=n~pos(".."); if k=0 then temps~append("DCL DD" n "CHAR("numbered[n]") AUTO;"); else temps~append("DCL DD" n "CHAR("numbered[n]") DEF(.F."n~substr(k+2)") POS("self~frameAt(n~substr(k+2),numbered[n])");"); end; end
  out=.array~new; out~append("/* QPRCRTPG:" name "*/")
  recursive=0; do p over procs~allItems; if self~reaches(p,p~name) then recursive=recursive+1; end
  do pn over procs~allIndexes~sort; p=procs[pn]   /* what one call of a procedure owns lies in one piece, and a call puts the piece of the call before aside */
    size=self~frameAt(p~name,0)-1; deepest=1; if self~reaches(p,p~name) then deepest=max(2,min(p~deepest,(24000%recursive)%size))
    out~append("DCL DD .F."p~name "CHAR("size") AUTO;"); out~append("DCL DD .K."p~name"("deepest") CHAR("size") STAT;"); out~append("DCL DD .DM."p~name "BIN(4) STAT INIT("deepest");"); out~append("DCL DD .W."p~name "BIN(4) DEF(.F."p~name") POS(1);")
    out~append("DCL DD .D."p~name "BIN(4) STAT INIT(0);"); out~append("DCL DD .TW."p~name "BIN(4) AUTO;")
  end
  out~appendAll(decls); out~appendAll(temps)
  out~appendAll(lists); out~append("DCL EXCM .SIZE EXCID(H'0C0A') BP(.@END) IGN;"); out~appendAll(monitors); out~appendAll(guards)
  if errorTo\=="" then out~append("DCL EXCM .ANY EXCID(H'0000') BP(.@ERROR) IMD;")
  out~appendAll(main); out~append("PEND;")
  return out
refused:
  f=faultFrom(condition("O"))
  if four then do; f~message=self~columns4(f~message); f~hint=self~columns4(f~hint); end
  if symbol("free")=="VAR" then if free\==.nil then if f~hint~pos("is defined by its length in columns")>0 then do; k=f~line-first+1; if k>0 & k<=lines~items then if lines[k]~substr(6,1)==" " then f~hint="In free form a field is defined with DCL-S, or as a subfield between DCL-DS and END-DS."; end
  if symbol("free")=="VAR" then if free\==.nil then do a over free~longNames~allIndexes         /* a long name of the free form: as the source wrote it */
    f~message=f~message~changestr(a,free~longNames[a]); f~hint=f~hint~changestr(a,free~longNames[a])
  end
  if f~line=0 then do; f~line=line; k=line-first+1; if k>0 & k<=lines~items then f~source=lines[k]~strip; end
  /* a calculation in fixed form: the columns as IBM's editor heads them, and the line under them, so that a writer sees what stands where */
  k=f~line-first+1; if four & k>0 & k<=lines~items then do
    l=lines[k]; if l~substr(6,1)~upper=="C" & l~left(5)="" & pos(l~substr(7,1),"*/")=0 & wordpos(f~code,"BAD_OPERAND BAD_DIRECTIVE NOT_MODELLED UNDEFINED_LABEL")>0 & f~hint~pos("CL0N01")=0 then do
      o=l~substr(26,10)~upper; parse var o o "(" .; o=o~strip
      if wordpos(o,"IF DOW DOU WHEN ELSEIF EVAL EVALR FOR CALLP RETURN ON-ERROR")>0 then head="     CL0N01Factor1+++++++Opcode&ExtExtended-factor2+++++++++++++++++++++++++++++"
      else head="     CL0N01Factor1+++++++Opcode&ExtFactor2+++++++Result++++++++Len++D+HiLoEq"
      f~hint=(f~hint "The columns of this line:")~strip||"0A"x||head||"0A"x||l~strip("T")
    end
  end
  if symbol("copyMap")=="VAR" then if copyMap\==.nil then do; k=f~line-first+1; if k>0 & k<=copyMap~items then f~line=copyMap[k]; end   /* a line of a copy member is said as the line of /COPY */
  raise syntax 93.900 array(f)
/* The calculations of RPG III and of ILE RPG are read by one translator, and its refusals name the columns of RPG III.
 * For a source of ILE RPG the columns of a calculation are said as that language has them. */
::method columnsOf                         /* for the tests: a text of RPG III in the columns of ILE RPG */
  use arg t
  return self~columns4(t)
::method columns4 private
  use arg t
  pairs=.array~of("columns 54 to 59","columns 71 to 76","columns 56 to 59","columns 73 to 76","columns 54 and 55","columns 71 and 72","columns 56 and 57","columns 73 and 74","columns 58 and 59","columns 75 and 76",,
    "in 54 and 55","in 71 and 72","in 58 and 59","in 75 and 76","in 56 and 57","in 73 and 74","columns 49 to 51","columns 64 to 68","columns 43 to 48","columns 50 to 63","columns 33 to 42","columns 36 to 49","columns 49 to 52","columns 64 to 70","in column 52","in columns 69 and 70","column 52 has","columns 69 and 70 have",,
    "columns 28 to 32","columns 26 to 35","*IN90 in factor 1 of a comparison, or in an expression.","IF *IN90 = *OFF, or DOW NOT *IN90.","in column 53","as (H) behind the operation","F in column 16.","F in column 18.")
  do k=1 to pairs~items by 2; t=t~changestr(pairs[k],"01"x||k||"02"x); end
  do k=1 to pairs~items by 2; t=t~changestr("01"x||k||"02"x,pairs[k+1]); end
  old="DELET UPDAT EXCPT LOKUP OCUR SETOF RETRN REDPE CHEKR BITOF DEFN UNLCK COMIT SELEC"; new="DELETE UPDATE EXCEPT LOOKUP OCCUR SETOFF RETURN READPE CHECKR BITOFF DEFINE UNLOCK COMMIT SELECT"
  o=""; do w over t~makearray(" "); k=wordpos(w~strip("T",":")~strip("T",","),old); if k>0 then w=new~word(k)||w~substr(old~word(k)~length+1); o=o w; end
  return o~substr(2)
/* ---- specifications ---- */
::method specifications private
  expose line fields order data waiting files formats
  use arg lines,first
  ops=.array~new; n=first-1; raw=.false; conditions=.nil; level=""; waiting=.array~new; ds=.nil; open=""; cur=.nil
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
        x=l~substr(14,3)~upper; if cur\==.nil & l~substr(7,7)="" & l~substr(43,16)="" & (x=="AND" | x=="OR ") then do; self~inputCodes(cur,l,x); iterate; end
        x=l~substr(7,8)~strip~upper; if x\=="" & l~substr(19,2)~upper\=="DS" then if files[x]\==.nil | formats[x]\==.nil then do; ds=.nil; cur=self~inputRecord(l,x); iterate; end
        if l~substr(19,2)~upper=="DS" & l~substr(43,16)="" | l~substr(19,2)~upper=="DS" & l~substr(43,1)=" " & l~substr(53,6)="" then do; ds=self~structure(l); cur=.nil; iterate; end
        if l~substr(43,1)~upper=="C" & l~substr(44,9)="" then do
          x=l~substr(21,22)~strip; k=l~substr(53,6)~strip~upper; if x~left(1)=="'" & x~right(1)=="-" then do; open=.array~of(k,x~substr(2,x~length-2)); iterate; end
          self~constant(k,x); iterate
        end
        if ds==.nil & cur\==.nil then do; self~inputField(cur,l); iterate; end
        if ds==.nil then call fault "UNDEFINED_LABEL","input specifications for" l~substr(7,8)~strip", which is no file of this program","A file has its F line before; a data structure has DS in columns 19 and 20."
        self~subfield(ds,l)
      end
      when "F" then self~fileSpec(l)
      when "O" then self~outputSpec(l)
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
  expose four
  use arg n,most=6
  if four & most=6 then most=14
  if n~length>most | n=="" | n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789#@$"copies("_",four))>0 | n~left(1)~datatype("W") then call fault "BAD_OPERAND","'"n"' is no name","Up to" most "characters: letters, digits, #, @ and $"copies(", _",four)", and no digit first."
  return n
::method constant private
  use arg n,t
  if n~pos("..")=0 then self~nameOk(n); f=self~define(n,"K",0,0); f~value=t
::method define private                    /* one name, one definition; the same one can stand twice */
  expose fields order
  use arg n,type,length,decimals,elements=0
  f=fields[n]
  if f\==.nil then do; if f~type\==type | f~length\=length | f~decimals\=decimals | f~elements\=elements then call fault "LABEL_TWICE",n "is defined twice, and not in the same way"; return f; end
  f=.RpgField~new; f~name=n; f~type=type; f~length=length~trunc; f~decimals=decimals~trunc; f~elements=elements; fields[n]=f; order~append(f); return f
::method numberIn private
  use arg t,what,low,high
  t=t~strip; if \t~datatype("W") then call fault "BAD_OPERAND",what "is '"t"', which is no number"; if t<low | t>high then call fault "BAD_OPERAND",what "is" t~trunc"; it can be" low "to" high
  return t~trunc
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
    self~nameOk(n)
    if x[3]\=" " & x[3]~upper\=="P" then call fault "NOT_MODELLED","the format" x[3] "for the array" n
    k=self~numberIn(l~substr(36,4),"the number of elements of" n,1,9999); f=self~define(n,self~shape(n,x[2]~strip,x[4]~strip),x[2]~strip,x[4]~strip~left(1)~translate("0"," "),k); f~sequence=x[5]~upper~strip; if x[3]~upper=="P" then f~store="P"; f~table=(n~left(3)=="TAB")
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
  return fields[self~scoped(n)]
/* ---- what the calculations define ---- */
::method definitions private
  expose ops line plists fields hasPssr waiting data klists
  list=.nil; keys=.nil
  do c over ops
    line=c~line; n=c~result
    if c~op=="KLIST" then do; if c~one=="" | klists[c~one]\==.nil then call fault "BAD_OPERAND","KLIST needs a name of its own in factor 1"; keys=.array~new; klists[c~one]=keys; list=.nil; iterate; end
    if c~op=="KFLDX" then do; keys~append("="c~two); iterate; end          /* a part of a key list of the free form that is an expression */
    if c~op=="KFLD" then do; if keys==.nil then call fault "BAD_DIRECTIVE","KFLD belongs to no KLIST"; if n=="" then call fault "BAD_OPERAND","KFLD needs a result field"; keys~append(n); end; else keys=.nil
    if c~op=="PLIST" then do; if plists[c~one]\==.nil then call fault "LABEL_TWICE","there are two parameter lists" c~one; list=.array~new; if c~one=="" then call fault "BAD_OPERAND","PLIST needs its name in factor 1"; plists[c~one]=list; iterate; end
    if c~op=="CALL" then do; list=.array~new; c~parms=list; iterate; end
    if c~op=="PARM" then do; if list==.nil then call fault "BAD_DIRECTIVE","PARM belongs to no CALL and no PLIST"; if n=="" then call fault "BAD_OPERAND","PARM needs a result field"; list~append(c); end; else if c~op\=="DEFN" then list=.nil
    if c~op=="BEGSR" & c~one=="*PSSR" then hasPssr=.true
    if c~op=="DEFN" then do
      if c~one\=="*LIKE" then call fault "NOT_MODELLED","DEFN with" c~one,"Modelled: *LIKE."; iterate
    end
    if c~length=="" then do; if c~decimals\=="" then call fault "BAD_OPERAND","column 52 has decimal places, and there is no length"; iterate; end
    if n=="" then call fault "BAD_OPERAND","there is a length, and no result field","The length of a result field stands in columns 49 to 51. Resulting indicators stand in columns 54 to 59."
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
  own~append('DCL DD .INK CHAR(24) STAT INIT("'copies("0",24)'");')        /* KA to KY, in the order of the keys F1 to F24 */
  do i over indicators~allIndexes~sort; if i~datatype("W") then own~append("DCL DD .IN"i "CHAR(1) DEF(.INS) POS("i~trunc");"); else if i~left(1)=="K" then own~append("DCL DD .IN"i "CHAR(1) DEF(.INK) POS("pos(i~right(1),"ABCDEFGHIJKLMNPQRSTUVWXY")");"); else own~append("DCL DD .IN"i 'CHAR(1) STAT INIT("0");'); end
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
    where="STAT"; if f~parm then where="PARM"; if f~frame\=="" then where="DEF(.F."f~frame") POS("self~frameAt(f~frame,f~size)")"; if f~owner\==.nil then do; where="DEF("f~owner~name") POS("f~from")"; if f~owner~occurs>0 then where="BAS(.Q."f~owner~name") POS("f~from")"; end
    if f~elements>0 & f~elements*f~size>32767 then do
      /* longer than the longest string of the machine: the array stands alone, with no string over it, and no operation takes it as a whole */
      if where\=="STAT" then call fault "NOT_MODELLED","the array" f~name "of" f~elements*f~size "bytes, which is a parameter, a subfield, or in a procedure","Such an array has 32,767 bytes at the most here. A bigger one stands alone in the program."
      if f~value\==.nil then call fault "NOT_MODELLED","first values for the array" f~name "of" f~elements*f~size "bytes","An array of more than 32,767 bytes begins with blanks or zeros here."
      if f~varying then own~append("DCL DD .V."f~name"("f~elements") BIN(4) STAT INIT("copies("0, ",f~elements-1)"0);")
      one=word('"_" P_0_',1+(f~type=="N"))~translate(" ","_")~changestr("P 0 ","P'0'"); own~append("DCL DD" f~name"("f~elements")" f~declared "STAT INIT("copies(one", ",f~elements-1)one");"); iterate
    end
    if f~elements>0 then do
      t="DCL DD .A."f~name "CHAR("f~elements*f~size")" where; if where=="STAT" then t=t "INIT("self~bytes(self~image(f))")"; own~append(t";")
      if f~varying then do; if where\=="STAT" & f~owner==.nil then call fault "NOT_MODELLED","the array" f~name "of characters of varying length, in a procedure or a data structure"; own~append("DCL DD .V."f~name"("f~elements") BIN(4) STAT INIT("copies("0, ",f~elements-1)"0);"); end
      if f~owner==.nil then where="DEF(.A."f~name")"; own~append("DCL DD" f~name"("f~elements")" f~declared where";"); iterate
    end
    if f~varying then do; if f~frame=="" then own~append("DCL DD .V."f~name "BIN(4) STAT INIT("self~firstLength(f)");"); else own~append("DCL DD .V."f~name "BIN(4) DEF(.F."f~frame") POS("self~frameAt(f~frame,4)");"); end
    t="DCL DD" f~name f~declared where; if where=="STAT" then do; if f~value==.nil then t=t word('INIT("_") INIT(P_0_)',1+(f~type=="N"))~translate(" ","_")~changestr("P 0 ","P'0'"); else t=t "INIT("self~first(f)")"; end; own~append(t";")
  end
  if plists["*ENTRY"]\==.nil then do; if plists["*ENTRY"]~items>0 then do; p=.array~new; do c over plists["*ENTRY"]; f=self~fieldOf(c~result); if f~elements>0 then p~append(".A."f~name); else p~append(f~name); end; own~append("DCL OL .PARMS ("p~toString("L",", ")") PARM EXT MIN(0);"); end; end
  own~appendAll(decls); decls=own
::method image private                     /* the first bytes of a field or an array */
  use arg f
  if f~value~isA(.array) | f~elements>0 & f~owner==.nil & f~value==.nil then do
    o=.mutableBuffer~new; v=f~value; k=0
    do f~elements; k=k+1; x=.nil; if v\==.nil then x=v[k]; if x==.nil then o~append(f~encoded(0,"")); else if f~type=="C" then o~append(f~encoded(0,x)); else o~append(f~encoded(self~punched(x,f),"")); end
    return o~string
  end
  n=max(1,f~elements); v=f~value; if v=="BLANK" then return copies("40"x,n*f~size)
  if v~left(1)=="'" then do; if f~type=="N" then call fault "BAD_OPERAND",f~name "is a number, and its first value is" v; v=v~substr(2,v~length-2)~changestr("''","'"); if v~length>f~length then call fault "BAD_OPERAND","the first value of" f~name "is longer than the field"; return f~encoded(0,v)~copies(n)~copies(n); end
  if v~left(2)=="X'" & f~type=="C" then return v~substr(3,v~length-3)~x2c~left(f~length,"40"x)~copies(n)
  if v~datatype("N") & f~type=="N" then return f~encoded(v~format,"")~copies(n)
  call fault "NOT_MODELLED","the first value" v "for" f~name
::method punched private                   /* digits, the last one perhaps with the sign: J is -1, } is -0 */
  use arg x,f
  x=x~translate("0"," "); s=x~right(1)~upper; sign=1; k="}JKLMNOPQR"~pos(s); if k>0 then do; sign=-1; x=x~left(x~length-1)||(k-1); end; else do; k="{ABCDEFGHI"~pos(s); if k>0 then x=x~left(x~length-1)||(k-1); end
  if \x~datatype("W") | x~verify("0123456789")>0 then call fault "BAD_OPERAND","'"||x"' behind ** is no number for" f~name
  return sign*x/10**f~decimals
::method bytes private                     /* a constant of Machine Interface */
  use arg b
  if b~verify("40"x)=0 then return '" "'
  return "X'"||b~c2x"'"
/* ---- output ---- */
::method emit private
  expose code note here fields
  use arg t
  k=t~pos(".A."); if k>0 then do                /* a string over a whole array: there is none over an array of more than 32,767 bytes */
    n=t~substr(k+3); n=n~left(n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789#@$_.")-1)~strip("T","."); f=fields[n]
    if f\==.nil then if f~elements*f~size>32767 then call fault "NOT_MODELLED","an operation on the whole array" n", which has" f~elements*f~size "bytes","An operation takes a whole array of 32,767 bytes at the most here. Its elements one by one, in a FOR group, work."
  end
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
::method frameAt private                   /* a place in the piece of storage that one call of a procedure owns */
  expose frames
  use arg p,size
  at=frames[p]; if at==.nil then at=5; frames[p]=at+size; return at
::method scoped private                    /* inside a procedure its own names come first */
  expose scope fields
  use arg n
  if scope\=="" then if fields[scope".."n]\==.nil then return scope".."n
  return n
::method fresh private                     /* labels .@n, binary .Bn, characters .Cn(length), decimal .Nn.d with 31 digits, zoned .Zn.m.d with their bytes .Zn.m.dC */
  expose numbered label scope
  use arg kind,m=0,q=0
  if kind=="@" then do; label=label+1; return ".@"label; end
  if kind=="N" then kind="N"q"."; if kind=="Z" then kind="Z"m"."q"."
  n=numbered["n"kind]; if n==.nil then n=0; n=n+1; numbered["n"kind]=n; n="."kind||n
  if scope\=="" then n=n".."scope              /* a procedure has work fields of its own, and they belong to one call of it */
  select case kind~left(1)
    when "C" then do; if numbered[n]==.nil then numbered[n]=m; else numbered[n]=max(m,numbered[n]); end
    when "B" then self~work(n,"BIN(4)",4)
    when "L" then self~work(n,"CHAR(1)",1)
    when "N" then self~work(n,"PKD(31,"q")",16)
    otherwise do; self~work(n,"ZND("m","q")",m); self~once(n"C","DCL DD" n"C CHAR("m") DEF("n");"); end
  end
  return n
::method work private                      /* a work field: automatic, or in the storage of one call of the procedure */
  expose numbered scope
  use arg n,type,size
  if numbered["d"n]\==.nil then return
  if scope=="" then self~once(n,"DCL DD" n type "AUTO;"); else self~once(n,"DCL DD" n type "DEF(.F."scope") POS("self~frameAt(scope,size)");")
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
  else if i~length=2 & i~left(1)=="K" & pos(i~right(1),"ABCDEFGHIJKLMNPQRSTUVWXY")>0 then nop      /* KA to KY: the command key of the last answer of the workstation */
  else if i=="LR" | i=="RT" | wordpos(i,"1P OA OB OC OD OE OF OG OV")>0 | "HL"~pos(i~left(1))>0 & i~length=2 & i~right(1)~datatype("W") & i~right(1)>0 then nop
  else call fault "NOT_MODELLED","the indicator" i,"Modelled: 01 to 99, KA to KY (no KO), H1 to H9, L1 to L9, LR, RT, 1P, and the overflow indicators, which never come on."
  indicators[i]=1; return ".IN"i
::method ending private                    /* does setting this one end the program some time? */
  expose ends
  use arg i
  if i=="LR" | i=="RT" | i~left(1)=="H" then ends=.true
/* ---- values ---- */
::method value private                     /* a factor or a result field -> RpgValue, or .nil when blank */
  expose fields looping vary
  use arg t,receiver=.false
  t=t~strip; if t=="" then return .nil
  if t~left(1)=="'" then do; if t~length<3 | t~right(1)\=="'" then call fault "BAD_OPERAND",t "is no literal"; x=t~substr(2,t~length-2)~changestr("''","'"); v=.RpgValue~characters(self~quoted(x),x~length); v~constant=x; return v; end
  if t~left(2)=="X'" & t~right(1)=="'" then do; x=t~substr(3,t~length-3); if \x~datatype("X") | x~length//2=1 then call fault "BAD_OPERAND",t "is not pairs of hexadecimal digits"; v=.RpgValue~characters("X'"||x"'",x~length/2); v~hex=x; return v; end
  if t~verify("0123456789+-.")=0 then do; if \t~datatype("N") then call fault "BAD_OPERAND",t "is no number"; u=t~translate(" ","+-")~space(0); q=0; p=u~pos("."); if p>0 then q=u~length-p; v=.RpgValue~number("P'"||(t~format)"'",u~length-(p>0),q); v~constant=t~format; return v; end
  if t~left(1)=="*" then do
    if t~left(4)=="*ALL" then do; if t=="*ALL" then call fault "BAD_OPERAND","*ALL needs its characters"; x=t~substr(5)~strip; if x~left(1)\=="'" | x~right(1)\=="'" then call fault "BAD_OPERAND",t; v=.RpgValue~figurative("*ALL"); v~constant=x~substr(2,x~length-2); return v; end
    if wordpos(t,"*BLANK *BLANKS *ZERO *ZEROS *HIVAL *LOVAL *ON *OFF")>0 then return .RpgValue~figurative(t~strip("T","S"))
    if t=="*IN" then do; v=.RpgValue~characters(".IN",1); if looping>0 then v~text=".IN(.X)"; else v~elements=99; v~bytes=".INS"; return v; end
    if t~left(4)=="*IN," then do; v=.RpgValue~characters("",1); v~bytes=".INS"; v~elements=99; v~index=self~index(t~substr(5),99,"*IN"); v~text=".IN("v~index")"; v~whole=.false; return v; end
    if t~left(3)=="*IN" & t~length=5 then do; if receiver then self~ending(t~right(2)); return .RpgValue~characters(self~indicator(t~right(2)),1); end
    call fault "NOT_MODELLED","the name" t
  end
  if wordpos(t,"UDATE UDAY UMONTH UYEAR")>0 & fields[t]==.nil then do; if receiver then call fault "BAD_OPERAND",t "is the date of the job, and no calculation changes it"; self~dateFields; return .RpgValue~number(t,2+4*(t=="UDATE"),0); end
  if t=="PAGE" & fields[t]==.nil then call fault "NOT_MODELLED","PAGE in a program that prints it nowhere"
  parse var t n "," i; n=self~scoped(n); if i\=="" then t=n","i; else t=n; f=fields[n]; if f==.nil then call fault "UNDEFINED_LABEL",n "is not defined","The result field of a calculation is defined by its length in columns 49 to 51."
  if f~type=="K" then do; if receiver then call fault "BAD_OPERAND",n "is a constant"; if f~value=="" then call fault "BAD_OPERAND",n "has no value"; return self~value(f~value); end
  if f~date then if vary\==1 then call fault "NOT_MODELLED","the date" n "in this operation","Modelled: in the expressions of EVAL, IF, ELSEIF, DOW, DOU, WHEN and FOR, in DSPLY of the free form, and in CLEAR."
  if f~varying then if vary\==1 then call fault "NOT_MODELLED","the field" n "of varying length in this operation","Modelled: in the expressions of EVAL, IF, ELSEIF, DOW, DOU, WHEN and FOR, in DSPLY of the free form, and in CLEAR."
  if f~type=="D" then do; if i\=="" then call fault "BAD_OPERAND",n "is a data structure and has no index"; v=.RpgValue~characters(n,f~length); v~field=f; return v; end
  if f~type=="N" then v=.RpgValue~number(n,f~length,f~decimals); else v=.RpgValue~characters(n,f~length)
  v~field=f; v~store=f~store
  if f~elements=0 then do; if t~pos(",")>0 then call fault "BAD_OPERAND",n "is no array"; return v; end
  v~elements=f~elements; v~bytes=".A."n
  if f~table then do; if t~pos(",")>0 then call fault "BAD_OPERAND",n "is a table, and a table has no index","Its name stands for the element that LOKUP found last."; self~once(".T."n,"DCL DD .T."n "BIN(4) STAT INIT(1);"); v~index=".T."n; v~text=n"(.T."n")"; v~whole=.false; return v; end
  if t~pos(",")=0 then do; if looping>0 then do; v~text=n"(.X)"; v~whole=.false; v~looped=.true; end; else v~whole=.true; return v; end
  v~index=self~index(i,f~elements,n); v~text=n"("v~index")"; v~whole=.false; return v
::method index private
  use arg i,most,n
  i=i~strip; if i~datatype("W") then do; if i<1 | i>most then call fault "OUTSIDE_ARRAY",n "has" most "elements, and" i "is none of them"; return i~trunc; end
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
  if r~store=="I" then do                      /* an integer takes what its bytes can hold, and anything else is an error: RPG's status 103, with or without truncation asked for */
    t=self~once(".DI","DCL DD .DI PKD(25,0) AUTO;"); lim=2**(16*(1+(r~digits>5))-1); bad=self~fresh("@"); ok=self~fresh("@")
    self~emit(how t"," rest";"); self~emit("CMPNV(B)" t", P'"lim"' / NLO("bad");"); self~emit("CMPNV(B)" t", P'-"lim"' / NLO("ok");")
    self~place(bad); self~message("RPG0103","The result is too large for the integer" r~text".",0); self~place(ok); self~emit("CPYNV" r~text"," t";"); return
  end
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
  expose line note at ops stack looping numbered inSub code four scope procs tk tp srLeave
  use arg c
  if wordpos(c~op,"PLIST PARM DEFN KLIST KFLD KFLDX")>0 then return
  do k over numbered~allIndexes; if k~left(1)=="n" then numbered[k]=0; end
  note=c~line c~text~space; o=c~op; skip=""; self~unused(c); if scope\=="" & o\=="PROCEND" then procs[scope]~lastOp=o
  if c~level~left(1)=="L" & c~level\=="L0" then do; skip=self~fresh("@"); self~emit("CMPBLA(B)" self~indicator(c~level)', "1" / NEQ('skip");"); end
  if wordpos(o,"TAG BEGSR ENDSR ELSE OTHER")>0 | wordpos(o~left(2),"WH AN OR")>0 & o~length=4 | o~left(3)=="AND" & o~length=5 then do; if c~conditions\==.nil then call fault "BAD_DIRECTIVE",o "takes no conditioning indicators"; end
  if \four & wordpos(o,"IF DOW DOU WHEN EVAL ELSEIF FOR ENDFOR MONITOR ON-ERROR ENDMON")>0 then call fault "NOT_MODELLED","the operation" o", which is RPG IV","A file with the ending .rpgle, or a program after /* CRTBNDRPG: NAME */."
  opens=(wordpos(o,"IF DOW DOU FOR")>0 | o=="DO" | o=="SELEC" | wordpos(o~left(2),"IF")>0 & o~length=4 | wordpos(o~left(3),"DOU DOW")>0 & o~length=5)
  if skip\=="" & (opens | wordpos(o~left(3),"END ELS OTH")>0) then call fault "NOT_MODELLED",o "in a total calculation of the level" c~level,"Put the group into a subroutine and call it there."
  if opens then do; end=self~fresh("@"); if c~conditions\==.nil then self~unless(c~conditions,end); self~open(c,end); return; end
  if o=="MONITOR" | o=="ON-ERROR" | o=="ENDMON" then do; self~monitor(c); return; end
  if o~left(3)=="END" & o\=="ENDSR" then do; self~close(c); return; end
  if c~conditions\==.nil then do; if skip=="" then skip=self~fresh("@"); self~unless(c~conditions,skip); end
  /* an operation with a whole array as its result is done for each element */
  if wordpos(o,"ADD SUB MULT DIV SQRT Z-ADD Z-SUB MOVE MOVEL MHHZO MHLZO MLHZO MLLZO")>0 then do
    f=self~fieldOf(c~result); whole=(c~result=="*IN"); if f\==.nil then whole=(f~elements>0 & \f~table)      /* no comma: a whole array */
    if whole then do; self~elementwise(c); self~place(skip); return; end
  end
  select
    when o=="COMIT" | o=="COMMIT" | o=="ROLBK" then self~commitment(c)
    when wordpos(o,"WRITE DSPWRITE CHAIN UPDAT UPDATE READC")>0 & self~subfileOf(c~two) then self~subfile(c)
    when wordpos(o,"EXFMT WRITE READ DSPWRITE DSPREAD")>0 & self~screenOf(c~two)\==.nil then self~screen(c)
    when o=="DSPWRITE" | o=="DSPREAD" then do; c~op=o~substr(4); if o=="DSPREAD" then self~readFile(c); else self~writeFile(c); end      /* from the free form, and it is no display file */
    when wordpos(o,"ADD SUB MULT DIV Z-ADD Z-SUB")>0 then self~arithmetic(c)
    when o=="MVR" then self~remainder(c)
    when o=="SQRT" then self~root(c)
    when o=="TIME" then self~timeOfDay(c)
    when o=="XFOOT" then self~xfoot(c)
    when o=="MOVE" | o=="MOVEL" then self~move(c)
    when o=="MOVEA" then self~moveArray(c)
    when wordpos(o,"MHHZO MHLZO MLHZO MLLZO")>0 then self~moveZone(c)
    when o=="COMP" then do; a=self~need(c~one,c,"factor 1"); b=self~need(c~two,c,"factor 2"); x=self~comparison(a,b,c); if \self~indicate(c,x[1],x[2]) then call fault "BAD_OPERAND","COMP needs a resulting indicator"; end
    when o=="SETON" | o=="SETOF" then do; self~column53(c,""); if c~hi c~lo c~eq="" then call fault "BAD_OPERAND",o "needs an indicator in columns 54 to 59"; do i over .array~of(c~hi,c~lo,c~eq); self~set(i,o=="SETON"); end; end
    when o=="GOTO" then do; do f over stack; if f[1]=="MONITOR" then call fault "NOT_MODELLED","GOTO inside a MONITOR group"; end; self~emit("B" self~jump(c~two)";"); end
    when o=="TAG" then do; self~tag(c~one); end
    when o~left(3)=="CAB" then do
      x=c~op~substr(4); a=self~need(c~one,c,"factor 1"); b=self~need(c~two,c,"factor 2"); y=self~comparison(a,b,c); self~indicate(c,y[1],y[2])
      if x=="" then do; if c~result=="" then call fault "BAD_OPERAND","CAB without a relation needs a TAG in the result field"; self~emit("B" self~jump(c~result)";"); end
      else do; self~relation(c,3); if c~result\=="" then self~emit(y[1]"(B)" y[2] "/" word("EQ NEQ HI LO NLO NHI",wordpos(x,"EQ NE GT LT GE LE"))"("self~jump(c~result)");"); end
    end
    when o~left(3)=="CAS" then do; self~cas(c,skip); return; end
    when o=="ITER" | o=="LEAVE" then do; k=stack~items; do while k>0; if stack[k][1]=="DO" then leave; k=k-1; end; if k=0 then call fault "BAD_DIRECTIVE",o "is in no DO group"; self~leaveGuards(k); self~emit("B" stack[k][word("4 3",1+(o=="LEAVE"))]";"); end
    when o=="ELSEIF" then do                    /* the group so far ends; a new condition decides about the next part */
      f=self~top(c,"IF"); if f[5]=="" then call fault "BAD_DIRECTIVE","ELSEIF stands behind the ELSE of its IF"
      self~emit("B" f[3]";"); self~place(f[5]); no=self~fresh("@"); self~emit("CMPBLA(B)" self~truth(c~two)', "1" / NEQ('no");"); f[5]=no
    end
    when o=="ELSE" then do; f=self~top(c,"IF"); if f[5]=="" then call fault "BAD_DIRECTIVE","there are two ELSE for one IF"; self~emit("B" f[3]";"); self~place(f[5]); f[5]=""; end
    when o=="EVAL" | o=="EVALR" then self~assign(c)
    when o=="WHEN" then do; f=self~top(c,"SELEC"); if f[5]=="" then call fault "BAD_DIRECTIVE","a WHEN stands behind OTHER"; if f[6] then self~emit("B" f[3]";"); f[6]=.true; self~place(f[5]); f[5]=self~fresh("@"); self~emit("CMPBLA(B)" self~truth(c~two)', "1" / NEQ('f[5]");"); end
    when o~left(2)=="WH" & o~length=4 then do; f=self~top(c,"SELEC"); if f[5]=="" then call fault "BAD_DIRECTIVE","a WH stands behind OTHER"; if f[6] then self~emit("B" f[3]";"); f[6]=.true; self~place(f[5]); f[5]=self~fresh("@"); self~unless(self~group(c,2),f[5]); end
    when o=="OTHER" then do; f=self~top(c,"SELEC"); if \f[6] then call fault "BAD_DIRECTIVE","OTHER stands before the first WH"; self~emit("B" f[3]";"); self~place(f[5]); f[5]=""; end
    when o=="LEAVESR" then do                    /* to the ENDSR of the subroutine: what stands at ENDSR is done */
      if \four then call fault "NOT_MODELLED","LEAVESR in RPG III","LEAVESR is an operation of ILE RPG. In RPG III: GOTO to the name in factor 1 of ENDSR."
      if inSub=="" then call fault "BAD_DIRECTIVE","LEAVESR stands outside of a subroutine","Between BEGSR and ENDSR."
      if c~one c~two c~result\="" then call fault "BAD_OPERAND","LEAVESR takes nothing:" (c~one c~two c~result)~space
      self~leaveGuards(0); if symbol("srLeave")=="LIT" then srLeave=""; if srLeave=="" then srLeave=self~fresh("@"); self~emit("B" srLeave";")
    end
    when o=="EXSR" then self~perform(c~two)
    when o=="BEGSR" then self~begin(c)
    when o=="ENDSR" then self~finish(c)
    when o=="RETRN" & scope\=="" then self~procedureReturn(c)
    when o=="RETRN" then do; if c~two\=="" then call fault "BAD_OPERAND","RETURN with a value outside of a procedure"; self~leaveGuards(0); self~returns; end
    when o=="PROC" then self~procedureBegin(c)
    when o=="PROCEND" then self~procedureEnd(c)
    when o=="CALLP" then do; tk=self~xTokens(c~two); tp=1; if tk~items=0 then call fault "BAD_OPERAND","CALLP needs the name of a procedure"; if tk[1][1]\=="I" | (procs[tk[1][2]]==.nil & self~external(tk[1][2])==.nil) then call fault "NOT_MODELLED","CALLP" tk[1][2]", which is no procedure of this source"; tp=2; self~invoke(tk[1][2]); if tp<=tk~items then call fault "BAD_OPERAND","the call goes on with '"tk[tp][2]"'"; end
    when o=="CALL" then self~doCall(c)
    when wordpos(o,"READ READP READE REDPE")>0 then self~readFile(c)
    when o=="CHAIN" then self~chain(c)
    when o=="SETLL" | o=="SETGT" then self~position(c)
    when o=="WRITE" | o=="UPDAT" then self~writeFile(c)
    when o=="DELET" then self~deleteRecord(c)
    when o=="OPEN" | o=="CLOSE" then self~openClose(c)
    when o=="EXCPT" then do; self~none(c); if c~one\=="" | c~result\=="" then call fault "BAD_OPERAND","EXCPT takes a name in factor 2 only"; if self~output("E",c~two)=0 then call fault "UNDEFINED_LABEL","EXCPT" c~two "has no output record of the type E with that name"; end
    when o=="DSPLY" then self~display(c)
    when o=="DSPLYX" then self~displayExpression(c)
    when o=="CLEAR" then self~clear(c)
    when o=="RESET" & four then self~reset(c)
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
      if wordpos(o,"FEOD ACQ REL NEXT POST FORCE UNLCK READC IN OUT")>0 then call fault "NOT_MODELLED","the operation" o,"Modelled for files: READ READP READE CHAIN SETLL SETGT WRITE UPDAT DELET EXCPT OPEN CLOSE, and EXFMT, WRITE and READ of a record format of a display file."
      if o=="EXFMT" then call fault "UNDEFINED_LABEL","EXFMT:" c~two "is no record format of a display file of this program"
      call fault "NOT_MODELLED","the operation" o,"Modelled:" .RpgTranslator~operationList
    end
  end
  if c~errExt then if \c~errUsed then call fault "NOT_MODELLED","the operation extender E of" o "here","Modelled: E on READ, READE, READP, READPE, CHAIN, SETLL, SETGT, WRITE, UPDATE, DELETE, OPEN and CLOSE of a disk file. For a display file: MONITOR."
  self~place(skip)
::method elementwise private
  expose looping note
  use arg c
  if c~hi c~lo c~eq\="" then call fault "BAD_OPERAND",c~op "with a whole array takes no resulting indicators"
  n=9999; do t over .array~of(c~one,c~two,c~result); g=self~fieldOf(t); if g\==.nil then if g~elements>0 & \g~table then n=min(n,g~elements); if t=="*IN" then n=min(n,99); end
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
::method timeOfDay private                 /* TIME: hhmmss; with the date of the system behind it for 12 digits (year of two) and 14 (of four) */
  expose lists
  use arg c
  self~none(c); if c~one\=="" | c~two\=="" then call fault "BAD_OPERAND","TIME takes a result field only"
  r=self~number(c~result,c,"a result field",.true)
  if r~decimals\=0 | wordpos(r~digits,"6 12 14")=0 then call fault "NOT_MODELLED","TIME into" c~result", which is no number of 6, 12 or 14 digits without decimals"
  self~program("MIFILEIO"); self~once(".OP","DCL DD .OP CHAR(10) AUTO;"); self~once(".UDS","DCL DD .UDS BIN(4) STAT;")
  self~once(".TIMEB","DCL DD .TIMEB CHAR(26) AUTO;"); self~once(".TIME6","DCL DD .TIME6 ZND(6,0) DEF(.TIMEB);"); self~once(".TIME14","DCL DD .TIME14 ZND(14,0) DEF(.TIMEB);"); self~once(".TIME12","DCL DD .TIME12 ZND(12,0) DEF(.TIMEB) POS(15);")
  self~once(".TIL","DCL OL .TIL (.OP, .TIMEB, .TIMEB, .TIMEB, .UDS) ARG;")
  self~emit('CPYBLAP .OP, "TIME", " ";'); self~emit("CALLX .P.MIFILEIO, .TIL, *;")
  self~emit("CPYNV" r~text", .TIME"r~digits";")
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
  t=c~result~strip; if t~pos(",")>1 then do; f=self~fieldOf(t~left(t~pos(",")-1)~strip); if f\==.nil then if f~varying then do; self~assignText(c,t~left(t~pos(",")-1)~strip"("t~substr(t~pos(",")+1)~strip") = ''"); return; end; end      /* one element of a varying array (dev54): as an assignment of no characters */
  f=self~fieldOf(c~result~strip); if f\==.nil then if f~date then do; self~emit('CPYBLA' f~name', "0001-01-01";'); return; end
  f=self~fieldOf(c~result~strip); if f\==.nil then if f~varying then do
    if f~elements=0 then do; self~emit("CPYBREP" f~name', " ";'); self~emit("CPYNV .V."f~name", 0;"); return; end
    i=self~fresh("B"); top=self~fresh("@")       /* a whole array of varying length (dev54): every element is blank and has the length 0 */
    self~emit("CPYNV" i", 1;"); self~place(top); self~emit("CPYBREP" f~name"("i')'||', " ";'); self~emit("CPYNV .V."f~name"("i"), 0;"); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," f~elements "/ NHI("top");"); return
  end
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
    when o=="IF" then do; no=self~fresh("@"); self~emit("CMPBLA(B)" self~truth(c~two)', "1" / NEQ('no");"); stack~append(.array~of("IF",c~line,end,"",no,.nil)); end
    when o=="DOW" then do; self~place(top); self~emit("CMPBLA(B)" self~truth(c~two)', "1" / NEQ('end");"); stack~append(.array~of("DO",c~line,end,again,top,.nil)); end
    when o=="DOU" then do; self~place(top); stack~append(.array~of("DO",c~line,end,again,top,c)); end
    when o=="FOR" then do                       /* FOR index = start [TO | DOWNTO limit] [BY step]: limit and step are worked out before every pass */
      t=c~two; e=t~pos("="); if e<2 then call fault "BAD_OPERAND","FOR needs an index, =, and where it starts"
      x=t~left(e-1)~strip; rest=t~substr(e+1); u=" "rest~upper" "; by=u~lastPos(" BY "); step="1"
      if by>0 then do; step=rest~substr(by+3)~strip; rest=rest~left(by-1); u=" "rest~upper" "; end
      down=.false; lim=""; p=u~pos(" DOWNTO "); if p>0 then do; down=.true; lim=rest~substr(p+7)~strip; rest=rest~left(p-1); end
      else do; p=u~pos(" TO "); if p>0 then do; lim=rest~substr(p+3)~strip; rest=rest~left(p-1); end; end
      if rest~strip=="" | step=="" then call fault "BAD_OPERAND","FOR" t "is not complete"
      self~assignText(c,x "=" rest~strip); self~place(top)
      if lim\=="" then self~emit("CMPBLA(B)" self~truth(x word("<= >=",1+down) "("lim")")', "1" / NEQ('end");")
      d=.directory~new; d["step"]=x "=" x word("+ -",1+down) "("step")"; stack~append(.array~of("DO",c~line,end,again,top,d))
    end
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
  f=stack[stack~items]; kind=f[1]; isFor=(kind=="DO" & f[6]~isA(.directory))
  if c~op\=="END" then if c~op\=="END"word("DO IF SL CS",wordpos(kind,"DO IF SELEC CAS")) & \(isFor & c~op=="ENDFOR") | (c~op=="ENDDO" & isFor) then call fault "BAD_DIRECTIVE",c~op "stands where the" kind "group ends that began on line" f[2]
  if c~conditions\==.nil & kind\=="DO" then call fault "BAD_DIRECTIVE",c~op "takes no conditioning indicators here"
  stack~delete(stack~items); if c~two\=="" & (kind\=="DO" | \f[6]~isA(.string)) then call fault "BAD_OPERAND",c~op "takes no factor 2 here"
  if kind=="DO" then do
    self~place(f[4]); if c~conditions\==.nil then self~unless(c~conditions,f[3])
    if f[6]~isA(.string) then do; b="1"; if c~two\=="" then b=self~number(c~two,c,"factor 2")~text; self~emit("ADDN(S)" f[6]"," b";"); self~emit("B" f[5]";"); end
    else if f[6]==.nil then self~emit("B" f[5]";")
    else if f[6]~isA(.directory) then do; self~assignText(c,f[6]["step"]); self~emit("B" f[5]";"); end
    else if f[6]~isA(.RpgOperation) then self~emit("CMPBLA(B)" self~truth(f[6]~two)', "1" / NEQ('f[5]");")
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
  expose subs inSub scope
  use arg c
  if inSub\=="" then call fault "BAD_DIRECTIVE","BEGSR stands inside the subroutine" inSub; n=c~one; if scope\=="" then call fault "NOT_MODELLED","a subroutine inside the procedure" scope if n\=="*PSSR" & n\=="*INZSR" then self~nameOk(n)
  if subs[n]\==.nil then if subs[n]=0 then call fault "LABEL_TWICE","there are two subroutines" n
  self~known(n,0); subs[n]=0; inSub=n; self~emit("ENTRY .S."n~strip("L","*") "INT;")
::method finish private
  expose inSub hasPssr srLeave
  use arg c
  if inSub=="" then call fault "BAD_DIRECTIVE","ENDSR stands outside of a subroutine"; self~closed; if c~one\=="" then self~tag(c~one)
  if symbol("srLeave")=="VAR" then if srLeave\=="" then do; self~place(srLeave); srLeave=""; end      /* LEAVESR comes here */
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
::method cycle private                     /* IBM's program cycle, with a primary file or without one */
  expose code note name plists indicators subs hasPssr errorTo messages lists primary fileOrder tails here usesDate
  use arg detail,total,routines
  main=code; dOut=.array~new; tOut=.array~new; oOut=.array~new; code=dOut; self~output("HD"); dTail=here; here=""; code=tOut; self~output("T"); tTail=here; here=""; code=oOut; self~output("HDT",,.true); oTail=here; here=""; code=main; note=""
  called=(name\=="MAIN"); entry=.array~new; if plists["*ENTRY"]\==.nil then entry=plists["*ENTRY"]
  p=primary; if p\==.nil then do; self~indicator("LR"); self~fileAreas(p); end
  halts=.array~new; do i over indicators~allIndexes~sort; if i~left(1)=="H" then halts~append(i); end
  totals=(total~items>0 | tOut~items>0); first=(totals | p\==.nil); if first then self~once(".FIRST",'DCL DD .FIRST CHAR(1) STAT INIT("1");')
  disk=.array~new; do f over fileOrder; if f~device=="DISK" then disk~append(f); end
  if called | hasPssr then errorTo=".@ERROR"
  t="ENTRY *"; if entry~items>0 then t=t "(.PARMS)"; self~emit(t "EXT;")
  /* since dev38 every program keeps this, the first one too: a host can call it once more in the same job (machine~again) */
  do; self~once(".STATE",'DCL DD .STATE CHAR(1) STAT INIT("N");'); note="0 the cycle: did the call before end with LR?"; self~emit('CMPBLA(B) .STATE, "E" / EQ(.@FRESH);'); self~place(".@OPEN"); end
  if indicators["RT"]\==.nil then self~emit('CPYBLA .INRT, "0";')
  do x over entry; if x~one\=="" then do; note=x~line x~text~space; self~hand(x,x~result,x~one); end; end
  if usesDate then do; note="0 the cycle: the date of the job"; self~emit('CPYBLAP .OP, "DATE", " ";'); self~emit("CALLX .P.MIFILEIO, .UDL, *;"); end
  self~emit('CMPBLA(B) .STATE, "R" / EQ(.@BEGUN);')
  do f over disk; if f~uc then iterate; note="0 the cycle: the file" f~name "is opened"; self~io(f,"OPEN"); self~checked(f,.nil,"","15"); end
  if first then self~emit('CPYBLA .FIRST, "1";'); if indicators["1P"]\==.nil then self~emit('CPYBLA .IN1P, "1";')
  if subs["*INZSR"]\==.nil then do; note="0 the cycle: *INZSR"; self~emit("CALLI .S.INZSR, *, .R.INZSR;"); end
  self~place(".@BEGUN")
  self~place(".@TOP"); if dOut~items>0 then do; code~appendAll(self~labelled(dOut)); here=here||dTail; end; if indicators["1P"]\==.nil then self~emit('CPYBLA .IN1P, "0";')
  if halts~items>0 then note="0 the cycle: a halt indicator"
  do h over halts; self~emit("CMPBLA(B)" self~indicator(h)', "1" / EQ(.@CANCEL);'); end
  lr=(indicators["LR"]\==.nil)
  if lr then do; note="0 the cycle: LR"; self~emit('CMPBLA(B) .INLR, "1" / EQ(.@LAST);'); end
  if indicators["RT"]\==.nil then do; note="0 the cycle: RT"; self~emit('CMPBLA(B) .INRT, "1" / EQ(.@BACK);'); end
  if p\==.nil then do
    n=p~name; note="0 the cycle: the next record of" n
    do k=1 to 9; if indicators["L"k]\==.nil then self~emit("CPYBLA .INL"k', "0";'); end; do x over p~records; if x~indicator\=="" then self~emit("CPYBLA" self~indicator(x~indicator)', "0";'); end
    self~io(p,"READ"); self~checked(p,.nil,"","12"); self~emit("CMPNV(B) .S."n", 0 / NEQ(.@LAST);"); self~identify(p,.nil,"")
    lv=""; do k=9 to 1 by -1; do x over p~fields; if x~level=k & wordpos(k,lv)=0 then lv=lv k; end; end
    if lv\=="" then do                         /* the first record always breaks; a break of a level is one of all lower levels; a record type without control fields breaks nothing */
      note="0 the cycle: the control fields"; self~emit('CMPBLA(B) .FIRST, "1" / EQ(.@BREAK'lv~word(1)');'); many=(p~records~items>1); held=.directory~new
      do r over p~records
        other=self~fresh("@"); if many then self~emit("CMPNV(B) .T."n"," r~number "/ NEQ("other");")
        do k over lv~makearray(" "); i=0; j=0
          do x over p~fields
            j=j+1; if x~level\=k | x~record\=r~number then iterate
            i=i+1; h=".H."n"."k"."i; if held[h]==.nil then held[h]=x~bytes; else if held[h]\=x~bytes then call fault "BAD_OPERAND","the control fields of the level L"k "are not as long in every record type:" x~name
            self~once(".C."n"."j,"DCL DD .C."n"."j "CHAR("||x~bytes") DEF(.R."n") POS("||x~from");"); self~once(h,"DCL DD" h "CHAR("||x~bytes') STAT INIT(" ");'); self~emit("CMPBLA(B) .C."n"."j"," h "/ NEQ(.@BREAK"k");")
          end
        end
        self~emit("B .@SAME;"); self~place(other)
      end
      self~emit("B .@SAME;")
      do w=1 to lv~words; k=lv~word(w); low=0; if w<lv~words then low=lv~word(w+1); self~place(".@BREAK"k); do j=k to low+1 by -1; if j=k | indicators["L"j]\==.nil then self~emit("CPYBLA" self~indicator("L"j)', "1";'); end; end
      self~place(".@SAME")
      do r over p~records
        other=self~fresh("@"); if many then self~emit("CMPNV(B) .T."n"," r~number "/ NEQ("other");")
        do k over lv~makearray(" "); i=0; j=0; do x over p~fields; j=j+1; if x~level\=k | x~record\=r~number then iterate; i=i+1; self~emit("CPYBLA .H."n"."k"."i", .C."n"."j";"); end; end
        if many then self~emit("B .@HELD;"); self~place(other)
      end
      self~place(".@HELD")
    end
    self~emit('CMPBLA(B) .FIRST, "1" / EQ(.@MOVE);')
  end
  else if totals then do; note="0 the cycle: the first pass has no total time"; self~emit('CMPBLA(B) .FIRST, "1" / EQ(.@DETAIL);'); end
  self~place(".@TOTAL"); if total~items>0 then do; code~appendAll(self~labelled(total)); here=here||tails[2]; end; if tOut~items>0 then do; code~appendAll(self~labelled(tOut)); here=here||tTail; end
  if oOut~items>0 then do; note=""; code~appendAll(self~labelled(oOut)); here=here||oTail; end       /* overflow time: the lines that an overflow indicator conditions */
  do f over fileOrder; if f~overflow\=="" then self~emit("CPYBLA" self~indicator(f~overflow)', "0";'); end
  if lr then do; note="0 the cycle: LR"; self~emit('CMPBLA(B) .INLR, "1" / EQ(.@END);'); end
  if p\==.nil then do; self~place(".@MOVE"); note="0 the cycle: the fields of the record"; self~moveIn(p); end
  self~place(".@DETAIL"); if first then self~emit('CPYBLA .FIRST, "0";'); if detail~items>0 then do; code~appendAll(self~labelled(detail)); here=here||tails[1]; end; note="0 the cycle begins again"; self~emit("B .@TOP;")
  self~place(".@LAST"); if lr then self~emit('CPYBLA .INLR, "1";'); do k=1 to 9; if indicators["L"k]\==.nil then self~emit("CPYBLA .INL"k', "1";'); end; self~emit("B .@TOTAL;")
  self~place(".@RETRN"); do h over halts; self~emit("CMPBLA(B)" self~indicator(h)', "1" / EQ(.@CANCEL);'); end
  if lr then self~emit('CMPBLA(B) .INLR, "1" / EQ(.@END);')
  self~place(".@BACK"); self~takeBack(entry); self~emit('CPYBLA .STATE, "R";'); self~emit("RTX *;")
  self~place(".@END"); do f over disk; self~io(f,"CLOSE"); end; self~takeBack(entry); self~emit('CPYBLA .STATE, "E";'); self~emit("RTX *;")
  if errorTo\=="" then do; self~place(".@ERROR"); note="0 an error that no indicator took"; self~emit("MODEXCPD .ANY, X'2000', X'01';"); if hasPssr then do; self~once(".ERROR",'DCL DD .ERROR CHAR(1) STAT INIT("0");'); self~emit('CPYBLA .ERROR, "1";'); self~emit("CALLI .S.PSSR, *, .R.PSSR;"); end; end
  self~place(".@CANCEL"); note="0 the program is given up, and its caller gets RPG9001"; do f over disk; self~io(f,"CLOSE"); end; self~emit('CPYBLA .STATE, "E";'); self~message("RPG9001","The RPG program" name "ended with an error.",1); self~emit("RTX *;")
  do; self~place(".@FRESH"); note="0 after LR everything has its first value again"; self~fresher; self~emit('CPYBLA .STATE, "N";'); self~emit("B .@OPEN;"); end
  if tails[3]\=="" then call fault "BAD_DIRECTIVE","something stands behind the last ENDSR"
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
    if f~parm | f~type=="K" | f~owner\==.nil | f~frame\=="" then iterate
    self~initial(f)
  end
::method initial private                   /* one field, array or data structure as at the beginning */
  expose order
  use arg f
  if f~type=="D" then do; b=copies("40"x,f~length); do g over order; if g~owner==f & g~value\==.nil then b=b~overlay(self~image(g),g~from); end; if f~occurs>0 then do; self~put(".O."f~name,b~copies(f~occurs)); self~emit("SETSPP .Q."f~name", .O."f~name";"); self~emit("CPYNV .K."f~name", 1;"); end; else self~put(f~name,b); return; end
  if f~elements>0 & f~varying then do; i=self~fresh("B"); top=self~fresh("@"); self~emit("CPYNV" i", 1;"); self~place(top); self~emit("CPYNV .V."f~name"("i"), 0;"); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," f~elements "/ NHI("top");"); end
  if f~elements>0 & f~elements*f~size>32767 then do      /* element by element */
    i=self~fresh("B"); top=self~fresh("@"); self~emit("CPYNV" i", 1;"); self~place(top); if f~type=="N" then self~emit("CPYNV" f~name"("i"), 0;"); else self~emit("CPYBREP" f~name"("i')'||', " ";'); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," f~elements "/ NHI("top");"); return
  end
  if f~elements>0 then do; self~put(".A."f~name,self~image(f)); return; end
  if f~value\==.nil then self~emit(word("CPYBLAP CPYNV",1+(f~type=="N")) f~name"," self~first(f)||word(',_"_" -',1+(f~type=="N"))~translate(" ","_")~strip("T","-")";")
  else if f~type=="N" then self~emit("CPYNV" f~name", 0;"); else self~emit("CPYBREP" f~name', " ";')
  if f~varying then self~emit("CPYNV .V."f~name"," self~firstLength(f)";")
::method reset private                     /* RESET name: the value that it had when the program began */
  expose ops fields
  use arg c
  self~none(c); if c~one\=="" | c~two\=="" then call fault "NOT_MODELLED","RESET with factors","Modelled: RESET and the name of a field, an array or a data structure."
  do o over ops; if o~op=="BEGSR" & o~one=="*INZSR" then call fault "NOT_MODELLED","RESET in a program with *INZSR","IBM restores the values that stand after *INZSR; that is not modelled."; end
  f=self~fieldOf(c~result~strip)
  if f==.nil then call fault "NOT_MODELLED","RESET" c~result~strip,"Modelled: a field, an array or a data structure, named as a whole."
  if f~parm | f~type=="K" | f~owner\==.nil | f~frame\=="" | f~table | f~date then call fault "NOT_MODELLED","RESET" f~name,"Modelled: a field, array or data structure of the main part; no subfield, parameter, table, date or local."
  self~initial(f)
/* /DEFINE /UNDEFINE /IF /ELSEIF /ELSE /ENDIF /EOF of ILE RPG: the lines that are not compiled become empty lines, so that every other line
 * keeps its number.  A condition is DEFINED(name) or NOT DEFINED(name).  In a source without **FREE a directive begins in column 7 or behind. */
::method conditional private
  expose line copyMap
  use arg lines,first,members=.nil
  whole=(lines~items>0); if whole then whole=(lines[lines~first]~strip~upper~left(6)=="**FREE")
  out=.array~new; names=.set~new; open=.array~new; on=.true; ended=.false; data=.false; n=first-1
  main=.array~new; do l over lines; main~append(l); end
  sources=.array~of(.array~of(main,0,"",0)); map=.array~new; copied=.false     /* the source and the copy members being read: lines, the last one taken, name, /IF frames at its start */
  do while sources~items>0
    top=sources[sources~items]
    if top[2]>=top[1]~items then do; if sources~items>1 then if open~items>top[4] then call fault "BAD_DIRECTIVE","/IF without /ENDIF in the copy member" top[3]; sources~delete(sources~items); iterate; end
    top[2]=top[2]+1; l=top[1][top[2]]; inCopy=(sources~items>1); if \inCopy then n=n+1
    map~append(n)
    if ended then do; out~append(""); iterate; end
    if \inCopy then do; if n>first & l~left(2)=="**" then data=.true; end
    else do
      if top[2]=1 & l~strip~upper=="**FREE" then do; out~append(""); iterate; end
      if l~left(2)=="**" then call fault "NOT_MODELLED","compile-time data in the copy member" top[3]
      free=(top[1][1]~strip~upper=="**FREE")      /* the member has its own form */
      if free & \whole then do; if l\=="" then l=copies(" ",7)l; if l~strip("T")~length>80 then call fault "NOT_MODELLED","a line of more than 73 characters in the fully free member" top[3]", inside a source that is not **FREE"; end
      else if whole & \free then if l~left(7)~strip\=="" then if l~strip~left(1)\=="/" then call fault "NOT_MODELLED","the column-limited member" top[3] "inside a fully free source, with something in columns 1 to 7"
    end
    if data then do; out~append(l); iterate; end
    d=""; t=l~strip
    if t~left(1)=="/" & t~left(2)\=="//" then if whole then d=t; else if l~left(6)~strip=="" | l~substr(7,1)=="/" then if l~substr(7,1)=="/" | l~left(7)~strip=="" then d=t
    if \whole & l~substr(7,1)=="/" then d=l~substr(7)~strip
    if d~pos("//")>0 then d=d~left(d~pos("//")-1)~strip
    w=d~word(1)~upper
    if wordpos(w,"/DEFINE /UNDEFINE /IF /ELSEIF /ELSE /ENDIF /EOF /COPY /INCLUDE")=0 then do; if on then out~append(l); else out~append(""); iterate; end
    line=n; rest=d~subword(2)~upper~strip; out~append("")
    select case w
      when "/COPY","/INCLUDE" then if on then do  /* the member stands here, as if its lines were written here */
        m=rest~changestr("'","")~changestr('"',"")~word(1); if m=="" then call fault "BAD_DIRECTIVE",w "names no member"
        copy=.nil; if members\==.nil then copy=members["COPY:"m]
        if copy==.nil then call fault "OBJECT_NOT_FOUND",w m": there is no such copy member","In this machine a copy member stands in the source file behind a line /* RPGCOPY:" m "*/, with the name as" w "writes it."
        do s over sources; if s[3]==m then call fault "BAD_DIRECTIVE","the copy member" m "includes itself"; end
        sources~append(.array~of(copy,0,m,open~items)); copied=.true
      end
      when "/IF" then do                          /* a frame: was the outside compiled, has a branch been taken, has /ELSE passed */
        yes=self~defined(names,rest,w); open~append(.array~of(on,on & yes,.false)); on=on & yes
      end
      when "/ELSEIF","/ELSE" then do
        if open~items<=top[4] then call fault "BAD_DIRECTIVE",w "without /IF"
        f=open[open~last]; if f[3] then call fault "BAD_DIRECTIVE",w "behind /ELSE"
        if w=="/ELSE" then do; if rest\=="" then call fault "BAD_DIRECTIVE","/ELSE takes no condition"; on=f[1] & \f[2]; f[3]=.true; end
        else do; yes=self~defined(names,rest,w); on=f[1] & \f[2] & yes; if on then f[2]=.true; end
      end
      when "/ENDIF" then do
        if open~items<=top[4] then call fault "BAD_DIRECTIVE","/ENDIF without /IF"
        f=open~delete(open~last); on=f[1]
      end
      when "/EOF" then if on then do
        if sources~items=1 then do; ended=.true; open=.array~new; end
        else do; do while open~items>top[4]; f=open~delete(open~last); on=f[1]; end; sources~delete(sources~items); end
      end
      otherwise if on then do
        if rest~words\=1 | rest~left(1)=="*" then call fault "BAD_DIRECTIVE",w "takes one name"
        if w=="/DEFINE" then names~put(rest); else names~remove(rest)
      end
    end
  end
  if open~items>0 then call fault "BAD_DIRECTIVE","/IF without /ENDIF"
  if copied then copyMap=map
  return out
::method defined private                   /* DEFINED(name) or NOT DEFINED(name) */
  use arg names,text,w
  t=text; no=(t~word(1)=="NOT"); if no then t=t~subword(2)
  t=t~space(0)
  if t~left(8)\=="DEFINED(" | t~right(1)\==")" then call fault "NOT_MODELLED",w "with the condition '"text"'","Modelled: DEFINED(name) and NOT DEFINED(name)."
  x=t~substr(9,t~length-9)
  if x~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$*")>0 then call fault "NOT_MODELLED",w "with the condition '"text"'","Modelled: DEFINED(name) and NOT DEFINED(name)."
  if x=="" | x~left(1)=="*" then call fault "NOT_MODELLED",w "DEFINED(" || x || ")","A name that the source defines with /DEFINE. The names that IBM's compiler defines are not here."
  yes=names~hasItem(x); if no then return \yes
  return yes
::method hexOf private                     /* X'C2F0' as a first value -> its digits */
  use arg v,f
  h=v~substr(3)~upper; if h~right(1)\=="'" then call fault "BAD_OPERAND","the first value" v "of" f~name "is no literal"; h=h~left(h~length-1)
  if h=="" | h~length//2=1 | h~verify("0123456789ABCDEF")>0 then call fault "BAD_OPERAND","the first value" v "of" f~name "is no hexadecimal literal","An even number of the digits 0 to 9 and A to F stands between the apostrophes."
  return h
::method firstLength private               /* how many characters a field of varying length holds at first */
  use arg f
  v=f~value; if v==.nil then return 0
  if v~left(2)~upper=="X'" then do; h=self~hexOf(v,f); if h~length%2>f~length then call fault "DOES_NOT_FIT","the first value of" f~name "has" h~length%2 "bytes, and" f~name "holds" f~length; return h~length%2; end
  if v~left(1)\=="'" | v~right(1)\=="'" | v~length<2 then call fault "BAD_OPERAND","the first value" v "of" f~name "is no literal"
  n=v~substr(2,v~length-2)~changestr("''","'")~length; if n>f~length then call fault "DOES_NOT_FIT","the first value of" f~name "has" n "characters, and" f~name "holds" f~length
  if v=="' '" then return 0; return n
::method first private                     /* the first value of a field that stands alone, as Machine Interface writes it */
  use arg f
  v=f~value; if f~type=="N" then do; if \v~datatype("N") then call fault "BAD_OPERAND","the first value" v "of" f~name "is no number"; return "P'"||(v~format)"'"; end
  if v~left(2)~upper=="X'" then do; h=self~hexOf(v,f); if h~length%2>f~length then call fault "DOES_NOT_FIT","the first value of" f~name "has" h~length%2 "bytes, and" f~name "holds" f~length; return "X'"h||copies("40",f~length-h~length%2)"'"; end      /* blanks fill it, as they fill a literal of characters */
  if v~left(1)\=="'" | v~right(1)\=="'" | v~length<2 then call fault "BAD_OPERAND","the first value" v "of" f~name "is no literal"; return self~quoted(v~substr(2,v~length-2)~changestr("''","'"))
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
  expose tracked
  use arg id,t,up
  self~messageAreas; if tracked & id~left(3)=="RPG" & up=0 then do; self~statusField; self~emit("CPYNV .ST," id~right(4)~trunc";"); self~emit('CPYBLA .SENT, "1";'); end; self~emit('CPYBLA .M.ID, "'id'";'); self~emit('CPYBLAP .M.FILE, "QRPGMSG   *LIBL", " ";'); self~emit('CPYBLAP .M.TEXT,' self~quoted(t)', " ";'); self~emit("CPYNV .M.SIZE," t~length";"); self~emit('CPYBLAP .M.TYPE, "*ESCAPE", " ";'); self~emit('CPYBLAP .M.TO, "*", " ";'); self~emit("CPYNV .M.UP," up";"); self~emit("CALLX .P.QMHSNDPM, .MESSAGE, *;")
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
/* ---- COMIT and ROLBK: commitment control is the host's.  The command COMMIT or ROLLBACK goes to QCMDEXC, and that gives it to the commander
 * of the host.  What the host refuses is status 804 for COMIT and 805 for ROLBK: the indicator in 56 and 57, or an error of the program. ---- */
::method commitment private
  expose calls lists monitors
  use arg c
  o=c~op; if o=="COMMIT" then o="COMIT"; self~column53(c,"")
  if c~one\=="" then call fault "NOT_MODELLED",o "with a boundary in factor 1"; if c~two c~result\="" | c~hi c~eq\="" then call fault "BAD_OPERAND",o "takes an indicator in columns 56 and 57 only"
  self~program("QCMDEXC"); self~once(".CMT","DCL DD .CMT CHAR(8) AUTO;"); self~once(".CMTL","DCL DD .CMTL PKD(15,5) AUTO;")
  found=.false; do x over lists; if x~pos("DCL OL .CMTP ")>0 then found=.true; end; if \found then lists~append("DCL OL .CMTP (.CMT, .CMTL) ARG;")
  calls=calls+1; m=".MON"calls; bad=self~fresh("@"); done=self~fresh("@"); if c~lo\=="" then self~set(c~lo,0)
  monitors~append("DCL EXCM" m "EXCID(H'0000') BP("bad") SKP;")
  self~emit('CPYBLAP .CMT, "'word("COMMIT ROLLBACK",1+(o=="ROLBK"))'", " ";'); self~emit("CPYNV .CMTL, 8;")
  self~emit("MODEXCPD" m", X'A000', X'01';"); self~emit("CALLX .P.QCMDEXC, .CMTP, *;"); self~emit("MODEXCPD" m", X'2000', X'01';"); self~emit("B" done";")
  self~place(bad); self~emit("MODEXCPD" m", X'2000', X'01';")
  if o=="COMIT" then self~fail(c,"RPG0804","An error occurred on the COMMIT operation.",done); else self~fail(c,"RPG0805","An error occurred on the ROLBK operation.",done)
  self~place(done)
/* ---- display files ---- */
::method screenOf private                  /* the workstation file of a record format, or .nil */
  expose formats
  use arg t
  f=formats[t~strip]; if f==.nil then return .nil; if f~device\=="WORKSTN" then return .nil
  return f
::method screen private                    /* EXFMT, WRITE or READ of a record format: the fields go to the workstation, and what it answers comes back */
  expose decls lists
  use arg c
  o=c~op; if o~left(3)=="DSP" then o=o~substr(4); nm=c~two~strip; f=self~screenOf(nm); x=f~screens~format(nm); n=f~name
  if c~one\="" | c~result\="" | c~hi c~lo c~eq\="" then call fault "NOT_MODELLED",o "of a record format with factor 1, a result field or resulting indicators","Modelled:" o "and the name of the record format. When the workstation is gone it is status 1255."
  if x~kind=="SFL" then call fault "BAD_OPERAND",o "of" nm", which is a subfile record","A subfile is shown with EXFMT or WRITE of its control format; its records take WRITE, CHAIN, UPDATE and READC."
  self~screenAreas(f)
  if o\=="READ" then do
    j=0; do g over x~fields; j=j+1; if pos(g~usage,"OBH")=0 then iterate; if g~type=="A" then self~emit("CPYBLA .D."nm"."j"," g~name";"); else self~emit("CPYNV .D."nm"."j"," g~name";"); end
    self~emit("CPYBLA .R."n"("f~length-98":99), .INS;")
  end
  self~emit('CPYBLAP .K.'n'(1:10), "'nm'", " ";'); self~emit('CPYBLAP .OP, "'word("EXFMT DSPWRITE DSPREAD",wordpos(o,"EXFMT WRITE READ"))'", " ";'); self~emit("CALLX .P.MIFILEIO, .IO."n", *;")
  ok=self~fresh("@"); self~emit("CMPNV(B) .S."n", 0 / EQ("ok");"); self~message("RPG1255","The workstation of the file" n "is gone.",0); self~place(ok)
  if o=="WRITE" then return
  /* the command key of the answer: one of KA to KY is on, and all the others are off */
  noKey=self~fresh("@"); self~emit('CPYBREP .INK, "0";'); self~emit("CMPNV(B) .F."n".KEY, 0 / EQ("noKey");"); self~emit("CPYBLA .INK(.F."n'.KEY:1), "1";'); self~place(noKey)
  keys=.array~new; keys~appendAll(f~screens~keys); keys~appendAll(x~keys); done=.set~new
  do k over keys; if k[2]=="00" | done~hasIndex(k[2]) then iterate; done~put(k[2]); self~emit("CPYBLA" self~indicator(k[2])", .R."n"("f~length-99+k[2]":1);"); end
  j=0; do g over x~fields; j=j+1; if pos(g~usage,"IB")=0 then iterate; if g~type=="A" then self~emit("CPYBLA" g~name", .D."nm"."j";"); else self~emit("CPYNV" g~name", .D."nm"."j";"); end
::method screenAreas private               /* the control block, the record with its indicators, the name of the format and a record number, the result */
  expose decls lists
  use arg f
  n=f~name
  if f~declared then return
  do
    f~declared=.true; self~program("MIFILEIO"); self~once(".OP","DCL DD .OP CHAR(10) AUTO;")
    b=toEbcdic(n~left(10)||"*LIBL"~left(10))~c2x||"00000000E2F0000000000000"||d2c(f~length,2)~c2x||d2c(10,2)~c2x||toEbcdic("C")~c2x
    decls~append("DCL DD .F."n "CHAR(64) STAT INIT(X'"||b~left(128,"0")"');"); decls~append("DCL DD .R."n "CHAR("f~length") STAT INIT(X'"copies("F0",f~length)"');"); decls~append("DCL DD .K."n "CHAR(14) STAT;"); decls~append("DCL DD .F."n".KEY BIN(2) DEF(.F."n") POS(49);"); decls~append("DCL DD .N."n "BIN(4) DEF(.K."n") POS(11);")      /* zeros: every numeric field of it holds a number from the start */; decls~append("DCL DD .S."n "BIN(4) STAT;")
    lists~append("DCL OL .IO."n "(.OP, .F."n", .R."n", .K."n", .S."n") ARG;")
    do y over f~screens~formats; j=0; do g over y~fields; j=j+1; decls~append("DCL DD .D."y~name"."j g~declared "DEF(.R."n") POS("||g~from");"); end; end
  end
::method subfileOf private                 /* is this the name of a subfile record of a display file of the program? */
  use arg t
  f=self~screenOf(t); if f==.nil then return .false
  return f~screens~format(t~strip)~kind=="SFL"
/* The records of a subfile are kept by the job: WRITE, CHAIN, UPDATE and READC of the subfile record do not go to the workstation. */
::method subfile private
  expose four
  use arg c
  o=c~op; if o=="DSPWRITE" then o="WRITE"; if o=="UPDATE" then o="UPDAT"; nm=c~two~strip; f=self~screenOf(nm); x=f~screens~format(nm); n=f~name
  rr=f~subfiles[nm]; if rr==.nil then call fault "BAD_DIRECTIVE",o "of the subfile record" nm", and the file" n "does not say where its relative record number is","In RPG IV the keyword SFILE("nm":FIELD) of the file; in RPG III a continuation line of the file with SFILE."
  self~column53(c,""); if c~result\=="" then call fault "BAD_OPERAND",o "of a subfile record takes no result field"
  self~screenAreas(f); self~once(".EOF",'DCL DD .EOF CHAR(1) STAT INIT("0");'); self~once(".FND",'DCL DD .FND CHAR(1) STAT INIT("0");')
  r=self~number(rr,c,"the relative record number of the subfile" nm,.true); if r~decimals>0 then call fault "BAD_OPERAND",rr", the relative record number of" nm", has decimal positions"
  done=self~fresh("@"); if c~lo\=="" then self~set(c~lo,0); op=word("SFLWRITE SFLCHAIN SFLUPDATE SFLREADC",wordpos(o,"WRITE CHAIN UPDAT READC"))
  select
    when o=="WRITE" | o=="UPDAT" then do
      if c~one\=="" | c~hi\=="" then call fault "BAD_OPERAND",o "of a subfile record takes factor 2, and indicators in columns 56 to 59 only"
      if o=="UPDAT" & c~eq\=="" then call fault "BAD_OPERAND","UPDAT of a subfile record takes no indicator in columns 58 and 59"
      j=0; do g over x~fields; j=j+1; if g~type=="A" then self~emit("CPYBLA .D."nm"."j"," g~name";"); else self~emit("CPYNV .D."nm"."j"," g~name";"); end
      self~emit("CPYBLA .R."n"("f~length-98":99), .INS;"); if o=="WRITE" then self~emit("CPYNV .N."n"," r~text";")
    end
    when o=="CHAIN" then do
      if c~eq\=="" then call fault "BAD_OPERAND","CHAIN takes no indicator in columns 58 and 59"; if c~hi=="" & \four then call fault "BAD_OPERAND","CHAIN needs an indicator in columns 54 and 55, for no record"
      if c~one=="" then call fault "BAD_OPERAND","CHAIN of a subfile record needs the relative record number in factor 1"
      v=self~number(c~one,c,"a relative record number in factor 1"); if v~kind=="F" then call fault "BAD_OPERAND","CHAIN with" c~one; self~emit("CPYNV .N."n"," v~text";")
    end
    otherwise
      if c~one\=="" | c~hi\=="" then call fault "BAD_OPERAND","READC takes factor 2, and indicators in columns 56 to 59 only"; if c~eq=="" & \four then call fault "BAD_OPERAND","READC needs an indicator in columns 58 and 59, for no changed record"
  end
  self~emit('CPYBLAP .K.'n'(1:10), "'nm'", " ";'); self~emit('CPYBLAP .OP, "'op'", " ";'); self~emit("CALLX .P.MIFILEIO, .IO."n", *;")
  select
    when o=="WRITE" then do                      /* 13: the subfile is full, RPG's status 00013; 21: the number is there already, status 01021 */
      full=self~fresh("@"); if c~eq\=="" then self~set(c~eq,0); self~emit('CPYBLA .EOF, "0";'); self~emit("CMPNV(B) .S."n", 0 / EQ("done");"); self~emit("CMPNV(B) .S."n", 13 / EQ("full");")
      if c~lo\=="" then do; self~set(c~lo,1); self~emit("B" done";"); end; else self~message("RPG1021","The record" rr "is in the subfile" nm "already.",0)
      self~place(full); self~emit('CPYBLA .EOF, "1";'); if c~eq\=="" then self~set(c~eq,1)      /* IBM: no error; the indicator in 75 and 76, and %EOF, say it */
    end
    when o=="UPDAT" then do
      self~emit("CMPNV(B) .S."n", 0 / EQ("done");")
      if c~lo\=="" then self~set(c~lo,1); else self~message("RPG1221","Update of the subfile record" nm "without a record read before.",0)
    end
    otherwise                                    /* 1: no such record, or no changed record */
      i=c~hi; flag=".FND"; if o=="READC" then do; i=c~eq; flag=".EOF"; end
      if i\=="" then do; self~set(i,0); self~ending(i); end
      self~emit('CPYBLA' flag', "'word("1 0",1+(o=="READC"))'";'); got=self~fresh("@"); self~emit("CMPNV(B) .S."n", 0 / EQ("got");")
      self~emit('CPYBLA' flag', "'word("0 1",1+(o=="READC"))'";'); if i\=="" then self~set(i,1); self~emit("B" done";"); self~place(got)
      j=0; do g over x~fields; j=j+1; if g~type=="A" then self~emit("CPYBLA" g~name", .D."nm"."j";"); else self~emit("CPYNV" g~name", .D."nm"."j";"); end
      if o=="READC" then self~emit("CPYNV" r~text", .N."n";")
  end
  self~place(done)
/* ---- dates ---- */
::method dateLiteral private               /* yyyy-mm-dd, and a day that there is */
  use arg t
  parse var t y "-" m "-" d
  ok=(t~length=10 & y~length=4 & m~length=2 & d~length=2 & y~datatype("W") & m~datatype("W") & d~datatype("W")); if ok then ok=(y>=1 & m>=1 & m<=12 & d>=1)
  if ok then do; last=word("31 28 31 30 31 30 31 31 30 31 30 31",m); if m=2 & (y//4=0 & y//100\=0 | y//400=0) then last=29; ok=(d<=last); end
  if \ok then call fault "BAD_OPERAND","D'"t"' is no date","A date literal is D'yyyy-mm-dd', and the day is one that there is."
  return t
::method dateChars private                 /* a date as its 10 characters */
  use arg v
  t=v[2]; if t~left(1)=='"' then return .array~of("C","",1,10,10,t~substr(2,10))
  if t~right(6)=="(1:10)" then return .array~of("C",t~left(t~length-6),1,10,10,.nil)
  return .array~of("C",t,1,10,10,.nil)
::method dateWork private
  self~once(".DT.S",'DCL DD .DT.S CHAR(10) STAT INIT("0001-01-01");'); self~once(".DT.Y","DCL DD .DT.Y ZND(4,0) DEF(.DT.S) POS(1);"); self~once(".DT.M","DCL DD .DT.M ZND(2,0) DEF(.DT.S) POS(6);"); self~once(".DT.D","DCL DD .DT.D ZND(2,0) DEF(.DT.S) POS(9);")
  do n over .array~of("J","K","A","B","C","E","F","G","L"); self~once(".DT."n,"DCL DD .DT."n "PKD(15,0) STAT INIT(P'0');"); end; self~once(".DT.V","DCL DD .DT.V BIN(4) STAT INIT(0);")
::method dateCall private                  /* one of the routines for dates, which stand once at the end of the program */
  expose dates
  use arg n
  self~dateWork; if \dates~hasIndex(n) then do; dates~put(n); self~once(".R.DT"n,"DCL INSPTR .R.DT"n";"); if n=="CHK" | n=="ADDM" then do; dates~put("LAST"); self~once(".R.DTLAST","DCL INSPTR .R.DTLAST;"); end; end
  self~emit("CALLI .S.DT"n", *, .R.DT"n";")
::method dateTemp private                  /* the date in .DT.S as a value */
  t=self~fresh("C",10); self~emit("CPYBLA" t"(1:10), .DT.S;"); return .array~of("D",t"(1:10)")
::method dateSum private                   /* a date and a duration */
  use arg a,o,b
  if self~xKind(a)=="U" & self~xKind(b)=="D" & o=="+" then do; x=a; a=b; b=x; end
  if self~xKind(a)\=="D" | self~xKind(b)\=="U" then call fault "BAD_OPERAND","the expression adds or subtracts a date and something that is no duration","date + %DAYS(n), date - %MONTHS(n), date + %YEARS(n). %DIFF gives the time between two dates."
  self~dateWork; self~emit("CPYBLA .DT.S," a[2]";"); self~emit("CPYNV .DT.K," b[3]~text";"); if o=="-" then self~emit("NEG(S) .DT.K;")
  select case b[2]
    when "D" then do; self~dateCall("D2J"); self~emit("ADDN(S) .DT.J, .DT.K;"); self~dateCall("J2D"); end
    when "M" then self~dateCall("ADDM")
    otherwise do; self~emit("MULT(S) .DT.K, 12;"); self~dateCall("ADDM"); end
  end
  return self~dateTemp
::method dateUnit private                  /* *DAYS, *MONTHS or *YEARS behind a colon */
  expose tk tp
  use arg name
  self~xNeed(":"); if tp>tk~items then call fault "BAD_OPERAND",name "needs a unit"; w=tk[tp][2]; tp=tp+1
  k=wordpos(w,"*DAYS *D *MONTHS *M *YEARS *Y"); if k=0 then call fault "NOT_MODELLED",name "with the unit" w,"Modelled for dates: *DAYS, *MONTHS, *YEARS."
  return "DDMMYY"~substr(k,1)
::method xDate private                     /* %DATE %DAYS %MONTHS %YEARS %DIFF %SUBDT */
  expose tk tp
  use arg name
  self~xNeed("("); self~dateWork
  select case name
    when "%DAYS","%MONTHS","%YEARS" then do; v=self~xNum(self~xOr); self~xNeed(")"); if v~decimals>0 then call fault "BAD_OPERAND",name "takes a whole number"; return .array~of("U",name~substr(2,1),v); end
    when "%DATE" then do
      if self~xIs(")") then call fault "NOT_MODELLED","%DATE without a value, the date of the system"
      v=self~xOr; if self~xIs(":") then do; tp=tp+1; if tp>tk~items then call fault "BAD_OPERAND","%DATE needs a form behind the colon"; if tk[tp][2]\=="*ISO" then call fault "NOT_MODELLED","%DATE with the form" tk[tp][2],"Modelled: *ISO, yyyy-mm-dd."; tp=tp+1; end; self~xNeed(")")
      if self~xKind(v)=="D" then return v; if self~xKind(v)\=="C" then call fault "NOT_MODELLED","%DATE of a number","Modelled: %DATE of characters in the form yyyy-mm-dd."
      bad=self~fresh("@"); ok=self~fresh("@"); self~emit("CPYBLAP .DT.S," self~xFixed(v)', " ";')                 /* what is no date is status 112 when the program runs, also for a literal */
      if v[4]~datatype("W") then do; if v[4]\=10 then self~message("RPG0112","The characters are no date.",0); end
      else do; self~emit("CMPNV(B)" v[4]", 10 / EQ("ok");"); self~message("RPG0112","The characters are no date.",0); self~place(ok); end
      self~dateCall("CHK"); return self~dateTemp
    end
    when "%SUBDT" then do
      v=self~xOr; u=self~dateUnit(name); self~xNeed(")"); if self~xKind(v)\=="D" then call fault "BAD_OPERAND","%SUBDT takes a date"
      self~emit("CPYBLA .DT.S," v[2]";"); t=self~fresh("N",31,0); self~emit("CPYNV" t", .DT."word("D M Y",pos(u,"DMY"))";"); return .RpgValue~number(t,2+2*(u=="Y"),0)
    end
    otherwise do                               /* %DIFF: whole days, whole months or whole years from the second date to the first */
      a=self~xOr; self~xNeed(":"); b=self~xOr; u=self~dateUnit(name); self~xNeed(")"); if self~xKind(a)\=="D" | self~xKind(b)\=="D" then call fault "NOT_MODELLED","%DIFF of values that are no dates"
      t=self~fresh("N",31,0)
      if u=="D" then do; self~emit("CPYBLA .DT.S," a[2]";"); self~dateCall("D2J"); self~emit("CPYNV .DT.K, .DT.J;"); self~emit("CPYBLA .DT.S," b[2]";"); self~dateCall("D2J"); self~emit("SUBN" t", .DT.K, .DT.J;"); return .RpgValue~number(t,10,0); end
      self~emit("CPYBLA .DT.S," a[2]";"); self~emit("MULT .DT.K, .DT.Y, 12;"); self~emit("ADDN(S) .DT.K, .DT.M;"); self~emit("CPYNV .DT.F, .DT.D;")
      self~emit("CPYBLA .DT.S," b[2]";"); self~emit("MULT .DT.A, .DT.Y, 12;"); self~emit("ADDN(S) .DT.A, .DT.M;"); self~emit("SUBN" t", .DT.K, .DT.A;")
      up=self~fresh("@"); done=self~fresh("@")                 /* a month counts when its day is reached */
      self~emit("CMPNV(B)" t", 0 / EQ("done"), LO("up");"); self~emit("CMPNV(B) .DT.F, .DT.D / NLO("done");"); self~emit("SUBN(S)" t", 1;"); self~emit("B" done";")
      self~place(up); self~emit("CMPNV(B) .DT.F, .DT.D / NHI("done");"); self~emit("ADDN(S)" t", 1;"); self~place(done)
      if u=="Y" then do; self~emit("DIV" t"," t", 12;"); return .RpgValue~number(t,4,0); end; return .RpgValue~number(t,6,0)
    end
  end
::method dateRoutines private               /* day numbers, the last day of a month, and the check of a date */
  expose dates
  if dates~hasIndex("LAST") then do              /* .DT.L: the last day of the month .DT.M in the year .DT.Y */
    self~emit("ENTRY .S.DTLAST INT;"); self~emit("CPYNV .DT.L, 31;"); self~emit("CMPNV(B) .DT.M, 2 / EQ(.@DTFEB);")
    do m over .array~of(4,6,9,11); self~emit("CMPNV(B) .DT.M," m "/ EQ(.@DT30);"); end; self~emit("B .R.DTLAST;")
    self~place(".@DT30"); self~emit("CPYNV .DT.L, 30;"); self~emit("B .R.DTLAST;")
    self~place(".@DTFEB"); self~emit("CPYNV .DT.L, 28;"); self~emit("REM .DT.G, .DT.Y, 4;"); self~emit("CMPNV(B) .DT.G, 0 / NEQ(.@DTLX);"); self~emit("REM .DT.G, .DT.Y, 100;"); self~emit("CMPNV(B) .DT.G, 0 / NEQ(.@DTLEAP);"); self~emit("REM .DT.G, .DT.Y, 400;"); self~emit("CMPNV(B) .DT.G, 0 / NEQ(.@DTLX);")
    self~place(".@DTLEAP"); self~emit("CPYNV .DT.L, 29;"); self~place(".@DTLX"); self~emit("B .R.DTLAST;")
  end
  if dates~hasIndex("CHK") then do               /* .DT.S holds a date, or it is status 112 */
    self~emit("ENTRY .S.DTCHK INT;"); self~emit('CMPBLA(B) .DT.S(5:1), "-" / NEQ(.@DTBAD);'); self~emit('CMPBLA(B) .DT.S(8:1), "-" / NEQ(.@DTBAD);')
    do p over .array~of("1:4","6:2","9:2"); self~emit('VERIFY .DT.V, .DT.S('p'), "0123456789";'); self~emit("CMPNV(B) .DT.V, 0 / NEQ(.@DTBAD);"); end
    self~emit("CMPNV(B) .DT.Y, 1 / LO(.@DTBAD);"); self~emit("CMPNV(B) .DT.M, 1 / LO(.@DTBAD);"); self~emit("CMPNV(B) .DT.M, 12 / HI(.@DTBAD);"); self~emit("CMPNV(B) .DT.D, 1 / LO(.@DTBAD);")
    self~emit("CALLI .S.DTLAST, *, .R.DTLAST;"); self~emit("CMPNV(B) .DT.D, .DT.L / HI(.@DTBAD);"); self~emit("B .R.DTCHK;")
    self~place(".@DTBAD"); self~message("RPG0112","The characters are no date.",0); self~emit("B .R.DTCHK;")
  end
  if dates~hasIndex("D2J") then do               /* .DT.J: the number of the day .DT.S, counted through the centuries */
    self~emit("ENTRY .S.DTD2J INT;"); self~emit("SUBN .DT.A, 14, .DT.M;"); self~emit("DIV .DT.A, .DT.A, 12;"); self~emit("ADDN .DT.B, .DT.Y, 4800;"); self~emit("SUBN(S) .DT.B, .DT.A;")
    self~emit("MULT .DT.C, .DT.A, 12;"); self~emit("ADDN(S) .DT.C, .DT.M;"); self~emit("SUBN(S) .DT.C, 3;")
    self~emit("MULT .DT.E, .DT.C, 153;"); self~emit("ADDN(S) .DT.E, 2;"); self~emit("DIV .DT.E, .DT.E, 5;"); self~emit("ADDN .DT.J, .DT.D, .DT.E;")
    self~emit("MULT .DT.E, .DT.B, 365;"); self~emit("ADDN(S) .DT.J, .DT.E;"); self~emit("DIV .DT.E, .DT.B, 4;"); self~emit("ADDN(S) .DT.J, .DT.E;"); self~emit("DIV .DT.E, .DT.B, 100;"); self~emit("SUBN(S) .DT.J, .DT.E;")
    self~emit("DIV .DT.E, .DT.B, 400;"); self~emit("ADDN(S) .DT.J, .DT.E;"); self~emit("SUBN(S) .DT.J, 32045;"); self~emit("B .R.DTD2J;")
  end
  if dates~hasIndex("J2D") then do               /* .DT.S: the day with the number .DT.J; outside of the years 1 to 9999 it is status 113 */
    self~emit("ENTRY .S.DTJ2D INT;"); self~emit("CMPNV(B) .DT.J, 1721426 / LO(.@DTOUT);"); self~emit("CMPNV(B) .DT.J, 5373484 / NHI(.@DTIN);")
    self~place(".@DTOUT"); self~message("RPG0113","The date is outside of the years 1 to 9999.",0); self~place(".@DTIN")
    self~emit("ADDN .DT.A, .DT.J, 32044;"); self~emit("MULT .DT.B, .DT.A, 4;"); self~emit("ADDN(S) .DT.B, 3;"); self~emit("DIV .DT.B, .DT.B, 146097;")
    self~emit("MULT .DT.C, .DT.B, 146097;"); self~emit("DIV .DT.C, .DT.C, 4;"); self~emit("SUBN .DT.C, .DT.A, .DT.C;")
    self~emit("MULT .DT.E, .DT.C, 4;"); self~emit("ADDN(S) .DT.E, 3;"); self~emit("DIV .DT.E, .DT.E, 1461;")
    self~emit("MULT .DT.F, .DT.E, 1461;"); self~emit("DIV .DT.F, .DT.F, 4;"); self~emit("SUBN .DT.F, .DT.C, .DT.F;")
    self~emit("MULT .DT.G, .DT.F, 5;"); self~emit("ADDN(S) .DT.G, 2;"); self~emit("DIV .DT.G, .DT.G, 153;")
    self~emit("MULT .DT.A, .DT.G, 153;"); self~emit("ADDN(S) .DT.A, 2;"); self~emit("DIV .DT.A, .DT.A, 5;"); self~emit("SUBN .DT.A, .DT.F, .DT.A;"); self~emit("ADDN(S) .DT.A, 1;")
    self~emit("DIV .DT.C, .DT.G, 10;"); self~emit("MULT .DT.F, .DT.C, 12;"); self~emit("ADDN(S) .DT.G, 3;"); self~emit("SUBN(S) .DT.G, .DT.F;")
    self~emit("MULT(S) .DT.B, 100;"); self~emit("ADDN(S) .DT.B, .DT.E;"); self~emit("SUBN(S) .DT.B, 4800;"); self~emit("ADDN(S) .DT.B, .DT.C;")
    self~emit('CPYBLA .DT.S, "0000-00-00";'); self~emit("CPYNV .DT.Y, .DT.B;"); self~emit("CPYNV .DT.M, .DT.G;"); self~emit("CPYNV .DT.D, .DT.A;"); self~emit("B .R.DTJ2D;")
  end
  if dates~hasIndex("ADDM") then do              /* .DT.S and .DT.K months more: the same day, or the last day of the month when the month is shorter */
    self~emit("ENTRY .S.DTADDM INT;"); self~emit("MULT .DT.A, .DT.Y, 12;"); self~emit("ADDN(S) .DT.A, .DT.M;"); self~emit("SUBN(S) .DT.A, 1;"); self~emit("ADDN(S) .DT.A, .DT.K;")
    self~emit("CMPNV(B) .DT.A, 12 / LO(.@DTMOUT);"); self~emit("CMPNV(B) .DT.A, 119999 / NHI(.@DTMIN);")
    self~place(".@DTMOUT"); self~message("RPG0113","The date is outside of the years 1 to 9999.",0); self~place(".@DTMIN")
    self~emit("DIV .DT.B, .DT.A, 12;"); self~emit("MULT .DT.C, .DT.B, 12;"); self~emit("SUBN(S) .DT.A, .DT.C;"); self~emit("ADDN(S) .DT.A, 1;"); self~emit("CPYNV .DT.Y, .DT.B;"); self~emit("CPYNV .DT.M, .DT.A;")
    self~emit("CALLI .S.DTLAST, *, .R.DTLAST;"); self~emit("CMPNV(B) .DT.D, .DT.L / NHI(.@DTMOK);"); self~emit("CPYNV .DT.D, .DT.L;"); self~place(".@DTMOK"); self~emit("B .R.DTADDM;")
  end
/* ---- MONITOR ---- */
::method statusField private
  self~once(".ST","DCL DD .ST BIN(4) STAT INIT(0);"); self~once(".SENT",'DCL DD .SENT CHAR(1) STAT INIT("0");'); self~once(".EP",'DCL DD .EP CHAR(1) STAT INIT("0");'); self~once(".E.ID",'DCL DD .E.ID CHAR(7) STAT INIT("RPG9999");')
  self~once(".X.T","DCL DD .X.T CHAR(304) BDRY(16);"); self~once(".X.I","DCL SPCPTR .X.I INIT(.X.T);"); self~once(".X.N","DCL DD .X.N BIN(4) DEF(.X.T) POS(1) INIT(304);"); self~once(".X.ID","DCL DD .X.ID CHAR(2) DEF(.X.T) POS(9);"); self~once(".X.CV","DCL DD .X.CV CHAR(3) DEF(.X.T) POS(13);")
::method whatFailed private                /* at a branch point: the status of RPG for the exception, and a message number for it */
  self~statusField; mine=self~fresh("@"); done=self~fresh("@")
  self~emit("RETEXCPD .X.I, X'00';"); self~emit('CMPBLA(B) .SENT, "1" / EQ('mine");")
  self~emit('CPYNV .ST, 202;'); self~emit('CPYBLA .E.ID, "RPG0202";'); self~emit("CMPBLA(B) .X.CV, X'000000' / NEQ("done");")       /* an exception of the machine has no compare value; a message of a called program has one */
  self~emit('CPYNV .ST, 9999;'); self~emit('CPYBLA .E.ID, "RPG9999";')
  do x over .array~of("0C0B 102 MCH1211","0C02 907 MCH1202","0C0A 103 MCH1210","0603 121 MCH0603")
    no=self~fresh("@"); self~emit("CMPBLA(B) .X.ID, X'"||x~word(1)"' / NEQ("no");"); self~emit("CPYNV .ST," x~word(2)";"); self~emit('CPYBLA .E.ID, "'||x~word(3)'";'); self~emit("B" done";"); self~place(no)
  end
  self~emit("B" done";"); self~place(mine); self~emit('CPYBLA .SENT, "0";'); self~emit("CPYBLA .E.ID, .M.ID;"); self~place(done)
::method guard private                     /* the monitor that is switched on where the translation stands, or "" */
  expose stack scope guarded
  k=stack~items; do while k>0; f=stack[k]; if f[1]=="MONITOR" then if f[6]["phase"]=1 then return f[6]["name"]; k=k-1; end
  if guarded & scope\=="" then return ".PM."scope
  return ""
::method guardSoft private                 /* where an error goes that comes back from a procedure */
  expose stack scope
  k=stack~items; do while k>0; f=stack[k]; if f[1]=="MONITOR" then if f[6]["phase"]=1 then return f[6]["soft"]; k=k-1; end
  if scope\=="" then return ".X."scope
  return ".@RAISE"
::method leaveGuards private               /* a branch out of MONITOR groups: the monitor that is on goes off, and the one outside of the target goes on */
  expose stack scope guarded
  use arg target,procedure=.false
  on=""; k=stack~items; do while k>target; f=stack[k]; if f[1]=="MONITOR" then if f[6]["phase"]=1 then do; on=f[6]["name"]; leave; end; k=k-1; end
  if on=="" then return
  self~emit("MODEXCPD" on", X'2000', X'01';"); if procedure then return           /* the end of the procedure switches its own off */
  k=target; do while k>0; f=stack[k]; if f[1]=="MONITOR" then if f[6]["phase"]=1 then do; self~emit("MODEXCPD" f[6]["name"]", X'A000', X'01';"); return; end; k=k-1; end
  if target>0 & guarded & scope\=="" then self~emit("MODEXCPD .PM."scope", X'A000', X'01';")
::method monitor private                   /* MONITOR, ON-ERROR, ENDMON */
  expose stack scope guarded guards inSub names line
  use arg c
  o=c~op; if c~conditions\==.nil then call fault "BAD_DIRECTIVE",o "takes no conditioning indicators"
  if o=="MONITOR" then do
    if inSub\=="" then call fault "NOT_MODELLED","MONITOR inside the subroutine" inSub,"Modelled: MONITOR in the main part and in procedures. A subroutine that is called inside a MONITOR group is covered by it."
    outer=self~guard; names=names+1; i=.directory~new; i["name"]=".GM"names; i["hard"]=self~fresh("@"); i["soft"]=self~fresh("@"); i["phase"]=1; i["outer"]=outer; i["outerSoft"]=self~guardSoft; i["clauses"]=0
    guards~append("DCL EXCM" i["name"] "EXCID(H'0000') BP("i["hard"]") SKP;"); self~statusField
    if outer\=="" then self~emit("MODEXCPD" outer", X'2000', X'01';"); self~emit("MODEXCPD" i["name"]", X'A000', X'01';")
    stack~append(.array~of("MONITOR",c~line,self~fresh("@"),"","",i)); return
  end
  if stack~items=0 then call fault "BAD_DIRECTIVE",o "stands in no MONITOR group"; f=stack[stack~items]; if f[1]\=="MONITOR" then do; line=f[2]; call fault "BAD_DIRECTIVE","the" f[1] "group has no END, and" o "follows"; end
  i=f[6]; outer=i["outer"]
  if o=="ON-ERROR" then do
    if i["phase"]=1 then do                      /* the end of what is monitored; behind it the two ways in for an error */
      self~emit("MODEXCPD" i["name"]", X'2000', X'01';"); if outer\=="" then self~emit("MODEXCPD" outer", X'A000', X'01';"); self~emit("B" f[3]";")
      self~place(i["hard"]); self~whatFailed; self~emit("MODEXCPD" i["name"]", X'2000', X'01';")
      self~place(i["soft"]); self~emit('CPYBLA .EP, "0";'); if outer\=="" then self~emit("MODEXCPD" outer", X'A000', X'01';"); i["phase"]=2
    end
    else do; if f[5]=="" then call fault "BAD_DIRECTIVE","an ON-ERROR stands behind the one that takes every error"; self~emit("B" f[3]";"); self~place(f[5]); end
    i["clauses"]=i["clauses"]+1; codes=c~two~translate(" ",":")~space; f[5]=""
    if codes=="" | wordpos("*ALL",codes)>0 then return
    yes=self~fresh("@"); f[5]=self~fresh("@")
    do w over codes~makearray(" ")
      select
        when w=="*PROGRAM" then do; lo=self~fresh("@"); self~emit("CMPNV(B) .ST, 100 / LO("lo");"); self~emit("CMPNV(B) .ST, 999 / NHI("yes");"); self~place(lo); end
        when w=="*FILE" then do; self~emit("CMPNV(B) .ST, 1000 / NLO("yes");"); end
        when w~datatype("W") & w>=0 & w<=9999 then self~emit("CMPNV(B) .ST," w~trunc "/ EQ("yes");")
        otherwise call fault "NOT_MODELLED","ON-ERROR" w,"Modelled: status codes as numbers, *PROGRAM, *FILE, *ALL, or nothing."
      end
    end
    self~emit("B" f[5]";"); self~place(yes); return
  end
  /* ENDMON */
  if i["phase"]=1 then call fault "BAD_DIRECTIVE","the MONITOR group has no ON-ERROR"
  if f[5]\=="" then do                          /* no ON-ERROR took it: the error goes on to what is outside */
    self~emit("B" f[3]";"); self~place(f[5]); to=i["outerSoft"]
    if outer\=="" & outer~left(4)\==".PM." then self~emit("MODEXCPD" outer", X'2000', X'01';")
    if to\==".@RAISE" then self~emit('CPYBLA .EP, "1";'); self~emit("B" to";")
  end
  self~place(f[3]); stack~remove(stack~items)
/* ---- procedures ---- */
::method procedureBegin private             /* a call puts aside what the call before owns, takes its parameters, and gives its own fields their first values */
  expose scope procs guarded guards
  use arg c
  p=procs[c~one~strip]; scope=p~name; n=p~name; deep=self~fresh("@")
  self~place(".E."n); self~emit("ADDN(S) .D."n", 1;"); self~emit("CMPNV(B) .D."n", .DM."n "/ NHI("deep");")
  self~message("ASM0001","The procedure" n "calls itself more times inside each other than is modelled.",0); self~place(deep)
  self~emit("CPYBLA .K."n"(.D."n"), .F."n";"); self~emit("CPYNV .W."n", .TW."n";")
  if guarded then do; guards~append("DCL EXCM .PM."n "EXCID(H'0000') BP(.XH."n") SKP;"); self~emit("MODEXCPD .PM."n", X'A000', X'01';"); end
  do a over p~params; self~copyField(a[1],a[3]); end
  do f over p~locals
    if f~frame=="" then iterate
    if f~type=="N" then do; v=0; if f~value\==.nil then v=f~value; if \v~datatype("N") then call fault "BAD_OPERAND","the first value" v "of" f~name~substr(f~name~pos("..")+2) "is no number"; self~emit("CPYNV" f~name", P'"v~format"';"); end
    else do; if f~value==.nil then self~emit("CPYBREP" f~name', " ";'); else self~emit("CPYBLAP" f~name"," self~first(f)', " ";'); if f~varying then self~emit("CPYNV .V."f~name"," self~firstLength(f)";"); end
  end
::method copyField private                 /* a field into another one of the same kind */
  use arg to,from
  if to~type=="N" then self~emit("CPYNV" to~name"," from~name";"); else self~emit("CPYBLA" to~name"," from~name";")
  if to~varying then self~emit("CPYNV .V."to~name", .V."from~name";")
::method procedureReturn private
  expose scope procs tk tp
  use arg c
  p=procs[scope]
  if c~two\=="" then do
    if p~returns==.nil then call fault "BAD_OPERAND","RETURN with a value in" scope", which returns nothing"
    tk=self~xTokens(c~two); tp=1; v=self~xOr; if tp<=tk~items then call fault "BAD_OPERAND","the expression goes on with '"tk[tp][2]"'"
    self~xStore(p~returns~name,v)
  end
  else if p~returns\==.nil then call fault "BAD_OPERAND","RETURN without a value in" scope", which returns one"
  self~leaveGuards(0,.true); self~emit("B .X."scope";"); p~lastOp="RETRN"
::method procedureEnd private               /* the end: what was passed by reference goes back, what the call before owns comes back, and so does the place of the call */
  expose scope procs guarded note
  use arg c
  if scope=="" then call fault "BAD_DIRECTIVE","END-PROC ends nothing here"
  self~closed; p=procs[scope]; n=scope
  if p~returns\==.nil & p~lastOp\=="RETRN" then call fault "NOT_MODELLED","the procedure" n "can end without RETURN, and it returns a value","Its last statement is RETURN with the value."
  if guarded then do; self~emit("B .X."n";"); self~place(".XH."n); note="0 an error that nothing in" n "took goes to the caller"; self~whatFailed; self~emit('CPYBLA .EP, "1";'); end
  self~place(".X."n); if guarded then self~emit("MODEXCPD .PM."n", X'2000', X'01';"); do a over p~params; if a[2]=="R" then self~copyField(a[3],a[1]); end
  self~emit("CPYNV .TW."n", .W."n";"); self~emit("CPYBLA .F."n", .K."n"(.D."n");"); self~emit("SUBN(S) .D."n", 1;"); self~emit("B .Y."n";"); scope=""
/* A procedure that is not in the source: a prototype with EXTPROC('name').  The host can have it, as it can have a program:
 * machine~environment~programs with knowsProcedure(name) and callProcedure(name, parameters).  The parameters are bytes, as for a program:
 * first the value that comes back, when the prototype has a type; then one for each parameter of the prototype. */
::method external private
  expose free
  use arg w
  if symbol("free")\=="VAR" then return .nil; if free==.nil then return .nil
  return free~externals[w]
::method callExternal private
  expose tk tp lists
  use arg w,x
  given=.array~new
  if self~xIs("(") then do; tp=tp+1; if \self~xIs(")") then do forever; given~append(self~xOr); if self~xIs(":") then do; tp=tp+1; iterate; end; leave; end; self~xNeed(")"); end
  specs=x[3]; if given~items\=specs~items then call fault "BAD_OPERAND","the procedure" w "takes" specs~items "parameter(s), and the call has" given~items
  how="Modelled for a procedure of the host: POINTER VALUE with %ADDR(field); POINTER VALUE OPTIONS(*STRING) with characters; INT(10) or UNS(10) with VALUE or CONST. It returns INT(10), or nothing."
  args=.array~new; r=.nil
  if x[2]\=="" then do; if x[2]\=="INT(10)" then call fault "NOT_MODELLED","the prototype" w "returns" x[2],how; r=self~fresh("B"); self~emit("CPYNV" r", 0;"); args~append(r); end
  do k=1 to specs~items
    s=specs[k]~space(0); v=given[k]; what="parameter" k "of" w
    select
      when s~left(7)=="POINTER" & s~pos("VALUE")>0 then do
        if self~xKind(v)=="A" then args~append(v[2])
        else if s~pos("OPTIONS(*STRING)")>0 then do      /* characters, and X'00' behind them */
          c=self~xChar(v); t=self~fresh("C",c[5]+1); self~emit("CPYBREP" t", X'00';"); self~xCopy(t,1,self~xWhole(c)); args~append(t)
        end
        else call fault "NOT_MODELLED",what "is a pointer, and the call passes no %ADDR(field)",how
      end
      when (s~left(7)=="INT(10)" | s~left(7)=="UNS(10)") & (s~pos("VALUE")>0 | s~pos("CONST")>0) then do; n=self~xNum(v); t=self~fresh("B"); self~emit("CPYNV" t"," n~text";"); args~append(t); end
      otherwise call fault "NOT_MODELLED",what":" specs[k],how
    end
  end
  p=".PX."w; self~once(p,'DCL SYSPTR' p 'INIT("PROC:'||x[1]||'", TYPE(PGM));')
  list="*"; if args~items>0 then do; list=".XA"self~fresh("@")~substr(3); lists~append("DCL OL" list "("args~toString("L",", ")") ARG;"); end
  self~emit("CALLX" p"," list", *;")
  if r==.nil then return .nil; return .RpgValue~number(r,10,0)
::method invoke private                    /* a call of a procedure, in an expression or alone -> what it returns, or .nil */
  expose tk tp procs fields scope guarded
  use arg w
  x=self~external(w); if x\==.nil then return self~callExternal(w,x)
  p=procs[w]; given=.array~new; k=0
  if self~xIs("(") then do
    tp=tp+1
    if \self~xIs(")") then do forever
      k=k+1; if k>p~params~items then call fault "BAD_OPERAND",w "takes" p~params~items "parameter(s), and the call has more"
      a=p~params[k]
      if a[2]=="R" then do                        /* by reference: a field of the same kind; it goes in, and it comes back */
        if tp+1>tk~items then call fault "BAD_OPERAND","the call of" w "does not end"
        if tk[tp][1]\=="I" | (tk[tp+1][2]\==":" & tk[tp+1][2]\==")") then call fault "BAD_OPERAND","the parameter" a[4] "of" w "is passed by reference, and the call gives it something that is no field","VALUE or CONST in the procedure interface take any expression."
        g=fields[tk[tp][2]]; if g==.nil then call fault "UNDEFINED_LABEL",tk[tp][2] "is not defined"; tp=tp+1
        if g~type\==a[1]~type | g~length\=a[1]~length | g~decimals\=a[1]~decimals | g~store\==a[1]~store | g~varying\==a[1]~varying | g~elements>0 | g~type=="D" | g~type=="K" then call fault "BAD_OPERAND","the parameter" a[4] "of" w "is passed by reference, and" g~name "is not of its type and length"
        if g~frame=="" & g~name~pos("..")=0 then if self~reaches(p,g~name) then call fault "NOT_MODELLED",g~name "passed by reference to" w", which uses" g~name "by its name too","A parameter by reference is copied in and copied back here; that is the same as IBM's unless the procedure sees the field by two names."
        given~append(g)
      end
      else given~append(self~xOr)
      if self~xIs(":") then do; tp=tp+1; iterate; end
      leave
    end
    self~xNeed(")")
  end
  if k<p~params~items then call fault "BAD_OPERAND",w "takes" p~params~items "parameter(s), and the call has" k,"Parameters that can be left out are not modelled."
  k=0; do a over p~params; k=k+1; if a[2]=="R" then self~copyField(a[3],given[k]); else self~xStore(a[3]~name,given[k]); end
  m=self~guard; if m\=="" then self~emit("MODEXCPD" m", X'2000', X'01';")          /* the procedure has a monitor of its own */
  site=self~fresh("@"); p~sites~append(site); self~emit("CPYNV .TW."w"," p~sites~items";"); self~emit("B .E."w";"); self~place(site)
  if guarded then do; self~statusField; self~emit('CMPBLA(B) .EP, "1" / EQ('self~guardSoft");"); if m\=="" then self~emit("MODEXCPD" m", X'A000', X'01';"); end
  k=0; do a over p~params; k=k+1; if a[2]=="R" then self~copyField(given[k],a[3]); end
  r=p~returns; if r==.nil then return .nil
  if r~type=="N" then do; t=self~fresh("N",31,r~decimals); self~emit("CPYNV" t"," r~name";"); return .RpgValue~number(t,r~length,r~decimals); end
  t=self~fresh("C",r~length); self~emit("CPYBLA" t"(1:"r~length")," r~name";")
  if r~varying then do; b=self~fresh("B"); self~emit("CPYNV" b", .V."r~name";"); return .array~of("C",t,1,b,r~length,.nil); end
  return .array~of("C",t,1,r~length,r~length,.nil)
::method fieldOf2 private
  expose fields
  use arg n
  return fields[n]
::method reaches private                   /* does this procedure, or one it calls, use this name? */
  expose procs
  use arg p,n,seen=(.set~new)
  if seen~hasIndex(p~name) then return .false; seen~put(p~name)
  if p~words~hasIndex(n) & self~fieldOf2(p~name".."n)==.nil then return .true
  do q over procs~allItems; if p~words~hasIndex(q~name) then if self~reaches(q,n,seen) then return .true; end
  return .false
::method displayExpression private         /* DSPLY in free form: a field or a literal as in the fixed form, or characters that an expression makes */
  use arg c
  t=c~two~strip; plain=(t~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789#$@_*")=0)
  if \plain & t~left(1)=="'" & t~right(1)=="'" then plain=(t~substr(2,t~length-2)~changestr("''","")~pos("'")=0)
  if plain then do; f=self~fieldOf(t); if f\==.nil then if f~varying | f~date then plain=.false; end
  if plain then do; n=c~copy; n~op="DSPLY"; n~one=self~element(t); n~two=""; self~display(n); return; end
  v=self~xValue(t); if self~xKind(v)=="D" then v=self~dateChars(v)
  if self~xKind(v)=="N" | self~xKind(v)=="Z" then call fault "NOT_MODELLED","DSPLY of a number that an expression makes","Show its characters: DSPLY %CHAR(...)."
  v=self~xChar(v); p=self~xPlain(self~xPadded(v)); m=min(52,v[5]); self~messageAreas
  self~emit('CPYBREP .M.TEXT, " ";'); self~emit('CPYBLA .M.TEXT(1:7), "DSPLY";'); self~emit("CPYBLAP .M.TEXT(8:52)," p"(1:"m'), " ";')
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
  line=c~line; v=self~need(c~two,c,"the name of a program"); if v~kind\=="C" then call fault "BAD_OPERAND","CALL" c~two
  if v~constant\==.nil then if v~constant~strip~upper=="GDDM" then do      /* GDDM gets addresses only: one more parameter says what stands behind each */
    if args~items=0 then call fault "BAD_OPERAND","CALL 'GDDM' needs a PARM with the name of the routine","The first PARM: a character field of 8 with a name such as GSLINE."
    t="GDDM1"
    do x over p
      r=self~need(x~result,x,"a result field",.true); f=r~field; if f==.nil then call fault "NOT_MODELLED","CALL 'GDDM' passes" x~result
      if \f~isA(.RpgField) | wordpos(f~type,"N C")=0 | f~varying | f~date then call fault "NOT_MODELLED","CALL 'GDDM' passes" x~result", which is no plain number or character field"
      if f~type=="C" then w="C"f~length; else if pos(f~store,"BI")>0 then w="B"f~size; else w=word("P Z",1+(f~store=="S"))||f~length"."f~decimals
      if r~elements>0 then w=w"*"r~elements; t=t w
    end
    if t~length>256 then call fault "NOT_MODELLED","CALL 'GDDM' with so many parameters"
    decls~append('DCL DD .GD'k' CHAR(256) STAT INIT("'t~left(256)'");'); args~append(".GD"k)
  end
  list="*"; if args~items>0 then do; list=".ARGS"k; lists~append("DCL OL" list "("args~toString("L",", ")") ARG;"); end
  note=c~line c~text~space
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
  self~column53(c,""); if c~hi\=="" & c~lo\=="" then call fault "BAD_OPERAND","LOKUP looks for high or for low, not both"; if c~hi c~lo c~eq="" then call fault "BAD_OPERAND","LOKUP needs a resulting indicator"
  a=self~need(c~one,c,"factor 1"); if a~kind=="F" then call fault "NOT_MODELLED","LOKUP of" c~one; r=self~need(c~two,c,"factor 2"); if r~elements=0 | r~bytes==".INS" then call fault "BAD_OPERAND","LOKUP looks into an array"
  f=r~field; tbl=f~table
  if c~result\=="" then do; g=self~fieldOf(c~result); if \tbl then call fault "BAD_OPERAND","LOKUP has a result field, and" f~name "is no table"; if g==.nil then call fault "UNDEFINED_LABEL",c~result "is not defined"; if \g~table then call fault "BAD_OPERAND","LOKUP:" c~result "is no table"; self~value(c~result); end
  if a~whole then call fault "BAD_OPERAND","LOKUP looks for a whole array"; if a~kind\==r~kind then call fault "BAD_OPERAND","LOKUP looks for" c~one "in" f~name", a number and characters"
  if c~hi c~lo\="" & f~sequence=="" then call fault "BAD_OPERAND","LOKUP for high or low needs an array with A or D in column 45 of its E line"
  if a~kind=="C" & a~length\=f~length then call fault "BAD_OPERAND","LOKUP looks for" a~length "characters, and the elements have" f~length
  i=self~fresh("B"); hit=self~fresh("B"); top=self~fresh("@"); next=self~fresh("@"); equal=self~fresh("@"); near=self~fresh("@"); out=self~fresh("@"); no=self~fresh("@")
  if r~index=="" | tbl then self~emit("CPYNV" i", 1;"); else do; self~emit("CPYNV" i"," r~index";"); end
  self~allOff(c); self~emit("CPYNV" hit", 0;")
  if a~kind=="N" then test="CMPNV(B)" f~name"("i")," a~text "/"; else test="CMPBLAP(B)" f~name"("i")," a~text', " " /'
  self~place(top); if c~eq\=="" then self~emit(test "EQ("equal");")
  if c~hi c~lo\="" then do; high=(c~hi\==""); self~emit(test word("NLO NHI",1+high)"("next");"); self~emit("CPYNV" hit"," i";"); if high=(f~sequence=="A") then self~emit("B" near";"); end
  self~place(next); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," f~elements "/ NHI("top");")
  keep=""; parse value c~two with . "," w; w=w~strip; if w\=="" & \w~datatype("W") then do; w=self~value(w); if w~constant==.nil then keep=w; end; if tbl then keep=.RpgValue~number(".T."f~name,9,0)
  if c~hi c~lo\="" then do; self~emit("CMPNV(B)" hit", 0 / EQ("no");"); self~place(near); self~set(c~hi||c~lo,1); if keep\=="" then self~calculate("CPYNV",keep,hit); self~related(c,f); self~emit("B" out";"); end
  self~place(no); if keep\=="" & \tbl then self~calculate("CPYNV",keep,"1"); self~emit("B" out";")
  if c~eq\=="" then do; self~place(equal); self~set(c~eq,1); if keep\=="" then self~calculate("CPYNV",keep,i); self~related(c,f); end
  self~place(out)
::method related private                   /* the table in the result field of LOKUP stands at the same element */
  use arg c,f
  if f~table & c~result\=="" then self~emit("CPYNV .T."c~result", .T."f~name";")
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
  if t~datatype("W") then return t~trunc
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

::method dateFields private                /* UDATE and its parts lie over the six digits that the machine gives when the program begins */
  expose usesDate lists
  if usesDate then return
  usesDate=.true; self~program("MIFILEIO"); self~once(".OP","DCL DD .OP CHAR(10) AUTO;"); self~once(".UDATEC",'DCL DD .UDATEC CHAR(6) STAT INIT("000000");'); self~once(".UDS","DCL DD .UDS BIN(4) STAT;")
  self~once("UDATE","DCL DD UDATE ZND(6,0) DEF(.UDATEC);"); self~once("UMONTH","DCL DD UMONTH ZND(2,0) DEF(.UDATEC) POS(1);"); self~once("UDAY","DCL DD UDAY ZND(2,0) DEF(.UDATEC) POS(3);"); self~once("UYEAR","DCL DD UYEAR ZND(2,0) DEF(.UDATEC) POS(5);")
  lists~append("DCL OL .UDL (.OP, .UDATEC, .UDATEC, .UDATEC, .UDS) ARG;")
/* ---- files ---- */
::method fileSpec private
  expose files fileOrder formats members primary ends four prefixes free renames
  use arg l
  if l~substr(53,1)~upper=="K" & l~substr(54,6)~strip~upper=="SFILE" & \four then do     /* RPG III: the record number field in 47 to 52, the subfile record in 60 to 67 */
    f=.nil; if fileOrder~items>0 then f=fileOrder[fileOrder~items]; if f==.nil then call fault "BAD_DIRECTIVE","a continuation line before a file"
    self~subfileOf3(f,l~substr(60,8)~strip~upper,l~substr(47,6)~strip~upper); return
  end
  if l~substr(53,1)~upper=="K" | l~substr(7,8)="" then call fault "NOT_MODELLED","a continuation line of a file specification","Modelled: the continuation line with SFILE, for a subfile."
  n=self~nameOk(self~wide(l,7,8,101,10)~strip~upper,8+2*four); if files[n]\==.nil then call fault "LABEL_TWICE","the file" n "is described twice"
  f=.RpgFile~new; f~name=n; f~type=l~substr(15,1)~upper; f~designation=l~substr(16,1)~upper; f~external=(l~substr(19,1)~upper=="E"); dev=l~substr(40,7)~strip~upper; f~device=dev
  if wordpos(dev,"DISK PRINTER WORKSTN")=0 then call fault "NOT_MODELLED","the device" dev "of the file" n,"Modelled: DISK, PRINTER and WORKSTN."
  if dev=="WORKSTN" then do                     /* a display file: its formats and fields are in its DDS, and the screen is not in the program */
    if f~type\=="C" | f~designation\=="F" | \f~external then call fault "NOT_MODELLED","the workstation file" n "as anything but combined (C), full procedural (F) and externally described (E)"
    d=.nil; if members\==.nil then d=members[n]; if d\==.nil then if \d~isA(.DdsDisplay) then d=.nil
    if d==.nil then call fault "UNDEFINED_LABEL","the display file" n "is not here","Put its DDS into this source file, after /* CRTDSPF:" n "*/."
    if symbol("renames")=="VAR" then if renames[n]\==.nil then call fault "NOT_MODELLED","RENAME for the display file" n,"Modelled: RENAME of the record format of a disk file."
    f~screens=d; f~length=d~length+99
    do x over d~formats
      if formats[x~name]\==.nil | files[x~name]\==.nil then call fault "LABEL_TWICE","the record format" x~name "is in the program twice"; formats[x~name]=f
      do y over x~fields; if y~name~length>6+4*four then call fault "NOT_MODELLED","the field" y~name "of" n", whose name is longer than" 6+4*four "characters"; self~define(y~name,word("C N",1+(y~type\=="A")),y~digits,y~decimals); end
    end
    files[n]=f; fileOrder~append(f)
    sfw=l~substr(121); do k=1 to sfw~words; parse value sfw~word(k) with r ":" g; self~subfileOf3(f,r,g); end      /* SFILE(record:field) of RPG IV */
    return
  end
  if l~substr(121)\="" then call fault "BAD_OPERAND","SFILE for" n", which is no WORKSTN file"
  if "IOU"~pos(f~type)=0 then call fault "BAD_OPERAND","the file" n "has '"f~type"' in column 15","I for input, O for output, U for update."
  if \f~external & l~substr(19,1)~upper\=="F" then call fault "BAD_OPERAND","the file" n "has '"l~substr(19,1)"' in column 19","F: this program describes its records; E: its DDS does."
  if l~substr(18,1)\==" " | l~substr(28,1)\==" " | l~substr(39,1)\==" " then call fault "NOT_MODELLED","an entry in column 18, 28 or 39 of the file" n", for sequence, limits or an extension"
  x=l~substr(71,2)~strip~upper; if x=="UC" then f~uc=.true; else if x\=="" then call fault "NOT_MODELLED","the file condition" x "of" n
  f~add=(l~substr(66,1)~upper=="A"); o=l~substr(33,2)~strip~upper
  if \f~external then if symbol("renames")=="VAR" then if renames[n]\==.nil then call fault "BAD_OPERAND","RENAME for the file" n", which this program describes","RENAME renames a record format of an externally described file."
  if dev=="PRINTER" then do
    if f~type\=="O" | f~external | f~designation\==" " then call fault "NOT_MODELLED","the printer file" n "as anything but output that this program describes"
    if wordpos(n,"QPRINT QSYSPRT")=0 then call fault "NOT_MODELLED","the printer file" n,"Modelled: QPRINT and QSYSPRT, which the system has."
    f~length=self~numberIn(l~substr(24,4),"the record length of" n,1,378); if o\=="" then do; if wordpos(o,"OA OB OC OD OE OF OG OV")=0 then call fault "BAD_OPERAND","'"o"' is no overflow indicator"; self~indicator(o); f~overflow=o; end
  end
  else do
    if o\=="" then call fault "BAD_OPERAND","the disk file" n "has an overflow indicator"
    if f~type=="O" then do; if f~designation\==" " then call fault "BAD_OPERAND","the output file" n "has '"f~designation"' in column 16"; end
    else if f~designation=="P" then do; if primary\==.nil then call fault "BAD_DIRECTIVE","there are two primary files"; primary=f; ends=.true; end
    else if f~designation\=="F" then call fault "NOT_MODELLED","the file" n "with '"f~designation"' in column 16","Modelled: P, the primary file, and F, a full procedural file."
    k=l~substr(31,1)~upper
    if f~external then do
      d=.nil; if members\==.nil then d=members[n]; if d\==.nil then if d~isA(.DdsDisplay) then call fault "BAD_OPERAND",n "is a display file, and the program has it on DISK"
      if d==.nil then call fault "UNDEFINED_LABEL","the file" n "is described externally, and its description is not here","Put its DDS into this source file, after /* CRTPF:" n "*/."
      f~length=d~length; f~format=d~format; rn=.nil; if symbol("renames")=="VAR" then rn=renames[n]
      if rn\==.nil then do; if rn[1]\==d~format~upper then call fault "BAD_OPERAND","RENAME of" rn[1]", and the record format of" n "is" d~format; f~format=rn[2]; end
      if formats[f~format]\==.nil | files[f~format]\==.nil | (rn\==.nil & f~format==n) then call fault "LABEL_TWICE","the record format" f~format "is in the program twice"; formats[f~format]=f; x=.RpgRecord~new; x~number=1; f~records~append(x)
      pf=.nil; if symbol("prefixes")=="VAR" then pf=prefixes[n]
      do x over d~fields; y=x~copy; if pf\==.nil then do; if pf[2]>=x~name~length then call fault "BAD_OPERAND","PREFIX takes" pf[2] "characters away from the field" x~name "of" n", which has" x~name~length; y~name=pf[1]||x~name~substr(pf[2]+1); end
        if four & pf\==.nil & y~name~length>10 then do; if y~name~length>14 then do; if free==.nil then call fault "NOT_MODELLED","the field" y~name "of" n "with its prefix, whose name is longer than 14 characters","In fixed form a name has 14 characters here."; y~name=free~shortName(y~name); end; end
        else if y~name~length>6+4*four then call fault "NOT_MODELLED","the field" y~name "of" n", whose name is longer than" 6+4*four "characters"; y~level=0; f~fields~append(y); self~define(y~name,word("C N",1+(x~type\=="A")),x~digits,x~decimals); end
      if k=="K" then do; if d~keys~items=0 then call fault "BAD_OPERAND","the file" n "has K in column 31, and its DDS has no key"; f~keyed=.true; f~keys=d~keys; end; else if k\==" " then call fault "BAD_OPERAND","'"k"' in column 31 of the file" n
    end
    else do
      f~length=self~numberIn(l~substr(24,4),"the record length of" n,1,9999)
      if l~substr(29,2)\="" | l~substr(32,1)\==" " then do
        if l~substr(32,1)~upper\=="I" | k\=="A" & k\=="P" then call fault "NOT_MODELLED","the file" n "with '"k"' in column 31 and '"l~substr(32,1)"' in column 32","A key: its length in 29 and 30, A or P in 31, I in 32, its place in 35 to 38."
        x=.DdsField~new; x~name="*KEY"; x~type=k; kl=self~numberIn(l~substr(29,2),"the key length of" n,1,99); x~digits=kl; if k=="P" then x~digits=2*kl-1; x~decimals=0; x~from=self~numberIn(l~substr(35,4),"the place of the key of" n,1,f~length); f~keyed=.true; f~keys=.array~of(x)
      end
      else if k\==" " then call fault "NOT_MODELLED","the file" n "with '"k"' in column 31"
    end
  end
  files[n]=f; fileOrder~append(f)
::method inputRecord private               /* a record type of a file: its indicator, and the codes that tell it from the others */
  expose files formats
  use arg l,n
  f=files[n]; if f\==.nil then do; if f~external then call fault "BAD_OPERAND","the file" n "is described externally: name its record format," f~format; end; else f=formats[n]
  if f~device\=="DISK" | f~type=="O" then call fault "BAD_OPERAND","input specifications for the output file" f~name
  i=l~substr(19,2)~strip~upper; if i\=="" then self~indicator(i)
  if f~external then do; if f~hasRecord then call fault "LABEL_TWICE","the record format" n "has its input specifications twice"; f~hasRecord=.true; if l~substr(21,21)\="" then call fault "BAD_OPERAND","record identification codes for a record that DDS describes"; f~records[1]~indicator=i; return f; end
  r=.RpgRecord~new; r~number=f~records~items+1; r~indicator=i; f~records~append(r); g=self~codes(l,f); if g~items>0 then r~groups~append(g)
  return f
::method inputCodes private                /* AND and OR lines of record identification codes */
  use arg f,l,w
  if f~external | f~records~items=0 then call fault "BAD_DIRECTIVE",w~strip "belongs to no record type"
  r=f~records[f~records~items]; g=self~codes(l,f); if g~items=0 | r~groups~items=0 then call fault "BAD_DIRECTIVE",w~strip "needs record identification codes, here and on the line before"
  if l~substr(19,2)\="" then call fault "NOT_MODELLED","an indicator of its own on an OR line"
  if w=="AND" then r~groups[r~groups~items]~appendAll(g); else r~groups~append(g)
::method codes private                     /* columns 21 to 41: three times place, N, C Z or D, character */
  use arg l,f
  g=.array~new
  do k=21 to 35 by 7
    if l~substr(k,7)="" then iterate; p=self~numberIn(l~substr(k,4),"the place of a record identification code",1,f~length); t=l~substr(k+5,1)~upper; n=l~substr(k+4,1)~upper
    if "CZD"~pos(t)=0 | t==" " then call fault "BAD_OPERAND","'"t"' in column" k+5,"C the character, Z its zone, D its digit."; if t=="Z" & l~substr(k+6,1)==" " then call fault "NOT_MODELLED","a zone test with a blank as the character","IBM treats the blank in a special way that is not settled here."; if n\==" " & n\=="N" then call fault "BAD_OPERAND","'"n"' in column" k+4
    g~append(.array~of(p,n=="N",t,l~substr(k+6,1)))
  end
  return g
::method identify private                  /* which record type was read: its number, and its indicator on; none of them is RPG's status 1011 */
  use arg f,c,done
  n=f~name; if f~records~items=0 then return
  self~once(".T."n,"DCL DD .T."n "BIN(2) STAT;")
  if c==.nil then do r over f~records; if r~indicator\=="" then self~set(r~indicator,0); end   /* the cycle begins with them off; a READ in the calculations sets one on and turns none off (PUB400, OpenRPG test441) */
  out=self~fresh("@"); open=.false
  do r over f~records
    next=self~fresh("@"); yes=self~fresh("@")
    do j=1 to r~groups~items
      away=next; if j<r~groups~items then away=self~fresh("@")
      do x over r~groups[j]
        b=".R."n"("||x[1]":1)"; how=word("NEQ EQ",1+x[2])
        if x[3]=="C" then self~emit("CMPBLA(B)" b"," self~quoted(x[4]) "/" how"("away");")
        else do
          t=self~fresh("C",1); h=toEbcdic(x[4])~c2x; self~emit("AND" t"(1:1)," b", X'"word("F0 0F",1+(x[3]=="D"))"';"); v=word(h~left(1)"0" "0"h~right(1),1+(x[3]=="D"))
          if x[3]=="Z" & (x[4]=="&" | x[4]=="-") then do   /* IBM's two special cases: & is also the zone of A to I, - also the zone of J to R */
            also=word("C0 D0",1+(x[4]=="-"))
            if x[2] then do; self~emit("CMPBLA(B)" t"(1:1), X'"v"' / EQ("away");"); self~emit("CMPBLA(B)" t"(1:1), X'"also"' / EQ("away");"); end
            else do; ok=self~fresh("@"); self~emit("CMPBLA(B)" t"(1:1), X'"v"' / EQ("ok");"); self~emit("CMPBLA(B)" t"(1:1), X'"also"' / NEQ("away");"); self~place(ok); end
          end
          else self~emit("CMPBLA(B)" t"(1:1), X'"v"' /" how"("away");")
        end
      end
      if j<r~groups~items then do; self~emit("B" yes";"); self~place(away); end
    end
    self~place(yes); self~emit("CPYNV .T."n"," r~number";"); if r~indicator\=="" then self~set(r~indicator,1)
    if r~groups~items=0 then do; open=.true; leave; end
    self~emit("B" out";"); self~place(next)
  end
  if \open then do
    if c\==.nil then if c~lo\=="" then do; self~set(c~lo,1); self~emit("B" done";"); self~place(out); return; end
    self~message("RPG1011","A record of the file" n "is of no type that the program describes.",0)
  end
  self~place(out)
::method inputField private
  use arg f,l
  if l~substr(61,4)\="" then call fault "NOT_MODELLED","matching fields or field record relations in columns 61 to 64"
  n=self~wide(l,53,6,111)~strip~upper; lv=l~substr(59,2)~strip~upper; x=.nil
  if f~external then do
    e=l~substr(21,10)~strip~upper; if e\=="" & e\==n then call fault "NOT_MODELLED","a field that gets another name:" e "as" n
    do y over f~fields; if y~name==n then x=y; end; if x==.nil then call fault "UNDEFINED_LABEL",n "is no field of the file" f~name
  end
  else do
    self~nameOk(n); s=l~substr(43,1)~upper; q=l~substr(52,1)~strip; a=self~numberIn(l~substr(44,4),"the first place of" n,1,f~length); b=self~numberIn(l~substr(48,4),"the last place of" n,a,f~length); size=b-a+1
    x=.DdsField~new; x~name=n; x~from=a; x~decimals=0
    if q=="" then do; if s\==" " then call fault "BAD_OPERAND",n "is" s "and has no decimal positions in column 52"; if size>256 then call fault "NOT_MODELLED","the field" n "of" size "characters"; x~type="A"; x~digits=size; end
    else do
      self~numberIn(q,"the decimal positions of" n,0,9); x~decimals=q~trunc
      select case s
        when " " then do; x~type="S"; x~digits=size; end
        when "P" then do; x~type="P"; x~digits=2*size-1; end
        when "B" then do; if size\=2 & size\=4 | q>0 then call fault "NOT_MODELLED","the binary field" n "of" size "bytes with" q "decimal positions"; x~type="B"; x~digits=word("4 9",size/2); end
        otherwise call fault "NOT_MODELLED","the format" s "of" n
      end
      if x~digits>30 | q>x~digits then call fault "BAD_OPERAND",n "has" x~digits "digits and" q "decimal positions"
    end
    do y over f~fields; if y~name==n & y~record=f~records~items then call fault "LABEL_TWICE","the field" n "is in the record twice"; end
    x~record=f~records~items; f~fields~append(x); self~define(n,word("C N",1+(x~type\=="A")),x~digits,x~decimals)
  end
  if lv\=="" then do; if lv~length\=2 | lv~left(1)\=="L" | pos(lv~right(1),"123456789")=0 then call fault "BAD_OPERAND","'"lv"' in columns 59 and 60","L1 to L9."; if f~designation\=="P" then call fault "BAD_OPERAND","a control level for" n", and" f~name "is not the primary file"; x~level=lv~right(1); self~indicator(lv); end
  i=.array~of(l~substr(65,2)~strip~upper,l~substr(67,2)~strip~upper,l~substr(69,2)~strip~upper); if x~type=="A" & i[1] i[2]\="" then call fault "BAD_OPERAND",n "is characters: it has an indicator for blank only, in columns 69 and 70"
  do y over i; if y\=="" then self~indicator(y); end; x~plus=i[1]; x~minus=i[2]; x~zero=i[3]
::method outputSpec private
  expose files formats outputs lastOut line
  use arg l
  g=.array~new; do k=23 to 29 by 3; x=l~substr(k,3)~upper; if x="" then iterate; if x~left(1)\==" " & x~left(1)\=="N" then call fault "BAD_OPERAND","'"||x"' is no indicator"; g~append(.array~of("I",x~left(1)=="N",x~substr(2)~strip)); end
  w=l~substr(14,3)~upper
  if l~substr(7,7)="" & (w=="AND" | w=="OR ") then do
    if lastOut==.nil then call fault "BAD_DIRECTIVE",w~strip "belongs to no record"; if lastOut~fields~items>0 then call fault "BAD_DIRECTIVE",w~strip "stands behind the fields of its record"
    if g~items=0 then call fault "BAD_DIRECTIVE",w~strip "needs indicators"; if w=="AND" then lastOut~conditions[lastOut~conditions~items]~appendAll(g); else lastOut~conditions~append(g); return
  end
  n=self~wide(l,7,8,101,10)~strip~upper; t=l~substr(15,1)~upper
  if n\=="" | t\==" " then do
    if n=="" then do; if lastOut==.nil then call fault "BAD_OPERAND","the first output record names no file"; f=lastOut~file; end
    else do; f=files[n]; if f\==.nil then do; if f~external then call fault "BAD_OPERAND","the file" n "is described externally: name its record format," f~format; end; else f=formats[n]; if f==.nil then call fault "UNDEFINED_LABEL",n "is no file of this program"; end
    if "HDTE"~pos(t)=0 | t==" " then call fault "BAD_OPERAND","'"t"' in column 15","H or D at detail time, T at total time, E for EXCPT."
    r=.RpgOutput~new; r~file=f; r~type=t; r~line=line; r~conditions=.array~of(g); r~name=self~wide(l,32,6,111)~strip~upper; r~text=("O" n t l~substr(16,16)~space r~name)~space
    if r~name\=="" & t\=="E" then call fault "BAD_OPERAND","a name in columns 32 to 37 is for records of the type E"
    x=l~substr(16,3)~upper
    if f~device=="PRINTER" then do
      if x~left(1)\==" " then call fault "NOT_MODELLED","'"||x~left(1)"' in column 16 of a printer record","Fetch overflow is not modelled: there are no pages."
      if x~substr(2)~verify(" 0123")>0 then call fault "BAD_OPERAND","the spacing '"||x~substr(2)"' in columns 17 and 18"
      if l~substr(19,4)~verify(" 0123456789")>0 then call fault "BAD_OPERAND","the skipping '"l~substr(19,4)"' in columns 19 to 22"
      r~before=x~substr(2,1)~translate("0"," "); r~after=x~substr(3,1)~translate("0"," "); if x~substr(2)="" & l~substr(19,4)="" then r~after=1; r~skipBefore=word(l~substr(19,2) 0,1)~trunc; r~skipAfter=word(l~substr(21,2) 0,1)~trunc
    end
    else do
      if f~type=="I" & \f~add then call fault "BAD_OPERAND","output to the input file" f~name
      if x=="ADD" then do; if f~type\=="O" & \f~add then call fault "BAD_OPERAND","ADD for the file" f~name", which has no A in column 66"; r~add=.true; end
      else if x="" then r~add=(f~type=="O"); else call fault "NOT_MODELLED","'"||x~strip"' in columns 16 to 18 of a disk record","Modelled: ADD, and blank for an update."
      if \r~add & f~type\=="U" then call fault "BAD_OPERAND","a record of" f~name "without ADD; the file is not for update"
    end
    outputs~append(r); lastOut=r; return
  end
  if lastOut==.nil then call fault "BAD_DIRECTIVE","a field stands before the first record"
  if l~substr(7,16)\="" then call fault "BAD_DIRECTIVE","columns 7 to 22 of a field line are not blank"
  o=.RpgOutField~new; o~conditions=g; o~name=self~wide(l,32,6,111)~strip~upper; o~code=l~substr(38,1)~upper~strip; o~blankAfter=(l~substr(39,1)~upper=="B"); o~end=l~substr(40,4)~strip; o~format=l~substr(44,1)~upper~strip; o~line=line; k=self~wide(l,45,26,131,40)~strip
  if l~substr(39,1)\==" " & \o~blankAfter then call fault "BAD_OPERAND","'"l~substr(39,1)"' in column 39","B clears the field afterwards."
  if o~end\=="" then self~numberIn(o~end,"the end position",1,9999)
  if k\=="" then do
    if k~left(1)\=="'" | k~right(1)\=="'" | k~length<2 then call fault "BAD_OPERAND","the constant" k "has no quotes around it"
    if o~name\=="" then call fault "NOT_MODELLED","an edit word, or * or $ with an edit code","Modelled: the edit codes 1 to 4, A to D, J to M, Y and Z."
    o~constant=k~substr(2,k~length-2)~changestr("''","'"); if o~code\=="" | o~blankAfter | o~format\=="" then call fault "BAD_OPERAND","a constant takes no edit code, B or format"
  end
  else if o~name=="" then call fault "BAD_OPERAND","an output field has neither a name nor a constant"
  if o~name=="PAGE" then self~define("PAGE","N",4,0)
  lastOut~fields~append(o)
::method fileAreas private                 /* the storage that the data management needs for a file */
  expose decls lists
  use arg f
  n=f~name; if f~declared then return; f~declared=.true; self~program("MIFILEIO"); self~once(".OP","DCL DD .OP CHAR(10) AUTO;")
  kl=4; if f~keyed then do; kl=0; do k over f~keys; kl=kl+k~bytes; end; end
  b=toEbcdic(n~left(10)||"*LIBL"~left(10))~c2x||"00000000E2F0000000000000"||d2c(f~length,2)~c2x||d2c(kl,2)~c2x||toEbcdic(f~type)~c2x||"0000000000000000"||word("40 D2",1+f~keyed)"0001003C0042F000000000F00001"
  decls~append("DCL DD .F."n "CHAR(64) STAT INIT(X'"||b~left(128,"0")"');"); decls~append("DCL DD .F."n".USED BIN(2) DEF(.F."n") POS(31);"); decls~append("DCL DD .F."n".BEFORE BIN(2) DEF(.F."n") POS(38);"); decls~append("DCL DD .F."n".AFTER BIN(2) DEF(.F."n") POS(40);"); decls~append("DCL DD .F."n".SKB BIN(2) DEF(.F."n") POS(54);"); decls~append("DCL DD .F."n".SKA BIN(2) DEF(.F."n") POS(56);"); decls~append("DCL DD .F."n".OVF CHAR(1) DEF(.F."n") POS(53);")
  decls~append("DCL DD .R."n "CHAR("f~length") STAT;"); decls~append("DCL DD .K."n "CHAR("kl") STAT;"); if \f~keyed then decls~append("DCL DD .K."n".N BIN(4) DEF(.K."n");"); decls~append("DCL DD .S."n "BIN(4) STAT;")
  lists~append("DCL OL .IO."n "(.OP, .F."n", .R."n", .K."n", .S."n") ARG;")
  if f~device=="PRINTER" then return
  decls~append("DCL DD .W."n "CHAR("f~length") STAT;"); lists~append("DCL OL .IW."n "(.OP, .F."n", .W."n", .K."n", .S."n") ARG;")
  j=0; do x over f~fields; j=j+1; decls~append("DCL DD .I."n"."j x~declared "DEF(.R."n") POS("||x~from");"); decls~append("DCL DD .O."n"."j x~declared "DEF(.W."n") POS("||x~from");"); end
::method unlocked private                  /* the name of a read for the data management: with N behind it when the operation has the extender N (dev55) */
  use arg c,op
  if c~noLock then if wordpos(op,"READ READE READP READPE CHAIN READEK READPEK")>0 then return op"N"
  return op
::method io private                        /* one call of the data management; write: with the new record */
  use arg f,op,write=.false
  self~fileAreas(f); self~emit('CPYBLAP .OP, "'op'", " ";'); self~emit("CALLX .P.MIFILEIO," word(".IO. .IW.",1+write)||f~name", *;")
::method checked private                   /* what went wrong in the data management is an error of RPG: an indicator, or a message with the number of RPG's status */
  use arg f,c,done,possible
  n=f~name; ok=self~fresh("@")
  if c\==.nil then if c~errExt then do          /* the extender E: %ERROR and %STATUS are set to "no error" by the operation, and to the error if there is one */
    c~errUsed=.true; self~statusField; self~once(".ERR",'DCL DD .ERR CHAR(1) STAT INIT("0");'); self~emit('CPYBLA .ERR, "0";'); self~emit("CPYNV .ST, 0;")
    self~emit("CMPNV(B) .S."n", 10 / LO("ok");"); self~emit('CPYBLA .ERR, "1";'); if c~lo\=="" then self~set(c~lo,1)
    do s over (possible "16")~makearray(" ")
      next=self~fresh("@"); self~emit("CMPNV(B) .S."n"," s "/ NEQ("next");"); self~emit("CPYNV .ST," word("1218 1021 1211 1221 1216",wordpos(s,"16 11 12 13 15"))";"); self~emit("B" done";"); self~place(next)
    end
    self~emit("CPYNV .ST, 1299;"); self~emit("B" done";"); self~place(ok); return
  end
  self~emit("CMPNV(B) .S."n", 10 / LO("ok");")
  if c\==.nil then if c~lo\=="" then do; self~set(c~lo,1); self~emit("B" done";"); self~place(ok); return; end
  if wordpos("16",possible)=0 then possible=possible "16"      /* another job holds the record: RPG's status 01218.  Only a host with more jobs gives it */
  do s over possible~makearray(" ")
    next=self~fresh("@"); self~emit("CMPNV(B) .S."n"," s "/ NEQ("next");")
    select case s
      when 16 then self~message("RPG1218","The record of the file" n "is held by another job.",0)
      when 11 then self~message("RPG1021","A record with this key is in the file" n "already.",0)
      when 12 then self~message("RPG1211","The file" n "is not open.",0)
      when 13 then self~message("RPG1221","Update or delete in the file" n "without a record read before.",0)
      otherwise self~message("RPG1216","The file" n "does not open: its records are not as long as the program says.",0)
    end
    self~place(next)
  end
  self~place(ok)
::method moveIn private                    /* the record that was read -> the fields of its type, and their indicators */
  use arg f
  n=f~name; many=(f~records~items>1); out=self~fresh("@")
  do r over f~records
    next=self~fresh("@"); if many then self~emit("CMPNV(B) .T."n"," r~number "/ NEQ("next");")
    j=0
    do x over f~fields
      j=j+1; if x~record\=r~number then iterate
      self~emit(word("CPYBLA CPYNV",1+(x~type\=="A")) x~name", .I."n"."j";")
      if x~type=="A" then do; if x~zero\=="" then self~emit("CMPBLAP(I)" x~name', " ", " " / EQ('self~indicator(x~zero)");"); end
      else do; t=""; if x~plus\=="" then t=t", HI("self~indicator(x~plus)")"; if x~minus\=="" then t=t", LO("self~indicator(x~minus)")"; if x~zero\=="" then t=t", EQ("self~indicator(x~zero)")"; if t\=="" then self~emit("CMPNV(I)" x~name", 0 /" t~substr(3)";"); end
    end
    if many then do; self~emit("B" out";"); self~place(next); end
  end
  self~place(out)
::method moveOut private                   /* the fields of the program -> the record that was read, or a new one */
  use arg f,new
  n=f~name; if new then self~emit("CPYBREP .W."n', " ";'); j=0; do x over f~fields; j=j+1; self~emit(word("CPYBLA CPYNV",1+(x~type\=="A")) word(".I. .O.",1+new)||n"."j"," x~name";"); end
::method key private                       /* factor 1 -> the key as the file has it, or a record number */
  expose klists
  use arg f,t,c
  self~fileAreas(f); n=f~name
  if \f~keyed then do; v=self~number(t,c,"a record number in factor 1"); if v~kind=="F" then call fault "BAD_OPERAND",c~op "with" t; self~emit("CPYNV .K."n".N," v~text";"); return; end
  names=klists[t]; if names==.nil then names=.array~of(t); if names[1]~left(6)=="=%KDS " then names=self~keysOfStructure(names[1]); if names~items>f~keys~items then call fault "BAD_OPERAND","the key has" names~items "fields, and the file" n "has" f~keys~items
  at=1
  do j=1 to names~items
    k=f~keys[j]; o=".K."n"."j; self~once(o,"DCL DD" o k~declared "DEF(.K."n") POS("at");"); at=at+k~bytes
    if names[j]~left(1)=="=" then do              /* an expression: its value goes into the key field as an assignment puts it there */
      x=self~xValue(names[j]~substr(2)); what="part" j "of the key," names[j]~substr(2)~strip","
      if k~type=="A" then do; if self~xKind(x)\=="C" then call fault "BAD_OPERAND",what "is no characters, and the key field is characters"; self~emit("CPYBLAP" o"," self~xFixed(self~xPadded(x))', " ";'); end
      else do; if self~xKind(x)\=="N" & self~xKind(x)\=="Z" then call fault "BAD_OPERAND",what "is no number, and the key field is a number"; self~emit("CPYNV" o"," self~xNum(x)~text";"); end
      iterate
    end
    v=self~need(names[j],c,"a key in factor 1")
    if v~whole then call fault "BAD_OPERAND","the key" names[j] "is a whole array"
    if k~type=="A" then do; if v~kind=="N" then call fault "BAD_OPERAND","the key" names[j] "is a number, and the key field is characters"; if v~kind=="F" then self~emit("CPYBREP" o"," self~pattern(v)";"); else self~emit("CPYBLAP" o"," v~text', " ";'); end
    else do
      if v~kind=="C" then call fault "BAD_OPERAND","the key" names[j] "is characters, and the key field is a number"
      if v~kind=="F" then do; if v~name=="*ZERO" then self~emit("CPYNV" o", 0;"); else if v~name=="*HIVAL" | v~name=="*LOVAL" then self~emit("CPYNV" o"," self~nines(v,.RpgValue~number("",k~digits,k~decimals))";"); else call fault "BAD_OPERAND","the key" names[j]; end
      else self~emit("CPYNV" o"," v~text";")
    end
  end
  self~emit("CPYNV .F."n".USED," names~items";")
::method keysOfStructure private           /* %KDS: the subfields of a data structure, in the order of their declaration, as the parts of a key */
  expose order
  use arg t
  ds=t~word(2); many=t~word(3); d=self~fieldOf(ds); if d==.nil then call fault "UNDEFINED_LABEL","%KDS:" ds "is not defined"
  if d~type\=="D" then call fault "BAD_OPERAND","%KDS:" ds "is no data structure"
  if d~occurs>0 | d~template then call fault "NOT_MODELLED","%KDS of" ds", which has occurrences or is a template"
  subs=.array~new; do g over order; if g~owner==d then subs~append(g); end
  if subs~items=0 then call fault "BAD_OPERAND","%KDS:" ds "has no subfields"
  if many=="" then many=subs~items; if many>subs~items then call fault "BAD_OPERAND","%KDS takes" many "keys, and" ds "has" subs~items "subfields"
  names=.array~new; free=1
  do j=1 to many
    g=subs[j]; if g~type=="D" | g~elements>0 then call fault "NOT_MODELLED","%KDS:" g~name "is a structure or an array"
    if g~from<free then call fault "NOT_MODELLED","%KDS:" g~name "stands over a subfield before it","Modelled: subfields one behind the other."
    free=g~from+g~size; names~append(g~name)
  end
  return names
::method subfileOf3 private                /* a subfile record of a workstation file, and the field with its relative record number */
  use arg f,r,g
  if f~device\=="WORKSTN" then call fault "BAD_OPERAND","SFILE for" f~name", which is no WORKSTN file"
  x=f~screens~format(r); if x==.nil then call fault "UNDEFINED_LABEL","SFILE:" r "is no record format of the display file" f~name
  if x~kind\=="SFL" then call fault "BAD_OPERAND","SFILE:" r "of" f~name "is no subfile record","A subfile record has the keyword SFL in its DDS."
  if g=="" then call fault "BAD_OPERAND","SFILE for" r "names no field for the relative record number"
  if f~subfiles[r]\==.nil then call fault "LABEL_TWICE","SFILE names the subfile record" r "twice"
  f~subfiles[r]=g
::method fileOf private
  expose files formats
  use arg c,t=(c~two)
  if t~words>1 then call fault "BAD_OPERAND",c~op "has '"t~space"' in factor 2, columns 33 to 42: the name of a file, and something behind it","Factor 2 takes one name. Resulting indicators stand in columns 54 to 59."
  f=files[t]; if f==.nil then f=formats[t]; if f==.nil then call fault "UNDEFINED_LABEL",c~op":" t "is no file of this program"
  if f~device\=="DISK" then call fault "BAD_OPERAND",c~op "works on a disk file, and" t "is a printer file"
  return f
/* An operation that takes no result field and no resulting indicators has none.  What stands in their columns is refused: passed over,
 * it would be an indicator that the writer counts on and that nothing ever sets. */
::method unused private
  use arg c
  o=c~op; e=o~right(2); compares=(wordpos(e,"EQ NE GT LT GE LE")>0 & wordpos(o~left(o~length-2),"IF DOW DOU WH AND OR")>0)
  if \compares & wordpos(o,"IF DOW DOU WHEN ELSEIF SELEC OTHER ELSE END ENDIF ENDDO ENDSL ENDCS ENDFOR ITER LEAVE LEAVESR EXSR BEGSR ENDSR GOTO TAG SETON SETOF COMP MONITOR ON-ERROR ENDMON")=0 then return
  r=c~result~strip; l=(c~length c~decimals)~strip; i=(c~hi c~lo c~eq)~space
  tests="An indicator is tested as *IN and its number: *IN90 in factor 1 of a comparison, or in an expression."
  if r\=="" then call fault "BAD_OPERAND",o "has '"r"' in the result field, columns 43 to 48, and takes nothing there",tests
  if l\=="" then call fault "BAD_OPERAND",o "has '"l"' in the columns of the length and the decimal positions, columns 49 to 52, and takes nothing there",tests
  if i\=="" & wordpos(o,"SETON SETOF COMP")=0 then call fault "BAD_OPERAND",o "has '"i"' in the columns of the resulting indicators, columns 54 to 59, and sets none",tests
/* An operation on a file takes no result field here.  Something there is most often an indicator in the wrong columns: without this
 * refusal the program would be made, and a loop that waits for the end of the file would never end. */
::method noResult private
  use arg c
  r=c~result~strip; l=(c~length c~decimals)~strip
  if r\=="" then do
    if r~words>1 & r~word(r~words)~length<=2 then r=r~word(r~words)          /* a name, and behind it what was meant as an indicator */
    if r~length<=2 then call fault "BAD_OPERAND",c~op "has '"r"' in the result field, columns 43 to 48, and takes nothing there","Resulting indicators stand in columns 54 to 59. In free form and in ILE RPG no indicator is needed: %EOF and %FOUND say what happened."
    if wordpos(c~op,"READ READE READP CHAIN")>0 then call fault "NOT_MODELLED",c~op "into the data structure" r", which stands in the result field","Modelled:" c~op "into the fields of the record."
    call fault "BAD_OPERAND",c~op "has '"r"' in the result field, columns 43 to 48, and takes nothing there"
  end
  if l\=="" then call fault "BAD_OPERAND",c~op "has '"l"' in the columns of the length and the decimal positions, columns 49 to 52, and has no result field","Resulting indicators stand in columns 54 to 59."
::method procedural private
  use arg c
  self~noResult(c); self~column53(c,""); f=self~fileOf(c); if f~type=="O" | f~designation\=="F" then call fault "BAD_OPERAND",c~op "on" f~name", which is no full procedural file for input or update","F in column 16."
  return f
::method readFile private
  expose four
  use arg c
  f=self~procedural(c); n=f~name; same=""       /* same: READE and READPE with no search argument, or *KEY (dev66) */
  /* RPG III needs the indicator for the end of the file.  ILE RPG can go without: %EOF says it */
  if c~hi\=="" then call fault "BAD_OPERAND",c~op "takes no indicator in columns 54 and 55; the one for the end of the file stands in 58 and 59"
  if c~eq=="" & \four then call fault "BAD_OPERAND",c~op "needs an indicator in columns 58 and 59, for the end of the file"
  if c~op=="READE" | c~op=="REDPE" then do; if \f~keyed then call fault "BAD_OPERAND",c~op "on" n", which is not read by key"; if c~one=="" | c~one=="*KEY" then same="K"; else self~key(f,c~one,c); end; else if c~one\=="" then call fault "BAD_OPERAND",c~op "takes no factor 1"
  done=self~fresh("@"); if c~lo\=="" then self~set(c~lo,0); self~io(f,self~unlocked(c,c~op~changestr("REDPE","READPE")||same)); self~checked(f,c,done,"12"); self~ending(c~eq)
  if c~eq\=="" then self~emit("CMPNV(I) .S."n", 1 / EQ("self~indicator(c~eq)");"); if four then self~answered(".EOF",n,1)
  self~emit("CMPNV(B) .S."n", 0 / NEQ("done");"); self~identify(f,c,done); self~moveIn(f); self~place(done)
::method answered private                  /* ILE RPG: %EOF and %FOUND of the last operation, and of this file */
  use arg flag,n,status,how="EQ"
  self~once(flag,'DCL DD' flag 'CHAR(1) STAT INIT("0");'); self~once(flag"."n,'DCL DD' flag"."n 'CHAR(1) STAT INIT("0");')
  self~emit("CMPNV(I) .S."n"," status "/" how"("flag");"); self~emit("CPYBLA" flag"."n"," flag";")
::method chain private
  expose four
  use arg c
  f=self~procedural(c); n=f~name
  if c~eq\=="" then call fault "BAD_OPERAND","CHAIN takes no indicator in columns 58 and 59; the one for no record stands in 54 and 55"
  if c~hi=="" & \four then call fault "BAD_OPERAND","CHAIN needs an indicator in columns 54 and 55, for no record"; if c~one=="" then call fault "BAD_OPERAND","CHAIN needs a key or a record number in factor 1"
  done=self~fresh("@"); if c~lo\=="" then self~set(c~lo,0); self~key(f,c~one,c); self~io(f,self~unlocked(c,"CHAIN")); self~checked(f,c,done,"12"); self~ending(c~hi)
  if c~hi\=="" then self~emit("CMPNV(I) .S."n", 1 / EQ("self~indicator(c~hi)");"); if four then self~answered(".FND",n,0); self~emit("CMPNV(B) .S."n", 0 / NEQ("done");"); self~identify(f,c,done); self~moveIn(f); self~place(done)
::method position private                  /* SETLL and SETGT */
  expose four
  use arg c
  f=self~procedural(c); n=f~name; if \f~keyed then call fault "BAD_OPERAND",c~op "on" n", which is not read by key"; if c~one=="" then call fault "BAD_OPERAND",c~op "needs a key in factor 1"
  if c~op=="SETGT" & c~eq\=="" then call fault "BAD_OPERAND","SETGT takes no indicator in columns 58 and 59"
  done=self~fresh("@"); do i over .array~of(c~hi,c~lo,c~eq); self~set(i,0); end
  k=wordpos(c~one,"*LOVAL *HIVAL *START *END"); if k>2 then do; if \four then call fault "NOT_MODELLED",c~op c~one "in RPG III","*START and *END are of ILE RPG. In RPG III: *LOVAL and *HIVAL."; k=k-2; end      /* the beginning and the end of the file */
  if k>0 then do; self~io(f,word("START END",k)); self~checked(f,c,done,"12"); self~place(done); return; end
  self~key(f,c~one,c); self~io(f,self~unlocked(c,c~op)); self~checked(f,c,done,"12")
  if four then do; self~answered(".FND",n,1,"NEQ"); self~answered(".EQU",n,2); end      /* %FOUND: a record is there at or behind the key; %EQUAL: one with this key */
  if c~hi\=="" then self~emit("CMPNV(I) .S."n", 1 / EQ("self~indicator(c~hi)");"); if c~eq\=="" then self~emit("CMPNV(I) .S."n", 2 / EQ("self~indicator(c~eq)");"); self~place(done)
::method formatName private                /* the record format of a file that DDS describes */
  expose formats
  use arg f
  do n over formats~allIndexes; if formats[n]==f then return n; end
  return "its record format"
::method writeFile private                 /* WRITE and UPDAT, with the record format of a file that DDS describes */
  expose four files formats
  use arg c
  self~column53(c,""); if c~hi c~eq\="" then call fault "BAD_OPERAND",c~op "has an indicator in columns 56 and 57 only"; if c~one c~result\="" then call fault "BAD_OPERAND",c~op "takes factor 2 only"
  f=self~fileOf(c); n=f~name; if \f~external then call fault "NOT_MODELLED",c~op "for" n", whose records this program describes","Describe the record in output specifications of the type E, and write it with EXCPT."
  if four & files[c~two]\==.nil & formats[c~two]==.nil then call fault "BAD_OPERAND",c~op n": for a file that is described outside of the program" c~op "takes the name of the record format," self~formatName(f)", not the name of the file","IBM, ILE RPG Reference, UPDATE and WRITE: a record format name is required with an externally described file."
  done=self~fresh("@"); if c~lo\=="" then self~set(c~lo,0)
  if c~op=="WRITE" then do; if f~type\=="O" & \f~add then call fault "BAD_OPERAND","WRITE to" n", which has no A in column 66"; self~moveOut(f,.true); self~io(f,"WRITE",.true); self~checked(f,c,done,"11 12"); end
  else do; if f~type\=="U" then call fault "BAD_OPERAND","UPDAT of" n", which is not a file for update"; self~moveOut(f,.false); self~io(f,"UPDATE"); self~checked(f,c,done,"11 12 13"); end
  self~place(done)
::method deleteRecord private
  expose four
  use arg c
  self~noResult(c); self~column53(c,""); f=self~fileOf(c); n=f~name; if f~type\=="U" then call fault "BAD_OPERAND","DELET from" n", which is not a file for update"; if c~eq\=="" then call fault "BAD_OPERAND","DELET takes no indicator in columns 58 and 59"
  done=self~fresh("@"); if c~lo\=="" then self~set(c~lo,0)
  if c~one\=="" then do
    if c~hi=="" & \four then call fault "BAD_OPERAND","DELET with a key needs an indicator in columns 54 and 55, for no record"
    self~key(f,c~one,c); self~io(f,"CHAIN"); self~checked(f,c,done,"12"); if c~hi\=="" then self~emit("CMPNV(I) .S."n", 1 / EQ("self~indicator(c~hi)");"); if four then self~answered(".FND",n,0); self~emit("CMPNV(B) .S."n", 0 / NEQ("done");")
  end
  else if c~hi\=="" then call fault "BAD_OPERAND","DELET without a key takes no indicator in columns 54 and 55"
  self~io(f,"DELETE"); self~checked(f,c,done,"12 13"); self~place(done)
::method openClose private
  expose files
  use arg c
  self~noResult(c); self~column53(c,""); if c~hi c~eq\="" then call fault "BAD_OPERAND",c~op "has an indicator in columns 56 and 57 only"
  f=files[c~two]; if f==.nil then call fault "UNDEFINED_LABEL",c~op":" c~two "is no file of this program"; if f~device\=="DISK" then call fault "NOT_MODELLED",c~op "of a printer file"
  done=self~fresh("@"); if c~lo\=="" then self~set(c~lo,0); self~io(f,c~op); self~checked(f,c,done,"15"); self~place(done)
/* ---- output ---- */
::method output private                    /* the records of some types, each under its conditions -> how many there were */
  expose outputs line note numbered
  use arg types,name="",over=.false
  was=line; count=0
  do r over outputs
    if types~pos(r~type)=0 then iterate; if r~type=="E" & r~name\==name then iterate
    count=count+1; line=r~line; do k over numbered~allIndexes; if k~left(1)=="n" then numbered[k]=0; end
    g=.array~new; any=.false                   /* a line under an overflow indicator belongs to overflow time, and to no other */
    do x over r~conditions; if x~items=0 then iterate; any=.true; ov=.false; do y over x; if \y[2] & wordpos(y[3],"OA OB OC OD OE OF OG OV")>0 then ov=.true; end; if r~type=="E" | ov=over then g~append(x); end
    if r~type\=="E" then if g~items=0 & (over | any) then do; count=count-1; iterate; end
    note=r~line r~text; f=r~file; n=f~name; self~fileAreas(f); skip=self~fresh("@"); if g~items>0 then self~unless(g,skip)
    printer=(f~device=="PRINTER"); new=(\printer & r~add); buffer=word(".R. .W.",1+new)||n; last=0
    if printer | new then self~emit("CPYBREP" buffer', " ";')
    do o over r~fields; if o~name=="PAGE" then do; if o~conditions~items>0 then call fault "NOT_MODELLED","PAGE under an indicator"; self~emit("ADDN(S) PAGE, 1;"); leave; end; end
    if new & f~external then do; j=0; do x over f~fields; j=j+1; if x~type\=="A" then self~emit("CPYNV .O."n"."j", 0;"); end; end
    do o over r~fields
      line=o~line; no=""; if o~conditions~items>0 then do; no=self~fresh("@"); self~unless(.array~of(o~conditions),no); end
      if o~name=="*ALL" then do; if \f~external | o~end\=="" | o~code\=="" then call fault "BAD_OPERAND","*ALL is for a record that DDS describes, and stands alone"; j=0; do x over f~fields; j=j+1; self~emit(word("CPYBLA CPYNV",1+(x~type\=="A")) word(".I. .O.",1+new)||n"."j"," x~name";"); end; self~place(no); iterate; end
      v=.nil
      if f~external then do
        k=0; j=0; do x over f~fields; j=j+1; if x~name==o~name then k=j; end; if k=0 then call fault "UNDEFINED_LABEL",o~name "is no field of the record" f~format
        if o~constant\==.nil | o~end\=="" | o~code\=="" | o~format\=="" then call fault "BAD_OPERAND","a field of a record that DDS describes is given by its name alone"
        x=f~fields[k]; self~emit(word("CPYBLA CPYNV",1+(x~type\=="A")) word(".I. .O.",1+new)||n"."k"," x~name";"); v=self~value(o~name)
      end
      else do
        t=""; y=.nil
        if o~constant\==.nil then do; t=self~quoted(o~constant); w=o~constant~length; end
        else do
          v=self~need(o~name,o,"a field"); if v~kind=="F" | v~whole then call fault "BAD_OPERAND","the output of" o~name
          if v~kind=="C" then do; if o~code\=="" | o~format\=="" then call fault "BAD_OPERAND",o~name "is characters, and has an edit code or a format"; t=v~text; w=v~length; end
          else if printer then do; if o~format\=="" then call fault "BAD_OPERAND","a format in column 44 for a printed field"; if o~code=="" then do; t=self~image2(v); w=v~digits; end; else do; e=self~edited(v,o~code); t=e[1]; w=e[2]; end; end
          else do                              /* a number in a disk record: zoned, with P packed, with B binary */
            if o~code\=="" then call fault "BAD_OPERAND","an edit code for a field of a disk record"
            y=.DdsField~new; y~type=word("S P B",1+pos(o~format,"PB")); y~digits=v~digits; y~decimals=v~decimals; if y~type=="B" & (v~digits>9 | v~decimals>0) then call fault "NOT_MODELLED","the binary output of" o~name; w=y~bytes
          end
        end
        e=o~end; if e=="" then e=last+w; from=e-w+1; last=e
        if from<1 | e>f~length then call fault "DOES_NOT_FIT","the field" o~name o~constant~string~changestr("The NIL object","") "takes the places" from "to" e", and the record has" f~length
        if y\==.nil then do; a=".V."n"."r~line"."from; self~once(a,"DCL DD" a y~declared "DEF("buffer") POS("from");"); self~emit("CPYNV" a"," v~text";"); end
        else self~emit("CPYBLA" buffer"("from":"w")," t";")
      end
      if o~blankAfter then do; if v==.nil then call fault "BAD_OPERAND","B in column 39 for a constant"; if v~constant\==.nil then call fault "BAD_OPERAND","B in column 39 for" o~name", which is a constant"; if v~kind=="N" then self~emit("CPYNV" v~text", 0;"); else self~emit("CPYBREP" v~text', " ";'); end
      self~place(no)
    end
    line=r~line
    if printer then do; self~emit("CPYNV .F."n".BEFORE," r~before";"); self~emit("CPYNV .F."n".AFTER," r~after";"); self~emit("CPYNV .F."n".SKB," r~skipBefore";"); self~emit("CPYNV .F."n".SKA," r~skipAfter";"); self~io(f,"PRINT")
      if f~overflow\=="" then do; same=self~fresh("@"); self~emit("CMPBLA(B) .F."n'.OVF, "1" / NEQ('same");"); self~emit("CPYBLA" self~indicator(f~overflow)', "1";'); self~emit("CPYBLA .F."n'.OVF, "0";'); self~place(same); end
    end
    else if new then do; self~io(f,"WRITE",.true); self~checked(f,.nil,"","11 12"); end
    else do; self~io(f,"UPDATE"); self~checked(f,.nil,"","11 12 13"); end
    self~place(skip)
  end
  line=was; return count
::method edited private                    /* a number through an edit code -> its characters, and how many they are */
  use arg v,code
  k="1234ABCDJKLMYZ"~pos(code); if k=0 then call fault "NOT_MODELLED","the edit code" code,"Modelled: 1 to 4, A to D, J to M, Y and Z."
  d=v~digits; q=v~decimals; z=self~image2(v,.true); if z~left(1)=='"' | z~left(2)=="X'" then do; y=self~fresh("C",d); self~emit("CPYBLA" y"(1:"d")," z";"); z=y; end
  commas=(k<=12 & (k-1)//4<2); zeros=(k<=12 & (k-1)//2=0); sign=""; if k>=5 & k<=8 then sign="CR"; if k>=9 & k<=12 then sign="-"
  t=""; runs=.array~new; limit=0
  select
    when code=="Y" then do; if q\=0 | d\=6 & d\=8 then call fault "NOT_MODELLED","the edit code Y for a number of" d "digits with" q "decimal positions","Modelled: 6 or 8 digits."; t="  /  /"copies(" ",d-4); runs=.array~of("1 1 2","4 3 2","7 5" d-4); end
    when code=="Z" then do; t=copies(" ",d); runs~append("1 1" d); limit=d; end
    otherwise do
      i=1; ip=d-q
      do while i<=ip; g=(ip-i)//3+1; if \commas then g=ip-i+1; runs~append(t~length+1 i g); t=t||copies(" ",g); i=i+g; if i<=ip then t=t","; end
      limit=t~length; if q>0 then do; limit=t~length+1; t=t"."; runs~append(t~length+1 ip+1 q); t=t||copies(" ",q); end
    end
  end
  w=t~length; s=sign~length; r=self~fresh("C",w+s); self~emit("CPYBLA" r"(1:"w")," self~quoted(t)";")
  do x over runs; parse var x p i n; self~emit("CPYBLA" r"("p":"n")," z"("i":"n");"); end
  out=self~fresh("@")
  if code=="Y" then do; self~emit("CMPBLA(B)" r'(1:1), "0" / NEQ('out");"); self~emit("CPYBLA" r'(1:1), " ";'); self~place(out); return .array~of(r"(1:"w")",w); end
  if s>0 then self~emit("CPYBREP" r"("w+1":"s'), " ";')
  if \zeros then do; nz=self~fresh("@"); self~emit("CMPNV(B)" v~text", 0 / NEQ("nz");"); self~emit("CPYBREP" r"(1:"w'), " ";'); self~emit("B" out";"); self~place(nz); end
  if limit>1 then do                           /* blanks up to the first digit that counts, and not beyond the decimal point or the last digit */
    p=self~fresh("B"); some=self~fresh("@"); none=self~fresh("@")
    self~emit("VERIFY" p"," r"(1:"w'), "0,";'); self~emit("CMPNV(B)" p", 0 / NEQ("some");"); self~emit("CPYNV" p"," limit";"); self~place(some); self~emit("SUBN(S)" p", 1;"); self~emit("CMPNV(B)" p", 1 / LO("none");"); self~emit("CPYBREP" r"(1:"p'), " ";'); self~place(none)
  end
  if s>0 then do; plus=self~fresh("@"); self~emit("CMPNV(B)" v~text", 0 / NLO("plus");"); self~emit("CPYBLA" r"("w+1":"s")," self~quoted(sign)";"); self~place(plus); end
  self~place(out); return .array~of(r"(1:"w+s")",w+s)

/* ---- LIKEDS: a structure, or a subfield, that is laid out like another structure ---- */
::method patternOf private                 /* the structure that LIKEDS names */
  use arg t,nm
  t=t~strip~upper; g=self~fieldOf(t); if g==.nil then call fault "UNDEFINED_LABEL","LIKEDS("t") for" nm":" t "is not defined","The pattern stands before the structure that is like it."
  if g~type\=="D" then call fault "BAD_OPERAND","LIKEDS("t") for" nm":" t "is no data structure"
  if g~occurs>0 then call fault "NOT_MODELLED","LIKEDS("t") for" nm":" t "has occurrences"
  return g
::method alike private                     /* the subfields of a pattern, once more: under another name, moved by so many places */
  expose order
  use arg like,ds,prefix,shift,values,times=0
  subs=.array~new; do g over order; if g~owner==like then subs~append(g); end
  at=shift
  do g over subs
    nm=prefix||g~name~substr(like~prefix~length+1)
    e=g~elements; from=g~from+shift
    if times>0 then do                  /* in an array of structures the subfields stand column by column */
      if e>0 then call fault "NOT_MODELLED","an array of data structures with the array" nm "in it"
      e=times; from=g~from+(g~from-1)*(times-1)
    end
    f=self~define(nm,g~type,g~length,g~decimals,e); f~store=g~store; f~owner=ds; f~from=from; f~date=g~date
    if values then f~value=g~value; else if ds~all then do; if e>0 then f~value=.array~new; else f~value=word("BLANK 0",1+(g~type=="N")); end
    if ds~length<f~from+f~size*max(1,f~elements)-1 then ds~length=f~from+f~size*max(1,f~elements)-1
  end
/* ---- RPG IV: its specifications ---- */
/* Fixed form: D NAME PI with the parameters behind it, for the program itself, becomes the entry parameter list that RPG III writes:
 * *ENTRY PLIST and one PARM for each.  A line that is put in carries the number of the line it came from. */
::method entryInterface private
  expose name line
  use arg lines,first
  out=.array~new; k=0; inProc=.false; pi=.false
  do l over lines
    k=k+1; line=first-1+k; t=l~substr(6,1)~upper; note=(l~substr(7,1)=="*" | l~substr(7,1)=="/" | l="")
    if l~left(2)=="**" then do; do j=k to lines~items; out~append(lines[j]); end; leave; end
    if pi & \note then do
      if t=="D" & l~substr(24,2)="" & l~substr(7,15)\="" then do
        nm=l~substr(7,15)~strip; if nm~right(3)=="..." then call fault "NOT_MODELLED","a name that goes on in the next line"
        out~append(l~overlay("S",24)); out~append("~"right(k,5,"0")"C"copies(" ",19)"PARM"~left(24)nm); iterate
      end
      pi=.false
    end
    if t=="P" & \note then inProc=(l~substr(24,1)~upper=="B")
    if t=="D" & \note & \inProc & l~substr(24,2)~upper=="PI" then do
      nm=l~substr(7,15)~strip~upper
      if nm\=="" & nm\==name~upper then call fault "NOT_MODELLED","the procedure interface" nm "in the program" name,"Modelled: PI without a name or with the name" name", the parameters of the program itself."
      if l~substr(26,18)\="" then call fault "NOT_MODELLED","a program that returns a value"
      if l~substr(44)\="" & l~substr(44)~space(0)~upper\=="EXTPGM('"name~upper"')" then call fault "NOT_MODELLED","the keywords" l~substr(44)~strip "of PI","Modelled: EXTPGM('"name~upper"')."
      out~append("     C     *ENTRY        PLIST"); pi=.true; iterate
    end
    out~append(l)
  end
  return out
::method specs4 private                    /* the columns of ILE RPG: H, D and C; what a specification means is the same as in RPG III from there on */
  expose line data waiting four lastOut procs nomain
  use arg lines,first
  ops=.array~new; n=first-1; raw=.false; conditions=.nil; level=""; waiting=.array~new; ds=.nil; free=1; last=.nil; cur=.nil; qualifier=""; proc=.nil; sealed=.false; dsa=.directory~new; dimmed=0; opaque=.directory~new
  names="COMMIT COMIT BITOFF BITOF CHECKR CHEKR DEFINE DEFN DELETE DELET EXCEPT EXCPT LOOKUP LOKUP OCCUR OCUR RETURN RETRN SELECT SELEC SETOFF SETOF UPDATE UPDAT UNLOCK UNLCK READPE REDPE"
  do l over lines
    n=n+1; line=n; long=.false; made=.false
    if raw then do; if l~left(2)=="**" then data~append(.array~new); else data[data~items]~append(l); iterate; end
    /* a line from the reader of the free form carries its own line number; one with ^ is a statement turned into a specification and can be long */
    if \raw & (l~left(1)=="~" | l~left(1)=="^") then if l~substr(2,5)~datatype("W") then do
      made=.true; long=(l~left(1)=="^"); n=first-1+l~substr(2,5); line=n; l="     "l~substr(7)
      if long & l~substr(6,1)=="!" then do; parse value l~substr(7) with code "|" message "|" hint; call fault code,message,hint; end
    end
    if l="" then iterate
    if l~left(2)=="**" then do; raw=.true; data~append(.array~new); iterate; end
    if l~pos("09"x)>0 then call fault "BAD_DIRECTIVE","there is a tabulator in this line","RPG goes by columns; only blanks fill them."
    if l~substr(7,1)=="*" then iterate
    if l~length>80 & \long then call fault "BAD_DIRECTIVE","this line has" l~length "characters; a record of the source has 80"
    t=l~substr(6,1)~upper
    if l~substr(7,1)=="/" then do; w=l~substr(8)~word(1)~upper; if wordpos(w,"TITLE EJECT SPACE")>0 then iterate; call fault "NOT_MODELLED","the compiler directive /"w,"Modelled: /FREE and /END-FREE, /TITLE, /EJECT, /SPACE. Copy members and conditions are not."; end
    select case t
      when "H" then do w over self~keywords(l~substr(7)); if w[1]=="DATFMT" then do; if wordpos(w[2]~strip~upper,"*ISO *ISO-")=0 then call fault "NOT_MODELLED","DATFMT("w[2]~strip") of the control specification","Modelled: dates in the form of *ISO, yyyy-mm-dd."; iterate; end; if w[1]=="NOMAIN" then do; if w[2]\=="" then call fault "BAD_OPERAND","NOMAIN takes no value"; nomain=n; iterate; end; if wordpos(w[1],"DFTACTGRP ACTGRP DEBUG OPTION COPYRIGHT DATEDIT DECEDIT INDENT ALTSEQ")=0 then call fault "NOT_MODELLED","the keyword" w[1] "of the control specification"; if w[1]=="DECEDIT" | w[1]=="DATEDIT" | w[1]=="ALTSEQ" then call fault "NOT_MODELLED","the keyword" w[1]; end
      when "D" then do
        if l~substr(7,15)~strip~right(3)=="..." then call fault "NOT_MODELLED","a name that goes on in the next line"
        nm=l~substr(7,15)~strip~upper; dt=l~substr(24,2)~strip~upper; from=l~substr(26,7)~strip; to=l~substr(33,7)~strip; ty=l~substr(40,1)~upper; q=l~substr(41,2)~strip; kw=.array~new; if dt\=="C" | l~substr(44)~strip~upper~left(6)=="CONST(" then kw=self~keywords(l~substr(44))
        if l~substr(22,1)\==" " then call fault "NOT_MODELLED","a definition that is described outside of the program (E in column 22)"; if l~substr(23,1)\==" " then call fault "NOT_MODELLED","a data structure with" l~substr(23,1) "in column 23"
        k=.directory~new; do w over kw; k[w[1]]=w[2]; end
        do w over kw; if wordpos(w[1],"INZ DIM LIKE CTDATA PERRCD ASCEND DESCEND CONST OCCURS OVERLAY VARYING QUALIFIED VALUE STATIC DATFMT TEMPLATE LIKEDS")=0 then call fault "NOT_MODELLED","the keyword" w[1] "of a definition","Modelled: INZ DIM LIKE CTDATA PERRCD ASCEND DESCEND CONST OCCURS OVERLAY VARYING QUALIFIED TEMPLATE LIKEDS, and VALUE, CONST and STATIC in a procedure."; end
        if k["TEMPLATE"]\==.nil & dt\=="DS" then call fault "NOT_MODELLED","TEMPLATE for" nm", which is no data structure","Modelled: a data structure with TEMPLATE, as the pattern for LIKEDS."
        if k["LIKEDS"]\==.nil & dt\=="DS" & dt\=="" then call fault "NOT_MODELLED","LIKEDS for" nm", which is no data structure and no subfield","Modelled: a data structure like another one, and a subfield like one. A parameter like one is not."
        if dt=="PA" | dt=="PV" then do                    /* a parameter of a procedure, or what the procedure returns */
          if proc==.nil | \long then call fault "NOT_MODELLED","the definition" dt "of" nm,"Procedures are modelled in free form: DCL-PROC, DCL-PI."
          do w over kw; if wordpos(w[1],"VALUE CONST VARYING")=0 then call fault "NOT_MODELLED","the keyword" w[1] "for" nm "in the procedure" proc~name,"Modelled: VALUE, CONST, and neither of them: by reference."; end
          if ty=="N" & to=="" then to=1; x=self~kind4(nm,ty,q,"P"); self~numberIn(to,"the length of" nm,1,word("30 32767",1+(x[1]=="C"))); if x[2]=="I" then self~integer(nm,to)
          if dt=="PV" then do; if proc~returns\==.nil | proc~params~items>0 then call fault "BAD_DIRECTIVE","the procedure" proc~name "has two procedure interfaces"; g=self~define(proc~name"..@RV",x[1],to,word(q 0,1)); g~store=x[2]; g~varying=(k["VARYING"]\==.nil); proc~returns=g; iterate; end
          self~nameOk(nm); g=self~define(proc~name".."nm,x[1],to,word(q 0,1)); g~store=x[2]; g~varying=(k["VARYING"]\==.nil); g~frame=proc~name
          t=self~define(proc~name"..@T"proc~params~items+1,x[1],to,word(q 0,1)); t~store=x[2]; t~varying=g~varying
          mode="R"; if k["VALUE"]\==.nil then mode="V"; if k["CONST"]\==.nil then mode="C"; proc~params~append(.array~of(g,mode,t,nm)); iterate
        end
        if k["VALUE"]\==.nil | k["STATIC"]\==.nil then do; if proc==.nil then call fault "BAD_OPERAND","the keyword" word("VALUE STATIC",1+(k["STATIC"]\==.nil)) "for" nm", outside of a procedure"; if k["VALUE"]\==.nil then call fault "BAD_OPERAND","VALUE for" nm", which is no parameter"; if dt\=="S" then call fault "NOT_MODELLED","STATIC for" nm", which does not stand alone"; end
        if proc\==.nil then do                           /* the names of a procedure are its own */
          if dt\=="S" & dt\=="C" then call fault "NOT_MODELLED","a data structure in a procedure:" nm,"Modelled in a procedure: fields that stand alone, and constants."
          if k["DIM"]\==.nil | k["LIKE"]\==.nil | k["CTDATA"]\==.nil then call fault "NOT_MODELLED","DIM, LIKE or CTDATA for" nm "in a procedure"
          self~nameOk(nm); short=nm; nm=proc~name".."nm
        end
        if k["QUALIFIED"]\==.nil then do; if dt\=="DS" | nm=="" then call fault "BAD_OPERAND","QUALIFIED belongs to a data structure with a name"; if k["OCCURS"]\==.nil then call fault "NOT_MODELLED","QUALIFIED together with OCCURS"; end
        if k["VARYING"]\==.nil then do; if wordpos(dt,"S PA PV")=0 & \(dt=="" & ds\==.nil) then call fault "NOT_MODELLED","VARYING for" nm", which does not stand alone","Modelled: a field of varying length that stands alone (S), or a subfield with its length."; if k["CTDATA"]\==.nil | k["LIKE"]\==.nil then call fault "NOT_MODELLED","VARYING for" nm "together with CTDATA or LIKE"; if k["DIM"]\==.nil & dt\=="S" then call fault "NOT_MODELLED","VARYING for the array" nm", which is a parameter","Modelled: an array of characters of varying length that stands alone, outside of a procedure."; if k["VARYING"]~strip\=="" then call fault "NOT_MODELLED","VARYING("k["VARYING"]~strip") for" nm; if ty\==" " & ty\=="A" then call fault "BAD_OPERAND","VARYING for" nm", which is not characters"; end
        if q\=="" then self~numberIn(q,"the decimal positions of" nm,0,30)
        select case dt
          when "C" then do; ds=.nil; v=l~substr(44)~strip; if k["CONST"]\==.nil then v=k["CONST"]; if v=="" | v~right(1)=="+" | v~right(1)=="-" & v~left(1)=="'" then call fault "NOT_MODELLED","a constant without a value in its line, or one that goes on"; self~constant(nm,v); end
          when "S" then do
            ds=.nil; if proc==.nil then self~nameOk(nm)
            if k["LIKE"]\==.nil then do; if k~items>1 then call fault "NOT_MODELLED","LIKE together with other keywords"; c=.RpgOperation~new; c~line=n; c~op="DEFN"; c~one="*LIKE"; c~two=k["LIKE"]~strip~upper; c~result=nm; c~length=to; c~text="D" nm "LIKE"; ops~append(c); iterate; end
            if ty=="D" then do                     /* a date: 10 characters in the form of *ISO */
              do w over kw; if wordpos(w[1],"INZ DATFMT STATIC")=0 then call fault "NOT_MODELLED","the keyword" w[1] "for the date" nm; end
              if k["DATFMT"]\==.nil then if wordpos(k["DATFMT"]~strip~upper,"*ISO *ISO-")=0 then call fault "NOT_MODELLED","DATFMT("k["DATFMT"]~strip") for" nm,"Modelled: dates in the form of *ISO, yyyy-mm-dd."
              f=self~define(nm,"C",10,0); f~store=""; f~date=.true; f~value="'0001-01-01'"; if proc\==.nil then do; if k["STATIC"]==.nil then f~frame=proc~name; proc~locals~append(f); end
              if k["INZ"]\==.nil then do; v=k["INZ"]~strip~upper; if v\=="" then do; if v~left(2)\=="D'" | v~right(1)\=="'" then call fault "NOT_MODELLED","INZ("v") for the date" nm,"Modelled: INZ(D'yyyy-mm-dd')."; f~value="'"self~dateLiteral(v~substr(3,v~length-3))"'"; end; end
              iterate
            end
            if ty=="N" & to=="" then to=1; x=self~kind4(nm,ty,q,"P"); self~numberIn(to,"the length of" nm,1,word("30 32767",1+(x[1]=="C"))); if x[2]=="I" then self~integer(nm,to)
            e=0; if k["DIM"]\==.nil then e=self~numberIn(k["DIM"],"the number of elements of" nm,1,9999)
            if e>0 & nm~left(3)=="TAB" then do; if proc\==.nil then call fault "BAD_OPERAND","the table" nm "in a procedure","A table cannot be defined in a subprocedure: its name begins with TAB."; if nm~length>10 then call fault "BAD_OPERAND","the table name" nm", which has more than 10 characters"; end
            f=self~define(nm,x[1],to,word(q 0,1),e); f~table=(e>0 & nm~left(3)=="TAB"); f~store=x[2]; f~varying=(k["VARYING"]\==.nil); if proc\==.nil then do; if k["STATIC"]==.nil then f~frame=proc~name; proc~locals~append(f); end; if k["ASCEND"]\==.nil then f~sequence="A"; if k["DESCEND"]\==.nil then f~sequence="D"
            if k["CTDATA"]\==.nil then do; if e=0 then call fault "BAD_OPERAND","CTDATA for" nm", which is no array"; f~perRecord=1; if k["PERRCD"]\==.nil then f~perRecord=self~numberIn(k["PERRCD"],"the entries per record of" nm,1,999); waiting~append(f); end
            if k["INZ"]\==.nil then do; if e>0 then if f~varying | f~table | proc\==.nil | k["CTDATA"]\==.nil then call fault "NOT_MODELLED","INZ for the array" nm,"Modelled: INZ for an array of the main part, of fixed length, that is no table and has no CTDATA."; v=k["INZ"]~strip; if v=="" then v=word("'_' 0",1+(x[1]=="N"))~translate(" ","_")
              if wordpos(v~upper,"*BLANKS *BLANK")>0 then do; if x[1]=="N" then call fault "BAD_OPERAND","INZ(*BLANKS) for the number" nm; v="' '"; end
              if wordpos(v~upper,"*ZEROS *ZERO")>0 then do; if x[1]=="N" then v=0; else v="'"copies("0",to)"'"; end
              if wordpos(v~upper,"*ON *OFF")>0 then do; if x[1]=="N" | to\=1 then call fault "BAD_OPERAND","INZ("v~upper") for" nm", which is no indicator"; v="'"||(v~upper=="*ON")"'"; end
              f~value=v; end
          end
          when "DS" then do
            if nm=="" then do; free=free+1; nm=".DS4"free; end; else self~nameOk(nm); m=0; if to\=="" then m=self~numberIn(to,"the length of" nm,1,9999)
            dimmed=0; if k["DIM"]\==.nil then do              /* an array of data structures: every subfield is an array of that many */
              if k["QUALIFIED"]==.nil & k["LIKEDS"]==.nil then call fault "BAD_OPERAND","DIM for the data structure" nm", which is not QUALIFIED"
              if k["OCCURS"]\==.nil | k["TEMPLATE"]\==.nil | to\=="" | proc\==.nil then call fault "NOT_MODELLED","DIM for the data structure" nm "together with OCCURS, TEMPLATE or a length, or in a procedure"
              if k["LIKEDS"]\==.nil & k["INZ"]\==.nil then call fault "NOT_MODELLED","DIM for the data structure" nm "together with LIKEDS and INZ"
              dimmed=self~numberIn(k["DIM"],"the number of elements of" nm,1,9999); dsa[nm]=dimmed
            end
            qualifier=""; if k["QUALIFIED"]\==.nil | k["TEMPLATE"]\==.nil | k["LIKEDS"]\==.nil then qualifier=nm"."      /* the subfields of a pattern have no names of their own; a structure like another one is qualified */
            sealed=.false
            if k["LIKEDS"]\==.nil then do                 /* laid out like another structure: the same subfields at the same places, under its own name */
              if k["OCCURS"]\==.nil | to\=="" then call fault "NOT_MODELLED","LIKEDS for" nm "together with OCCURS or a length"
              like=self~patternOf(k["LIKEDS"],nm); m=like~length; if opaque~hasIndex(like~name) then call fault "NOT_MODELLED","LIKEDS for" nm", whose pattern has a field of varying length"
              if dsa~hasIndex(k["LIKEDS"]~strip~upper) then call fault "NOT_MODELLED","LIKEDS for" nm "of an array of data structures"
            end
            ds=self~define(nm,"D",m,0); ds~all=(k["INZ"]\==.nil); ds~occurs=0; if k["OCCURS"]\==.nil then ds~occurs=self~numberIn(k["OCCURS"],"the number of occurrences of" nm,1,9999); free=1
            ds~prefix=qualifier; ds~template=(k["TEMPLATE"]\==.nil)
            if k["LIKEDS"]\==.nil then do; vals=.false; if k["INZ"]\==.nil then vals=(k["INZ"]~strip~upper=="*LIKEDS"); self~alike(like,ds,qualifier,0,vals,dimmed); sealed=.true; end
          end
          when "" then do                        /* a subfield: with its places, or with its length behind the one before */
            if ds==.nil then call fault "BAD_DIRECTIVE",nm "has no type of definition in columns 24 and 25, and no data structure stands before it"; self~nameOk(nm); nm=qualifier||nm      /* a subfield of a qualified structure is STRUCTURE.SUBFIELD, and nothing else has that name */
            if sealed then call fault "BAD_DIRECTIVE","the subfield" nm "stands in a data structure that is laid out with LIKEDS","Such a structure has the subfields of its pattern, and no others."
            if dimmed>0 then if k["LIKEDS"]\==.nil | k["DIM"]\==.nil | k["OVERLAY"]\==.nil | k["INZ"]\==.nil | from\=="" then call fault "NOT_MODELLED","the subfield" nm "of an array of data structures with LIKEDS, DIM, OVERLAY, INZ or places"
            if k["LIKEDS"]\==.nil then do                 /* a subfield that is a structure itself: STRUCTURE.SUBFIELD.ITS_SUBFIELD */
              if qualifier=="" then call fault "BAD_OPERAND","LIKEDS for the subfield" nm", and its data structure is not QUALIFIED"
              if k~items>1 | from\=="" | to\=="" | ty\==" " then call fault "NOT_MODELLED","LIKEDS for the subfield" nm "together with a type, places or other keywords"
              like=self~patternOf(k["LIKEDS"],nm); if opaque~hasIndex(like~name) then call fault "NOT_MODELLED","LIKEDS for" nm", whose pattern has a field of varying length"; a=free; size=like~length; free=free+size
              g=self~define(nm,"C",size,0); g~store=""; g~owner=ds; g~from=a; if ds~length<a+size-1 then ds~length=a+size-1; if ds~all then g~value="BLANK"
              self~alike(like,ds,nm".",a-1,.false); iterate
            end
            if k["LIKE"]\==.nil | k["CTDATA"]\==.nil then call fault "NOT_MODELLED","LIKE or CTDATA for the subfield" nm
            e=0; if k["DIM"]\==.nil then do                /* an array as a subfield: its elements one behind the other */
              if k["OVERLAY"]\==.nil | from\=="" | k["INZ"]\==.nil then call fault "NOT_MODELLED","DIM for the subfield" nm "together with OVERLAY, places or INZ"
              if ds~occurs>0 then call fault "NOT_MODELLED","DIM for the subfield" nm "of a structure with occurrences"
              e=self~numberIn(k["DIM"],"the number of elements of" nm,1,9999)
            end
            if dimmed>0 then e=dimmed
            x=self~kind4(nm,ty,q,"S"); a=free; places=(from\=="")
            if places then do; a=self~numberIn(from,"the first place of" nm,1,9999); b=self~numberIn(to,"the last place of" nm,a,9999); size=b-a+1; d=size; if x[2]=="P" then d=2*size-1; if x[2]=="B" then do; if size\=2 & size\=4 then call fault "BAD_OPERAND",nm "is binary and has" size "bytes"; d=word("4 9",size/2); end; if x[2]=="I" then do; if size\=2 & size\=4 then call fault "NOT_MODELLED","the integer" nm "of" size "bytes","Modelled: 2 and 4 bytes, which are 5 and 10 digits."; d=word("5 10",size/2); end; end
            else do; d=self~numberIn(to,"the length of" nm,1,9999); size=d; if x[2]=="P" then size=d%2+1; if x[2]=="B" then size=2+2*(d>4); if x[2]=="I" then do; self~integer(nm,d); size=d/5*2; end; end
            if x[1]=="N" then do; if d>30 | word(q 0,1)>d then call fault "BAD_OPERAND",nm "has" d "digits and" q "decimal positions"; end; else if d>256 then call fault "NOT_MODELLED","the subfield" nm "of" d "characters"
            held=0; if k["VARYING"]\==.nil then do      /* two places more in the structure; the length is held beside it, so the structure is not one piece */
              if places | k["OVERLAY"]\==.nil | ds~occurs>0 | x[1]\=="C" then call fault "NOT_MODELLED","VARYING for the subfield" nm "together with places, OVERLAY or OCCURS, or a subfield that is no characters"
              held=2; opaque[ds~name]=.true
            end
            if k["OVERLAY"]\==.nil then do
              if places then call fault "BAD_OPERAND","OVERLAY for" nm", which has its places"; parse value k["OVERLAY"]~upper with o ":" p; g=self~fieldOf(qualifier||o~strip); if g==.nil then call fault "UNDEFINED_LABEL","OVERLAY names" o", which is not defined"; if g~owner\==ds then call fault "BAD_OPERAND","OVERLAY names" o", which is no subfield of this data structure"
              if g~varying then call fault "NOT_MODELLED","OVERLAY of the field of varying length" o; if p="" then p=1; a=g~from+self~numberIn(p,"the place in" o,1,9999)-1; if a+size-1>g~from+g~size-1 then call fault "DOES_NOT_FIT",nm "does not fit into" o
            end
            else free=max(free,a+size*max(1,e)+held*max(1,e))
            g=self~define(nm,x[1],d,word(q 0,1),e); g~store=x[2]; if x[1]=="C" then g~store=""; g~owner=ds; g~from=a; g~varying=(held>0); if ds~length<a+(size+held)*max(1,e)-1 then ds~length=a+(size+held)*max(1,e)-1
            if e>0 then do; if ds~all then g~value=.array~new; iterate; end
            if k["INZ"]\==.nil then do; v=k["INZ"]~strip; if v=="" then v=word("BLANK 0",1+(x[1]=="N")); if wordpos(v~upper,"*ON *OFF")>0 then do; if x[1]=="N" | g~length\=1 then call fault "BAD_OPERAND","INZ("v~upper") for" nm", which is no indicator"; v="'"||(v~upper=="*ON")"'"; end; g~value=v; end; else if ds~all then g~value=word("BLANK 0",1+(x[1]=="N"))
          end
          otherwise call fault "NOT_MODELLED","the definition" dt "of" nm,"Modelled: S a field, C a constant, DS a data structure and its subfields. Prototypes and procedures are not."
        end
      end
      when "C" then do
        v=l~substr(7,2)~strip~upper; g=.array~new; x=l~substr(9,3)~upper
        if x\="" then do; if x~left(1)\==" " & x~left(1)\=="N" then call fault "BAD_OPERAND","'"||x"' is no indicator","Column 9 is blank or N, and the indicator stands in 10 and 11."; g~append(.array~of("I",x~left(1)=="N",x~substr(2)~strip)); end
        o=l~substr(26,10)~strip~upper
        if o=="" & v\=="AN" & v\=="OR" & g~items=0 & last\==.nil & l~substr(12,14)="" then do; last~two=last~two self~upper(l~substr(36,45)); last~text=(last~text self~upper(l~substr(36,45)))~space; iterate; end
        if v=="AN" | v=="OR" then do
          if conditions==.nil then call fault "BAD_DIRECTIVE",v "in columns 7 and 8 has no line before it that it belongs to"; if g~items=0 then call fault "BAD_DIRECTIVE",v "in columns 7 and 8 needs an indicator"
          if v=="OR" then conditions~append(g); else conditions[conditions~items]~appendAll(g)
        end
        else do; if conditions\==.nil then call fault "BAD_DIRECTIVE","the line before has an indicator and no operation"; conditions=.array~of(g); level=v; if v\=="" & v\=="SR" & v\=="LR" & \(v~left(1)=="L" & v~right(1)~datatype("W")) then call fault "BAD_OPERAND","'"v"' in columns 7 and 8","L0 to L9, LR, SR, AN, OR or blank."; end
        if o=="" then do; if g~items=0 then call fault "BAD_DIRECTIVE","there is no operation in columns 26 to 35"; iterate; end
        c=.RpgOperation~new; c~line=n; e=""; parse var o o "(" e ")"; o=o~strip; do y over e~space(0)~makearray(""); if y=="N" & wordpos(o,"READ READE READP READPE REDPE CHAIN DSPREAD")>0 then do; c~noLock=.true; iterate; end; if y=="E" & four & wordpos(o,"READ READE READP READPE CHAIN SETLL SETGT WRITE UPDATE UPDAT DELETE DELET OPEN CLOSE DSPREAD DSPWRITE")>0 then do; c~errExt=.true; iterate; end; if "HP"~pos(y)=0 then call fault "NOT_MODELLED","the operation extender" y "of" o,"Modelled: H and P; N on READ, READE, READP, READPE and CHAIN: the record is read and not locked; E on the operations of a disk file in ILE RPG. Else for E: an indicator in columns 73 and 74, or MONITOR."; c~adjust=y; end
        /* the names that RPG III cut to five letters are no operations of ILE RPG; a line that the reader of the free form made has them, and is let through */
        k=wordpos(o,names); if k>0 & k//2=0 & \made then call fault "BAD_OPERAND","'"o"' is the name of this operation in RPG III; in ILE RPG it is" names~word(k-1),"IBM's compiler for ILE RPG refuses the old name."
        if k>0 & k//2=1 then o=names~word(k+1); if o~left(4)=="WHEN" & o~length=6 then o="WH"o~substr(5)
        c~op=o; c~conditions=conditions; if conditions[1]~items=0 then c~conditions=.nil; conditions=.nil; c~level=level; c~one=self~upper(l~substr(12,14)); last=.nil
        if o=="PROC" | o=="PROCEND" then do
          if \long then call fault "NOT_MODELLED","the operation" o,"Procedures are modelled in free form: DCL-PROC, END-PROC."
          if o=="PROC" then do; pn=l~substr(12,14)~strip~upper; self~nameOk(pn); if procs[pn]\==.nil then call fault "LABEL_TWICE","there are two procedures" pn; proc=.RpgProcedure~new(pn); procs[pn]=proc; ds=.nil; end; else proc=.nil
        end
        if o=="KFLDX" & \made then call fault "BAD_OPERAND","'KFLDX' is no operation"
        if wordpos(o,"EVAL EVALR IF DOW DOU WHEN ELSEIF FOR DSPLYX CALLP ON-ERROR KFLDX")>0 | (o=="RETRN" & long) then do; if long then c~two=self~upper(l~substr(36)); else c~two=self~upper(l~substr(36,45)); c~two=self~dsIndex(c~two,dsa,opaque); c~result=""; last=c; if c~one\=="" then call fault "BAD_OPERAND",o "takes no factor 1"; end
        else do; c~one=self~element(self~dsIndex(c~one,dsa,opaque)); c~two=self~element(self~dsIndex(self~upper(l~substr(36,14)),dsa,opaque)); c~result=self~element(self~dsIndex(l~substr(50,14)~strip~upper,dsa,opaque)); c~length=l~substr(64,5)~strip; c~decimals=l~substr(69,2)~strip; if c~decimals~length=2 then call fault "NOT_MODELLED","more than 9 decimal positions in a calculation: '"c~decimals"' in columns 69 and 70","Columns 69 and 70 hold the decimal positions of the result field. Resulting indicators stand in columns 71 to 76."; c~hi=l~substr(71,2)~strip~upper; c~lo=l~substr(73,2)~strip~upper; c~eq=l~substr(75,2)~strip~upper; end
        c~text=("C" l~substr(7,5)~space c~one c~op||word("("c~adjust")" "",1+(c~adjust==""))~strip c~two c~result c~length c~decimals c~hi c~lo c~eq)~space; ops~append(c)
        if proc\==.nil then do w over (c~one c~two c~result)~translate(" ","+-*/=<>():',")~makearray(" "); if w\=="" then proc~words~put(w); end
      end
      when "F" then do; ds=.nil; self~fileSpec(self~file3(l)); end
      when "I" then do
        x=l~substr(16,3)~upper
        if l~substr(7,10)\="" then cur=self~inputRecord(self~input3(l),l~substr(7,10)~strip~upper)
        else if cur==.nil then call fault "BAD_DIRECTIVE","an input field stands before the first record"
        else if x=="AND" | x=="OR " then self~inputCodes(cur,self~input3(l),x)
        else self~inputField(cur,self~input3(l))
      end
      when "O" then do
        if opaque~hasIndex(l~substr(30,14)~strip~upper) then call fault "NOT_MODELLED","the output of the data structure" l~substr(30,14)~strip", which has a field of varying length"
        self~outputSpec(self~output3(l))
        if l~substr(7,11)\="" & l~substr(17,1)\==" " & (l~substr(7,9)\="" | wordpos(l~substr(16,3)~upper,"AND OR")=0) then if lastOut~file~device=="PRINTER" then do      /* the lines before and after, and the lines to skip to: three digits each */
          v=.array~new; do k=40 to 49 by 3; x=l~substr(k,3)~strip; if x\=="" then self~numberIn(x,"the spacing or skipping in columns" k "to" k+2,0,255); v~append(word(x 0,1)~trunc); end
          lastOut~before=v[1]; lastOut~after=v[2]; lastOut~skipBefore=v[3]; lastOut~skipAfter=v[4]; if l~substr(40,12)="" then lastOut~after=1
        end
      end
      when "P" then call fault "NOT_MODELLED","procedures"
      otherwise call fault "BAD_DIRECTIVE","'"t"' in column 6 is no specification","H, F, D, I, C, O or P; a comment has * in column 7."
    end
  end
  if conditions\==.nil then call fault "BAD_DIRECTIVE","the last line has an indicator and no operation"
  return ops
::method dsIndex private                   /* DS(I).SUB, for an array of data structures, is DS.SUB(I): the subfields are arrays */
  use arg t,dsa,opaque
  if dsa~items=0 & opaque~items=0 then return t
  names="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#$@"
  o=""; i=1
  do while i<=t~length
    c=t~substr(i,1)
    if c=="'" then do; j=t~pos("'",i+1); if j=0 then j=t~length; o=o||t~substr(i,j-i+1); i=j+1; iterate; end
    if names~pos(c~upper)=0 then do; o=o||c; i=i+1; iterate; end
    j=i; do while j<=t~length; if names~pos(t~substr(j,1)~upper)=0 then leave; j=j+1; end
    w=t~substr(i,j-i); i=j
    if o~right(1)=="." | \(dsa~hasIndex(w~upper) | opaque~hasIndex(w~upper)) then do; o=o||w; iterate; end
    rest=t~substr(i)~strip("L")
    if \dsa~hasIndex(w~upper) then do
      if rest~left(1)=="." then do; o=o||w; iterate; end
      call fault "NOT_MODELLED","the whole of the data structure" w", which has a field of varying length"
    end
    if o~strip("T")~right(6)~upper=="%ELEM(" & rest~left(1)==")" then do
      o=o~strip("T"); o=o~left(o~length-6)||dsa[w~upper]; i=t~length-rest~length+2; iterate
    end
    if rest~left(1)\=="(" then call fault "NOT_MODELLED","the whole of the array of data structures" w,"Modelled: one subfield of one element, DS(I).SUB, and %ELEM."
    start=t~length-rest~length+1; depth=0; quote=.false
    do k=start to t~length
      d=t~substr(k,1); if d=="'" then quote=\quote; if quote then iterate
      if d=="(" then depth=depth+1; if d==")" then do; depth=depth-1; if depth=0 then leave; end
    end
    index=t~substr(start+1,k-start-1)~strip; rest=t~substr(k+1)
    if rest~left(1)\=="." then call fault "NOT_MODELLED","a whole element of the array of data structures" w,"Modelled: one subfield of one element, DS(I).SUB, and %ELEM."
    j=2; do while j<=rest~length; if names~pos(rest~substr(j,1)~upper)=0 then leave; j=j+1; end
    sub=rest~substr(2,j-2); after=rest~substr(j)
    if after~left(1)=="(" | after~left(1)=="." then call fault "NOT_MODELLED","what follows" w"(...)."sub
    o=o||w"."sub; if index\=="*" then o=o"("self~dsIndex(index,dsa,opaque)")"
    i=t~length-after~length+1
  end
  return o
::method element private                   /* ARR(I) in a factor of RPG IV is ARR,I */
  use arg t
  p=t~pos("("); if p<2 | t~right(1)\==")" | t~left(1)=="'" | t~pos(":")>0 then return t
  return t~left(p-1)","t~substr(p+1,t~length-p-1)~strip
::method wide private                      /* a name or constant: behind column 100 when the line came from RPG IV, else in its columns */
  use arg l,a,n,b,m=14
  if l~length>100 then do; x=l~substr(b,m); if x\="" then return x; end
  return l~substr(a,n)
::method lay private                       /* pieces at their columns of a blank line */
  use arg pieces
  t=copies(" ",170); do p over pieces; if p[2]\=="" then t=t~overlay(p[2],p[1]); end; return t
::method file3 private                     /* a file specification of RPG IV, laid out as RPG III has it */
  expose prefixes renames
  use arg l
  nm=l~substr(7,10)~strip; ov=""; uc=""; at=""; sf=""
  do w over self~keywords(l~substr(44))
    select case w[1]
      when "PREFIX" then do                      /* PREFIX(AB) or PREFIX(AB : 2): every field of the file gets it in front, or in place of its first characters */
        parse value w[2]~space(0) with p ":" cut; p=p~strip("B","'")~upper; if cut=="" then cut=0
        if p=="" | p~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$")>0 | \cut~datatype("W") | cut<0 | cut>9 then call fault "BAD_OPERAND","PREFIX("w[2]")","PREFIX(AB) puts AB in front of the name of every field of the file; PREFIX(AB : 2) puts it in place of the first 2 characters."
        if symbol("prefixes")=="LIT" then prefixes=.directory~new; prefixes[nm~upper]=.array~of(p,cut)
      end
      when "RENAME" then do                      /* RENAME(format:name): the record format of an externally described file has this name in the program */
        parse value w[2]~space(0)~upper with x ":" y
        if x=="" | y=="" | y~length>10 | y~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$")>0 | y~left(1)~datatype("W") then call fault "BAD_OPERAND","RENAME("w[2]")","RENAME(format:name): the record format of the file, and the name it has in this program, 10 characters at the most."
        if symbol("renames")=="LIT" then renames=.directory~new
        if renames[nm~upper]\==.nil then call fault "NOT_MODELLED","a second RENAME of the file" nm
        renames[nm~upper]=.array~of(x,y)
      end
      when "OFLIND" then do; v=w[2]~strip~upper; if v~left(3)\=="*IN" | v~length\=5 then call fault "BAD_OPERAND","OFLIND("v")","OFLIND(*INOF) for instance."; ov=v~substr(4); end
      when "USROPN" then uc="UC"
      when "KEYLOC" then at=w[2]~strip~right(4)
      when "SFILE" then do; parse value w[2]~upper~space(0) with r ":" g; if r=="" | g=="" then call fault "BAD_OPERAND","SFILE("w[2]")","SFILE(record:field), the subfile record and the field with its relative record number."; sf=sf r":"g; end
      otherwise call fault "NOT_MODELLED","the keyword" w[1] "of a file","Modelled: OFLIND, USROPN, KEYLOC, SFILE, PREFIX and RENAME."
    end
  end
  n=l~substr(23,5)~strip; k=l~substr(29,5)~strip; if n~length>4 | k~length>2 then call fault "NOT_MODELLED","a record of" n "or a key of" k "bytes"
  return self~lay(.array~of(.array~of(6,"F"),.array~of(7,nm~left(8)),.array~of(15,l~substr(17,3)),.array~of(18,l~substr(21,2)),.array~of(24,n~right(4)),.array~of(28,l~substr(28,1)),.array~of(29,k~right(2)),.array~of(31,l~substr(34,2)),.array~of(33,ov),.array~of(35,at),.array~of(40,l~substr(36,7)),.array~of(66,l~substr(20,1)),.array~of(71,uc),.array~of(101,nm),.array~of(121,sf~strip)))
::method input3 private                    /* an input specification of RPG IV as RPG III has it: a record with its codes, or a field */
  use arg l
  if l~substr(7,10)\="" | wordpos(l~substr(16,3)~upper,"AND OR")>0 then do
    p=.array~of(.array~of(6,"I"),.array~of(7,l~substr(7,10)~left(8)),.array~of(14,l~substr(16,3)~upper~strip~left(3)),.array~of(19,l~substr(21,2)),.array~of(101,l~substr(7,10)))
    if l~substr(7,10)\="" then p[3]=.array~of(15,l~substr(17,2))
    do k=0 to 2; x=l~substr(23+8*k,8); if x\="" then do; if x~left(1)\==" " then call fault "NOT_MODELLED","a record identification code at a place beyond 9999"; p~append(.array~of(21+7*k,x~substr(2))); end; end
    return self~lay(p)
  end
  y=l~substr(36,1)~upper; if y=="S" then y=" "
  if y=="A" then do; if l~substr(47,2)\="" then call fault "BAD_OPERAND","an input field of format A is characters and takes no decimal positions"; y=" "; end
  if "PB "~pos(y)=0 then call fault "NOT_MODELLED","the format" y "of an input field","Modelled: A without decimal positions, blank or S, P and B."
  a=l~substr(37,5)~strip; b=l~substr(42,5)~strip; q=l~substr(47,2)~strip; if a~length>4 | b~length>4 | q~length>1 then call fault "NOT_MODELLED","an input field at the places" a "to" b "with" q "decimal positions"
  return self~lay(.array~of(.array~of(6,"I"),.array~of(21,l~substr(21,10)),.array~of(43,y),.array~of(44,a~right(4)),.array~of(48,b~right(4)),.array~of(52,q),.array~of(53,l~substr(49,14)~strip~left(6)),.array~of(59,l~substr(63,6)),.array~of(65,l~substr(69,6)),.array~of(111,l~substr(49,14))))
::method output3 private                   /* an output specification of RPG IV as RPG III has it; the spacing of a printer line is taken by the caller */
  use arg l
  w=l~substr(16,3)~upper
  if l~substr(7,9)="" & (w=="AND" | w=="OR ") then return self~lay(.array~of(.array~of(6,"O"),.array~of(14,w),.array~of(23,l~substr(21,9))))
  if l~substr(7,11)\="" then return self~lay(.array~of(.array~of(6,"O"),.array~of(7,l~substr(7,10)~left(8)),.array~of(15,l~substr(17,1)),.array~of(16,l~substr(18,3)),.array~of(23,l~substr(21,9)),.array~of(32,l~substr(30,10)~strip~left(6)),.array~of(101,l~substr(7,10)),.array~of(111,l~substr(30,10))))
  e=l~substr(47,5)~strip; if e~length>4 then call fault "NOT_MODELLED","the end position" e
  return self~lay(.array~of(.array~of(6,"O"),.array~of(23,l~substr(21,9)),.array~of(32,l~substr(30,14)~strip~left(6)),.array~of(38,l~substr(44,2)),.array~of(40,e~right(4)),.array~of(44,l~substr(52,1)),.array~of(111,l~substr(30,14)),.array~of(131,l~substr(53,28))))
::method integer private                   /* an integer has 5 or 10 digits here: 2 or 4 bytes */
  use arg nm,digits
  if digits\=5 & digits\=10 then call fault "NOT_MODELLED","the integer" nm "of" digits "digits","Modelled: 5 digits (2 bytes) and 10 digits (4 bytes). 3 and 20 digits are not."
::method kind4 private                     /* the type in column 40 and the decimals -> N or C, and how it is stored; blank: characters, or the usual numbers of the place */
  use arg nm,ty,q,usual
  select case ty
    when " " then do; if q=="" then return .array~of("C",""); return .array~of("N",usual); end
    when "A","N" then do; if q\=="" then call fault "BAD_OPERAND",nm "is characters and has decimal positions"; return .array~of("C",""); end
    when "P","S","B" then do; if q=="" then call fault "BAD_OPERAND",nm "is a number and has no decimal positions in columns 41 and 42"; return .array~of("N",ty); end
    when "I" then do; if q=="" then call fault "BAD_OPERAND",nm "is an integer and has no decimal positions in columns 41 and 42"; if q\=0 then call fault "BAD_OPERAND",nm "is an integer and has" q "decimal positions"; return .array~of("N","I"); end
    otherwise call fault "NOT_MODELLED","the type" ty "of" nm,"Modelled: A, N, P, S, B and I with 5 or 10 digits. Unsigned integers, floating point, times, timestamps and pointers are not; a date stands alone."
  end
::method keywords private                  /* NAME or NAME(value), one behind the other -> pairs */
  use arg t
  a=.array~new; t=t~strip; i=1
  do while i<=t~length
    if t~subchar(i)==" " then do; i=i+1; iterate; end
    j=i; do while j<=t~length & " ("~pos(t~subchar(j))=0; j=j+1; end; w=t~substr(i,j-i)~upper; v=""
    if t~subchar(j)=="(" then do; depth=0; quote=.false; p=j
      do forever; if j>t~length then call fault "BAD_OPERAND","the keyword" w "has no )"; ch=t~subchar(j); if ch=="'" then quote=\quote; if \quote then do; if ch=="(" then depth=depth+1; if ch==")" then do; depth=depth-1; if depth=0 then leave; end; end; j=j+1; end
      v=t~substr(p+1,j-p-1); j=j+1; if v=="" then v=" "
    end
    if w~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ")>0 then call fault "BAD_OPERAND","'"w"' where a keyword should stand"
    a~append(.array~of(w,v)); i=j
  end
  return a
/* ---- RPG IV: expressions.  A value is a number (an RpgValue), characters (C, where they lie, from, length, most, a literal), a truth (L, its variable) or *ZEROS (Z) ---- */
::method xTokens private
  use arg t
  a=.array~new; i=1; n=t~length; prev="O"; id="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789#@$_"; inner=id"."
  do while i<=n
    ch=t~subchar(i)
    select
      when ch==" " then i=i+1
      when ch=="'" then do
        j=i+1; x=""
        do forever; if j>n then call fault "BAD_OPERAND","a literal in the expression does not end"; if t~subchar(j)=="'" then do; if j<n & t~subchar(j+1)=="'" then do; x=x"'"; j=j+2; iterate; end; leave; end; x=x||t~subchar(j); j=j+1; end
        a~append(.array~of("S",x)); i=j+1; prev="V"
      end
      when "0123456789"~pos(ch)>0 | ch=="." & i<n & "0123456789"~pos(t~subchar(min(n,i+1)))>0 then do; j=i; do while j<=n & "0123456789."~pos(t~subchar(j))>0; j=j+1; end; a~append(.array~of("N",t~substr(i,j-i))); i=j; prev="V"; end
      when (ch=="*" & prev=="O" & i<n & id~left(26)~pos(t~subchar(min(n,i+1)))>0) | ch=="%" | id~pos(ch)>0 then do
        j=i+1; do while j<=n & inner~pos(t~subchar(j))>0; j=j+1; end; w=self~scoped(t~substr(i,j-i)); a~append(.array~of("I",w)); i=j; prev="V"; if wordpos(w,"AND OR NOT")>0 then prev="O"
      end
      otherwise do
        w=t~substr(i,2); if wordpos(w,"<> <= >= **")=0 then w=ch; if "+-*/=<>():"~pos(w~left(1))=0 then call fault "BAD_OPERAND","'"ch"' in the expression"; if w=="**" then call fault "NOT_MODELLED","the operator **, whose result is floating point"
        a~append(.array~of("O",w)); i=i+w~length; prev="O"; if w==")" then prev="V"
      end
    end
  end
  return a
::method xIs private                       /* is the next token this operator or word? */
  expose tk tp
  use arg w
  if tp>tk~items then return .false
  return tk[tp][2]==w & tk[tp][1]\=="S" & tk[tp][1]\=="N"
::method xNeed private
  expose tk tp
  use arg w
  if \self~xIs(w) then do; got="the end"; if tp<=tk~items then got="'"tk[tp][2]"'"; call fault "BAD_OPERAND","the expression has" got "where" w "should stand"; end
  tp=tp+1
::method xValue private                    /* a whole expression */
  expose tk tp
  use arg t
  tk=self~xTokens(t); tp=1; if tk~items=0 then call fault "BAD_OPERAND","there is no expression in columns 36 to 80"
  v=self~xOr; if tp<=tk~items then call fault "BAD_OPERAND","the expression goes on with '"tk[tp][2]"'"
  return v
::method truth private                     /* an expression that is a condition -> the variable that holds 1 or 0 */
  use arg t
  return self~xBool(self~xValue(t))
::method xOr private                       /* the right side is not looked at when the left one settles it */
  expose tp
  v=self~xAnd
  do while self~xIs("OR"); tp=tp+1; t=self~fresh("L"); done=self~fresh("@"); self~emit("CPYBLA" t"," self~xBool(v)";"); self~emit("CMPBLA(B)" t', "1" / EQ('done");"); self~emit("CPYBLA" t"," self~xBool(self~xAnd)";"); self~place(done); v=.array~of("L",t); end
  return v
::method xAnd private
  expose tp
  v=self~xNot
  do while self~xIs("AND"); tp=tp+1; t=self~fresh("L"); done=self~fresh("@"); self~emit("CPYBLA" t"," self~xBool(v)";"); self~emit("CMPBLA(B)" t', "1" / NEQ('done");"); self~emit("CPYBLA" t"," self~xBool(self~xNot)";"); self~place(done); v=.array~of("L",t); end
  return v
::method xNot private
  expose tp
  if \self~xIs("NOT") then return self~xCmp
  tp=tp+1; b=self~xBool(self~xNot); t=self~fresh("L"); self~emit("CMPBLAP(I)" b', "1", " " / NEQ('t");"); return .array~of("L",t)
::method xCmp private
  expose tk tp
  a=self~xSum; if tp>tk~items then return a
  o=tk[tp][2]; if tk[tp][1]\=="O" | wordpos(o,"= <> < > <= >=")=0 then return a
  tp=tp+1; b=self~xSum; how=word("EQ NEQ LO HI NHI NLO",wordpos(o,"= <> < > <= >=")); t=self~fresh("L")
  if self~xKind(a)=="Z" & self~xKind(b)=="Z" then call fault "BAD_OPERAND","the expression compares *ZEROS with itself"
  if self~xKind(a)=="Z" then a=self~xZero(b); if self~xKind(b)=="Z" then b=self~xZero(a)
  if self~xKind(a)=="D" | self~xKind(b)=="D" then do; if self~xKind(a)\==self~xKind(b) then call fault "BAD_OPERAND","the expression compares a date with something that is no date"; self~emit("CMPBLA(I)" a[2]"," b[2] "/" how"("t");"); return .array~of("L",t); end
  if self~xKind(a)=="N" & self~xKind(b)=="N" then self~emit("CMPNV(I)" a~text"," b~text "/" how"("t");")
  else do; if self~xKind(a)=="N" | self~xKind(b)=="N" then call fault "BAD_OPERAND","the expression compares a number with characters"; self~emit("CMPBLAP(I)" self~xFixed(self~xChar(a))"," self~xFixed(self~xChar(b))', " " /' how"("t");"); end
  return .array~of("L",t)
::method xSum private
  expose tk tp
  a=self~xTerm
  do while self~xIs("+") | self~xIs("-"); o=tk[tp][2]; tp=tp+1; b=self~xTerm; if self~xKind(a)=="D" | self~xKind(b)=="D" | self~xKind(a)=="U" | self~xKind(b)=="U" then a=self~dateSum(a,o,b); else if o=="+" & self~xKind(a)\=="N" & self~xKind(a)\=="Z" then a=self~xConcat(a,b); else a=self~xArith(a,o,b); end
  return a
::method xTerm private
  expose tk tp
  a=self~xUnary
  do while self~xIs("*") | self~xIs("/"); o=tk[tp][2]; tp=tp+1; a=self~xArith(a,o,self~xUnary); end
  return a
::method xUnary private
  expose tp
  if self~xIs("+") then do; tp=tp+1; return self~xNum(self~xUnary); end
  if \self~xIs("-") then return self~xPrimary
  tp=tp+1; a=self~xNum(self~xUnary); if a~constant\==.nil then do; v=.RpgValue~number("P'"||(-a~constant)"'",a~digits,a~decimals); v~constant=-a~constant; return v; end
  t=self~fresh("N",31,a~decimals); self~emit("NEG" t"," a~text";"); return .RpgValue~number(t,a~digits,a~decimals)
::method xPrimary private
  expose tk tp fields vary procs
  if tp>tk~items then call fault "BAD_OPERAND","the expression ends where a value should stand"
  k=tk[tp][1]; w=tk[tp][2]; tp=tp+1
  if k=="N" then return self~value(w); if k=="S" then return .array~of("C","",1,w~length,max(1,w~length),w)
  if k=="O" then do; if w\=="(" then call fault "BAD_OPERAND","the expression has '"w"' where a value should stand"; v=self~xOr; self~xNeed(")"); return v; end
  if w~left(1)=="%" then return self~xBif(w)
  if w=="*ON" | w=="*OFF" then return .array~of("C","",1,1,1,word("1 0",1+(w=="*OFF"))); if w=="*BLANK" | w=="*BLANKS" then return .array~of("C","",1,1,1," "); if w=="*ZERO" | w=="*ZEROS" then return .array~of("Z")
  if w~left(1)=="*" & w~left(3)\=="*IN" then call fault "NOT_MODELLED",w "in an expression"
  if wordpos(w,"AND OR NOT")>0 then call fault "BAD_OPERAND","the expression has" w "where a value should stand"
  if w=="X" then if tp<=tk~items then if tk[tp][1]=="S" then do      /* X'C2': a hexadecimal literal, bytes as they are written */
    h=tk[tp][2]~upper; tp=tp+1
    if h=="" | h~length//2=1 | h~verify("0123456789ABCDEF")>0 then call fault "BAD_OPERAND","X'"h"' is no hexadecimal literal","An even number of the digits 0 to 9 and A to F stands between the apostrophes."
    t=self~fresh("C",h~length%2); self~emit("CPYBLA" t", X'"h"';"); return .array~of("C",t,1,h~length%2,h~length%2)
  end
  if w~right(1)=="D" & (w=="D" | w~right(3)=="..D") then if tp<=tk~items then if tk[tp][1]=="S" then do; tp=tp+1; return .array~of("D",'"'self~dateLiteral(tk[tp-1][2])'"'); end      /* D'2024-01-31' */
  if (procs[w]\==.nil | self~external(w)\==.nil) & fields[w]==.nil then do; v=self~invoke(w); if v==.nil then call fault "BAD_OPERAND","the procedure" w "returns nothing, and stands in an expression"; return v; end
  if self~xIs("(") then do                       /* an element of an array */
    tp=tp+1; i=self~xNum(self~xOr); self~xNeed(")"); f=fields[w]; e=99; if w\=="*IN" then do; if f==.nil then call fault "UNDEFINED_LABEL",w "is not defined"; if f~elements=0 | f~table then call fault "BAD_OPERAND",w "is no array"; e=f~elements; end
    vary=1; if i~constant\==.nil then v=self~value(w","i~constant); else do; if i~decimals>0 then call fault "BAD_OPERAND","the index of" w "is no whole number"; v=self~value(w",1"); b=self~fresh("B"); self~emit("CPYNV" b"," i~text";"); v~index=b; v~text=word(w ".IN",1+(w=="*IN"))"("||b")"; end; vary=0
  end
  else do; vary=1; v=self~value(w); vary=0; end
  if v~kind=="F" then call fault "NOT_MODELLED",w "in an expression"; if v~whole then call fault "NOT_MODELLED","the whole array" w "in an expression"
  if v~kind=="N" then return v
  if v~constant\==.nil then return .array~of("C","",1,v~constant~length,max(1,v~constant~length),v~constant); if v~hex\==.nil then call fault "NOT_MODELLED","a hexadecimal literal in an expression"
  if v~field~isA(.RpgField) then if v~field~date then return .array~of("D",v~text)
  if v~field~isA(.RpgField) then if v~field~varying then do; if v~field~elements>0 then do; t=self~fresh("C",v~length); self~emit("CPYBLA" t"," v~text";"); return .array~of("C",t,1,".V."v~text,v~length,.nil,v~text); end; return .array~of("C",v~text,1,".V."v~field~name,v~length,.nil); end      /* an element has its own length: .V.NAME(index) */
  return .array~of("C",v~text,1,v~length,v~length,.nil)
::method xKind private
  use arg v
  if v~isA(.array) then return v[1]; return "N"
::method xNum private                      /* must be a number */
  use arg v
  if self~xKind(v)=="Z" then do; z=.RpgValue~number("P'0'",1,0); z~constant=0; return z; end
  if self~xKind(v)=="D" | self~xKind(v)=="U" then call fault "BAD_OPERAND","the expression calculates with a date or a duration as if it were a number","A duration is added to a date or taken from it; %DIFF gives the time between two dates."
  if self~xKind(v)\=="N" then call fault "BAD_OPERAND","the expression calculates with something that is no number"
  return v
::method xZero private                     /* *ZEROS beside another value */
  use arg other
  if self~xKind(other)\=="N" then call fault "NOT_MODELLED","*ZEROS beside characters in an expression"
  return self~xNum(.array~of("Z"))
::method xChar private                     /* must be characters; a truth is one character */
  use arg v
  if self~xKind(v)=="L" then return .array~of("C",v[2],1,1,1,.nil)
  if self~xKind(v)=="D" | self~xKind(v)=="U" then call fault "BAD_OPERAND","the expression has a date or a duration where characters should stand","%CHAR makes characters of a date."
  if self~xKind(v)\=="C" then call fault "BAD_OPERAND","the expression has a number where characters should stand"
  return v
::method xBool private                     /* must be a truth: a comparison, or an indicator */
  use arg v
  if self~xKind(v)=="L" then return v[2]
  if self~xKind(v)=="C" then if v[5]=1 & v[6]==.nil then return self~xFixed(v)
  call fault "BAD_OPERAND","the expression is no condition","A comparison, an indicator, or these with AND, OR and NOT."
::method xArith private                    /* IBM's table of the precision of a result, with 30 digits at most */
  use arg a,o,b
  a=self~xNum(a); b=self~xNum(b); m=30; i1=a~digits-a~decimals; i2=b~digits-b~decimals; d1=a~decimals; d2=b~decimals
  select case o
    when "+","-" then do; t=min(max(i1,i2)+1,m); d=min(max(d1,d2),m-t); l=t+d; end
    when "*" then do; l=min(a~digits+b~digits,m); d=min(d1+d2,m-min(i1+i2,m)); end
    otherwise do; l=m; d=max(m-(i1+d2),0); end
  end
  x=a~text; y=b~text
  if o=="+" | o=="-" then if max(i1,i2)+max(d1,d2)>31 then do; if d1>d then do; x=self~fresh("N",31,d); self~emit("CPYNV" x"," a~text";"); end; if d2>d then do; y=self~fresh("N",31,d); self~emit("CPYNV" y"," b~text";"); end; end
  r=self~fresh("N",31,d); self~emit(word("ADDN SUBN MULT DIV",pos(o,"+-*/")) r"," x"," y";"); return .RpgValue~number(r,l,d)
::method xFixed private                    /* characters as an operand of their full length, with blanks behind what they hold */
  use arg v
  if v[6]\==.nil then return self~quoted(v[6])
  if v[4]~datatype("W") then do
    if v[2]~left(2)==".C" & v[2]~pos("(")=0 then do; if v[4]=0 then return '" "'; return v[2]"("v[3]":"v[4]")"; end      /* a work field can be longer than what it holds now */
    if v[3]==1 & v[4]=v[5] & v[2]~pos("(")=0 then return v[2]; if v[3]==1 & v[4]=v[5] then return v[2]
    if v[4]=0 then return '" "'; return v[2]"("v[3]":"v[4]")"
  end
  t=self~fresh("C",v[5]); skip=self~fresh("@"); self~emit("CPYBREP" t"(1:"v[5]'), " ";'); self~emit("CMPNV(B)" v[4]", 1 / LO("skip");"); self~emit("CPYBLA" t"(1:"v[4]")," v[2]"("v[3]":"v[4]");"); self~place(skip); return t"(1:"v[5]")"
/* Characters that stand for a number, as IBM's rules for %DEC, %INT and the others have them (ILE RPG Reference, "Rules for converting
 * character values to numeric values using built-in functions"): blanks anywhere; a sign, + or -, before or behind the digits; one
 * decimal point, a period or a comma.  Anything else, and blanks alone, is status 105.  -> a number of 31 digits, 9 of them decimal positions */
::method xCharNumber private
  use arg v,name
  src=self~xPlain(v); m=v[5]; t=self~fresh("C",m); i=self~fresh("B"); j=self~fresh("B"); p=self~fresh("B"); after=self~fresh("B"); sg=self~fresh("L"); r=self~fresh("N",31,9)
  loop=self~fresh("@"); done=self~fresh("@"); sign=self~fresh("@"); bad=self~fresh("@"); ok=self~fresh("@"); period=self~fresh("@"); conv=self~fresh("@")
  self~once(".TWO",'DCL DD .TWO(2) BIN(2) AUTO;')
  self~emit("CPYBREP" t"(1:"m'), " ";'); self~emit("CPYNV" i", 0;"); self~emit("CPYNV" j", 0;"); self~emit("CPYNV" after", 0;"); self~emit("CPYBLA" sg', " ";')
  self~place(loop); self~emit("ADDN" i"," i", 1;"); self~emit("CMPNV(B)" i"," m "/ HI("done");"); self~emit("CMPBLA(B)" src"("i':1), " " / EQ('loop");")
  self~emit("CMPNV(B)" after", 0 / NEQ("bad");")                       /* something stands behind the sign that follows the digits */
  self~emit("CMPBLA(B)" src"("i':1), "-" / EQ('sign");"); self~emit("CMPBLA(B)" src"("i':1), "+" / EQ('sign");")
  self~emit("ADDN" j"," j", 1;"); self~emit("CPYBLA" t"("j":1)," src"("i":1);"); self~emit("B" loop";")
  self~place(sign); self~emit("CMPBLA(B)" sg', " " / NEQ('bad");"); self~emit("CPYBLA" sg"," src"("i":1);"); self~emit("CMPNV(B)" j", 0 / EQ("loop");"); self~emit("CPYNV" after", 1;"); self~emit("B" loop";")
  self~place(done); self~emit("CMPNV(B)" j", 0 / EQ("bad");")
  self~emit("VERIFY" p"," t"(1:"j'), ".,0123456789";'); self~emit("CMPNV(B)" p", 0 / NEQ("bad");")
  self~emit("VERIFY" p"," t"(1:"j'), ".,";'); self~emit("CMPNV(B)" p", 0 / EQ("bad");")              /* no digit at all */
  self~emit("SCAN .TWO," t"(1:"j'), ".";'); self~emit("CMPNV(B) .TWO(2), 0 / HI("bad");"); self~emit("CPYNV" p", .TWO(1);")
  self~emit("SCAN .TWO," t"(1:"j'), ",";'); self~emit("CMPNV(B) .TWO(2), 0 / HI("bad");"); self~emit("CMPNV(B) .TWO(1), 0 / EQ("period");"); self~emit("CMPNV(B)" p", 0 / HI("bad");")
  self~emit("CVTEFN" r"," t"(1:"j"), X'00016B';"); self~emit("B" conv";")
  self~place(period); self~emit("CVTEFN" r"," t"(1:"j"), X'00014B';")
  self~place(conv); self~emit("CMPBLA(B)" sg', "-" / NEQ('ok");"); self~emit("SUBN" r", P'0'," r";"); self~emit("B" ok";")
  self~place(bad); self~message("RPG0105","A character representation of a numeric value is in error, in" name".",0)
  self~place(ok); return .RpgValue~number(r,31,9)
::method xPlain private                    /* characters in a variable of their own that a part can be taken of -> its name; they are v[5] long there */
  use arg v
  if v[6]==.nil & v[3]==1 & v[4]==v[5] & v[2]~pos("(")=0 then return v[2]
  t=self~fresh("C",v[5]); self~emit("CPYBLAP" t"(1:"v[5]")," self~xFixed(v)', " ";'); return t
::method xCopy private                     /* characters into a place of a variable -> the place behind them */
  use arg t,at,v
  if v[4]~datatype("W") then do
    if v[4]=0 then return at; src=self~xFixed(v); self~emit("CPYBLA" t"("at":"v[4]")," src";")
    if at~datatype("W") then return at+v[4]; p=self~fresh("B"); self~emit("ADDN" p"," at"," v[4]";"); return p
  end
  skip=self~fresh("@"); self~emit("CMPNV(B)" v[4]", 1 / LO("skip");"); self~emit("CPYBLA" t"("at":"v[4]")," v[2]"("v[3]":"v[4]");"); self~place(skip); p=self~fresh("B"); self~emit("ADDN" p"," at"," v[4]";"); return p
::method xConcat private
  use arg a,b
  a=self~xChar(a); b=self~xChar(b); m=a[5]+b[5]; if m>32767 then call fault "NOT_MODELLED","characters of" m "places in an expression","A string of the machine has 32,767 bytes at the most."
  if \a[4]~datatype("W") | a[2]~pos("(")>0 then nop; t=self~fresh("C",m); p=self~xCopy(t,1,self~xWhole(a)); p=self~xCopy(t,p,self~xWhole(b))
  if p~datatype("W") then return .array~of("C",t,1,p-1,m,.nil); n=self~fresh("B"); self~emit("SUBN" n"," p", 1;"); return .array~of("C",t,1,n,m,.nil)
::method xWhole private                    /* an element of an array is copied before a part of it is taken */
  use arg v
  if v[6]==.nil & v[2]~pos("(")>0 & v[4]~datatype("W") & \(v[3]==1 & v[4]=v[5]) then return .array~of("C",self~xPlain(v),1,v[5],v[5],.nil)
  return v
::method xInt private                      /* a whole number for a place or a length: a number, or a binary variable */
  use arg v
  v=self~xNum(v); if v~constant\==.nil then return v~constant%1
  b=self~fresh("B"); self~emit("CPYNV" b"," v~text";"); return b
::method xBif private                      /* built-in functions */
  expose tk tp fields files scope
  use arg name
  if wordpos(name,"%REPLACE %SCANRPL %SCANR %SCAN %CONCAT %XFOOT")>0 then return self~xText(name)
  if wordpos(name,"%DATE %DAYS %MONTHS %YEARS %DIFF %SUBDT")>0 then return self~xDate(name)
  if wordpos(name,"%DIV %REM %INT %INTH %DEC %DECH %DECPOS %MIN %MAX %CHECK %CHECKR")>0 then return self~xMore(name)
  if name=="%EOF" | name=="%FOUND" | name=="%EQUAL" then do          /* of the last READC or CHAIN of a subfile record */
    of=""; if self~xIs("(") then do; tp=tp+1; if \self~xIs(")") then do; of=tk[tp][2]~upper; tp=tp+1; end; self~xNeed(")"); end
    v=word(".EOF .FND .EQU",wordpos(name,"%EOF %FOUND %EQUAL")); fo=.nil; if of\=="" then fo=files[of]      /* with the name of a disk file: of that file */
    if fo\==.nil then if fo~device=="DISK" then v=v"."of; self~once(v,'DCL DD' v 'CHAR(1) STAT INIT("0");'); return .array~of("C",v,1,1,1,.nil)
  end
  if name=="%LEFT" | name=="%RIGHT" | name=="%XLATE" then return self~xString(name)
  if name=="%LOOKUP" then return self~xLookup
  if wordpos(name,"%TLOOKUP %TLOOKUPLT %TLOOKUPLE %TLOOKUPGT %TLOOKUPGE")>0 then return self~xTableLookup(name)
  if name=="%ADDR" then do                       /* the place of a field: modelled as a parameter of a procedure of the host, which gets the bytes of the field */
    self~xNeed("("); if tp>tk~items then call fault "BAD_OPERAND","%ADDR needs a name"; w=tk[tp][2]; tp=tp+1; f=fields[w]; if tk[tp-1][1]\=="I" | f==.nil then call fault "UNDEFINED_LABEL","%ADDR:" w "is not defined"; self~xNeed(")")
    if f~type\=="C" | f~elements>0 | f~varying | f~frame\=="" then call fault "NOT_MODELLED","%ADDR of" w,"Modelled: %ADDR of a field of characters of fixed length that stands alone, or of a data structure."
    return .array~of("A",w)
  end
  if name=="%PARMS" then do                      /* how many parameters the caller passed to the program */
    if self~xIs("(") then do; tp=tp+1; self~xNeed(")"); end
    if scope\=="" then call fault "NOT_MODELLED","%PARMS in the procedure" scope,"Modelled: %PARMS in the program itself, for its own parameters."
    t=self~fresh("B"); self~emit("STPLLEN" t";"); return .RpgValue~number(t,9,0)
  end
  if name=="%ERROR" then do; if self~xIs("(") then do; tp=tp+1; self~xNeed(")"); end; self~once(".ERR",'DCL DD .ERR CHAR(1) STAT INIT("0");'); return .array~of("C",".ERR",1,1,1,.nil); end
  if name=="%STATUS" then do; if self~xIs("(") then do; tp=tp+1; self~xNeed(")"); end; self~statusField; return .RpgValue~number(".ST",5,0); end
  if wordpos(name,"%TRIM %TRIML %TRIMR %SUBST %ABS %LEN %SCAN %EDITC %CHAR %ELEM %SIZE")=0 then call fault "NOT_MODELLED","the built-in function" name,"Modelled: %TRIM %TRIML %TRIMR %SUBST %ABS %LEN %SIZE %ELEM %SCAN %EDITC %CHAR %STATUS %DIV %REM %INT %INTH %DEC %DECH %DECPOS %MIN %MAX %CHECK %CHECKR %DATE %DAYS %MONTHS %YEARS %DIFF %SUBDT %REPLACE %SCANRPL %SCANR %CONCAT %XFOOT %LEFT %RIGHT %XLATE."
  self~xNeed("(")
  if name=="%ELEM" | name=="%SIZE" then do
    if tp>tk~items then call fault "BAD_OPERAND",name "needs a name"; w=tk[tp][2]; tp=tp+1; f=fields[w]; if tk[tp-1][1]\=="I" | f==.nil then call fault "UNDEFINED_LABEL",name":" w "is not defined"; self~xNeed(")")
    if name=="%ELEM" then do; if f~elements=0 then call fault "BAD_OPERAND","%ELEM:" w "is no array"; return self~value(f~elements); end
    if f~type=="K" then call fault "BAD_OPERAND","%SIZE of the constant" w; return self~value(f~size+2*f~varying)
  end
  a=.array~new; do forever; a~append(self~xOr); if self~xIs(":") then do; tp=tp+1; iterate; end; leave; end; self~xNeed(")")
  most=word("0 1 1 1 3 1 1 2 2 1",1+wordpos(name,"%TRIM %TRIML %TRIMR %SUBST %ABS %LEN %SCAN %EDITC %CHAR")); if most=0 then call fault "NOT_MODELLED","the built-in function" name,"Modelled: %TRIM %TRIML %TRIMR %SUBST %ABS %LEN %SIZE %ELEM %SCAN %EDITC %CHAR %STATUS %DIV %REM %INT %INTH %DEC %DECH %DECPOS %MIN %MAX %CHECK %CHECKR %DATE %DAYS %MONTHS %YEARS %DIFF %SUBDT %REPLACE %SCANRPL %SCANR %CONCAT %XFOOT %LEFT %RIGHT %XLATE."
  if a~items>most | name=="%SUBST" & a~items<2 | wordpos(name,"%SCAN %EDITC")>0 & a~items<2 then call fault "BAD_OPERAND",name "with" a~items "argument(s)"
  select case name
    when "%ABS" then do; v=self~xNum(a[1]); if v~constant\==.nil then return self~value(v~constant~abs); t=self~fresh("N",31,v~decimals); plus=self~fresh("@"); self~emit("CPYNV" t"," v~text";"); self~emit("CMPNV(B)" t", 0 / NLO("plus");"); self~emit("NEG(S)" t";"); self~place(plus); return .RpgValue~number(t,v~digits,v~decimals); end
    when "%CHAR" then do                        /* a number as its digits: no leading zeros, a minus in front, the decimal point of the field */
      v=a[1]; if self~xKind(v)=="D" then return self~dateChars(v); if self~xKind(v)=="C" | self~xKind(v)=="L" then return self~xChar(v); v=self~xNum(v)
      e=self~edited(v,"3"); w=e[2]; r=e[1]~left(e[1]~pos("(")-1); t=self~fresh("C",w+1); p=self~fresh("B"); n=self~fresh("B"); plus=self~fresh("@")
      self~emit("CPYBLA" t'(1:1), " ";'); self~emit("CPYBLA" t"(2:"w")," r"(1:"w");"); self~emit("VERIFY" p"," t"(1:"w+1'), " ";')
      self~emit("CMPNV(B)" v~text", 0 / NLO("plus");"); self~emit("SUBN(S)" p", 1;"); self~emit("CPYBLA" t"("p':1), "-";'); self~place(plus)
      self~emit("SUBN" n"," w+2"," p";"); return .array~of("C",t,p,n,w+1,.nil)
    end
    when "%LEN" then do; v=a[1]; if self~xKind(v)=="N" then return self~value(v~digits); v=self~xChar(v); if v[4]~datatype("W") then return self~value(v[4]); return .RpgValue~number(v[4],9,0); end
    when "%SCAN" then do; x=self~xChar(a[1]); y=self~xChar(a[2]); if \x[4]~datatype("W") | \y[4]~datatype("W") then call fault "NOT_MODELLED","%SCAN with characters whose length the program finds while it runs"; if x[4]=0 then call fault "BAD_OPERAND","%SCAN for nothing"; n=self~fresh("B"); self~emit("SCAN" n"," self~xFixed(y)"," self~xFixed(x)";"); return .RpgValue~number(n,9,0); end
    when "%EDITC" then do; v=self~xNum(a[1]); x=self~xChar(a[2]); if x[6]==.nil then call fault "BAD_OPERAND","the edit code of %EDITC is a literal"; if x[6]~length\=1 then call fault "BAD_OPERAND","'"||x[6]"' is no edit code"; e=self~edited(v,x[6]~upper); return .array~of("C",e[1]~left(e[1]~pos("(")-1),1,e[2],e[2],.nil); end
    when "%SUBST" then do                       /* a part of what the characters hold now: the start lies inside, and the part does not go past the end */
      v=self~xChar(a[1]); p=self~xPlain(self~xPadded(v)); m=v[5]; cur=v[4]; from=self~xInt(a[2]); known=(from~datatype("W") & cur~datatype("W"))
      if a~items=3 then n=self~xInt(a[3]); else if known then n=cur-from+1; else do; n=self~fresh("B"); self~emit("SUBN" n"," cur"," from";"); self~emit("ADDN(S)" n", 1;"); end
      if from~datatype("W") then if from<1 then call fault "OUTSIDE_ARRAY","%SUBST begins at place" from
      if n~datatype("W") then if n<0 then call fault "OUTSIDE_ARRAY","%SUBST takes" n "characters"
      if known then if from>cur then call fault "OUTSIDE_ARRAY","%SUBST begins at place" from", and there are" cur "characters"
      if known & n~datatype("W") then do; if from+n-1>cur then call fault "OUTSIDE_ARRAY","%SUBST takes" n "characters from place" from", and there are" cur; return .array~of("C",p,from,n,m,.nil); end
      bad=self~fresh("@"); ok=self~fresh("@"); e=self~fresh("B")
      if \from~datatype("W") then self~emit("CMPNV(B)" from", 1 / LO("bad");"); if \known then self~emit("CMPNV(B)" from"," cur "/ HI("bad");"); if \n~datatype("W") then self~emit("CMPNV(B)" n", 0 / LO("bad");")
      self~emit("ADDN" e"," from"," n";"); self~emit("SUBN(S)" e", 1;"); self~emit("CMPNV(B)" e"," cur "/ NHI("ok");"); self~place(bad); self~message("RPG0100","A place or length is outside of the string.",0); self~place(ok)
      if n~datatype("W") then do; x=self~fresh("B"); self~emit("CPYNV" x"," n";"); n=x; end; return .array~of("C",p,from,n,m,.nil)
    end
    otherwise do                               /* the three that take blanks away */
      v=self~xChar(a[1]); m=v[5]; p=self~xPlain(self~xPadded(v)); n=self~fresh("B"); from=self~fresh("B"); self~emit("CPYNV" from", 1;")
      if name=="%TRIML" then self~emit("CPYNV" n"," m";"); else self~emit("TRIML" n"," p"(1:"m'), " ";')
      if name\=="%TRIMR" then do; some=self~fresh("@"); done=self~fresh("@"); f=self~fresh("B"); self~emit("VERIFY" f"," p"(1:"m'), " ";'); self~emit("CMPNV(B)" f", 0 / NEQ("some");"); self~emit("CPYNV" n", 0;"); self~emit("B" done";"); self~place(some); self~emit("CPYNV" from"," f";"); self~emit("SUBN(S)" n"," f";"); self~emit("ADDN(S)" n", 1;"); self~place(done); end
      return .array~of("C",p,from,n,m,.nil)
    end
  end
::method xRun private                      /* characters as a variable with blanks behind them, and a variable with how many they are */
  use arg v
  v=self~xChar(v); p=self~xPlain(self~xPadded(v)); l=self~fresh("B"); self~emit("CPYNV" l"," v[4]";"); return .array~of(p,l,v[5],v[4])
::method xVar private                      /* a whole number in a variable */
  use arg v
  n=self~xInt(v); if \n~datatype("W") then return n; b=self~fresh("B"); self~emit("CPYNV" b"," n";"); return b
::method xPart private                     /* n characters from place b of p to place a of t; n can be 0 or less */
  use arg t,a,p,b,n
  skip=self~fresh("@"); self~emit("CMPNV(B)" n", 1 / LO("skip");"); self~emit("CPYBLA" t"("a":"n")," p"("||b":"n");"); self~place(skip)
::method xRange private                    /* a place to begin at and a length inside of ls characters, or status 100 -> the length */
  use arg a,from,ls,st
  bad=self~fresh("@"); ok=self~fresh("@"); ln=self~fresh("B"); e=self~fresh("B")
  self~emit("CMPNV(B)" st", 1 / LO("bad");"); self~emit("CMPNV(B)" st"," ls "/ HI("bad");")
  if a~items>from then do; self~emit("CPYNV" ln"," self~xInt(a[from+1])";"); self~emit("CMPNV(B)" ln", 0 / LO("bad");"); self~emit("ADDN" e"," st"," ln";"); self~emit("SUBN(S)" e", 1;"); self~emit("CMPNV(B)" e"," ls "/ NHI("ok");"); end
  else do; self~emit("SUBN" ln"," ls"," st";"); self~emit("ADDN(S)" ln", 1;"); self~emit("B" ok";"); end
  self~place(bad); self~message("RPG0100","A place or length is outside of the string.",0); self~place(ok); return ln
::method xText private                     /* built-in functions since dev31: the lengths are found while the program runs */
  expose tk tp fields
  use arg name
  self~xNeed("(")
  if name=="%XFOOT" then do                     /* the sum of the elements of an array of numbers */
    if tp>tk~items then call fault "BAD_OPERAND","%XFOOT needs an array"; w=tk[tp][2]; g=fields[w]; tp=tp+1; self~xNeed(")")
    if g==.nil then call fault "UNDEFINED_LABEL",w "is not defined"; if g~elements=0 | g~type\=="N" then call fault "BAD_OPERAND","%XFOOT adds up an array of numbers, and" w "is none"
    t=self~fresh("N",31,g~decimals); i=self~fresh("B"); top=self~fresh("@"); self~emit("CPYNV" t", 0;"); self~emit("CPYNV" i", 1;"); self~place(top); self~emit("ADDN(S)" t"," g~name"("i");"); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," g~elements "/ NHI("top");")
    return .RpgValue~number(t,min(30,g~length+g~elements~length),g~decimals)
  end
  a=.array~new; do forever; a~append(self~xOr); if self~xIs(":") then do; tp=tp+1; iterate; end; leave; end; self~xNeed(")"); n=a~items
  lo=word("2 3 2 2 2",wordpos(name,"%REPLACE %SCANRPL %SCANR %SCAN %CONCAT")); hi=word("4 5 4 4 99",wordpos(name,"%REPLACE %SCANRPL %SCANR %SCAN %CONCAT"))
  if n<lo | n>hi then call fault "BAD_OPERAND",name "with" n "argument(s)"
  select case name
    when "%CONCAT" then do                      /* the values with the first one between them */
      r=self~xChar(a[2]); do k=3 to n; r=self~xConcat(self~xConcat(r,a[1]),a[k]); end; return r
    end
    when "%SCAN","%SCANR" then do               /* the first or the last place where the characters stand, 0 when they stand nowhere */
      x=self~xChar(a[1]); y=self~xChar(a[2]); if x[6]\==.nil then if x[4]=0 then call fault "BAD_OPERAND",name "for nothing"
      if name=="%SCAN" & n=2 & x[4]~datatype("W") & y[4]~datatype("W") then do; r=self~fresh("B"); if y[4]=0 then do; self~emit("CPYNV" r", 0;"); return .RpgValue~number(r,9,0); end; self~emit("SCAN" r"," self~xFixed(y)"," self~xFixed(x)";"); return .RpgValue~number(r,9,0); end
      x=self~xRun(x); y=self~xRun(y); r=self~fresh("B"); i=self~fresh("B"); last=self~fresh("B"); done=self~fresh("@"); top=self~fresh("@"); hit=self~fresh("@"); self~emit("CPYNV" r", 0;")
      if n=2 then do; st=1; ln=y[2]; end; else do; st=self~xVar(a[3]); ln=self~xRange(a,3,y[2],st); end
      nothing=self~fresh("@"); self~emit("CMPNV(B)" x[2]", 1 / NLO("nothing");"); self~message("RPG0100","The characters to look for are none.",0); self~place(nothing)
      self~emit("ADDN" last"," st"," ln";"); self~emit("SUBN(S)" last"," x[2]";")               /* the last place where they can begin */
      if name=="%SCAN" then self~emit("CPYNV" i"," st";"); else self~emit("CPYNV" i"," last";")
      self~place(top); if name=="%SCAN" then self~emit("CMPNV(B)" i"," last "/ HI("done");"); else self~emit("CMPNV(B)" i"," st "/ LO("done");")
      self~emit("CMPBLA(B)" y[1]"("i":"||x[2]")," x[1]"(1:"||x[2]") / EQ("hit");"); self~emit(word("ADDN(S) SUBN(S)",1+(name=="%SCANR")) i", 1;"); self~emit("B" top";")
      self~place(hit); self~emit("CPYNV" r"," i";"); self~place(done); return .RpgValue~number(r,9,0)
    end
    when "%REPLACE" then do                     /* the source with a part of it replaced: %REPLACE(new : source : place : length) */
      x=self~xRun(a[1]); y=self~xRun(a[2]); m=x[3]+y[3]; if m>1024 then call fault "NOT_MODELLED","%REPLACE with" m "characters"
      st=1; if n>2 then st=self~xVar(a[3]); bad=self~fresh("@"); ok=self~fresh("@"); ln=self~fresh("B"); e=self~fresh("B")
      self~emit("ADDN" e"," y[2]", 1;"); if n>2 then do; self~emit("CMPNV(B)" st", 1 / LO("bad");"); self~emit("CMPNV(B)" st"," e "/ HI("bad");"); end       /* the place can be the one behind the end */
      if n=4 then do; self~emit("CPYNV" ln"," self~xInt(a[4])";"); self~emit("CMPNV(B)" ln", 0 / LO("bad");"); end
      /* e is now: with a length, what is left behind the part (less than 0: the part goes past the end); without one, the characters from the place on */
      if n=4 then do; self~emit("SUBN" e"," y[2]"," st";"); self~emit("ADDN(S)" e", 1;"); self~emit("SUBN(S)" e"," ln";"); self~emit("CMPNV(B)" e", 0 / NLO("ok");"); end
      else do; self~emit("SUBN" e"," y[2]"," st";"); self~emit("ADDN(S)" e", 1;"); self~emit("CPYNV" ln"," x[2]";"); short=self~fresh("@"); self~emit("CMPNV(B)" ln"," e "/ NHI("short");"); self~emit("CPYNV" ln"," e";"); self~place(short); self~emit("SUBN(S)" e"," ln";"); self~emit("B" ok";"); end
      self~place(bad); self~message("RPG0100","A place or length is outside of the string.",0); self~place(ok)
      t=self~fresh("C",m); n1=self~fresh("B"); at=self~fresh("B"); from=self~fresh("B"); total=self~fresh("B")
      self~emit("SUBN" n1"," st", 1;"); self~xPart(t,1,y[1],1,n1); self~xPart(t,st,x[1],1,x[2]); self~emit("ADDN" at"," st"," x[2]";"); self~emit("ADDN" from"," st"," ln";"); self~xPart(t,at,y[1],from,e)
      self~emit("ADDN" total"," n1"," x[2]";"); self~emit("ADDN(S)" total"," e";"); return .array~of("C",t,1,total,m,.nil)
    end
    otherwise do                               /* %SCANRPL(look for : put there : source : place : length): every one inside of the part is replaced */
      x=self~xRun(a[1]); z=self~xRun(a[2]); y=self~xRun(a[3]); least=1; if x[4]~datatype("W") then least=max(1,x[4])
      m=min(1024,y[3]+(y[3]%least)*max(0,z[3]-least)); t=self~fresh("C",m); i=self~fresh("B"); o=self~fresh("B"); last=self~fresh("B"); e=self~fresh("B"); one=self~fresh("B"); self~emit("CPYNV" one", 1;")
      nothing=self~fresh("@"); self~emit("CMPNV(B)" x[2]", 1 / NLO("nothing");"); self~message("RPG0100","The characters to look for are none.",0); self~place(nothing)
      if n=3 then do; st=1; ln=y[2]; end; else do; st=self~xVar(a[4]); ln=self~xRange(a,4,y[2],st); end
      top=self~fresh("@"); hit=self~fresh("@"); rest=self~fresh("@"); long=self~fresh("@"); fits=self~fresh("@")
      self~emit("SUBN" o"," st", 1;"); self~xPart(t,1,y[1],1,o); self~emit("ADDN(S)" o", 1;"); self~emit("CPYNV" i"," st";"); self~emit("ADDN" last"," st"," ln";"); self~emit("SUBN(S)" last"," x[2]";")
      self~place(top); self~emit("CMPNV(B)" i"," last "/ HI("rest");")
      self~emit("CMPBLA(B)" y[1]"("i":"||x[2]")," x[1]"(1:"||x[2]") / EQ("hit");"); self~emit("CMPNV(B)" o"," m "/ HI("long");"); self~xPart(t,o,y[1],i,one); self~emit("ADDN(S)" o", 1;"); self~emit("ADDN(S)" i", 1;"); self~emit("B" top";")
      self~place(hit); self~emit("ADDN" e"," o"," z[2]";"); self~emit("CMPNV(B)" e"," m+1 "/ HI("long");"); self~xPart(t,o,z[1],1,z[2]); self~emit("ADDN(S)" o"," z[2]";"); self~emit("ADDN(S)" i"," x[2]";"); self~emit("B" top";")
      self~place(long); self~message("ASM0002","The result of %SCANRPL is longer than" m "characters, which is not modelled.",0)
      self~place(rest); self~emit("SUBN" e"," y[2]"," i";"); self~emit("ADDN(S)" e", 1;"); self~emit("ADDN" last"," o"," e";"); self~emit("CMPNV(B)" last"," m+1 "/ HI("long");"); self~xPart(t,o,y[1],i,e)
      self~emit("CMPNV(B)" e", 0 / NLO("fits");"); self~emit("CPYNV" e", 0;"); self~place(fits); self~emit("ADDN(S)" o"," e";"); self~emit("SUBN(S)" o", 1;"); return .array~of("C",t,1,o,m,.nil)
    end
  end
/* %LOOKUP(value : array : start : count) -> the index of the first element that is equal, or 0.  IBM: the search begins at start, 1 without it,
 * and takes count elements, the rest of the array without it.  An element outside of the array is status 121, as with any index. */
::method xLookup private
  expose tk tp fields
  self~xNeed("("); v=self~xOr; self~xNeed(":")
  if tp>tk~items then call fault "BAD_OPERAND","%LOOKUP ends where its array should stand"
  w=tk[tp][2]; if tk[tp][1]=="S" | tk[tp][1]=="N" then call fault "BAD_OPERAND","%LOOKUP: the second parameter is" w", and no array"; tp=tp+1
  f=fields[w]; if f==.nil then call fault "UNDEFINED_LABEL","%LOOKUP:" w "is not defined"; if f~elements=0 | f~table then call fault "BAD_OPERAND","%LOOKUP:" w "is no array","A table is searched with %TLOOKUP."
  if \f~varying then self~value(w",1"); from=.nil; count=.nil         /* an array of varying length (dev54): what lies behind the length of an element is blank, and RPG compares characters with blanks behind the shorter one */
  if self~xIs(":") then do; tp=tp+1; from=self~xNum(self~xOr); if self~xIs(":") then do; tp=tp+1; count=self~xNum(self~xOr); end; end
  self~xNeed(")")
  do x over .array~of(from,count); if x\==.nil then do; if x~decimals>0 then call fault "BAD_OPERAND","%LOOKUP: the start and the number of elements are whole numbers"; if x~constant\==.nil then if x~constant<1 | x~constant>f~elements then call fault "BAD_OPERAND","%LOOKUP in" w "with" x~constant", and the array has" f~elements "elements"; end; end
  if f~type=="N" then do; if self~xKind(v)\=="N" & self~xKind(v)\=="Z" then call fault "BAD_OPERAND","%LOOKUP looks for characters in" w", an array of numbers"; a=self~xNum(v)~text; end
  else do; if self~xKind(v)\=="C" then call fault "BAD_OPERAND","%LOOKUP looks for a number in" w", an array of characters"; a=self~xFixed(self~xPadded(self~xChar(v))); end
  i=self~fresh("B"); last=self~fresh("B"); r=self~fresh("B"); top=self~fresh("@"); hit=self~fresh("@"); out=self~fresh("@")
  if from==.nil then self~emit("CPYNV" i", 1;"); else self~emit("CPYNV" i"," from~text";")
  if count==.nil then self~emit("CPYNV" last"," f~elements";"); else do; self~emit("ADDN" last"," i"," count~text";"); self~emit("SUBN(S)" last", 1;"); end
  self~place(top)
  if f~type=="N" then self~emit("CMPNV(B)" w"("i")," a "/ EQ("hit");"); else self~emit("CMPBLAP(B)" w"("i")," a', " " / EQ('hit");")
  self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," last "/ NHI("top");"); self~emit("CPYNV" r", 0;"); self~emit("B" out";")
  self~place(hit); self~emit("CPYNV" r"," i";"); self~place(out)
  return .RpgValue~number(r,9,0)
/* %TLOOKUPxx(value : table : other table) -> '1' when an element is found; both tables then stand at that place, and keep their place when
 * none is found.  IBM: when several elements are equal to the value, the first; LT and GT take the element nearest to the value and need a
 * table with ASCEND or DESCEND, as LE and GE do. */
::method xTableLookup private
  expose tk tp fields
  use arg name
  self~xNeed("("); v=self~xOr; self~xNeed(":"); names=.array~new
  do forever
    if tp>tk~items then call fault "BAD_OPERAND",name "ends where a table should stand"
    w=tk[tp][2]; if tk[tp][1]=="S" | tk[tp][1]=="N" then call fault "BAD_OPERAND",name":" w "is no table"; tp=tp+1
    f=fields[w]; if f==.nil then call fault "UNDEFINED_LABEL",name":" w "is not defined"; if \f~table then call fault "BAD_OPERAND",name":" w "is no table","A table is an array whose name begins with TAB; an array is searched with %LOOKUP."
    names~append(w); if names~items=1 & self~xIs(":") then do; tp=tp+1; iterate; end; leave
  end
  self~xNeed(")")
  w=names[1]; f=fields[w]; kind=substr(name,9)
  if kind\=="" & f~sequence=="" then call fault "BAD_OPERAND",name "needs a table with ASCEND or DESCEND:" w
  if names~items=2 then if fields[names[2]]~elements<f~elements then call fault "NOT_MODELLED",name "with the table" names[2]", which has fewer elements than" w
  if f~type=="N" then do; if self~xKind(v)\=="N" & self~xKind(v)\=="Z" then call fault "BAD_OPERAND",name "looks for characters in" w", a table of numbers"; a=self~xNum(v)~text; end
  else do; if self~xKind(v)\=="C" then call fault "BAD_OPERAND",name "looks for a number in" w", a table of characters"; a=self~xFixed(self~xPadded(self~xChar(v))); end
  do t over names; self~value(t); end                 /* the current place of each table is declared */
  i=self~fresh("B"); hit=self~fresh("B"); top=self~fresh("@"); next=self~fresh("@"); take=self~fresh("@"); same=self~fresh("@"); done=self~fresh("@"); out=self~fresh("@"); flag=self~fresh("C",1)
  if f~type=="N" then test="CMPNV(B)" w"("i")," a "/"; else test="CMPBLAP(B)" w"("i")," a', " " /'
  below=(kind=="LT" | kind=="LE"); above=(kind=="GT" | kind=="GE"); withEqual=(kind=="" | kind=="LE" | kind=="GE")
  first=((above & f~sequence=="A") | (below & f~sequence=="D"))        /* the first element on that side is the nearest; otherwise the last */
  self~emit("CPYNV" i", 1;"); self~emit("CPYNV" hit", 0;"); self~place(top)
  if withEqual then self~emit(test "EQ("same");")
  if below then self~emit(test "LO("take");"); if above then self~emit(test "HI("take");")
  self~emit("B" next";")
  self~place(take); self~emit("CPYNV" hit"," i";"); if first then self~emit("B" done";"); else self~emit("B" next";")
  self~place(same); self~emit("CPYNV" hit"," i";"); self~emit("B" done";")
  self~place(next); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," f~elements "/ NHI("top");")
  self~place(done); self~emit("CPYBLA" flag', "0";'); self~emit("CMPNV(B)" hit", 0 / EQ("out");")
  do t over names; self~emit("CPYNV .T."t"," hit";"); end
  self~emit("CPYBLA" flag', "1";'); self~place(out)
  return .array~of("C",flag,1,1,1,.nil)
::method xMore private                     /* built-in functions since dev29 */
  expose tk tp
  use arg name
  self~xNeed("("); a=.array~new; do forever; a~append(self~xOr); if self~xIs(":") then do; tp=tp+1; iterate; end; leave; end; self~xNeed(")")
  n=a~items; want=word("2 2 1 1 3 3 1 0 0 0 0",wordpos(name,"%DIV %REM %INT %INTH %DEC %DECH %DECPOS %MIN %MAX %CHECK %CHECKR"))
  if want>0 & n\=want & \(name=="%DEC" & n=1) then call fault "BAD_OPERAND",name "with" n "argument(s); it takes" want,"%DEC and %DECH of a number take the digits and the decimal positions too."
  select case name
    when "%DIV","%REM" then do                  /* whole numbers: the quotient without its decimal places, or what is left; a division by zero is status 102 */
      x=self~xNum(a[1]); y=self~xNum(a[2]); if x~decimals>0 | y~decimals>0 then call fault "BAD_OPERAND",name "takes numbers without decimal positions"
      if y~constant\==.nil then if y~constant=0 then call fault "BAD_OPERAND",name "by the literal 0"
      t=self~fresh("N",31,0); self~emit(word("DIV REM",1+(name=="%REM")) t"," x~text"," y~text";"); if name=="%DIV" then return .RpgValue~number(t,x~digits,0); return .RpgValue~number(t,y~digits,0)
    end
    when "%INT","%INTH" then do                 /* a whole number: the decimal places are cut, or half adjusted */
      if self~xKind(a[1])=="C" then a[1]=self~xCharNumber(a[1],name)
      if self~xKind(a[1])\=="N" then call fault "NOT_MODELLED",name "of a date","Modelled:" name "of a number, and of characters."
      x=a[1]; if x~decimals=0 then return x; t=self~fresh("N",31,0); self~emit("CPYNV"copies("(R)",name=="%INTH") t"," x~text";"); return .RpgValue~number(t,min(20,x~digits-x~decimals+(name=="%INTH")),0)
    end
    when "%DEC","%DECH" then do                 /* a number of so many digits: more whole digits than it has is status 103 */
      if name=="%DEC" & a~items=1 then if self~xKind(a[1])=="N" then return a[1]   /* %DEC of a number alone keeps its digits and decimal positions */
      if a~items<3 then call fault "BAD_OPERAND",name "needs the digits and the decimal positions:" name"(value : digits : decimal positions)"
      if self~xKind(a[1])=="C" then a[1]=self~xCharNumber(a[1],name)
      if self~xKind(a[1])\=="N" then call fault "NOT_MODELLED",name "of a date","Modelled:" name "of a number, and of characters."
      x=a[1]; d=self~xNum(a[2])~constant; q=self~xNum(a[3])~constant; if d==.nil | q==.nil then call fault "BAD_OPERAND","the digits and decimal positions of" name "are literals"
      if \d~datatype("W") | \q~datatype("W") then call fault "BAD_OPERAND",name "with" d "digits and" q "decimal positions"; if d<1 | d>30 | q<0 | q>d then call fault "BAD_OPERAND",name "with" d "digits and" q "decimal positions","1 to 30 digits here, and not more decimal positions than digits."
      t=self~fresh("N",31,q); self~emit("CPYNV"copies("(R)",name=="%DECH") t"," x~text";")
      if x~digits-x~decimals+(name=="%DECH")>d-q then do; bad=self~fresh("@"); ok=self~fresh("@"); self~emit("CMPNV(B)" t", P'"10**(d-q)"' / NLO("bad");"); self~emit("CMPNV(B)" t", P'-"10**(d-q)"' / HI("ok");"); self~place(bad); self~message("RPG0103","The result is too large for" name".",0); self~place(ok); end
      return .RpgValue~number(t,d,q)
    end
    when "%DECPOS" then do; x=self~xNum(a[1]); return self~value(x~decimals); end
    when "%MIN","%MAX" then do                  /* the smallest or the largest: of numbers, or of characters with blanks behind the shorter ones */
      if n<2 then call fault "BAD_OPERAND",name "takes two values or more"; turn=word("NLO NHI",1+(name=="%MAX"))
      if self~xKind(a[1])=="N" | self~xKind(a[1])=="Z" then do
        q=0; w=0; do x over a; x=self~xNum(x); q=max(q,x~decimals); w=max(w,x~digits-x~decimals); end; if w+q>30 then call fault "NOT_MODELLED",name "of numbers that need" w+q "digits together"
        t=self~fresh("N",31,q); k=0; do x over a; x=self~xNum(x); k=k+1; if k=1 then do; self~emit("CPYNV" t"," x~text";"); iterate; end; keep=self~fresh("@"); self~emit("CMPNV(B)" x~text"," t "/" turn"("keep");"); self~emit("CPYNV" t"," x~text";"); self~place(keep); end
        return .RpgValue~number(t,w+q,q)
      end
      m=0; do x over a; x=self~xChar(x); m=max(m,x[5]); end; t=self~fresh("C",m); l=self~fresh("B"); k=0
      do x over a
        x=self~xChar(x); k=k+1; f=self~xFixed(x); keep=self~fresh("@")
        if k>1 then self~emit("CMPBLAP(B)" f"," t"(1:"m'), " " /' turn"("keep");"); self~emit("CPYBLAP" t"(1:"m")," f', " ";'); self~emit("CPYNV" l"," x[4]";"); self~place(keep)
      end
      return .array~of("C",t,1,l,m,.nil)
    end
    otherwise do                               /* %CHECK and %CHECKR: the first or the last place of the base that holds a character which is not in the list; 0 when there is none */
      if n<2 | n>3 then call fault "BAD_OPERAND",name "with" n "argument(s); it takes 2 or 3"
      c=self~xChar(a[1]); if \c[4]~datatype("W") then call fault "NOT_MODELLED",name "with a list of characters whose length the program finds while it runs"; if c[4]=0 then call fault "BAD_OPERAND",name "with an empty list of characters"
      list=self~xFixed(c); b=self~xChar(a[2]); p=self~xPlain(self~xPadded(b)); len=b[4]; r=self~fresh("B"); done=self~fresh("@"); self~emit("CPYNV" r", 0;")
      if len~datatype("W") then do; if len=0 then return .RpgValue~number(r,9,0); end; else self~emit("CMPNV(B)" len", 1 / LO("done");")
      st=0; if n=3 then do; st=self~xVar(a[3]); rest=self~xRange(a,3,len,st); end     /* a place to begin at, inside of the base, or status 100 */
      if name=="%CHECK" then do
        if n=3 then do; self~emit("VERIFY" r"," p"("st":"rest")," list";"); self~emit("CMPNV(B)" r", 0 / EQ("done");"); self~emit("ADDN(S)" r"," st";"); self~emit("SUBN(S)" r", 1;"); end
        else self~emit("VERIFY" r"," p"(1:"len")," list";")
        self~place(done); return .RpgValue~number(r,9,0)
      end
      i=self~fresh("B"); top=self~fresh("@"); f=self~fresh("B"); self~emit("CPYNV" i"," word(len st,1+(n=3))";"); self~place(top); self~emit("VERIFY" f"," p"("i":1)," list";"); hit=self~fresh("@"); self~emit("CMPNV(B)" f", 0 / EQ("hit");"); self~emit("CPYNV" r"," i";"); self~emit("B" done";"); self~place(hit); self~emit("SUBN(S)" i", 1;"); self~emit("CMPNV(B)" i", 1 / NLO("top");"); self~place(done)
      return .RpgValue~number(r,9,0)
    end
  end
::method xString private                   /* %LEFT, %RIGHT and %XLATE */
  expose tk tp
  use arg name
  self~xNeed("("); a=.array~new; do forever; a~append(self~xOr); if self~xIs(":") then do; tp=tp+1; iterate; end; leave; end; self~xNeed(")"); k=a~items
  if name=="%XLATE" then do
    if k<3 | k>4 then call fault "BAD_OPERAND",name "with" k "argument(s); it takes 3 or 4"
    f=self~xChar(a[1]); t=self~xChar(a[2]); if \f[4]~datatype("W") | \t[4]~datatype("W") then call fault "NOT_MODELLED",name "with lists of characters whose length the program finds while it runs"
    n=min(f[4],t[4]); if n=0 then call fault "BAD_OPERAND",name "with an empty list of characters"          /* a character of the first list with none in the second one stays */
    from=self~xPlain(self~xPadded(f)); to=self~xPlain(self~xPadded(t)); x=self~xRun(a[3]); m=x[3]; r=self~fresh("C",m); self~emit("CPYBLAP" r"(1:"m")," x[1]"(1:"m'), " ";')
    st=1; if k=4 then st=self~xVar(a[4]); else st=self~xVar(self~value("1")); ln=self~xRange(a,4,x[2],st); skip=self~fresh("@")
    self~emit("CMPNV(B)" ln", 1 / LO("skip");"); self~emit("XLATE" r"("st":"ln")," r"("st":"ln")," from"(1:"n")," to"(1:"n");"); self~place(skip)
    return .array~of("C",r,1,x[4],m,.nil)
  end
  if k\=2 then call fault "BAD_OPERAND",name "with" k "argument(s); it takes 2"
  v=self~xChar(a[1]); p=self~xPlain(self~xPadded(v)); m=v[5]; cur=v[4]; n=self~xVar(a[2]); bad=self~fresh("@"); ok=self~fresh("@")
  self~emit("CMPNV(B)" n", 0 / LO("bad");"); self~emit("CMPNV(B)" n"," cur "/ NHI("ok");"); self~place(bad); self~message("RPG0100","A place or length is outside of the string.",0); self~place(ok)
  from=1; if name=="%RIGHT" then do; from=self~fresh("B"); self~emit("SUBN" from"," cur"," n";"); self~emit("ADDN(S)" from", 1;"); end
  return .array~of("C",p,from,n,m,.nil)
::method xPadded private                   /* characters whose length the program finds while it runs, as all their places with blanks behind */
  use arg v
  if v[4]~datatype("W") then return v
  f=self~xFixed(v); return .array~of("C",f~left(f~pos("(")-1),1,v[5],v[5],.nil)
::method assignText private                /* an assignment that an operation implies: FOR */
  use arg c,text
  n=c~copy; n~op="EVAL"; n~two=text; n~result=""; n~one=""; n~adjust=""
  self~assign(n)
::method assign private                    /* EVAL: target = expression.  A number that does not fit is an error here, RPG's status 103 */
  expose tk tp ends vary
  use arg c
  self~none(c,"H"); if c~result\=="" then call fault "BAD_OPERAND","EVAL takes an expression, and no result field"
  two=c~two; e=two~pos("=")                    /* n += 3 is n = n + (3) */
  if e>2 then if pos(two~substr(e-1,1),"+-*/")>0 & two~left(e-2)~pos("'")=0 & two~left(e-2)~verify("+-*/=<>","M")=0 then two=two~left(e-2)~strip "=" two~left(e-2)~strip two~substr(e-1,1) "("two~substr(e+1)~strip")"
  tk=self~xTokens(two); tp=1; if tk~items<3 | tk[1][1]\=="I" then call fault "BAD_OPERAND","EVAL needs a field, =, and an expression"
  if tk[1][2]=="%SUBST" then do                 /* the value goes into that part of the field: blanks behind it, or cut off */
    if c~op=="EVALR" | c~adjust\=="" | two\==c~two then call fault "NOT_MODELLED","%SUBST as a target with EVALR, an extender or +=","Modelled: %SUBST(field:start:length) = characters."
    tp=2; self~substTarget; return
  end
  w=tk[1][2]; tp=2; vf=.nil; if w~left(1)=="%" then call fault "NOT_MODELLED","EVAL into" w
  if self~xIs("(") then do
    tp=tp-1; r=self~xPrimary; if \r~isA(.array) then nop; if w=="*IN" then self~ending("")
    g=self~fieldOf(w); if g\==.nil then if g~varying then do; vf=g~copy; vf~name=r[7]; r=.array~of("C",r[7],1,g~length,g~length,.nil); end      /* an element of varying length: all its places, and its own length */
  end
  else do; vary=1; x=self~value(w,.true); vary=0; if x~field~isA(.RpgField) then if x~field~varying then vf=x~field; if x~kind=="F" | x~whole then call fault "NOT_MODELLED","EVAL into" w; if x~constant\==.nil | x~hex\==.nil then call fault "BAD_OPERAND","EVAL into" w", which is a constant"; if x~kind=="N" then r=x; else r=.array~of("C",x~text,1,x~length,x~length,.nil); end
  self~xNeed("="); v=self~xOr; if tp<=tk~items then call fault "BAD_OPERAND","the expression goes on with '"tk[tp][2]"'"
  adjust=c~adjust
  if c~op=="EVALR" then do; if adjust\=="" | e>2 & c~two\==two then call fault "BAD_OPERAND","EVALR puts characters to the right end of a field: no extender and no +="; adjust="R"; end
  self~xStoreInto(r,vf,v,w,adjust)
::method substTarget private              /* %SUBST(field {: start {: length}}) = value */
  expose tk tp vary
  self~xNeed("("); if tp>tk~items then call fault "BAD_OPERAND","%SUBST needs a field"
  w=tk[tp][2]; tp=tp+1
  if self~xIs("(") then do
    tp=tp-1; r=self~xPrimary; g=self~fieldOf(w); if g\==.nil then if g~varying then call fault "NOT_MODELLED","%SUBST as a target in the field of varying length" w,"Modelled: characters of fixed length."
  end
  else do
    vary=1; x=self~value(w,.true); vary=0; cur=""; if x~field~isA(.RpgField) then if x~field~varying then cur=".V."||x~field~name   /* within what it holds now */
    if x~kind=="F" | x~whole | x~constant\==.nil | x~hex\==.nil then call fault "BAD_OPERAND","%SUBST of" w", which takes no value"
    if x~kind=="N" then call fault "BAD_OPERAND","%SUBST of the number" w
    r=.array~of("C",x~text,1,x~length,x~length,.nil)
  end
  if symbol("cur")\=="VAR" then cur=""
  if self~xKind(r)\=="C" | r[3]\==1 | r[2]~right(1)==")" & r[2]~pos(":")>0 then call fault "NOT_MODELLED","%SUBST as a target in" w,"Modelled: a field or an element of characters."
  g=self~fieldOf(w); if g\==.nil then if g~date then call fault "BAD_OPERAND","%SUBST of the date" w
  all=r[5]; if cur\=="" then all=cur
  self~xNeed(":"); from=self~xInt(self~xOr); n=""
  if self~xIs(":") then do; tp=tp+1; n=self~xInt(self~xOr); end
  self~xNeed(")"); self~xNeed("="); v=self~xOr; if tp<=tk~items then call fault "BAD_OPERAND","the expression goes on with '"tk[tp][2]"'"
  if self~xKind(v)\=="C" then call fault "BAD_OPERAND","%SUBST takes characters as its new value"
  s=self~xFixed(v)
  if from~datatype("W") then if from<1 | from>r[5] then call fault "OUTSIDE_ARRAY","%SUBST begins at place" from", and" w "has" r[5] "characters"
  if n\=="" then if n~datatype("W") then if n<0 | n>r[5] then call fault "OUTSIDE_ARRAY","%SUBST takes" n "characters, and" w "has" r[5]
  if from~datatype("W") then if n\=="" then if n~datatype("W") then if from+n-1>r[5] then call fault "OUTSIDE_ARRAY","%SUBST takes" n "characters from place" from", and" w "has" r[5]
  bad=self~fresh("@"); done=self~fresh("@"); most=self~fresh("B")
  if \from~datatype("W") then self~emit("CMPNV(B)" from", 1 / LO("bad");")
  if \from~datatype("W") | cur\=="" then self~emit("CMPNV(B)" from"," all "/ HI("bad");")
  if cur=="" then self~emit("SUBN" most"," all+1"," from";")                      /* the characters from the start to the end */
  else do; self~emit("ADDN" most"," all", 1;"); self~emit("SUBN(S)" most"," from";"); end
  if n=="" then n=most
  else do
    if \n~datatype("W") then self~emit("CMPNV(B)" n", 0 / LO("bad");")
    self~emit("CMPNV(B)" n"," most "/ HI("bad");")
  end
  into=r[2]; back=.false
  if into~pos("(")>0 then do; back=.true; into=self~fresh("C",r[5]); self~emit("CPYBLA" into"," r[2]";"); end   /* an element: a part of it is taken of a copy */
  self~emit("CMPNV(B)" n", 0 / EQ("done");"); self~emit("CPYBLAP" into"("from":"n")," s', " ";'); if back then self~emit("CPYBLA" r[2]"," into";"); self~emit("B" done";")
  self~place(bad); self~message("RPG0100","The part that %SUBST names lies outside of" w".",0); self~place(done)
::method xStore private                    /* a value of an expression into a field that stands alone */
  expose vary
  use arg w,v
  vary=1; x=self~value(w,.true); vary=0; vf=.nil; if x~field~isA(.RpgField) then if x~field~varying then vf=x~field
  if x~kind=="N" then r=x; else r=.array~of("C",x~text,1,x~length,x~length,.nil)
  self~xStoreInto(r,vf,v,w,"")
::method xField private                    /* a field that stands alone, as a value of an expression */
  expose vary
  use arg w
  vary=1; x=self~value(w); vary=0; if x~kind=="N" then return x
  if x~field~isA(.RpgField) then if x~field~varying then return .array~of("C",x~text,1,".V."||x~field~name,x~length,.nil)
  return .array~of("C",x~text,1,x~length,x~length,.nil)
::method xStoreInto private
  use arg r,vf,v,w,adjust
  c=.RpgOperation~new; c~adjust=adjust; g=self~fieldOf(w)
  if g\==.nil then if g~date then do; if self~xKind(v)\=="D" then call fault "BAD_OPERAND","EVAL puts something that is no date into the date" w,"%DATE makes a date of characters."; self~emit("CPYBLA" r[2]"," v[2]";"); return; end
  if self~xKind(v)=="D" | self~xKind(v)=="U" then call fault "BAD_OPERAND","EVAL puts a date or a duration into" w,"%CHAR makes characters of a date."
  if c~adjust=="R" then do                     /* EVALR: the value ends at the right end; what does not fit is lost at the left */
    if self~xKind(r)=="N" | self~xKind(v)\=="C" | vf\==.nil then call fault "NOT_MODELLED","EVALR into" w,"Modelled: characters into a field or an element of fixed length."
    t=r[5]; s=self~xFixed(v); m=max(1,v[5]); if v[4]~datatype("W") then m=max(1,v[4]); b=self~fresh("C",t+m)
    self~emit("CPYBREP" b"(1:"t+m'), " ";'); self~emit("CPYBLAP" b"("t+1":"m")," s', " ";')
    if v[4]~datatype("W") then self~emit("CPYBLA" r[2]"," b"("v[4]+1":"t");")
    else do; at=self~fresh("B"); self~emit("ADDN" at"," v[4]", 1;"); self~emit("CPYBLA" r[2]"," b"("at":"t");"); end
    return
  end
  if self~xKind(r)=="N" then do
    v=self~xNum(v); room=r~digits-r~decimals
    if v~constant\==.nil then do; if v~constant~abs>=10**room then do; self~message("RPG0103","The result is too large for" w".",0); return; end; end
    else if v~digits-v~decimals>room then do; bad=self~fresh("@"); ok=self~fresh("@"); self~emit("CMPNV(B)" v~text", P'"10**room"' / NLO("bad");"); self~emit("CMPNV(B)" v~text", P'-"10**room"' / HI("ok");"); self~place(bad); self~message("RPG0103","The result is too large for" w".",0); self~place(ok); end
    self~calculate("CPYNV",r,v~text,c~adjust=="H"); return
  end
  if c~adjust\=="" then call fault "BAD_OPERAND","EVAL(H) for characters"
  if self~xKind(v)=="L" then do; if r[5]=1 then self~emit("CPYBLA" r[2]"," v[2]";"); else self~emit("CPYBLAP" r[2]"," v[2]', " ";'); if vf\==.nil then self~emit("CPYNV .V."vf~name", 1;"); return; end
  if self~xKind(v)\=="C" then call fault "BAD_OPERAND","EVAL puts a number into" w", which is characters"
  self~emit("CPYBLAP" r[2]"," self~xFixed(v)', " ";')
  if vf\==.nil then do                          /* as many characters as the value has, and no more than the field holds */
    if v[4]~datatype("W") then self~emit("CPYNV .V."vf~name"," min(v[4],vf~length)";")
    else do; self~emit("CPYNV .V."vf~name"," v[4]";"); if v[5]>vf~length then do; ok=self~fresh("@"); self~emit("CMPNV(B) .V."vf~name"," vf~length "/ NHI("ok");"); self~emit("CPYNV .V."vf~name"," vf~length";"); self~place(ok); end; end
  end

::class RpgProcedure private               /* a procedure of the source */
::constant module_version "0.1-dev27"
::constant module_lastChanged "2026-12-26"
::attribute name
::attribute params                         /* each: its field, V by value, C constant or R by reference, the field that carries it, its name */
::attribute returns                        /* the field of what it returns, or .nil */
::attribute locals
::attribute sites                          /* the labels behind its calls */
::attribute words                          /* the names its calculations use */
::attribute lastOp
::constant deepest 200                     /* calls of one procedure inside each other; fewer when the storage of one call is large: 24000 bytes for all that call themselves */
::method init
  expose name params returns locals sites words lastOp
  use arg name
  params=.array~new; returns=.nil; locals=.array~new; sites=.array~new; words=.set~new; lastOp=""

::class RpgOperation private               /* a calculation */
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-29"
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
::attribute noLock                         /* the extender N: the record is read and not locked (dev55) */
::attribute errExt                         /* the extender E (dev66): an error of the file operation sets %ERROR and %STATUS, and the program goes on */
::attribute errUsed
::attribute hi
::attribute lo
::attribute eq
::attribute parms
::method init
  expose level conditions length decimals adjust hi lo eq parms text
  level=""; conditions=.nil; length=""; decimals=""; adjust=""; hi=""; lo=""; eq=""; parms=.nil; text=""; self~noLock=.false; self~errExt=.false; self~errUsed=.false

::class RpgField private                   /* N a number, C characters, D a data structure, K a constant */
::constant module_version "0.1-dev39"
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
::attribute table
::attribute varying                        /* characters of varying length: their number is in .V.name */
::attribute frame                          /* the procedure whose call owns it, or "" */
::attribute date                           /* a date: 10 characters, yyyy-mm-dd */
::attribute prefix                         /* of a data structure: what stands before the names of its subfields, as ORD. , or "" */
::attribute template                       /* a data structure that is only a pattern for LIKEDS */
::method init
  expose store sequence perRecord partner owner occurs all value parm table varying frame date prefix template
  prefix=""; template=.false; table=.false; varying=.false; frame=""; date=.false; store="P"; sequence=""; perRecord=0; partner=.nil; owner=.nil; occurs=0; all=.false; value=.nil; parm=.false
::method size                              /* bytes of one element */
  expose type length store
  if type\=="N" then return length
  if store=="S" then return length; if store=="B" then return 2+2*(length>4); if store=="I" then return length/5*2
  return length%2+1
::method declared
  expose type length decimals store
  if type=="C" then return "CHAR("length")"
  if store=="B" then return "BIN("2+2*(length>4)")"
  if store=="I" then return "BIN("length/5*2")"
  return word("PKD ZND",1+(store=="S"))"("length","decimals")"
::method encoded                           /* its bytes for a value */
  expose type length decimals store
  use arg number,text
  if type=="C" then return toEbcdic(text)~left(length,"40"x)
  if store=="B" then return d2c(number,2+2*(length>4))
  if store=="I" then return d2c(number~trunc,length/5*2)
  d=(abs(number)*10**decimals)~trunc~right(length,"0"); if abs(number)*10**decimals>=10**length then call fault "BAD_OPERAND","the first value" number "does not fit"
  if store=="S" then return x2c("F"||d~makearray("")~toString("L","F"))~bitAnd(copies("FF"x,length-1)||word("FF"x "DF"x,1+(number<0)))
  return x2c((d||word("F D",1+(number<0)))~right(2*(length%2+1),"0"))

::class RpgValue private                   /* what a factor stands for: N a number, C characters, F a figurative constant */
::constant module_version "0.1-dev25"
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

::class RpgFile private                    /* a file of the program */
::constant module_version "0.1-dev35"
::constant module_lastChanged "2026-12-27"
::attribute name
::attribute type                           /* I O U */
::attribute designation                    /* P primary, F full procedural */
::attribute external
::attribute device
::attribute length
::attribute add
::attribute uc
::attribute keyed
::attribute keys
::attribute fields
::attribute format
::attribute records
::attribute overflow
::attribute hasRecord
::attribute declared
::attribute screens                        /* of a workstation file: its display file */
::attribute subfiles                       /* of a workstation file: subfile record -> the field with its relative record number */
::method init
  expose external add uc keyed keys fields format records overflow hasRecord declared length screens subfiles
  subfiles=.directory~new; screens=.nil; records=.array~new; overflow=""; external=.false; add=.false; uc=.false; keyed=.false; keys=.array~new; fields=.array~new; format=""; hasRecord=.false; declared=.false; length=0

::class RpgOutput private                  /* an output record */
::constant module_version "0.1-dev25"
::constant module_lastChanged "2026-12-26"
::attribute file
::attribute type                           /* H D T E */
::attribute line
::attribute conditions
::attribute name
::attribute text
::attribute add
::attribute before
::attribute after
::attribute fields
::attribute skipBefore
::attribute skipAfter
::method init
  expose add before after fields name skipBefore skipAfter
  skipBefore=0; skipAfter=0; add=.false; before=0; after=0; fields=.array~new; name=""

::class RpgOutField private
::constant module_version "0.1-dev25"
::constant module_lastChanged "2026-12-26"
::attribute conditions
::attribute name
::attribute code
::attribute blankAfter
::attribute end
::attribute format
::attribute line
::attribute constant
::method init
  expose constant
  constant=.nil
::method op
  return "the output"

::class RpgRecord private                  /* a record type of a file */
::constant module_version "0.1-dev25"
::constant module_lastChanged "2026-12-26"
::attribute number
::attribute indicator
::attribute groups                         /* alternatives, each a list of codes that must all fit: place, not, C Z or D, character */
::method init
  expose indicator groups
  indicator=""; groups=.array~new

::class RpgIvTranslator public subclass RpgTranslator        /* RPG IV: the same translator, with the columns and the expressions of ILE RPG */
::constant module_version "0.1-dev25"
::constant module_lastChanged "2026-12-26"
::method translate
  use arg lines,name,first=1,members=.nil
  return self~translate:super(lines,name,first,members,.true)
