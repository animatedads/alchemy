/* IbmRpg.cls - RPG III, as RPG/400 has it: the source of an RPG program (CRTRPGPGM) becomes the source of a Machine Interface program.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6); files, output and the cycle with a primary file, since dev19, and RPG IV, since dev21: Claude (Fable 5.2).
 * The columns are IBM's.  What comes out is text for QPRCRTPG, with the specification as a comment behind the first instruction it
 * became.  The cycle is there too, with a primary file or without one.  What is not known here is refused by its name. */
::requires "AsmMachineCore.cls"
::requires "IbmMi.cls"
::requires "IbmDds.cls"
::requires "IbmRpgFree.cls"
::requires "IbmRpgRun.cls"
::requires "IbmRpgSql.cls"
::options digits 70

::class RpgTranslator public
::constant module_version "0.1-dev109"
::constant module_lastChanged "2027-01-02"
::method operationList class
  return "ADD ANDxx BEGSR BITOF BITON CABxx CALL CASxx CAT CHAIN CHECK CHEKR CLEAR CLOSE COMP DEFN DELET DIV DO DOUxx DOWxx DSPLY ELSE END ENDCS ENDDO ENDIF ENDSL ENDSR EXCPT EXSR GOTO IFxx ITER KFLD KLIST LEAVE LOKUP MHHZO MHLZO MLHZO MLLZO MOVE MOVEA MOVEL MULT MVR OCUR OPEN ORxx OTHER PARM PLIST READ READE READP RETRN SCAN SELEC SETGT SETLL SETOF SETON SORTA SQRT SUB SUBST TAG TESTB TESTN TESTZ TIME UPDAT WHxx WRITE XFOOT XLATE Z-ADD Z-SUB"
/* lines: the source; first: the number of its first line in the file.  -> an array of lines of Machine Interface */
::method translate
  expose name line fields order decls code note here numbered label stack subs inSub ends jumps tags indicators lists programs calls messages monitors names data plists at ops looping again hasPssr errorTo files fileOrder formats outputs lastOut klists members primary tails usesDate four tk tp procs scope frames guards guarded tracked dates nomain free copyMap firstLine dsa forms
  self~basedLater=.array~new; self~local_=.directory~new; self~quiet=0; self~matched=.array~new; self~seconds=.array~new; self~forced=.false; self~unusable=.directory~new; self~asksInner=-1; self~inners=0; self~asserts="*EXCP"; self~blankIsZero=.false; self~parted=.false; self~rooted=""; self~papers=.directory~new; self~resets=.directory~new; self~filed=.array~new; self~tableCount=0; self~wideSeen=0; self~handed=.nil; self~bigFields=.set~new; self~sqlTwins=.nil; self~sql=.nil; self~sorts=0; self~nullRule="*NO"; self~nullWanted=.array~new; self~nullLocals=.array~new; self~point="."; self~longIntegers=0; self~pssrAny=0; self~least=.nil; self~showing=30; self~fileWords=.directory~new; self~dateOrder="MDY"; self~currency="$"; self~precisely=0; self~mainProcedure=.nil; self~psds=.nil; self~pointers=0; dsa=.directory~new; forms=.directory~new; forms["D"]="*ISO"; forms["T"]="*ISO"; forms["S"]="*ISO"; self~growing=0; self~each=""
  use arg lines,name,first=1,members=.nil,four=.false
  self~programName=name~upper; usesDate=.false; tracked=.false; dates=.set~new; procs=.directory~new; scope=""; frames=.directory~new; guards=.array~new; guarded=.false
  files=.directory~new; fileOrder=.array~new; formats=.directory~new; outputs=.array~new; lastOut=.nil; klists=.directory~new; primary=.nil; tails=.directory~new; tails[1]=""; tails[2]=""; tails[3]=""
  line=first; signal on syntax name refused; name=name~upper
  fields=.directory~new; order=.array~new; decls=.array~new; note=""; here=""; numbered=.directory~new; label=0; stack=.array~new; subs=.directory~new; inSub=""; ends=.false; jumps=.array~new; tags=.directory~new
  indicators=.directory~new; lists=.array~new; programs=.directory~new; calls=0; messages=.false; monitors=.array~new; names=0; data=.array~new; plists=.directory~new; looping=0; again=.array~new; errorTo=""
  free=.nil; copyMap=.nil; firstLine=first
  if four then lines=self~conditional(lines,first,members); self~sql=.nil; if four then do; q=.RpgSqlSource~new; lines=q~lift(lines,first,copyMap); if q~map\==.nil then do; copyMap=q~map; self~sql=q; end; end; if four then do; t=lines~toString~upper; self~stacked=(t~pos("QMHSNDPM")+t~pos("QMHRCVPM")+t~pos("QMHRMVPM")>0); end
  if four & members\==.nil then if members["*BINDER"]\==.nil then do      /* procedures of other modules */
    map=copyMap; if map==.nil then do; map=.array~new; do k=1 to lines~items; map~append(first+k-1); end; end; old=lines~items; self~bound=(members["*BINDER"]~modules[name]\==.nil); lines=members["*BINDER"]~bind(lines,name,map,first); if lines~items\=old then copyMap=map
  end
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
  if self~mainProcedure\==.nil & four then do      /* MAIN(name): the program is that procedure, without a cycle */
    p=procs[self~mainProcedure]; if p==.nil then call fault "UNDEFINED_LABEL","MAIN("self~mainProcedure") names no procedure of this source"
    first1=.array~new; text=self~mainProcedure; k=0
    if p~params~items>0 then do; c=.RpgOperation~new; c~line=line; c~op="PLIST"; c~one="*ENTRY"; c~two=""; c~result=""; first1~append(c); list=""; do a over p~params; k=k+1; f=self~define("M#"k,a[1]~type,a[1]~length,a[1]~decimals,0); do w over .array~of("store","varying","front","dt","fmt","unsigned"); .message~new(f,w"=","A",.array~of(a[1]~send(w)))~send; end; c=.RpgOperation~new; c~line=line; c~op="PARM"; c~one=""; c~two=""; c~result="M#"k; first1~append(c); list=list":M#"k; end; text=text"("list~substr(2)")"; end
    least=p~params~items; do a over p~params; if a[5]~hasIndex("*NOPASS") then do; least=p~params~index(a)-1; leave; end; end
    if least<p~params~items then do            /* OPTIONS(*NOPASS): the procedure gets as many parameters as the program got */
      steps=.array~of("SELEC"); do k=p~params~items to least by -1; if k>least then steps~append("WHEN %PARMS >=" k); else steps~append("OTHER"); t=self~mainProcedure; if k>0 then do; t=t"("; do i=1 to k; t=t||"M#"i||copies(":",i<k); end; t=t")"; end; steps~append("CALLP" t); end; steps~append("ENDSL")
      do x over steps; c=.RpgOperation~new; c~line=line; c~one=""; c~result=""; parse var x w t; c~op=w; c~two=t; first1~append(c); end
    end
    else do; c=.RpgOperation~new; c~line=line; c~op="CALLP"; c~one=""; c~two=text; c~result=""; first1~append(c); end
    c=.RpgOperation~new; c~line=line; c~op="RETRN"; c~one=""; c~two=""; c~result=""; first1~append(c)
    do c over ops; if c~op=="PROC" then leave; call fault "BAD_DIRECTIVE","the source has MAIN, and a calculation stands outside of a procedure"; end
    first1~appendAll(ops); ops=first1
  end
  if ops~items=0 & outputs~items=0 then call fault "NO_CODE","there is neither a calculation nor an output record in this program"
  hasPssr=.false; self~definitions
  /* with MONITOR or *PSSR in the program an error in a procedure goes back to its caller, call by call */
  commands=.false; if symbol("free")=="VAR" then if free\==.nil then do w over free~externals; if free~externals[w][1]=="system" then commands=.true; end
  self~statusOf=.set~new; do c over ops; t=c~two~upper~space(0); k=t~pos("%STATUS("); do while k>0; parse value t~substr(k+8) with w ")"; if w\=="" then self~statusOf~put(w); k=t~pos("%STATUS(",k+1); end; end
  pn=.nil; hasMonitor=.false; within=.false; self~dynamic=0; self~softs=.array~new; kept=.false
  do c over ops
    if c~op=="PROC" then pn=procs[c~one~strip]; else if c~op=="PROCEND" then pn=.nil
    if c~op=="ONEXIT" & pn\==.nil then do; pn~hasExit=.true; kept=.true; end; if c~op=="BEGSR" then do; within=.true; if pn\==.nil then do; pn~subs~put(c~one~strip); if c~one=="*PSSR" then do; kept=.true; self~pssrAny=1; end; end; end; if c~op=="ENDSR" then within=.false
    if commands then if c~two~upper~pos("(")>0 then do w over free~externals; if free~externals[w][1]=="system" then if c~two~upper~pos(w)>0 then do; guarded=.true; if within & pn==.nil then self~dynamic=1; end; end
    if c~op=="MONITOR" | c~errExt==.true & self~watched(c~op) then do; guarded=.true; if within & pn==.nil then self~dynamic=1; end; if c~two~pos("%STATUS")>0 then tracked=.true
  end
  if kept then guarded=.true; if hasPssr & procs~items>0 then guarded=.true; if guarded then tracked=.true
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
  if self~dynamic==1 then do; note="0 monitors in subroutines"; self~once(".GCUR","DCL DD .GCUR BIN(4) STAT INIT(0);"); self~once(".R.GOFF","DCL INSPTR .R.GOFF;"); self~once(".R.GON","DCL INSPTR .R.GON;"); self~guardRoutines(self~softs); end
  if dates~items>0 then self~dateRoutines
  do p over procs~allItems; x=self~local_[p~name]; if x\==.nil then if self~reaches(p,p~name) then do; line=x[1]; call fault "NOT_MODELLED","%ADDR of" x[2]", which belongs to one call of a procedure that calls itself","Modelled: %ADDR of a field with STATIC or of the main part, and of any field of a procedure that never calls itself."; end; end
  do p over procs~allItems                       /* what is large stands outside of the piece that one call owns, when the procedure never calls itself: each call gives it its first value all the same */
    if self~reaches(p,p~name) then iterate; do f over p~locals; if f~frame\==p~name | f~type=="P" | f~owner\==.nil then iterate; if f~type=="D" then do; self~layoutKnown(f); if self~holdsPointer(f) then iterate; z=f~length; end; else z=f~size; if z*max(1,f~elements,f~dim)>4000 then f~frame=""; end
  end
  self~declarations
  temps=.array~new
  do n over numbered~allIndexes~sort; if n~left(2)==".C" then do; k=n~pos(".."); alone=(k=0); if k>0 & numbered[n]>1000 then alone=\self~reaches(procs[n~substr(k+2)],n~substr(k+2)); if alone then temps~append("DCL DD" n "CHAR("numbered[n]")" word("AUTO STAT",1+(numbered[n]>32767))";"); else temps~append("DCL DD" n "CHAR("numbered[n]") DEF(.F."n~substr(k+2)") POS("self~frameAt(n~substr(k+2),numbered[n])");"); end; end
  out=.array~new; out~append("/* QPRCRTPG:" name "*/"); if four then out~append("DCL WIDE;")
  recursive=0; do p over procs~allItems; if self~reaches(p,p~name) then do; recursive=recursive+1; do f over self~filesOf(p); if f~words["STATIC"]==.nil then call fault "NOT_MODELLED","the file" f~label "in" p~name", a procedure that calls itself","With STATIC all calls have one file. Without it each call has its own, which is not modelled."; end; end; end
  do pn over procs~allIndexes~sort; p=procs[pn]   /* what one call of a procedure owns lies in one piece, and a call puts the piece of the call before aside */
    size=self~frameAt(p~name,0)-1; if self~pointersIn(p~name) then size=(size+15)%16*16; deepest=1; if self~reaches(p,p~name) then deepest=max(2,min(p~deepest,(24000%recursive)%size))
    if size>16773104 then call fault "NOT_MODELLED","the procedure" p~name "with" size "bytes of its own fields","What one call of a procedure owns has 16,773,104 bytes at the most here."
    edge=copies(" BDRY(16)",self~pointersIn(p~name)); out~append("DCL DD .F."p~name "CHAR("size") AUTO"edge";"); out~append("DCL DD .K."p~name"("deepest") CHAR("size") STAT"edge";"); out~append("DCL DD .DM."p~name "BIN(4) STAT INIT("deepest");"); out~append("DCL DD .W."p~name "BIN(4) DEF(.F."p~name") POS(1);")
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
        if l~substr(7,8)="" & ds==.nil & cur\==.nil & l~substr(53,6)="" & l~substr(15,6)\="" & wordpos(l~substr(14,3)~upper~strip,"AND OR")=0 then l=l~overlay(cur~label~left(8),7)      /* one more record type of the same file */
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
  expose four
  use arg n,length,decimals
  if decimals=="" then do; self~numberIn(length,"the length of" n,1,word("256 16773104",1+(four==.true))); return "C"; end
  self~numberIn(decimals,"the number of decimal places of" n,0,9); self~numberIn(length,"the length of" n,1,30); if decimals>length then call fault "BAD_OPERAND",n "has more decimal places than digits"
  return "N"
::method extension private                 /* E: an array */
  expose waiting
  use arg l
  from=l~substr(11,8)~strip~upper; to=l~substr(19,8)~strip~upper
  a=.nil
  do x over .array~of(.array~of(l~substr(27,6),l~substr(40,3),l~substr(43,1),l~substr(44,1),l~substr(45,1)),.array~of(l~substr(46,6),l~substr(52,3),l~substr(55,1),l~substr(56,1),l~substr(57,1)))
    n=x[1]~strip~upper; if n=="" then iterate
    self~nameOk(n)
    if x[3]\=" " & x[3]~upper\=="P" then if from to="" | x[3]~upper\=="B" then call fault "NOT_MODELLED","the format" x[3] "for the array" n
    k=self~numberIn(l~substr(36,4),"the number of elements of" n,1,9999); f=self~define(n,self~shape(n,x[2]~strip,x[4]~strip),x[2]~strip,x[4]~strip~left(1)~translate("0"," "),k); f~sequence=x[5]~upper~strip; if x[3]~upper=="P" then f~store="P"; f~outer=x[3]~upper~strip; f~table=(n~left(3)=="TAB")
    if f~sequence\=="" & "AD"~pos(f~sequence)=0 then call fault "BAD_OPERAND","the sequence of" n "is A, D or blank"
    if a\==.nil then do; if a~perRecord>0 then a~partner=f; f~perRecord=0; end
    else if from to\="" then do; a=f; f~perRecord=1; if l~substr(33,3)\="" then f~perRecord=self~numberIn(l~substr(33,3),"the entries per record of" n,1,999); if from=="" & to\=="" & l~substr(33,3)="" then f~perRecord=1; f~loads=from; f~stores=to; self~filed~append(f); end
    else do; a=f; if l~substr(33,3)\="" then do; f~perRecord=self~numberIn(l~substr(33,3),"the entries per record of" n,1,999); waiting~append(f); end; end
  end
/* ---- arrays that a file fills before the first calculation (FROMFILE), and that go into one at the end with LR (TOFILE) ---- */
::attribute filed private
::method arrayFile private
  expose files
  use arg a,n,out
  f=files[n]; if f==.nil then call fault "UNDEFINED_LABEL","the file" n "of the array" a~name "is not in the program"; if f~external | f~keyed | f~uc then call fault "NOT_MODELLED","the file" n "of the array" a~name,"IBM: a sequential file that the program describes."; if f~device\=="DISK" then call fault "NOT_MODELLED","the array" a~name "into the" f~device "file" n
  if \out & f~type=="O" | out & f~type=="I" then call fault "BAD_OPERAND","the file" n "of the array" a~name", which is for" word("input output",1+(f~type=="O")); self~fileAreas(f); return f
::method arrayPlaces private               /* where the entries of one record stand -> each (array, its storage in the record), and the entries of the record */
  expose decls
  use arg a,f,area
  list=.array~new; p=1; self~tableCount=self~tableCount+1
  do k=1 to a~perRecord; do x over .array~of(a,a~partner); if x==.nil then iterate
    if x~type\=="N" then do; size=x~length; at=area||f~name"("p":"size")"; end
    else do; t=x~outer; if t=="" then t="S"; at=".TL"self~tableCount"."list~items; select case t; when "P" then do; size=x~length%2+1; y="PKD("||x~length","||x~decimals")"; end; when "B" then do; if x~decimals>0 then call fault "NOT_MODELLED","the format B for" x~name "with decimal positions"; size=2+2*(x~length>4); y="BIN("size")"; end; otherwise do; size=x~length; y="ZND("||x~length","||x~decimals")"; end; end; decls~append("DCL DD" at y "DEF("area||f~name") POS("p");"); end
    list~append(.array~of(x,at)); p=p+size
  end; end
  if p-1>f~length then call fault "DOES_NOT_FIT",a~perRecord "entries of" a~name "take" p-1 "bytes, and a record of" f~label "has" f~length; return list
::attribute tableCount private
::method arrayIn private
  use arg a
  f=self~arrayFile(a,a~loads,.false); list=self~arrayPlaces(a,f,".R."); n=f~name; i=self~fresh("B"); top=self~fresh("@"); out=self~fresh("@"); pair=1+(a~partner\==.nil)
  self~emit("CPYNV" i", 1;"); self~place(top); self~io(f,"READ"); self~checked(f,.nil,"","12"); self~emit("CMPNV(B) .S."n", 0 / NEQ("out");"); j=0
  do y over list; j=j+1; if j//pair=1 | pair=1 then self~emit("CMPNV(B)" i"," a~elements "/ HI("out");"); self~emit(word("CPYBLA CPYNV",1+(y[1]~type=="N")) y[1]~name"("i"),"  y[2]";"); if j//pair=0 then self~emit("ADDN(S)" i", 1;"); end
  self~emit("CMPNV(B)" i"," a~elements "/ NHI("top");"); self~place(out)
  do x over .array~of(a,a~partner); if x==.nil then iterate; if x~sequence=="" | x~sequence==.nil | x~elements<2 then iterate      /* status 120: an array that says A or D and does not go that way */
    j=self~fresh("B"); k=self~fresh("B"); top=self~fresh("@"); done=self~fresh("@"); bad=self~fresh("@"); self~emit("CPYNV" j", 2;"); self~place(top); self~emit("CMPNV(B)" j"," i "/ NLO("done");"); self~emit("SUBN" k"," j", 1;")
    self~emit(word("CMPBLA(B) CMPNV(B)",1+(x~type=="N")) x~name"("j"),"  x~name"("k") /" word("LO HI",1+(x~sequence=="D"))"("bad");"); self~emit("ADDN(S)" j", 1;"); self~emit("B" top";"); self~place(bad); self~message("RPG0120","The array" x~name "is out of sequence.",0); self~place(done)
  end
::method arrayOut private
  use arg a
  f=self~arrayFile(a,a~stores,.true); again=(f~type=="U"); area=word(".W. .R.",1+again); list=self~arrayPlaces(a,f,area); n=f~name; i=self~fresh("B"); top=self~fresh("@"); out=self~fresh("@"); done=self~fresh("@"); pair=1+(a~partner\==.nil)
  if again then do; self~io(f,"CLOSE"); self~io(f,"OPEN"); self~checked(f,.nil,"","15"); end
  self~emit("CPYNV" i", 1;"); self~place(top); if again then do; self~io(f,"READ"); self~checked(f,.nil,"","12"); self~emit("CMPNV(B) .S."n", 0 / NEQ("out");"); end      /* IBM: with a combined file the elements replace what was read */
  else self~emit("CPYBREP .W."n', " ";')
  j=0; do y over list; j=j+1; if j//pair=1 | pair=1 then self~emit("CMPNV(B)" i"," a~elements "/ HI("done");"); self~emit(word("CPYBLA CPYNV",1+(y[1]~type=="N")) y[2]"," y[1]~name"("i");"); if j//pair=0 then self~emit("ADDN(S)" i", 1;"); end
  self~place(done); self~io(f,word("WRITE UPDATE",1+again),\again); self~checked(f,.nil,"",word("11_12 11_12_13",1+again)~translate(" ","_")); self~emit("CMPNV(B)" i"," a~elements "/ NHI("top");"); self~place(out)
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
  expose ops line plists fields hasPssr waiting data klists four procs
  do f over fields~allItems                    /* INZ(%SIZE(name)) of something that was not complete where it stood */
    v=f~value; if f~type\=="N" | \v~isA(.string) then iterate; u=v~upper; if u~left(6)\=="%SIZE(" & u~left(6)\=="%ELEM(" then iterate; pn=.nil; if f~name~pos("..")>0 then pn=procs[f~name~left(f~name~pos("..")-1)]
    w=self~constantFor(v,pn,.true); if \w~datatype("W") then call fault "UNDEFINED_LABEL","INZ("v") for" f~name; f~value=w
  end
  inside=.false
  list=.nil; keys=.nil
  do c over ops
    line=c~line; n=c~result
    if c~op=="KLIST" then do; if c~one=="" | klists[c~one]\==.nil then call fault "BAD_OPERAND","KLIST needs a name of its own in factor 1"; keys=.array~new; klists[c~one]=keys; list=.nil; iterate; end
    if c~op=="KFLDX" then do; keys~append("="c~two); iterate; end          /* a part of a key list of the free form that is an expression */
    if c~op=="KFLD" then do; if keys==.nil then call fault "BAD_DIRECTIVE","KFLD belongs to no KLIST"; if n=="" then call fault "BAD_OPERAND","KFLD needs a result field"; keys~append(n); end; else keys=.nil
    if c~op=="PLIST" then do; if plists[c~one]\==.nil then call fault "LABEL_TWICE","there are two parameter lists" c~one; list=.array~new; if c~one=="" then call fault "BAD_OPERAND","PLIST needs its name in factor 1"; plists[c~one]=list; iterate; end
    if c~op=="CALL" | c~op=="CALLB" then do; list=.array~new; c~parms=list; iterate; end
    if c~op=="PARM" then do; if list==.nil then call fault "BAD_DIRECTIVE","PARM belongs to no CALL and no PLIST"; if n=="" then call fault "BAD_OPERAND","PARM needs a result field"; list~append(c); end; else if c~op\=="DEFN" then list=.nil
    if c~op=="PROC" then inside=.true; if c~op=="PROCEND" then inside=.false; if c~op=="BEGSR" & c~one=="*PSSR" & inside\==.true then do; hasPssr=.true; self~pssrAny=1; end
    if c~op=="DEFN" then do
      if c~one=="*DTAARA" then do; if \four then call fault "NOT_MODELLED","DEFN with *DTAARA","Modelled in RPG IV."; if c~length\=="" then self~defineField(n,c~length,c~decimals); iterate; end
      if c~one\=="*LIKE" then call fault "NOT_MODELLED","DEFN with" c~one,"Modelled: *LIKE."; iterate
    end
    if c~length=="" then do; if c~decimals\=="" then call fault "BAD_OPERAND","column 52 has decimal places, and there is no length"; iterate; end
    if n=="" then call fault "BAD_OPERAND","there is a length, and no result field","The length of a result field stands in columns 49 to 51. Resulting indicators stand in columns 54 to 59."
    if n~pos(",")>0 | n~left(1)=="*" then call fault "BAD_OPERAND",n "cannot be defined here"
    self~defineField(n,c~length,c~decimals)
  end
  do c over ops
    if c~op\=="DEFN" then iterate; if c~one=="*DTAARA" then do; line=c~line; self~areaFor(c); iterate; end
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
    do x over .array~of(.array~of(a,v),.array~of(b,w)); g=x[1]; if g==.nil then iterate; if g~sequence=="" | g~sequence==.nil then iterate; old=.nil; numeric digits 70      /* IBM: data that goes against ASCEND or DESCEND is an error when the program is made */
      do y over x[2]; if g~type=="N" then y=self~punched(y,g); else y=toEbcdic(y~left(g~length)); wrong=.false; if old\==.nil then if g~type=="N" then wrong=(sign(y-old)=word("-1 1",1+(g~sequence=="D"))); else wrong=(y\==old & (y<<old)=(g~sequence\=="D")); if wrong then call fault "BAD_DIRECTIVE","the data of" g~name "behind ** is out of sequence","The array says" word("ASCEND DESCEND",1+(g~sequence=="D"))", A or D in RPG III."; old=y; end
    end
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
  expose order decls plists numbered indicators four
  own=.array~new
  own~append('DCL DD .INS CHAR(99) STAT INIT("'copies("0",99)'");'); own~append("DCL DD .IN(99) CHAR(1) DEF(.INS);")
  own~append('DCL DD .INK CHAR(24) STAT INIT("'copies("0",24)'");')        /* KA to KY, in the order of the keys F1 to F24 */
  do i over indicators~allIndexes~sort; if i~datatype("W") then own~append("DCL DD .IN"i "CHAR(1) DEF(.INS) POS("i~trunc");"); else if i~left(1)=="K" then own~append("DCL DD .IN"i "CHAR(1) DEF(.INK) POS("pos(i~right(1),"ABCDEFGHIJKLMNPQRSTUVWXY")");"); else own~append("DCL DD .IN"i 'CHAR(1) STAT INIT("0");'); end
  pointed=.set~new; do f over order; if f~type=="P" & f~owner==.nil then do; if f~frame\=="" then own~append("DCL SPCPTR" f~name "DEF(.F."f~frame") POS("self~frameAt(f~frame,16,.true)");"); else own~append("DCL SPCPTR" f~name";"); pointed~put(f~name); end; end      /* pointers first: what is based on them names them */
  do f over order
    if f~type\=="D" then iterate
    total=f~length
    if f~length=0 then call fault "BAD_DIRECTIVE","the data structure" f~name~changestr(".DS","") "has no length"
    if f~template then iterate; bytes=self~structBytes(f,"","INZ")
    if f~based\=="" then do
      if f~dim>0 then do; own~append("DCL DD .A."f~name "CHAR("total*f~dim") BAS("f~based");"); own~append("DCL DD" f~name"("f~dim") CHAR("total") BAS("f~based");"); self~liveCount(f,own); end; else own~append("DCL DD" f~name "CHAR("total") BAS("f~based");"); iterate
    end
    if f~dim>0 then do                            /* an array of structures: a string over all of them, and each one */
      if f~dim*total>16773104 then call fault "NOT_MODELLED","the array of data structures" f~name "of" f~dim*total "bytes","16,773,104 bytes at the most here."
      if f~parm then own~append("DCL DD .A."f~name "CHAR("total*f~dim") PARM;"); else if f~frame=="" then own~append("DCL DD .A."f~name "CHAR("total*f~dim") STAT INIT("self~bytes(bytes~copies(f~dim))");"); else own~append("DCL DD .A."f~name "CHAR("total*f~dim") DEF(.F."f~frame") POS("self~frameAt(f~frame,total*f~dim)");")
      own~append("DCL DD" f~name"("f~dim") CHAR("total") DEF(.A."f~name");"); self~liveCount(f,own); iterate
    end
    if f~frame\=="" then own~append("DCL DD" f~name "CHAR("total") DEF(.F."f~frame") POS("self~frameAt(f~frame,total,self~holdsPointer(f))");"); else if f~parm then own~append("DCL DD" f~name "CHAR("total") PARM;")
    else if f~occurs>0 then do; own~append("DCL DD .O."f~name "CHAR("total*f~occurs") STAT INIT("self~bytes(bytes~copies(f~occurs))");"); own~append("DCL SPCPTR .Q."f~name "INIT(.O."f~name");"); own~append("DCL DD .K."f~name "BIN(4) STAT INIT(1);"); own~append("DCL DD" f~name "CHAR("total") BAS(.Q."f~name");"); end
    else own~append("DCL DD" f~name "CHAR("total") STAT" copies("BDRY(16) ",self~holdsPointer(f))"INIT("self~bytes(bytes)");")
  end
  do f over order
    if f~type=="D" | f~type=="K" then iterate
    if f~owner\==.nil then if f~owner~template | f~deep then iterate
    if f~type=="P" then do; if f~owner==.nil then do; if pointed~hasIndex(f~name) then iterate; own~append("DCL SPCPTR" f~name";"); end; else own~append("DCL SPCPTR" f~name "DEF("f~owner~name") POS("f~from");"); iterate; end
    if f~live\=="" then self~liveCount(f,own)
    if f~based\=="" then do
      if f~elements>0 then do; if f~varying then call fault "NOT_MODELLED","BASED for the array" f~name "of varying length"; own~append("DCL DD .A."f~name "CHAR("f~elements*f~size") BAS("f~based");"); own~append("DCL DD" f~name"("f~elements")" f~declared "BAS("f~based");"); end
      else if f~varying then do; own~append("DCL DD .V."f~name f~counted "BAS("f~based");"); own~append("DCL DD" f~name f~declared "BAS("f~based") POS("f~ahead+1");"); end; else own~append("DCL DD" f~name f~declared "BAS("f~based");"); iterate
    end
    if f~owner\==.nil then if f~owner~dim>0 | f~step\=="" | f~varying then do      /* in an array of structures, or with its length before it */
      st=f~owner~name; if f~owner~dim>0 then st=".A."st; at=f~from; e=""; more=""
      if f~elements>0 then do; e="("f~elements")"; more="AEO("self~stride(f)")"; end
      own~append(("DCL DD" f~name||e f~declared "DEF("st") POS("at")" more)~strip";"); if f~varying then own~append(("DCL DD .V."f~name||e f~counted "DEF("st") POS("at-f~ahead")" more)~strip";"); iterate
    end
    where="STAT"; if f~parm then where="PARM"; if f~frame\=="" then where="DEF(.F."f~frame") POS("self~frameAt(f~frame,f~size*max(1,f~elements))")"; if f~owner\==.nil then do; where="DEF("f~owner~name") POS("f~from")"; if f~owner~occurs>0 then where="BAS(.Q."f~owner~name") POS("f~from")"; end
    if f~elements>0 & f~elements*f~size>self~longest then do
      /* longer than the longest string of the machine: the array stands alone, with no string over it, and no operation takes it as a whole */
      if where\=="STAT" then call fault "NOT_MODELLED","the array" f~name "of" f~elements*f~size "bytes, which is a parameter, a subfield, or in a procedure","Such an array has "self~longest" bytes at the most here. A bigger one stands alone in the program."
      if f~value\==.nil then call fault "NOT_MODELLED","first values for the array" f~name "of" f~elements*f~size "bytes","An array of more than "self~longest" bytes begins with blanks or zeros here."
      if f~varying then own~append("DCL DD .V."f~name"("f~elements") BIN(4) STAT INIT("copies("0, ",f~elements-1)"0);")
      one=word('"_" P_0_',1+(f~type=="N"))~translate(" ","_")~changestr("P 0 ","P'0'"); own~append("DCL DD" f~name"("f~elements")" f~declared "STAT INIT("copies(one", ",f~elements-1)one");"); iterate
    end
    if f~elements>0 then do
      t="DCL DD .A."f~name "CHAR("f~elements*f~size")" where; if where=="STAT" then t=t "INIT("self~bytes(self~image(f))")"; own~append(t";")
      if f~varying then do; if f~frame\=="" then own~append("DCL DD .V."f~name"("f~elements") BIN(4) DEF(.F."f~frame") POS("self~frameAt(f~frame,4*f~elements)");"); else if where\=="STAT" then call fault "NOT_MODELLED","the array" f~name "of characters of varying length, which is a parameter of the program"; else own~append("DCL DD .V."f~name"("f~elements") BIN(4) STAT INIT("copies("0, ",f~elements-1)"0);"); end
      if f~owner==.nil then where="DEF(.A."f~name")"; own~append("DCL DD" f~name"("f~elements")" f~declared where";"); iterate
    end
    if f~varying & f~parm then do; own~append("DCL DD .VA."f~name "CHAR("f~length+f~ahead") PARM;"); own~append("DCL DD .V."f~name f~counted "DEF(.VA."f~name");"); own~append("DCL DD" f~name "CHAR("f~length") DEF(.VA."f~name") POS("f~ahead+1");"); iterate; end
    if f~varying & f~addressed & f~owner==.nil then do; own~append("DCL DD .VA."f~name "CHAR("f~length+f~ahead") STAT INIT("self~bytes(self~oneImage(f,"INZ"))");"); own~append("DCL DD .V."f~name f~counted "DEF(.VA."f~name");"); own~append("DCL DD" f~name "CHAR("f~length") DEF(.VA."f~name") POS("f~ahead+1");"); iterate; end
    if f~varying then do; if f~frame=="" then own~append("DCL DD .V."f~name "BIN(4) STAT INIT("self~firstLength(f)");"); else own~append("DCL DD .V."f~name "BIN(4) DEF(.F."f~frame") POS("self~frameAt(f~frame,4)");"); end
    t="DCL DD" f~name f~declared where; if where=="STAT" then do; if f~value==.nil then t=t word('INIT("_") INIT(P_0_)',1+(f~type=="N"))~translate(" ","_")~changestr("P 0 ","P'0'"); else t=t "INIT("self~first(f)")"; end; if where=="STAT" & f~type=="N" & pos(f~store,"WF")>0 then do; v=0; if f~value\==.nil then v=f~value; t="DCL DD" f~name f~declared "STAT INIT("self~bytes(f~encoded(v,""))")"; end; if f~wide & where=="STAT" then t="DCL DD" f~name f~declared "STAT INIT("self~bytes(self~image(f))")"; own~append(t";")
  end
  if plists["*ENTRY"]\==.nil then do; if plists["*ENTRY"]~items>0 then do; p=.array~new; do c over plists["*ENTRY"]; f=self~fieldOf(c~result); if f~elements>0 | f~dim>0 then p~append(".A."f~name); else p~append(copies(".VA.",f~varying)||f~name); end; own~append("DCL OL .PARMS ("p~toString("L",", ")") PARM EXT MIN(0);"); end; end
  own~appendAll(decls); decls=own
::method holdsPointer private
  expose order
  use arg ds
  do g over order; if g~owner==ds & g~type=="P" then return .true; end; return .false
::method liveCount private                 /* DIM(*VAR:n) and DIM(*AUTO:n): how many elements there are now */
  use arg f,own
  if f~live=="" then return
  if f~frame=="" then own~append("DCL DD .E."f~name "BIN(4) STAT INIT(0);"); else own~append("DCL DD .E."f~name "BIN(4) DEF(.F."f~frame") POS("self~frameAt(f~frame,4)");")
::method stride private                    /* bytes from one element of a subfield to the next */
  use arg f
  if f~step=="" then return f~native; if f~step=="L" then return f~owner~length; return f~step
::method structBytes private               /* the bytes of a structure, or of the one inside of it with that prefix: INZ its first values, CLEAR blanks and zeros */
  expose order
  use arg ds,inner,mode
  if inner=="" then do; from=1; l=ds~length; end; else do; from=inner~from; l=inner~length; end
  b=copies("40"x,l); depth=0; if inner\=="" then depth=inner~dims~items
  do g over order
    if g~owner\==ds | g~struct then iterate; if inner\=="" then if g~name~left(inner~name~length+1)\==inner~name"." then iterate
    if g~dims~items=0 then do                     /* a plain subfield, or an array whose elements lie one behind the other */
      if mode=="INZ" & g~value==.nil then iterate
      if mode=="INZ" & \(g~varying | g~date | g~ind) then one=self~image(g); else do; h=g~copy; h~elements=0; one=self~oneImage(h,mode); if g~elements>0 then one=one~copies(g~elements); end
      b=b~overlay(one,g~from-from+1-g~ahead); iterate
    end
    if mode=="INZ" & g~value==.nil then iterate; h=g~copy; h~elements=0; if h~value~isA(.array) then h~value=.nil; one=self~oneImage(h,mode)
    places=.array~of(g~from-from+1-g~ahead); k=0
    do d over g~dims; k=k+1; if k<=depth | d[2]=="L" then iterate; more=.array~new; do p over places; do j=1 to d[1]; more~append(p+(j-1)*d[2]); end; end; places=more; end
    do p over places; b=b~overlay(one,p); end
  end
  return b
::method oneImage private                  /* one field without its arrays */
  use arg f,mode
  if f~wide then do; if mode=="CLEAR" | f~value==.nil then return copies("00"x,f~ahead)||copies("0020"x,f~length/2); if f~value=="BLANK" then return copies("00"x,f~ahead)||copies("0020"x,f~length/2); return d2c(self~firstLength(f),max(2,f~ahead))~copies(f~varying)||self~image(f); end
  if mode=="CLEAR" | f~value==.nil | f~value=="BLANK" then do
    if f~varying then return copies("00"x,f~ahead)||copies("40"x,f~length); if f~dt\=="" then return toEbcdic(.RpgTranslator~noDate(f~dt)); if f~type=="P" then return copies("00"x,16); if f~type=="N" then return f~encoded(0,""); return copies(word("40 F0",1+f~ind)~x2c,f~size)
  end
  if f~dt\=="" then return toEbcdic(f~value~strip("B","'"))
  if f~varying then return d2c(self~firstLength(f),f~ahead)||self~image(f)
  return self~image(f)
::method noDate class                      /* the value of a date, a time or a timestamp that nothing was put into */
  use arg dt
  return word("0001-01-01 00.00.00 0001-01-01-00.00.00.000000",pos(dt,"DTS"))
::method image private                     /* the first bytes of a field or an array */
  use arg f
  if f~wide then do; v=f~value; if v==.nil then v="' '"; if v=="BLANK" then v="' '"; v=v~substr(2,v~length-2)~changestr("''","'"); if 2*v~length>f~length then call fault "DOES_NOT_FIT","the first value of" f~name "is longer than the field"; return .RpgWide~up(toEbcdic(v))~left(2*v~length)||copies("0020"x,f~length/2-v~length); end
  if f~value~isA(.array) | f~elements>0 & f~owner==.nil & f~value==.nil then do
    o=.mutableBuffer~new; v=f~value; k=0
    do f~elements; k=k+1; x=.nil; if v\==.nil then x=v[k]; if x==.nil then o~append(f~encoded(0,word("- 0",1+f~ind)~translate(" ","-")~strip)); else if f~type=="C" then o~append(f~encoded(0,x)); else o~append(f~encoded(self~punched(x,f),"")); end
    return o~string
  end
  n=max(1,f~elements); v=f~value; if v=="BLANK" then return copies("40"x,n*f~size)
  if v~left(1)=="'" then do; if f~type=="N" then call fault "BAD_OPERAND",f~name "is a number, and its first value is" v; v=v~substr(2,v~length-2)~changestr("''","'"); if v~length>f~length then call fault "BAD_OPERAND","the first value of" f~name "is longer than the field"; return f~encoded(0,v)~copies(n); end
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
  expose code note here fields copyMap firstLine
  use arg t
  k=t~pos(".A."); if k>0 then do                /* a string over a whole array: there is none over an array of more than 32,767 bytes */
    n=t~substr(k+3); n=n~left(n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789#@$_.")-1)~strip("T","."); f=fields[n]
    if f\==.nil then if f~elements*f~size>self~longest then call fault "NOT_MODELLED","an operation on the whole array" n", which has" f~elements*f~size "bytes","An operation takes a whole array of "self~longest" bytes at the most here. Its elements one by one, in a FOR group, work."
  end
  t=here~left(max(10,here~length+1))||t; here=""
  if note\=="" then if copyMap\==.nil then if note~word(1)~datatype("W") then do; k=note~word(1)-firstLine+1; if k>0 & k<=copyMap~items then note=copyMap[k] note~subword(2); end      /* a statement has the number of its line in the source */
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
  use arg p,size,pointer=.false
  at=frames[p]; if at==.nil then at=5; if pointer then at=(at+14)%16*16+1; frames[p]=at+size; return at
::method pointersIn private                /* does a call of this procedure own pointers?  Then its piece lies at a multiple of 16 and is copied with them */
  expose order
  use arg n
  do f over order; if f~type\=="P" then iterate; if f~frame==n then return .true; if f~owner\==.nil then if f~owner~frame==n then return .true; end; return .false
::method scoped private                    /* inside a procedure its own names come first */
  expose scope fields
  use arg n
  if scope\=="" then if fields[scope".."n]\==.nil then return scope".."n
  return n
::method fresh private                     /* labels .@n, binary .Bn, characters .Cn(length), decimal .Nn.d with 31 digits, zoned .Zn.m.d with their bytes .Zn.m.dC */
  expose numbered label scope four
  use arg kind,m=0,q=0
  if kind=="@" then do; label=label+1; return ".@"label; end
  if kind=="N" then kind="N"q"."; if kind=="Z" then kind="Z"m"."q"."
  n=numbered["n"kind]; if n==.nil then n=0; n=n+1; numbered["n"kind]=n; n="."kind||n
  if scope\=="" then n=n".."scope              /* a procedure has work fields of its own, and they belong to one call of it */
  select case kind~left(1)
    when "C" then do; if numbered[n]==.nil then numbered[n]=m; else numbered[n]=max(m,numbered[n]); end
    when "B" then self~work(n,"BIN(4)",4)
    when "L" then self~work(n,"CHAR(1)",1)
    when "N" then if four then self~work(n,"PKD(63,"q")",32); else self~work(n,"PKD(31,"q")",16)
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
  else if i~length=2 & i~left(1)=="U" & pos(i~right(1),"12345678")>0 then nop      /* an external indicator: a switch of the job, off when the program begins */
  else if i=="LR" | i=="RT" | wordpos(i,"1P MR OA OB OC OD OE OF OG OV")>0 | "HL"~pos(i~left(1))>0 & i~length=2 & i~right(1)~datatype("W") & i~right(1)>0 then nop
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
  if wordpos(t,"*DAY *MONTH *YEAR *DATE")>0 then do       /* the date of the job with a year of four digits: 40 to 99 are 1940 to 1999 */
    if receiver then call fault "BAD_OPERAND",t "is the date of the job, and no calculation changes it"; self~dateFields; if t=="*DAY" | t=="*MONTH" then return .RpgValue~number("U"t~substr(2),2,0)
    y=self~fresh("N",31,0); self~emit("ADDN" y", UYEAR, 1900;"); late=self~fresh("@"); self~emit("CMPNV(B)" y", 1940 / NLO("late");"); self~emit("ADDN(S)" y", 100;"); self~place(late); if t=="*YEAR" then return .RpgValue~number(y,4,0)
    o=self~dateOrder; x=self~fresh("N",31,0); self~emit("CPYNV" x", 0;"); do k=1 to 3; c=o~substr(k,1); if c=="Y" then self~emit("MULT(S)" x", 10000;"); else self~emit("MULT(S)" x", 100;"); self~emit("ADDN(S)" x"," word("UMONTH UDAY" y,pos(c,"MDY"))";"); end; return .RpgValue~number(x,8,0)
  end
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
  if i~pos(",")>0 then call fault "NOT_MODELLED",n "with more than one index in this operation","Modelled: in expressions, and as the target of an assignment."
  if f~struct & vary\==1 then call fault "NOT_MODELLED","the structure" n "in this operation"
  odd=(f~type=="N" & pos(f~store,"WF")>0 & vary\==1); load=.false
  if odd then do; whole=(f~elements>0 & i=="" & looping=0 & \f~table); if f~store=="W" then if receiver | whole then odd=(self~widely\==1); else do; odd=.false; load=.true; end; end
  if odd then call fault "NOT_MODELLED",n", which is" word("floating_point an_integer_of_3_or_20_digits",1+(f~store=="W"))~translate(" ","_")", in this operation","Modelled: in the expressions of EVAL, IF, DOW, DOU, WHEN and FOR."
  if f~step\=="" & i=="" & vary\==1 & looping=0 then call fault "NOT_MODELLED","the whole of" n", whose elements do not lie one behind the other, in this operation"
  if f~wide & vary\==1 then call fault "NOT_MODELLED","the UCS-2 field" n "in this operation","Modelled: in the expressions of EVAL, IF, ELSEIF, DOW, DOU, WHEN and FOR, and in CLEAR."
  if f~date then if vary\==1 then call fault "NOT_MODELLED","the date" n "in this operation","Modelled: in the expressions of EVAL, IF, ELSEIF, DOW, DOU, WHEN and FOR, in DSPLY of the free form, and in CLEAR."
  if f~varying then if vary\==1 then call fault "NOT_MODELLED","the field" n "of varying length in this operation","Modelled: in the expressions of EVAL, IF, ELSEIF, DOW, DOU, WHEN and FOR, in DSPLY of the free form, and in CLEAR."
  if f~type=="D" then self~layoutKnown(f)
  if f~type=="D" & f~dim>0 then do
    v=.RpgValue~characters(n,f~length); v~field=f; v~elements=f~dim; if i=="" then do; if vary\==1 then call fault "NOT_MODELLED","the whole of the array of data structures" n "in this operation"; v~whole=.true; return v; end
    v~index=self~index(i,f~dim,n); v~text=n"("v~index")"; return v
  end
  if f~type=="D" then do; if i\=="" then call fault "BAD_OPERAND",n "is a data structure and has no index"; v=.RpgValue~characters(n,f~length); v~field=f; return v; end
  if f~type=="N" then v=.RpgValue~number(n,f~length,f~decimals); else v=.RpgValue~characters(n,f~length)
  v~field=f; v~store=f~store
  if load then do; if f~elements=0 then do; if t~pos(",")>0 then call fault "BAD_OPERAND",n "is no array"; x=n; end; else if f~table then do; self~once(".T."n,"DCL DD .T."n "BIN(4) STAT INIT(1);"); x=n"(.T."n")"; end; else if i=="" then x=n"(.X)"; else x=n"("self~index(i,f~elements,n)")"; w=self~xLoad(f,x); w~whole=.false; return w; end
  if f~elements=0 then do; if t~pos(",")>0 then call fault "BAD_OPERAND",n "is no array"; return v; end
  v~elements=f~elements; v~bytes=".A."n
  if f~table then do; if t~pos(",")>0 then call fault "BAD_OPERAND",n "is a table, and a table has no index","Its name stands for the element that LOKUP found last."; self~once(".T."n,"DCL DD .T."n "BIN(4) STAT INIT(1);"); v~index=".T."n; v~text=n"(.T."n")"; v~whole=.false; return v; end
  if t~pos(",")=0 then do; if looping>0 then do; v~text=n"(.X)"; v~whole=.false; v~looped=.true; end; else v~whole=.true; return v; end
  v~index=self~index(i,f~elements,n); v~text=n"("v~index")"; v~whole=.false; return v
::attribute alikeNow private               /* a structure goes into one that is like it: how its dates lie in it does not matter */
::method dateSize private                  /* %SIZE of a date: the bytes of its format */
  use arg f
  x=f~fmt~upper~space(0); if wordpos(x~left(4),"*YMD *MDY *DMY")>0 then return 8; if x~left(4)=="*JUL" then return 6; return 10
::method layoutKnown private               /* dates and times lie in a structure in the form *ISO here; IBM has them in their own format, so the structure as a whole would look different */
  expose order
  use arg f
  if self~alikeNow==1 then return
  do g over order; if g~owner\==f | g~dt=="" | g~dt=="S" then iterate; x=g~fmt~upper~space(0); if x=="*ISO" | x=="" | g~dt=="D" & x=="*JIS" | g~dt=="T" & x=="*EUR" then iterate
    call fault "NOT_MODELLED","the whole of the structure" f~name", whose subfield" g~name "is a" word("date time",1+(g~dt=="T")) "in the format" x,"Modelled in a structure that is used as a whole: *ISO. Its subfields can be used one by one in every format."
  end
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
  if like~field~isA(.RpgField) then if pos(like~field~store,"IW")>0 then do; if v~name=="*HIVAL" then return "P'"like~field~highest"'"; return "P'"like~field~lowest"'"; end
  return "P'"word("- +",1+(v~name=="*HIVAL"))~strip("L","+")||(copies(9,like~digits)/10**like~decimals)"'"
/* ---- results ---- */
::method calculate private                 /* an instruction whose receiver is a result field; a binary field takes 4 or 9 digits */
  use arg how,r,rest,adjust=.false
  how=how||word("  (R)",1)~copies(adjust)
  if r~store=="W" & r~field~isA(.RpgField) then do; t=self~fresh("N",31,0); self~emit(how t"," rest";"); self~xSave(r~field,r~text,.RpgValue~number(t,31,0),r~field~name); r~text=t; return; end
  if r~store=="I" & r~field~isA(.RpgField) then if r~field~unsigned then do
    t=self~once(".DI","DCL DD .DI PKD(25,0) AUTO;"); self~emit(how t"," rest";"); self~limits(r~field,t,r~field~name); self~emit("CPYNV" r~text"," t";"); return
  end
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
  was=line; line=c~line
  if self~odd(c~one c~two) then do; parse var to code "(" label; self~emit("CMPBLA(B)" self~truth(self~place2(c~one) word("= <> > < >= <=",wordpos(code,"EQ NEQ HI LO NLO NHI")) self~place2(c~two))', "1" / EQ('label";"); line=was; return; end
  a=self~need(c~one,c,"factor 1"); b=self~need(c~two,c,"factor 2"); r=self~comparison(a,b,c)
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
  expose line note at ops stack looping numbered inSub code four scope procs tk tp srLeave files
  use arg c
  if wordpos(c~op,"PLIST PARM DEFN KLIST KFLD KFLDX")>0 then return
  do k over numbered~allIndexes; if k~left(1)=="n" then numbered[k]=0; end
  note=c~line c~text~space; o=c~op; skip=""; self~alikeNow=0; self~unused(c); if scope\=="" & o\=="PROCEND" then do; procs[scope]~lastBefore=procs[scope]~lastOp; procs[scope]~lastOp=o; end
  within=(o~left(3)=="END" & o\=="ENDSR" | wordpos(o,"ELSE ELSEIF OTHER WHEN")>0 | o~left(2)=="WH" & o~length=4 | o~left(2)=="OR" & o~length=4 | o~left(3)=="AND" & o~length=5)      /* parts of a group: the level of its first line has been asked */
  if within then level=""; else level=c~level; if level~left(1)=="L" & level\=="L0" then do; skip=self~fresh("@"); self~emit("CMPBLA(B)" self~indicator(level)', "1" / NEQ('skip");"); end
  if wordpos(o,"TAG BEGSR ENDSR ELSE OTHER")>0 | wordpos(o~left(2),"WH AN OR")>0 & o~length=4 | o~left(3)=="AND" & o~length=5 then do; if c~conditions\==.nil then call fault "BAD_DIRECTIVE",o "takes no conditioning indicators"; end
  if \four & wordpos(o,"IF DOW DOU WHEN EVAL ELSEIF FOR ENDFOR MONITOR ON-ERROR ENDMON")>0 then call fault "NOT_MODELLED","the operation" o", which is RPG IV","A file with the ending .rpgle, or a program after /* CRTBNDRPG: NAME */."
  opens=(wordpos(o,"IF DOW DOU FOR")>0 | o=="DO" | o=="SELEC" | wordpos(o~left(2),"IF")>0 & o~length=4 | wordpos(o~left(3),"DOU DOW")>0 & o~length=5)
  if opens then do; end=self~fresh("@"); if skip\=="" then do; go=self~fresh("@"); self~emit("B" go";"); self~place(skip); self~emit("B" end";"); self~place(go); end; if c~conditions\==.nil then self~unless(c~conditions,end); self~open(c,end); return; end
  if (o=="MONITOR" | o=="ON-ERROR") & skip\=="" then call fault "NOT_MODELLED",o "in a total calculation of the level" c~level,"Put the group into a subroutine and call it there."
  if o=="MONITOR" | o=="ON-ERROR" | o=="ENDMON" then do; self~monitor(c); return; end
  if o~left(3)=="END" & o\=="ENDSR" then do; self~close(c); return; end
  if c~conditions\==.nil then do; if skip=="" then skip=self~fresh("@"); self~unless(c~conditions,skip); end
  if four & \(c~errExt==.true & self~watched(o)) then do; if self~mixed(c,o) then do; self~place(skip); return; end; self~widely=(wordpos(o,"ADD SUB MULT DIV Z-ADD Z-SUB MVR SQRT XFOOT SCAN CHECK CHEKR")>0); end
  /* an operation with a whole array as its result is done for each element */
  if wordpos(o,"ADD SUB MULT DIV SQRT Z-ADD Z-SUB MOVE MOVEL MHHZO MHLZO MLHZO MLLZO")>0 then do
    f=self~fieldOf(c~result); whole=(c~result=="*IN"); if f\==.nil then whole=(f~elements>0 & \f~table)      /* no comma: a whole array */
    if whole then do; self~elementwise(c); self~place(skip); return; end
  end
  select
    when c~errExt & self~watched(o) then do      /* the extender E of an operation that has no error handling of its own: as with MONITOR */
      c~errUsed=.true; n=c~copy; n~errExt=.false; n~conditions=.nil; n~level=""; self~run(c,"SETERR",0); self~run(c,"MONITOR",""); self~operation(n); self~run(c,"ON-ERROR",""); self~run(c,"SETERR",1); self~run(c,"ENDMON","")
    end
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
    when o=="COMP" & self~oddPair(c) then do; if c~hi c~lo c~eq="" then call fault "BAD_OPERAND","COMP needs a resulting indicator"; self~relate(c); end
    when o=="COMP" then do; a=self~need(c~one,c,"factor 1"); b=self~need(c~two,c,"factor 2"); x=self~comparison(a,b,c); if \self~indicate(c,x[1],x[2]) then call fault "BAD_OPERAND","COMP needs a resulting indicator"; end
    when o=="SETON" | o=="SETOF" then do; self~column53(c,""); if c~hi c~lo c~eq="" then call fault "BAD_OPERAND",o "needs an indicator in columns 54 to 59"; do i over .array~of(c~hi,c~lo,c~eq); self~set(i,o=="SETON"); end; end
    when o=="GOTO" then do; do f over stack; if f[1]=="MONITOR" then call fault "NOT_MODELLED","GOTO inside a MONITOR group"; end; self~emit("B" self~jump(c~two)";"); end
    when o=="TAG" then do; self~tag(c~one); end
    when o~left(3)=="CAB" then do
      x=c~op~substr(4); if self~oddPair(c) then do; self~relate(c); y=.array~of("CMPBLA",self~truth(self~place2(c~one) word("= <> > < >= <=",max(1,wordpos(x,"EQ NE GT LT GE LE"))) self~place2(c~two))', "1"'); if x\=="" then do; self~relation(c,3); x="EQ"; end; end
      else do; a=self~need(c~one,c,"factor 1"); b=self~need(c~two,c,"factor 2"); y=self~comparison(a,b,c); self~indicate(c,y[1],y[2]); end
      if x=="" then do; if c~result=="" then call fault "BAD_OPERAND","CAB without a relation needs a TAG in the result field"; self~emit("B" self~jump(c~result)";"); end
      else do; if x\=="EQ" then self~relation(c,3); if c~result\=="" then self~emit(y[1]"(B)" y[2] "/" word("EQ NEQ HI LO NLO NHI",wordpos(x,"EQ NE GT LT GE LE"))"("self~jump(c~result)");"); end
    end
    when o~left(3)=="CAS" then do; self~cas(c,skip); return; end
    when o=="ITER" | o=="LEAVE" then do; k=stack~items; do while k>0; if stack[k][1]=="DO" then leave; k=k-1; end; if k=0 then call fault "BAD_DIRECTIVE",o "is in no DO group"; self~leaveGuards(k); self~emit("B" stack[k][word("4 3",1+(o=="LEAVE"))]";"); end
    when o=="ELSEIF" then do                    /* the group so far ends; a new condition decides about the next part */
      f=self~top(c,"IF"); if f[5]=="" then call fault "BAD_DIRECTIVE","ELSEIF stands behind the ELSE of its IF"
      self~emit("B" f[3]";"); self~place(f[5]); no=self~fresh("@"); self~emit("CMPBLA(B)" self~truth(c~two)', "1" / NEQ('no");"); f[5]=no
    end
    when o=="ELSE" then do; f=self~top(c,"IF"); if f[5]=="" then call fault "BAD_DIRECTIVE","there are two ELSE for one IF"; self~emit("B" f[3]";"); self~place(f[5]); f[5]=""; end
    when o=="EVAL" | o=="EVALR" then self~assign(c)
    when o=="XMLINTO" then self~xmlInto(c)
    when o=="XMLSAX" then self~xmlSax(c)
    when o=="SUBARRCHK" then self~subArrayCheck(c~two)
    when o=="VARSIZECHK" then self~sizeCheck(c~two)
    when o=="AUTOZERO" then do; g=self~fieldOf(c~two); if g\==.nil then if g~live=="AUTO" then self~emit("CPYNV .E."g~name", 0;"); end
    when o=="SORTAX" then self~sortPart(c)
    when o=="DEALLOCX" then self~dealloc(c)
    when o=="DTAAREA" then self~dataAreaOperation(c)
    when o=="ONEXIT" then self~onExit(c)
    when o=="SETERR" then do; self~once(".ERR",'DCL DD .ERR CHAR(1) STAT INIT("0");'); self~emit('CPYBLA .ERR, "'c~two~strip'";'); if c~two~strip==0 then do; self~statusField; self~emit("CPYNV .ST, 0;"); end; end
    when o=="DUMP" then do; self~none(c,"A"); if c~adjust=="A" | self~debugging==1 then do; self~rtPut("A",'"'self~programName c~line'"'); self~rt("DUMP"); end; end      /* IBM: without DEBUG(*YES) only DUMP(A) makes a dump */
    when o=="EVALCORR" then self~corresponding(c)
    when o=="SNDMSG" then self~sendMessage(c)
    when o=="SQLX" then self~sqlStep(c)
    when o~left(6)=="ASSERT" then self~assertion(c,o~subchar(7)=="T",o~length=8)
    when o=="CLEARX" | o=="RESETX" then self~clearPlace(c,o~left(5))
    when o=="TESTX" then do; parse value c~two with "(" ext ")" rest; if rest~words=1 then self~testDate(c,ext~space(0),"",rest~strip); else if rest~words=2 then self~testDate(c,ext~space(0),rest~word(1),rest~word(2)); else call fault "BAD_OPERAND","TEST" c~two; end
    when o=="CALLB" then self~callBound(c)
    when wordpos(o,"ALLOC REALLOC")>0 then do; if c~one\=="" | c~two=="" | c~result=="" then call fault "BAD_OPERAND",o "needs a size in factor 2 and a pointer in the result field"; n=self~asWritten(c~two); if o=="ALLOC" then self~assignText(c,c~result "= %ALLOC("n")"); else self~assignText(c,c~result "= %REALLOC("c~result":"n")"); end
    when o=="DEALLOC" then do; c~two="("c~adjust")" c~result; self~dealloc(c); end
    when o=="FEOD" then do; self~noResult(c); g=files[c~two]; if g==.nil then call fault "UNDEFINED_LABEL","FEOD:" c~two "is no file of this program"; if g~device=="DISK" & g~type\=="O" then call fault "NOT_MODELLED","FEOD of the file" c~two", which is read"; end      /* what is written is written at once here */
    when (o=="UNLOCK" | o=="UNLCK") & self~fieldOf(c~two)==.nil then do; self~noResult(c); g=files[c~two]; if g==.nil then call fault "UNDEFINED_LABEL","UNLOCK:" c~two "is no file and no data area of this program"; self~fileAreas(g); self~emit("CPYBREP .F."g~name"(27:4), X'00';"); end
    when o=="SHTDN" then do; if c~hi=="" then call fault "BAD_OPERAND","SHTDN needs an indicator in columns 71 and 72"; self~set(c~hi,0); end
    when o=="IN" | o=="OUT" | o=="UNLOCK" | o=="UNLCK" then do; c~two=o~changestr("UNLCK","UNLOCK")"("copies("E",c~errExt)")" c~one c~two; self~dataAreaOperation(c); end
    when o=="TEST" then self~testDate(c,c~adjust,c~one,c~result)
    when wordpos(o,"ADDDUR SUBDUR EXTRCT")>0 then self~dateOperation(c)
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
    when o=="CALLP" then do; tk=self~xTokens(c~two); tp=1; if tk~items=0 then call fault "BAD_OPERAND","CALLP needs the name of a procedure"; if tk[1][1]\=="I" | (procs[tk[1][2]]==.nil & self~external(tk[1][2])==.nil & \self~overloaded(tk[1][2])) then call fault "NOT_MODELLED","CALLP" tk[1][2]", which is no procedure of this source"; tp=2; self~invoke(tk[1][2]); if tp<=tk~items then call fault "BAD_OPERAND","the call goes on with '"tk[tp][2]"'"; end
    when o=="CALL" then self~doCall(c)
    when wordpos(o,"READ READP READE REDPE")>0 then self~readFile(c)
    when o=="CHAIN" then self~chain(c)
    when o=="SETLL" | o=="SETGT" then self~position(c)
    when o=="WRITE" | o=="UPDAT" then self~writeFile(c)
    when o=="DELET" then self~deleteRecord(c)
    when o=="OPEN" | o=="CLOSE" then self~openClose(c)
    when o=="EXCPT" then do; self~none(c); if c~one\=="" | c~result\=="" then call fault "BAD_OPERAND","EXCPT takes a name in factor 2 only"; if self~output("E",c~two)=0 then call fault "UNDEFINED_LABEL","EXCPT" c~two "has no output record of the type E with that name"; end
    when o=="DSPLY" then self~display(c)
    when o=="DSPLYX" & c~two~left(1)=="|" then self~displayAnswer(c)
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
      if o=="FORCE" then do; self~force(c); self~place(skip); return; end
      if wordpos(o,"FEOD ACQ REL NEXT POST FORCE UNLCK READC IN OUT")>0 then call fault "NOT_MODELLED","the operation" o,"Modelled for files: READ READP READE CHAIN SETLL SETGT WRITE UPDAT DELET EXCPT OPEN CLOSE, and EXFMT, WRITE and READ of a record format of a display file."
      if o=="EXFMT" then call fault "UNDEFINED_LABEL","EXFMT:" c~two "is no record format of a display file of this program"
      call fault "NOT_MODELLED","the operation" o,"Modelled:" .RpgTranslator~operationList
    end
  end
  self~widely=0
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
    if c~one=="" then do; a=r; if r~store=="W" then a=self~xLoad(r~field,r~text); end; else a=self~number(c~one,c,"factor 1")
    if a~kind=="F" then call fault "BAD_OPERAND",c~op "calculates with" c~one
    if c~op=="DIV" then do; x=ops[at]; if x\==.nil then if x~op=="MVR" then do
      if h then call fault "BAD_OPERAND","DIV with H, and MVR behind it"; if a~decimals>9 | b~decimals>9 then call fault "NOT_MODELLED","MVR of these factors"
      q=max(a~decimals,b~decimals+r~decimals); m=self~once(".MA","DCL DD .MA PKD(31,9) AUTO;"); n=self~once(".MB","DCL DD .MB PKD(31,9) AUTO;"); self~emit("CPYNV .MA," a~text";"); self~emit("CPYNV .MB," b~text";"); x~parms=.array~of(r,q)
    end; end
    self~calculate(word("ADDN SUBN MULT DIV",wordpos(c~op,"ADD SUB MULT DIV")),r,a~text"," b~text,h)
  end
  self~signs(c,r)
::method remainder private                 /* MVR: what the DIV before left over; it has the sign of the dividend */
  use arg c
  if c~parms==.nil then call fault "BAD_DIRECTIVE","MVR does not stand right behind DIV"; self~column53(c,""); if c~one c~two\="" then call fault "BAD_OPERAND","MVR takes no factors"
  r=self~number(c~result,c,"a result field",.true); n=self~fresh("N",31,c~parms[2]); self~emit("MULT" n"," c~parms[1]~text", .MB;"); self~calculate("SUBN",r,".MA," n); self~signs(c,r)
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
  f=.nil; if self~dateIn(c~result)\==.nil then do; f=self~dateIn(c~result); self~rt("DTNOW",f~dt); self~emit("CPYBLA" self~textOf(self~asWritten(c~result))", .RT.R(1:"f~length");"); return; end
  r=self~number(c~result,c,"a result field",.true)
  if r~decimals\=0 | wordpos(r~digits,"6 12 14")=0 then call fault "NOT_MODELLED","TIME into" c~result", which is no number of 6, 12 or 14 digits without decimals"
  self~program("MIFILEIO"); self~once(".OP","DCL DD .OP CHAR(10) AUTO;"); self~once(".UDS","DCL DD .UDS BIN(4) STAT;")
  self~once(".TIMEB","DCL DD .TIMEB CHAR(26) AUTO;"); self~once(".TIME6","DCL DD .TIME6 ZND(6,0) DEF(.TIMEB);"); self~once(".TIME14","DCL DD .TIME14 ZND(14,0) DEF(.TIMEB);"); self~once(".TIME12","DCL DD .TIME12 ZND(12,0) DEF(.TIMEB) POS(15);")
  self~once(".TIL","DCL OL .TIL (.OP, .TIMEB, .TIMEB, .TIMEB, .UDS) ARG;")
  self~emit('CPYBLAP .OP, "TIME", " ";'); self~emit("CALLX .P.MIFILEIO, .TIL, *;")
  self~emit("CPYNV" r~text", .TIME"r~digits";")
::method xfoot private
  use arg c
  g=self~fieldOf(c~two); if g\==.nil then if g~step\=="" & g~type=="N" then do      /* elements with something between them: as the function does it */
    n=c~copy; n~op="EVAL"; n~two=self~place2(c~result) "= %XFOOT("c~two")"; n~result=""; n~hi=""; n~lo=""; n~eq=""; self~assign(n); self~signs(c,self~number(c~result,c,"a result field",.true)); return
  end
  h=self~column53(c,"H"); r=self~number(c~result,c,"a result field",.true); a=self~need(c~two,c,"factor 2"); if \a~whole | a~kind\=="N" then call fault "BAD_OPERAND","XFOOT adds up a numeric array"
  s=self~fresh("N",31,a~decimals); i=self~fresh("B"); top=self~fresh("@"); self~emit("CPYNV" s", 0;"); self~emit("CPYNV" i", 1;"); self~place(top); self~emit("ADDN(S)" s"," a~field~name"("i");"); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," a~elements "/ NHI("top");"); self~calculate("CPYNV",r,s,h); self~signs(c,r)
/* ---- moves ---- */
::method dateIn private                    /* the field behind NAME or NAME,I when it is a date, a time or a timestamp */
  use arg t
  f=self~fieldOf(t~word(1)~translate(" ",",")~word(1)); if f==.nil then return .nil; if \f~date then return .nil; return f
::method asWritten private                 /* NAME,I as an expression has it */
  use arg t
  if t~left(1)=="'" then return t; p=t~pos(","); if p>0 then return t~left(p-1)~strip"("t~substr(p+1)~strip")"; return t
::method evaluated private                 /* a factor as a value of an expression */
  expose tk tp
  use arg t
  tk=self~xTokens(self~asWritten(t)); tp=1; v=self~xOr; if tp<=tk~items then call fault "BAD_OPERAND",t "is no operand"; return v
::method moveDate private                  /* MOVE and MOVEL with a date, a time or a timestamp on one side or on both; factor 1 is the form of the other side */
  expose forms
  use arg c,f,g
  if c~hi c~lo c~eq~strip\="" then call fault "BAD_OPERAND",c~op "with a date takes no resulting indicators"; pad=(c~adjust=="P"); if c~adjust\=="" & \pad then call fault "BAD_OPERAND",c~op"("c~adjust")"
  form=c~one~strip; v=self~evaluated(c~two); into=self~asWritten(c~result)
  if f\==.nil & g\==.nil then do
    if form\=="" then call fault "BAD_OPERAND",c~op "from" f~name "to" g~name": factor 1 is blank when both are dates, times or timestamps"
    if f~dt==g~dt then do; self~yearFits(g,v); self~assignValue(into,v); return; end
    x=self~xPlain(self~dateChars(v,"*ISO")); at=self~textOf(into)
    select case f~dt||g~dt
      when "SD" then do; t=self~fresh("C",10); self~emit("CPYBLA" t"(1:10)," x"(1:10);"); self~yearFits(g,.array~of("D",t"(1:10)")); self~emit("CPYBLA" at"," t"(1:10);"); end
      when "ST" then self~emit("CPYBLA" at"," x"(12:8);")
      when "DS" then self~emit("CPYBLA" at"(1:10)," x"(1:10);")
      when "TS" then do; self~emit("CPYBLA" at"(12:8)," x"(1:8);"); self~emit("CPYBLA" at'(20:7), ".000000";'); end
      otherwise call fault "BAD_OPERAND",c~op "from a" word("date time",pos(f~dt,"DT")) "to a" word("date time",pos(g~dt,"DT"))
    end
    return
  end
  if g\==.nil then do                           /* characters or a number in the form of factor 1 */
    if form=="" then form=forms[g~dt]; w=.RpgRuntime~form(g~dt,form); if w==.nil then call fault "BAD_OPERAND",form "in factor 1 is no form of" g~name
    if self~xKind(v)=="C" then do
      n=.RpgRuntime~size(g~dt,w); v=self~xPadded(v); if v[4]<n then call fault "BAD_OPERAND",c~op":" c~two "has" v[4] "characters, and the form" form "has" n
      p=self~xPlain(v); from=1; if c~op=="MOVE" then from=v[4]-n+1; v=.array~of("C",p,from,n,v[5],.nil)
    end
    else if self~xKind(v)\=="N" then call fault "BAD_OPERAND",c~op "of" c~two "to" g~name
    v=self~readTime(g~dt,v,form); self~yearFits(g,v); self~assignValue(into,v); return
  end
  if form=="" then form=f~fmt; w=.RpgRuntime~form(f~dt,form); if w==.nil then call fault "BAD_OPERAND",form "in factor 1 is no form of" f~name
  r=self~evaluated(c~result)
  if self~xKind(r)=="C" then do
    x=self~dateChars(v,form); n=x[4]; m=r[5]; if r[4]\==r[5] then call fault "NOT_MODELLED",c~op "to" into", which has a varying length"; if m<n then call fault "BAD_OPERAND",into "has" m "characters, and the form" form "has" n; at=self~textOf(into); t=self~fresh("C",m)
    if pad then self~emit("CPYBREP" t"(1:"m'), " ";'); else self~emit("CPYBLA" t"(1:"m")," at";"); from=1; if c~op=="MOVE" then from=m-n+1; self~emit("CPYBLA" t"("from":"n")," self~xPlain(x)"(1:"n");"); self~emit("CPYBLA" at"," t"(1:"m");"); return
  end
  if self~xKind(r)\=="N" | w[1]=="*USA" & f~dt=="T" then call fault "BAD_OPERAND",c~op "of" f~name "to" into
  x=self~dateChars(v,word("*ISO0" w[1]"0",1+(f~dt\=="S"))); n=x[4]; if n>r~digits then call fault "BAD_OPERAND",into "has" r~digits "digits, and the form" form "has" n; if n<r~digits & \pad then call fault "NOT_MODELLED",c~op "of" n "digits to" into", which has" r~digits,"(P) clears the other digits."
  self~assignValue(into,self~digitsOf(self~xPlain(x)"(1:"n")",n))
::method textOf private                    /* the variable behind a name that an operation changes */
  expose vary
  use arg t
  p=t~pos("("); if p=0 then do; vary=1; v=self~value(t,.true); vary=0; return v~text; end; vary=1; v=self~value(t~left(p-1)","t~substr(p+1,t~length-p-1),.true); vary=0; return v~text
::method assignValue private               /* a value that is worked out already goes into NAME or NAME(I) */
  expose tk tp vary
  use arg into,v
  p=into~pos("("); if p=0 then do; self~xStore(into,v); return; end
  w=into~left(p-1); g=self~fieldOf(w); hold=tk; at=tp; tk=self~xTokens(into); tp=3; ix=.array~new; do forever; ix~append(self~xIndex(self~xNum(self~xOr),g,ix~items+1)); if \self~xIs(",") then leave; tp=tp+1; end; tk=hold; tp=at; self~xPutPart(g,ix,v,w)
::method testDate private                  /* TEST(D|T|Z E) form field: is there a date, a time or a timestamp in it?  %ERROR and %STATUS, or the indicator in 73 and 74 */
  expose forms
  use arg c,ext,form,name
  e=(ext~pos("E")>0); ext=ext~changestr("E",""); v=self~evaluated(name); f=self~dateIn(name~translate(",","(")); k=word("D T S -",1+pos(ext,"DTZ")); if k\=="-" | ext=="" then k=word("- D T S",1+pos(ext,"DTZ")*(ext\==""))
  if \e & c~lo=="" then call fault "BAD_OPERAND","TEST needs the extender E or an indicator in columns 73 and 74"
  if f\==.nil then do; if k\=="-" | form\=="" then call fault "BAD_OPERAND","TEST of" name", which is a date, a time or a timestamp, takes no D, T or Z and no form"; k=f~dt; v=.array~of("C",self~textOf(self~asWritten(name)),1,f~length,f~length,.nil); form="*ISO"; end
  if k=="-" then call fault "BAD_OPERAND","TEST of" name "needs D, T or Z"; if form=="" then form=forms[k]
  bad=self~fresh("@"); done=self~fresh("@"); w=.RpgRuntime~form(k,form); if w==.nil then call fault "BAD_OPERAND",form "is no form for TEST"
  if self~xKind(v)=="N" then do; n=.RpgRuntime~size(k,.array~of(w[1],"")); if k=="S" & v~digits<=14 then n=14; y=self~typed("ZND("n",0)",n); self~emit("CMPNV(B)" v~text", 0 / LO("bad");"); self~emit("CMPNV(B)" v~text", P'"10**n"' / NLO("bad");"); self~emit("CPYNV" y[2]"," v~text";"); self~rtPut("A",y[1],n); form=w[1]"0"; end
  else do; v=self~xPadded(self~xChar(v)); n=.RpgRuntime~size(k,w); if k\=="S" & v[4]>n then v=.array~of("C",self~xPlain(v),1,n,v[5],.nil); self~rtPut("A",self~xFixed(v),v[4]); end
  self~rt("DTREAD",k||form); self~emit("CMPNV(B) .RT.ST, 0 / NEQ("bad");"); self~testResult(c,e,0); self~emit("B" done";"); self~place(bad); self~testResult(c,e,1); self~place(done)
::method testResult private
  use arg c,e,wrong
  if e then do; self~once(".ERR",'DCL DD .ERR CHAR(1) STAT INIT("0");'); self~emit('CPYBLA .ERR, "'wrong'";'); self~statusField; self~emit("CPYNV .ST," 112*wrong";"); end; if c~lo\=="" then self~set(c~lo,wrong)
::method dateOperation private             /* ADDDUR, SUBDUR, EXTRCT */
  use arg c
  self~none(c); two=c~two; r=self~asWritten(c~result)
  if c~op=="EXTRCT" then do; parse var two a ":" u; if c~one\=="" | u=="" then call fault "BAD_OPERAND","EXTRCT needs DATE:UNIT in factor 2, and nothing in factor 1"; self~assignText(c,r "= %SUBDT("self~asWritten(a~strip)":"u~strip")"); return; end
  parse var two n ":" u; one=c~one; if u\=="" then do
    if one=="" then one=c~result; name=word("%YEARS %MONTHS %DAYS %HOURS %MINUTES %SECONDS %MSECONDS",(1+wordpos(u~strip,"*YEARS *Y *MONTHS *M *DAYS *D *HOURS *H *MINUTES *MN *SECONDS *S *MSECONDS *MS"))%2); if name=="" then call fault "BAD_OPERAND",c~op "with the unit" u
    self~assignText(c,r "=" self~asWritten(one) word("+ -",1+(c~op=="SUBDUR")) name"("self~asWritten(n~strip)")"); return
  end
  if c~op\=="SUBDUR" | one=="" | c~result~pos(":")=0 then call fault "BAD_OPERAND",c~op "needs a duration N:UNIT in factor 2, or, for SUBDUR, in the result field"
  res=c~result; parse var res x ":" u; self~assignText(c,self~asWritten(x~strip) "= %DIFF("self~asWritten(one)":"self~asWritten(two)":"u~strip")")
::method move private
  expose four
  use arg c
  if four then do; f=self~dateIn(c~two); g=self~dateIn(c~result); if f\==.nil | g\==.nil then do; self~moveDate(c,f,g); return; end; end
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
  if r~kind=="N" then do; self~moveNumbers(c,f,r,pad); return; end
  if f~kind=="N" then call fault "BAD_OPERAND","MOVEA of the number" c~two "to characters","IBM: both are of the same type."
  if r~bytes==".INS" then self~ending("")
  to=self~stretch(r); if f~kind=="F" then do; self~emit("CPYBREP" to"," self~pattern(f)";"); return; end
  if f~constant\==.nil | f~hex\==.nil then from=f~text; else from=self~stretch(f)
  if pad then self~emit("CPYBLAP" to"," from', " ";'); else self~emit("CPYBLA" to"," from";")
::method moveNumbers private               /* IBM, "Numeric MOVEA operations": element by element, both with the same number of digits; the decimal positions are ignored */
  use arg c,f,r,pad
  zero=.false; if f~kind=="F" then do; if f~name\=="*ZERO" then call fault word("NOT_MODELLED BAD_OPERAND",1+(wordpos(f~name,"*BLANK *ALL *ON *OFF")>0)),"MOVEA of" f~name "to numbers","IBM: *BLANK, *ALL, *ON and *OFF are not valid. Modelled: *ZEROS."; zero=.true; end
  else if f~kind\=="N" then call fault "BAD_OPERAND","MOVEA of characters to the numbers" c~result,"IBM: both are of the same type."
  to=c~result~strip~upper; parse var to to "," .; parse var to to "(" .; from=c~two~strip~upper; parse var from from "," .; parse var from from "(" .; g=self~fieldOf(to)
  if \zero then do
    if f~digits\=r~digits then call fault "BAD_OPERAND","MOVEA between numbers of" f~digits "and" r~digits "digits","IBM: only between fields and elements with the same numeric length."
    if f~decimals\=r~decimals then call fault "NOT_MODELLED","MOVEA between" f~decimals "and" r~decimals "decimal positions"
  end
  if r~elements=0 then do; self~emit("CPYNV" r~text"," self~firstNumber(f,from)";"); return; end
  i=self~fresh("B"); if r~whole then self~emit("CPYNV" i", 1;"); else self~emit("CPYNV" i"," r~index";"); top=self~fresh("@"); out=self~fresh("@"); j=self~fresh("B"); ones=(\zero & f~elements=0)
  if \zero & \ones then do; h=self~fieldOf(from); if f~whole then self~emit("CPYNV" j", 1;"); else self~emit("CPYNV" j"," f~index";"); end
  self~place(top); self~emit("CMPNV(B)" i"," r~elements "/ HI("out");")
  if zero then self~emit("CPYNV" g~name"("i"), 0;")
  else if ones then do; self~emit("CPYNV" g~name"("i")," f~text";"); if \pad then self~emit("B" out";"); zero=.true; end
  else do; rest=self~fresh("@"); on=self~fresh("@"); self~emit("CMPNV(B)" j"," f~elements "/ HI("word(rest out,1+\pad)");"); self~emit("CPYNV" g~name"("i")," h~name"("j");"); self~emit("B" on";"); self~place(rest); if pad then self~emit("CPYNV" g~name"("i"), 0;"); self~place(on); self~emit("ADDN(S)" j", 1;"); end
  if ones & pad then do; self~emit("ADDN(S)" i", 1;"); again=self~fresh("@"); self~place(again); self~emit("CMPNV(B)" i"," r~elements "/ HI("out");"); self~emit("CPYNV" g~name"("i"), 0;"); self~emit("ADDN(S)" i", 1;"); self~emit("B" again";"); end
  else do; self~emit("ADDN(S)" i", 1;"); self~emit("B" top";"); end
  self~place(out)
::method firstNumber private
  use arg f,from
  if f~elements=0 then return f~text; if f~whole then return self~fieldOf(from)~name"(1)"; return f~text
::method moveZone private                  /* MLHZO: from the low, the last place, to the high, the first one */
  use arg c
  self~column53(c,""); f=self~text(c~two,c,"factor 2"); r=self~text(c~result,c,"a result field",.true); w=self~plain(r); s=self~plain(f)
  from=1; if c~op~substr(2,1)=="L" then from=f~length; to=1; if c~op~substr(3,1)=="L" then to=r~length
  self~emit("CPYHEXZZ" w"("to":1)," s"("from":1);"); if w\==r~text then self~emit("CPYBLA" r~text"," w";")
::method clear private
  use arg c
  self~none(c); if (c~one=="" | c~one=="*NOKEY") & (c~two=="" | c~two=="*ALL") then if self~clearRecord(c,"CLEAR",c~result~strip,c~two\=="",c~one\=="") then return
  if c~two=="*ALL" & c~one=="" then nop; else if c~one c~two\="" then call fault "BAD_OPERAND","CLEAR with" (c~one c~two)~strip "of" c~result~strip", which is no record format"
  t=c~result~strip; if t~pos(",")>1 then do; f=self~fieldOf(t~left(t~pos(",")-1)~strip); if f\==.nil then if f~varying then do; self~assignText(c,t~left(t~pos(",")-1)~strip"("t~substr(t~pos(",")+1)~strip") = ''"); return; end; end      /* one element of a varying array (dev54): as an assignment of no characters */
  f=self~fieldOf(c~result~strip); if f\==.nil then if f~wide then do; self~assignText(c,c~result~strip "= ''"); return; end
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
  use arg f
  b=self~structBytes(f,"","CLEAR"); if f~dim>0 then self~put(".A."f~name,b~copies(f~dim)); else self~put(f~name,b)
/* CLEAR and RESET of ILE RPG with a place in brackets or a name of any length: NAME(I), DS.SUB(I), a structure inside of a structure */
::method clearPlace private
  expose tk tp vary order
  use arg c,how
  t=c~two~strip; noKey=.false; all=.false; if t~upper~left(7)=="*NOKEY " then do; noKey=.true; t=t~substr(8)~strip; end; if t~upper~left(5)=="*ALL " then do; all=.true; t=t~substr(6)~strip; end
  if self~clearRecord(c,how,t~upper,all,noKey) then return; if noKey then call fault "BAD_OPERAND",how "*NOKEY" t", which is no record format of a disk file"
  tk=self~xTokens(t); tp=2; w=tk[1][2]; f=self~fieldOf(w); if tk[1][1]\=="I" then call fault "BAD_OPERAND",how t
  if w=="*IN" & tk~items=1 then do; self~ending(""); self~emit('CPYBREP .INS, "0";'); return; end
  if f==.nil then do; if w~left(3)=="*IN" & how=="CLEAR" then do; self~assignText(c,t "= *OFF"); return; end; call fault "UNDEFINED_LABEL",w "is not defined"; end
  ix=.array~new; if self~xIs("(") then do; do forever; tp=tp+1; ix~append(self~xIndex(self~xNum(self~xOr),f,ix~items+1)); if \self~xIs(",") then leave; end; self~xNeed(")"); end
  if tp<=tk~items then call fault "BAD_OPERAND",how t
  if how=="RESET" & (ix~items>0 | f~owner\==.nil | f~date) then do
    if self~hasInzsr then call fault "NOT_MODELLED","RESET" t "in a program with *INZSR","Modelled there: a field, an array or a data structure as a whole, and no date."
    if f~date & f~owner==.nil & f~elements=0 then do; self~initial(f); return; end; if f~owner==.nil & f~type\=="D" then call fault "NOT_MODELLED","RESET" t,"Modelled: a field, an array, a data structure, or a subfield."
    inner=""; if f~struct then inner=f; if f~type=="D" | f~struct then do; ds=f; if f~struct then ds=f~owner; b=self~structBytes(ds,inner,"INZ"); end; else do; h=f~copy; h~elements=0; if h~value~isA(.array) then h~value=.nil; if f~value==.nil then b=copies("40"x,f~native); else b=self~oneImage(h,"INZ"); end
    z=self~fresh("C",b~length); self~put(z"(1:"||b~length")",b); self~everywhere(f,ix,z"(1:"||b~length")"); return
  end
  if how=="RESET" then do; d=c~copy; d~op="RESET"; d~result=f~name; d~two=""; self~reset(d); return; end
  if f~type=="D" & ix~items=0 then do; self~clearStructure(f); return; end
  if f~type=="D" | f~struct then do
    inner=""; if f~struct then inner=f; ds=f; if f~struct then ds=f~owner; b=self~structBytes(ds,inner,"CLEAR"); z=self~fresh("C",b~length); self~put(z"(1:"||b~length")",b)
    self~everywhere(f,ix,z"(1:"||b~length")"); return
  end
  if f~elements>0 & ix~items=0 & f~owner==.nil then do; d=c~copy; d~op="CLEAR"; d~result=f~name; d~two=""; if f~date | f~type=="N" & pos(f~store,"WF")>0 then do; h=f~copy; h~elements=0; z=self~fresh("C",f~size); self~put(z"(1:"f~size")",self~oneImage(h,"CLEAR")); i=self~fresh("B"); top=self~fresh("@"); self~emit("CPYNV" i", 1;"); self~place(top); self~emit("CPYBLA" f~name"("i")," z"(1:"f~size");"); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," f~elements "/ NHI("top");"); end; else self~clear(d); return; end
  if f~owner==.nil | f~dims~items=0 then do; if f~varying then z="''"; else if f~ind then z="*OFF"; else if f~type=="C" & \f~date then z="*BLANKS"; else if f~date then z="*LOVAL"; else z=0
    if f~date then z=word("D T Z",pos(f~dt,"DTS"))"'".RpgTranslator~noDate(f~dt)"'"
    if f~elements>0 & ix~items=0 then do; d=c~copy; d~op="CLEAR"; d~result=f~name; d~two=""; self~clear(d); return; end
    self~assignText(c,t "=" z); return; end
  h=f~copy; h~elements=0; b=self~oneImage(h,"CLEAR"); z=self~fresh("C",b~length); self~put(z"(1:"||b~length")",b); self~everywhere(f,ix,z"(1:"||b~length")")
/* CLEAR and RESET of a record format.  IBM: without *ALL the fields that are output in the program: of a disk file when the format is written or updated here, of a
 * display file the fields with the usage output or both, and always the indicators that condition its fields; *NOKEY leaves the key fields alone */
::method clearRecord private
  expose formats files ops outputs four
  use arg c,how,w,all,noKey
  f=formats[w]; if f==.nil then return .false; if self~fieldOf(w)\==.nil then return .false; if f~bare then call fault "BAD_OPERAND",how w", whose fields are no fields of the program","CLEAR the data structure that the record goes through."
  names=.array~new
  if f~printed\==.nil then do; given=all; do o over ops; if o~op=="WRITE" & o~two~strip~upper==w then given=.true; end; if noKey then call fault "BAD_OPERAND",how "*NOKEY" w; if given then do g over f~printed~format(w)~fields; if g~name\=="" then names~append(g~name); end; end
  else if f~screens\==.nil then do
    if noKey then call fault "BAD_OPERAND",how "*NOKEY" w", which is no record format of a disk file"
    do x over f~screens~formats; if x~name\==w then iterate; do g over x~fields; if all | pos(g~usage,"OBH")>0 then names~append(g~name); end; do i over x~conditions; self~set(i,0); end; end
  end
  else do
    given=all; if \given then do o over ops; if wordpos(o~op,"WRITE UPDATE UPDAT")>0 then if o~two~strip~upper==w | o~two~strip~upper==f~name then given=.true; end; if \given then do r over outputs; if r~file==f then given=.true; end
    if given then do x over f~fields; skip=.false; if noKey then do k over f~keys; if k~from=x~from then skip=.true; end; if \skip then names~append(x~name); end
  end
  do n over names; d=c~copy; d~one=""; d~conditions=.nil; if four then do; d~op=how"X"; d~result=""; d~two=n; self~clearPlace(d,how); end; else do; d~op=how; d~two=""; d~result=n; if how=="CLEAR" then self~clear(d); else self~reset(d); end; end
  return .true
::method everywhere private                /* the same bytes to every element that the indexes leave open */
  use arg f,ix,z
  open=.array~of(ix); do k=ix~items+1 to f~dims~items+(f~type=="D"); n=f~dim; if f~type\=="D" then n=f~dims[k][1]; more=.array~new; do x over open; do j=1 to n; y=x~copy; y~append(j); more~append(y); end; end; open=more; if open~items>2000 then call fault "NOT_MODELLED","CLEAR of" open~items "pieces of" f~name; end
  do x over open; self~emit("CPYBLA" self~spot(f,x)"," z";"); end
::method spot private                      /* the bytes of a subfield, or of an element of an array of structures, in the string over everything: S(place:length) */
  use arg f,ix
  ds=f; if f~type\=="D" then ds=f~owner; s=ds~name; if ds~dim>0 then s=".A."s
  if f~type=="D" then do; from=1; size=f~length; dims=.array~of(.array~of(f~dim,f~length)); end; else do; from=f~from-f~ahead; size=f~native; dims=f~dims; end
  if ix~items\=dims~items then call fault "BAD_OPERAND",f~name "needs" dims~items "index(es), and has" ix~items
  b=""; k=0
  do d over dims
    k=k+1; n=d[2]; if n=="L" then n=ds~length; i=ix[k]; if i~datatype("W") then do; from=from+(i-1)*n; iterate; end
    from=from-n; if b=="" then do; b=self~fresh("B"); self~emit("MULT" b"," i"," n";"); end; else do; x=self~fresh("B"); self~emit("MULT" x"," i"," n";"); self~emit("ADDN(S)" b"," x";"); end
  end
  if b=="" then return s"("from":"size")"; self~emit("ADDN(S)" b"," from";"); return s"("||b":"size")"
::method xIndex private                    /* an index, and it is inside of the array: status 121 if not -> a number or a binary variable */
  use arg v,f,k
  if v~decimals>0 then call fault "BAD_OPERAND","the index of" f~name "is no whole number"
  if f~type=="D" then do; most=f~dim; of=f; end; else if f~dims~items>=k then do; most=f~dims[k][1]; of=f; if f~dims[k][2]=="L" then of=f~owner; end; else do; most=f~elements; of=f; end
  if most=0 | k>max(1,f~dims~items) then call fault "BAD_OPERAND",f~name "is no array"
  if v~constant\==.nil then do; i=v~constant%1; if i<1 | i>most then call fault "OUTSIDE_ARRAY",f~name "has" most "elements, and" i "is none of them"; if of~live=="" then return i; b=self~fresh("B"); self~emit("CPYNV" b"," i";"); end
  else do; b=self~fresh("B"); self~emit("CPYNV" b"," v~text";"); end
  top=most; if of~live\=="" then do; top=".E."of~name; if of~live=="AUTO" & self~growing==1 then do; self~grow(of,b); top=most; end; end
  bad=self~fresh("@"); ok=self~fresh("@"); self~emit("CMPNV(B)" b", 1 / LO("bad");"); self~emit("CMPNV(B)" b"," top "/ NHI("ok");"); self~place(bad); self~message("RPG0121","An array index is out of range for" f~name".",0); self~place(ok); return b
::attribute growing private                /* 1 while the target of an assignment is read: an array with DIM(*AUTO) grows then */
::method grow private                      /* more elements, up to the one that is named: the new ones have their first value */
  use arg f,b
  ok=self~fresh("@"); self~emit("CMPNV(B)" b", .E."f~name "/ NHI("ok");"); self~emit("CMPNV(B)" b"," max(f~dim,f~elements) "/ HI("ok");"); self~fill(f,b); self~place(ok)
::method fill private                      /* the elements from .E.name + 1 to b get their first value, and .E.name is b */
  use arg f,b
  if f~type=="D" then x=self~structBytes(f,"","INZ"); else do; h=f~copy; h~elements=0; x=self~oneImage(h,"INZ"); if f~varying then x=x~substr(f~ahead+1); end
  z=self~fresh("C",x~length); self~put(z"(1:"||x~length")",x); i=self~fresh("B"); top=self~fresh("@"); out=self~fresh("@")
  self~emit("ADDN" i", .E."f~name", 1;"); self~place(top); self~emit("CMPNV(B)" i"," b "/ HI("out");"); self~emit("CPYBLA" self~bytesOf(f,i)"," z"(1:"||x~length");"); if f~varying & f~type\=="D" then self~emit("CPYNV .V."f~name"("i")," self~firstLength(f)";"); self~emit("ADDN(S)" i", 1;"); self~emit("B" top";"); self~place(out); self~emit("CPYNV .E."f~name"," b";")
::method bytesOf private                   /* an element as characters, also when it is a number */
  use arg f,i
  if f~type\=="N" | pos(f~store,"WF")>0 then return f~name"("i")"
  if f~owner\==.nil then return self~spot(f,.array~of(i)); b=self~fresh("B"); self~emit("SUBN" b"," i", 1;"); self~emit("MULT(S)" b"," f~size";"); self~emit("ADDN(S)" b", 1;"); return ".A."f~name"("||b":"f~size")"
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
      x=t~left(e-1)~strip; rest=t~substr(e+1); u=" "rest~upper" "; by=u~lastPos(" BY "); step="1"; first=max(u~pos(" TO "),u~pos(" DOWNTO ")); if by>0 & first>by then do; rest=rest~left(by-1) rest~substr(first) rest~substr(by,first-by); u=" "rest~upper" "; by=u~lastPos(" BY "); end      /* BY can stand before TO */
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
    when self~kindOf(c~result)=="W" then do    /* DO with an index of 1 or 8 bytes: as FOR */
      x=self~place2(c~result); a="1"; if c~one\=="" then a=self~place2(c~one); b="1"; if c~two\=="" then b=self~place2(c~two); self~assignText(c,x "=" a); self~place(top)
      self~emit("CMPBLA(B)" self~truth(x "<= ("||b")")', "1" / NEQ('end");"); d=.directory~new; d["step"]=x "=" x "+"; d["do"]=1; stack~append(.array~of("DO",c~line,end,again,top,d))
    end
    otherwise do                               /* DO: the index is compared with the limit before every pass */
      if c~result=="" then do; n=".I"c~line; self~once(n,"DCL DD" n "PKD(15,0) AUTO;"); x=n; end; else do; r=self~number(c~result,c,"a result field",.true); if r~decimals\=0 then call fault "BAD_OPERAND","DO counts with" c~result", which has decimal places"; x=r~text; if r~index\=="" & \r~index~datatype("W") then call fault "NOT_MODELLED","DO counts with" c~result; end
      a="1"; if c~one\=="" then a=self~number(c~one,c,"factor 1")~text; self~emit("CPYNV" x"," a";"); self~place(top)
      b="1"; if c~two\=="" then do; v=self~number(c~two,c,"factor 2"); if v~kind=="F" then do; if v~name=="*LOVAL" then call fault "BAD_OPERAND","DO with *LOVAL as its limit"; like=.RpgValue~number("",15,0); if c~result\=="" then like=self~number(c~result,c,"the index"); b=self~nines(v,like); end; else b=v~text; end; self~emit("CMPNV(B)" x"," b "/ HI("end");"); stack~append(.array~of("DO",c~line,end,again,top,x))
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
  f=stack[stack~items]; kind=f[1]; isFor=.false; if kind=="DO" then if f[6]~isA(.directory) then isFor=(f[6]["do"]\==1)
  if c~op\=="END" then if c~op\=="END"word("DO IF SL CS",wordpos(kind,"DO IF SELEC CAS")) & \(isFor & c~op=="ENDFOR") | (c~op=="ENDDO" & isFor) then call fault "BAD_DIRECTIVE",c~op "stands where the" kind "group ends that began on line" f[2]
  if c~conditions\==.nil & kind\=="DO" then call fault "BAD_DIRECTIVE",c~op "takes no conditioning indicators here"
  stack~delete(stack~items); isDo=f[6]~isA(.string); if f[6]~isA(.directory) then isDo=(f[6]["do"]==1); if c~two\=="" & (kind\=="DO" | \isDo) then call fault "BAD_OPERAND",c~op "takes no factor 2 here"
  if kind=="DO" then do
    self~place(f[4]); if c~conditions\==.nil then self~unless(c~conditions,f[3])
    if f[6]~isA(.string) then do; b="1"; if c~two\=="" then b=self~number(c~two,c,"factor 2")~text; self~emit("ADDN(S)" f[6]"," b";"); self~emit("B" f[5]";"); end
    else if f[6]==.nil then self~emit("B" f[5]";")
    else if f[6]~isA(.directory) then do; b=""; if f[6]["do"]==1 then do; b=" (1)"; if c~two\=="" then b=" ("self~place2(c~two)")"; end; self~assignText(c,f[6]["step"]||b); self~emit("B" f[5]";"); end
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
    if self~oddPair(c) then do; self~relate(c); if x\=="" then do; self~relation(c,3); self~emit("CMPBLA(B)" self~truth(self~place2(c~one) word("= <> > < >= <=",wordpos(x,"EQ NE GT LT GE LE")) self~place2(c~two))', "1" / NEQ('skip");"); end; x=""; end
    else do; a=self~need(c~one,c,"factor 1"); b=self~need(c~two,c,"factor 2"); y=self~comparison(a,b,c); self~indicate(c,y[1],y[2]); end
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
  expose subs line decls scope procs
  use arg n
  if n=="" then call fault "BAD_OPERAND","a subroutine needs its name"
  if scope\=="" & n~pos("..")=0 then do; if \procs[scope]~subs~hasIndex(n) then call fault "UNDEFINED_LABEL","EXSR" n "in the procedure" scope", which has no such subroutine","IBM: a procedure performs its own subroutines only."; n=scope".."n~strip("L","*"); end
  self~known(n,line); n=n~strip("L","*"); self~emit("CALLI .S."n", *, .R."n";")
::attribute softs private
::attribute subPast private
::attribute dynamic private                /* 1: a subroutine of the main part has a MONITOR, and what is on around it is known only while the program runs */
::method known private
  expose subs decls
  use arg n,l
  if subs[n]==.nil then do; subs[n]=l; decls~append("DCL INSPTR .R."n~strip("L","*")";"); end
::method begin private
  expose subs inSub scope procs
  use arg c
  if inSub\=="" then call fault "BAD_DIRECTIVE","BEGSR stands inside the subroutine" inSub; n=c~one; if n\=="*PSSR" & n\=="*INZSR" then self~nameOk(n)
  if scope\=="" then do                       /* a subroutine of a procedure: what stands before it goes past it */
    if n=="*INZSR" then call fault "BAD_OPERAND","*INZSR in the procedure" scope; if self~reaches(procs[scope],scope) then call fault "NOT_MODELLED","a subroutine in" scope", which calls itself","Where a subroutine returns to is kept once for each subroutine."
    self~closed; self~subPast=self~fresh("@"); self~emit("B" self~subPast";"); n=scope".."n~strip("L","*")
  end
  if subs[n]\==.nil then if subs[n]=0 then call fault "LABEL_TWICE","there are two subroutines" n
  self~known(n,0); subs[n]=0; inSub=n; self~emit("ENTRY .S."n~strip("L","*") "INT;")
::method finish private
  expose inSub hasPssr srLeave
  use arg c
  if inSub=="" then call fault "BAD_DIRECTIVE","ENDSR stands outside of a subroutine"; self~closed; if c~one\=="" then self~tag(c~one)
  if symbol("srLeave")=="VAR" then if srLeave\=="" then do; self~place(srLeave); srLeave=""; end      /* LEAVESR comes here */
  ofFile=self~isInfsr(inSub); if c~two\=="" & inSub\=="*PSSR" & \ofFile then call fault "BAD_OPERAND","ENDSR takes a point of return for *PSSR and for the subroutine of INFSR only"
  if inSub~pos("..")>0 then do; if c~two\=="" then call fault "BAD_OPERAND","ENDSR" c~two "in a procedure"; self~emit("B .R."inSub";"); self~place(self~subPast); inSub=""; return; end
  if inSub=="*PSSR" then do                    /* after an error: go on where factor 2 says; after EXSR: go back */
    back=self~fresh("@"); self~once(".ERROR",'DCL DD .ERROR CHAR(1) STAT INIT("0");'); self~emit('CMPBLA(B) .ERROR, "1" / NEQ('back");"); self~emit('CPYBLA .ERROR, "0";')
    self~returnPoint(c); self~place(back)
  end
  if ofFile & c~two\=="" then do               /* the same for the subroutine of INFSR */
    back=self~fresh("@"); self~once(".INFS",'DCL DD .INFS CHAR(1) STAT INIT("0");'); self~emit('CMPBLA(B) .INFS, "1" / NEQ('back");"); self~emit('CPYBLA .INFS, "0";'); self~returnPoint(c); self~place(back)
  end
  self~emit("B .R."inSub~strip("L","*")";"); inSub=""
::method isInfsr private                   /* is it the subroutine of INFSR(name) of a file? */
  expose fileOrder
  use arg n
  if n=="*PSSR" | n~pos("..")>0 then return .false; do f over fileOrder; if f~words~isA(.directory) then if f~words["INFSR"]\==.nil then if f~words["INFSR"]~upper==n then return .true; end; return .false
/* Factor 2 of ENDSR.  IBM: a literal in apostrophes, a named constant, or a field of six characters that holds *CANCL, *DETC, *GETIN or *TOTC; the field is blank afterwards.
 * Blank, or anything else, gives the error to RPG's own handler, which ends the program. */
::method returnPoint private
  use arg c
  to=c~two~strip; if to=="" then to="*CANCL"; points="*CANCL *DETC *GETIN *TOTC"; labels=".@CANCEL .@DETAIL .@TOP .@TOTAL"; f=.nil
  if to~left(1)=="'" then to=to~strip("B","'")~strip; else if to~left(1)\=="*" then do; f=self~fieldOf(to); if f==.nil then call fault "UNDEFINED_LABEL","ENDSR" to": it is not defined"; if f~type=="K" then do; to=f~value~strip("B","'")~strip; f=.nil; end; end
  if f==.nil then do; k=wordpos(to,points); if k=0 then call fault "NOT_MODELLED","ENDSR with" to,"Modelled: *CANCL *DETC *GETIN *TOTC, or blank."; if k>1 then self~emit("MODEXCPD .ANY, X'A000', X'01';"); self~emit("B" word(labels,k)";"); return; end
  v=self~text(to,c,"factor 2"); if v~length<6 then call fault "BAD_OPERAND","ENDSR" to", which has" v~length "characters","IBM: a field of six."; t=self~fresh("C",6); self~emit("CPYBLAP" t"(1:6),"  v~text', " ";'); self~emit("CPYBREP" v~text', " ";'); self~emit("MODEXCPD .ANY, X'A000', X'01';")
  do k=2 to 4; self~emit("CMPBLAP(B)" t'(1:6), "'word(points,k)'", " " / EQ('word(labels,k)");"); end; no=self~fresh("@"); self~emit("CMPBLAP(B)" t'(1:6), "*OFL", " " / NEQ('no");"); self~message("ASM0005","The return point *OFL is not modelled.",0); self~place(no); self~emit("B .@CANCEL;")
::method returns private
  expose ends
  ends=.true; self~emit("B .@RETRN;")
/* ---- the cycle ---- */
::method cycle private                     /* IBM's program cycle, with a primary file or without one */
  expose procs tracked code note name plists indicators subs hasPssr errorTo messages lists primary fileOrder tails here usesDate order
  use arg detail,total,routines
  main=code; dOut=.array~new; tOut=.array~new; oOut=.array~new; code=dOut; self~output("HD"); dTail=here; here=""; code=tOut; self~output("T"); tTail=here; here=""; code=oOut; self~output("HDT",,.true); oTail=here; here=""; code=main; note=""
  called=(name\=="MAIN"); entry=.array~new; if plists["*ENTRY"]\==.nil then entry=plists["*ENTRY"]
  if primary==.nil & self~seconds~items>0 then do; primary=self~seconds[1]; self~seconds~delete(1); end      /* IBM: without a primary file the first secondary file is it */
  p=primary; if p\==.nil then do; self~indicator("LR"); self~fileAreas(p); end; inputs=.array~new; if p\==.nil then do; inputs~append(p); inputs~appendAll(self~seconds); end
  halts=.array~new; do i over indicators~allIndexes~sort; if i~left(1)=="H" then halts~append(i); end
  totals=(total~items>0 | tOut~items>0); first=(totals | p\==.nil); if first then self~once(".FIRST",'DCL DD .FIRST CHAR(1) STAT INIT("1");')
  disk=.array~new; do f over fileOrder; if f~device=="DISK" then disk~append(f); end; shut=disk~copy; do pn over procs~allIndexes~sort; do f over self~filesOf(procs[pn]); if f~words["STATIC"]\==.nil then shut~append(f); end; end
  if called | hasPssr then errorTo=".@ERROR"
  t="ENTRY *"; if entry~items>0 then t=t "(.PARMS)"; self~emit(t "EXT;")
  /* since dev38 every program keeps this, the first one too: a host can call it once more in the same job (machine~again) */
  do; self~once(".STATE",'DCL DD .STATE CHAR(1) STAT INIT("N");'); note="0 the cycle: did the call before end with LR?"; self~emit('CMPBLA(B) .STATE, "E" / EQ(.@FRESH);'); self~place(".@OPEN"); end
  if indicators["RT"]\==.nil then self~emit('CPYBLA .INRT, "0";')
  do x over entry; if x~one\=="" then do; note=x~line x~text~space; self~hand(x,x~result,x~one); end; end
  self~psdsStart; do f over order; if f~frame=="" & f~name~pos("..")=0 then self~sysValue(f); end
  if usesDate then do; note="0 the cycle: the date of the job"; self~emit('CPYBLAP .OP, "DATE", " ";'); self~emit("CALLX .P.MIFILEIO, .UDL, *;"); o=self~dateOrder; if o\=="MDY" then do k=1 to 3; self~emit("CPYBLA .UDATEX("2*k-1":2), .UDATEC("word("1 3 5",pos(o~substr(k,1),"MDY"))":2);"); end; end
  self~emit('CMPBLA(B) .STATE, "R" / EQ(.@BEGUN);')
  do f over disk; if f~uc then iterate; note="0 the cycle: the file" f~name "is opened"; self~io(f,"OPEN"); self~checked(f,.nil,"","15"); end
  do a over self~filed; if a~loads\=="" then do; note="0 the array" a~name "is read"; self~arrayIn(a); end; end
  if self~manyFiles(inputs) then self~manyBegin(inputs); if first then self~emit('CPYBLA .FIRST, "1";'); if indicators["1P"]\==.nil then self~emit('CPYBLA .IN1P, "1";')
  if subs["*INZSR"]\==.nil then do; note="0 the cycle: *INZSR"; self~emit("CALLI .S.INZSR, *, .R.INZSR;"); end
  do w over self~resets~allIndexes~sort; note="0 the cycle: the value for RESET" w; self~keptAfter(self~resets[w],.false); end
  self~place(".@BEGUN")
  self~place(".@TOP"); if dOut~items>0 then do; code~appendAll(self~labelled(dOut)); here=here||dTail; end; if indicators["1P"]\==.nil then self~emit('CPYBLA .IN1P, "0";')
  if halts~items>0 then note="0 the cycle: a halt indicator"
  do h over halts; self~emit("CMPBLA(B)" self~indicator(h)', "1" / EQ(.@CANCEL);'); end
  lr=(indicators["LR"]\==.nil)
  if lr then do; note="0 the cycle: LR"; self~emit('CMPBLA(B) .INLR, "1" / EQ(.@LAST);'); end
  if indicators["RT"]\==.nil then do; note="0 the cycle: RT"; self~emit('CMPBLA(B) .INRT, "1" / EQ(.@BACK);'); end
  if self~manyFiles(inputs) then self~manyNext(inputs)
  else if p\==.nil then do
    n=p~name; note="0 the cycle: the next record of" n
    do k=1 to 9; if indicators["L"k]\==.nil then self~emit("CPYBLA .INL"k', "0";'); end; do x over p~records; do i over x~every; self~emit("CPYBLA" self~indicator(i)', "0";'); end; end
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
  do f over fileOrder; if f~overflow~left(1)=="O" then self~emit("CPYBLA" self~indicator(f~overflow)', "0";'); end      /* the cycle sets OA to OG and OV off; any other indicator is for the program to set off */
  if lr then do; note="0 the cycle: LR"; self~emit('CMPBLA(B) .INLR, "1" / EQ(.@END);'); end
  if p\==.nil then do; self~place(".@MOVE"); note="0 the cycle: the fields of the record"; if self~manyFiles(inputs) then self~manyMove(inputs); else self~moveIn(p); end
  self~place(".@DETAIL"); if first then self~emit('CPYBLA .FIRST, "0";'); if detail~items>0 then do; code~appendAll(self~labelled(detail)); here=here||tails[1]; end; note="0 the cycle begins again"; self~emit("B .@TOP;")
  self~place(".@LAST"); if lr then self~emit('CPYBLA .INLR, "1";'); do k=1 to 9; if indicators["L"k]\==.nil then self~emit("CPYBLA .INL"k', "1";'); end; self~emit("B .@TOTAL;")
  self~place(".@RETRN"); do h over halts; self~emit("CMPBLA(B)" self~indicator(h)', "1" / EQ(.@HALTED);'); end
  if lr then self~emit('CMPBLA(B) .INLR, "1" / EQ(.@END);')
  self~place(".@BACK"); self~takeBack(entry); self~emit('CPYBLA .STATE, "R";'); self~emit("RTX *;")
  self~place(".@END"); do a over self~filed; if a~stores\=="" then do; note="0 the array" a~name "is written"; self~arrayOut(a); end; end; do w over self~papers~allIndexes~sort; note="0 the last line of" w; self~paperEnd(self~papers[w]); end; do f over shut; self~io(f,"CLOSE"); end; self~takeBack(entry); self~emit('CPYBLA .STATE, "E";'); self~emit("RTX *;")
  if errorTo\=="" then do; self~place(".@ERROR"); note="0 an error that no indicator took"; self~emit("MODEXCPD .ANY, X'2000', X'01';"); if hasPssr then do; if tracked then self~whatFailed; self~fileFlag; go=self~fresh("@"); self~emit('CMPBLA(B) .FX, "1" / NEQ('go");"); self~emit('CPYBLA .FX, "0";'); self~emit("B .@CANCEL;"); self~place(go); self~once(".ERROR",'DCL DD .ERROR CHAR(1) STAT INIT("0");'); self~emit('CPYBLA .ERROR, "1";'); self~emit("CALLI .S.PSSR, *, .R.PSSR;"); end; end
  self~place(".@CANCEL"); note="0 the program is given up, and its caller gets RPG9001"; do f over shut; self~io(f,"CLOSE"); end; self~emit('CPYBLA .STATE, "E";'); self~message("RPG9001","The RPG program" name "ended with an error.",1); self~emit("RTX *;")
  if halts~items>0 then do; self~place(".@HALTED"); note="0 a halt indicator is on: the caller is told so"; do f over shut; self~io(f,"CLOSE"); end; self~emit('CPYBLA .STATE, "E";'); self~message("RPG0231","The RPG program" name "ended with a halt indicator on.",1); self~emit("RTX *;"); end
  do; self~place(".@FRESH"); note="0 after LR everything has its first value again"; do pn over procs~allIndexes~sort; self~emit("CPYNV .D."pn", 0;"); end; if self~bound\==.true then self~fresher; self~emit('CPYBLA .STATE, "N";');      /* no call of a procedure is open any more; what a module has for itself stays as it is when one of its procedures failed */ self~emit("B .@OPEN;"); end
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
    if f~parm | f~type=="K" | f~owner\==.nil | f~frame\=="" | f~template then iterate
    self~initial(f)
  end
::method initial private                   /* one field, array or data structure as at the beginning */
  expose order
  use arg f
  if f~based\=="" then return
  if f~type=="P" then do; if f~owner==.nil then self~emit("CPYBWP" f~name", *;"); return; end
  if f~varying & f~addressed & f~elements=0 then do; self~put(".VA."f~name,self~oneImage(f,"INZ")); return; end
  if f~wide then do; if f~varying then do; n=0; if f~value\==.nil then if f~value\=="BLANK" then n=self~firstLength(f); self~emit("CPYNV .V."f~name"," n";"); end; self~put(f~name,self~image(f)); return; end
  if f~live\=="" then self~emit("CPYNV .E."f~name", 0;")
  if f~type=="D" then do; b=self~structBytes(f,"","INZ"); if f~dim>0 then do; self~put(".A."f~name,b~copies(f~dim)); return; end; if f~occurs>0 then do; self~put(".O."f~name,b~copies(f~occurs)); self~emit("SETSPP .Q."f~name", .O."f~name";"); self~emit("CPYNV .K."f~name", 1;"); end; else self~put(f~name,b); return; end
  if f~elements=0 & f~type=="N" & (f~store=="W" | f~store=="F") then do; v=0; if f~value\==.nil then v=f~value; if \v~datatype("N") then call fault "BAD_OPERAND","the first value" v "of" f~name "is no number"; self~put(f~name,f~encoded(v,"")); return; end
  if f~elements>0 & f~varying then do; i=self~fresh("B"); top=self~fresh("@"); self~emit("CPYNV" i", 1;"); self~place(top); self~emit("CPYNV .V."f~name"("i"), 0;"); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," f~elements "/ NHI("top");"); end
  if f~elements>0 & f~elements*f~size>self~longest then do      /* element by element */
    i=self~fresh("B"); top=self~fresh("@"); self~emit("CPYNV" i", 1;"); self~place(top); if f~type=="N" then self~emit("CPYNV" f~name"("i"), 0;"); else self~emit("CPYBREP" f~name"("i')'||', " ";'); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," f~elements "/ NHI("top");"); return
  end
  if f~elements>0 & f~ind & f~value==.nil then do; self~emit("CPYBREP .A."f~name', "0";'); return; end
  if f~elements>0 then do; self~put(".A."f~name,self~image(f)); return; end
  if f~value\==.nil then self~emit(word("CPYBLAP CPYNV",1+(f~type=="N")) f~name"," self~first(f)||word(',_"_" -',1+(f~type=="N"))~translate(" ","_")~strip("T","-")";")
  else if f~type=="N" then self~emit("CPYNV" f~name", 0;"); else self~emit("CPYBREP" f~name', " ";')
  if f~varying then self~emit("CPYNV .V."f~name"," self~firstLength(f)";")
::method hasInzsr private
  expose ops
  do o over ops; if o~op=="BEGSR" & o~one=="*INZSR" then return .true; end; return .false
::attribute resets private
::method keptAfter private                 /* IBM: with *INZSR the value that RESET restores is the one behind *INZSR: a copy of each field that is reset is made there */
  expose decls
  use arg f,back
  if f~wide | f~occurs>0 | f~live\=="" | f~elements*f~size>self~longest then call fault "NOT_MODELLED","RESET" f~name "in a program with *INZSR"
  op="CPYBLA"; from=f~name; n=".RS."f~name; if f~type=="D" then do; size=f~length*max(1,f~dim); if f~dim>0 then from=".A."f~name; y="CHAR("size")"; end; else if f~elements>0 then do; from=".A."f~name; y="CHAR("f~elements*f~size")"; end; else do; y=f~declared; if f~type=="N" & pos(f~store,"WF")=0 then op="CPYNV"; end
  if self~resets~hasIndex(f~name)=.false then do; self~resets[f~name]=f; decls~append("DCL DD" n y "STAT;"); if f~varying then do; decls~append("DCL DD .RV."f~name||copies("("f~elements")",f~elements>0) "BIN(4) STAT;"); end; end
  if f~varying & f~elements>0 then call fault "NOT_MODELLED","RESET of the array" f~name "of varying length in a program with *INZSR"
  if back then do; self~emit(op from"," n";"); if f~varying then self~emit("CPYNV .V."f~name", .RV."f~name";"); end
  else do; self~emit(op n"," from";"); if f~varying then self~emit("CPYNV .RV."f~name", .V."f~name";"); end
::method reset private                     /* RESET name: the value that it had when the program began */
  expose ops fields
  use arg c
  self~none(c); if (c~one=="" | c~one=="*NOKEY") & (c~two=="" | c~two=="*ALL") then if self~clearRecord(c,"RESET",c~result~strip,c~two\=="",c~one\=="") then return
  if c~one\=="" | c~two\=="" & c~two\=="*ALL" then call fault "NOT_MODELLED","RESET with factors","Modelled: RESET and the name of a field, an array or a data structure."
  f=self~fieldOf(c~result~strip)
  if f==.nil then call fault "NOT_MODELLED","RESET" c~result~strip,"Modelled: a field, an array or a data structure, named as a whole."
  if f~parm | f~type=="K" | f~owner\==.nil | f~frame\=="" | f~table then call fault "NOT_MODELLED","RESET" f~name,"Modelled: a field, array or data structure of the main part; no subfield, parameter, table or local."
  if self~hasInzsr | f~sys==1 then do; self~keptAfter(f,.true); return; end
  if f~starts\==.nil then if f~starts[f~starts~items]~upper~pos("()")>0 then call fault "NOT_MODELLED","RESET" f~name", an array with INZ(*SYS)"
  self~initial(f); if f~starts\==.nil then self~sysValue(f)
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
    top[2]=top[2]+1; l=top[1][top[2]]; inCopy=(sources~items>1); if \inCopy then n=n+1; form=""; limited=.false
    map~append(n)
    if ended then do; out~append(""); iterate; end
    if \inCopy then do; if n>first & l~left(2)=="**" then data=.true; end
    else do
      if top[2]=1 & l~strip~upper=="**FREE" then do; out~append(""); iterate; end
      if l~left(2)=="**" then call fault "NOT_MODELLED","compile-time data in the copy member" top[3]
      free=(top[1][1]~strip~upper=="**FREE")      /* the member has its own form: a mark in front of its lines says which to the reader of the free form */
      if free & \whole then do; form="01"x; if l\=="" then l=copies(" ",7)l; end
      else if whole & \free then do; form="02"x; limited=.true; end
    end
    if data then do; out~append(l); iterate; end
    d=""; t=l~strip
    if t~left(1)=="/" & t~left(2)\=="//" then if whole & \limited then d=t; else if l~left(6)~strip=="" | l~substr(7,1)=="/" then if l~substr(7,1)=="/" | l~left(7)~strip=="" then d=t
    if (\whole | limited) & l~substr(7,1)=="/" then d=l~substr(7)~strip
    if d~left(2)=="//" then do; out~append(""); iterate; end      /* a comment */
    if d~pos("//")>0 then d=d~left(d~pos("//")-1)~strip
    if d=="" then if l~upper~pos("EXEC SQL INCLUDE ")>0 then do; x=l~strip~upper~translate(" ",";"); if x~subword(1,3)=="EXEC SQL INCLUDE" & x~words=4 & wordpos(x~word(4),"SQLCA SQLDA")=0 & l~strip~right(1)==";" then d="/COPY" x~word(4); end      /* a member of source, as with /COPY */
    w=d~word(1)~upper
    if wordpos(w,"/DEFINE /UNDEFINE /IF /ELSEIF /ELSE /ENDIF /EOF /COPY /INCLUDE")=0 then do; if \on then out~append(""); else if form=="01"x then out~append(form||l~substr(8)); else out~append(form||l); iterate; end
    line=n; rest=d~subword(2)~upper~strip; out~append("")
    select case w
      when "/COPY","/INCLUDE" then if on then do  /* the member stands here, as if its lines were written here */
        m=rest~changestr("'","")~changestr('"',"")~word(1); if m=="" then call fault "BAD_DIRECTIVE",w "names no member"
        copy=.nil; if members\==.nil then copy=members["COPY:"m]
        if copy==.nil & wordpos(m,"QSYSINC/QRPGLESRC,QUSEC QRPGLESRC,QUSEC QUSEC")>0 then copy=.array~of("     DQUSEC            DS","     D QUSBPRV                 1      4B 0","     D QUSBAVL                 5      8B 0","     D QUSEI                   9     15","     D QUSERVED               16     16")      /* the error code of the APIs of IBM i: the names of IBM, the places from the API reference */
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
  if x=="*CRTBNDRPG" then return \no; if x=="*CRTRPGMOD" | x=="*OPENRPG" then return no      /* the command that compiles here makes a program; *OPENRPG is a name of another compiler */
  if x=="" | x~left(1)=="*" then call fault "NOT_MODELLED",w "DEFINED(" || x || ")","Modelled: a name that the source defines with /DEFINE, *CRTBNDRPG and *CRTRPGMOD."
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
  use arg id,t,up,given=""
  self~messageAreas; if tracked & id~left(3)=="RPG" & up=0 then do; self~statusField; self~emit("CPYNV .ST," id~right(4)~trunc";"); self~emit('CPYBLA .SENT, "1";'); end; self~emit('CPYBLA .M.ID, "'id'";'); self~emit('CPYBLAP .M.FILE, "QRPGMSG   *LIBL", " ";'); if given=="" then self~emit('CPYBLAP .M.TEXT,' self~quoted(t)', " ";'); self~emit("CPYNV .M.SIZE," word(given t~length,1)";"); self~emit('CPYBLAP .M.TYPE, "*ESCAPE", " ";'); self~emit('CPYBLAP .M.TO, "*", " ";'); self~emit("CPYNV .M.UP," up";"); self~emit("CALLX .P.QMHSNDPM, .MESSAGE, *;")
::method display private                   /* DSPLY: up to 52 characters; a number right adjusted, without its leading zeros */
  expose four
  use arg c
  self~none(c); if c~result\=="" then do; if \four then call fault "NOT_MODELLED","DSPLY with a result field, which waits for an answer"; n=c~copy; n~two="|"self~asWritten(c~result)"|"self~asWritten(c~one); n~one=""; n~result=""; self~displayAnswer(n); return; end; if wordpos(c~two,"*EXT QSYSOPR")=0 & c~two\=="" & c~two\=="'QSYSOPR'" then call fault "NOT_MODELLED","DSPLY to" c~two
  if four then do; f=self~fieldOf(c~one~translate(" ",",")~word(1)); if f\==.nil then if f~varying | f~date | f~deep | f~type=="N" & pos(f~store,"WF")>0 then do; n=c~copy; n~two=self~asWritten(c~one); n~one=""; self~displayExpression(n); return; end; end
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
  expose decls lists four
  use arg c
  o=c~op; if o~left(3)=="DSP" then o=o~substr(4); nm=c~two~strip; f=self~screenOf(nm); x=f~screens~format(nm); n=f~name
  ds=.nil; if c~result\="" & four then ds=self~screenDs(c,x,o,f)
  if c~one\="" | c~result\="" & ds==.nil | c~hi c~lo c~eq\="" then call fault "NOT_MODELLED",o "of a record format with factor 1, a result field or resulting indicators","Modelled:" o "and the name of the record format. When the workstation is gone it is status 1255."
  if x~kind=="SFL" then call fault "BAD_OPERAND",o "of" nm", which is a subfile record","A subfile is shown with EXFMT or WRITE of its control format; its records take WRITE, CHAIN, UPDATE and READC."
  self~screenAreas(f)
  if o\=="READ" then do
    j=0; do g over x~fields; j=j+1; if pos(g~usage,"OBH")=0 then iterate; w=g~name; if ds\==.nil then w=ds~prefix||w; if g~type=="A" then self~emit("CPYBLA .D."nm"."j"," w";"); else self~emit("CPYNV .D."nm"."j"," w";"); end
    self~indicatorsTo(f)
  end
  self~emit('CPYBLAP .K.'n'(1:10), "'nm'", " ";'); self~emit('CPYBLAP .OP, "'word("EXFMT DSPWRITE DSPREAD",wordpos(o,"EXFMT WRITE READ"))'", " ";'); self~emit("CALLX .P.MIFILEIO, .IO."n", *;"); self~feedback(f,o)
  ok=self~fresh("@"); self~emit("CMPNV(B) .S."n", 0 / EQ("ok");"); self~fileError(f,"RPG1255","The workstation of the file" n "is gone.",0); self~place(ok)
  if o=="WRITE" then return
  /* the command key of the answer: one of KA to KY is on, and all the others are off */
  noKey=self~fresh("@"); self~emit('CPYBREP .INK, "0";'); self~emit("CMPNV(B) .F."n".KEY, 0 / EQ("noKey");"); self~emit("CPYBLA .INK(.F."n'.KEY:1), "1";'); self~place(noKey)
  if f~words["INDDS"]\==.nil then ids=self~fieldOf(f~words["INDDS"]~upper)
  keys=.array~new; keys~appendAll(f~screens~keys); keys~appendAll(x~keys); done=.set~new
  do k over keys; if k[2]=="00" | done~hasIndex(k[2]) then iterate; done~put(k[2]); if f~words["INDDS"]\==.nil then do; if k[2]<=ids~length then self~emit("CPYBLA" ids~name"("||k[2]~trunc||":1), .R."n"("f~length-99+k[2]":1);"); end; else self~emit("CPYBLA" self~indicator(k[2])", .R."n"("f~length-99+k[2]":1);"); end
  j=0; do g over x~fields; j=j+1; if pos(g~usage,"IB")=0 then iterate; w=g~name; if ds\==.nil then w=ds~prefix||w; if g~type=="A" then self~emit("CPYBLA" w", .D."nm"."j";"); else self~emit("CPYNV" w", .D."nm"."j";"); end
::method screenDs private                  /* EXFMT, WRITE and READ of a display file with a data structure that LIKEREC or EXTNAME made of the format */
  use arg c,x,o,f
  d=self~fieldOf(c~result~strip); if d==.nil then call fault "UNDEFINED_LABEL",o":" c~result "is not defined"; if d~type\=="D" | d~occurs>0 | d~dim>0 | d~template then call fault "NOT_MODELLED",o "with" c~result~strip,"Modelled: a data structure that stands alone."
  if d~recordOf\==f~described"("||x~name")" then call fault "BAD_OPERAND",o "of" x~name "with" c~result~strip", which is not like this format","IBM: a data structure with LIKEREC(format : *ALL), or EXTNAME."
  need=word("*ALL *OUTPUT *INPUT",wordpos(o,"EXFMT WRITE READ")); if d~recordPart\=="*ALL" & d~recordPart\==need then call fault "BAD_OPERAND",o "needs a data structure with" word("*ALL *OUTPUT_or_*ALL *INPUT_or_*ALL",wordpos(o,"EXFMT WRITE READ"))~translate(" ","_")", and" c~result~strip "has the fields for" d~recordPart; return d
::method indicatorsTo private              /* the indicators for the workstation: *IN01 to *IN99, or the data structure of INDDS */
  use arg f
  n=f~name; w=f~words["INDDS"]; if w==.nil then do; self~emit("CPYBLA .R."n"("f~length-98":99), .INS;"); return; end
  ds=self~indicatorDs(f); self~emit("CPYBLAP .R."n"("f~length-98":99),"  ds~name', "0";')
::method screenAreas private               /* the control block, the record with its indicators, the name of the format and a record number, the result */
  expose decls lists
  use arg f
  n=f~name
  if f~declared then return
  do
    f~declared=.true; self~program("MIFILEIO"); self~once(".OP","DCL DD .OP CHAR(10) AUTO;")
    b=toEbcdic(f~outside~left(10)||"*LIBL"~left(10))~c2x||"00000000E2F0000000000000"||d2c(f~length,2)~c2x||d2c(10,2)~c2x||toEbcdic("C")~c2x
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
      self~indicatorsTo(f); if o=="WRITE" then self~emit("CPYNV .N."n"," r~text";")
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
      if c~lo\=="" then do; self~set(c~lo,1); self~emit("B" done";"); end; else self~fileError(f,"RPG1021","The record" rr "is in the subfile" nm "already.",0)
      self~place(full); self~emit('CPYBLA .EOF, "1";'); if c~eq\=="" then self~set(c~eq,1)      /* IBM: no error; the indicator in 75 and 76, and %EOF, say it */
    end
    when o=="UPDAT" then do
      self~emit("CMPNV(B) .S."n", 0 / EQ("done");")
      if c~lo\=="" then self~set(c~lo,1); else self~fileError(f,"RPG1221","Update of the subfile record" nm "without a record read before.",0)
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
::method dateChars private                 /* a date, a time or a timestamp as characters, in its form or in the one that is asked for */
  expose forms
  use arg v,f=""
  k=self~xKind(v); if f=="" then do; if v~items>2 then f=v[3]; else f=forms[k]; end; w=.RpgRuntime~form(k,f); if w==.nil then call fault "BAD_OPERAND",f "is no form of a" word("date time timestamp",pos(k,"DTS"))
  l=word("10 8 26",pos(k,"DTS")); t=v[2]
  if w[1]=="*ISO" & w[2]\=="" then do
    if t~left(1)=='"' then return .array~of("C","",1,l,l,t~substr(2,l))
    if t~right(3+l~length+1)=="(1:"l")" then return .array~of("C",t~left(t~length-4-l~length),1,l,l,.nil)
    return .array~of("C",t,1,l,l,.nil)
  end
  n=.RpgRuntime~size(k,w); self~rtPut("A",t); self~rt("DTWRITE",k||f,,"114"); r=self~fresh("C",n); self~emit("CPYBLA" r"(1:"n"), .RT.R(1:"n");"); return .array~of("C",r,1,n,n,.nil)
::method yearFits private                  /* a date with a year of two digits goes from 1940 to 2039: status 114 */
  use arg f,v
  if f~dt\=="D" then return; w=.RpgRuntime~form("D",f~fmt); if wordpos(w[1],"*MDY *DMY *YMD *JUL *CMDY *CDMY *CYMD")=0 then return
  self~rtPut("A",v[2]); self~rt("DTWRITE","D"f~fmt,,"114")
::method digitsOf private                  /* digits in a variable as a number */
  use arg t,n
  y=self~typed("ZND("n",0)",n); self~emit("CPYBLA" y[1]"," t";"); r=self~fresh("N",31,0); self~emit("CPYNV" r"," y[2]";"); return .RpgValue~number(r,n,0)
::method xForm private                     /* : *FORM behind a value, as written, or "" */
  expose tk tp
  use arg name
  if \self~xIs(":") then return ""; tp=tp+1; if tp>tk~items then call fault "BAD_OPERAND",name "needs a form behind the colon"; f=tk[tp][2]; tp=tp+1
  if tp<=tk~items then if tk[tp][1]=="O" & pos(tk[tp][2],"/-.,:")>0 & \(tk[tp][2]==":") then do; f=f||tk[tp][2]; tp=tp+1; end      /* *MDY/ */
  if f=="*JOBRUN" | f=="*LONGJOBRUN" then call fault "NOT_MODELLED",name "with the form" f; return f
::method readTime private                  /* characters, or a number, in a form -> a date, a time or a timestamp, or status 112 */
  use arg k,v,f,errors="112"
  if f=="" then f="*ISO"; w=.RpgRuntime~form(k,f); if w==.nil then call fault "BAD_OPERAND",f "is no form of a" word("date time timestamp",pos(k,"DTS"))
  if self~xKind(v)=="N" then do
    if v~decimals>0 then call fault "BAD_OPERAND","a number with decimal positions is no date"; f=w[1]"0"; if k=="S" then f="*ISO0"; if k=="T" & w[1]=="*USA" then call fault "BAD_OPERAND","a number has no form *USA of a time"
    n=.RpgRuntime~size(k,.array~of(w[1],"")); if k=="S" & v~digits<=14 then n=14; y=self~typed("ZND("n",0)",n); big=self~fresh("@"); ok=self~fresh("@")
    self~emit("CMPNV(B)" v~text", 0 / LO("big");"); self~emit("CMPNV(B)" v~text", P'"10**n"' / NLO("big");"); self~emit("CPYNV" y[2]"," v~text";"); self~emit("B" ok";"); self~place(big); self~message("RPG0112","The number is no date, time or timestamp.",0); self~place(ok); self~rtPut("A",y[1],n)
  end
  else do; v=self~xChar(v); self~rtPut("A",self~xFixed(v),v[4]); end
  self~rt("DTREAD",k||f,,errors); return self~rtTime(k)
::method rtTime private                    /* the result of the runtime as a value */
  use arg k
  l=word("10 8 26",pos(k,"DTS")); t=self~fresh("C",l); self~emit("CPYBLA" t"(1:"l"), .RT.R(1:"l");"); return .array~of(k,t"(1:"l")")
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
  if o=="+" & pos(self~xKind(a),"DT")>0 & pos(self~xKind(b),"DT")>0 & self~xKind(a)\==self~xKind(b) then do      /* a date and a time are a timestamp */
    if self~xKind(a)=="T" then do; x=a; a=b; b=x; end; t=self~fresh("C",26); self~emit("CPYBLA" t"(1:10)," a[2]";"); self~emit("CPYBLA" t'(11:1), "-";'); self~emit("CPYBLA" t"(12:8)," b[2]";"); self~emit("CPYBLA" t'(20:7), ".000000";'); return .array~of("S",t"(1:26)")
  end
  if self~xKind(a)=="U" & pos(self~xKind(b),"TS")>0 & o=="+" then do; x=a; a=b; b=x; end
  if pos(self~xKind(a),"TS")>0 & self~xKind(b)=="U" | self~xKind(a)=="D" & self~xKind(b)=="U" & pos(b[2],"HNSX")>0 then do
    k=self~xKind(a); if k=="T" & pos(b[2],"DMY")>0 | k=="D" & pos(b[2],"HNSX")>0 then call fault "BAD_OPERAND","a duration of days, months or years with a time, or one of hours with a date"
    self~rtPut("A",a[2]); n=b[3]; q=self~rtNumber("B",n); if o=="-" then self~emit("NEG(S) .RT.NB."q";"); self~rt("DTADD",k||b[2]~translate("U","X"),,"113"); return self~rtTime(k)
  end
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
  k=wordpos(w,"*DAYS *D *MONTHS *M *YEARS *Y *HOURS *H *MINUTES *MN *SECONDS *S *MSECONDS *MS"); if k=0 then call fault "BAD_OPERAND",name "with the unit" w
  return "DDMMYYHHNNSSXX"~substr(k,1)
::method xDate private                     /* %DATE %DAYS %MONTHS %YEARS %DIFF %SUBDT */
  expose tk tp
  use arg name
  if \self~xIs("(") & wordpos(name,"%DATE %TIME %TIMESTAMP")>0 then do; i=tp-1; if i=0 then i=.nil; tk~insert(.array~of("O",")"),i); tk~insert(.array~of("O","("),i); end      /* IBM: the brackets can be left out when nothing stands in them */
  self~xNeed("("); self~dateWork
  select case name
    when "%DAYS","%MONTHS","%YEARS","%HOURS","%MINUTES","%SECONDS","%MSECONDS" then do; v=self~xNum(self~xOr); self~xNeed(")"); if v~decimals>0 then call fault "BAD_OPERAND",name "takes a whole number"; return .array~of("U",word("D M Y H N S X",wordpos(name,"%DAYS %MONTHS %YEARS %HOURS %MINUTES %SECONDS %MSECONDS")),v); end
    when "%TIME","%TIMESTAMP" then do
      k=word("T S",1+(name=="%TIMESTAMP")); if self~xIs(")") then do; tp=tp+1; self~rt("DTNOW",k); return self~rtTime(k); end
      v=self~xOr; f=self~xForm(name); self~xNeed(")"); g=self~xKind(v); if g==k then return v
      if k=="T" & g=="S" then do; t=self~fresh("C",8); x=self~dateChars(v,"*ISO"); self~emit("CPYBLA" t"(1:8)," self~xPlain(x)"(12:8);"); return .array~of("T",t"(1:8)"); end
      if k=="S" & g=="D" then do; t=self~fresh("C",26); self~emit("CPYBLA" t"(1:10)," v[2]";"); self~emit("CPYBLA" t'(11:16), "-00.00.00.000000";'); return .array~of("S",t"(1:26)"); end
      if g\=="C" & g\=="N" then call fault "BAD_OPERAND",name "takes characters, a number or a timestamp"; return self~readTime(k,v,f)
    end
    when "%DATE" then do
      if self~xIs(")") then do; tp=tp+1; self~rt("DTNOW","D"); return self~rtTime("D"); end
      v=self~xOr; f=self~xForm(name); self~xNeed(")"); if self~xKind(v)=="D" then return v
      if self~xKind(v)=="S" then do; t=self~fresh("C",10); x=self~dateChars(v,"*ISO"); self~emit("CPYBLA" t"(1:10)," self~xPlain(x)"(1:10);"); return .array~of("D",t"(1:10)"); end
      if self~xKind(v)\=="C" & self~xKind(v)\=="N" then call fault "BAD_OPERAND","%DATE takes characters, a number or a timestamp"; if self~xKind(v)=="N" | wordpos(f,"*ISO *ISO-")=0 & f\=="" then return self~readTime("D",v,f)
      bad=self~fresh("@"); ok=self~fresh("@"); self~emit("CPYBLAP .DT.S," self~xFixed(v)', " ";')                 /* what is no date is status 112 when the program runs, also for a literal */
      if v[4]~datatype("W") then do; if v[4]\=10 then self~message("RPG0112","The characters are no date.",0); end
      else do; self~emit("CMPNV(B)" v[4]", 10 / EQ("ok");"); self~message("RPG0112","The characters are no date.",0); self~place(ok); end
      self~dateCall("CHK"); return self~dateTemp
    end
    when "%SUBDT" then do
      v=self~xOr; u=self~dateUnit(name); more=""; if self~xIs(":") then do; tp=tp+1; more=self~xNum(self~xOr)~constant; if more==.nil then call fault "BAD_OPERAND","the digits of %SUBDT are a literal"; if more<2+2*(u=="Y") | u=="S" & more>2 then call fault "NOT_MODELLED","%SUBDT with" more "digits"; end; self~xNeed(")"); if pos(self~xKind(v),"DTS")=0 then call fault "BAD_OPERAND","%SUBDT takes a date, a time or a timestamp"
      if self~xKind(v)\=="D" | pos(u,"DMY")=0 then do
        k=self~xKind(v); if k=="D" | k=="T" & pos(u,"DMY")>0 then call fault "BAD_OPERAND","%SUBDT of a" word("date time",1+(k=="T")) "with that unit"; at=word("9 6 1 12 15 18 21",pos(u,"DMYHNSX")); if k=="T" then at=at-11; n=word("2 2 4 2 2 2 6",pos(u,"DMYHNSX"))
        x=self~xPlain(self~dateChars(v,"*ISO")); return self~digitsOf(x"("at":"n")",n)
      end
      self~emit("CPYBLA .DT.S," v[2]";"); t=self~fresh("N",31,0); self~emit("CPYNV" t", .DT."word("D M Y",pos(u,"DMY"))";"); return .RpgValue~number(t,2+2*(u=="Y"),0)
    end
    otherwise do                               /* %DIFF: whole days, whole months or whole years from the second date to the first */
      a=self~xOr; self~xNeed(":"); b=self~xOr; u=self~dateUnit(name); self~xNeed(")"); k=self~xKind(a); if pos(k,"DTS")=0 | k\==self~xKind(b) then call fault "BAD_OPERAND","%DIFF takes two dates, two times or two timestamps"
      if k\=="D" then do; if k=="T" & pos(u,"DMY")>0 then call fault "BAD_OPERAND","%DIFF of two times in days, months or years"; self~rtPut("A",a[2]); self~rtPut("B",b[2]); self~rt("DTDIFF",k||u~translate("U","X")); self~once(".RT.NR.0","DCL DD .RT.NR.0 PKD(63,0) DEF(.RT) POS(451);"); r=self~fresh("N",31,0); self~emit("CPYNV" r", .RT.NR.0;"); return .RpgValue~number(r,20,0); end
      if pos(u,"DMY")=0 then call fault "BAD_OPERAND","%DIFF of two dates in hours, minutes or seconds"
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
  expose four
  self~statusField; mine=self~fresh("@"); done=self~fresh("@")
  if four then self~emit("MODEXCPD .SIZE, X'0000', X'01';")                       /* an expression may have switched it */
  self~emit("RETEXCPD .X.I, X'00';"); self~emit('CMPBLA(B) .SENT, "1" / EQ('mine");")
  self~emit('CPYNV .ST, 202;'); self~emit('CPYBLA .E.ID, "RPG0202";'); msg=self~fresh("@"); self~emit("CMPBLA(B) .X.CV, X'000000' / NEQ("msg");"); self~emit("B" done"M;")       /* an exception of the machine has no compare value; a message of a called program has one */
  self~place(msg); self~emit('CPYBLA .E.ID(1:3), .X.CV;'); self~emit("CVTHC .E.ID(4:4), .X.ID;"); own=self~fresh("@"); self~once(".OWN",'DCL DD .OWN CHAR(1) STAT INIT("0");'); self~emit('CMPBLA(B) .OWN, "1" / NEQ('own");"); self~emit('CPYBLA .OWN, "0";'); self~emit("CPYNV .ST, 9999;"); self~emit("B" done";"); self~place(own)      /* SND-MSG to *SELF is 9999, as on IBM i; a called program or an API failed: 202 whatever its message is, and the message is in the PSDS */
  no=self~fresh("@"); self~emit("CMPBLA(B) .X.CV, X'"||c2x(toEbcdic("RPG"))"' / NEQ("no");"); self~emit("CPYNV .ST, 202;"); self~emit('CPYBLA .E.ID, "RPG0202";'); self~emit("CMPBLA(B) .X.ID, X'0231' / NEQ("done");"); self~emit("CPYNV .ST, 231;"); self~emit('CPYBLA .E.ID, "RPG0231";'); self~emit("B" done";"); self~place(no)      /* a called program that ended with an error, or with a halt indicator on */
  self~emit("B" done";")
  self~place(done"M"); do x over .array~of("0C0B 102 MCH1211","0C02 907 MCH1202","0C0A 103 MCH1210","0603 121 MCH0603","2201 211 MCH3401","2401 222 MCH3601","0601 222 MCH0601")
    no=self~fresh("@"); self~emit("CMPBLA(B) .X.ID, X'"||x~word(1)"' / NEQ("no");"); self~emit("CPYNV .ST," x~word(2)";"); self~emit('CPYBLA .E.ID, "'||x~word(3)'";'); self~emit("B" done";"); self~place(no)
  end
  self~emit("B" done";"); self~place(mine); self~emit('CPYBLA .SENT, "0";'); self~emit("CPYBLA .E.ID, .M.ID;"); self~place(done); self~psdsError
::method guard private                     /* the monitor that is switched on where the translation stands, or "" */
  expose stack scope guarded
  k=stack~items; do while k>0; f=stack[k]; if f[1]=="MONITOR" then if f[6]["phase"]=1 then return f[6]["name"]; k=k-1; end
  if guarded & scope\=="" then return ".PM."scope
  return ""
::method guardSoft private                 /* where an error goes that comes back from a procedure */
  expose stack scope procs
  k=stack~items; do while k>0; f=stack[k]; if f[1]=="MONITOR" then if f[6]["phase"]=1 then return f[6]["soft"]; k=k-1; end
  if scope\=="" then do; p=procs[scope]; if p~hasExit & \p~exiting then return ".XS."scope; return ".X."scope; end
  if self~dynamic==1 then return ".@GSOFT"; return ".@RAISE"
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
    outer=self~guard; names=names+1; i=.directory~new; i["name"]=".GM"names; i["hard"]=self~fresh("@"); i["soft"]=self~fresh("@"); i["phase"]=1; i["outer"]=outer; i["outerSoft"]=self~guardSoft; i["clauses"]=0
    if scope=="" then self~softs~append(.array~of(names,i["soft"])); guards~append("DCL EXCM" i["name"] "EXCID(H'0000') BP("i["hard"]") SKP;"); self~statusField
    i["asked"]=(self~dynamic==1 & scope=="" & inSub\=="" & outer=="")
    if i["asked"] then self~asideGuard(i["name"]); if outer\=="" then self~guardSwitch(outer,.false); self~guardSwitch(i["name"],.true)
    stack~append(.array~of("MONITOR",c~line,self~fresh("@"),"","",i)); return
  end
  if stack~items=0 then call fault "BAD_DIRECTIVE",o "stands in no MONITOR group"; f=stack[stack~items]; if f[1]\=="MONITOR" then do; line=f[2]; call fault "BAD_DIRECTIVE","the" f[1] "group has no END, and" o "follows"; end
  i=f[6]; outer=i["outer"]
  if o=="ON-ERROR" then do
    if i["phase"]=1 then do                      /* the end of what is monitored; behind it the two ways in for an error */
      self~guardSwitch(i["name"],.false); if outer\=="" then self~guardSwitch(outer,.true); if i["asked"] then self~backGuard(i["name"]); self~emit("B" f[3]";")
      self~place(i["hard"]); self~whatFailed; self~guardSwitch(i["name"],.false)
      self~place(i["soft"]); self~emit('CPYBLA .EP, "0";'); if self~pssrAny==1 then do; self~fileFlag; self~emit('CPYBLA .FX, "0";'); end; if outer\=="" then self~guardSwitch(outer,.true); if i["asked"] then self~backGuard(i["name"]); i["phase"]=2
    end
    else do; if f[5]=="" then call fault "BAD_DIRECTIVE","an ON-ERROR stands behind the one that takes every error"; self~emit("B" f[3]";"); self~place(f[5]); end
    if c~two~strip~left(1)=="@" then do          /* ON-EXCP: by the identifier of a message */
      i["clauses"]=i["clauses"]+1; yes=self~fresh("@"); f[5]=self~fresh("@"); do w over c~two~strip~substr(2)~translate(" ",":")~makearray(" "); w=w~strip("B","'"); if w=="" then iterate; if w=="(C)" then iterate; if wordpos(w~left(3),"RPG RNX RNQ MCH")>0 | w~length\=7 then call fault "NOT_MODELLED","ON-EXCP" w,"Modelled: the messages of called programs and of the system, as CPF9801. Which message stands for an error of the program itself is a matter of IBM's runtime."; m=7; if w~right(4)=="0000" then m=3; else if w~right(2)=="00" then m=5      /* IBM: a generic identifier, as in MONMSG */
        self~emit('CMPBLA(B) .E.ID(1:'m'), "'w~left(m)'" / EQ('yes");"); end
      self~emit("B" f[5]";"); self~place(yes); return
    end
    i["clauses"]=i["clauses"]+1; codes=c~two~translate(" ",":")~space; f[5]=""
    if codes=="" | wordpos("*ALL",codes)>0 then return
    yes=self~fresh("@"); f[5]=self~fresh("@")
    do w over codes~makearray(" ")
      select
        when w=="*PROGRAM" then do; lo=self~fresh("@"); self~emit("CMPNV(B) .ST, 100 / LO("lo");"); self~emit("CMPNV(B) .ST, 999 / NHI("yes");"); self~place(lo); end
        when w=="*FILE" then do; self~emit("CMPNV(B) .ST, 1000 / NLO("yes");"); end
        when w~datatype("W") & w>=0 & w<=9999 then self~emit("CMPNV(B) .ST," w~trunc "/ EQ("yes");")
        when self~constantFor(w,.nil)~datatype("W") then self~emit("CMPNV(B) .ST," self~constantFor(w,.nil)~trunc "/ EQ("yes");")
        otherwise call fault "NOT_MODELLED","ON-ERROR" w,"Modelled: status codes as numbers, *PROGRAM, *FILE, *ALL, or nothing."
      end
    end
    self~emit("B" f[5]";"); self~place(yes); return
  end
  /* ENDMON */
  if i["phase"]=1 then call fault "BAD_DIRECTIVE","the MONITOR group has no ON-ERROR"
  if f[5]\=="" then do                          /* no ON-ERROR took it: the error goes on to what is outside */
    self~emit("B" f[3]";"); self~place(f[5]); to=i["outerSoft"]
    if outer\=="" & outer~left(4)\==".PM." then self~guardSwitch(outer,.false)
    if to\==".@RAISE" then self~emit('CPYBLA .EP, "1";'); self~emit("B" to";")
  end
  self~place(f[3]); stack~remove(stack~items)
::method guardSwitch private               /* a monitor goes on or off; where a subroutine has to know it, .GCUR says which one of the main part is on */
  use arg n,on
  self~emit("MODEXCPD" n", X'"word("2000 A000",1+on)"', X'01';"); if self~dynamic==1 & n~left(3)==".GM" then do; self~once(".GCUR","DCL DD .GCUR BIN(4) STAT INIT(0);"); self~emit("CPYNV .GCUR," n~substr(4)*on";"); end
::method asideGuard private                /* in a subroutine: whatever is on goes off, and its number is kept */
  use arg n
  self~once(".GCUR","DCL DD .GCUR BIN(4) STAT INIT(0);"); self~once(".GSV"n,"DCL DD .GSV"n "BIN(4) STAT INIT(0);"); self~once(".R.GOFF","DCL INSPTR .R.GOFF;"); self~once(".R.GON","DCL INSPTR .R.GON;")
  self~emit("CPYNV .GSV"n", .GCUR;"); self~emit("CALLI .S.GOFF, *, .R.GOFF;")
::method backGuard private
  use arg n
  self~emit("CPYNV .GCUR, .GSV"n";"); self~emit("CALLI .S.GON, *, .R.GON;")
::method guardRoutines private             /* the monitor with the number in .GCUR: off, on, and where an error of a procedure goes */
  use arg softs
  do k over .array~of("OFF","ON"); self~emit("ENTRY .S.G"k "INT;"); do g over softs; no=self~fresh("@"); self~emit("CMPNV(B) .GCUR," g[1] "/ NEQ("no");"); self~emit("MODEXCPD .GM"g[1]", X'"word("2000 A000",1+(k=="ON"))"', X'01';"); self~place(no); end; self~emit("B .R.G"k";"); end
  self~place(".@GSOFT"); self~emit("CALLI .S.GOFF, *, .R.GOFF;"); do g over softs; self~emit("CMPNV(B) .GCUR," g[1] "/ EQ("g[2]");"); end; self~emit("B .@RAISE;")
/* ---- procedures ---- */
::method procedureBegin private             /* a call puts aside what the call before owns, takes its parameters, and gives its own fields their first values */
  expose scope procs guarded guards
  use arg c
  p=procs[c~one~strip]; scope=p~name; n=p~name; deep=self~fresh("@")
  self~place(".E."n); self~emit("ADDN(S) .D."n", 1;"); self~emit("CMPNV(B) .D."n", .DM."n "/ NHI("deep");")
  self~message("ASM0001","The procedure" n "calls itself more times inside each other than is modelled.",0); self~place(deep)
  self~emit(word("CPYBLA CPYBWP",1+self~pointersIn(n)) ".K."n"(.D."n"), .F."n";"); self~emit("CPYNV .W."n", .TW."n";"); if self~stacked==1 then do; self~once(".DEEP","DCL DD .DEEP BIN(4) STAT INIT(0);"); self~once(".DP."n,"DCL DD .DP."n "BIN(4) STAT INIT(0);"); self~emit("CPYNV .DP."n", .DEEP;"); end
  if guarded then do; guards~append("DCL EXCM .PM."n "EXCID(H'0000') BP(.XH."n") SKP;"); self~emit("MODEXCPD .PM."n", X'A000', X'01';"); end
  if self~counts(p) then do; self~once(".NP."n,"DCL DD .NP."n "BIN(4) DEF(.F."n") POS("self~frameAt(n,4)");"); self~once(".PS."n,"DCL DD .PS."n "CHAR("max(1,p~params~items)") DEF(.F."n") POS("self~frameAt(n,max(1,p~params~items))");"); self~passedAreas(p); self~emit("CPYNV .NP."n", .TN."n";"); self~emit("CPYBLA .PS."n", .TP."n";"); end
  do a over p~params; self~copyField(a[1],a[3]); end
  do f over p~locals
    if f~frame=="" then iterate
    self~initial(f); self~sysValue(f)
  end
  self~localFiles(p)
  do f over self~filesOf(p); self~fileAreas(f); if f~uc then iterate; skip=""; if f~words["STATIC"]\==.nil then do; skip=self~fresh("@"); self~emit("CMPBLA(B) .F."f~name'(26:1), "1" / EQ('skip");"); end; self~io(f,"OPEN"); self~checked(f,.nil,"","15"); if skip\=="" then self~place(skip); end
::method filesOf private
  use arg p
  a=.array~new; do n over p~files~allIndexes~sort; a~append(p~files[n]); end; return a
::method passedAreas private
  use arg p
  n=p~name; self~once(".TN."n,"DCL DD .TN."n "BIN(4) STAT INIT(0);"); self~once(".TP."n,"DCL DD .TP."n "CHAR("max(1,p~params~items)') STAT INIT("0");')
::method copyField private                 /* a field into another one of the same kind */
  use arg to,from
  if to~type=="P" then do; self~emit("CPYBWP" to~name"," from~name";"); return; end
  if max(to~elements,to~dim)>0 & from~name~pos("(")=0 then do; if to~varying | from~step\=="" | to~step\=="" then do; i=self~fresh("B"); top=self~fresh("@"); self~emit("CPYNV" i", 1;"); self~place(top); op=word("CPYBLA CPYNV",1+(to~type=="N" & pos(to~store,"WF")=0)); self~emit(op to~name"("i"),"  from~name"("i");"); if to~varying then self~emit("CPYNV .V."to~name"("i"), .V."from~name"("i");"); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," max(to~elements,to~dim) "/ NHI("top");"); return; end; self~emit("CPYBLA .A."to~name", .A."from~name";"); return; end
  if to~type=="N" & pos(to~store,"WF")=0 then self~emit("CPYNV" to~name"," from~name";"); else if to~type=="C" & to~length\=from~length then do; m=min(to~length,from~length); self~emit("CPYBLA" to~name||copies("(1:"m")",to~length>m)"," from~name||copies("(1:"m")",from~length>m)";"); end; else self~emit("CPYBLA" to~name"," from~name";")
  if to~varying then self~emit("CPYNV .V."to~name", .V."from~name";")
::method failedIn private                  /* where an error comes that nothing in the procedure took: its *PSSR runs, and the error goes to the caller, for whom it is status 202 */
  expose note subs
  use arg p
  n=p~name; self~place(".XH."n); note="0 an error that nothing in" n "took goes to the caller"; self~whatFailed; self~emit("MODEXCPD .PM."n", X'2000', X'01';")
  if p~subs~hasIndex("*PSSR") then do; self~fileFlag; go=self~fresh("@"); self~emit('CMPBLA(B) .FX, "1" / EQ('go");"); self~perform(n".."||"PSSR"); self~place(go); end
  if self~pssrAny==1 then do; self~fileFlag; self~emit('CPYBLA .FX, "0";'); end
::method onExit private                    /* ON-EXIT: what runs however the procedure ends.  .EX.name says whether it ends with an error */
  expose scope procs guarded
  use arg c
  if scope=="" then call fault "BAD_DIRECTIVE","ON-EXIT stands outside of a procedure"; self~closed; p=procs[scope]; n=scope; self~once(".EX."n,"DCL DD .EX."n "CHAR(1) DEF(.F."n") POS("self~frameAt(n,1)");")
  if p~returns\==.nil & p~lastBefore\=="RETRN" then self~message("ASM0003","The procedure" n "ended without RETURN, and it returns a value.",0)
  go=self~fresh("@")
  if guarded then do; self~emit("B .X1."n";"); self~failedIn(p); self~emit("CPYNV .ST, 202;"); self~psdsError(.true); self~emit("CPYBLA .EX."n', "1";'); self~emit("B" go";"); self~place(".XS."n); self~emit("CPYBLA .EX."n', "1";'); self~emit('CPYBLA .EP, "0";'); self~emit("B" go";"); end
  self~place(".X1."n); self~emit("CPYBLA .EX."n', "0";'); self~place(go); if guarded then self~emit("MODEXCPD .PM."n", X'2000', X'01';"); p~exiting=.true
  if c~two~strip\=="" then self~assignText(c,c~two~strip "= (1 = 0)"); if c~two~strip\=="" then do; skip=self~fresh("@"); self~emit("CMPBLA(B) .EX."n', "1" / NEQ('skip");"); self~assignText(c,c~two~strip "= (1 = 1)"); self~place(skip); end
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
  if p~exiting then call fault "BAD_OPERAND","RETURN behind ON-EXIT in" scope
  self~leaveGuards(0,.true); self~emit("B" word(".X. .X1.",1+p~hasExit)||scope";"); p~lastOp="RETRN"
::method procedureEnd private               /* the end: what was passed by reference goes back, what the call before owns comes back, and so does the place of the call */
  expose scope procs guarded note
  use arg c
  if scope=="" then call fault "BAD_DIRECTIVE","END-PROC ends nothing here"
  self~closed; p=procs[scope]; n=scope
  if p~returns\==.nil & p~lastOp\=="RETRN" & \p~hasExit then self~message("ASM0003","The procedure" n "ended without RETURN, and it returns a value.",0)
  if guarded & \p~hasExit then do; self~emit("B .X."n";"); self~failedIn(p); self~emit('CPYBLA .EP, "1";'); self~emit("CPYNV .ST, 202;"); self~psdsError(.true); end
  if guarded & p~hasExit then self~emit("CPYBLA .EP, .EX."n";")
  self~place(".X."n); if guarded then self~emit("MODEXCPD .PM."n", X'2000', X'01';"); do a over p~params; if a[2]=="R" then self~copyField(a[3],a[1]); end
  do f over self~filesOf(p); if f~words["STATIC"]==.nil then self~io(f,"CLOSE"); end; self~localFilesEnd(p)
  self~emit("CPYNV .TW."n", .W."n";"); self~emit(word("CPYBLA CPYBWP",1+self~pointersIn(n)) ".F."n", .K."n"(.D."n");"); self~emit("SUBN(S) .D."n", 1;"); self~emit("B .Y."n";"); scope=""
/* A procedure that is not in the source: a prototype with EXTPROC('name').  The host can have it, as it can have a program:
 * machine~environment~programs with knowsProcedure(name) and callProcedure(name, parameters).  The parameters are bytes, as for a program:
 * first the value that comes back, when the prototype has a type; then one for each parameter of the prototype. */
::method overloaded private
  expose free
  use arg w
  if free==.nil then return .false; return free~overloads[w]\==.nil
::method external private
  expose free
  use arg w
  if symbol("free")\=="VAR" then return .nil; if free==.nil then return .nil
  return free~externals[w]
/* memcpy, memmove, memset, sleep and usleep of the C library: programs use them so often that they are here.  This machine does not wait. */
::method native private
  expose decls
  use arg w,x,given
  c=x[1]; want=word("3 3 3 1 1",wordpos(c,"memcpy memmove memset sleep usleep")); if given~items\=want then call fault "BAD_OPERAND","the procedure" w "takes" want "parameter(s), and the call has" given~items
  if want=1 then do; self~xInt(given[1]); if x[2]=="" then return .nil; return .RpgValue~number("P'0'",10,0); end
  self~once(".CPD","DCL SPCPTR .CPD;"); self~once(".CPS","DCL SPCPTR .CPS;"); self~once(".CDD","DCL DD .CDD CHAR(16773104) BAS(.CPD);"); self~once(".CDS","DCL DD .CDS CHAR(16773104) BAS(.CPS);"); self~once(".CDT","DCL DD .CDT CHAR(32767) AUTO;")
  n=self~xVar(given[3]); self~cPointer(".CPD",given[1],w); if c=="memset" then do; b=self~xInt(given[2]); self~once(".CDB","DCL DD .CDB CHAR(4) AUTO;"); self~once(".CDN","DCL DD .CDN BIN(4) DEF(.CDB);"); self~emit("CPYNV .CDN," b";"); end; else self~cPointer(".CPS",given[2],w)
  none=self~fresh("@"); self~emit("CMPNV(B)" n", 1 / LO("none");"); if c=="memset" then self~emit("CPYBREP .CDD(1:"n"), .CDB(4:1);"); else do; self~emit("CPYBLA .CDT(1:"n"), .CDS(1:"n");"); self~emit("CPYBLA .CDD(1:"n"), .CDT(1:"n");"); end; self~place(none)
  if x[2]=="" then return .nil; if x[2]~left(7)\=="POINTER" then call fault "BAD_OPERAND","the prototype" w "returns" x[2]", and" c "returns a pointer"; return .array~of("P",".CPD")
::method cPointer private
  use arg to,v,w
  k=self~xKind(v); if k=="A" then self~addressInto(to,v[2],v[3]); else if k=="P" then self~emit("CPYBWP" to"," v[2]";"); else call fault "NOT_MODELLED","a parameter of" w "that is no pointer","%ADDR(field) or a pointer."
::method compareBytes private              /* memcmp(one : other : count) -> less than 0, 0 or more than 0 */
  use arg w,given
  if given~items\=3 then call fault "BAD_OPERAND","memcmp takes 3 parameters, and the call has" given~items
  self~once(".CPD","DCL SPCPTR .CPD;"); self~once(".CPS","DCL SPCPTR .CPS;"); self~once(".CDD","DCL DD .CDD CHAR(16773104) BAS(.CPD);"); self~once(".CDS","DCL DD .CDS CHAR(16773104) BAS(.CPS);")
  n=self~xVar(given[3]); self~cPointer(".CPD",given[1],w); self~cPointer(".CPS",given[2],w); r=self~fresh("B"); more=self~fresh("@"); less=self~fresh("@"); done=self~fresh("@")
  self~emit("CPYNV" r", 0;"); self~emit("CMPNV(B)" n", 1 / LO("done");"); self~emit("CMPBLA(B) .CDD(1:"n"), .CDS(1:"n") / HI("more"), LO("less");"); self~emit("B" done";"); self~place(more); self~emit("CPYNV" r", 1;"); self~emit("B" done";"); self~place(less); self~emit("CPYNV" r", -1;"); self~place(done); return .RpgValue~number(r,10,0)
::method sortByProcedure private           /* qsort(%ADDR(array) : count : size : %PADDR(procedure)) of the C library: each element goes to its place among the ones before it */
  expose tk tp fields
  use arg w
  self~xNeed("("); a=.array~of(""); depth=0; do forever; if tp>tk~items then call fault "BAD_OPERAND","the call of" w "does not end"; t=tk[tp]; tp=tp+1
    if t[1]\=="S" then do; if t[2]=="(" then depth=depth+1; if t[2]==")" then do; if depth=0 then leave; depth=depth-1; end; if t[2]==":" & depth=0 then do; a~append(""); iterate; end; end
    if t[1]=="S" then a[a~last]=a[a~last] "'"t[2]~changestr("'","''")"'"; else a[a~last]=a[a~last] t[2]; end
  if a~items\=4 then call fault "BAD_OPERAND","qsort takes 4 parameters, and the call has" a~items; how="Modelled: qsort(%ADDR(array) : count : %SIZE(array) : %PADDR(procedure)), with the names written in the call."
  parse value a[1]~space(0) with "%ADDR(" n ")" rest; if n~pos("(")>0 then do; parse var n n "(" k; if k\==1 then n=""; rest=rest~strip("L",")"); end; if n=="" | rest\=="" then call fault "NOT_MODELLED","qsort of" a[1],how
  parse value a[4]~space(0) with "%PADDR(" c ")" rest; c=c~strip("B","'")~upper; if c=="" | rest\=="" then call fault "NOT_MODELLED","qsort with" a[4],how
  f=self~fieldOf(n); if f==.nil then call fault "UNDEFINED_LABEL","qsort:" n "is not defined"; if max(f~elements,f~dim)=0 then call fault "BAD_OPERAND","qsort:" n "is no array"
  keep=tk; was=tp; self~inners=self~inners+1; h="@@Q"self~inners
  if f~type=="D" then y=self~made(h,.array~of("LIKEDS",f),0); else do; y=self~define(h,f~type,f~length,f~decimals); do z over .array~of("store","varying","front","dt","fmt","unsigned","ind"); .message~new(y,z"=","A",.array~of(f~send(z)))~send; end; end
  i=self~ownField("N",10); j=self~ownField("N",10); m=self~ownField("N",10); o=.RpgOperation~new; o~line=0; o~one=""; o~two=""; o~result=""
  self~run(o,"EVAL",m "=" a[2]); self~run(o,"EVAL",i "= 2"); self~run(o,"DOW",i "<=" m); self~run(o,"EVAL",h "=" n"("i")"); self~run(o,"EVAL",j "=" i "- 1"); self~run(o,"DOW",j "> 0"); self~run(o,"IF",c"("n"("j") :" h") <= 0"); self~run(o,"LEAVE",""); self~run(o,"ENDIF","")
  self~run(o,"EVAL",n"("j "+ 1) =" n"("j")"); self~run(o,"EVAL",j "=" j "- 1"); self~run(o,"ENDDO",""); self~run(o,"EVAL",n"("j "+ 1) =" h); self~run(o,"EVAL",i "=" i "+ 1"); self~run(o,"ENDDO",""); tk=keep; tp=was; return .nil
::method callExternal private
  expose tk tp lists
  use arg w,x
  if x[1]=="qsort" then return self~sortByProcedure(w)
  given=.array~new
  if self~xIs("(") then do; tp=tp+1; if \self~xIs(")") then do forever; given~append(self~xOr); if self~xIs(":") then do; tp=tp+1; iterate; end; leave; end; self~xNeed(")"); end
  if x[1]=="memcmp" then return self~compareBytes(w,given)
  if wordpos(x[1],"memcpy memmove memset sleep usleep")>0 then return self~native(w,x,given)
  if x[1]=="system" then do                      /* a command: 0 when it is done, 1 when it ended with a message; the C library shows none */
    if given~items\=1 then call fault "BAD_OPERAND","the procedure" w "takes one parameter, a command"; c=self~xChar(given[1]); t=self~fresh("C",max(2,c[5])); self~emit("CPYBREP" t', " ";'); self~xCopy(t,1,self~xWhole(c)); n=self~once(".SYSN","DCL DD .SYSN PKD(15,5) AUTO;"); self~emit("CPYNV" n"," max(2,c[5])";")
    self~program("QCMDEXC"); r=self~fresh("B"); keep=tk; was=tp; o=.RpgOperation~new; o~line=0; o~one=""; o~two=""; o~result=""; list=".XA"self~fresh("@")~substr(3); lists~append("DCL OL" list "("t"," n") ARG;")
    self~run(o,"MONITOR",""); self~emit("CALLX .P.QCMDEXC," list", *;"); self~emit("CPYNV" r", 0;"); self~run(o,"ON-ERROR",""); self~emit("CPYNV" r", 1;"); self~run(o,"ENDMON",""); tk=keep; tp=was; if x[2]=="" then return .nil; return .RpgValue~number(r,10,0)
  end
  if wordpos(x[1],"abs toupper tolower")>0 & given~items=1 then do      /* the C library: EBCDIC letters, small a-i X'81', j-r X'91', s-z X'A2', and the large ones 64 farther on */
    r=self~fresh("B"); done=self~fresh("@"); self~emit("CPYNV" r"," self~xInt(given[1])";")
    if x[1]=="abs" then do; self~emit("CMPNV(B)" r", 0 / NLO("done");"); self~emit("SUBN" r", 0," r";"); end
    else do; to=word("64 -64",1+(x[1]=="tolower")); hit=self~fresh("@"); do w over .array~of("129 137","145 153","162 169"); parse var w lo hi .; if to<0 then do; lo=lo+64; hi=hi+64; end; no=self~fresh("@"); self~emit("CMPNV(B)" r"," lo "/ LO("no");"); self~emit("CMPNV(B)" r"," hi "/ NHI("hit");"); self~place(no); end; self~emit("B" done";"); self~place(hit); self~emit("ADDN(S)" r"," to";"); end
    self~place(done); return .RpgValue~number(r,10,0)
  end
  if x[1]=="strlen" & given~items=1 then do      /* the characters before the first X'00' */
    c=given[1]; if self~xKind(c)=="C" then return .RpgValue~number(c[4],10,0)
    self~once(".CPS","DCL SPCPTR .CPS;"); self~once(".CV","DCL DD .CV(32767) CHAR(1) BAS(.CPS);"); self~cPointer(".CPS",c,w); i=self~fresh("B"); top=self~fresh("@"); out=self~fresh("@"); self~emit("CPYNV" i", 1;"); self~place(top)
    self~emit("CMPBLA(B) .CV("i"), X'00' / EQ("out");"); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i", 32767 / NHI("top");"); self~message("ASM0004","strlen of more than 32767 characters is not modelled.",0); self~place(out); self~emit("SUBN(S)" i", 1;"); return .RpgValue~number(i,10,0)
  end
  specs=x[3]; if given~items\=specs~items then call fault "BAD_OPERAND","the procedure" w "takes" specs~items "parameter(s), and the call has" given~items
  how="Modelled for a procedure of the host: POINTER VALUE with %ADDR(field); POINTER VALUE OPTIONS(*STRING) with characters; INT(10) or UNS(10) with VALUE or CONST. It returns INT(10) or UNS(10), or nothing."
  args=.array~new; r=.nil
  if x[2]\=="" then do; if x[2]\=="INT(10)" & x[2]\=="UNS(10)" then call fault "NOT_MODELLED","the prototype" w "returns" x[2],how; r=self~fresh("B"); self~emit("CPYNV" r", 0;"); args~append(r); end
  do k=1 to specs~items
    s=specs[k]~space(0); v=given[k]; what="parameter" k "of" w
    select
      when s~left(7)=="POINTER" & s~pos("VALUE")>0 then do
        if self~xKind(v)=="A" then do; f=self~fieldOf(v[2]); if v[3]~items>0 | f==.nil then call fault "NOT_MODELLED",what", the address of an element",how; if f~type\=="C" & f~type\=="D" | f~elements>0 | f~varying | f~frame\=="" then call fault "NOT_MODELLED","%ADDR of" v[2],"Modelled for a procedure of the host: %ADDR of a field of characters of fixed length that stands alone, or of a data structure."; args~append(v[2]); end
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
  if r==.nil then return .nil; if x[2]=="UNS(10)" then do; pos=self~fresh("@"); u=self~fresh("N",11,0); self~emit("CPYNV" u"," r";"); self~emit("CMPNV(B)" u", 0 / NLO("pos");"); self~emit("ADDN(S)" u", P'4294967296';"); self~place(pos); return .RpgValue~number(u,11,0); end
  return .RpgValue~number(r,10,0)
::method invoke private                    /* a call of a procedure, in an expression or alone -> what it returns, or .nil */
  expose tk tp procs fields scope guarded free
  use arg w
  if free\==.nil then if free~overloads[w]\==.nil then w=self~chosen(w,free~overloads[w])
  x=self~external(w); if x\==.nil then do; if x[1]~left(1)=="*" then return self~invokeBy(w,x[1]~substr(2),x[2]); return self~callExternal(w,x); end
  p=procs[w]; given=.array~new; k=0
  if self~xIs("(") then do
    tp=tp+1
    if \self~xIs(")") then do forever
      k=k+1; if k>p~params~items then call fault "BAD_OPERAND",w "takes" p~params~items "parameter(s), and the call has more"
      a=p~params[k]; opts=a[5]
      if self~xIs("*OMIT") then do; if \opts~hasIndex("*OMIT") then call fault "BAD_OPERAND","*OMIT for the parameter" a[4] "of" w", which has no OPTIONS(*OMIT)"; tp=tp+1; given~append(.nil); end
      else if a[2]=="R" | a[1]~type=="D" | max(a[1]~elements,a[1]~dim)>0 then do                        /* by reference: a field of the same kind; it goes in, and it comes back */
        if tp+1>tk~items then call fault "BAD_OPERAND","the call of" w "does not end"
        nm=tk[tp][2]; if tk[tp][1]\=="I" | nm~left(1)=="%" then call fault "BAD_OPERAND","the parameter" a[4] "of" w "is passed by reference, and the call gives it something that is no field","VALUE or CONST in the procedure interface take any expression."
        g=fields[nm]; if g==.nil then call fault "UNDEFINED_LABEL",nm "is not defined"; tp=tp+1; f=g
        if self~xIs("(") then do; ix=.array~new; do forever; tp=tp+1; ix~append(self~xIndex(self~xNum(self~xOr),g,ix~items+1)); if \self~xIs(",") then leave; end; self~xNeed(")"); if ix~items>1 | g~struct then call fault "NOT_MODELLED","a structure inside of an array as the parameter" a[4] "of" w; g=g~copy; g~name=nm"("ix[1]")"; g~elements=0; g~dim=0; g~dims=.array~new; end
        if \self~xIs(":") & \self~xIs(")") then call fault "BAD_OPERAND","the parameter" a[4] "of" w "is passed by reference, and the call gives it something that is no field","VALUE or CONST in the procedure interface take any expression."
        same=(g~type==a[1]~type & g~length=a[1]~length & g~decimals=a[1]~decimals & g~store==a[1]~store & g~varying==a[1]~varying & g~dt==a[1]~dt & g~unsigned==a[1]~unsigned & g~elements=a[1]~elements & g~dim=a[1]~dim)
        if a[1]~type=="D" then same=((g~type=="D" | g~struct) & g~root==a[1]~root & g~dim=a[1]~dim & g~elements=0)
        if \same & opts~hasIndex("*VARSIZE") & a[1]~type=="C" & g~type=="C" & \g~varying & \a[1]~varying & g~dt==a[1]~dt & max(g~elements,a[1]~elements)=0 then same=.true
        if \same | g~type=="K" then call fault "BAD_OPERAND","the parameter" a[4] "of" w "is passed by reference, and" g~name "is not of its type and length"
        if f~frame=="" & f~name~pos("..")=0 then do; root=f~name; if f~owner\==.nil then root=f~owner~name; if a[2]=="R" & (self~reaches(p,f~name) | self~reachesInto(p,root)) then call fault "NOT_MODELLED",f~name "passed by reference to" w", which uses" f~name "by its name too","A parameter by reference is copied in and copied back here; that is the same as IBM's unless the procedure sees the field by two names."; end
        given~append(g)
      end
      else do
        v=self~xOr
        if a[1]~type=="P" & self~xKind(v)=="C" & opts~hasIndex("*STRING") then do      /* characters with a X'00' behind them, and the pointer to them */
          x=self~xRun(v); self~pointers=self~pointers+1; z=".SS"self~pointers; self~once(z,"DCL DD" z "CHAR("||x[3]+1") AUTO;"); self~emit("CPYBREP" z", X'00';"); self~xPart(z,1,x[1],1,x[2]); y=self~pointerTemp; self~emit("SETSPP" y"," z";"); v=.array~of("P",y)
        end
        if opts~hasIndex("*CONVERT") then do; if a[1]~type\=="C" | a[1]~date | a[2]=="R" then call fault "BAD_OPERAND","OPTIONS(*CONVERT) for the parameter" a[4] "of" w,"IBM: for characters that are passed by CONST or VALUE."; if pos(self~xKind(v),"NDTSR")>0 then v=self~xCharOf(v,""); end
        if opts~hasIndex("*TRIM") | opts~hasIndex("*RIGHTADJ") then v=self~xAdjusted(v,opts~hasIndex("*TRIM"),opts~hasIndex("*RIGHTADJ"),a[1])
        given~append(v)
      end
      if self~xIs(":") then do; tp=tp+1; iterate; end
      leave
    end
    self~xNeed(")")
  end
  if k<p~params~items then if \p~params[k+1][5]~hasIndex("*NOPASS") then call fault "BAD_OPERAND",w "takes" p~params~items "parameter(s), and the call has" k,"A parameter with OPTIONS(*NOPASS) can be left out, and every one behind it."
  many=k; k=0; state=""; do a over p~params; k=k+1; if k>many then do; state=state"2"; iterate; end; g=given[k]; if g==.nil then do; state=state"1"; iterate; end; state=state"0"; if g~isA(.RpgField) then self~copyField(a[3],g); else self~xStore(a[3]~name,g); end
  if self~counts(p) then do; self~passedAreas(p); self~emit("CPYNV .TN."w"," many";"); self~emit("CPYBLA .TP."w', "'word(state 0,1)'";'); end
  m=self~guard; if m\=="" then self~emit("MODEXCPD" m", X'2000', X'01';")          /* the procedure has a monitor of its own */
  site=self~fresh("@"); p~sites~append(site); self~emit("CPYNV .TW."w"," p~sites~items";"); self~intoProcedure(w); self~emit("B .E."w";"); self~place(site)
  if guarded then do; self~statusField; self~emit('CMPBLA(B) .EP, "1" / EQ('self~guardSoft");"); if m\=="" then self~emit("MODEXCPD" m", X'A000', X'01';"); end
  k=0; do a over p~params; k=k+1; if k>many then leave; if a[2]=="R" & given[k]\==.nil then self~copyField(given[k],a[3]); end
  r=p~returns; if r==.nil then return .nil
  if r~type=="P" then do; t=self~pointerTemp; self~emit("CPYBWP" t"," r~name";"); return .array~of("P",t); end
  if r~type=="D" then do; t=self~fresh("C",r~length); self~emit("CPYBLA" t"(1:"r~length")," r~name";"); return .array~of("C",t,1,r~length,r~length,.nil); end
  if r~type=="N" & pos(r~store,"WF")>0 then do; t=self~fresh("C",r~size); self~emit("CPYBLA" t"(1:"r~size")," r~name";"); return self~xLoad(r,t"(1:"r~size")"); end
  if r~date then do; t=self~fresh("C",r~length); self~emit("CPYBLA" t"(1:"r~length")," r~name";"); return .array~of(r~dt,t"(1:"r~length")",r~fmt); end
  if r~type=="N" then do; t=self~fresh("N",31,r~decimals); self~emit("CPYNV" t"," r~name";"); return self~asBinary(.RpgValue~number(t,r~length,r~decimals),r); end
  t=self~fresh("C",r~length); self~emit("CPYBLA" t"(1:"r~length")," r~name";")
  if r~varying then do; b=self~fresh("B"); self~emit("CPYNV" b", .V."r~name";"); return .array~of("C",t,1,b,r~length,.nil); end
  return .array~of("C",t,1,r~length,r~length,.nil)
::method procedureOf private               /* the operand of %PADDR -> the procedure; its byte is there from now on */
  expose procs free
  use arg w
  w=w~strip("B","'")~upper; if free\==.nil then w=free~shortName(w); if procs[w]==.nil then call fault "NOT_MODELLED","%PADDR('"w"'), which is no procedure of this source"
  self~once(".PP."w,"DCL DD .PP."w "CHAR(1) STAT INIT(X'00');"); return w
::method callBound private                 /* CALLB 'NAME' or CALLB pointer: its PARMs by reference, as CALL gives them to a program */
  expose tk tp procs plists fields
  use arg c
  if c~one\=="" | c~two=="" then call fault "BAD_OPERAND","CALLB takes its procedure in factor 2, and no factor 1"; p=c~parms; if c~result\=="" then do; p=plists[c~result]; if p==.nil then call fault "UNDEFINED_LABEL","there is no PLIST" c~result; end
  t=""; do x over p; if x~one\=="" | x~two\=="" then call fault "NOT_MODELLED","PARM with factor 1 or 2 behind CALLB"; t=t||":"self~asWritten(x~result); end; w=c~two~strip~strip("B","'"); tk=self~xTokens("X("t~substr(2)")"); tp=2; if t=="" then tk=self~xTokens("X")
  if c~lo\=="" | c~hi\=="" | c~eq\=="" then call fault "NOT_MODELLED","CALLB with indicators","MONITOR takes the error."
  if c~two~strip~left(1)=="'" then do; w=w~upper; if procs[w]==.nil then call fault "NOT_MODELLED","CALLB '"w"', which is no procedure of this source"; self~invoke(w); end; else self~invokeBy("CALLB",w~upper)
::method invokeBy private                  /* a call by a pointer: the procedure whose byte it points to.  Only those that take these parameters are asked; another one ends in an error */
  expose tk tp procs code here fields line free
  use arg w,ptr,wanted=.nil
  f=fields[ptr]; if f==.nil then call fault "UNDEFINED_LABEL","EXTPROC("ptr") names nothing"; if f~type\=="P" then call fault "BAD_OPERAND","EXTPROC("ptr"), which is no pointer"; if f~owner\==.nil | f~elements>0 then call fault "NOT_MODELLED","a call by the pointer" ptr", which is no field that stands alone"
  at=tp; done=self~fresh("@"); hits=0; why=""; kind=""; to=""; len=""; q=0; most=0
  do n over procs~allIndexes~sort
    k=code~items; h=here; tp=at; if wanted\==.nil then if wanted\=="" & procs[n]~returns==.nil | wanted=="" & procs[n]~returns\==.nil then iterate
    next=self~fresh("@"); x=self~tryCall(n,ptr,next)
    if \x[1] then do; why=x[2]; do while code~items>k; code~remove(code~items); end; here=h; iterate; end
    hits=hits+1; v=x[2]; after=tp; g="-"; if v\==.nil then g=self~xKind(v)
    if kind\=="" & g\==kind then call fault "NOT_MODELLED","a call by the pointer" ptr", where procedures with the same parameters return different kinds"; kind=g
    select
      when g=="-" then nop
      when g=="N" then do; if to=="" then do; q=v~decimals; most=v~digits; to=self~fresh("N",31,q); end; if v~decimals\=q | v~digits\=most then call fault "NOT_MODELLED","a call by the pointer" ptr", where procedures with the same parameters return numbers of different lengths"; self~emit("CPYNV" to"," v~text";"); end
      when g=="C" then do; if to=="" then do; most=v[5]; to=self~fresh("C",most); len=self~fresh("B"); end; if v[5]\=most then call fault "NOT_MODELLED","a call by the pointer" ptr", where procedures with the same parameters return characters of different lengths"; x=self~xRun(v); self~xPart(to,1,x[1],1,x[2]); self~emit("CPYNV" len"," x[2]";"); end
      when g=="P" then do; if to=="" then to=self~pointerTemp; self~emit("CPYBWP" to"," v[2]";"); end
      otherwise call fault "NOT_MODELLED","a call by the pointer" ptr "of a procedure that returns a date or floating point"
    end
    self~emit("B" done";"); self~place(next)
  end
  if hits=0 then do; if why=="" then why="None returns what the prototype says."; call fault "BAD_OPERAND","the call by the pointer" ptr "fits no procedure of this source",why; end
  tp=after; self~message("RPG0222","Pointer or parameter error.",0); self~place(done)
  select case kind; when "N" then return .RpgValue~number(to,most,q); when "C" then return .array~of("C",to,1,len,most,.nil); when "P" then return .array~of("P",to); otherwise return .nil; end
::method tryCall private                   /* -> (it fits, what comes back or why not) */
  use arg n,ptr,next
  signal on syntax name no; yes=self~fresh("@"); w=self~procedureOf(n); p=self~pointerTemp; self~emit("SETSPP" p", .PP."w";"); self~emit("CMPPTRE(B)" ptr"," p "/ EQ("yes");"); self~emit("B" next";"); self~place(yes); v=self~invoke(n); return .array~of(.true,v)
no: f=faultFrom(condition("O")); return .array~of(.false,f~message)
::method chosen private                    /* OVERLOAD(a : b): the one whose parameters take what the call gives */
  expose tk tp procs code here label numbered
  use arg w,names
  at=tp; k=code~items; h=here; l=label; given=.array~new
  if self~xIs("(") then do; tp=tp+1; if \self~xIs(")") then do forever; given~append(self~xOr); if self~xIs(":") then do; tp=tp+1; iterate; end; leave; end; self~xNeed(")"); end
  do while code~items>k; code~remove(code~items); end; here=h; tp=at; fits=.array~new
  do n over names
    p=procs[n]; if p==.nil then iterate; if given~items>p~params~items then iterate; if given~items<p~params~items then if \p~params[given~items+1][5]~hasIndex("*NOPASS") then iterate
    ok=.true; j=0; do v over given; j=j+1; f=p~params[j][1]; g=self~xKind(v)
      select; when f~type=="D" then ok=(g=="C"); when f~dt\=="" then ok=(g==f~dt); when f~type=="N" then ok=(pos(g,"NZR")>0); otherwise ok=(pos(g,"CL")>0); end; if \ok then leave
    end
    if ok then fits~append(n)
  end
  if fits~items=0 then call fault "BAD_OPERAND","the call of" w "fits none of" names~toString("L",", "); if fits~items>1 then call fault "NOT_MODELLED","the call of" w", which fits" fits~toString("L"," and "),"IBM's rules for the best of several candidates are not modelled."
  return fits[1]
::method corresponding private             /* EVAL-CORR target = source: the subfields of the same name, when both are of one kind */
  expose order
  use arg c
  parse value c~two with a "=" b; a=a~strip; b=b~strip; parse var a an "(" ai; parse var b bn "(" bi; f=self~fieldOf(an); g=self~fieldOf(bn)
  do x over .array~of(.array~of(f,an),.array~of(g,bn)); if x[1]==.nil then call fault "UNDEFINED_LABEL",x[2] "is not defined"; if x[1]~type\=="D" & \x[1]~struct then call fault "BAD_OPERAND","EVAL-CORR:" x[2] "is no data structure"; end
  many=0; ta=f~name; tb=g~name; if ai\=="" then ai="("ai; if bi\=="" then bi="("bi
  do x over order~copy
    if x~name~left(ta~length+1)\==ta"." | x~struct then iterate; y=self~fieldOf2(tb||x~name~substr(ta~length+1)); if y==.nil then iterate; if y~struct then iterate
    one=word("C N",1+(x~type=="N"))||x~dt; if one\==word("C N",1+(y~type=="N"))||y~dt then iterate; if x~elements>0\=(y~elements>0) then iterate
    if x~elements>0 & (ai\=="" | bi\=="" ) then do; oa=(ai\==""); ob=(bi\==""); ia=x~dims~items-oa; ib=y~dims~items-ob
      if ia\=ib then call fault "NOT_MODELLED","EVAL-CORR with the array" x~name "inside of an array"
      if ia>0 then do                            /* arrays inside of the element: element by element */
        places=.array~of(""); do d=1 to ia; m=min(x~dims[oa+d][1],y~dims[ob+d][1]); more=.array~new; do p over places; do q=1 to m; more~append(p","q); end; end; places=more; end
        if places~items>500 then call fault "NOT_MODELLED","EVAL-CORR with the array" x~name "of" places~items "elements inside of an element"
        do p over places; pa="("p~substr(2)")"; if oa then pa=ai~strip("T",")")||p")"; pb="("p~substr(2)")"; if ob then pb=bi~strip("T",")")||p")"; self~assignText(c,an||x~name~substr(ta~length+1)||pa "=" bn||x~name~substr(ta~length+1)||pb); end; many=many+1; iterate
      end
    end
    self~assignText(c,an||x~name~substr(ta~length+1)||ai "=" bn||x~name~substr(ta~length+1)||bi); many=many+1
    if x~nul\=="" & x~dims~items<2 then do; w="*OFF"; if y~nul\=="" then w=y~nul||bi; self~assignText(c,x~nul||ai "=" w); end      /* IBM: the null indicator of the target comes from the source, or is *OFF */
  end
  if many=0 then call fault "BAD_OPERAND","EVAL-CORR:" a "and" b "have no subfield in common"
/* ASSERT-T and ASSERT-F condition {%MSG(text)}.  IBM: when it fails, ASSERT(*EXCP), the default, sends an exception to the procedure, with one text the message
 * RNX0461; *WARN sends a diagnostic message; *NONE does nothing.  Which status an ON-ERROR sees IBM's pages at hand do not say, so an assertion inside of MONITOR is refused. */
::method assertion private
  expose tk tp stack
  use arg c,want,always
  mode=self~asserts; if mode=="*NONE" & \always then return
  tk=self~xTokens(c~two); tp=1; v=self~xOr; if self~xKind(v)\=="L" then if self~xKind(v)\=="C" | v[5]\==1 then call fault "BAD_OPERAND","the condition of ASSERT"; text=.nil
  fine=self~fresh("@"); t=self~fresh("L"); self~emit("CPYBLA" t"," self~xFixed(self~xChar(v))";"); self~emit("CMPBLA(B)" t', "'want'" / EQ('fine");")
  if self~xIs("%MSG") then do; tp=tp+1; self~xNeed("("); text=self~xPadded(self~xChar(self~xOr)); if self~xIs(":") then call fault "NOT_MODELLED","%MSG with a message file for an assertion"; self~xNeed(")"); end
  if tp<=tk~items then call fault "BAD_OPERAND","ASSERT goes on with '"tk[tp][2]"'"
  if mode=="*WARN" & \always then do; n=c~copy; n~op="SNDMSG"; said="'The assertion failed.'"; k=c~two~pos("%MSG("); if k>0 then do; said=c~two~substr(k+5)~strip; said=said~left(said~length-1); end; n~two="*DIAG" said; self~sendMessage(n); end
  else do
    do f over stack; if f[1]=="MONITOR" then call fault "NOT_MODELLED","an assertion inside of MONITOR","IBM's pages that are at hand do not say which status ON-ERROR sees."; end
    if text==.nil then self~message("RNX0461","The assertion failed.",0); else do; self~messageAreas; self~emit("CPYBLAP .M.TEXT," self~xFixed(text)', " ";'); self~message("RNX0461","*TEXT",0,min(200,max(1,text[4]))); end
  end
  self~place(fine)
::attribute asserts private                /* ASSERT(*EXCP | *WARN | *NONE) */
::method sendMessage private               /* SND-MSG {type} text {%TARGET(...)} */
  expose tk tp scope procs guarded
  use arg c
  tk=self~xTokens(c~two); tp=1; type="*INFO"; if tk~items>0 then if tk[1][1]=="I" & wordpos(tk[1][2],"*INFO *DIAG *COMP *ESCAPE *STATUS *NOTIFY")>0 then do; type=tk[1][2]; tp=2; end; if type=="*NOTIFY" then call fault "NOT_MODELLED","SND-MSG *NOTIFY"
  id="CPF9897"; if type=="*ESCAPE" then id="CPF9898"
  if self~xIs("%MSG") then do; tp=tp+1; self~xNeed("("); if tk[tp][1]\=="S" then call fault "NOT_MODELLED","%MSG with an identifier that is no literal"; id=tk[tp][2]~strip; tp=tp+1; self~xNeed(":"); if tk[tp][1]\=="S" | tk[tp][2]~word(1)\=="QCPFMSG" | wordpos(id,"CPF9897 CPF9898")=0 then call fault "NOT_MODELLED","SND-MSG of" id "from a message file","Modelled: CPF9897 and CPF9898 of QCPFMSG, whose text is the one that is given."; tp=tp+1; self~xNeed(":"); v=self~xPadded(self~xChar(self~xOr)); self~xNeed(")"); given=.true; end; else given=.false
  if \given then do; if tp>tk~items then call fault "BAD_OPERAND","SND-MSG needs a text"; v=self~xPadded(self~xChar(self~xOr)); end; target=word("*SELF *CALLER",1+(type=="*ESCAPE"))
  if self~xIs("%TARGET") then do; tp=tp+1; self~xNeed("("); target=tk[tp][2]; tp=tp+1; if self~xIs(":") then call fault "NOT_MODELLED","%TARGET with an offset"; self~xNeed(")"); if wordpos(target,"*SELF *CALLER *PGMBDY *CTLBDY *EXT")=0 then call fault "NOT_MODELLED","%TARGET("target")"; end
  if tp<=tk~items then call fault "BAD_OPERAND","SND-MSG goes on with '"tk[tp][2]"'"; self~messageAreas
  n=min(200,max(1,v[4])); self~emit('CPYBLA .M.ID, "'id'";'); self~emit('CPYBLAP .M.FILE, "QCPFMSG   *LIBL", " ";'); self~emit("CPYBLAP .M.TEXT," self~xFixed(v)', " ";'); self~emit("CPYNV .M.SIZE," n";"); self~emit('CPYBLAP .M.TYPE, "'type'", " ";'); self~emit('CPYBLAP .M.TO, "*", " ";'); self~emit("CPYNV .M.UP, 0;")
  if type\=="*ESCAPE" then do; self~emit("CALLX .P.QMHSNDPM, .MESSAGE, *;"); return; end
  if target=="*SELF" then do; self~once(".OWN",'DCL DD .OWN CHAR(1) STAT INIT("0");'); self~emit('CPYBLA .OWN, "1";'); self~emit("CALLX .P.QMHSNDPM, .MESSAGE, *;"); return; end
  if target\=="*CALLER" then call fault "NOT_MODELLED","SND-MSG *ESCAPE with %TARGET("target")"
  if scope=="" then do; self~emit("CPYNV .M.UP, 1;"); self~emit('CPYBLA .STATE, "E";'); self~emit("CALLX .P.QMHSNDPM, .MESSAGE, *;"); self~emit("RTX *;"); return; end
  self~statusField; if \guarded then do; self~emit("CALLX .P.QMHSNDPM, .MESSAGE, *;"); return; end
  self~leaveGuards(0,.true); self~emit('CPYBLA .E.ID, "'id'";'); self~emit("CPYNV .ST, 202;"); self~psdsError; self~emit('CPYBLA .EP, "1";'); p=procs[scope]; self~emit("B" word(".X. .XS.",1+p~hasExit)||scope";")
/* The call stack counter behind "*".  Every procedure is an entry of the call stack, and the program entry procedure (PEP) in front of the main procedure
 * is one too: from the main procedure 1 is the PEP and 2 the caller.  From IBM's description of the stack and one user's test, not measured.
 * The entries of this program share one message queue here. */
::method stackCounter private
  expose scope procs
  use arg args,at,sends
  if args~items<=at then return; n=args[at+1]; k=self~fresh("B"); self~emit("CPYNV" k"," n";"); fine=self~fresh("@"); out=self~fresh("@"); here=self~fresh("@"); body=self~fresh("@")
  self~emit("CMPNV(B)" n", 1 / LO("fine");"); self~emit("CMPBLA(B)" args[at]'(1:1), "*" / NEQ('fine");"); self~emit("CMPBLAP(B)" args[at]', "*PGMBDY", " " / EQ('fine");")
  own="1"; if scope\=="" then do; own=".DP."scope; if self~reaches(procs[scope],scope) then own=""; end
  self~emit("CMPBLAP(B)" args[at]', "*CTLBDY", " " / EQ('body");"); if own=="" then self~emit("B" out";")
  else do; self~emit("CMPNV(B)" n"," own "/ NHI("here");"); d=self~fresh("B"); self~emit("ADDN" d"," own", 1;"); self~emit("CMPNV(B)" n"," d "/ NEQ("out");"); self~emit("CPYNV" k", 1;"); self~emit("B" fine";"); end
  self~place(body); if self~ownGroup==1 then self~emit("CMPNV(B)" n", 1 / EQ("fine");")
  self~place(out); self~message("ASM0007","This call stack counter is not modelled. 1 is the entry procedure, 2 the caller, *PGMBDY 1 too.",0)
  self~place(here); if sends then do; self~emit("CMPBLAP(B)" args[at-1]', "*ESCAPE", " " / EQ('out");"); end
  self~emit("CPYNV" k", 0;"); self~place(fine); args[at+1]=k
::method intoProcedure private             /* how deep the procedure that is called stands: only a program that names one of the three APIs asks */
  expose scope
  use arg w
  if self~stacked\==1 then return; self~once(".DEEP","DCL DD .DEEP BIN(4) STAT INIT(0);")
  if scope\=="" then self~emit("ADDN .DEEP, .DP."scope", 1;"); else if self~mainProcedure\==.nil & w==self~mainProcedure then self~emit("CPYNV .DEEP, 1;"); else self~emit("CPYNV .DEEP, 2;")
::attribute stacked private
::attribute ownGroup private               /* ACTGRP(*NEW) or a name */
::method reachesInto private               /* does it use a subfield of this structure? */
  expose procs
  use arg p,root,seen=(.set~new)
  if seen~hasIndex(p~name) then return .false; seen~put(p~name)
  do x over p~words; if x~left(root~length+1)==root"." & self~fieldOf2(p~name".."root)==.nil then return .true; end
  do q over procs~allItems; if p~words~hasIndex(q~name) then if self~reachesInto(q,root,seen) then return .true; end
  return .false
::method xAdjusted private                 /* OPTIONS(*TRIM) and OPTIONS(*RIGHTADJ) */
  expose tk tp
  use arg v,trim,right,f
  if self~xKind(v)\=="C" then call fault "BAD_OPERAND","OPTIONS(*TRIM) for something that is no characters"
  p=self~xPlain(self~xPadded(v)); m=v[5]; n=self~fresh("B"); from=self~fresh("B"); self~emit("CPYNV" from", 1;"); self~emit("CPYNV" n"," v[4]";")
  if trim then do; some=self~fresh("@"); done=self~fresh("@"); x=self~fresh("B"); self~emit("TRIML" n"," p"(1:"m'), " ";'); self~emit("VERIFY" x"," p"(1:"m'), " ";'); self~emit("CMPNV(B)" x", 0 / NEQ("some");"); self~emit("CPYNV" n", 0;"); self~emit("B" done";"); self~place(some); self~emit("CPYNV" from"," x";"); self~emit("SUBN(S)" n"," x";"); self~emit("ADDN(S)" n", 1;"); self~place(done); end
  v=.array~of("C",p,from,n,m,.nil); if \right | f~varying then return v
  l=f~length; b=self~fresh("C",l+m); self~emit("CPYBREP" b"(1:"l+m'), " ";'); self~emit("CPYBLAP" b"("l+1":"m")," self~xFixed(v)', " ";'); at=self~fresh("B"); self~emit("ADDN" at"," n", 1;"); return .array~of("C",b,at,l,l+m,.nil)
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
::method displayAnswer private             /* DSPLY text {queue} answer: the next line of the input goes into the field */
  expose tk tp
  use arg c
  parse value c~two with "|" into "|" t; if t~strip\=="" then do; n=c~copy; n~two=t; self~displayExpression(n); end; f=self~fieldOf(into~strip); if f==.nil then call fault "UNDEFINED_LABEL","DSPLY:" into "is not defined"
  self~rt("REPLY"); k=self~fresh("B"); self~emit("CPYNV" k", .RT.LR;"); v=.array~of("C",".RT.R",1,k,200,.nil); if f~type=="N" then do; if f~decimals>9 then call fault "NOT_MODELLED","the answer of DSPLY in" into; none=self~fresh("@"); self~emit("CMPNV(B)" k", 1 / LO("none");"); v=self~xCharNumber(v,"DSPLY"); self~xStore(into~strip,v); self~place(none); end; else self~xStore(into~strip,v)
::method closesLast private                    /* does the bracket at this place close at the end of the text? */
  use arg t,p
  d=0; q=.false; do i=p to t~length; c=t~subchar(i); if c=="'" then q=\q; if q then iterate; if c=="(" then d=d+1; if c==")" then do; d=d-1; if d=0 then return (i=t~length); end; end
  return .false
::method displayExpression private         /* DSPLY in free form: a field or a literal as in the fixed form, or characters that an expression makes */
  expose procs
  use arg c
  t=c~two~strip; plain=(t~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789#$@_*")=0)
  if \plain & t~left(1)=="'" & t~right(1)=="'" then plain=(t~substr(2,t~length-2)~changestr("''","")~pos("'")=0)
  if plain then do; f=self~fieldOf(t); if f\==.nil then if f~varying | f~date | f~type=="N" & pos(f~store,"WF")>0 then plain=.false; end
  if plain then do; n=c~copy; n~op="DSPLY"; n~one=self~element(t); n~two=""; self~display(n); return; end
  f=.nil; p=t~pos("("); if p>0 then if self~closesLast(t,p) then do      /* an element, what a procedure returns, and the count that a function gives: as the field that it is, or as an integer of 10 digits */
    if t~left(1)\=="%" & p>1 & t~right(1)==")" then f=self~fieldOf(t~left(p-1)~strip); m=""; if f\==.nil then do; if f~elements+f~dim>0 then if f~type=="N" & pos(f~store,"WF")=0 then m=self~ownField("N",f~length,f~decimals); end
    else if p>1 & procs[t~left(max(1,p-1))]\==.nil then do; g=procs[t~left(p-1)]~returns; if g\==.nil then if g~type=="N" & pos(g~store,"WF")=0 then m=self~ownField("N",g~length,g~decimals); end
    else if p>1 & self~external(t~left(max(1,p-1)))\==.nil then do; if self~external(t~left(p-1))[2]~space(0)~upper=="INT(10)" then m=self~ownField("N",10,0); end
    else if wordpos(t~left(max(0,p-1)),"%ELEM %LEN %SIZE %LOOKUP %SCAN %SCANR %CHECK %CHECKR %PARMS %XFOOT")>0 then if wordpos(t~left(p-1),"%XFOOT")=0 then m=self~ownField("N",10,0)
    if m\=="" then do; n=c~copy; n~op="EVAL"; n~one=""; n~two=m "=" t; self~run(c,"EVAL",n~two,"",""); n=c~copy; n~op="DSPLY"; n~one=m; n~two=""; self~display(n); return; end
  end
  v=self~xValue(t); if pos(self~xKind(v),"DTS")>0 then v=self~dateChars(v); if self~xKind(v)=="R" then do; self~rtPut("A",v[2]); self~rt("FTEXT",v[3]); v=.array~of("C",".RT.R",1,word("23 14",1+(v[3]==4)),23,.nil); end
  if self~xKind(v)=="N" then if v~field==.nil & t~datatype("W") | self~fieldOf(t)\==.nil then do      /* an integer of 3 or 20 digits: as any other number */
    f=self~fieldOf(t); n=self~fresh("N",31,0); self~emit("CPYNV" n"," v~text";"); e=self~edited(.RpgValue~number(n,min(63,f~length),0),"J"); v=.array~of("C",e[1]~left(e[1]~pos("(")-1),1,e[2],e[2],.nil); end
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
  expose scope plists calls lists monitors decls line note four
  use arg c
  self~column53(c,""); if c~hi\=="" then call fault "BAD_OPERAND","CALL has no indicator in columns 54 and 55"; if c~eq\=="" then call fault "NOT_MODELLED","CALL with an indicator for LR in columns 58 and 59"
  p=c~parms; if c~result\=="" then do; if p~items>0 then call fault "BAD_OPERAND","CALL names a PLIST, and PARM stands behind it"; p=plists[c~result]; if p==.nil then call fault "UNDEFINED_LABEL","there is no PLIST" c~result; end
  calls=calls+1; k=calls; args=.array~new
  do x over p
    line=x~line; f=.nil; if four then f=self~fieldOf(x~result); if f\==.nil then if f~date | f~varying | f~type=="P" | pos(f~store,"WF")>0 & f~type=="N" then do
      if x~two\=="" | f~elements>0 | f~frame\=="" & f~varying then call fault "NOT_MODELLED","PARM passes" x~result; n=f~name; if f~varying then do; if f~owner\==.nil then call fault "NOT_MODELLED","PARM passes the varying subfield" n; f~addressed=.true; n=".VA."n; end; args~append(n); iterate; end
    r=self~need(x~result,x,"a result field",.true); if r~index\=="" | r~text~left(3)==".IN" then call fault "NOT_MODELLED","PARM passes" x~result; if r~elements>0 then args~append(r~bytes); else args~append(r~text)
    if x~two\=="" then do; note=x~line x~text~space; self~hand(x,x~two,x~result); end
  end
  line=c~line; v=self~need(c~two,c,"the name of a program"); if v~kind\=="C" then call fault "BAD_OPERAND","CALL" c~two
  if four & v~constant\==.nil then do; at=wordpos(v~constant~strip~upper,"QMHSNDPM QMHRCVPM QMHRMVPM"); if at>0 then self~stackCounter(args,word("6 4 1",at),at=1); end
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
  expose order vary
  use arg c
  self~none(c,"AD"); if c~one c~result\="" then call fault "BAD_OPERAND","SORTA takes factor 2 only"; vary=1; a=self~need(c~two,c,"factor 2"); vary=0; if \a~whole | a~bytes==".INS" then call fault "BAD_OPERAND","SORTA sorts a whole array, and not *IN"
  g=a~field; if c~adjust\=="" & g~sequence\=="" then call fault "BAD_OPERAND","SORTA("c~adjust") of" g~name", which has" word("ASCEND DESCEND",1+(g~sequence=="D"))
  if a~elements=1 then return; self~sortRange(.array~of(g),self~movedWith(g),2,self~count(g),g~sequence=="D" | c~adjust=="D")
::method sortFields private                /* %FIELDS(a : b), from the bracket on */
  expose tk tp fields
  use arg f,w
  self~xNeed("("); keys=.array~new; do forever; g=fields[f~name"."tk[tp][2]]; if g==.nil then call fault "UNDEFINED_LABEL","%FIELDS:" tk[tp][2] "is no subfield of" w; if g~deep | g~struct then call fault "NOT_MODELLED","%FIELDS with" tk[tp][2]; keys~append(g); tp=tp+1; if \self~xIs(":") then leave; tp=tp+1; end; self~xNeed(")"); return keys
::method movedWith private                 /* what changes places when this array is the key: whole elements of its structure, or of the array that it lies over */
  use arg g
  do 20                                           /* IBM: an array over another one sorts that one, by its own part of each element */
    p=g~partner; if \p~isA(.RpgField) then leave; if p~type=="D" | p~elements\=g~elements | p==g then leave; if g~owner==.nil | p~owner\==g~owner then leave; if g~from<p~from-p~ahead | g~from>=p~from+p~native then leave; g=p      /* ALT gives an array a partner too, and that one is not sorted */
  end
  at=g~name~lastPos("."); if at>1 then do; up=self~fieldOf(g~name~left(at-1)); if up\==.nil then if up~struct & up~elements=g~elements & up~elements>0 then return .array~of(up); end      /* an array of structures inside of a structure */
  if g~owner\==.nil then if g~owner~dim>0 then do
    if g~owner~dim\=g~elements then call fault "NOT_MODELLED","SORTA by" g~name", an array inside of an array of structures"
    if self~holdsPointer(g~owner) then call fault "NOT_MODELLED","SORTA of the structures" g~owner~name", which have a pointer"; return .array~of(g~owner)
  end
  return .array~of(g)
::method sortPart private                  /* SORTA %SUBARR(array : start : count), and SORTA structures %FIELDS(a : b) */
  expose tk tp fields order
  use arg c
  parse value c~two with "(" ext ")" t; down=(ext=="D"); tk=self~xTokens(t); tp=1; w=tk[1][2]
  if w\=="%SUBARR" & t~pos("%FIELDS")=0 then do; o=c~copy; o~op="SORTA"; o~two=self~element(t~strip); o~adjust=ext~strip; o~result=""; self~sortArray(o); return; end
  if w=="%SUBARR" then do; tp=2; a=self~subArraySpan; f=a[1]; keys=.array~of(f); if tp<=tk~items then do; if tk[tp][2]\=="%FIELDS" | f~type\=="D" then call fault "BAD_OPERAND","SORTA" t; tp=tp+1; keys=self~sortFields(f,w); end; from=self~fresh("B"); last=self~fresh("B"); self~emit("ADDN" from"," a[3]", 1;"); self~emit("ADDN" last"," a[3]"," a[4]";"); self~emit("SUBN(S)" last", 1;"); if f~type=="D" & keys[1]==f then call fault "BAD_OPERAND","SORTA of the structures" a[2] "needs %FIELDS or a subfield"; moved=.array~of(f); if f~type\=="D" then moved=self~movedWith(f); self~sortRange(keys,moved,from,last,down | f~sequence=="D",a[3]); return; end
  f=fields[w]; if f==.nil then call fault "UNDEFINED_LABEL","SORTA:" w "is not defined"; if f~type\=="D" | f~dim=0 | tk~items<4 then call fault "BAD_OPERAND","SORTA" t; if tk[2][2]\=="%FIELDS" then call fault "BAD_OPERAND","SORTA" t
  tp=3; keys=self~sortFields(f,w); self~sortRange(keys,.array~of(f),2,self~count(f),down)
::attribute sorts private
::method sortedHow private                 /* what MIRPGRT needs to sort at once (IbmMi.cls, sortedAtOnce), or "" when the elements do not lie one behind the other, or have a kind of key that it leaves alone */
  expose four
  use arg keys,moved,down
  if moved~items\=1 | four\==.true then return ""; f=moved[1]; way=word("A D",1+down); if f~deep | f~step\=="" | f~type=="P" | f~table then return ""
  if f~type=="D" then do; if f~dim=0 | f~occurs>0 | self~holdsPointer(f) then return ""; how=f~length; end; else do; if f~varying | f~elements=0 | f~owner\==.nil then return ""; how=f~size; end
  do g over keys
    if g==f then do; if f~type=="D" then return ""; at=0; end; else do; if g~owner\==f | g~deep | g~elements\=f~dim then return ""; at=g~from-1-g~ahead; end
    l=g~size; k="C"; if g~type=="N" then do; k=g~store; if k=="" then k="P"; if k=="I" | k=="W" then k=word("B U",1+g~unsigned); if pos(k,"PSBU")=0 then return ""; end
    else if g~type\=="C" then return ""; else if g~varying then do; k="V"g~ahead; l=l+g~ahead; end
    how=how k at l way
  end
  if how~length>200 then return ""; return how
::method sortRange private                 /* each element goes down to its place, by one key or more */
  expose lists
  use arg keys,moved,from,n,down,least=1
  g=keys[1]; i=self~fresh("B"); j=self~fresh("B"); k=self~fresh("B"); one=self~fresh("@"); two=self~fresh("@"); next=self~fresh("@"); out=self~fresh("@"); f=g~name; go=self~fresh("@")
  how=self~sortedHow(keys,moved,down); if how\=="" then do      /* IBM's compiler calls its runtime for this too; what that one leaves alone is done here */
    self~rtAreas; self~once(".SRT","DCL SPCPTR .SRT;"); self~once(".SRX","DCL DD .SRX CHAR(1) BAS(.SRT);"); if self~sorts\==1 then do; self~sorts=1; lists~append("DCL OL .SRA (.RT, .SRX) ARG;"); end
    self~emit("SETSPP .SRT," moved[1]~name"(1);"); self~emit("CPYNV .RT.LA," least";"); self~emit("SUBN .RT.LB," n"," least";"); self~emit("ADDN(S) .RT.LB, 1;"); self~emit('CPYBLAP .RT.A, "'how'", " ";'); self~emit('CPYBLAP .RT.OP, "SORT", " ";'); self~emit("CPYNV .RT.ST, 0;"); self~emit("CALLX .P.MIRPGRT, .SRA, *;"); self~emit("CMPNV(B) .RT.ST, 0 / EQ("out");")
  end
  self~emit("CPYNV" i"," from";"); self~place(one); self~emit("CMPNV(B)" i"," n "/ HI("out");"); self~emit("CPYNV" j"," i";"); self~place(two); self~emit("SUBN" k"," j", 1;")
  do g over keys                                  /* in the wrong order: change; equal: the next key decides */
    if g~type=="N" then do; a=self~xNum(self~xElement(g,k)); b=self~xNum(self~xElement(g,j)); self~emit("CMPNV(B)" a~text"," b~text "/" word("HI LO",1+down)"("go")," word("LO HI",1+down)"("next");"); end
    else if g~varying then self~emit("CMPBLAP(B)" self~xFixed(self~xElement(g,k))"," self~xFixed(self~xElement(g,j))', " " /' word("HI LO",1+down)"("go")," word("LO HI",1+down)"("next");")
    else self~emit("CMPBLA(B)" g~name"("k")," g~name"("j") /" word("HI LO",1+down)"("go")," word("LO HI",1+down)"("next");")
  end
  self~emit("B" next";"); self~place(go)
  do x over moved
    f=x~name
    self~emit("EXCHBY" f"("k")," f"("j");")      /* as they are: a subfield can hold something that is no number */
    if x~varying then do; t=self~fresh("B"); self~emit("CPYNV" t", .V."f"("k");"); self~emit("CPYNV .V."f"("k"), .V."f"("j");"); self~emit("CPYNV .V."f"("j")," t";"); end
  end
  self~emit("CPYNV" j"," k";"); self~emit("CMPNV(B)" j"," least "/ HI("two");"); self~place(next); self~emit("ADDN(S)" i", 1;"); self~emit("B" one";"); self~place(out)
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
  o=self~dateOrder; if o\==self~dateOrder~string then o="MDY"; if o\=="MDY" then do; self~once(".UDATEX","DCL DD .UDATEX CHAR(6) STAT INIT('000000');"~translate('"',"'")); self~once("UDATE","DCL DD UDATE ZND(6,0) DEF(.UDATEX);"); end; self~once("UDATE","DCL DD UDATE ZND(6,0) DEF(.UDATEC);"); self~once("UMONTH","DCL DD UMONTH ZND(2,0) DEF(.UDATEC) POS(1);"); self~once("UDAY","DCL DD UDAY ZND(2,0) DEF(.UDATEC) POS(3);"); self~once("UYEAR","DCL DD UYEAR ZND(2,0) DEF(.UDATEC) POS(5);")
  lists~append("DCL OL .UDL (.OP, .UDATEC, .UDATEC, .UDATEC, .UDS) ARG;")
/* ---- files ---- */
::method fileSpec private
  expose files fileOrder formats members primary ends four prefixes free renames
  use arg l,proc=.nil
  if l~substr(53,1)~upper=="K" & l~substr(54,6)~strip~upper=="SFILE" & \four then do     /* RPG III: the record number field in 47 to 52, the subfile record in 60 to 67 */
    f=.nil; if fileOrder~items>0 then f=fileOrder[fileOrder~items]; if f==.nil then call fault "BAD_DIRECTIVE","a continuation line before a file"
    self~subfileOf3(f,l~substr(60,8)~strip~upper,l~substr(47,6)~strip~upper); return
  end
  if l~substr(53,1)~upper=="K" & l~substr(7,8)="" & l~substr(54,6)~strip~upper=="INFSR" & \four then do      /* RPG III: the subroutine for the errors of the file in 60 to 65 */
    f=.nil; if fileOrder~items>0 then f=fileOrder[fileOrder~items]; if f==.nil then call fault "BAD_DIRECTIVE","a continuation line before a file"; w=l~substr(60,6)~strip~upper; if w=="" then call fault "BAD_OPERAND","INFSR without the name of a subroutine in columns 60 to 65"; f~words["INFSR"]=w; return
  end
  if l~substr(53,1)~upper=="K" | l~substr(7,8)="" then call fault "NOT_MODELLED","a continuation line of a file specification","Modelled: the continuation lines with SFILE, for a subfile, and with INFSR."
  n=self~nameOk(self~wide(l,7,8,101,10)~strip~upper,8+2*four); if files[n]\==.nil & proc==.nil then call fault "LABEL_TWICE","the file" n "is described twice"
  f=.RpgFile~new; f~name=n; f~label=n; if proc\==.nil then do; if proc~files~hasIndex(n) then call fault "LABEL_TWICE","the file" n "is described twice in" proc~name; f~name=proc~name".."n; end; f~words=self~fileWords[n]; if f~words==.nil then f~words=.directory~new; described=n; if f~words["EXTDESC"]\==.nil then do; described=f~words["EXTDESC"]~upper~strip("B","'"); if described~pos("/")>0 then parse var described . "/" described; end; f~outside=n; if f~words["EXTFILE"]~string~upper=="*EXTDESC" then f~outside=described; w=f~words["EXTFILE"]; if w\==.nil then if w~left(1)=="'" then do; w=w~strip("B","'")~strip~upper; if w~pos("/")>0 then parse var w . "/" w; if w=="" | w~length>10 | w~pos("(")>0 then call fault "NOT_MODELLED","EXTFILE("f~words["EXTFILE"]") of the file" n; f~outside=w; end
  f~described=described; f~bare=(f~words["QUALIFIED"]\==.nil | f~words["TEMPLATE"]\==.nil | proc\==.nil); if f~bare & \(l~substr(40,7)~strip~upper=="PRINTER" & f~words["QUALIFIED"]\==.nil & f~words["TEMPLATE"]==.nil & proc==.nil & l~substr(19,1)~upper=="E") then if l~substr(40,7)~strip~upper\=="DISK" then call fault "NOT_MODELLED","the file" n "on" l~substr(40,7)~strip "that is qualified, a template, or in a procedure","Modelled: such a file on DISK."
  dot=""; if f~words["QUALIFIED"]\==.nil | f~words["TEMPLATE"]\==.nil then dot=n"."
  f~type=l~substr(15,1)~upper; f~designation=l~substr(16,1)~upper; f~external=(l~substr(19,1)~upper=="E"); dev=l~substr(40,7)~strip~upper; f~device=dev
  if wordpos(dev,"DISK PRINTER WORKSTN")=0 then call fault "NOT_MODELLED","the device" dev "of the file" n,"Modelled: DISK, PRINTER and WORKSTN."
  if dev=="WORKSTN" then do                     /* a display file: its formats and fields are in its DDS, and the screen is not in the program */
    if f~type\=="C" | f~designation\=="F" | \f~external then call fault "NOT_MODELLED","the workstation file" n "as anything but combined (C), full procedural (F) and externally described (E)"
    d=.nil; if members\==.nil then d=members[described]; if d\==.nil then if \d~isA(.DdsDisplay) then d=.nil
    if d==.nil then call fault "UNDEFINED_LABEL","the display file" n "is not here","Put its DDS into this source file, after /* CRTDSPF:" described "*/."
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
  if "IOU"~pos(f~type)=0 & \(f~type=="C" & f~designation=="T") then call fault "BAD_OPERAND","the file" n "has '"f~type"' in column 15","I for input, O for output, U for update."
  if \f~external & l~substr(19,1)~upper\=="F" then call fault "BAD_OPERAND","the file" n "has '"l~substr(19,1)"' in column 19","F: this program describes its records; E: its DDS does."
  f~words["*END"]=(l~substr(17,1)~upper=="E"); f~words["*SEQ"]=l~substr(18,1)~upper; if pos(l~substr(18,1)~upper," AD")=0 | l~substr(18,1)\==" " & "PS"~pos(f~designation)=0 | l~substr(28,1)\==" " | l~substr(39,1)\==" " then call fault "NOT_MODELLED","an entry in column 18, 28 or 39 of the file" n", for sequence, limits or an extension"
  x=l~substr(71,2)~strip~upper; if x=="UC" then f~uc=.true; else if x\=="" then call fault "NOT_MODELLED","the file condition" x "of" n
  f~add=(l~substr(66,1)~upper=="A"); o=l~substr(33,2)~strip~upper
  if \f~external then if symbol("renames")=="VAR" then if renames[n]\==.nil then call fault "BAD_OPERAND","RENAME for the file" n", which this program describes","RENAME renames a record format of an externally described file."
  if dev=="PRINTER" then do
    if f~external & f~type=="O" & f~designation==" " then self~printerFile(f,n,described)
    else if f~type\=="O" | f~external | f~designation\==" " then call fault "NOT_MODELLED","the printer file" n "as anything but output that this program describes"
    if wordpos(n,"QPRINT QSYSPRT")=0 & \four & \f~external then call fault "NOT_MODELLED","the printer file" n,"Modelled: QPRINT and QSYSPRT, which the system has."      /* in ILE RPG any name: this machine prints every printer file to its output */
    if \f~external then f~length=self~numberIn(l~substr(24,4),"the record length of" n,1,378); if f~external & o~left(1)=="O" then call fault "BAD_OPERAND","the overflow indicator" o "of" n", which DDS describes","IBM: *INOA to *INOG and *INOV are for printer files that the program describes. OFLIND(*IN90), or the name of an indicator field."; if o\=="" then do; if wordpos(o,"OA OB OC OD OE OF OG OV")=0 & \(four & o~datatype("W") & o~length=2) then call fault "BAD_OPERAND","'"o"' is no overflow indicator"; self~indicator(o); f~overflow=o; end; else if f~words["OFLIND"]\==.nil then f~overflow="="f~words["OFLIND"]
  end
  else do
    if o\=="" then call fault "BAD_OPERAND","the disk file" n "has an overflow indicator"
    if f~type=="O" then do; if f~designation\==" " then call fault "BAD_OPERAND","the output file" n "has '"f~designation"' in column 16"; end
    else if f~designation=="P" then do; if primary\==.nil then call fault "BAD_DIRECTIVE","there are two primary files"; primary=f; ends=.true; end
    else if f~designation=="S" then do; self~seconds~append(f); ends=.true; end
    else if f~designation=="T" & pos(f~type,"IC")>0 then do; if f~external | l~substr(29,10)\="" then call fault "BAD_OPERAND","the table file" n "is described outside of the program, or has a key","IBM: the file must be a sequential program described file."; if f~type=="C" then f~type="U"; end
    else if f~designation\=="F" then call fault "NOT_MODELLED","the file" n "with '"f~designation"' in column 16","Modelled: P, the primary file, S, a secondary file, F, a full procedural file, and T, a file with the elements of an array."
    k=l~substr(31,1)~upper
    if f~external then do
      d=.nil; if members\==.nil then d=members[described]; if d\==.nil then if \d~isA(.DdsFile) then call fault "BAD_OPERAND",n "is a" word("display printer",1+d~isA(.DdsPrinter)) "file, and the program has it on DISK"
      if d==.nil then call fault "UNDEFINED_LABEL","the file" n "is described externally, and its description is not here","Put its DDS into this source file, after /* CRTPF:" described "*/."
      f~length=d~length; f~nulls=d~nulls; f~format=d~format; rn=.nil; if symbol("renames")=="VAR" then rn=renames[n]
      if rn\==.nil then do; if rn[1]\==d~format~upper then call fault "BAD_OPERAND","RENAME of" rn[1]", and the record format of" n "is" d~format; f~format=rn[2]; end
      f~format=dot||f~format; if proc==.nil then if formats[f~format]\==.nil | files[f~format]\==.nil | (rn\==.nil & f~format==n) then call fault "LABEL_TWICE","the record format" f~format "is in the program twice"; if proc==.nil then formats[f~format]=f; x=.RpgRecord~new; x~number=1; f~records~append(x)
      pf=.nil; if symbol("prefixes")=="VAR" then pf=prefixes[n]
      do x over d~fields; y=x~copy; if pf\==.nil then do; if pf[2]>=x~name~length then call fault "BAD_OPERAND","PREFIX takes" pf[2] "characters away from the field" x~name "of" n", which has" x~name~length; y~name=pf[1]||x~name~substr(pf[2]+1); end
        if four & pf\==.nil & y~name~length>10 then do; if y~name~length>14 then do; if free==.nil then call fault "NOT_MODELLED","the field" y~name "of" n "with its prefix, whose name is longer than 14 characters","In fixed form a name has 14 characters here."; y~name=free~shortName(y~name); end; end
        else if y~name~length>6+4*four then call fault "NOT_MODELLED","the field" y~name "of" n", whose name is longer than" 6+4*four "characters"; y~level=0; f~fields~append(y); if \four & (y~dt\=="" | y~varying | y~wide) then call fault "NOT_MODELLED","the field" y~name "of" n "in RPG III, which is a date, a time or of varying length"; if \f~bare then self~fileField(y); end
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
  if proc\==.nil then do; if f~words["TEMPLATE"]\==.nil then call fault "NOT_MODELLED","TEMPLATE for the file" n "in a procedure"; proc~files[n]=f; self~hide(proc,n,f); if f~format\=="" then self~hide(proc,f~format,f,"F"); return; end
  files[n]=f; if f~words["TEMPLATE"]==.nil then fileOrder~append(f)
/* The files of a procedure have their names in it only.  While it is read and while it is translated they stand in place of what the
 * program has under these names. */
::method hide private
  expose files formats
  use arg p,n,f,kind=""
  d=files; if kind=="F" then d=formats; p~hidden~append(.array~of(kind,n,d[n])); d[n]=f
::method localFiles private
  use arg p
  do n over p~files~allIndexes; f=p~files[n]; self~hide(p,n,f); if f~format\=="" then self~hide(p,f~format,f,"F"); end
::method localFilesEnd private
  expose files formats
  use arg p
  do x over p~hidden; d=files; if x[1]=="F" then d=formats; if x[3]==.nil then d~remove(x[2]); else d[x[2]]=x[3]; end; p~hidden=.array~new
::method inputRecord private               /* a record type of a file: its indicator, and the codes that tell it from the others */
  expose files formats
  use arg l,n
  f=files[n]; if f\==.nil then do; if f~external then call fault "BAD_OPERAND","the file" n "is described externally: name its record format," f~format; end; else f=formats[n]
  if f==.nil then call fault "UNDEFINED_LABEL",n "in columns 7 to 16 of an input specification is no file and no record format of this program"
  if f~device\=="DISK" | f~type=="O" then call fault "BAD_OPERAND","input specifications for the output file" f~name
  i=l~substr(19,2)~strip~upper; if i=="**" then do      /* look-ahead fields: what stands in the next record of the file */
    if f~external then call fault "BAD_OPERAND","look-ahead fields for" n", which DDS describes","IBM: only for a file that the program describes."; if wordpos(f~designation,"P S")=0 then call fault "BAD_OPERAND","look-ahead fields for" n", which is no primary or secondary file"
    if f~ahead==1 then call fault "BAD_OPERAND","look-ahead fields twice for" n; if l~substr(21,21)\="" then call fault "BAD_OPERAND","record identification codes for look-ahead fields"; f~ahead=1; f~aheadOpen=1; return f
  end
  f~aheadOpen=0; if i\=="" then self~indicator(i)
  if f~external then do; if f~hasRecord then call fault "LABEL_TWICE","the record format" n "has its input specifications twice"; f~hasRecord=.true; if l~substr(21,21)\="" then call fault "BAD_OPERAND","record identification codes for a record that DDS describes"; f~records[1]~indicator=i; return f; end
  r=.RpgRecord~new; r~number=f~records~items+1; r~indicator=i; f~records~append(r); g=self~codes(l,f); if g~items>0 then r~groups~append(g)
  return f
::method inputCodes private                /* AND and OR lines of record identification codes */
  use arg f,l,w
  if f~external | f~records~items=0 then call fault "BAD_DIRECTIVE",w~strip "belongs to no record type"
  r=f~records[f~records~items]; g=self~codes(l,f); if g~items=0 | r~groups~items=0 then call fault "BAD_DIRECTIVE",w~strip "needs record identification codes, here and on the line before"
  i=l~substr(19,2)~strip~upper; if i\=="" & w=="AND" then call fault "BAD_OPERAND","an indicator on an AND line"; if i\=="" then self~indicator(i)
  if i\=="" & r~marks~items=0 then do r~groups~items; r~marks~append(r~indicator); end
  if w\=="AND" & r~marks~items>0 then do; if i=="" then i=r~marks[r~marks~last]; r~marks~append(i); end      /* an OR line has the indicator in front of it, or one of its own */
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
/* ---- a primary file and secondary files ----
 * One record of each file waits (.PD.n is 1; 0: the next one must be read; E: the end).  IBM: a record without matching fields goes first, in the
 * order of the files; then the one with the lowest matching value, or the highest with D; of equal ones the file that stands first.  MR is on while
 * the record that is processed has the value of a record of the primary file and of one of a secondary file.  It changes behind total time.
 * .CU is the number of the file, .LB the level of the break, .CF says whether a record with control fields has come, .ME the total time to pass over. ---- */
::method force private                     /* FORCE file: the next record comes from that file, with MR off.  IBM: when it is at its end, the cycle selects as always */
  expose files
  use arg c
  self~none(c); f=files[c~two~strip]; if f==.nil then call fault "UNDEFINED_LABEL","FORCE:" c~two "is no file"; if wordpos(f~designation,"P S")=0 then call fault "BAD_OPERAND","FORCE of" c~two", which is no primary or secondary file"
  self~once(".FO",'DCL DD .FO CHAR(10) STAT INIT(" ");'); self~emit('CPYBLAP .FO, "'f~name'", " ";'); self~forced=.true
::attribute forced private
::method matches private                   /* the matching fields of a record type, M9 first */
  use arg f,r
  a=.array~new; do k=9 to 1 by -1; do x over f~fields; if x~match==k & x~record\=r~number then iterate; if x~match==k then a~append(x); end; end; return a
::method manyBegin private
  use arg inputs
  do f over inputs; self~once(".PD."f~name,"DCL DD .PD."f~name 'CHAR(1) STAT INIT("0");'); self~emit("CPYBLA .PD."f~name', "0";'); end
  self~once(".CU","DCL DD .CU BIN(2) STAT INIT(0);"); self~once(".CF",'DCL DD .CF CHAR(1) STAT INIT("0");'); self~once(".ME",'DCL DD .ME CHAR(1) STAT INIT("0");'); self~emit('CPYBLA .CF, "0";')
  size=0; shape=""; matched=.array~new; way=""
  do f over inputs; its=.false
    do r over f~records
      a=self~matches(f,r); if a~items=0 then iterate; its=.true; z=0; t=""
      do x over a; if x~type=="B" then call fault "NOT_MODELLED","the binary field" x~name "as a matching field"; d=x~digits; if x~type=="A" then d=x~bytes; z=z+d; t=t x~match||word("N C",1+(x~type=="A"))d; end
      if shape=="" then do; shape=t; size=z; end; else if shape\==t then call fault "BAD_OPERAND","the matching fields of" f~name "are not as those before:" t~strip "and" shape~strip,"IBM: each record type with matching fields has the same codes, with the same lengths and types."
    end
    if its then do; matched~append(f); w=f~words["*SEQ"]; if w=="" | w==" " then w="A"; if way=="" then way=w; else if way\==w then call fault "BAD_OPERAND","the files with matching fields are not in the same sequence, A or D"; end
  end
  self~matched=matched; self~matchWay=way; self~matchSize=size
  if matched~items>0 then do
    do f over matched; n=f~name; self~once(".MV."n,"DCL DD .MV."n "CHAR("size") STAT;"); self~once(".MP."n,"DCL DD .MP."n "CHAR("size") STAT;"); self~once(".MS."n,"DCL DD .MS."n 'CHAR(1) STAT INIT("0");'); self~once(".MH."n,"DCL DD .MH."n 'CHAR(1) STAT INIT("0");'); self~emit("CPYBLA .MS."n', "0";'); end
    self~once(".BS","DCL DD .BS CHAR("size") STAT;"); self~once(".LP","DCL DD .LP CHAR("size") STAT;"); self~once(".LS",'DCL DD .LS CHAR(1) STAT INIT("0");'); self~once(".NM",'DCL DD .NM CHAR(1) STAT INIT("0");'); self~emit('CPYBLA .LS, "0";'); self~emit('CPYBLA .NM, "0";')
  end
::attribute matched private                /* the files with matching fields */
::attribute matchWay private
::attribute matchSize private
::method manyFiles private                 /* does the cycle need more than the one READ of a primary file? */
  use arg inputs
  if inputs~items>1 then return .true; if inputs~items=1 then return inputs[1]~ahead==1; return .false
::attribute quiet private                  /* a record is read before its time: no indicator says so */
::method readWaiting private               /* when no record of the file waits: read the next one, find its type and its matching value */
  use arg f
  matched=self~matched; self~quiet=1
    n=f~name; on=self~fresh("@"); eof=self~fresh("@"); self~fileAreas(f); self~emit("CMPBLA(B) .PD."n', "0" / NEQ('on");"); self~io(f,"READ"); self~checked(f,.nil,"","12"); self~emit("CMPNV(B) .S."n", 0 / NEQ("eof");"); self~identify(f,.nil,"")
    if matched~hasItem(f) then do
      self~emit("CPYBLA .MH."n', "0";'); done=self~fresh("@")
      do r over f~records
        a=self~matches(f,r); if a~items=0 then iterate; other=self~fresh("@"); self~emit("CMPNV(B) .T."n"," r~number "/ NEQ("other");"); at=1
        do x over a
          i=f~fields~index(x); v=".MF."n"."i
          if x~type=="A" then do; self~once(v,"DCL DD" v "CHAR("||x~bytes") DEF(.R."n") POS("||x~from");"); self~emit("CPYBLA .MV."n"("at":"||x~bytes")," v";"); at=at+x~bytes; end
          else do; self~once(v,"DCL DD" v x~declared "DEF(.R."n") POS("||x~from");"); z=".MZ."n"."i; self~once(z,"DCL DD" z "ZND("||x~digits","||x~decimals") AUTO;"); self~once(z"C","DCL DD" z"C CHAR("||x~digits") DEF("z");")
            self~emit("CPYNV" z"," v";"); self~emit("OR" z"C," z"C, X'"copies("F0",x~digits)"';"); self~emit("CPYBLA .MV."n"("at":"||x~digits")," z"C;"); at=at+x~digits; end      /* IBM: the digits alone are compared */
        end
        self~emit("CPYBLA .MH."n', "1";'); self~emit("B" done";"); self~place(other)
      end
      self~place(done); fine=self~fresh("@"); keep=self~fresh("@"); self~emit("CMPBLA(B) .MH."n', "1" / NEQ('fine");"); self~emit("CMPBLA(B) .MS."n', "1" / NEQ('keep");"); self~emit("CMPBLA(B) .MV."n", .MP."n "/" word("NLO NHI",1+(self~matchWay=="D"))"("keep");")
      self~fileError(f,"RPG1031","The matching fields of a record of" n "are out of sequence.",0); self~place(keep); self~emit("CPYBLA .MP."n", .MV."n";"); self~emit("CPYBLA .MS."n', "1";'); self~place(fine)
    end
    self~emit("CPYBLA .PD."n', "1";'); self~emit("B" on";"); self~place(eof); self~emit("CPYBLA .PD."n', "E";'); self~place(on)
  self~quiet=0
::method aheadFields private               /* the look-ahead fields of a file from the record that waits, or in a file for update from the one that is processed; behind the last record all 9 */
  use arg f
  if f~ahead\==1 then return; n=f~name; if f~type=="I" then self~readWaiting(f); none=self~fresh("@"); out=self~fresh("@"); self~emit("CMPBLA(B) .PD."n', "E" / EQ('none");"); j=0
  do x over f~fields; j=j+1; if x~record=0 then self~carry(x,x~name,".I."n"."j,.false); end; self~emit("B" out";"); self~place(none)
  do x over f~fields; if x~record\=0 then iterate; if x~type=="A" then self~emit("CPYBREP" x~name', "9";'); else self~emit("CPYNV" x~name", P'"copies("9",x~digits-x~decimals)||copies("."copies("9",x~decimals),x~decimals>0)"';"); end; self~place(out)
::method manyNext private
  expose indicators note
  use arg inputs
  matched=self~matched; note="0 the cycle: the next record of every file that has none waiting"
  do k=1 to 9; if indicators["L"k]\==.nil then self~emit("CPYBLA .INL"k', "0";'); end
  do f over inputs
    self~readWaiting(f)
  end
  do f over inputs; do r over f~records; do i over r~every; self~emit("CPYBLA" self~indicator(i)', "0";'); end; end; end
  note="0 the cycle: which record is processed"; if matched~items>0 then self~emit('CPYBLA .NM, "0";'); last=.false; do f over inputs; if f~words["*END"]==.true then last=.true; end
  sel=.array~new; do f over inputs; sel~append(self~fresh("@")); end
  if self~forced==.true then do; self~once(".FON",'DCL DD .FON CHAR(10) STAT INIT(" ");'); self~emit("CPYBLA .FON, .FO;"); self~emit('CPYBREP .FO, " ";'); do k=1 to inputs~items; no=self~fresh("@"); self~emit('CMPBLAP(B) .FON, "'inputs[k]~name'", " " / NEQ('no");"); self~emit("CMPBLA(B) .PD."inputs[k]~name', "1" / EQ('sel[k]");"); self~place(no); end; end
  if last then do; self~once(".EN",'DCL DD .EN CHAR(1) STAT INIT("0");'); self~emit('CPYBLA .EN, "0";'); go=self~fresh("@"); do f over inputs; if f~words["*END"]==.true then self~emit("CMPBLA(B) .PD."f~name', "E" / NEQ('go");"); end; if matched~items<2 then self~emit("B .@LAST;"); else self~emit('CPYBLA .EN, "1";'); self~place(go); end
  do k=1 to inputs~items; f=inputs[k]; no=self~fresh("@"); self~emit("CMPBLA(B) .PD."f~name', "1" / NEQ('no");"); if matched~hasItem(f) then self~emit("CMPBLA(B) .MH."f~name', "0" / NEQ('no");"); self~emit("B" sel[k]";"); self~place(no); end
  if matched~items=0 then self~emit("B .@LAST;")
  else do
    self~emit("CPYNV .CU, 0;")
    do k=1 to inputs~items; f=inputs[k]; if \matched~hasItem(f) then iterate; n=f~name; no=self~fresh("@"); yes=self~fresh("@"); self~emit("CMPBLA(B) .PD."n', "1" / NEQ('no");"); self~emit("CMPNV(B) .CU, 0 / EQ("yes");"); self~emit("CMPBLA(B) .MV."n", .BS /" word("NLO NHI",1+(self~matchWay=="D"))"("no");"); self~place(yes); self~emit("CPYBLA .BS, .MV."n";"); self~emit("CPYNV .CU," k";"); self~place(no); end
    self~emit("CMPNV(B) .CU, 0 / EQ(.@LAST);")
    if last then do; go=self~fresh("@"); self~emit('CMPBLA(B) .EN, "1" / NEQ('go");"); self~emit('CMPBLA(B) .LS, "1" / NEQ(.@LAST);'); self~emit("CMPBLA(B) .BS, .LP / NEQ(.@LAST);"); self~place(go); end
    second=self~fresh("@"); known=self~fresh("@"); hit=self~fresh("@"); self~emit("CMPNV(B) .CU, 1 / NEQ("second");"); self~emit("CPYBLA .LP, .BS;"); self~emit('CPYBLA .LS, "1";')
    do k=2 to inputs~items; f=inputs[k]; if \matched~hasItem(f) then iterate; no=self~fresh("@"); self~emit("CMPBLA(B) .PD."f~name', "1" / NEQ('no");"); self~emit("CMPBLA(B) .MV."f~name", .BS / EQ("hit");"); self~place(no); end
    self~emit("B" known";"); self~place(second); self~emit('CMPBLA(B) .LS, "1" / NEQ('known");"); self~emit("CMPBLA(B) .LP, .BS / NEQ("known");"); self~place(hit); self~emit('CPYBLA .NM, "1";'); self~place(known)
    do k=1 to inputs~items; self~emit("CMPNV(B) .CU," k "/ EQ("sel[k]");"); end
  end
  lv=""; do k=9 to 1 by -1; do f over inputs; do x over f~fields; if x~level=k & wordpos(k,lv)=0 then lv=lv k; end; end; end; lv=lv~strip; if lv\=="" then self~once(".LB","DCL DD .LB BIN(2) AUTO;"); held=.directory~new; common=self~fresh("@")
  do k=1 to inputs~items
    f=inputs[k]; n=f~name; note="0 the cycle: a record of" n; self~place(sel[k]); self~emit("CPYNV .CU," k";"); self~emit("CPYBLA .PD."n', "0";')
    do r over f~records
      other=self~fresh("@"); self~emit("CMPNV(B) .T."n"," r~number "/ NEQ("other");"); if r~marks~items=0 & r~indicator\=="" then self~emit("CPYBLA" self~indicator(r~indicator)', "1";')
      do q=1 to r~marks~items; if r~marks[q]=="" then iterate; no=self~fresh("@"); self~emit("CMPNV(B) .TG."n"," q "/ NEQ("no");"); self~emit("CPYBLA" self~indicator(r~marks[q])', "1";'); self~place(no); end
      if lv\=="" then do
        self~emit("CPYNV .LB, 0;"); set=.array~new; done=self~fresh("@")
        do l over lv~makearray(" "); i=0; j=0
          do x over f~fields
            j=j+1; if x~level\=l | x~record\=r~number then iterate; i=i+1; h=".H.X."l"."i; t=x~type x~bytes; if held[h]==.nil then held[h]=t; else if held[h]\==t then call fault "BAD_OPERAND","the control fields of the level L"l "are not alike in every record type:" x~name
            c=".C."n"."j; self~once(c,"DCL DD" c "CHAR("||x~bytes") DEF(.R."n") POS("||x~from");"); self~once(h,"DCL DD" h "CHAR("||x~bytes') STAT INIT(" ");'); set~append("CPYBLA" h"," c";"); same=self~fresh("@"); self~emit("CMPBLA(B)" c"," h "/ EQ("same");"); self~emit("CMPNV(B) .LB," l "/ NLO("same");"); self~emit("CPYNV .LB," l";"); self~place(same)
          end
        end
        self~emit('CPYBLA .ME, "0";'); seen=self~fresh("@"); self~emit('CMPBLA(B) .CF, "1" / EQ('seen");"); self~emit('CPYBLA .ME, "1";'); if set~items>0 then do; self~emit("CPYNV .LB," lv~word(1)";"); self~emit('CPYBLA .CF, "1";'); end; self~place(seen); do c over set; self~emit(c); end
      end
      self~emit("B" common";"); self~place(other)
    end
    self~emit("B" common";")
  end
  self~place(common); note="0 the cycle: the control levels"
  if lv\=="" then do; do j=9 to 1 by -1; if indicators["L"j]==.nil then iterate; no=self~fresh("@"); self~emit("CMPNV(B) .LB," j "/ LO("no");"); self~emit("CPYBLA .INL"j', "1";'); self~place(no); end; self~emit('CMPBLA(B) .ME, "1" / EQ(.@MOVE);'); end
  else self~emit('CMPBLA(B) .FIRST, "1" / EQ(.@MOVE);')
::method manyMove private
  expose indicators
  use arg inputs
  if indicators["MR"]\==.nil then do; if self~matched~items<2 then self~emit('CPYBLA .INMR, "0";'); else self~emit("CPYBLA .INMR, .NM;"); end
  out=self~fresh("@"); do k=1 to inputs~items; no=self~fresh("@"); self~emit("CMPNV(B) .CU," k "/ NEQ("no");"); self~moveIn(inputs[k]); self~emit("B" out";"); self~place(no); end; self~place(out); do f over inputs; self~aheadFields(f); end
::method identify private                  /* which record type was read: its number, and its indicator on; none of them is RPG's status 1011 */
  use arg f,c,done
  n=f~name; if f~records~items=0 then return
  self~once(".T."n,"DCL DD .T."n "BIN(2) STAT;")
  if c==.nil & self~quiet\==1 then do r over f~records; do i over r~every; self~set(i,0); end; end   /* the cycle begins with them off; a READ in the calculations sets one on and turns none off (PUB400, OpenRPG test441) */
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
      if r~marks~items>0 then do; self~once(".TG."n,"DCL DD .TG."n "BIN(2) STAT;"); self~emit("CPYNV .TG."n"," j";"); if r~marks[j]\=="" & self~quiet\==1 then self~set(r~marks[j],1); end
      if j<r~groups~items then do; self~emit("B" yes";"); self~place(away); end
    end
    self~place(yes); self~emit("CPYNV .T."n"," r~number";"); if r~indicator\=="" & r~marks~items=0 & self~quiet\==1 then self~set(r~indicator,1)
    if r~groups~items=0 then do; open=.true; leave; end
    self~emit("B" out";"); self~place(next)
  end
  if \open then do
    if c\==.nil then if c~lo\=="" then do; self~set(c~lo,1); self~emit("B" done";"); self~place(out); return; end
    self~fileError(f,"RPG1011","A record of the file" n "is of no type that the program describes.",0)
  end
  self~place(out)
::method inputField private
  expose four
  use arg f,l
  rel=l~substr(63,2)~strip~upper; if rel\=="" then do; if rel~datatype("W") | rel=="MR" | pos(rel~left(1),"LHU")>0 then self~indicator(rel); else call fault "BAD_OPERAND","'"rel"' in columns 63 and 64","01 to 99, L1 to L9, MR, U1 to U8, H1 to H9."
    if l~substr(59,4)\="" then call fault "NOT_MODELLED","a field record relation for a control field or a matching field"; end
  mt=l~substr(61,2)~strip~upper; if mt\=="" then do; if mt~length\=2 | mt~left(1)\=="M" | pos(mt~right(1),"123456789")=0 then call fault "BAD_OPERAND","'"mt"' in columns 61 and 62","M1 to M9."; if wordpos(f~designation,"P S")=0 then call fault "BAD_OPERAND","a matching field in" f~name", which is no primary or secondary file"; end
  n=self~wide(l,53,6,111)~strip~upper; lv=l~substr(59,2)~strip~upper; x=.nil
  if f~external then do
    e=l~substr(21,10)~strip~upper; if e\=="" & e\==n then call fault "NOT_MODELLED","a field that gets another name:" e "as" n
    do y over f~fields; if y~name==n then x=y; end; if x==.nil then call fault "UNDEFINED_LABEL",n "is no field of the file" f~name
  end
  else do
    self~nameOk(n); s=l~substr(43,1)~upper; q=l~substr(52,1)~strip; a=self~numberIn(l~substr(44,4),"the first place of" n,1,f~length); b=self~numberIn(l~substr(48,4),"the last place of" n,a,f~length); size=b-a+1
    x=.DdsField~new; x~name=n; x~from=a; x~decimals=0
    if q=="" then do; if s\==" " then call fault "BAD_OPERAND",n "is" s "and has no decimal positions in column 52"; if size>word("256 32767",1+four) then call fault "NOT_MODELLED","the field" n "of" size "characters"; x~type="A"; x~digits=size; end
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
    do y over f~fields; if y~name==n & y~record=f~records~items & f~aheadOpen\==1 & y~relation==rel then call fault "LABEL_TWICE","the field" n "is in the record twice"; end
    x~record=f~records~items; if f~aheadOpen==1 then do; x~record=0; if l~substr(59,12)\="" then call fault "BAD_OPERAND","the look-ahead field" n "with something in columns 59 to 70","IBM: a look-ahead field has a name, its places and its format only."; end; f~fields~append(x); self~define(n,word("C N",1+(x~type\=="A")),x~digits,x~decimals)
  end
  if lv\=="" then do; if lv~length\=2 | lv~left(1)\=="L" | pos(lv~right(1),"123456789")=0 then call fault "BAD_OPERAND","'"lv"' in columns 59 and 60","L1 to L9."; if f~designation\=="P" & f~designation\=="S" then call fault "BAD_OPERAND","a control level for" n", and" f~name "is not the primary or a secondary file"; x~level=lv~right(1); self~indicator(lv); end
  i=.array~of(l~substr(65,2)~strip~upper,l~substr(67,2)~strip~upper,l~substr(69,2)~strip~upper); if x~type=="A" & i[1] i[2]\="" then call fault "BAD_OPERAND",n "is characters: it has an indicator for blank only, in columns 69 and 70"
  do y over i; if y\=="" then self~indicator(y); end; x~plus=i[1]; x~minus=i[2]; x~zero=i[3]; if mt\=="" then x~match=mt~right(1); x~relation=rel
::method outputSpec private
  expose files formats outputs lastOut line four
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
    if f~printed\==.nil then do
      r~described=f~printed~format(n); if f~bare then call fault "NOT_MODELLED","output specifications for the qualified file" f~name; if l~substr(16,7)\="" then call fault "BAD_OPERAND","spacing in columns 16 to 22 of a record that DDS describes","SPACEA, SPACEB, SKIPA and SKIPB of the DDS say it."
    end
    else if f~device=="PRINTER" then do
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
  if four & o~end\=="" & pos(o~end~left(1),"+-")>0 then do; o~end=o~end~space(0); self~numberIn(o~end~substr(2)~word(1)~strip("L","0")"0","the distance in" o~end,0,9999); end; else if o~end\=="" then self~numberIn(o~end,"the end position",1,9999)
  if k\=="" then do
    if k~left(1)\=="'" | k~right(1)\=="'" | k~length<2 then call fault "BAD_OPERAND","the constant" k "has no quotes around it"
    o~constant=k~substr(2,k~length-2)~changestr("''","'")
    if o~name\=="" then do                      /* behind a field: an edit word, or what fills its front when it has an edit code */
      if o~format\=="" then call fault "BAD_OPERAND","an edit word together with the format" o~format; if o~code\=="" & o~constant~length\=1 then call fault "BAD_OPERAND",o~name "has an edit code and the constant" k,"IBM: '*' or the currency symbol can stand with an edit code."
      o~word=o~constant; o~constant=.nil; if o~word=="" then call fault "BAD_OPERAND","an edit word without a character"
    end
    else if o~code\=="" | o~blankAfter | o~format\=="" then call fault "BAD_OPERAND","a constant takes no edit code, B or format"
  end
  else if o~name=="" then call fault "BAD_OPERAND","an output field has neither a name nor a constant"
  if o~name=="PAGE" then self~define("PAGE","N",4,0)
  lastOut~fields~append(o)
::method fileAreas private                 /* the storage that the data management needs for a file */
  expose decls lists
  use arg f
  n=f~name; if f~declared then return; f~declared=.true; self~program("MIFILEIO"); self~once(".OP","DCL DD .OP CHAR(10) AUTO;")
  len=66; flow=60; if f~words["FORMLEN"]\==.nil | f~words["FORMOFL"]\==.nil then do; if f~device\=="PRINTER" then call fault "BAD_OPERAND","FORMLEN or FORMOFL of" n", which is no printer file"; if f~words["FORMLEN"]\==.nil then len=self~numberIn(f~words["FORMLEN"],"FORMLEN of" n,1,255); if f~words["FORMOFL"]\==.nil then flow=self~numberIn(f~words["FORMOFL"],"FORMOFL of" n,1,len); else flow=min(flow,len); end
  kl=4; if f~keyed then do; kl=0; do k over f~keys; kl=kl+k~bytes; end; end
  b=toEbcdic(f~outside~left(10)||"*LIBL"~left(10))~c2x||"00000000E2F0000000000000"||d2c(f~length+f~nulls,2)~c2x||d2c(kl,2)~c2x||toEbcdic(f~type)~c2x||"0000000000000000"||word("40 D2",1+f~keyed)"0001"||d2c(flow,2)~c2x||d2c(len,2)~c2x||"F000000000F00001"
  decls~append("DCL DD .F."n "CHAR(64) STAT INIT(X'"||b~left(128,"0")"');"); decls~append("DCL DD .F."n".USED BIN(2) DEF(.F."n") POS(31);"); decls~append("DCL DD .F."n".BEFORE BIN(2) DEF(.F."n") POS(38);"); decls~append("DCL DD .F."n".AFTER BIN(2) DEF(.F."n") POS(40);"); decls~append("DCL DD .F."n".SKB BIN(2) DEF(.F."n") POS(54);"); decls~append("DCL DD .F."n".SKA BIN(2) DEF(.F."n") POS(56);"); decls~append("DCL DD .F."n".OVF CHAR(1) DEF(.F."n") POS(53);")
  decls~append("DCL DD .R."n "CHAR("||f~length+f~nulls||") STAT;"); decls~append("DCL DD .K."n "CHAR("kl") STAT;"); if \f~keyed then decls~append("DCL DD .K."n".N BIN(4) DEF(.K."n");"); decls~append("DCL DD .S."n "BIN(4) STAT;")
  lists~append("DCL OL .IO."n "(.OP, .F."n", .R."n", .K."n", .S."n") ARG;")
  if f~device=="PRINTER" then return
  decls~append("DCL DD .W."n "CHAR("||f~length+f~nulls||") STAT;"); lists~append("DCL OL .IW."n "(.OP, .F."n", .W."n", .K."n", .S."n") ARG;")
  j=0; do x over f~fields; j=j+1; decls~append("DCL DD .I."n"."j x~declared "DEF(.R."n") POS("||x~from+2*x~varying||");"); decls~append("DCL DD .O."n"."j x~declared "DEF(.W."n") POS("||x~from+2*x~varying||");"); if x~varying then do; decls~append("DCL DD .IV."n"."j "BIN(2) DEF(.R."n") POS("||x~from");"); decls~append("DCL DD .OV."n"."j "BIN(2) DEF(.W."n") POS("||x~from");"); end; end
::method unlocked private                  /* the name of a read for the data management: with N behind it when the operation has the extender N (dev55) */
  use arg c,op
  if c~noLock then if wordpos(op,"READ READE READP READPE CHAIN READEK READPEK")>0 then return op"N"
  return op
::method io private                        /* one call of the data management; write: with the new record */
  use arg f,op,write=.false
  self~fileAreas(f); if op=="OPEN" then self~outerName(f); self~emit('CPYBLAP .OP, "'op'", " ";'); self~emit("CALLX .P.MIFILEIO," word(".IO. .IW.",1+write)||f~name", *;"); self~feedback(f,op)
  if f~nulls>0 & self~nullRule\=="*USRCTL" & wordpos(op~strip("T","N")~strip("T","K"),"READ READE READP READPE CHAI CHAIN")>0 then if self~nullRule\=="*INPUTONLY" | f~type\=="I" then do
    ok=self~fresh("@"); self~emit("CMPNV(B) .S."f~name", 0 / NEQ("ok");"); self~emit("CMPBLA(B) .R."f~name"("||f~length+1":"f~nulls"), X'"copies("F0",f~nulls)"' / EQ("ok");"); self~emit("CPYNV .S."f~name", 17;"); self~place(ok)      /* IBM: no data in the record is accessible, and a data-mapping error occurs */
  end
::attribute fileWords private
::method outerName private                 /* EXTFILE(field): which file it is, when it opens */
  expose tk tp
  use arg f
  w=f~words["EXTFILE"]; if w==.nil then return; if w~left(1)=="'" then return; if w~upper=="*EXTDESC" then return; g=self~fieldOf(w~upper); if g==.nil then call fault "UNDEFINED_LABEL","EXTFILE("w") is not defined"; if g~type\=="C" | g~elements>0 then call fault "BAD_OPERAND","EXTFILE("w"): a field of characters"
  tk=self~xTokens(w~upper); tp=1; v=self~xRun(self~xOr); k=self~fresh("B"); m=self~fresh("B"); z=self~fresh("C",max(22,v[3])); self~emit("CPYBREP" z', " ";'); self~xPart(z,1,v[1],1,v[2]); self~emit("SCAN" k"," z', "/";'); no=self~fresh("@"); self~emit("CPYNV" m", 1;"); self~emit("CMPNV(B)" k", 0 / EQ("no");"); self~emit("ADDN" m"," k", 1;"); self~place(no); self~emit("CPYBLA .F."f~name"(1:10)," z"("m":10);")
::attribute statusOf private               /* the files that the program asks for with %STATUS(file) */
::method fileStatus private                /* the status of the last operation of a file, for %STATUS(file) */
  use arg f,op
  t=".SF."f~name; self~once(t,"DCL DD" t "BIN(4) STAT INIT(0);"); done=self~fresh("@"); self~emit("CPYNV" t", 0;"); read=(op~left(4)=="READ" | op~left(4)=="DSPR")
  known=.array~of("1" word("12 11",1+read),"11 1021","12 1211","13 1221","15 1217","16 1218"); if \read then known~append("2 0"); self~emit("CMPNV(B) .S."f~name", 0 / EQ("done");")
  do x over known; no=self~fresh("@"); self~emit("CMPNV(B) .S."f~name"," word(x,1) "/ NEQ("no");"); self~emit("CPYNV" t"," word(x,2)";"); self~emit("B" done";"); self~place(no); end; self~emit("CPYNV" t", 1299;"); self~place(done)
::method feedback private                  /* INFDS: what this machine knows of the operation that has been done */
  use arg f,op
  if self~statusOf~hasIndex(f~name) | self~statusOf~hasIndex(f~label) then self~fileStatus(f,op)
  w=f~words["INFDS"]; if w==.nil then return; w=w~upper; ds=self~fieldOf(w); if ds==.nil then call fault "UNDEFINED_LABEL","INFDS("w") is not defined"; if ds~type\=="D" | ds~dim>0 | ds~occurs>0 then call fault "BAD_OPERAND","INFDS("w"), which is no plain data structure"
  n=f~name; if f~asked\==1 then do; f~asked=1; self~covered(f,ds); end; put=(ds~length>=21)
  if op=="OPEN" then do; self~emit("CPYBLAP" w"(1:"min(8,ds~length)'), "'f~label~left(8)'", " ";'); if ds~length>=10 then self~emit("CPYBLA" w'(10:1), "0";'); end
  if ds~length>=9 then self~emit("CPYBLA" w"(9:1), .F."n"(26:1);")
  if ds~length<15 then return
  st=self~fresh("B"); self~emit("CPYNV" st", .S."n";"); end_=self~fresh("@"); none=self~fresh("@"); known=.array~of("11 1021","12 1211","13 1221","15 1217","16 1218"); self~emit("CMPNV(B)" st", 0 / EQ("none");")
  if op~left(4)=="READ" | op~left(4)=="DSPR" then do; no=self~fresh("@"); self~emit("CMPNV(B)" st", 1 / NEQ("no");"); self~emit("CPYNV" st", 11;"); self~emit("CPYBLA" w'(10:1), "1";'); self~emit("B" end_";"); self~place(no); end; else do; no=self~fresh("@"); self~emit("CMPNV(B)" st", 1 / NEQ("no");"); self~emit("CPYNV" st", 12;"); self~emit("B" end_";"); self~place(no); no=self~fresh("@"); self~emit("CMPNV(B)" st", 2 / NEQ("no");"); self~emit("CPYNV" st", 0;"); self~emit("B" none";"); self~place(no); end
  do x over known; no=self~fresh("@"); self~emit("CMPNV(B)" st"," word(x,1) "/ NEQ("no");"); self~emit("CPYNV" st"," word(x,2)";"); self~emit("B" end_";"); self~place(no); end; self~emit("CPYNV" st", 1299;"); self~emit("B" end_";")
  self~place(none); self~emit("CPYBLA" w'(10:1), "0";'); self~place(end_); z=".FS."w; self~once(z,"DCL DD" z "ZND(5,0) DEF("w") POS(11);"); self~emit("CPYNV" z"," st";")
  if put then self~emit("CPYBLAP" w"(16:6), .OP(1:5)"||', " ";')
  if ds~length>=400 & f~device=="DISK" then self~emit("CPYBLA" w"(397:4), .F."n"(42:4);")
  if ds~length>=369 & f~device=="WORKSTN" then self~emit("CPYBLA" w"(369:1), .F."n"(59:1);")
::method covered private                   /* which places of an INFDS have a meaning here: a subfield at another place is refused by name */
  expose fields
  use arg f,ds
  do n over fields~allIndexes~sort; g=fields[n]; if \g~isA(.RpgField) then iterate; if g~owner\==ds then iterate; a=g~from; b=a+g~native-1; if b<=21 then iterate; if a>=397 & b<=400 & f~device=="DISK" then do; if f~type\=="U" & f~words["BLOCK"]\=="*NO" then call fault "NOT_MODELLED","the relative record number in" n "of INFDS("ds~name"), for a file that IBM i can block","With BLOCK(*NO), or for a file for update, it is the record that was read last."; iterate; end; if a=369 & b=369 & f~device=="WORKSTN" then iterate
    call fault "NOT_MODELLED","the places" a "to" b "of INFDS("ds~name"), the subfield" n,"Modelled: *FILE 1-8, open 9, end 10, *STATUS 11-15, *OPCODE 16-21; 369, the key that was pressed, of a display file; 397-400, the relative record number, of a disk file."; end
::method fileError private                 /* an error of a file: *PSSR has it only when the file says INFSR(*PSSR); without INFSR it is for RPG's own handler.  IBM: *PSSR is for the errors of the program */
  expose scope
  use arg f,id,text,how,first=.false             /* first: the file is opened before the first calculation, where IBM has no subroutine active yet */
  sr=f~words; if sr~isA(.directory) then sr=sr["INFSR"]; else sr=.nil
  if sr\==.nil & scope\=="" then call fault "NOT_MODELLED","the file" f~name "with INFSR("sr") in a procedure","IBM has no INFSR for a file of the main part that a procedure uses."
  if first then sr=.nil; if sr\==.nil & sr\=="*PSSR" & self~guard=="" then do; self~statusField; self~emit("CPYNV .ST," id~substr(4)+0";"); self~once(".INFS",'DCL DD .INFS CHAR(1) STAT INIT("0");'); self~emit('CPYBLA .INFS, "1";'); self~perform(sr); self~emit('CPYBLA .INFS, "0";'); end      /* the subroutine; behind it RPG's own handler has the error */
  if self~pssrAny==1 & sr\=="*PSSR" then do; self~fileFlag; self~emit('CPYBLA .FX, "1";'); end; self~message(id,text,how)
::method fileFlag private
  self~once(".FX",'DCL DD .FX CHAR(1) STAT INIT("0");')
::attribute pssrAny private
::method checked private                   /* what went wrong in the data management is an error of RPG: an indicator, or a message with the number of RPG's status */
  expose scope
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
  if f~nulls>0 & self~nullRule\=="*USRCTL" then possible=possible "17"
  do s over possible~makearray(" ")
    next=self~fresh("@"); self~emit("CMPNV(B) .S."n"," s "/ NEQ("next");")
    select case s
      when 17 then self~fileError(f,"RPG1299","A record of the file" n "has a null value, and the program is not made for that.",0)
      when 16 then self~fileError(f,"RPG1218","The record of the file" n "is held by another job.",0)
      when 11 then self~fileError(f,"RPG1021","A record with this key is in the file" n "already.",0)
      when 12 then self~fileError(f,"RPG1211","The file" n "is not open.",0)
      when 13 then self~fileError(f,"RPG1221","Update or delete in the file" n "without a record read before.",0)
      otherwise self~fileError(f,"RPG1216","The file" n "does not open: its records are not as long as the program says.",0,c==.nil)
    end
    self~place(next)
  end
  self~place(ok)
::method moveIn private                    /* the record that was read -> the fields of its type, and their indicators */
  use arg f
  n=f~name; many=(f~records~items>1); out=self~fresh("@"); self~nullsIn(f)
  do r over f~records
    next=self~fresh("@"); if many then self~emit("CMPNV(B) .T."n"," r~number "/ NEQ("next");")
    j=0
    do x over f~fields
      j=j+1; if x~record\=r~number then iterate; away=""
      if x~relation\=="" then do; away=self~fresh("@"); self~emit("CMPBLA(B)" self~indicator(x~relation)', "1" / NEQ('away");"); end      /* IBM: the field takes its value when this indicator is on */
      self~carry(x,x~name,".I."n"."j,.false)
      if x~type=="A" then do; if x~zero\=="" then self~emit("CMPBLAP(I)" x~name', " ", " " / EQ('self~indicator(x~zero)");"); end
      else do; t=""; if x~plus\=="" then t=t", HI("self~indicator(x~plus)")"; if x~minus\=="" then t=t", LO("self~indicator(x~minus)")"; if x~zero\=="" then t=t", EQ("self~indicator(x~zero)")"; if t\=="" then self~emit("CMPNV(I)" x~name", 0 /" t~substr(3)";"); end; if away\=="" then self~place(away)
    end
    if many then do; self~emit("B" out";"); self~place(next); end
  end
  self~place(out)
::method moveOut private                   /* the fields of the program -> the record that was read, or a new one */
  use arg f,new,only=.nil                        /* only: %FIELDS names what is written; the rest of the record stays as it was read */
  n=f~name; if only\==.nil then do w over only; w=w~strip~upper; hit=.false; do x over f~fields; if x~name==w then hit=.true; end; if \hit then call fault "UNDEFINED_LABEL","%FIELDS:" w "is no field of" f~label; end
  if new then self~emit("CPYBREP .W."n', " ";'); j=0; do x over f~fields; j=j+1; if only\==.nil then do; hit=.false; do w over only; if w~strip~upper==x~name then hit=.true; end; if \hit then iterate; end; self~carry(x,x~name,word(".I. .O.",1+new)||n"."j,.true); end; self~nullsOut(f,new,only)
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
      if k~dt\=="" then do; if self~xKind(x)\==k~dt then call fault "BAD_OPERAND",what "is no" word("date time timestamp",pos(k~dt,"DTS"))", and the key field is one"; self~emit("CPYBLA" o"," x[2]";"); iterate; end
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
  expose four
  use arg c
  if \four | wordpos(c~op,"READ READE READP READPE REDPE CHAIN DSPREAD")=0 then self~noResult(c); self~column53(c,""); f=self~fileOf(c); if f~type=="O" | f~designation\=="F" then call fault "BAD_OPERAND",c~op "on" f~name", which is no full procedural file for input or update","F in column 16."
  return f
::method recordDs private                  /* the data structure in the result field of an operation on a record -> its field, or .nil */
  expose four
  use arg c,f
  r=c~result~strip; if r=="" then do; if f~bare then call fault "BAD_OPERAND",c~op "of" f~label "without a data structure","The fields of a file that is QUALIFIED or in a procedure are no fields of the program: the record goes through a data structure, such as one with LIKEREC."; return .nil; end
  if c~length c~decimals\="" then call fault "BAD_OPERAND",c~op "has a length in columns 64 to 70"
  d=self~fieldOf(r); if d==.nil & r~length<=2 then call fault "BAD_OPERAND",c~op "has '"r"' in the result field, columns 50 to 63, and takes nothing there","Resulting indicators stand in columns 71 to 76. In ILE RPG no indicator is needed: %EOF and %FOUND say what happened."
  d=self~fieldOf(r); if d==.nil then call fault "UNDEFINED_LABEL",c~op":" r "is not defined"; if d~type\=="D" | d~occurs>0 | d~dim>0 | d~template then call fault "NOT_MODELLED",c~op "with" r,"Modelled: a data structure that stands alone."
  if f~external then if d~recordOf\==f~described then call fault "BAD_OPERAND",c~op "of" f~label "with" r", which is not like its record","IBM: a data structure with LIKEREC of the format, or with EXTNAME of the file."
  if d~length\=f~length then call fault "BAD_OPERAND",c~op "with" r "of" d~length "bytes, and a record of" f~label "has" f~length; return d
::method recordDone private                /* the record that was read goes into the data structure, or into the fields */
  use arg c,f
  w=f~words["RECNO"]; if w\==.nil then do      /* IBM: the field of RECNO has the relative record number of the record that was read */
    g=self~fieldOf(w); if g==.nil then call fault "UNDEFINED_LABEL","RECNO("w") is not defined"; if g~type\=="N" | g~decimals\=0 | g~elements>0 then call fault "BAD_OPERAND","RECNO("w"), which is no number without decimal positions"
    z=".RN."f~name; self~once(z,"DCL DD" z "BIN(4) DEF(.F."f~name") POS(42);"); self~emit("CPYNV" self~textOf(w)"," z";")
  end
  d=self~recordDs(c,f); if d==.nil then self~moveIn(f); else self~emit("CPYBLA" d~name"(1:"d~length"), .R."f~name"(1:"d~length");"); if d\==.nil then self~nullsIn(f,d)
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
  self~emit("CMPNV(B) .S."n", 0 / NEQ("done");"); self~identify(f,c,done); self~recordDone(c,f); self~place(done)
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
  if c~hi\=="" then self~emit("CMPNV(I) .S."n", 1 / EQ("self~indicator(c~hi)");"); if four then self~answered(".FND",n,0); self~emit("CMPNV(B) .S."n", 0 / NEQ("done");"); self~identify(f,c,done); self~recordDone(c,f); self~place(done)
::method position private                  /* SETLL and SETGT */
  expose four
  use arg c
  f=self~procedural(c); n=f~name; if \f~keyed & wordpos(c~one,"*START *END")=0 then call fault "BAD_OPERAND",c~op "on" n", which is not read by key"; if c~one=="" then call fault "BAD_OPERAND",c~op "needs a key in factor 1"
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
/* ---- printer files that DDS describes ----
 * The line that is being put together is held until the paper moves: a record without spacing prints on the same line as the one before, as on paper.
 * .PH is 1 while a line is held, .PC is its number, .PB and .PK are the lines to space and the line to skip to before it; @@PGn is the page. */
::method printerFile private
  expose members formats files
  use arg f,n,described
  d=.nil; if members\==.nil then d=members[described]; if d==.nil then call fault "UNDEFINED_LABEL","the file" n "is described externally, and its description is not here","Put its DDS into this source file, after /* CRTPRTF:" described "*/."
  if \d~isA(.DdsPrinter) then call fault "BAD_OPERAND",described "is no printer file"
  f~printed=d; f~length=max(132,d~width); pages=.false
  do x over d~formats; g=x~name; if f~bare then g=n"."g; if formats[g]\==.nil | files[g]\==.nil | g==n then call fault "LABEL_TWICE","the record format" x~name "is in the program twice"; formats[g]=f; if f~bare then iterate; do y over x~fields; if y~name\=="" then self~fileField(y); end; end
::method paper private                     /* its storage */
  expose decls
  use arg f
  n=f~name; if self~papers~hasIndex(n) then return; self~papers[n]=f; self~fileAreas(f); decls~append("DCL DD .PH."n 'CHAR(1) STAT INIT("0");'); do v over "PB PK PC"~makearray(" "); decls~append("DCL DD ."v"."n "BIN(4) STAT INIT(0);"); end; decls~append("DCL DD .F."n".POS BIN(2) DEF(.F."n") POS(59);"); decls~append("DCL DD .F."n".LEN BIN(2) DEF(.F."n") POS(51);"); decls~append("DCL DD .F."n".FLOW BIN(2) DEF(.F."n") POS(49);"); decls~append("DCL DD .PT."n 'CHAR(1) STAT INIT("0");'); self~define("@@PG"n,"N",4,0)
::attribute papers private
::attribute blankIsZero private            /* EXPROPTS(*ALWBLANKNUM) */
::attribute parted private                 /* EXPROPTS(*USEDECEDIT): digit separators, and the decimal point of DECEDIT alone */
::attribute rooted private                 /* the last result of %SQRT of a decimal number: IBM makes it packed and does not say with how many digits */
::method paperOut private                  /* the line that is held goes out */
  use arg f
  n=f~name; no=self~fresh("@"); self~emit("CMPBLA(B) .PH."n', "1" / NEQ('no");"); self~emit("CPYNV .F."n".BEFORE, .PB."n";"); self~emit("CPYNV .F."n".AFTER, 0;"); self~emit("CPYNV .F."n".SKB, .PK."n";"); self~emit("CPYNV .F."n".SKA, 0;"); self~io(f,"PRINT")
  self~emit("CPYBLA .PH."n', "0";'); self~emit("CPYNV .PB."n", 0;"); self~emit("CPYNV .PK."n", 0;"); self~place(no)
::method paperFlow private                 /* line w is reached: at or behind the overflow line the indicator comes on, once for a page */
  use arg f,w
  if f~overflow=="" then return; n=f~name; same=self~fresh("@"); self~emit("CMPBLA(B) .PT."n', "1" / EQ('same");"); self~emit("CMPNV(B)" w", .F."n".FLOW / LO("same");"); self~emit("CPYBLA" self~flowOf(f)', "1";'); self~emit("CPYBLA .PT."n', "1";'); self~place(same)
::method paperEnd private                  /* at the end, and with CLOSE */
  use arg f
  self~paper(f); self~paperOut(f); n=f~name; self~emit("CPYNV .PB."n", 0;"); self~emit("CPYNV .PK."n", 0;"); self~emit("CPYNV @@PG"n", 0;"); self~emit("CPYBLA .PT."n', "0";')
::method optioned private                  /* option indicators of the DDS: *INnn, or the places of the data structure of INDDS */
  use arg f,cond,no
  w=f~words["INDDS"]; if w==.nil then do; self~unless(.array~of(cond),no); return; end; ds=self~indicatorDs(f)
  do x over cond; if x[3]>ds~length then do; if \x[2] then self~emit("B" no";"); iterate; end; self~emit("CMPBLA(B)" ds~name"("||x[3]~trunc||':1), "1" /' word("NEQ EQ",1+x[2])"("no");"); end
::method indicatorDs private               /* INDDS(name) */
  use arg f
  w=f~words["INDDS"]; if f~printed\==.nil then d=f~printed; else d=f~screens; if d==.nil then call fault "BAD_OPERAND","INDDS("w") for" f~name,"IBM: for a display file, and for a printer file that DDS describes."
  if \d~indara then call fault "BAD_OPERAND","INDDS("w") for" f~name", whose DDS has no INDARA","IBM: INDDS names the data structure of the INDARA indicators."
  ds=self~fieldOf(w~upper); if ds==.nil then call fault "UNDEFINED_LABEL","INDDS("w") is not defined"; if ds~type\=="D" | ds~dim>0 | ds~occurs>0 | ds~length>99 then call fault "BAD_OPERAND","INDDS("w"): a data structure of 99 places at the most"
  return ds
::method paperMove private                 /* SP n lines, or SK to line n.  IBM: a skip to the line that the printer stands on does not occur */
  use arg f,kind,many,cond
  n=f~name; no=self~fresh("@"); if cond~items>0 then self~optioned(f,cond,no); if kind=="SP" & many=0 then do; self~place(no); return; end
  if kind=="SK" then do; go=self~fresh("@"); self~emit("CMPBLA(B) .PH."n', "1" / NEQ('go");"); self~emit("CMPNV(B) .PC."n"," many "/ EQ("no");"); self~place(go); end
  self~paperOut(f); if kind=="SP" then do; self~emit("ADDN(S) .PB."n"," many";"); w=self~fresh("B"); self~emit("ADDN" w", .PC."n", .PB."n";"); self~emit("SUBN(S)" w", 1;"); none=self~fresh("@"); self~emit("CMPNV(B) .PK."n", 0 / NEQ("none");"); self~paperFlow(f,w); self~place(none); end; else do; self~emit("CPYNV .PK."n"," many";"); self~emit("CPYNV .PB."n", 0;"); end; self~place(no)
::method paperLine private                 /* something is printed: if no line is held one begins, perhaps on a new page */
  use arg f
  n=f~name; has=self~fresh("@"); self~emit("CMPBLA(B) .PH."n', "1" / EQ('has");"); self~emit("CPYBLA .PH."n', "1";'); self~emit("CPYBREP .R."n', " ";'); p=self~fresh("B"); turn=self~fresh("B"); self~emit("CPYNV" p", .F."n".POS;"); self~emit("CPYNV" turn", 0;")
  first=self~fresh("@"); self~emit("CMPNV(B) @@PG"n", 0 / NEQ("first");"); self~emit("CPYNV" turn", 1;"); self~place(first)
  sk=self~fresh("@"); same=self~fresh("@"); self~emit("CMPNV(B) .PK."n", 0 / EQ("sk");"); self~emit("CMPNV(B) .PK."n"," p "/ NLO("same");"); self~emit("CPYNV" turn", 1;"); self~place(same); self~emit("CPYNV" p", .PK."n";"); self~place(sk)
  self~emit("ADDN(S)" p", .PB."n";"); fit=self~fresh("@"); self~emit("CMPNV(B)" p", .F."n".LEN / NHI("fit");"); self~emit("CPYNV" turn", 1;"); self~emit("CPYNV" p", 1;"); self~place(fit); self~emit("CPYNV .PC."n"," p";")
  old=self~fresh("@"); self~emit("CMPNV(B)" turn", 0 / EQ("old");"); self~emit("CMPNV(B) @@PG"n", 9999 / EQ("old");"); self~emit("ADDN(S) @@PG"n", 1;"); self~place(old)
  if f~overflow\=="" then do; old=self~fresh("@"); self~emit("CMPNV(B)" turn", 0 / EQ("old");"); self~emit("CPYBLA .PT."n', "0";'); self~place(old); self~paperFlow(f,".PC."n); end; self~place(has)
::method printFormat private
  expose four
  use arg f,c
  self~column53(c,""); if c~one\=="" | c~hi c~eq\="" then call fault "BAD_OPERAND","WRITE of a printer record with factor 1 or an indicator"; g=c~two~strip~upper; x=f~printed~format(g~substr(g~pos(".")+1)); pre=""; if f~bare & c~result~strip=="" then call fault "BAD_OPERAND","WRITE" g "without a data structure","The file is qualified, so the program has no fields of the record."
  if c~result~strip\=="" then do; d=self~fieldOf(c~result~strip); if d==.nil then call fault "UNDEFINED_LABEL","WRITE:" c~result~strip "is not defined"; if d~type\=="D" | d~dim>0 | d~occurs>0 | d~recordOf\==f~described"("||x~name")" then call fault "BAD_OPERAND","WRITE of" x~name "with" c~result~strip", which is not like this format","IBM: a data structure with LIKEREC(format : *OUTPUT), or EXTNAME."; pre=d~prefix; end
  if c~lo\=="" then self~set(c~lo,0); self~printRecord(f,x,pre)
::method printRecord private               /* given: the fields of an output record of the program, or .nil for all of them; the others are blank or zero */
  use arg f,x,pre="",given=.nil
  self~paper(f); n=f~name; do m over x~before; self~paperMove(f,m[1],m[2],m[3]); end; row=0
  do g over x~fields
    if x~numbered & g~row\=row then do; row=g~row; self~paperMove(f,"SK",row,.array~new); end
    no=self~fresh("@"); if g~cond~items>0 then self~optioned(f,g~cond,no); do m over g~before; self~paperMove(f,m[1],m[2],m[3]); end
    self~paperLine(f)
    if g~kind=="PAGE" & g~reset\==.nil then if g~reset~items>0 then do; stays=self~fresh("@"); self~optioned(f,g~reset,stays); self~emit("CPYNV @@PG"n", 1;"); self~place(stays); end
    select case g~kind; when "DFT" then t="'"g~text~changestr("'","''")"'"; when "DATE" then t=word("UDATE *DATE",1+(g~digits=8)); when "TIME" then t="%DEC(%TIME():*HMS)"; when "PAGE" then t="@@PG"n; otherwise t=pre||g~name; if given\==.nil then if \given~hasIndex(g~name) then if g~type=="S" then t="%DEC(0:"g~digits":"g~decimals")"; else t="' '"; else if given[g~name]\=="" then t=given[g~name]; end
    if g~type=="S" then if g~word\=="" then t="%EDITW("t":'"g~word~changestr("'","''")"')"; else do; k=g~code; if k=="" then k="X"; t="%EDITC("t":'"k"'"word("- :*CURSYM :*ASTFILL",1+(g~fill=="$")+2*(g~fill=="*"))~strip("L","-")")"; end
    if g~kind\=="DFT" | g~text~length>0 then do; v=self~xValue(t); if g~dt\=="" then text=v[2]; else text=self~xFixed(self~xChar(v)); long=g~printed; self~emit("CPYBLAP .R."n"("g~column":"long"),"  text', " ";'); end
    do m over g~after; self~paperMove(f,m[1],m[2],m[3]); end; self~place(no)
  end
  do m over x~after; self~paperMove(f,m[1],m[2],m[3]); end
::method overflown private                 /* the line that was printed stands at or behind the overflow line: the indicator comes on */
  use arg f
  n=f~name; if f~overflow\=="" then do; same=self~fresh("@"); self~emit("CMPBLA(B) .F."n'.OVF, "1" / NEQ('same");"); self~emit("CPYBLA" self~flowOf(f)', "1";'); self~emit("CPYBLA .F."n'.OVF, "0";'); self~place(same); end
::method printStructure private            /* WRITE of a printer file that the program describes, with a data structure: one line */
  use arg f,c
  d=self~fieldOf(c~result~strip); if d==.nil then call fault "BAD_OPERAND","WRITE to the printer file" f~label "needs a data structure"; if d~type\=="D" | d~dim>0 | d~occurs>0 then call fault "BAD_OPERAND","WRITE to the printer file" f~label "with" c~result~strip", which is no data structure that stands alone"; if d~length>f~length then call fault "DOES_NOT_FIT",d~name "has" d~length "bytes, and a line of" f~label "has" f~length
  self~fileAreas(f); n=f~name; self~emit("CPYBLAP .R."n"," d~name', " ";'); self~emit("CPYNV .F."n".BEFORE, 0;"); self~emit("CPYNV .F."n".AFTER, 1;"); self~emit("CPYNV .F."n".SKB, 0;"); self~emit("CPYNV .F."n".SKA, 0;"); self~io(f,"PRINT"); self~overflown(f)
::method writeFile private                 /* WRITE and UPDAT, with the record format of a file that DDS describes */
  expose four files formats free
  use arg c
  self~column53(c,""); if c~hi c~eq\="" then call fault "BAD_OPERAND",c~op "has an indicator in columns 56 and 57 only"; if c~one\="" | c~result\="" & \four then call fault "BAD_OPERAND",c~op "takes factor 2 only"
  f=formats[c~two]; if f\==.nil then if f~printed\==.nil then do; if c~op\=="WRITE" then call fault "BAD_OPERAND",c~op "of the printer record" c~two; self~printFormat(f,c); return; end
  if c~op=="WRITE" & four then do; f=files[c~two]; if f\==.nil then if f~printed\==.nil then call fault "BAD_OPERAND","WRITE" c~two": a file that DDS describes is written by the name of a record format"; if f\==.nil then if f~device=="PRINTER" then do; self~printStructure(f,c); return; end; end
  f=self~fileOf(c); n=f~name; only=.nil; d=.nil; if c~op=="WRITE" & f~words["RECNO"]\==.nil then call fault "NOT_MODELLED","WRITE to" f~label", which has RECNO","IBM: the record goes to the place with the number in RECNO. Modelled: RECNO of a file that is read, updated and deleted from."; if c~result~left(3)=="%F#" then do; only=free~fieldLists[c~result~strip]; if f~bare then call fault "BAD_OPERAND","%FIELDS for" f~label", whose fields are no fields of the program"; end; else d=self~recordDs(c,f); if d==.nil & \f~external then call fault "NOT_MODELLED",c~op "for" n", whose records this program describes","Describe the record in output specifications of the type E, and write it with EXCPT."
  if four & f~external & files[c~two]\==.nil & formats[c~two]==.nil then call fault "BAD_OPERAND",c~op n": for a file that is described outside of the program" c~op "takes the name of the record format," self~formatName(f)", not the name of the file","IBM, ILE RPG Reference, UPDATE and WRITE: a record format name is required with an externally described file."
  done=self~fresh("@"); if c~lo\=="" then self~set(c~lo,0)
  if c~op=="WRITE" then do; if f~type\=="O" & \f~add then call fault "BAD_OPERAND","WRITE to" n", which has no A in column 66"; if d==.nil then self~moveOut(f,.true); else do; self~emit("CPYBLA .W."n"(1:"d~length")," d~name"(1:"d~length");"); self~nullsOut(f,.true,,d); end; self~io(f,"WRITE",.true); self~checked(f,c,done,"11 12"); end
  else do; if f~type\=="U" then call fault "BAD_OPERAND","UPDAT of" n", which is not a file for update"; if d==.nil then self~moveOut(f,.false,only); else do; self~emit("CPYBLA .R."n"(1:"d~length")," d~name"(1:"d~length");"); self~nullsOut(f,.false,,d); end; self~io(f,"UPDATE"); self~checked(f,c,done,"11 12 13"); end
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
::method flowOf private                    /* the overflow indicator of a printer file: *INxx, or a field of the program */
  use arg f
  if f~overflow~left(1)\=="=" then return self~indicator(f~overflow); w=f~overflow~substr(2); g=self~fieldOf(w); if g==.nil then call fault "UNDEFINED_LABEL","OFLIND("w") is not defined"; if \g~ind | g~elements>0 then call fault "BAD_OPERAND","OFLIND("w"), which is no indicator"; return g~name
::method openClose private
  expose files fileOrder
  use arg c
  self~noResult(c); self~column53(c,""); if c~hi c~eq\="" then call fault "BAD_OPERAND",c~op "has an indicator in columns 56 and 57 only"
  if c~op=="CLOSE" & c~two=="*ALL" then do f over fileOrder; if f~device=="DISK" then self~io(f,"CLOSE"); if f~printed\==.nil then self~paperEnd(f); end; if c~op=="CLOSE" & c~two=="*ALL" then return
  f=files[c~two]; if f==.nil then call fault "UNDEFINED_LABEL",c~op":" c~two "is no file of this program"; if f~printed\==.nil & c~op=="CLOSE" then self~paperEnd(f); if f~device=="PRINTER" then return      /* what is printed goes to the output of the machine, open or not */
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
    if f~printed\==.nil then do               /* a record of a printer file that DDS describes */
      given=.directory~new; do o over r~fields; line=o~line; if o~conditions~items>0 then call fault "NOT_MODELLED","the field" o~name "under an indicator in an output record of a printer file that DDS describes"; if o~name\=="*ALL" then if o~constant\==.nil | o~end\=="" | o~code\=="" | o~format\=="" | o~word\=="" then call fault "BAD_OPERAND","a field of a record that DDS describes is given by its name alone"; if o~name=="*ALL" then do; given=.nil; leave; end; hit=.false; do y over r~described~fields; if y~name==o~name then hit=.true; end; if \hit then call fault "UNDEFINED_LABEL",o~name "is no field of the record" r~described~name; given[o~name]=""; end
      self~printRecord(f,r~described,"",given); do o over r~fields; if o~blankAfter then do; v=self~value(o~name); if v~kind=="N" then self~emit("CPYNV" v~text", 0;"); else self~emit("CPYBREP" v~text', " ";'); end; end; self~place(skip); iterate
    end
    printer=(f~device=="PRINTER"); new=(\printer & r~add); buffer=word(".R. .W.",1+new)||n; last=0
    if printer | new then self~emit("CPYBREP" buffer', " ";')
    do o over r~fields; if o~name=="PAGE" then do; if o~conditions~items>0 then call fault "NOT_MODELLED","PAGE under an indicator"; self~emit("ADDN(S) PAGE, 1;"); leave; end; end
    if new & f~external then do; j=0; do x over f~fields; j=j+1; if x~type\=="A" | x~dt\=="" | x~varying | x~wide then self~nothingIn(x,".O."n"."j); if x~nul>0 then self~emit("CPYBLA .W."n"("||f~length+x~nul||':1), "0";'); end; end
    do each over r~fields; do o over self~outputs(each,last,f,printer)
      line=o~line; no=""; if o~conditions~items>0 then do; no=self~fresh("@"); self~unless(.array~of(o~conditions),no); end
      if o~name=="*ALL" then do; if \f~external | o~end\=="" | o~code\=="" then call fault "BAD_OPERAND","*ALL is for a record that DDS describes, and stands alone"; j=0; do x over f~fields; j=j+1; self~carry(x,x~name,word(".I. .O.",1+new)||n"."j,.true); end; self~nullsOut(f,new); self~place(no); iterate; end
      v=.nil
      if f~external then do
        k=0; j=0; do x over f~fields; j=j+1; if x~name==o~name then k=j; end; if k=0 then call fault "UNDEFINED_LABEL",o~name "is no field of the record" f~format
        if o~constant\==.nil | o~end\=="" | o~code\=="" | o~format\=="" | o~word\=="" then call fault "BAD_OPERAND","a field of a record that DDS describes is given by its name alone"
        x=f~fields[k]; self~carry(x,x~name,word(".I. .O.",1+new)||n"."k,.true); self~nullsOut(f,new,.array~of(x~name)); v=self~value(o~name)
      end
      else do
        t=""; y=.nil
        if o~constant\==.nil then do; t=self~quoted(o~constant); w=o~constant~length; end
        else do
          v=self~need(o~name,o,"a field"); if v~kind=="F" | v~whole then call fault "BAD_OPERAND","the output of" o~name
          if v~kind=="C" then do; if o~code\=="" | o~format\=="" | o~word\=="" then call fault "BAD_OPERAND",o~name "is characters, and has an edit code, an edit word or a format"; t=v~text; w=v~length; end
          else if o~word\=="" then do        /* an edit word, or an edit code with * or the currency symbol */
            if o~code=="" then x=self~editWord(v,o~word); else do; x=o~word; if x\=="*" & x\==self~currency then call fault "BAD_OPERAND","'"||x"' with the edit code" o~code "of" o~name,"IBM: '*' or the currency symbol of the program."; x=self~xFilled(self~edited(v,o~code),word("*CURSYM *ASTFILL",1+(x=="*")),v,o~code); end
            w=x[4]; t=x[2]||"("||x[3]||":"w")"
          end
          else if printer then do; if o~format\=="" then call fault "BAD_OPERAND","a format in column 44 for a printed field"; if o~code=="" then do; t=self~image2(v); w=v~digits; end; else do; e=self~edited(v,o~code); t=e[1]; w=e[2]; end; end
          else do                              /* a number in a disk record: zoned, with P packed, with B binary */
            if o~code\=="" then do; if o~format\=="" then call fault "BAD_OPERAND","an edit code together with the format" o~format "for" o~name; e=self~edited(v,o~code); t=e[1]; w=e[2]; end
            else do; y=.DdsField~new; y~type=word("S P B",1+pos(o~format,"PB")); y~digits=v~digits; y~decimals=v~decimals; if y~type=="B" & (v~digits>9 | v~decimals>0) then call fault "NOT_MODELLED","the binary output of" o~name; w=y~bytes; end
          end
        end
        e=o~end; if e=="" then e=last+w; else if pos(e~left(1),"+-")>0 then e=last+w+e; from=e-w+1; last=e
        if from<1 | e>f~length then call fault "DOES_NOT_FIT","the field" o~name o~constant~string~changestr("The NIL object","") "takes the places" from "to" e", and the record has" f~length
        if y\==.nil then do; a=".V."n"."r~line"."from; self~once(a,"DCL DD" a y~declared "DEF("buffer") POS("from");"); self~emit("CPYNV" a"," v~text";"); end
        else self~emit("CPYBLA" buffer"("from":"w")," t";")
      end
      if o~blankAfter then do; if v==.nil then call fault "BAD_OPERAND","B in column 39 for a constant"; if v~constant\==.nil then call fault "BAD_OPERAND","B in column 39 for" o~name", which is a constant"; if v~kind=="N" then self~emit("CPYNV" v~text", 0;"); else self~emit("CPYBREP" v~text', " ";'); end
      self~place(no)
    end; end
    line=r~line
    if printer then do; self~emit("CPYNV .F."n".BEFORE," r~before";"); self~emit("CPYNV .F."n".AFTER," r~after";"); self~emit("CPYNV .F."n".SKB," r~skipBefore";"); self~emit("CPYNV .F."n".SKA," r~skipAfter";"); self~io(f,"PRINT")
      self~overflown(f)
    end
    else if new then do; self~io(f,"WRITE",.true); self~checked(f,.nil,"","11 12"); end
    else do; self~io(f,"UPDATE"); self~checked(f,.nil,"","11 12 13"); end
    self~place(skip)
  end
  line=was; return count
::method edited private                    /* a number through an edit code -> its characters, and how many they are */
  use arg v,code
  if code=="X" then do; z=self~image2(v); d=v~digits; y=self~fresh("C",d); self~emit("CPYBLA" y"(1:"d")," z";"); return .array~of(y"(1:"d")",d); end      /* the digits as they are stored: no zero goes, and the sign stays in the last one */
  pt=self~point; if pt~right(1)=="," then do; self~point=pt~left(pt~length-1)"."; e=self~edited(v,code); self~point=pt; if v~digits-v~decimals<=3 & v~decimals=0 | code=="Y" | code=="Z" then return e; r=self~fresh("C",e[2]); self~emit("XLATEWT" r"(1:"e[2]")," e[1]"," self~swapTable";"); return .array~of(r"(1:"e[2]")",e[2]); end      /* a point and a comma change places */
  float=("NOPQ"~pos(code)>0); k="1234ABCDJKLMYZ"~pos(code~translate("1234","NOPQ")); if k=0 then call fault "NOT_MODELLED","the edit code" code,"Modelled: 1 to 4, A to D, J to Q, X, Y and Z."
  if float then do                              /* the sign stands before the first digit that counts: one place more in front */
    e=self~edited(v,code~translate("1234","NOPQ")); w=e[2]; r=self~fresh("C",w+1); self~emit("CPYBLA" r'(1:1), " ";'); self~emit("CPYBLA" r"(2:"w")," e[1]";"); plus=self~fresh("@"); p=self~fresh("B")
    self~emit("CMPNV(B)" v~text", 0 / NLO("plus");"); self~emit("VERIFY" p"," r"(1:"w+1'), " ";'); self~emit("SUBN(S)" p", 1;"); self~emit("CPYBLA" r"("p':1), "-";'); self~place(plus); return .array~of(r"(1:"w+1")",w+1)
  end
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
  clip=(q>0 & d>q & self~point~left(1)=="0"); if clip then limit=limit-1      /* DECEDIT('0.'): the zero before the point stays */
  if limit>1 then do                           /* blanks up to the first digit that counts, and not beyond the decimal point or the last digit */
    p=self~fresh("B"); some=self~fresh("@"); none=self~fresh("@")
    self~emit("VERIFY" p"," r"(1:"w'), "0,";'); self~emit("CMPNV(B)" p", 0 / NEQ("some");"); self~emit("CPYNV" p"," limit";"); self~place(some); if clip then do; low=self~fresh("@"); self~emit("CMPNV(B)" p"," limit "/ NHI("low");"); self~emit("CPYNV" p"," limit";"); self~place(low); end; self~emit("SUBN(S)" p", 1;"); self~emit("CMPNV(B)" p", 1 / LO("none");"); self~emit("CPYBREP" r"(1:"p'), " ";'); self~place(none)
  end
  if s>0 then do; plus=self~fresh("@"); self~emit("CMPNV(B)" v~text", 0 / NLO("plus");"); self~emit("CPYBLA" r"("w+1":"s")," self~quoted(sign)";"); self~place(plus); end
  self~place(out); return .array~of(r"(1:"w+s")",w+s)

/* ---- LIKEDS: a structure, or a subfield, that is laid out like another structure ---- */
::method patternOf private                 /* the structure that LIKEDS names */
  use arg t,nm,proc=.nil
  t=t~strip~upper; g=self~named(t,proc); if g==.nil then call fault "UNDEFINED_LABEL","LIKEDS("t") for" nm":" t "is not defined","The pattern stands before the structure that is like it."
  if g~struct then return self~innerPattern(g); if g~type\=="D" then call fault "BAD_OPERAND","LIKEDS("t") for" nm":" t "is no data structure"
  if g~occurs>0 then call fault "NOT_MODELLED","LIKEDS("t") for" nm":" t "has occurrences"
  return g
::method innerPattern private              /* a structure inside of another one, as a template that stands alone */
  expose fields order
  use arg g
  n="@@ST."g~name~translate("_","."); if fields[n]\==.nil then return fields[n]
  subs=.array~new; do x over order; if x~owner==g~owner & x~name~left(g~name~length+1)==g~name"." then subs~append(x); end
  h=self~define(n,"D",g~length,0); h~prefix=n"."; h~root=g~root; h~template=.true; h~all=.false; h~occurs=0; cut=g~dims~items
  do x over subs; dims=.array~new; do d=cut+1 to x~dims~items; dims~append(x~dims[d]); end; y=self~placed(n||x~name~substr(g~name~length+1),x~type,x~length,x~decimals,h,x~from-g~from+1,dims)
    do w over .array~of("store","dt","fmt","unsigned","ind","varying","front","struct","root","sequence","wide","value"); .message~new(y,w"=","A",.array~of(x~send(w)))~send; end
  end
  return h
::method alike private                     /* the subfields of a pattern, once more: under another name, moved by so many places, inside of these arrays */
  expose order dsa
  use arg like,ds,prefix,shift,values,around
  subs=.array~new; do g over order; if g~owner==like then subs~append(g); end
  do g over subs
    nm=prefix||g~name~substr(like~prefix~length+1); own=.array~new; do d over g~dims; if d[2]\=="L" then own~append(d); end; dims=around~copy; dims~appendAll(own)
    f=self~placed(nm,g~type,g~length,g~decimals,ds,g~from+shift,dims); f~store=g~store; f~dt=g~dt; f~fmt=g~fmt; f~unsigned=g~unsigned; f~ind=g~ind; f~varying=g~varying; f~front=g~front; f~struct=g~struct; f~root=g~root; f~sequence=g~sequence; f~wide=g~wide; if f~wide & dims~items>0 then call fault "NOT_MODELLED","the UCS-2 subfield" nm "inside of an array"; if g~nul\=="" then if g~nul~left(6)=="@@NUL." then self~nullFor(f); else if g~nul~left(like~prefix~length)==like~prefix then f~nul=prefix||g~nul~substr(like~prefix~length+1); else f~nul=g~nul
    if f~struct & own~items>0 then dsa[nm]=own[own~items][1]
    if values & g~value\==.nil then f~value=g~value; else if ds~all then f~value=word("BLANK 0",1+(f~type=="N"))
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
/* ---- what a definition of ILE RPG says ---- */
::method renamed private
  expose fields
  use arg f,n
  if fields[n]\==.nil then call fault "LABEL_TWICE",n "is defined twice"; fields~remove(f~name); f~name=n; fields[n]=f
::method wordPlace private                 /* *STATUS and its family in the columns of the first place -> where they are in the status structure */
  expose fields
  use arg l,nm
  w=l~substr(26,12)~strip~upper~word(1); psds=(self~openPsds==1)
  select
    when w=="*STATUS" then p="11 15 S 0"; when w=="*PROC" & psds then p="1 10 A"; when w=="*ROUTINE" & psds then p="21 28 A"; when w=="*PARMS" & psds then p="37 39 S 0"; when w=="*FILE" & \psds then p="1 8 A"; when w=="*OPCODE" & \psds then p="16 21 A"; when w=="*ROUTINE" & \psds then p="22 29 A"; when w=="*RECORD" & \psds then p="38 45 A"
    otherwise call fault "NOT_MODELLED","the place" w "of" nm
  end
  parse var p a b t d; return l~overlay(a~right(7)b~right(7)t||d~right(2),26)
::attribute openPsds private
::method areaFor private                   /* DEFINE *DTAARA NAME FIELD */
  use arg c
  f=self~fieldOf(c~result); if f==.nil then call fault "UNDEFINED_LABEL","DEFINE *DTAARA:" c~result "is not defined"; n=c~two; if n=="" then n=c~result; self~dataArea(f,word("'"n"' *LDA",1+(n=="*LDA")))
::method usedBy private                    /* the fields of a record of a display file that a program gets (*INPUT, when nothing is said), gives, or both */
  use arg fields,only,ds,id
  if only=="" then only="*INPUT"; if ds~length=0 then do; ds~recordOf=id; ds~recordPart=only; end; if only=="*ALL" then return fields; a=.array~new; do x over fields; if pos(x~usage,word("IB OB",1+(only=="*OUTPUT"))||"H")>0 then a~append(x); end; return a
::method typeOf private                    /* a field of DDS -> what a definition of RPG says */
  use arg x
  c=.directory~new; c["type"]=word("N C",1+(x~type=="A" | x~type=="H")); c["length"]=x~digits; c["decimals"]=x~decimals; c["dt"]=x~dt; c["fmt"]="*ISO"; c["unsigned"]=.false; c["varying"]=x~varying; if x~varying then if x~hasMethod("FRONT") then if x~front\==0 then c["ahead"]=x~front; c["ind"]=0; c["wide"]=x~hasMethod("WIDE"); if c["wide"] then c["wide"]=x~wide; c["store"]=""; if c["type"]=="N" then c["store"]=word("S P B",pos(x~type,"SPB")); if c["type"]=="N" & pos(x~type,"SPB")=0 then c["store"]="S"; if self~whole4==1 & c["store"]=="B" & x~decimals=0 then do; c["store"]="I"; c["length"]=word("5 10 20",1+(x~digits>4)+(x~digits>9)); end; return c
::attribute whole4 private                  /* EXTBININT: a binary field of a file without decimal positions is an integer */
::method fileField private                 /* a field of a file becomes a field of the program */
  use arg x
  g=self~fieldOf(x~name); new=(g==.nil); if self~whole4==1 & x~type=="B" & x~decimals=0 then do; c=self~typeOf(x); if g==.nil then self~dressed(self~define(x~name,"N",c["length"],0),c); if x~nul>0 then self~nullFor(self~fieldOf(x~name)); return; end; if new then g=self~define(x~name,word("C N",1+(x~type\=="A")),x~digits,x~decimals); else if (g~dt\==x~dt | g~varying\==x~varying) & g~owner==.nil then call fault "LABEL_TWICE",x~name "is defined twice, and not in the same way"; else if g~owner==.nil then self~define(x~name,word("C N",1+(x~type\=="A")),x~digits,x~decimals)
  if new & (x~dt\=="" | x~varying | x~wide) then self~dressed(g,self~typeOf(x)); if x~nul>0 then self~nullFor(g)
/* ---- null-capable fields (ALWNULL(*USRCTL)): the indicator is a field of its own, whose name is in RpgField~nul.  Only input, output and %NULLIND look at it ---- */
::attribute nullRule private               /* ALWNULL: *NO *INPUTONLY *USRCTL */
::attribute nullWanted private             /* NULLIND keywords that wait for the end of their definition */
::method nullFor private                   /* this field gets an indicator */
  use arg g
  if self~nullRule\=="*USRCTL" | g~nul\=="" then return; if g~dims~items>1 | g~dims~items=1 & g~elements=0 then return; if g~owner\==.nil then if g~owner~dim>0 | g~owner~occurs>0 then return      /* not inside of an array of structures */
  n="@@NUL."g~name; g~nul=n; if g~owner\==.nil then if g~owner~template then return; h=self~define(n,"C",1,0,g~elements); h~ind=.true; if g~elements=0 then h~value="'0'"; h~store=""; fr=g~frame; if g~owner\==.nil then fr=g~owner~frame; if fr\=="" then do; h~frame=fr; self~nullLocals~append(h); end
::attribute nullLocals private
::method nullsLater private                /* a definition that begins ends the one before, with its subfields.  What names an indicator that is not there yet waits on */
  use arg l,proc
  if l~substr(24,2)~strip=="" then return; now=.array~new; wait=.array~new
  do x over self~nullWanted; o=x[2]~strip~upper; if o\=="" then if self~fieldOf(x[3]||o)==.nil & self~fieldOf(o)==.nil then do; wait~append(x); iterate; end; now~append(x); end
  self~nullWanted=now; self~nullsSettle(proc); self~nullWanted=wait
::method nullsSettle private               /* NULLIND{(name)}: of the field, or a field of its own; of a structure: for each subfield the one with the same name in the other structure */
  expose order
  use arg proc
  todo=self~nullWanted; self~nullWanted=.array~new
  do w over todo
    g=self~fieldOf(w[1]); if g==.nil then iterate; o=w[2]~strip~upper
    if self~nullRule\=="*USRCTL" then call fault "BAD_OPERAND","NULLIND for" w[1] "without ALWNULL(*USRCTL)","IBM: this keyword is allowed only with ALWNULL(*USRCTL)."
    if g~type=="D" then do
      if g~recordOf=="" then call fault "BAD_OPERAND","NULLIND for the data structure" w[1]", which no file describes"; if o=="" then call fault "BAD_OPERAND","NULLIND for the data structure" w[1] "without the structure of its indicators"
      d=self~fieldOf(w[3]||o); if d==.nil then d=self~fieldOf(o); if d==.nil then call fault "UNDEFINED_LABEL","NULLIND("o") is not defined"; if d~recordPart\=="*NULL" then call fault "BAD_OPERAND","NULLIND("o"), which is no structure of indicators","IBM: EXTNAME or LIKEREC with *NULL."
      do h over order~copy; if h~owner==g then do; x=self~fieldOf(d~prefix||h~name~substr(g~prefix~length+1)); if x\==.nil then h~nul=x~name; end; end; iterate
    end
    if o=="" then do; self~nullFor(g); if g~nul=="" then call fault "NOT_MODELLED","NULLIND for" w[1]", which is inside of an array of structures"; iterate; end
    d=self~fieldOf(w[3]||o); if d==.nil then d=self~fieldOf(o); if d==.nil then call fault "UNDEFINED_LABEL","NULLIND("o") for" w[1] "is not defined"; if \d~ind | d~elements\=g~elements then call fault "BAD_OPERAND","NULLIND("o") for" w[1]", which is no indicator"copies(", or has not as many elements",g~elements>0); g~nul=d~name
  end
  if proc\==.nil then do h over self~nullLocals; proc~locals~append(h); end; self~nullLocals=.array~new
::method carry private                     /* a field of a record and the field of the program: into the record, or out of it */
  use arg x,name,at,out
  op=word("CPYBLA CPYNV",1+(x~type\=="A")); parse value at with a "." r "." n "." j
  if out then self~emit(op at"," name";"); else self~emit(op name"," at";")
  if x~varying then if out then self~emit("CPYNV ."||word("IV OV",1+(r=="O"))"."n"."j", .V."name";"); else self~emit("CPYNV .V."name", ."||word("IV OV",1+(r=="O"))"."n"."j";")
::method nullsOf private                   /* each null-capable field of a record: its indicator, its byte, and how its storage in the record is named */
  expose order
  use arg f,ds,new
  a=.array~new; j=0; do x over f~fields; j=j+1; if x~nul=0 then iterate; g=.nil
    if ds==.nil then g=self~fieldOf(x~name); else do h over order; if h~owner==ds then if h~from-h~ahead=x~from then do; g=h; leave; end; end
    i=""; if g\==.nil then if g~nul\=="" then i=g~nul; a~append(.array~of(x,i,word(".R. .W.",1+new)||f~name"("||f~length+x~nul":1)",word(".I. .O.",1+new)||f~name"."j))
  end; return a
::method nullName private                  /* the field that is the indicator of this one */
  use arg w
  if self~nullRule\=="*USRCTL" then call fault "BAD_OPERAND","%NULLIND without ALWNULL(*USRCTL)","IBM: this built-in function can only be used with ALWNULL(*USRCTL)."
  g=self~fieldOf(w); if g==.nil then call fault "UNDEFINED_LABEL","%NULLIND:" w "is not defined"; if g~nul=="" then call fault word("BAD_OPERAND NOT_MODELLED",1+(g~type=="D")),"%NULLIND("w"), which is not null-capable","A field is null-capable when its file says ALWNULL, or with the keyword NULLIND."; return g~nul
::method nullsIn private                   /* after a record was read */
  use arg f,ds=.nil
  if f~nulls=0 | self~nullRule\=="*USRCTL" then return; do y over self~nullsOf(f,ds,.false); if y[2]\=="" then self~emit("CPYBLA" y[2]"," y[3]";"); end
::method nullsOut private                  /* before a record is written: a null field has the value that the data base gives to nothing */
  use arg f,new,only=.nil,ds=.nil
  if f~nulls=0 then return
  do y over self~nullsOf(f,ds,new); x=y[1]
    if only\==.nil then do; hit=.false; do w over only; if w~strip~upper==x~name then hit=.true; end; if \hit then iterate; end
    if y[2]=="" then do; self~emit("CPYBLA" y[3]', "0";'); iterate; end
    self~emit("CPYBLA" y[3]"," y[2]";"); no=self~fresh("@"); self~emit("CMPBLA(B)" y[3]', "1" / NEQ('no");"); self~nothingIn(x,y[4]); self~place(no)
  end
::method nothingIn private                 /* blanks, zero, or 0001-01-01 */
  use arg x,at
  if x~type\=="A" then do; self~emit("CPYNV" at", 0;"); return; end; if x~dt\=="" then do; self~emit("CPYBLA" at', "'.RpgTranslator~noDate(x~dt)'";'); return; end
  if x~wide then self~emit("CPYBLA" at", X'"copies("0020",x~digits/2)"';"); else self~emit("CPYBREP" at', " ";'); if x~varying then do; parse var at "." r "." rest; self~emit("CPYNV ."||word("IV OV",1+(r=="O"))"."rest", 0;"); end
::method recordInto private                /* EXTNAME('FILE' {: format}) or LIKEREC(format): the fields of a record become subfields */
  expose members formats order free
  use arg ds,qualifier,k
  ext=k["EXTNAME"]; parse upper value word("- -",1) with .; list=.nil; only=""
  if ext\==.nil then do
    a=ext~upper~space(0)~makearray(":"); n=a[1]~strip("B","'"); if n~pos("/")>0 then parse var n . "/" n; do i=2 to a~items; if a[i]~left(1)=="*" then only=a[i]; end; d=.nil; if members\==.nil then d=members[n]; if d==.nil then call fault "UNDEFINED_LABEL","the file" n "of EXTNAME is not here","Put its DDS into this source file, after /* CRTPF:" n "*/."
    if d~isA(.DdsDisplay) then do; if a~items<2 then call fault "NOT_MODELLED","EXTNAME of the display file" n "without a record format"; do x over d~formats; if x~name==a[2]~strip("B","'") then list=self~usedBy(x~fields,only,ds,n"("||x~name")"); end; only="*ALL"; ext=.nil; end; else list=d~fields; keys=.nil; if \d~isA(.DdsDisplay) then keys=d~keys
  end
  else do
    a=k["LIKEREC"]~upper~space(0)~makearray(":"); f=formats[a[1]]; if f==.nil then call fault "UNDEFINED_LABEL","LIKEREC("a[1]") names no record format of a file of this program"; if a~items>1 then only=a[2]; keys=f~keys
    if f~printed\==.nil then do; x=f~printed~format(a[1]~substr(a[1]~pos(".")+1)); list=.array~new; do y over x~fields; if y~name\=="" then list~append(y); end; if only\=="" & only\=="*OUTPUT" & only\=="*ALL" then call fault "BAD_OPERAND",only "of a printer record"; only="*ALL"; if ds~length=0 then ds~recordOf=f~described"("||x~name")"; end
    else if f~screens\==.nil then do; do x over f~screens~formats; if x~name==a[1] then list=self~usedBy(x~fields,only,ds,f~described"("||x~name")"); end; if only\=="*KEY" then only="*ALL"; end; else do; list=f~fields; ext=f~described; end
  end
  if list==.nil then call fault "UNDEFINED_LABEL","there is no such record format"; if wordpos(only,"*ALL *INPUT *OUTPUT *KEY *NULL")=0 & only\=="" then call fault "BAD_OPERAND",only "as a part of a record"
  if ext\==.nil & ds~length=0 then if only\=="*KEY" & only\=="*NULL" then ds~recordOf=word(n ext,1+(k["EXTNAME"]==.nil)); if only=="*NULL" then ds~recordPart="*NULL"
  pre=""; cut=0; if k["PREFIX"]\==.nil then do; parse value k["PREFIX"]~upper~space(0) with pre ":" cut; pre=pre~strip("B","'"); if cut=="" then cut=0; end; at=1
  do x over list
    if only=="*KEY" then do; hit=.false; if keys\==.nil then do y over keys; if y~name==x~name then hit=.true; end; if \hit then iterate; end
    c=self~typeOf(x); if only=="*NULL" then do; c["type"]="C"; c["length"]=1; c["decimals"]=0; c["dt"]=""; c["varying"]=.false; c["wide"]=.false; c["store"]=""; c["ind"]=1; end
    nm=x~name; if k["ALIAS"]\==.nil then if x~hasMethod("ALIAS") then if x~alias\=="" then do; nm=x~alias; if nm~length>14 then if free\==.nil then nm=free~shortName(nm)~upper; else call fault "NOT_MODELLED","the alias" nm "in a source of fixed form"; end
    g=self~placed(qualifier||pre||nm~substr(cut+1),c["type"],c["length"],word(c["decimals"] 0,1),ds,at+2*c["varying"],self~outward(ds,.array~new)); self~dressed(g,c); if ds~all then g~value=word("BLANK 0",1+(c["type"]=="N")); at=at+g~native; if x~hasMethod("NUL") then if x~nul>0 & only\=="*NULL" then self~nullFor(g)
  end
  ds~length=max(ds~length,at-1)
::attribute psds private
::method basedOn private                   /* BASED(pointer): the pointer is defined here when nothing else defines it */
  use arg f,p,proc
  p=p~strip~upper; if p~left(6)=="%ADDR(" | p=="" then call fault "NOT_MODELLED","BASED("p") for" f~name; g=self~named(p,proc); if g==.nil then do; g=self~define(p,"P",16,0); g~store="P*"; end; if proc\==.nil then if g~name~pos("..")=0 then self~basedLater~append(.array~of(f,p,proc~name)); if g~type\=="P" then f~based=p; else f~based=g~name
  if g~type\=="P" then call fault "BAD_OPERAND","BASED("p") for" f~name":" p "is no pointer"
::method dataArea private
  use arg f,n
  n=n~strip~upper; if n=="" then n="'"f~name"'"; if n=="*LDA" then do; f~area="*LDA"; return; end; if n~left(1)\=="'" then call fault "NOT_MODELLED","DTAARA("n") for" f~name,"Modelled: DTAARA('NAME') and DTAARA(*LDA)."
  n=n~strip("B","'"); if n~pos("/")>0 then parse var n . "/" n; if n=="" | n~length>10 then call fault "BAD_OPERAND","DTAARA('"n"')"; if f~varying | f~type=="N" & (pos(f~store,"PS")=0 | f~length>24 | f~decimals>9) then call fault "NOT_MODELLED","the data area" n "with a varying length, or as a number that is not packed or zoned with up to 24 digits"; f~area=n
::method control private                   /* a keyword of the control specification: what it changes is done, what changes nothing here is taken, and the rest is refused */
  use arg w,v
  u=v~upper~space(0)
  if w=="ACTGRP" then self~ownGroup=(u\=="*CALLER")
  if wordpos(w,"DFTACTGRP ACTGRP OPTION COPYRIGHT INDENT AUT BNDDIR COPYNEST DFTNAME ENBPFRCOL FORMSALIGN GENLVL LANGID OPENOPT OPTIMIZE PGMINFO PRFDTA REQPREXP STGMDL TEXT THREAD USRPRF ALLOC DCLOPT")>0 then return
  select case w
    when "DATEDIT" then do; parse var u f +4 s; if wordpos(f,"*MDY *DMY *YMD")=0 | s~length>1 then call fault "BAD_OPERAND","DATEDIT("v")"; self~dateOrder=f~substr(2); return; end
    when "CURSYM" then do; if v~length\=3 | v~left(1)\=="'" then call fault "BAD_OPERAND","CURSYM("v")"; self~currency=v~substr(2,1); return; end
    when "DECEDIT" then do; if wordpos(u,"'.' ',' '0.' '0,'")>0 then do; self~point=u~strip("B","'"); return; end; if u=="*JOBRUN" then call fault "NOT_MODELLED","DECEDIT(*JOBRUN), the decimal format of the job"; end
    when "INTPREC" then if wordpos(u,"10 20")>0 then do; self~longIntegers=(u=="20"); return; end
    when "DECPREC" then if wordpos(u,"30 31 63")>0 then do; self~showing=u; return; end
    when "ALTSEQ" then if u=="*NONE" then return
    when "SRTSEQ" then if u=="*HEX" then return
    when "FTRANS" then if u=="*NONE" then return
    when "EXTBININT" then do; self~whole4=(u=="*YES" | u==""); return; end
    when "FLTDIV" then if u=="*NO" then return
    when "ALWNULL" then do; if wordpos(u,"*NO *INPUTONLY *USRCTL *YES")=0 then call fault "BAD_OPERAND","ALWNULL("v")"; self~nullRule=word(u "*INPUTONLY",1+(u=="*YES")); return; end
    when "TRUNCNBR" then if u=="*YES" then return
    when "FIXNBR" then if u=="*NOZONED" | u=="*NOINPUTPACKED" | u=="*NOZONED:*NOINPUTPACKED" then return
    when "EXPROPTS" then do; do x over u~space(0)~makearray(":"); select; when x=="*MAXDIGITS" then nop; when x=="*RESDECPOS" then self~precisely=1; when x=="*ALWBLANKNUM" then self~blankIsZero=.true; when x=="*USEDECEDIT" then self~parted=.true; otherwise call fault "NOT_MODELLED","EXPROPTS("||x")","Modelled: *MAXDIGITS *RESDECPOS *ALWBLANKNUM *USEDECEDIT."; end; end; return; end
    when "ASSERT" then do; if wordpos(u,"*EXCP *WARN *NONE")=0 then call fault "NOT_MODELLED","ASSERT("u")","Modelled: *EXCP *WARN *NONE."; self~asserts=u; return; end
    when "CCSID" then if wordpos(u,"*CHAR:*JOBRUN *CHAR:*HEX *NOEXACT")>0 then return
    when "CHARCOUNT" then if u=="*STDCHARSIZE" then return
    when "CVTOPT" then return
    when "VALIDATE" then nop
    otherwise nop
  end
  call fault "NOT_MODELLED","the keyword" w||copies("("v")",v\=="") "of the control specification"
::attribute dateOrder private
::attribute currency private
::attribute precisely private
::method constantFor private               /* the value of a named constant, %ELEM(array) or %SIZE(field) where a literal can stand */
  use arg v,proc,complete=.true
  t=v~strip; u=t~upper; if u=="" | u~left(1)=="'" | u~datatype("N") | u~left(1)=="*" then return v
  if u~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$.%()+-*: ")>0 then return v
  x=""; i=1; do while i<=u~length            /* names and functions become numbers, and then it is calculated */
    c=u~subchar(i); j=u~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$.%","N",i); if j=0 then j=u~length+1
    if j=i then do; x=x||c; i=i+1; iterate; end
    w=u~substr(i,j-i); i=j; if w~datatype("N") then do; x=x||w; iterate; end
    if w~left(1)=="%" then do
      if wordpos(w,"%SIZE %LEN %ELEM")=0 | u~substr(i,1)\=="(" then return v; e=u~pos(")",i); if e=0 then return v; parse value u~substr(i+1,e-i-1)~space(0) with n ":" how; i=e+1; g=self~named(n,proc); if g==.nil then return v
      if g~type=="K" then do; if w\=="%LEN" & w\=="%SIZE" then return v; n=g~value; if n~left(1)\=="'" then return v; x=x||n~substr(2,n~length-2)~changestr("''","'")~length; iterate; end
      if g~type=="D" & \complete then return v; if how\=="" & how\==word("*ALL *MAX -",wordpos(w,"%SIZE %LEN %ELEM")) then return v; many=max(1,g~dim,g~elements)
      select case w; when "%ELEM" then do; if max(g~dim,g~elements)=0 then return v; z=many; end; when "%LEN" then do; z=g~length; if g~wide then z=z%2; end; otherwise z=g~native; if g~type=="D" then do; self~layoutKnown(g); z=g~length; end; if g~dt=="D" then z=self~dateSize(g); if how=="*ALL" then z=z*many; end; x=x||z; iterate
    end
    g=self~named(w,proc); if g==.nil then return v; if g~type\=="K" then return v; if u=w then do; z=self~constantFor(g~value,proc,complete); return z; end; z=self~constantFor(g~value,proc,complete); if \z~datatype("N") then return v; x=x||"("z")"
  end
  if x~verify("0123456789.+-*() ")>0 then return v; signal on syntax name asItIs; interpret "x =" x; if \x~datatype("N") then return v; return x
asItIs: return v
::method named private
  expose fields
  use arg n,proc
  if proc\==.nil then if fields[proc~name".."n]\==.nil then return fields[proc~name".."n]; return fields[n]
::method likeOf private
  use arg n,proc,qualifier,dt
  n=n~strip~upper; if n~pos(":")>0 then n=n~left(n~pos(":")-1)~strip; if self~unusable[n]\==.nil then call fault "NOT_MODELLED","LIKE("n"), which has" self~unusable[n],"A field of this machine has up to 16773104 characters, in the CCSID of the job."; if n~left(3)=="*IN" then return self~constantLike; p=n~pos("("); if p>0 then n=n~left(p-1)
  g=self~named(n,proc); if g==.nil & dt=="" & qualifier\=="" then g=self~fieldOf(qualifier||n); if g==.nil then return .nil; if g~type=="K" then call fault "BAD_OPERAND","LIKE("n"), which is a constant"; return g
::method constantLike private
  f=.RpgField~new; f~name="*IN"; f~type="C"; f~length=1; f~decimals=0; f~elements=0; return f
::method typeAs private                     /* a definition as type, length and decimal positions; +n and -n change the length */
  use arg g,to,nm
  n=g~length; if g~wide then n=n/2; change=to~strip; if change\=="" then do; if pos(change~left(1),"+-")=0 then call fault "BAD_OPERAND","LIKE for" nm "with the length" change,"A change of the length has a sign: +5."; n=n+change~space(0); end
  if g~type=="D" | g~type=="C" then do; if g~date then return word("D T Z",pos(g~dt,"DTS")) "- -"; return word("A C",1+g~wide) n "-" copies("V",g~varying); end
  select case g~store; when "W","I" then return word("I U",1+g~unsigned) n 0; when "F" then return "F" n "-"; otherwise return g~store n g~decimals; end
::method described private                  /* type, length and keywords -> a directory */
  expose forms
  use arg nm,ty,to,q,k,usual
  a=.directory~new; a["decimals"]=0; a["store"]=""; a["dt"]=""; a["fmt"]="*ISO"; a["unsigned"]=.false; a["varying"]=(k["VARYING"]\==.nil); a["type"]="N"; a["ind"]=(ty=="N")
  select case ty
    when "D","T","Z" then do
      t=word("D T S",pos(ty,"DTZ")); a["type"]="C"; a["dt"]=t; a["length"]=word("10 8 26",pos(ty,"DTZ")); f=forms[t]; if k["FMT"]\==.nil then f=k["FMT"]; w=word("DATFMT TIMFMT",1+(t=="T")); if k[w]\==.nil then f=k[w]~strip~upper
      if .RpgRuntime~form(t,f)==.nil then call fault "BAD_OPERAND",w"("f") for" nm; a["fmt"]=f; a["bytes"]=a["length"]
      if to\=="" & to\=="-" then if t=="S" & to\==26 & to\==6 then call fault "NOT_MODELLED","the timestamp" nm "with" to "fractional digits"
      if k["VARYING"]\==.nil then call fault "BAD_OPERAND","VARYING for" nm", which is no characters"; return a
    end
    when "I","U" then do
      if q\==0 & q\=="" then call fault "BAD_OPERAND",nm "is an integer and has" q "decimal positions"; if wordpos(to,"3 5 10 20")=0 then call fault "BAD_OPERAND","the integer" nm "of" to "digits","3, 5, 10 or 20 digits: 1, 2, 4 or 8 bytes."
      a["length"]=to; a["unsigned"]=(ty=="U"); a["store"]=word("W I I W",wordpos(to,"3 5 10 20")); a["bytes"]=word("1 2 4 8",wordpos(to,"3 5 10 20")); return a
    end
    when "C" then do                               /* UCS-2: two bytes for a character */
      n=self~numberIn(to,"the length of" nm,1,16383); a["type"]="C"; a["wide"]=1; a["length"]=2*n; a["bytes"]=2*n+2*a["varying"]; if k["DIM"]\==.nil then call fault "NOT_MODELLED","the array" nm "of UCS-2 characters"; if k["CCSID"]\==.nil then if wordpos(k["CCSID"]~strip,"13488 1200")=0 then call fault "NOT_MODELLED","CCSID("k["CCSID"]") for" nm; if q\=="" & q\=="-" then call fault "BAD_OPERAND",nm "is UCS-2 and has decimal positions"; return a
    end
    when "*" then do; a["type"]="P"; a["length"]=16; a["store"]="P*"; a["bytes"]=16; return a; end
    when "F" then do; if to\=4 & to\=8 then call fault "BAD_OPERAND","floating point" nm "of" to "bytes"; a["length"]=to; a["store"]="F"; a["bytes"]=to; return a; end
    otherwise nop
  end
  if ty=="N" & to=="" then to=1; x=self~kind4(nm,ty,q,usual); a["type"]=x[1]; a["store"]=x[2]; big=(k["BASED"]\==.nil & x[1]=="C" & to~datatype("W")); if big then big=(.false); if big then do; to=16773104; self~bigFields~put(nm); end      /* based and longer than a string of the machine: in reach of %SUBST only */
  n=self~numberIn(to,"the length of" nm,1,word("63 16773104",1+(x[1]=="C"))); a["length"]=n; if x[1]=="C" then a["store"]=""
  if x[1]=="N" then do; a["decimals"]=word(q 0,1); if a["decimals"]>n then call fault "BAD_OPERAND",nm "has" n "digits and" q "decimal positions"; end
  if ty=="N" & n\=1 then call fault "BAD_OPERAND","the indicator" nm "of" n "characters"
  if a["varying"] & x[1]\=="C" then call fault "BAD_OPERAND","VARYING for" nm", which is not characters"
  if a["varying"] then if a["ahead"]==.nil then a["ahead"]=self~aheadOf(nm,n,k["VARYING"]); b=n; if a["varying"] then b=n+a["ahead"]; if x[2]=="P" then b=n%2+1; if x[2]=="B" then b=2+2*(n>4); a["bytes"]=b; return a
::method dressed private                    /* the rest of a description to a field */
  use arg f,a
  if a["store"]=="B" & f~decimals>0 then call fault "NOT_MODELLED","the binary field" f~name "with decimal positions","Packed and zoned numbers have them here."
  f~store=a["store"]; f~varying=a["varying"]; if a["ahead"]\==.nil then f~front=a["ahead"]; f~dt=a["dt"]; f~fmt=a["fmt"]; f~unsigned=a["unsigned"]; f~ind=(a["ind"]==1); f~wide=(a["wide"]==1); if f~wide & f~dims~items>0 then call fault "NOT_MODELLED","the UCS-2 subfield" f~name "inside of an array"; if f~ind & f~owner==.nil & f~elements=0 then f~value="'0'"; if f~date then f~value="'".RpgTranslator~noDate(f~dt)"'"; return f
::method made private                       /* a field, or a structure like another one, outside of any structure */
  use arg nm,make,e
  if make[1]=="FIELD" then return self~dressed(self~define(nm,make[2]["type"],make[2]["length"],make[2]["decimals"],e),make[2])
  like=make[2]; f=self~define(nm,"D",like~length,0); f~dim=e; f~prefix=nm"."; f~root=like~root; if e>0 then self~dimmedName(nm,e); self~alike(like,f,nm".",0,.false,self~outward(f,.array~new)); return f
::method dimmedName private
  expose dsa
  use arg n,e
  dsa[n]=e
::method outward private                    /* the arrays around a subfield, with the one of the structure itself in front */
  use arg ds,dims
  a=.array~new; if ds~dim>0 then a~append(.array~of(ds~dim,"L")); a~appendAll(dims); return a
::method placed private                     /* a subfield at its place, with the arrays around it */
  use arg nm,type,length,decimals,ds,at,dims
  e=0; if dims~items>0 then e=dims[dims~items][1]; g=self~define(nm,type,length,decimals,e); g~owner=ds; g~from=at; g~dims=dims
  return g
::method behind private                     /* the places behind what lies over a field already */
  expose order
  use arg ds,over
  a=.array~new; do g over order; if g~owner==ds then if g~partner==over then do; m=max(1,g~elements); if over~isA(.RpgField) then if over~type\=="D" & over~elements=g~elements then m=1; a~append(g~from-g~ahead+g~native*m); end; end; return a
::method optionsOf private
  use arg t,nm
  s=.set~new; if t==.nil then return s
  do w over t~upper~space(0)~makearray(":"); if wordpos(w,"*NOPASS *OMIT *TRIM *RIGHTADJ *VARSIZE *STRING *EXACT *CONVERT")=0 then call fault "NOT_MODELLED","OPTIONS("w") for" nm; s~put(w); end; return s
::method firstValue private                 /* INZ(...) */
  use arg f,v
  v=v~strip; u=v~upper; nm=f~name
  if f~wide then do; if u=="" then return; if u~left(6)=="%UCS2(" & v~right(1)==")" then v=v~substr(7,v~length-7)~strip; if u~left(2)=="U'" & v~right(1)=="'" then v=self~wideLiteral(v); if wordpos(u,"*BLANK *BLANKS")>0 then v="' '"; if v~left(1)\=="'" | v~right(1)\=="'" then call fault "NOT_MODELLED","INZ("v") for the UCS-2 field" nm,"Modelled: a literal, %UCS2 of one, U'....', and *BLANKS."; f~value=v; return; end
  if f~date then do
    if v=="" then return; if u=="*SYS" | u=="*JOB" then do; if u=="*JOB" then call fault "NOT_MODELLED","INZ(*JOB) for" nm; if f~owner\==.nil | f~elements>0 then call fault "NOT_MODELLED","INZ(*SYS) for" nm", which does not stand alone"; f~sys=1; return; end
    if u=="*HIVAL" | u=="*LOVAL" then do; f~value="'".RpgTranslator~noDate(f~dt)"'"; if u=="*HIVAL" then f~value=word("'9999-12-31' '24.00.00' '9999-12-31-24.00.00.000000'",pos(f~dt,"DTS")); return; end
    c=word("D T Z",pos(f~dt,"DTS")); if u~left(2)\==c"'" | u~right(1)\=="'" then call fault "BAD_OPERAND","INZ("v") for" nm,"INZ("c"'...'), INZ(*SYS), or INZ alone."; f~value="'"self~timeLiteral(f~dt,u~substr(3,u~length-3))"'"; return
  end
  if u=="*USER" then do; if f~type=="N" | f~length<10 & \f~varying then call fault "BAD_OPERAND","INZ(*USER) for" nm", which has fewer than 10 characters"; f~value="'QPGMR'"; return; end      /* this machine has one user: QPGMR */
  if u~left(6)=="*ALLX'" & u~right(1)=="'" & f~type=="C" then do      /* the bytes again and again */
    h=u~substr(7,u~length-7); if h=="" | h~length//2=1 | h~verify("0123456789ABCDEF")>0 then call fault "BAD_OPERAND","INZ("v") for" nm,"An even number of the digits 0 to 9 and A to F stands between the apostrophes."; if f~varying then call fault "NOT_MODELLED","INZ("v") for" nm "of varying length"
    f~value="X'"||h~copies(2*f~length%h~length+1)~left(2*f~length)"'"; return
  end
  number=(f~type=="N"); if v=="" then do; f~value=word("BLANK 0",1+number); if f~owner==.nil then f~value=word("'_' 0",1+number)~translate(" ","_"); return; end
  if wordpos(u,"*BLANKS *BLANK")>0 then do; if number then call fault "BAD_OPERAND","INZ(*BLANKS) for the number" nm; v="' '"; end
  if wordpos(u,"*ZEROS *ZERO")>0 then do; if number then v=0; else v="'"copies("0",f~length)"'"; end
  if wordpos(u,"*ON *OFF")>0 then do; if number | f~length\=1 then call fault "BAD_OPERAND","INZ("u") for" nm", which is no indicator"; v="'"||(u=="*ON")"'"; end
  if wordpos(u,"*HIVAL *LOVAL")>0 then do
    if \number then v="X'"copies(word("FF 00",1+(u=="*LOVAL")),f~length)"'"; else if pos(f~store,"IW")>0 then do; if u=="*HIVAL" then v=f~highest; else v=f~lowest; end
    else if f~store=="F" then call fault "NOT_MODELLED","INZ("u") for floating point"; else do; v=copies("9",f~length); if f~decimals>0 then v=v~left(f~length-f~decimals)"."v~right(f~decimals); if u=="*LOVAL" then v="-"v; end
  end
  if u~left(5)=="*ALL'" then do; x=v~substr(6,v~length-6); if x=="" then call fault "BAD_OPERAND","INZ("v")"; x=x~copies(f~length%x~length+1)~left(f~length); v="'"||x"'"; if number then v=x; end
  if number & v~left(1)=="'" then call fault "BAD_OPERAND",nm "is a number, and its first value is" v
  if number & \v~datatype("N") then if (u~left(6)=="%SIZE(" | u~left(6)=="%ELEM(") & u~right(1)==")" & u~verify("%ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$.()")=0 then do; f~value=u; return; end
  if number & \v~datatype("N") then call fault "NOT_MODELLED","INZ("v") for" nm,"Modelled: a literal, a named constant, and the figurative constants."
  f~value=v; if u~left(1)=="'" & u~length<=2 then f~value="' '"
::method timeLiteral private                /* of D'..', T'..' or Z'..' */
  expose forms
  use arg dt,t
  f="*ISO"; if dt\=="S" & symbol("forms")=="VAR" then if forms[dt]\==.nil then f=forms[dt]      /* IBM: a literal is written in the form of DATFMT or TIMFMT of the control specification */
  if dt=="D" & f=="*ISO" then return self~dateLiteral(t); x=.RpgRuntime~read(dt,.RpgRuntime~form(dt,f),t); if dt=="D" & x=="" then call fault "BAD_OPERAND","D'"t"' is no date in the form" f,"IBM: a date literal is written in the form of DATFMT in the control specification."; if x=="" then call fault "BAD_OPERAND",word("T Z",1+(dt=="S"))"'"t"' is no" word("time timestamp",1+(dt=="S")); return x
::method specs4 private                    /* the columns of ILE RPG: H, D and C; what a specification means is the same as in RPG III from there on */
  expose line data waiting four lastOut procs nomain dsa forms
  use arg lines,first
  ops=.array~new; n=first-1; raw=.false; conditions=.nil; level=""; waiting=.array~new; ds=.nil; free=1; last=.nil; cur=.nil; qualifier=""; proc=.nil; sealed=.false; dimmed=0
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
    if l~length>80 & l~length<=100 & \long then l=l~left(80)~strip("T")      /* IBM: columns 81 to 100 are for a comment */
    if l~length>80 & \long then call fault "BAD_DIRECTIVE","this line has" l~length "characters; a record of the source has 80"
    t=l~substr(6,1)~upper
    if l~substr(7,1)=="/" then do; w=l~substr(8)~word(1)~upper; if wordpos(w,"TITLE EJECT SPACE")>0 then iterate; call fault "NOT_MODELLED","the compiler directive /"w,"Modelled: /FREE and /END-FREE, /TITLE, /EJECT, /SPACE. Copy members and conditions are not."; end
    select case t
      when "H" then do w over self~keywords(l~substr(7)); if w[1]=="DATFMT" | w[1]=="TIMFMT" then do; d=word("D T",1+(w[1]=="TIMFMT")); if .RpgRuntime~form(d,w[2]~strip)==.nil then call fault "BAD_OPERAND",w[1]"("w[2]~strip") of the control specification"; forms[d]=w[2]~strip~upper; iterate; end; if w[1]=="MAIN" then do; self~mainProcedure=w[2]~strip~upper; mainLine=n; iterate; end; if w[1]=="DEBUG" then do; u=w[2]~upper; if u=="" | u~pos("*YES")>0 | u~pos("*DUMP")>0 then self~debugging=1; iterate; end; if w[1]=="NOMAIN" then do; if w[2]\=="" then call fault "BAD_OPERAND","NOMAIN takes no value"; nomain=n; iterate; end; self~control(w[1],w[2]~strip); end
      when "D" then do
        if self~nullLocals~items+self~nullWanted~items>0 then self~nullsLater(l,proc); if l~substr(7,15)~strip~right(3)=="..." then call fault "NOT_MODELLED","a name that goes on in the next line"
        nm=l~substr(7,15)~strip~upper; dt=l~substr(24,2)~strip~upper; from=l~substr(26,7)~strip; if l~substr(26,1)=="*" then l=self~wordPlace(l,nm); from=l~substr(26,7)~strip; to=l~substr(33,7)~strip; ty=l~substr(40,1)~upper; q=l~substr(41,2)~strip; kw=.array~new; if dt\=="C" | l~substr(44)~strip~upper~left(6)=="CONST(" then kw=self~keywords(l~substr(44))
        if l~substr(22,1)\==" " & \(l~substr(22,1)~upper=="E" & dt=="DS") then call fault "NOT_MODELLED","a definition that is described outside of the program (E in column 22)"; if l~substr(23,1)\==" " & l~substr(23,1)~upper\=="S" then call fault "NOT_MODELLED","a data structure with" l~substr(23,1) "in column 23"
        k=.directory~new; do w over kw; k[w[1]]=w[2]; end
        do w over kw; if wordpos(w[1],"XLENX XDECX INZ DIM LIKE CTDATA PERRCD ASCEND DESCEND CONST OCCURS OVERLAY VARYING QUALIFIED VALUE STATIC DATFMT TIMFMT TEMPLATE LIKEDS POS LEN OPTIONS BASED PSDS DTAARA NULLIND ALIGN NOOPT EXPORT CCSID ALTSEQ ALT SAMEPOS EXTNAME LIKEREC EXTFLD ALIAS PREFIX RTNPARM PROCPTR FROMFILE TOFILE EXTFMT")=0 then call fault "NOT_MODELLED","the keyword" w[1] "of a definition","Modelled: INZ DIM LIKE CTDATA PERRCD ASCEND DESCEND CONST OCCURS OVERLAY VARYING QUALIFIED TEMPLATE LIKEDS, and VALUE, CONST and STATIC in a procedure."; end
        if k["TEMPLATE"]\==.nil & dt\=="DS" & dt\=="S" then call fault "BAD_OPERAND","TEMPLATE for" nm
        if k["LIKEDS"]\==.nil & wordpos(dt,"DS PA PV")=0 & dt\=="" then call fault "NOT_MODELLED","LIKEDS for" nm", which is no data structure and no subfield","Modelled: a data structure like another one, and a subfield like one. A parameter like one is not."
        do w over .array~of("XLENX","XDECX"); if k[w]\==.nil then do; x=self~constantFor(k[w],proc); if \x~datatype("W") then call fault "BAD_OPERAND",word("the_length the_decimal_positions",1+(w=="XDECX"))~translate(" ","_") k[w] "of" nm,"IBM: a literal, a named constant that stands before, or %SIZE, %LEN or %ELEM of something that stands before."; if w=="XLENX" then to=x~trunc; else q=x~trunc; k[w]=.nil; end; end
        if k["INZ"]\==.nil then if k["INZ"]~space(0)~left(6)~upper=="%SIZE(" then k["INZ"]=k["INZ"]~space(0)
        do w over .array~of("INZ","DIM","OCCURS","POS","LEN","VARYING"); if k[w]\==.nil then k[w]=self~constantFor(k[w],proc,w\=="INZ"); end
        if dt=="S" & k["TEMPLATE"]\==.nil then do      /* a pattern that this machine has no field for: only what is LIKE it is refused */
          w=""; if k["CCSID"]\==.nil & ty\=="C" then if wordpos(k["CCSID"]~space(0)~upper,"37 *JOBRUN *HEX *JOBRUNMIX")=0 then w="CCSID("k["CCSID"]")"; if w=="" & to~datatype("W") & pos(ty,"A ")>0 & q=="" then if to>16773104 then w=to "characters"
          if w\=="" then do; self~unusable[nm]=w; iterate; end
        end
        if k["CCSID"]\==.nil then if wordpos(k["CCSID"]~space(0)~upper,"37 *JOBRUN *HEX *JOBRUNMIX")=0 & ty\=="C" then call fault "NOT_MODELLED","CCSID("k["CCSID"]") for" nm; if k["ALTSEQ"]\==.nil then if k["ALTSEQ"]~strip~upper\=="*NONE" then call fault "NOT_MODELLED","ALTSEQ("k["ALTSEQ"]") for" nm
        if k["NULLIND"]\==.nil then do; if dt\=="S" & dt\=="DS" & dt\=="" then call fault "NOT_MODELLED","NULLIND for the parameter" nm; w=""; if proc\==.nil then w=proc~name".."; if dt=="" & nm\=="" & ds\==.nil then self~nullWanted~append(.array~of(qualifier||nm,k["NULLIND"],qualifier)); else self~nullWanted~append(.array~of(w||nm,k["NULLIND"],w)); end
        if l~substr(23,1)~upper=="S" & dt=="DS" then k["PSDS"]=""
        if k["BASED"]\==.nil then do; if dt\=="S" & dt\=="DS" then call fault "BAD_OPERAND","BASED for" nm", which does not stand alone"; if k["INZ"]\==.nil then call fault "BAD_OPERAND","BASED for" nm "together with INZ"; end
        list=.nil; if k["INZ"]\==.nil then if k["INZ"]~strip~upper~left(5)=="*LIST" then do; list=self~colons(k["INZ"]); list~delete(1); k~remove("INZ"); if list~items=0 | dt\=="S" then call fault "BAD_OPERAND","INZ(*LIST) for" nm,"IBM: INZ(*LIST : value : value ...) for an array that stands alone."; if k["DIM"]==.nil then call fault "BAD_OPERAND","INZ(*LIST) for" nm", which is no array"; end
        if k["DIM"]\==.nil then if k["DIM"]~space(0)~upper=="*INZ" then do; if list==.nil then call fault "BAD_OPERAND","DIM(*INZ) for" nm "without a list of first values","IBM: DIM(*INZ) goes with INZ(*LIST : ...) or INZ(enumeration)."; k["DIM"]=list~items~string; end
        live=""; if k["DIM"]\==.nil then do; w=k["DIM"]~space(0)~upper; if w~left(5)=="*VAR:" | w~left(6)=="*AUTO:" then do; parse var w "*" live ":" w; k["DIM"]=self~constantFor(w,proc); if dt\=="S" & dt\=="DS" then call fault "BAD_OPERAND","DIM(*"live") for" nm", which is no field and no data structure that stands alone"; end; end
        if k["LIKE"]\==.nil then do                      /* the type and length of another definition, when that stands before it */
          g=self~likeOf(k["LIKE"],proc,qualifier,dt); w=k["LIKE"]; if dt=="" & w~strip~upper==nm then if g==.nil then call fault "BAD_OPERAND",nm "has no type, and no file has a field with this name"; else if g~type\=="C" | g~date | g~varying then call fault "NOT_MODELLED","the subfield" nm "without a type, which is no field of characters in its file","Modelled: a subfield with the name of a field of characters of a file. For a number write its type."; if w~pos(":")>0 then to=w~substr(w~pos(":")+1)~space(0); if g\==.nil then do; parse value self~typeAs(g,to,nm) with ty to q more; if q=="-" then q=""; if more=="V" then do; k["VARYING"]=""; if g~front\==0 then k["VARYING"]=g~front; end; if g~fmt\=="" & g~date then k["FMT"]=g~fmt; k~remove("LIKE"); if ty=="A" & to>16773104 then call fault "NOT_MODELLED",nm "of" to "characters"; end
        end
        if dt=="PA" | dt=="PV" then do                    /* a parameter of a procedure, or what the procedure returns */
          if proc==.nil | \long then call fault "NOT_MODELLED","the definition" dt "of" nm,"Procedures are modelled in free form: DCL-PROC, DCL-PI."
          do w over kw; if wordpos(w[1],"XLENX XDECX VALUE CONST VARYING LIKE LIKEDS OPTIONS DATFMT TIMFMT DIM RTNPARM NOOPT CCSID"copies(" PROCPTR",ty=="*"))=0 then call fault "NOT_MODELLED","the keyword" w[1] "for" nm "in the procedure" proc~name,"Modelled: VALUE, CONST, OPTIONS, and neither of them: by reference."; end
          if k["LIKE"]\==.nil then call fault "UNDEFINED_LABEL","LIKE("k["LIKE"]") for" nm "names nothing that is defined before it"
          if k["LIKEDS"]\==.nil then do; like=self~patternOf(k["LIKEDS"],nm,proc); make=.array~of("LIKEDS",like); end
          else make=.array~of("FIELD",self~described(nm,ty,to,q,k,"P"))
          e=0; if k["DIM"]\==.nil then e=self~numberIn(k["DIM"],"the number of elements of" nm,1,9999)
          if dt=="PV" then do; if proc~returns\==.nil | proc~params~items>0 then call fault "BAD_DIRECTIVE","the procedure" proc~name "has two procedure interfaces"; if e>0 then call fault "NOT_MODELLED","the procedure" proc~name "returns an array"; proc~returns=self~made(proc~name"..@RV",make,0); proc~extra=(k["RTNPARM"]\==.nil); iterate; end
          self~nameOk(nm); g=self~made(proc~name".."nm,make,e); g~frame=proc~name; t=self~made(proc~name"..@T"proc~params~items+1,make,e)
          mode="R"; if k["VALUE"]\==.nil then mode="V"; if k["CONST"]\==.nil then mode="C"; opts=self~optionsOf(k["OPTIONS"],nm); if opts~hasIndex("*CONVERT") then if mode=="R" | g~type\=="C" | g~date then call fault "BAD_OPERAND","OPTIONS(*CONVERT) for" nm,"IBM: for characters that are passed by CONST or VALUE."; proc~params~append(.array~of(g,mode,t,nm,opts)); iterate
        end
        if k["VALUE"]\==.nil | k["STATIC"]\==.nil then do; if proc==.nil then call fault "BAD_OPERAND","the keyword" word("VALUE STATIC",1+(k["STATIC"]\==.nil)) "for" nm", outside of a procedure"; if k["VALUE"]\==.nil then call fault "BAD_OPERAND","VALUE for" nm", which is no parameter"; if dt\=="S" & dt\=="DS" then call fault "NOT_MODELLED","STATIC for" nm", which does not stand alone"; end
        if proc\==.nil then do                           /* the names of a procedure are its own */
          if k["CTDATA"]\==.nil then call fault "NOT_MODELLED","CTDATA for" nm "in a procedure"
          if dt\=="" & nm\=="" then do; self~nameOk(nm); short=nm; nm=proc~name".."nm; end
        end
        if k["QUALIFIED"]\==.nil then do; if dt\=="DS" | nm=="" then call fault "BAD_OPERAND","QUALIFIED belongs to a data structure with a name"; end
        if k["VARYING"]\==.nil then do; if k["CTDATA"]\==.nil | k["LIKE"]\==.nil then call fault "NOT_MODELLED","VARYING for" nm "together with CTDATA or LIKE"; if pos(ty," AC")=0 then call fault "BAD_OPERAND","VARYING for" nm", which is not characters"; end
        if q\=="" then self~numberIn(q,"the decimal positions of" nm,0,63)
        select case dt
          when "C" then do; ds=.nil; v=l~substr(44)~strip; if k["CONST"]\==.nil then v=k["CONST"]; v=v~strip; if v~substr(2,1)=="'" then v=v~left(1)~upper||v~substr(2); else if v~left(1)=="*" then do; p=v~pos("'"); if p=0 then v=v~upper; else v=v~left(p-1)~upper||v~substr(p); end; if v=="" | v~right(1)=="+" | v~right(1)=="-" & v~left(1)=="'" then call fault "NOT_MODELLED","a constant without a value in its line, or one that goes on"; self~constant(nm,v); end
          when "S" then do
            ds=.nil; if proc==.nil then self~nameOk(nm)
            if k["LIKE"]\==.nil then do; if k~items>1 then call fault "NOT_MODELLED","LIKE together with other keywords"; c=.RpgOperation~new; c~line=n; c~op="DEFN"; c~one="*LIKE"; c~two=k["LIKE"]~strip~upper; c~result=nm; c~length=to; c~text="D" nm "LIKE"; ops~append(c); iterate; end
            a=self~described(nm,ty,to,q,k,"P"); x=.array~of(a["type"],a["store"]); to=a["length"]; q=a["decimals"]
            e=0; if k["DIM"]\==.nil then e=self~numberIn(k["DIM"],"the number of elements of" nm,1,16773104)
            if e>0 & nm~left(3)=="TAB" then do; if proc\==.nil then call fault "BAD_OPERAND","the table" nm "in a procedure","A table cannot be defined in a subprocedure: its name begins with TAB."; if nm~length>10 then call fault "BAD_OPERAND","the table name" nm", which has more than 10 characters"; end
            f=self~made(nm,.array~of("FIELD",a),e); if proc\==.nil & f~type=="P" then do waits over self~basedLater; if proc~name==waits[3] & waits[3]".."waits[2]==f~name then waits[1]~based=f~name; end      /* BASED stood before the pointer of the procedure */
            f~table=(e>0 & nm~left(3)=="TAB"); f~live=live; if proc\==.nil then do; if k["STATIC"]==.nil & k["BASED"]==.nil then f~frame=proc~name; if k["BASED"]==.nil then proc~locals~append(f); end; if k["BASED"]\==.nil then self~basedOn(f,k["BASED"],proc); if k["DTAARA"]\==.nil then self~dataArea(f,k["DTAARA"])
            if f~type=="P" then do; if e>0 then call fault "NOT_MODELLED","the array" nm "of pointers"; if k["INZ"]\==.nil then do; u=k["INZ"]~strip~upper; if u~left(6)=="%ADDR(" then f~aims=u~substr(7,u~length-7)~strip; else if u~left(7)=="%PADDR(" then f~aims="(P)"u~substr(8,u~length-8)~strip; else if u\=="" & u\=="*NULL" then call fault "BAD_OPERAND","INZ("k["INZ"]") for the pointer" nm; end; iterate; end; if k["ASCEND"]\==.nil then f~sequence="A"; if k["DESCEND"]\==.nil then f~sequence="D"
            if k["EXTFMT"]\==.nil then do; u=k["EXTFMT"]~strip~upper; if f~type\=="N" | pos(u,"SPB")=0 | u~length\=1 then call fault "NOT_MODELLED","EXTFMT("u") for" nm,"Modelled: S, P and B for an array of numbers."; if k["CTDATA"]\==.nil & u\=="S" then call fault "NOT_MODELLED","EXTFMT("u") together with CTDATA"; f~outer=u; end
            if k["ALT"]\==.nil then do
              u=k["ALT"]~strip~upper; g=self~named(u,proc); if g==.nil then call fault "UNDEFINED_LABEL","ALT("u") for" nm "names nothing that is defined before it"; if e=0 | g~elements\=e then call fault "BAD_OPERAND","ALT("u") for" nm", which has not as many elements"; if g~perRecord=0 then call fault "BAD_OPERAND","ALT("u"), which has neither CTDATA nor FROMFILE"; if k["CTDATA"]\==.nil | k["FROMFILE"]\==.nil | k["TOFILE"]\==.nil | k["PERRCD"]\==.nil then call fault "BAD_OPERAND","ALT for" nm "together with CTDATA, FROMFILE, TOFILE or PERRCD"; g~partner=f
            end
            if k["FROMFILE"]\==.nil | k["TOFILE"]\==.nil then do
              if e=0 | proc\==.nil then call fault "BAD_OPERAND","FROMFILE or TOFILE for" nm", which is no array of the program"; if k["CTDATA"]\==.nil & k["FROMFILE"]\==.nil then call fault "BAD_OPERAND","CTDATA and FROMFILE for" nm; if f~varying | f~wide | f~date then call fault "NOT_MODELLED","FROMFILE or TOFILE for" nm,"Modelled: an array of numbers, or of characters of fixed length."
              f~perRecord=1; if k["PERRCD"]\==.nil then f~perRecord=self~numberIn(k["PERRCD"],"the entries per record of" nm,1,999); if k["FROMFILE"]\==.nil then f~loads=k["FROMFILE"]~strip~strip("B","'")~upper; if k["TOFILE"]\==.nil then f~stores=k["TOFILE"]~strip~strip("B","'")~upper; self~filed~append(f)
            end
            if k["CTDATA"]\==.nil then do; if e=0 then call fault "BAD_OPERAND","CTDATA for" nm", which is no array"; f~perRecord=1; if k["PERRCD"]\==.nil then f~perRecord=self~numberIn(k["PERRCD"],"the entries per record of" nm,1,999); waiting~append(f); end
            if list\==.nil then do; if e=0 | f~table | k["CTDATA"]\==.nil | k["FROMFILE"]\==.nil | k["STATIC"]\==.nil & proc\==.nil then call fault "NOT_MODELLED","INZ(*LIST) for" nm,"Modelled: for an array that is no table, has no CTDATA and no FROMFILE, and is not STATIC in a procedure."; if list~items>e then call fault "BAD_OPERAND","INZ(*LIST) for" nm "has" list~items "values, and the array" e "elements"; f~starts=list; end
            if k["INZ"]\==.nil & e>0 then if (f~varying | f~date) & \f~wide & \f~table & k["CTDATA"]==.nil & \(k["STATIC"]\==.nil & proc\==.nil) then do      /* every element gets it by an assignment when the program or the procedure begins */
              u=k["INZ"]~strip; if u~upper=="*SYS" & f~date then u=word("%DATE() %TIME() %TIMESTAMP()",pos(f~dt,"DTS")); else if u~upper=="*JOB" | u~upper=="*USER" then call fault "NOT_MODELLED","INZ("u") for the array" nm; if u\=="" then f~starts=.array~of("*ALL",u); k~remove("INZ")
            end
            if k["INZ"]\==.nil then do; if e>0 then if f~table | k["CTDATA"]\==.nil then call fault "NOT_MODELLED","INZ for the array" nm,"Modelled: INZ for an array that is no table and has no CTDATA."; if e>0 & (f~varying | pos(x[2],"WF")>0 & x[2]\=="" | f~date) then do; if k["INZ"]~strip\=="" then f~starts=.array~of("*ALL",k["INZ"]~strip); end; else self~firstValue(f,k["INZ"]); end
          end
          when "DS" then do
            if nm=="" then do; free=free+1; nm=".DS4"free; if proc\==.nil then nm=proc~name".."nm; end; else if proc==.nil then self~nameOk(nm); m=0; if to\=="" then m=self~numberIn(to,"the length of" nm,1,16773104); if k["LEN"]\==.nil then m=self~numberIn(k["LEN"],"the length of" nm,1,16773104)
            dimmed=0; if k["DIM"]\==.nil then do              /* an array of data structures */
              if k["QUALIFIED"]==.nil & k["LIKEDS"]==.nil & k["LIKEREC"]==.nil then call fault "BAD_OPERAND","DIM for the data structure" nm", which is not QUALIFIED"
              if k["OCCURS"]\==.nil then call fault "BAD_OPERAND","DIM for the data structure" nm "together with OCCURS"
              dimmed=self~numberIn(k["DIM"],"the number of elements of" nm,1,16773104); dsa[nm]=dimmed
            end
            qualifier=""; if proc\==.nil then qualifier=proc~name".."; if k["QUALIFIED"]\==.nil | k["TEMPLATE"]\==.nil | k["LIKEDS"]\==.nil then qualifier=nm"."      /* the subfields of a pattern have no names of their own; a structure like another one is qualified */
            sealed=.false; like=.nil; if k["LIKEREC"]\==.nil then qualifier=nm"."
            if k["LIKEDS"]\==.nil then do                 /* laid out like another structure: the same subfields at the same places, under its own name */
              if k["OCCURS"]\==.nil | to\=="" then call fault "NOT_MODELLED","LIKEDS for" nm "together with OCCURS or a length"
              like=self~patternOf(k["LIKEDS"],nm,proc); m=like~length
            end
            ds=self~define(nm,"D",m,0); ds~all=(k["INZ"]\==.nil); ds~occurs=0; if k["OCCURS"]\==.nil then ds~occurs=self~numberIn(k["OCCURS"],"the number of occurrences of" nm,1,9999); free=1
            ds~dim=dimmed; ds~live=live; ds~prefix=qualifier; ds~template=(k["TEMPLATE"]\==.nil); ds~aligned=(k["ALIGN"]\==.nil); if ds~aligned then do; if wordpos(k["ALIGN"]~strip~upper,"*FULL")=0 & k["ALIGN"]~strip\=="" then call fault "BAD_OPERAND","ALIGN("k["ALIGN"]") for" nm; ds~full=(k["ALIGN"]~strip\==""); end
            ds~root=nm; if proc\==.nil & k["BASED"]==.nil then do; if k["STATIC"]==.nil then ds~frame=proc~name; proc~locals~append(ds); end; if k["BASED"]\==.nil then self~basedOn(ds,k["BASED"],proc); if k["DTAARA"]\==.nil then self~dataArea(ds,k["DTAARA"]); self~openPsds=(k["PSDS"]\==.nil); if k["PSDS"]\==.nil then do; if self~psds\==.nil then call fault "LABEL_TWICE","there are two data structures with PSDS"; if proc\==.nil then call fault "BAD_OPERAND","PSDS in a procedure"; self~psds=ds; end
            if k["EXTNAME"]\==.nil | k["LIKEREC"]\==.nil then do; self~recordInto(ds,qualifier,k); free=ds~length+1; if k["LIKEREC"]\==.nil then sealed=.true; end
            if like\==.nil then do; vals=.false; if k["INZ"]\==.nil then vals=(k["INZ"]~strip~upper=="*LIKEDS"); ds~root=like~root; ds~recordOf=like~recordOf; ds~recordPart=like~recordPart; self~alike(like,ds,qualifier,0,vals,self~outward(ds,.array~new)); sealed=.true; end
          end
          when "" then do                        /* a subfield: with its places, or with its length behind the one before */
            if l~substr(7)="" then iterate      /* a D specification with nothing in it: more keywords of the one before, and none */
            if ds==.nil then call fault "BAD_DIRECTIVE",nm "has no type of definition in columns 24 and 25, and no data structure stands before it"; if nm=="" then do; if symbol("unnamed")\=="VAR" then unnamed=0; unnamed=unnamed+1; nm=".FILL"unnamed; end; else self~nameOk(nm); nm=qualifier||nm      /* a subfield of a qualified structure is STRUCTURE.SUBFIELD, and nothing else has that name */
            if sealed then call fault "BAD_DIRECTIVE","the subfield" nm "stands in a data structure that is laid out with LIKEDS","Such a structure has the subfields of its pattern, and no others."
            if k["EXTFLD"]\==.nil then do               /* another name for a field of the file */
              old=k["EXTFLD"]~strip~strip("B","'")~upper; if old=="" then old=nm~substr(qualifier~length+1); g=self~fieldOf(qualifier||old); if g==.nil then call fault "UNDEFINED_LABEL","EXTFLD("old") names no field of the file"; if g~owner\==ds then call fault "UNDEFINED_LABEL","EXTFLD("old") names no field of this structure"; self~renamed(g,nm); if k["INZ"]\==.nil then self~firstValue(g,k["INZ"]); iterate
            end
            if k["LIKE"]\==.nil | k["CTDATA"]\==.nil then call fault "NOT_MODELLED","LIKE or CTDATA for the subfield" nm,"LIKE names something that is defined before it."
            e=0; if k["DIM"]\==.nil then e=self~numberIn(k["DIM"],"the number of elements of" nm,1,16773104)
            if ds~occurs>0 & (e>0 | k["VARYING"]\==.nil | k["LIKEDS"]\==.nil) then call fault "NOT_MODELLED","DIM, VARYING or LIKEDS for the subfield" nm "of a structure with occurrences"
            like=.nil; places=(from\=="")
            if k["LIKEDS"]\==.nil then do                 /* a subfield that is a structure itself: STRUCTURE.SUBFIELD.ITS_SUBFIELD */
              if qualifier\==ds~name"." then call fault "BAD_OPERAND","LIKEDS for the subfield" nm", and its data structure is not QUALIFIED"
              if places | ty\==" " then call fault "BAD_OPERAND","LIKEDS for the subfield" nm "together with a type or places"
              like=self~patternOf(k["LIKEDS"],nm,proc); size=like~length
            end
            else if places then do
              a=self~numberIn(from,"the first place of" nm,1,16773104); b=self~numberIn(to,"the last place of" nm,a,16773104); size=b-a+1; if e>0 then do; if size//e\=0 then call fault "BAD_OPERAND",nm "has" size "places for" e "elements"; size=size/e; end
              d=size; if ty=="P" then d=2*size-1; if ty=="B" then do; if size\=2 & size\=4 then call fault "BAD_OPERAND",nm "is binary and has" size "bytes"; d=word("4 9",size/2); end
              if ty=="I" | ty=="U" then do; if wordpos(size,"1 2 4 8")=0 then call fault "BAD_OPERAND","the integer" nm "of" size "bytes"; d=word("3 5 10 20",wordpos(size,"1 2 4 8")); end
              if k["VARYING"]\==.nil then d=size-word(self~aheadOf(nm,size-4,k["VARYING"]),1); to=d
            end
            if like==.nil then do; a=self~described(nm,ty,to,q,k,"S"); size=a["bytes"]; end
            slots=0; slot=0; at=free; if like==.nil then if a["type"]=="P" then at=free+(1-free)//16+16*((1-free)//16<0)      /* the next place where a pointer can lie */
            if ds~aligned & like==.nil then do; u=1; if pos(a["store"],"IWF")>0 & a["store"]\=="" then u=a["bytes"]; if a["varying"] then u=self~aheadIn(a); ds~boundary=max(ds~boundary,u); at=at+(1-at)//u+u*((1-at)//u<0); end
            if places then at=self~numberIn(from,"the first place of" nm,1,16773104)
            if k["POS"]\==.nil then do; if places | k["OVERLAY"]\==.nil then call fault "BAD_OPERAND","POS for" nm "together with places or OVERLAY"; at=self~numberIn(k["POS"],"the place of" nm,1,16773104); end
            if k["SAMEPOS"]\==.nil then do; g=self~fieldOf(qualifier||k["SAMEPOS"]~strip~upper); if g==.nil then call fault "UNDEFINED_LABEL","SAMEPOS("k["SAMEPOS"]") names nothing of this structure"; at=g~from-g~ahead; end
            if k["OVERLAY"]\==.nil then do
              if places then call fault "BAD_OPERAND","OVERLAY for" nm", which has its places"; parse value k["OVERLAY"]~upper with o ":" p; o=o~strip; p=p~strip
              g=ds; if o\==ds~name & proc~isNil then g=self~fieldOf(qualifier||o); else if o\==ds~name & proc\==.nil then if proc~name".."o\==ds~name then g=self~fieldOf(qualifier||o)
              if g==.nil then call fault "UNDEFINED_LABEL","OVERLAY names" o", which is not defined"; if g\==ds then if g~owner\==ds then call fault "BAD_OPERAND","OVERLAY names" o", which is no subfield of this data structure"
              start=1; room=16773104; if g\==ds then do; start=g~from-g~ahead; room=g~native; end
              /* IBM: a subfield over an array, without DIM, is an array with as many elements, each one over an element of that array */
              if g\==ds & e=0 then if g~elements>0 & g~type\=="D" & \g~struct & g~dims~items=self~outward(ds,.array~new)~items+1 then do; slots=g~elements; slot=g~step; if \slot~datatype("W") then slot=g~native; if slot==g~native | g~step~datatype("W") then nop; else call fault "NOT_MODELLED","OVERLAY of the array" o "in" nm; end
              if p=="*NEXT" then do; at=start; do h over self~behind(ds,g); at=max(at,h); end; end
              else do; if p=="" then p=1; at=start+self~numberIn(self~constantFor(p,proc),"the place in" o,1,16773104)-1; end
              if at+size*max(1,e)-1>start+room-1 then call fault "DOES_NOT_FIT",nm "does not fit into" o
              over=g
            end
            else do; free=max(free,at+size*max(1,e)); over=.nil; end
            if ds~length<at+size*max(1,e)-1 then ds~length=at+size*max(1,e)-1; if ds~full then ds~length=(ds~length+ds~boundary-1)%ds~boundary*ds~boundary
            own=.array~new; if slots>0 then do; e=slots; own~append(.array~of(e,slot)); end; else if e>0 then own~append(.array~of(e,size)); dims=self~outward(ds,own)
            if like\==.nil then do
              g=self~placed(nm,"C",size,0,ds,at,dims); g~store=""; g~struct=.true; g~root=like~root; if e>0 then dsa[nm]=e
              vals=.false; if k["INZ"]\==.nil then vals=(k["INZ"]~strip~upper=="*LIKEDS"); self~alike(like,ds,nm".",at-1,vals,dims); iterate
            end
            g=self~placed(nm,a["type"],a["length"],a["decimals"],ds,at+self~aheadIn(a),dims); self~dressed(g,a); if k["ASCEND"]\==.nil then g~sequence="A"; if k["DESCEND"]\==.nil then g~sequence="D"; g~partner=over
            if g~type=="P" then do; if (at-1)//16\=0 then call fault "NOT_MODELLED","the pointer" nm "at place" at "of its structure","IBM puts a pointer at a place that is 1 more than a multiple of 16; give it with POS."; iterate; end
            if k["INZ"]\==.nil then self~firstValue(g,k["INZ"]); else if ds~all then g~value=word("BLANK 0",1+(g~type=="N"))
          end
          otherwise call fault "NOT_MODELLED","the definition" dt "of" nm,"Modelled: S a field, C a constant, DS a data structure and its subfields. Prototypes and procedures are not."
        end
      end
      when "C" then do
        if self~nullLocals~items+self~nullWanted~items>0 then self~nullsSettle(proc); v=l~substr(7,2)~strip~upper; g=.array~new; x=l~substr(9,3)~upper
        if x\="" then do; if x~left(1)\==" " & x~left(1)\=="N" then call fault "BAD_OPERAND","'"||x"' is no indicator","Column 9 is blank or N, and the indicator stands in 10 and 11."; g~append(.array~of("I",x~left(1)=="N",x~substr(2)~strip)); end
        o=l~substr(26,10)~strip~upper
        if o=="" & v\=="AN" & v\=="OR" & g~items=0 & last\==.nil & l~substr(12,14)="" then do; last~two=last~two self~upper(l~substr(36,45)); last~text=(last~text self~upper(l~substr(36,45)))~space; iterate; end
        if v=="AN" | v=="OR" then do
          if conditions==.nil then call fault "BAD_DIRECTIVE",v "in columns 7 and 8 has no line before it that it belongs to"; if g~items=0 then call fault "BAD_DIRECTIVE",v "in columns 7 and 8 needs an indicator"
          if v=="OR" then conditions~append(g); else conditions[conditions~items]~appendAll(g)
        end
        else do; if conditions\==.nil then call fault "BAD_DIRECTIVE","the line before has an indicator and no operation"; conditions=.array~of(g); level=v; if v\=="" & v\=="SR" & v\=="LR" & \(v~left(1)=="L" & v~right(1)~datatype("W")) then call fault "BAD_OPERAND","'"v"' in columns 7 and 8","L0 to L9, LR, SR, AN, OR or blank."; end
        if o=="" then do; if g~items=0 then call fault "BAD_DIRECTIVE","there is no operation in columns 26 to 35"; iterate; end
        c=.RpgOperation~new; c~line=n; e=""; parse var o o "(" e ")"; o=o~strip; if four then do; k=wordpos(o,"XML-INTO XML-SAX EVAL-CORR SND-MSG"); if k>0 then o=word("XMLINTO XMLSAX EVALCORR SNDMSG",k); end; do y over e~space(0)~makearray(""); if y=="N" & wordpos(o,"READ READE READP READPE REDPE CHAIN DSPREAD")>0 then do; c~noLock=.true; iterate; end; if y=="E" & four & wordpos(o,"CALL CALLB CALLP SCAN CHECK CHECKR CHEKR SUBST XLATE OCCUR OCUR ADDDUR SUBDUR EXTRCT READ READE READP READPE CHAIN SETLL SETGT WRITE UPDATE UPDAT DELETE DELET OPEN CLOSE DSPREAD DSPWRITE XMLINTO XMLSAX")>0 then do; c~errExt=.true; iterate; end; if o=="DUMP" & y=="A" then do; c~adjust=y; iterate; end; if o=="SORTA" & four & "AD"~pos(y)>0 then do; c~adjust=y; iterate; end; if four & wordpos(o,"EVAL EVALR IF DOW DOU WHEN ELSEIF FOR RETURN RETRN CALLP")>0 & "MR"~pos(y)>0 then do; c~precise=(y=="R"); iterate; end; if o=="DEALLOC" & y=="N" then do; c~adjust="N"; iterate; end; if o=="TEST" & four & "DTZE"~pos(y)>0 then do; c~adjust=c~adjust||y; iterate; end; if "HP"~pos(y)=0 then call fault "NOT_MODELLED","the operation extender" y "of" o,"Modelled: H and P; N on READ, READE, READP, READPE and CHAIN: the record is read and not locked; E on the operations of a disk file in ILE RPG. Else for E: an indicator in columns 73 and 74, or MONITOR."; c~adjust=y; end
        /* the names that RPG III cut to five letters are no operations of ILE RPG; a line that the reader of the free form made has them, and is let through */
        k=wordpos(o,names); if k>0 & k//2=0 & \made then call fault "BAD_OPERAND","'"o"' is the name of this operation in RPG III; in ILE RPG it is" names~word(k-1),"IBM's compiler for ILE RPG refuses the old name."
        if k>0 & k//2=1 then o=names~word(k+1); if o~left(4)=="WHEN" & o~length=6 then o="WH"o~substr(5)
        c~op=o; c~conditions=conditions; if conditions[1]~items=0 then c~conditions=.nil; conditions=.nil; c~level=level; c~one=self~upper(l~substr(12,14)); last=.nil
        if o=="PROC" | o=="PROCEND" then do
          if \long then call fault "NOT_MODELLED","the operation" o,"Procedures are modelled in free form: DCL-PROC, END-PROC."
          if o=="PROC" then do; pn=l~substr(12,14)~strip~upper; self~nameOk(pn); if procs[pn]\==.nil then call fault "LABEL_TWICE","there are two procedures" pn; proc=.RpgProcedure~new(pn); procs[pn]=proc; ds=.nil; end; else do; if proc\==.nil then self~localFilesEnd(proc); proc=.nil; end
        end
        if o=="KFLDX" & \made then call fault "BAD_OPERAND","'KFLDX' is no operation"
        if wordpos(o,"CLEARX RESETX TESTX SORTAX SUBARRCHK VARSIZECHK ASSERTT ASSERTF ASSERTTA ASSERTFA XMLINTO XMLSAX DEALLOCX DTAAREA ONEXIT SETERR EVALCORR SNDMSG EVAL EVALR IF DOW DOU WHEN ELSEIF FOR DSPLYX CALLP ON-ERROR KFLDX")>0 | o=="RETRN" then do; if long then c~two=self~upper(l~substr(36)); else c~two=self~upper(l~substr(36,45)); c~two=self~dsIndex(c~two,proc); c~result=""; last=c; if c~one\=="" then call fault "BAD_OPERAND",o "takes no factor 1"; end
        else do; c~one=self~element(self~dsIndex(c~one,proc)); c~two=self~element(self~dsIndex(self~upper(l~substr(36,14)),proc)); c~result=self~element(self~dsIndex(l~substr(50,14)~strip~upper,proc)); c~length=l~substr(64,5)~strip; c~decimals=l~substr(69,2)~strip; if c~decimals~length=2 then call fault "NOT_MODELLED","more than 9 decimal positions in a calculation: '"c~decimals"' in columns 69 and 70","Columns 69 and 70 hold the decimal positions of the result field. Resulting indicators stand in columns 71 to 76."; c~hi=l~substr(71,2)~strip~upper; c~lo=l~substr(73,2)~strip~upper; c~eq=l~substr(75,2)~strip~upper; end
        c~text=("C" l~substr(7,5)~space c~one c~op||word("("c~adjust")" "",1+(c~adjust==""))~strip c~two c~result c~length c~decimals c~hi c~lo c~eq)~space; ops~append(c)
        if proc\==.nil & c~op\=="PROC" then do w over (outsideQuotes(c~one) outsideQuotes(c~two) c~result)~translate(" ","+-*/=<>():',")~makearray(" "); if w\=="" then proc~words~put(w); end
      end
      when "F" then do; ds=.nil; self~fileSpec(self~file3(l),proc); end
      when "I" then do
        x=l~substr(16,3)~upper
        if l~substr(7,10)="" & l~substr(49,14)="" & l~substr(17,6)\="" & wordpos(l~substr(16,3)~upper~strip,"AND OR")=0 then if symbol("cur")=="VAR" then if cur~isA(.RpgFile) then l=l~overlay(cur~label~left(10),7)
        if l~substr(7,10)\="" then cur=self~inputRecord(self~input3(l),l~substr(7,10)~strip~upper)
        else if cur==.nil then call fault "BAD_DIRECTIVE","an input field stands before the first record"
        else if x=="AND" | x=="OR " then self~inputCodes(cur,self~input3(l),x)
        else self~inputField(cur,self~input3(l))
      end
      when "O" then do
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
::method dsIndex private                   /* A(I).B(J).C is A.B.C(I,J): the arrays around a subfield, from the outside in; A(*).B is the whole A.B */
  expose dsa
  use arg t,proc
  if dsa~items=0 then return t
  id="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_#$@."; pn=""; if proc\==.nil then pn=proc~name".."
  o=""; i=1; n=t~length
  do while i<=n
    c=t~subchar(i)
    if c=="'" then do; j=t~pos("'",i+1); if j=0 then j=n; o=o||t~substr(i,j-i+1); i=j+1; iterate; end
    if id~pos(c)=0 then do; o=o||c; i=i+1; iterate; end
    j=t~verify(id,"N",i); if j=0 then j=n+1; w=t~substr(i,j-i)~upper; i=j; ix=.array~new
    do forever
      k=w; if dsa[pn||w]\==.nil then k=pn||w; known=(dsa[k]\==.nil); rest=t~substr(i)~strip("L")
      if rest~left(1)\=="(" | (\known & ix~items=0) then leave
      a=n-rest~length+1; b=self~closes(t,a); ix~append(self~dsIndex(t~substr(a+1,b-a-1)~strip,proc)); i=b+1; if t~substr(i,1)\=="." then leave
      j=t~verify(id,"N",i); if j=0 then j=n+1; w=w||t~substr(i,j-i)~upper; i=j
    end
    if ix~items=0 then do
      if w~pos(".")>0 then do p=w~lastPos(".") by 0 while p>1; h=w~left(p-1); if dsa[pn||h]\==.nil | dsa[h]\==.nil then if o~strip("T")~right(6)\=="%SIZE(" & o~strip("T")~right(6)\=="%ELEM(" then call fault "BAD_OPERAND",w "without an index for" h; p=h~lastPos("."); end
      o=o||w; iterate
    end
    if ix~items=1 then if ix[1]=="*" then do; o=o||w; iterate; end
    do x over ix; if x=="*" then call fault "NOT_MODELLED","(*) together with another index in" w; end
    o=o||w"("ix~toString("L",",")")"
  end
  return o
::method closes private                     /* the place of the bracket that closes the one at p */
  use arg t,p
  depth=0; quote=.false; do i=p to t~length; c=t~subchar(i); if c=="'" then quote=\quote; if quote then iterate; if c=="(" then depth=depth+1; if c==")" then do; depth=depth-1; if depth=0 then return i; end; end
  call fault "BAD_OPERAND","a bracket is not closed in" t~left(40)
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
  self~fileWords~remove(nm~upper); words=.directory~new; self~fileWords[nm~upper]=words; if symbol("prefixes")=="VAR" then prefixes~remove(nm~upper); if symbol("renames")=="VAR" then renames~remove(nm~upper)
  if l~upper~pos("LIKEFILE(")>0 then l=self~likeFile(l)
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
      when "OFLIND" then do; v=w[2]~strip~upper; if v~left(3)=="*IN" & v~length=5 then ov=v~substr(4); else do; if v~left(1)=="*" | v=="" then call fault "BAD_OPERAND","OFLIND("v")","OFLIND(*INOF) for instance, or the name of an indicator field."; self~fileWords[nm~upper]["OFLIND"]=v; end; end
      when "USROPN" then uc="UC"
      when "INFDS","INDDS","EXTFILE","EXTDESC","FORMLEN","FORMOFL" then do; self~fileWords[nm~upper][w[1]]=w[2]~strip; end
      when "BLOCK" then do; v=w[2]~strip~upper; if v\=="*YES" & v\=="*NO" then call fault "BAD_OPERAND","BLOCK("v")"; words["BLOCK"]=v; end
      when "STATIC","QUALIFIED","TEMPLATE" then words[w[1]]=""
      when "MAXDEV" then if w[2]~strip~upper\=="*ONLY" then call fault "NOT_MODELLED","MAXDEV("w[2]") of the file" nm
      when "EXTMBR" then if w[2]~strip~upper\=="'*FIRST'" then call fault "NOT_MODELLED","EXTMBR("w[2]") of the file" nm,"Modelled: EXTMBR('*FIRST'): a file has one member here."
      when "INFSR" then do; self~fileWords[nm~upper]["INFSR"]=w[2]~strip~upper; end
      when "RECNO" then self~fileWords[nm~upper]["RECNO"]=w[2]~strip~upper
      when "DATFMT","TIMFMT","COMMIT","EXTIND" then call fault "NOT_MODELLED","the keyword" w[1] "of the file" nm
      when "KEYLOC" then at=w[2]~strip~right(4)
      when "SFILE" then do; parse value w[2]~upper~space(0) with r ":" g; if r=="" | g=="" then call fault "BAD_OPERAND","SFILE("w[2]")","SFILE(record:field), the subfile record and the field with its relative record number."; sf=sf r":"g; end
      otherwise call fault "NOT_MODELLED","the keyword" w[1] "of a file","Modelled: OFLIND, USROPN, KEYLOC, SFILE, PREFIX, RENAME, INFDS, INDDS, EXTFILE, EXTDESC, BLOCK, FORMLEN and FORMOFL."
    end
  end
  words["LINE"]=l
  n=l~substr(23,5)~strip; k=l~substr(29,5)~strip; if n~length>4 | k~length>2 then call fault "NOT_MODELLED","a record of" n "or a key of" k "bytes"
  return self~lay(.array~of(.array~of(6,"F"),.array~of(7,nm~left(8)),.array~of(15,l~substr(17,3)),.array~of(18,l~substr(21,2)),.array~of(24,n~right(4)),.array~of(28,l~substr(28,1)),.array~of(29,k~right(2)),.array~of(31,l~substr(34,2)),.array~of(33,ov),.array~of(35,at),.array~of(40,l~substr(36,7)),.array~of(66,l~substr(20,1)),.array~of(71,uc),.array~of(101,nm),.array~of(121,sf~strip)))
::method likeFile private                  /* LIKEFILE(file): the line of that file with this name, qualified.  What IBM's reference has to say about a keyword that would or would not come along is refused */
  expose files
  use arg l
  nm=l~substr(7,10)~strip; kw=""; base=""; do w over self~keywords(l~substr(44)); if w[1]=="LIKEFILE" then base=w[2]~strip~upper; else kw=kw w[1]||copies("("w[2]")",w[2]\==""); end
  f=files[base]; if f==.nil then call fault "UNDEFINED_LABEL","LIKEFILE("base") for" nm "names no file that stands before it"; old=f~words["LINE"]; if old==.nil | f~device\=="DISK" then call fault "NOT_MODELLED","LIKEFILE("base"), which is no disk file"; keep=""
  do w over self~keywords(old~substr(44)); if wordpos(w[1],"QUALIFIED TEMPLATE STATIC")>0 then iterate; if wordpos(w[1],"EXTDESC RENAME KEYLOC BLOCK")=0 then call fault "NOT_MODELLED","LIKEFILE("base"), which has the keyword" w[1],"Modelled: a file with EXTDESC, RENAME, BLOCK, QUALIFIED or TEMPLATE."; keep=keep w[1]||copies("("w[2]")",w[2]\==""); end
  if kw~pos(" EXTDESC(")=0 & keep~pos(" EXTDESC(")=0 & f~external then keep=keep "EXTDESC('"f~described"')"
  return old~left(43)~overlay(nm~left(10),7)||(keep kw "QUALIFIED")~strip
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
  e=l~substr(47,5)~strip; if e~length>4 then if pos(e~left(1),"+-")=0 then call fault "NOT_MODELLED","the end position" e; else e=e~space(0)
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
        j=i+1; do while j<=n & inner~pos(t~subchar(j))>0; j=j+1; end; w=self~scoped(t~substr(i,j-i)); a~append(.array~of("I",w)); i=j; prev="V"; if wordpos(w,"AND OR NOT")>0 | w=="IN" then prev="O"
      end
      otherwise do
        w=t~substr(i,2); if wordpos(w,"<> <= >= **")=0 then w=ch; if "+-*/=<>():,"~pos(w~left(1))=0 then call fault "BAD_OPERAND","'"ch"' in the expression"; 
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
  seen=self~wideSeen; a=self~xSum; if tp>tk~items then return a
  if self~xIs("IN") then do; tp=tp+1; return self~xMember(a); end
  o=tk[tp][2]; if tk[tp][1]\=="O" | wordpos(o,"= <> < > <= >=")=0 then return a
  tp=tp+1; b=self~xSum; if self~wideSeen>seen & wordpos(o,"= <>")=0 then call fault "NOT_MODELLED","a UCS-2 value beside" o,"Modelled: = and <>. IBM compares such values in Unicode, where the order of the characters is another one."; return self~xCompare(a,word("EQ NEQ LO HI NHI NLO",wordpos(o,"= <> < > <= >=")),b)
::method xCompare private
  use arg a,how,b
  t=self~fresh("L")
  if self~xKind(a)=="F" & self~xKind(b)=="F" then call fault "BAD_OPERAND","the expression compares two figurative constants"
  if self~xKind(a)=="F" then a=self~xFigure(a,b); if self~xKind(b)=="F" then b=self~xFigure(b,a)
  if self~xKind(a)=="Z" & self~xKind(b)=="Z" then call fault "BAD_OPERAND","the expression compares *ZEROS with itself"
  if self~xKind(a)=="Z" then a=self~xZero(b); if self~xKind(b)=="Z" then b=self~xZero(a)
  if self~xKind(a)=="R" & pos(self~xKind(b),"NR")>0 | self~xKind(b)=="R" & self~xKind(a)=="N" then do; a=self~xReal(a); b=self~xReal(b); self~rtPut("A",a[2]); self~rtPut("B",b[2]); self~rt("FCMP"); self~emit("CMPNV(I) .RT.LR, 0 /" how"("t");"); return .array~of("L",t); end
  if pos(self~xKind(a),"PA")>0 | pos(self~xKind(b),"PA")>0 then return self~xPointers(a,how,b,t)
  if pos(self~xKind(a),"DTS")>0 | pos(self~xKind(b),"DTS")>0 then do; if self~xKind(a)=="S" & self~xKind(b)=="D" then a=.array~of("D",a[2]~left(a[2]~pos("(")-1)"(1:10)"); if self~xKind(a)\==self~xKind(b) then call fault "BAD_OPERAND","the expression compares a date, time or timestamp with something of another kind"; self~emit("CMPBLA(I)" a[2]"," b[2] "/" how"("t");"); return .array~of("L",t); end
  if self~xKind(a)=="N" & self~xKind(b)=="N" then do; i1=max(a~digits-a~decimals,b~digits-b~decimals); q1=max(a~decimals,b~decimals)
    if i1+q1>63 then call fault "NOT_MODELLED","a comparison of numbers that need" i1+q1 "digits together","63 at the most."; if i1+q1>31 then do; if a~constant\==.nil then do; c=a; a=b; b=c; if pos("LO",how)>0 then how=how~changestr("LO","HI"); else how=how~changestr("HI","LO"); end; n=self~fresh("N",31,a~decimals); self~emit("CPYNV" n"," a~text";"); a=.RpgValue~number(n,a~digits,a~decimals); end; end
  if self~xKind(a)=="N" & self~xKind(b)=="N" then self~emit("CMPNV(I)" a~text"," b~text "/" how"("t");")
  else do; if self~xKind(a)=="N" | self~xKind(b)=="N" then call fault "BAD_OPERAND","the expression compares a number with characters"; self~emit("CMPBLAP(I)" self~xFixed(self~xChar(a))"," self~xFixed(self~xChar(b))', " " /' how"("t");"); end
  return .array~of("L",t)
::method xPointers private
  use arg a,how,b,t
  if self~xKind(a)=="A" then a=self~xAddress(a); if self~xKind(b)=="A" then b=self~xAddress(b)
  if self~xKind(a)\=="P" | self~xKind(b)\=="P" then call fault "BAD_OPERAND","the expression compares a pointer with something that is none"; if how\=="EQ" & how\=="NEQ" then do      /* which one points farther on in the same space; two spaces have no order */
    if a[2]=="*" | b[2]=="*" then call fault "BAD_OPERAND","a comparison of *NULL for more or less"; p=self~pointerTemp; self~emit("CPYBWP" p"," b[2]";"); ok=self~fresh("@")
    self~emit("CPYBLA" t', "0";'); bad=self~fresh("@"); self~emit("CMPPSPAD(B)" a[2]"," p "/ UNEQ("bad");"); self~emit("B" ok";"); self~place(bad); self~message("ASM0006","Two pointers into different spaces are compared for more or less.",0); self~place(ok); self~emit("CMPPSPAD(I)" a[2]"," p "/" how"("t");"); return .array~of("L",t)
  end
  if a[2]=="*" then do; x=a; a=b; b=x; end; if a[2]=="*" then do; self~emit("CPYBLA" t', "'||(how=="EQ")'";'); return .array~of("L",t); end
  yes=self~fresh("@"); done=self~fresh("@"); if b[2]=="*" then self~emit("CMPPTRT(B)" a[2]", X'00' / EQ("yes");"); else self~emit("CMPPTRE(B)" a[2]"," b[2] "/ EQ("yes");")
  self~emit("CPYBLA" t', "'||(how\=="EQ")'";'); self~emit("B" done";"); self~place(yes); self~emit("CPYBLA" t', "'||(how=="EQ")'";'); self~place(done); return .array~of("L",t)
::method xAddress private                  /* %ADDR(field) as a pointer in a variable */
  expose fields
  use arg v
  p=self~pointerTemp; self~addressInto(p,v[2],v[3]); return .array~of("P",p)
::method pointerTemp private
  expose scope
  self~pointers=self~pointers+1; n=".PT"self~pointers; self~once(n,"DCL SPCPTR" n";"); return n
::attribute pointers private
::method addressInto private               /* p = the address; of a parameter that *OMIT stands for: *NULL (dev108) */
  expose scope procs
  use arg p,w,ix=.nil
  if scope\=="" then do; k=0; do a over procs[scope]~params; k=k+1; if scope".."a[4]\==w & a[3]~name\==w then iterate; if \a[5]~hasIndex("*OMIT") then leave
    none=self~fresh("@"); done=self~fresh("@"); self~emit("CMPBLA(B) .PS."scope"("k':1), "1" / EQ('none");"); self~addressOf(p,w,ix); self~emit("B" done";"); self~place(none); self~emit("CPYBWP" p", *;"); self~place(done); return
  end; end
  self~addressOf(p,w,ix)
::method addressOf private                 /* p = the address of a field, of an element, or of *IN */
  expose fields
  use arg p,w,ix=.nil
  if w=="*IN" then do; self~emit("SETSPP" p", .INS;"); return; end
  f=fields[w]; if f~varying & f~owner==.nil & f~elements=0 & f~frame=="" then f~addressed=.true
  o=f~frame; if f~owner\==.nil then o=f~owner~frame; if o\=="" then if self~local_[o]==.nil then self~local_[o]=.array~of(self~lineNow,w~substr(w~pos("..")+2))      /* what one call owns lies still as long as the procedure never calls itself */
  if ix\==.nil then if ix~items>0 then do; if f~type=="D" | f~owner\==.nil then do; parse value self~spot(f,ix) with b "(" a ":" .; self~emit("SETSPP" p"," b";"); o=self~fresh("B"); self~emit("CPYNV" o"," a";"); self~emit("SUBN(S)" o", 1;"); self~emit("ADDSPP" p"," p"," o";"); return; end; if f~varying then call fault "NOT_MODELLED","%ADDR of an element of varying length"; self~emit("SETSPP" p"," w"("ix[1]");"); return; end
  if f~frame\=="" & f~varying then call fault "NOT_MODELLED","%ADDR of" w~substr(w~pos("..")+2)", which belongs to one call of a procedure and has a varying length","Modelled: %ADDR of such a field with STATIC, or in the main part."
  if f~type=="P" then call fault "NOT_MODELLED","%ADDR of the pointer" w; if f~deep then call fault "NOT_MODELLED","%ADDR of" w
  n=w; if f~varying then if f~owner\==.nil then n=".V."w; else if f~elements=0 then n=".VA."w; else call fault "NOT_MODELLED","%ADDR of the array" w "of varying length"; else if f~type=="D" & f~dim>0 | f~elements>0 & f~step=="" then n=".A."w; else if f~elements>0 then do; self~emit("SETSPP" p"," w"(1);"); return; end
  self~emit("SETSPP" p"," n";")
::method xMember private                   /* value IN %LIST(...), %RANGE(low : high) or an array */
  expose tk tp fields
  use arg a
  if tp>tk~items then call fault "BAD_OPERAND","IN needs %LIST, %RANGE or an array behind it"
  w=tk[tp][2]; if tk[tp][1]\=="I" then call fault "BAD_OPERAND","IN needs %LIST, %RANGE or an array behind it, and not" w; tp=tp+1; t=self~fresh("L"); hit=self~fresh("@"); out=self~fresh("@"); self~emit("CPYBLA" t', "0";')
  if w=="%LIST" | w=="%RANGE" then do
    self~xNeed("("); k=0
    do forever
      b=self~xOr; k=k+1
      if w=="%LIST" then do; self~emit("CMPBLA(B)" self~xCompare(a,"EQ",b)[2]', "1" / EQ('hit");"); end
      else do; self~emit("CMPBLA(B)" self~xCompare(a,word("NLO NHI",min(k,2)),b)[2]', "1" / NEQ('out");"); end
      if \self~xIs(":") then leave; tp=tp+1
    end
    self~xNeed(")"); if w=="%RANGE" & k\=2 then call fault "BAD_OPERAND","%RANGE with" k "argument(s); it takes 2"
    if w=="%LIST" then self~emit("B" out";")
  end
  else do
    f=self~arrayOf(w); if f==.nil then call fault "UNDEFINED_LABEL","IN:" w "is not defined"; if f~elements=0 | f~table then call fault "BAD_OPERAND","IN:" w "is no array"
    i=self~fresh("B"); top=self~fresh("@"); self~emit("CPYNV" i", 1;"); self~place(top); self~emit("CMPNV(B)" i"," self~count(f) "/ HI("out");")
    self~emit("CMPBLA(B)" self~xCompare(a,"EQ",self~xElement(f,i))[2]', "1" / EQ('hit");"); self~emit("ADDN(S)" i", 1;"); self~emit("B" top";")
  end
  self~place(hit); self~emit("CPYBLA" t', "1";'); self~place(out); return .array~of("L",t)
::method arrayOf private                   /* a field by its name; *IN is an array of 99 */
  expose fields
  use arg w
  if w\=="*IN" then return fields[w]; f=.RpgField~new; f~name=".IN"; f~type="C"; f~length=1; f~decimals=0; f~elements=99; f~store=""; return f
::method count private                     /* how many elements an array has now */
  use arg f
  if f~type=="D" & f~live=="" then return f~dim; if f~live\=="" then return ".E."f~name; if f~owner\==.nil then if f~owner~live\=="" & f~dims~items=1 then return ".E."f~owner~name
  return f~elements
::method xElement private                  /* the element at the place that a binary variable holds, as a value; a varying one is blank behind its characters */
  use arg f,i
  if f~date then return .array~of(f~dt,f~name"("i")",f~fmt)
  if f~type=="N" & pos(f~store,"WF")>0 then return self~xLoad(f,f~name"("i")")
  if f~varying then do; t=self~fresh("C",f~length); self~emit("CPYBLA" t"(1:"f~length")," f~name"("i");"); k=self~fresh("B"); self~emit("CPYNV" k", .V."f~name"("i");"); return .array~of("C",t,1,k,f~length,.nil); end
  if f~type=="N" then return self~asBinary(.RpgValue~number(f~name"("i")",f~length,f~decimals),f)
  return .array~of("C",f~name"("i")",1,f~length,f~length,.nil)
::method xFigure private                   /* *ALL'..', *HIVAL or *LOVAL as a value of the type and length of the other side */
  use arg v,r
  w=v[2]; f=.nil
  if self~xKind(r)=="N" then do
    if r~field~isA(.RpgField) then f=r~field
    if w~left(4)=="*ALL" then do; x=v[3]; if w\=="*ALL" | \x~datatype("W") then call fault "BAD_OPERAND",w"'"||x"' beside a number"; x=x~copies(r~digits%x~length+1)~left(r~digits); if r~decimals>0 then x=x~left(r~digits-r~decimals)"."||x~right(r~decimals); return self~value(x); end
    if f==.nil then call fault "NOT_MODELLED",w "beside the result of an expression"
    x=copies("9",r~digits); if pos(f~store,"IW")>0 then do; if w=="*LOVAL" then x=f~lowest; else x=f~highest; return self~value(x); end
    if r~decimals>0 then x=x~left(r~digits-r~decimals)"."||x~right(r~decimals); if w=="*LOVAL" then x="-"||x; return self~value(x)
  end
  if self~xKind(r)=="D" then do; if w~left(4)=="*ALL" then call fault "BAD_OPERAND",w "beside a date"; return .array~of("D",word('"9999-12-31" "0001-01-01"',1+(w=="*LOVAL"))); end
  if self~xKind(r)\=="C" then call fault "BAD_OPERAND",w "beside a truth"
  m=r[4]; if \m~datatype("W") then call fault "NOT_MODELLED",w "beside characters of varying length"; if m=0 then m=1
  select case w
    when "*HIVAL" then h=copies("FF",m); when "*LOVAL" then h=copies("00",m)
    when "*ALLX" then do; x=v[3]~upper; if x=="" | x~length//2=1 | x~verify("0123456789ABCDEF")>0 then call fault "BAD_OPERAND","*ALLX'"v[3]"' is no hexadecimal literal"; h=x~copies(m*2%x~length+1)~left(m*2); end
    otherwise if v[3]=="" then call fault "BAD_OPERAND","*ALL needs its characters"; h=c2x(toEbcdic(v[3]~copies(m%v[3]~length+1)~left(m)))
  end
  t=self~fresh("C",m); self~emit("CPYBLA" t"(1:"m"), X'"h"';"); return .array~of("C",t,1,m,m,.nil)
::method xSum private
  expose tk tp
  a=self~xTerm
  do while self~xIs("+") | self~xIs("-"); o=tk[tp][2]; tp=tp+1; b=self~xTerm; if pos(self~xKind(a),"PA")>0 then do; a=self~pointerSum(a,o,b); iterate; end; if pos(self~xKind(a),"DTSU")>0 | pos(self~xKind(b),"DTSU")>0 then a=self~dateSum(a,o,b); else if self~xKind(a)=="R" | self~xKind(b)=="R" then a=self~xRealOp(word("ADD SUB",1+(o=="-")),a,b); else if o=="+" & self~xKind(a)\=="N" & self~xKind(a)\=="Z" then a=self~xConcat(a,b); else a=self~xArith(a,o,b); end
  return a
::method pointerSum private
  use arg a,o,b
  if self~xKind(a)=="A" then a=self~xAddress(a); if self~xKind(b)=="A" then b=self~xAddress(b); if a[2]=="*" then call fault "BAD_OPERAND","*NULL in a sum"
  if self~xKind(b)=="P" then do; if o\=="-" | b[2]=="*" then call fault "BAD_OPERAND","the sum of two pointers"; n=self~fresh("B"); self~emit("SUBSPPFO" n"," a[2]"," b[2]";"); return .RpgValue~number(n,9,0); end
  n=self~fresh("B"); self~emit("CPYNV" n"," self~xNum(b)~text";"); if o=="-" then self~emit("NEG(S)" n";"); p=self~pointerTemp; self~emit("ADDSPP" p"," a[2]"," n";"); return .array~of("P",p)
::method xTerm private
  expose tk tp
  a=self~xPower
  do while self~xIs("*") | self~xIs("/"); o=tk[tp][2]; tp=tp+1; b=self~xPower; if self~xKind(a)=="R" | self~xKind(b)=="R" then a=self~xRealOp(word("MUL DIV",1+(o=="/")),a,b); else a=self~xArith(a,o,b); end
  return a
::method xPower private                    /* IBM: the result of ** is floating point */
  expose tp
  a=self~xUnary
  do while self~xIs("**"); tp=tp+1; a=self~xRealOp("POW",a,self~xUnary); end
  return a
::method xUnary private
  expose tp
  if self~xIs("+") then do; tp=tp+1; a=self~xUnary; if self~xKind(a)=="R" then return a; return self~xNum(a); end
  if \self~xIs("-") then return self~xPrimary
  tp=tp+1; a=self~xUnary; if self~xKind(a)=="R" then return self~xRealOp("SUB",self~value("0"),a); a=self~xNum(a); if a~constant\==.nil then do; v=.RpgValue~number("P'"||(-a~constant)"'",a~digits,a~decimals); v~constant=-a~constant; return v; end
  t=self~fresh("N",31,a~decimals); self~emit("NEG" t"," a~text";"); v=.RpgValue~number(t,a~digits,a~decimals); v~shown=a~shown; v~widest=a~widest; if self~integerOf(a)~left(1)=="S" then v~binary=self~integerOf(a); return v
::method xPrimary private
  expose tk tp fields vary procs
  if tp>tk~items then call fault "BAD_OPERAND","the expression ends where a value should stand"
  k=tk[tp][1]; w=tk[tp][2]; tp=tp+1
  if k=="N" then return self~value(w); if k=="S" then return .array~of("C","",1,w~length,max(1,w~length),w)
  if k=="O" then do; if w\=="(" then call fault "BAD_OPERAND","the expression has '"w"' where a value should stand"; v=self~xOr; self~xNeed(")"); return v; end
  if w~left(1)=="%" then return self~xBif(w)
  if self~bigFields~items>0 & k=="I" then if self~bigFields~hasIndex(self~scoped(w)) then do; ok=.false; if tp>3 then if tk[tp-2][2]=="(" & tk[tp-3][2]=="%SUBST" then ok=.true; if \ok then call fault "NOT_MODELLED",w "with more than 32,767 characters outside of %SUBST","A string of the machine has 32,767 bytes at the most."; end
  if k=="I" then do; g=self~fieldOf(w); if g\==.nil then if g~type=="K" then if g~value~left(1)=="*" then do      /* a name for *BLANK, *ZERO, *ON, *ALL'..' */
    p=g~value~pos("'"); if p=0 then w=g~value; else return .array~of("F",g~value~left(p-1),g~value~substr(p+1,g~value~length-p-1)~changestr("''","'")); end; end
  if w=="*ON" | w=="*OFF" then return .array~of("C","",1,1,1,word("1 0",1+(w=="*OFF"))); if w=="*BLANK" | w=="*BLANKS" then return .array~of("C","",1,1,1," "); if w=="*ZERO" | w=="*ZEROS" then return .array~of("Z")
  if w=="*HIVAL" | w=="*LOVAL" then return .array~of("F",w,"")
  if w=="*ALL" | w=="*ALLX" then do; if tp>tk~items then call fault "BAD_OPERAND",w "needs its characters"; if tk[tp][1]\=="S" then call fault "BAD_OPERAND",w "needs its characters"; tp=tp+1; return .array~of("F",w,tk[tp-1][2]); end
  if w=="*NONE" & tp>3 then if tk[tp-3][2]=="%CONCAT" | tk[tp-3][2]=="%CONCATARR" then return .array~of("C","",1,0,0,"")
  if w~left(5)=="*XML_" then do; k=wordpos(w~substr(6),.RpgSax~names); if k=0 then call fault "BAD_OPERAND",w "is no event of XML-SAX"; return self~value(k); end
  if w~left(1)=="*" & w~left(3)\=="*IN" & w\=="*NULL" & wordpos(w,"*DATE *DAY *MONTH *YEAR")=0 then call fault "NOT_MODELLED",w "in an expression"
  if wordpos(w,"AND OR NOT")>0 then call fault "BAD_OPERAND","the expression has" w "where a value should stand"
  g=self~fieldOf(w); if g\==.nil then if g~type=="K" then if g~value~left(2)~upper=="U'" then do; t=self~wideLiteral(g~value); t=t~substr(2,t~length-2)~changestr("''","'"); self~wideSeen=self~wideSeen+1; return .array~of("C","",1,t~length,max(1,t~length),t); end
  if w=="U" then if tp<=tk~items then if tk[tp][1]=="S" then do; t=self~wideLiteral("U'"tk[tp][2]"'"); t=t~substr(2,t~length-2)~changestr("''","'"); tp=tp+1; self~wideSeen=self~wideSeen+1; return .array~of("C","",1,t~length,max(1,t~length),t); end
  if w=="X" then if tp<=tk~items then if tk[tp][1]=="S" then do      /* X'C2': a hexadecimal literal, bytes as they are written */
    h=tk[tp][2]~upper; tp=tp+1
    if h=="" | h~length//2=1 | h~verify("0123456789ABCDEF")>0 then call fault "BAD_OPERAND","X'"h"' is no hexadecimal literal","An even number of the digits 0 to 9 and A to F stands between the apostrophes."
    t=self~fresh("C",h~length%2); self~emit("CPYBLA" t", X'"h"';"); return .array~of("C",t,1,h~length%2,h~length%2)
  end
  if pos(w~right(1),"DTZ")>0 & (w~length=1 | w~right(3)~left(2)=="..") then if tp<=tk~items then if tk[tp][1]=="S" then do; tp=tp+1; t=word("D T S",pos(w~right(1),"DTZ")); return .array~of(t,'"'self~timeLiteral(t,tk[tp-1][2])'"'); end      /* D'2024-01-31' */
  g=self~fieldOf(w); if g\==.nil then if g~type=="K" then if pos(g~value~left(2)~upper,"D'T'Z'")>0 & g~value~length>3 then do; t=word("D T S",pos(g~value~left(1)~upper,"DTZ")); return .array~of(t,'"'self~timeLiteral(t,g~value~substr(3,g~value~length-3))'"'); end      /* a named constant that is a date, a time or a timestamp */
  if (procs[w]\==.nil | self~external(w)\==.nil | self~overloaded(w)) & fields[w]==.nil then do; v=self~invoke(w); if v==.nil then call fault "BAD_OPERAND","the procedure" w "returns nothing, and stands in an expression"; return v; end
  if w=="*NULL" then return .array~of("P","*")
  f=fields[w]; if f\==.nil then if f~type=="P" & \self~xIs("(") then do; if f~owner\==.nil then if f~owner~dim>0 | f~deep | f~dims~items>0 then call fault "NOT_MODELLED","the pointer" w "inside of an array"; return .array~of("P",w); end
  f=fields[w]; if f\==.nil then if self~xIs("(") & w\=="*IN" & \f~table & (f~elements>0 | f~dim>0 | f~deep | f~struct) then do      /* an element, by one index or more */
    ix=.array~new; do forever; tp=tp+1; ix~append(self~xIndex(self~xNum(self~xOr),f,ix~items+1)); if \self~xIs(",") then leave; end; self~xNeed(")")
    return self~xPart2(f,ix)
  end
  if self~xIs("(") then do                       /* an element of an array */
    tp=tp+1; i=self~xNum(self~xOr); self~xNeed(")"); f=fields[w]; e=99; if w\=="*IN" then do; if f==.nil then call fault "UNDEFINED_LABEL",w "is not defined"; if f~elements=0 | f~table then call fault "BAD_OPERAND",w "is no array"; e=f~elements; end
    vary=1; if i~constant\==.nil then v=self~value(w","i~constant); else do; if i~decimals>0 then call fault "BAD_OPERAND","the index of" w "is no whole number"; v=self~value(w",1"); b=self~fresh("B"); self~emit("CPYNV" b"," i~text";"); v~index=b; v~text=word(w ".IN",1+(w=="*IN"))"("||b")"; end; vary=0
  end
  else do; vary=1; v=self~value(w); vary=0; end
  if v~field~isA(.RpgField) then if v~field~wide then return self~wideIn(v~field)
  if v~field~isA(.RpgField) then do; f=v~field; if f~type=="N" & pos(f~store,"WF")>0 & \v~whole then return self~xLoad(f,v~text); if f~store=="P*" then return .array~of("P",v~text); end
  if v~whole & self~each\=="" & v~field~isA(.RpgField) then return self~xPart2(v~field,.array~of(self~each))
  if v~kind=="F" then call fault "NOT_MODELLED",w "in an expression"; if v~whole then call fault "NOT_MODELLED","the whole array" w "in an expression"
  if v~kind=="N" then return v
  if v~constant\==.nil then return .array~of("C","",1,v~constant~length,max(1,v~constant~length),v~constant); if v~hex\==.nil then do; h=v~hex~string~strip~upper; if h~left(2)=="X'" then h=h~substr(3,h~length-3); t=self~fresh("C",h~length%2); self~emit("CPYBLA" t", X'"||h"';"); return .array~of("C",t,1,h~length%2,h~length%2); end
  if v~field~isA(.RpgField) then if v~field~date then return .array~of(v~field~dt,v~text,v~field~fmt)
  if v~field~isA(.RpgField) then if v~field~varying then do; if v~field~elements>0 then do; t=self~fresh("C",v~length); self~emit("CPYBLA" t"," v~text";"); return .array~of("C",t,1,".V."v~text,v~length,.nil,v~text); end; return .array~of("C",v~text,1,".V."v~field~name,v~length,.nil); end      /* an element has its own length: .V.NAME(index) */
  return .array~of("C",v~text,1,v~length,v~length,.nil)
::method xPart2 private                    /* an element of a field or of an array of structures, as a value */
  use arg f,ix
  if ix~items=1 & \f~struct then do
    i=ix[1]; if f~type=="D" then return .array~of("C",f~name"("i")",1,f~length,f~length,.nil); return self~xElement(f,i)
  end
  return self~xBytes(f,self~spot(f,ix))
::method xBytes private                    /* a value out of its bytes S(place:length) */
  use arg f,at
  if f~type=="D" | f~struct then do; parse var at b "(" a ":" n ")"; return .array~of("C",b,a,f~length,f~length,.nil); end
  if f~varying then do
    parse var at b "(" a ":" n ")"; k=self~fresh("B"); self~emit("CPYBLA" self~typed("BIN(2)",2)[1]"," b"("a":2);"); self~emit("CPYNV" k"," self~typed("BIN(2)",2)[2]";")
    if a~datatype("W") then a=a+2; else do; x=self~fresh("B"); self~emit("ADDN" x"," a", 2;"); a=x; end; return .array~of("C",b,a,k,f~length,.nil)
  end
  if f~dt\=="" then do; t=self~fresh("C",f~length); self~emit("CPYBLA" t"(1:"f~length")," at";"); return .array~of(f~dt,t"(1:"f~length")",f~fmt); end
  if f~type=="C" then do; parse var at b "(" a ":" n ")"; return .array~of("C",b,a,f~length,f~length,.nil); end
  if pos(f~store,"WF")>0 then do; t=self~fresh("C",f~size); self~emit("CPYBLA" t"(1:"f~size")," at";"); return self~xLoad(f,t"(1:"f~size")"); end
  y=self~typed(f~declared,f~size); self~emit("CPYBLA" y[1]"," at";"); t=self~fresh("N",31,f~decimals); self~emit("CPYNV" t"," y[2]";"); return self~asBinary(.RpgValue~number(t,f~length,f~decimals),f)
::method typed private                     /* a few bytes, and a number of that type lying over them */
  use arg type,size
  n=".TY."type~translate("...","(),")~space(0)~translate("X"," "); self~once(n"C","DCL DD" n"C CHAR("size") AUTO;"); self~once(n,"DCL DD" n type "DEF("n"C);"); return .array~of(n"C",n)
::method xLoad private                     /* an integer of 1 or 8 bytes as a number; floating point as 8 bytes */
  use arg f,t
  if f~store=="F" then do; if f~length=8 then return .array~of("R",t,8); self~rtPut("A",t); self~rt("WIDEN"); r=self~fresh("C",8); self~emit("CPYBLA" r"(1:8), .RT.R(1:8);"); return .array~of("R",r"(1:8)",4); end
  r=self~fresh("N",31,0)
  if f~size=1 then do
    y=self~typed("BIN(2)",2); self~emit("CPYBREP" y[1]", X'00';"); self~emit("CPYBLA" y[1]"(2:1)," t";"); self~emit("CPYNV" r"," y[2]";")
    if \f~unsigned then do; ok=self~fresh("@"); self~emit("CMPNV(B)" r", 128 / LO("ok");"); self~emit("SUBN(S)" r", 256;"); self~place(ok); end
    return self~asBinary(.RpgValue~number(r,3,0),f)
  end
  self~xLoadAreas
  self~emit("CPYBLA .TQ," t";"); self~emit("MULT" r"," word(".TQH .TQU",1+f~unsigned)", P'4294967296';"); self~emit("ADDN(S)" r", .TQL;"); long=.RpgValue~number(r,20-(\f~unsigned),0); long~binary=word("S20 U20",1+f~unsigned); return long
::method xSave private                     /* a number into an integer of 1 or 8 bytes, or any value into floating point */
  use arg f,t,v,w
  if f~store=="F" then do; r=self~xReal(v); if f~length=8 then do; self~emit("CPYBLA" t"," r[2]";"); return; end; self~rtPut("A",r[2]); self~rt("NARROW",,,"103"); self~emit("CPYBLA" t", .RT.R(1:4);"); return; end
  if self~xKind(v)=="R" then v=self~xDecimal(v,0)
  n=self~fresh("N",31,0); self~emit("CPYNV" n"," v~text";"); self~limits(f,n,w)
  if f~size=1 then do; y=self~typed("BIN(2)",2); self~emit("CPYNV" y[2]"," n";"); self~emit("CPYBLA" t"," y[1]"(2:1);"); return; end
  self~xLoadAreas; q=self~fresh("N",31,0); self~emit("DIV" q"," n", P'4294967296';"); self~emit("REM" n"," n", P'4294967296';"); ok=self~fresh("@"); self~emit("CMPNV(B)" n", 0 / NLO("ok");"); self~emit("ADDN(S)" n", P'4294967296';"); self~emit("SUBN(S)" q", 1;"); self~place(ok)
  self~emit("CPYNV" word(".TQH .TQU",1+f~unsigned)"," q";"); self~emit("CPYNV .TQL," n";"); self~emit("CPYBLA" t", .TQ;")
::method xLoadAreas private
  self~once(".TQ","DCL DD .TQ CHAR(8) AUTO;"); self~once(".TQH","DCL DD .TQH BIN(4) DEF(.TQ) POS(1);"); self~once(".TQU","DCL DD .TQU BIN(4) UNSGND DEF(.TQ) POS(1);"); self~once(".TQL","DCL DD .TQL BIN(4) UNSGND DEF(.TQ) POS(5);")
::method limits private                    /* a whole number fits into an integer, or it is status 103 */
  use arg f,n,w
  bad=self~fresh("@"); ok=self~fresh("@"); self~emit("CMPNV(B)" n", P'"f~highest"' / HI("bad");"); self~emit("CMPNV(B)" n", P'"f~lowest"' / NLO("ok");"); self~place(bad); self~message("RPG0103","The result is too large for the integer" w".",0); self~place(ok)
/* ---- the runtime: MIRPGRT and its block of 700 bytes ---- */
::method sysValue private                   /* INZ(*SYS): the date or time of the system when the program or the procedure begins */
  use arg f
  if f~aims~left(3)=="(P)" then do; self~emit("SETSPP" f~name", .PP."self~procedureOf(f~aims~substr(4))";"); return; end
  if f~aims\=="" then do; self~addressInto(f~name,f~aims); return; end
  if f~starts\==.nil then do
    c=.RpgOperation~new; c~line=0; c~one=""; c~two=""; c~result=""; c~op="EVAL"; st=f~starts
    if st[1]=="*ALL" then self~assignText(c,f~name "=" st[2]); else do; if f~live\=="" then self~assignText(c,"%ELEM("f~name") =" st~items); do i=1 to st~items; self~assignText(c,f~name"("i") =" st[i]~strip); end; end
  end
  if f~sys\==1 then return
  self~rt("DTNOW",f~dt); self~emit("CPYBLA" f~name", .RT.R(1:"f~length");")
::method rtAreas private
  expose lists
  self~program("MIRPGRT"); if self~rtMade==1 then return; self~rtMade=1
  self~once(".RT",'DCL DD .RT CHAR(700) STAT INIT(" ");')
  do x over .array~of("OP 1 10","F1 11 10","F2 21 10","A 51 200","B 251 200","R 451 250"); parse var x n a l; self~once(".RT."n,"DCL DD .RT."n "CHAR("l") DEF(.RT) POS("a");"); end
  do x over .array~of("ST 31","LA 35","LB 39","LR 43"); parse var x n a; self~once(".RT."n,"DCL DD .RT."n "BIN(4) DEF(.RT) POS("a");"); end
  lists~append("DCL OL .RTL (.RT) ARG;")
::attribute debugging private
::attribute mainProcedure private
::attribute programName private
::attribute rtMade private
::method rtPut private                     /* characters or bytes into A or B */
  use arg n,t,len=""
  self~rtAreas; self~emit("CPYBLAP .RT."n"," t', " ";'); if len\=="" then self~emit("CPYNV .RT.L"n"," len";")
::method rtNumber private                  /* a number into A or B, and its decimal positions into F2 */
  use arg n,v
  self~rtAreas; q=v~decimals; x=".RT.N"n"."q; self~once(x,"DCL DD" x "PKD(63,"q") DEF(.RT) POS("word("51 251",pos(n,"AB"))");"); self~emit("CPYNV" x"," v~text";"); return q
::method rt private
  use arg op,f1="",f2="",errors=""
  self~rtAreas; self~emit('CPYBLAP .RT.OP, "'op'", " ";'); self~emit('CPYBLAP .RT.F1, "'||left(f1,max(1,length(f1)))'", " ";'); self~emit('CPYBLAP .RT.F2, "'||left(f2,max(1,length(f2)))'", " ";'); self~emit("CPYNV .RT.ST, 0;")
  self~emit("CALLX .P.MIRPGRT, .RTL, *;")
  if errors=="" then return; ok=self~fresh("@"); self~emit("CMPNV(B) .RT.ST, 0 / EQ("ok");")
  do e over errors~makearray(" "); next=self~fresh("@"); if e\==errors~word(errors~words) then self~emit("CMPNV(B) .RT.ST," e+0 "/ NEQ("next");")
    t=word("112 113 114 102 103 105 100 101",1)
    select case e; when 112 then t="The value is no date, time or timestamp in that form."; when 113 then t="A date, time or timestamp is outside of its range."; when 114 then t="The year of the date has no place in that form."; when 102 then t="Attempt to divide by zero."; when 105 then t="A character representation of a numeric value is in error."; when 101 then t="Negative square root."; otherwise t="The result is too large."; end
    self~message("RPG0"e,t,0); if e\==errors~word(errors~words) then self~emit("B" ok";"); self~place(next)
  end
  self~place(ok)
/* ---- floating point in expressions: ("R", 8 bytes) ---- */
::method xReal private                     /* any number as floating point */
  use arg v
  if self~xKind(v)=="R" then return v; v=self~xNum(v)
  if v~constant\==.nil then return .array~of("R","X'"c2x(.RpgRuntime~toFloat(v~constant))"'",8)
  q=self~rtNumber("A",v); self~rt("FFROM",,q); return self~xRealTemp
::method xRealTemp private
  r=self~fresh("C",8); self~emit("CPYBLA" r"(1:8), .RT.R(1:8);"); return .array~of("R",r"(1:8)",8)
::method xRealOp private
  use arg op,a,b
  a=self~xReal(a); b=self~xReal(b); self~rtPut("A",a[2]); self~rtPut("B",b[2]); self~rt("F"op,,,"102 103"); return self~xRealTemp
::method xDecimal private                  /* floating point as a number with so many decimal positions, cut or half adjusted */
  use arg v,q,half=.false
  if self~xKind(v)\=="R" then return v; self~rtPut("A",v[2]); self~rt("FTO",word("C H",1+half),q,"103")
  x=".RT.NR."q; self~once(x,"DCL DD" x "PKD(63,"q") DEF(.RT) POS(451);"); t=self~fresh("N",31,q); self~emit("CPYNV" t"," x";"); return .RpgValue~number(t,63,q)
::method xKind private
  use arg v
  if v~isA(.array) then return v[1]; return "N"
::method xNum private                      /* must be a number */
  use arg v
  if self~xKind(v)=="Z" then do; z=.RpgValue~number("P'0'",1,0); z~constant=0; return z; end
  if self~xKind(v)=="R" then call fault "NOT_MODELLED","floating point where a number with decimal positions is needed","%INT, %DEC and %INTH make one of it."
  if pos(self~xKind(v),"DTSU")>0 then call fault "BAD_OPERAND","the expression calculates with a date or a duration as if it were a number","A duration is added to a date or taken from it; %DIFF gives the time between two dates."
  if self~xKind(v)\=="N" then call fault "BAD_OPERAND","the expression calculates with something that is no number"
  return v
::method xZero private                     /* *ZEROS beside another value */
  use arg other
  if self~xKind(other)=="C" then return self~xFigure(.array~of("F","*ALL","0"),other); if self~xKind(other)\=="N" & self~xKind(other)\=="R" then call fault "BAD_OPERAND","*ZEROS beside something that is no number and no characters"
  return self~xNum(.array~of("Z"))
::method xChar private                     /* must be characters; a truth is one character */
  use arg v
  if self~xKind(v)=="L" then return .array~of("C",v[2],1,1,1,.nil)
  if self~xKind(v)=="F" then call fault "NOT_MODELLED",v[2] "inside an expression","Modelled: *ALL'..', *HIVAL and *LOVAL as the whole value of an assignment, or beside a comparison."
  if pos(self~xKind(v),"DTSU")>0 then call fault "BAD_OPERAND","the expression has a date or a duration where characters should stand","%CHAR makes characters of a date."
  if self~xKind(v)\=="C" then call fault "BAD_OPERAND","the expression has a number where characters should stand"
  return v
::method xBool private                     /* must be a truth: a comparison, or an indicator */
  use arg v
  if self~xKind(v)=="L" then return v[2]
  if self~xKind(v)=="C" then if v[5]=1 & v[6]==.nil then return self~xFixed(v)
  if self~xKind(v)=="C" then if v[5]=1 then if v[6]==1 | v[6]==0 then return self~xFixed(v)      /* IBM's own example: DOW '1' */
  call fault "BAD_OPERAND","the expression is no condition","A comparison, an indicator, or these with AND, OR and NOT."
::method xArith private                    /* IBM's table of the precision of a result, with 63 digits at most.  What %EDITC, %EDITW, %CHAR, %LEN and %DECPOS show of it follows DECPREC */
  use arg a,o,b
  a=self~xNum(a); b=self~xNum(b); p=self~precision(o,a~digits,a~decimals,b~digits,b~decimals,63,self~least); l=p[1]; d=p[2]; if p[3] & self~precisely==1 & self~least==.nil then call fault "NOT_MODELLED","EXPROPTS(*RESDECPOS) for an expression of more than 63 digits outside of an assignment"
  x=a~text; y=b~text; if (o=="+" | o=="-") & max(a~digits-a~decimals,b~digits-b~decimals)+max(a~decimals,b~decimals)>63 then do; if a~decimals>d then do; x=self~fresh("N",31,d); self~emit("CPYNV" x"," a~text";"); end; if b~decimals>d then do; y=self~fresh("N",31,d); self~emit("CPYNV" y"," b~text";"); end; end
  loud=(p[4]>63-d)                               /* digits at the front can be lost: that is status 103 here.  In the operations of the fixed form it is no error, and the program ignores it everywhere else */
  r=self~fresh("N",31,d); if loud then do; self~emit("MODEXCPD .SIZE, X'2000', X'01';"); end; self~emit(word("ADDN SUBN MULT DIV",pos(o,"+-*/")) r"," x"," y";"); if loud then self~emit("MODEXCPD .SIZE, X'0000', X'01';"); v=.RpgValue~number(r,l,d)
  /* the precision for showing: the same table with 30 digits, or 31, or what DECPREC says */
  if o\=="/" then do; i=self~integerOf(a); j=self~integerOf(b); if i\=="" & j\=="" & (a~constant==.nil | b~constant==.nil) then do      /* IBM: with an integer in it the result is an integer, otherwise unsigned; such a value is always kept in 8 bytes, and INTPREC says with how many digits it is used */
    i=word("U S",1+(i~left(1)=="S" | j~left(1)=="S"))||max(i~substr(2),j~substr(2),10+10*(self~longIntegers==1)); v~binary=i; u=(i~left(1)=="U")
    if l>=19+u | u & o=="-" then do; ok=self~fresh("@"); bad=self~fresh("@"); if l>=19+u then self~emit("CMPNV(B)" r", P'"word("9223372036854775807 18446744073709551615",1+u)"' / HI("bad");"); self~emit("CMPNV(B)" r", P'"word("-9223372036854775808 0",1+u)"' / NLO("ok");"); self~place(bad); self~message("RPG0103","The target for a numeric operation is too small to hold the result.",0); self~place(ok); end
  end; end
  e=a~shown; f=b~shown; if e==.nil then e=.array~of(a~digits,a~decimals); if f==.nil then f=.array~of(b~digits,b~decimals); m=self~showing; w=max(e[1],f[1]); if a~widest\==.nil then w=max(w,a~widest); if b~widest\==.nil then w=max(w,b~widest); v~widest=w
  m=max(m,min(w,31)); if w>31 then m=63; p=self~precision(o,e[1],e[2],f[1],f[2],m,.nil); v~shown=.array~of(p[1],p[2]); if v~binary\=="" then v~shown=.array~of(v~binary~substr(2),0); return v
::method precision private                 /* operation, digits and decimal positions of both, the limit, and the decimal positions that are kept -> digits, decimal positions, were any cut?, the most digits before the point */
  use arg o,l1,d1,l2,d2,m,least
  i1=l1-d1; i2=l2-d2
  select case o
    when "+","-" then do; natural=max(d1,d2); t=min(max(i1,i2)+1,m); d=min(natural,m-t); end
    when "*" then do; natural=d1+d2; t=min(i1+i2,m); d=min(natural,m-t); if least==.nil then return .array~of(min(l1+l2,m),d,d<natural,i1+i2); end
    otherwise do; natural=m; t=min(i1+d2,m); d=max(m-(i1+d2),0); if least==.nil then return .array~of(m,d,.true,i1+d2); end
  end
  if least\==.nil then d=max(d,min(natural,least)); most=max(i1,i2)+1; if o=="*" then most=i1+i2; if o=="/" then most=i1+d2; return .array~of(min(m,t+d),d,d<natural,most)
::method asBinary private                  /* a number that comes from a field: an integer stays one */
  use arg v,f
  if pos(f~store,"IW")>0 then v~binary=word("S U",1+f~unsigned)||word("10 20",1+(f~length>10)); return v
::method integerOf private                 /* S and U, signed and unsigned, with 10 or 20 digits; "" is something else */
  use arg v
  if v~binary\=="" then return v~binary; k=v~constant; numeric digits 40; if k\==.nil then do; if v~decimals>0 | \k~datatype("W") | k>18446744073709551615 | k<-9223372036854775808 then return ""; return word("U S",1+(k<0))||word("10 20",1+(v~digits>10)); end
  f=v~field; if f==.nil then return ""; if \f~isA(.RpgField) then return ""; if f~store\=="I" | f~type\=="N" then return ""; return word("S U",1+f~unsigned)||word("10 20",1+(f~length>10))
::attribute longIntegers private           /* INTPREC(20) */
::attribute least private                  /* EVAL(R): the decimal positions of the result, which no intermediate result goes below; else .nil */
::method swapTable private
  t=""; do i=0 to 255; c=i; if i=75 then c=107; if i=107 then c=75; t=t||d2x(c,2); end; self~once(".SWAP","DCL DD .SWAP CHAR(256) STAT INIT(X'"t"');"); return ".SWAP"
::attribute point private                  /* DECEDIT: . or , with a 0 before it when a number below 1 shows that 0 */
::attribute showing private                /* DECPREC: 30, 31 or 63 */
::method xCharOf private                    /* %CHAR of a value: a number as its digits, without leading zeros, a minus in front, the decimal point of the field; a date in its form */
  use arg v,form
  if pos(self~xKind(v),"DTS")>0 then return self~dateChars(v,form); if form\=="" then call fault "BAD_OPERAND","%CHAR with the form" form "of something that is no date"; if self~xKind(v)=="R" then if v[2]==self~rooted then call fault "NOT_MODELLED","%CHAR of %SQRT of a decimal number","IBM: the result is packed decimal; its pages do not say with how many positions. Put it into a field first, or take %CHAR(%DEC(%SQRT(..) : digits : decimals))."; if self~xKind(v)=="R" then do; self~rtPut("A",v[2]); self~rt("FTEXT",v[3]); r=self~fresh("C",23); k=self~fresh("B"); self~emit("CPYBLA" r"(1:23), .RT.R(1:23);"); self~emit("CPYNV" k", .RT.LR;"); return .array~of("C",r,1,k,23,.nil); end; if self~xKind(v)=="C" | self~xKind(v)=="L" then return self~xChar(v); v=self~xShown(self~xNum(v))
  if self~point\=="." & v~decimals>0 then call fault "NOT_MODELLED","%CHAR of a number with decimal positions, and DECEDIT('"self~point"')","IBM's pages that are at hand do not say whether %CHAR follows DECEDIT. %EDITC does."
  e=self~edited(v,"3"); w=e[2]; r=e[1]~left(e[1]~pos("(")-1); t=self~fresh("C",w+1); p=self~fresh("B"); n=self~fresh("B"); plus=self~fresh("@")
  self~emit("CPYBLA" t'(1:1), " ";'); self~emit("CPYBLA" t"(2:"w")," r"(1:"w");"); self~emit("VERIFY" p"," t"(1:"w+1'), " ";')
  self~emit("CMPNV(B)" v~text", 0 / NLO("plus");"); self~emit("SUBN(S)" p", 1;"); self~emit("CPYBLA" t"("p':1), "-";'); self~place(plus)
  self~emit("SUBN" n"," w+2"," p";"); return .array~of("C",t,p,n,w+1,.nil)
::method xShown private                    /* a number as an expression shows it */
  use arg v
  if v~shown==.nil then return v; if v~widest>31 & self~showing<63 then call fault "NOT_MODELLED","to show an expression with" v~widest "digits","IBM's pages that are at hand do not say how DECPREC(30), which is the default, shows it.  With CTL-OPT DECPREC(63) it is shown with up to 63 digits."
  l=v~shown[1]; d=v~shown[2]; if v~binary\=="" & v~digits>l then do; ok=self~fresh("@"); bad=self~fresh("@"); self~emit("CMPNV(B)" v~text", P'"copies(9,l)"' / HI("bad");"); self~emit("CMPNV(B)" v~text", P'-"copies(9,l)"' / NLO("ok");"); self~place(bad); self~message("RPG0103","The target for a numeric operation is too small to hold the result.",0); self~place(ok); end; if l=v~digits & d=v~decimals then return v; if d=v~decimals then return .RpgValue~number(v~text,l,d)
  t=self~fresh("N",31,d); self~emit("CPYNV" t"," v~text";"); return .RpgValue~number(t,l,d)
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
  hang=self~fresh("L"); if self~parted then self~emit("CPYBLA" hang', "0";'); empty=self~fresh("@"); if (self~parted | self~blankIsZero) & name=="%FLOAT" then call fault "NOT_MODELLED","%FLOAT of characters together with EXPROPTS(*ALWBLANKNUM) or EXPROPTS(*USEDECEDIT)"
  self~emit("CPYBREP" t"(1:"m'), " ";'); self~emit("CPYNV" i", 0;"); self~emit("CPYNV" j", 0;"); self~emit("CPYNV" after", 0;"); self~emit("CPYBLA" sg', " ";')
  self~place(loop); self~emit("ADDN" i"," i", 1;"); self~emit("CMPNV(B)" i"," m "/ HI("done");"); self~emit("CMPBLA(B)" src"("i':1), " " / EQ('loop");")
  self~emit("CMPNV(B)" after", 0 / NEQ("bad");")                       /* something stands behind the sign that follows the digits */
  self~emit("CMPBLA(B)" src"("i':1), "-" / EQ('sign");"); self~emit("CMPBLA(B)" src"("i':1), "+" / EQ('sign");")
  if self~parted then do                     /* IBM: a separator stands between two digits, before or behind the decimal point; blanks count for nothing */
    point=self~point~right(1); sep=word(", .",1+(point==",")); plain=self~fresh("@"); last=self~fresh("L"); dot=self~fresh("@"); self~emit("CMPBLA(B)" src"("i':1), "'sep'" / NEQ('plain");"); self~emit("CMPNV(B)" j", 0 / EQ("bad");"); self~emit("CMPBLA(B)" t"("j':1), "'point'" / EQ('bad");"); self~emit("CMPBLA(B)" hang', "1" / EQ('bad");"); self~emit("CPYBLA" hang', "1";'); self~emit("B" loop";")
    self~place(plain); self~emit("CMPBLA(B)" src"("i':1), "'point'" / NEQ('dot");"); self~emit("CMPBLA(B)" hang', "1" / EQ('bad");"); self~place(dot); self~emit("CPYBLA" hang', "0";')
  end
  self~emit("ADDN" j"," j", 1;"); self~emit("CPYBLA" t"("j":1)," src"("i":1);"); self~emit("B" loop";")
  self~place(sign); self~emit("CMPBLA(B)" sg', " " / NEQ('bad");"); self~emit("CPYBLA" sg"," src"("i":1);"); self~emit("CMPNV(B)" j", 0 / EQ("loop");"); self~emit("CPYNV" after", 1;"); self~emit("B" loop";")
  self~place(done); if self~parted then self~emit("CMPBLA(B)" hang', "1" / EQ('bad");")
  if self~blankIsZero then do; self~emit("CMPNV(B)" j", 0 / NEQ("empty");"); self~emit("CMPBLA(B)" sg', " " / NEQ('bad");"); self~emit("CPYNV" r", 0;"); self~emit("B" ok";"); self~place(empty); end
  self~emit("CMPNV(B)" j", 0 / EQ("bad");")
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
::method aheadIn private
  use arg a; if a["varying"]\==.true then return 0; if a["ahead"]==.nil then return 2; return a["ahead"]
::method aheadOf private                   /* VARYING, VARYING(2), VARYING(4) -> the bytes of the length */
  use arg nm,n,v
  v=v~string~strip; if v=="" | v=="1" then return 2+2*(n>65535); if v\=="2" & v\=="4" then call fault "BAD_OPERAND","VARYING("v") for" nm,"The length takes 2 or 4 bytes."
  if v=2 & n>65535 then call fault "BAD_OPERAND","VARYING(2) for" nm "with" n "characters","Two bytes hold a length of up to 65,535."; return v
::method longest private                       /* the longest string: what programs that QPRCRTPG makes have, and what ILE RPG has */
  expose four; return word("32767 16773104",1+(four==.true))
::method xConcat private
  use arg a,b
  a=self~xChar(a); b=self~xChar(b); m=a[5]+b[5]; top=self~longest; if m>top & (\a[4]~datatype("W") | \b[4]~datatype("W")) then m=top; if m>top then call fault "NOT_MODELLED","characters of" m "places in an expression","A string of the machine has" top "bytes at the most."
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
  expose tk tp procs fields files scope
  use arg name
  if wordpos(name,"%XFOOT %CONCATARR %MAXARR %MINARR %LOOKUP %LOOKUPNE %LOOKUPLT %LOOKUPLE %LOOKUPGT %LOOKUPGE %ELEM")>0 then do; n=self~xInner(name); if name=="%ELEM" & n\==.nil then return self~value(n); end
  if wordpos(name,"%REPLACE %SCANRPL %SCANR %SCAN %CONCAT %XFOOT")>0 then return self~xText(name)
  if wordpos(name,"%DATE %TIME %TIMESTAMP %DAYS %MONTHS %YEARS %HOURS %MINUTES %SECONDS %MSECONDS %DIFF %SUBDT")>0 then return self~xDate(name)
  if (name=="%DEC" | name=="%INT") & tp+3<=tk~items then do      /* %DEC(date : *FORM) */
    at=tp; depth=0; do k=tp to tk~items; if tk[k][1]=="S" then iterate; if tk[k][2]=="(" then depth=depth+1; if tk[k][2]==")" then do; depth=depth-1; if depth=0 then leave; end; if tk[k][2]==":" & depth=1 then if k<tk~items then if tk[k+1][1]=="I" & tk[k+1][2]~left(1)=="*" then do; self~xNeed("("); v=self~xOr; f=self~xForm(name); self~xNeed(")"); g=self~xKind(v); if pos(g,"DTS")=0 | name=="%INT" then call fault "BAD_OPERAND",name "with the form" f; w=.RpgRuntime~form(g,f); if w==.nil then call fault "BAD_OPERAND",name "with the form" f; if w[1]=="*USA" & g=="T" then call fault "BAD_OPERAND","%DEC of a time in the form *USA"; v=self~dateChars(v,w[1]"0"); return self~digitsOf(v[2]"(1:"v[4]")",v[4]); end; end
  end
  if wordpos(name,"%DIV %REM %INT %INTH %DEC %DECH %DECPOS %MIN %MAX %CHECK %CHECKR %UNS %UNSH")>0 then do; v=self~xMore(name); if wordpos(name,"%INT %INTH %UNS %UNSH")>0 then v~binary=word("S U",1+(name~left(4)=="%UNS"))||word("10 20",1+(v~digits>10)); return v; end
  if name=="%EOF" | name=="%FOUND" | name=="%EQUAL" then do          /* of the last READC or CHAIN of a subfile record */
    of=""; if self~xIs("(") then do; tp=tp+1; if \self~xIs(")") then do; of=tk[tp][2]~upper; tp=tp+1; end; self~xNeed(")"); end
    v=word(".EOF .FND .EQU",wordpos(name,"%EOF %FOUND %EQUAL")); fo=.nil; if of\=="" then fo=files[of]      /* with the name of a disk file: of that file */
    if fo\==.nil then if fo~device=="DISK" then v=v"."fo~name; self~once(v,'DCL DD' v 'CHAR(1) STAT INIT("0");'); return .array~of("C",v,1,1,1,.nil)
  end
  if name=="%ROOM" then do; self~xNeed("("); w=tk[tp][2]; tp=tp+1; self~xNeed(")"); g=self~fieldOf(w); if g==.nil then call fault "UNDEFINED_LABEL",w "is not defined"; if g~live=="VAR" then return .RpgValue~number(".E."g~name,9,0); return self~value(max(g~elements,g~dim)); end      /* how many elements %SPLIT can fill */
  if name=="%UCS2" then do; self~xNeed("("); r=self~xOr; if self~xIs(":") then do; tp=tp+1; if wordpos(tk[tp][2],"13488 1200")=0 then call fault "NOT_MODELLED","%UCS2 with the CCSID" tk[tp][2]; tp=tp+1; end; self~xNeed(")"); self~wideSeen=self~wideSeen+1; if self~xKind(r)\=="C" then call fault "BAD_OPERAND","%UCS2 takes characters"; return r; end
  if name=="%NULLIND" then do; self~xNeed("("); tk[tp]=.array~of("I",self~nullName(tk[tp][2])); v=self~xOr; self~xNeed(")"); return v; end
  if name=="%LEFT" | name=="%RIGHT" | name=="%XLATE" then return self~xString(name)
  if name=="%UPPER" | name=="%LOWER" then return self~xCase(name)
  if name=="%HIVAL" | name=="%LOVAL" then do    /* of a variable: the highest or lowest value that it can hold; of an enumeration the free form has put the constant here */
    self~xNeed("("); at=tp; v=self~xOr; self~xNeed(")"); if tk[at][1]\=="I" | tk[at][2]~left(1)=="%" | tk[at][2]~left(1)=="*" then call fault "BAD_OPERAND",name "takes the name of a variable or of an enumeration"; if pos(self~xKind(v),"NCD")=0 then call fault "NOT_MODELLED",name "of this type"
    f=self~fieldOf(tk[at][2]); if f\==.nil then if f~type=="N" then do; if pos(f~store,"IW")>0 then do; if name=="%HIVAL" then return self~value(f~highest); return self~value(f~lowest); end; if f~store=="F" then call fault "NOT_MODELLED",name "of a float"; x=copies("9",f~length); if f~decimals>0 then x=x~left(f~length-f~decimals)"."||x~right(f~decimals); if name=="%LOVAL" then x="-"||x; return self~value(x); end
    return self~xFigure(.array~of("F","*"name~substr(2),""),v)
  end
  if wordpos(name,"%FLOAT %SQRT %EDITFLT")>0 then do
    self~xNeed("("); v=self~xOr; self~xNeed(")"); real=(self~xKind(v)=="R")
    if name=="%FLOAT" & self~xKind(v)=="C" then do; if self~parted | self~blankIsZero then call fault "NOT_MODELLED","%FLOAT of characters together with EXPROPTS(*ALWBLANKNUM) or EXPROPTS(*USEDECEDIT)"; self~rtPut("A",self~xFixed(v),v[4]); self~rt("FREAD",,,"103 105"); return self~xRealTemp; end
    v=self~xReal(v); if name=="%FLOAT" then return v; if name=="%SQRT" then do; self~rtPut("A",v[2]); self~rt("FSQRT",,,"101"); r=self~xRealTemp; if \real then self~rooted=r[2]; return r; end
    self~rtPut("A",v[2]); self~rt("FTEXT",v[3]); r=self~fresh("C",23); k=self~fresh("B"); self~emit("CPYBLA" r"(1:23), .RT.R(1:23);"); self~emit("CPYNV" k", .RT.LR;"); return .array~of("C",r,1,k,23,.nil)
  end
  if name=="%EDITW" then return self~xEditWord
  if name=="%SUBARR" then return self~xSubArray
  if name=="%SHTDN" then do; if self~xIs("(") then do; tp=tp+1; self~xNeed(")"); end; t=self~fresh("L"); self~emit("CPYBLA" t', "0";'); return .array~of("L",t); end      /* nobody ends this system, its subsystem or this job */
  if name=="%OPEN" then do; self~xNeed("("); w=tk[tp][2]; tp=tp+1; self~xNeed(")"); f=files[w]; if f==.nil then call fault "UNDEFINED_LABEL","%OPEN:" w "is no file of this program"; if f~device\=="DISK" then return .array~of("C","",1,1,1,"1"); return self~xOpened(f); end
  if name=="%OCCUR" then do; self~xNeed("("); w=tk[tp][2]; tp=tp+1; self~xNeed(")"); f=fields[w]; if f==.nil then call fault "UNDEFINED_LABEL","%OCCUR:" w "is not defined"; if f~type\=="D" | f~occurs=0 then call fault "BAD_OPERAND",w "has no occurrences"; return .RpgValue~number(".K."w,9,0); end
  if name=="%CONCATARR" then return self~xConcatArray
  if name=="%SCANSET" then do                    /* for %SPLIT: the first place that holds one of these characters, or 0 */
    self~xNeed("("); c=self~xChar(self~xOr); self~xNeed(":"); v=self~xRun(self~xOr); self~xNeed(")"); if \c[4]~datatype("W") then call fault "NOT_MODELLED","%SPLIT with separators whose length the program finds while it runs"; list=self~xFixed(c); i=self~fresh("B"); r=self~fresh("B"); f=self~fresh("B"); top=self~fresh("@"); out=self~fresh("@"); self~emit("CPYNV" r", 0;"); self~emit("CPYNV" i", 1;"); self~place(top); self~emit("CMPNV(B)" i"," v[2] "/ HI("out");"); hit=self~fresh("@"); self~emit("VERIFY" f"," v[1]"("i":1)," list";"); self~emit("CMPNV(B)" f", 0 / EQ("hit");"); self~emit("ADDN(S)" i", 1;"); self~emit("B" top";"); self~place(hit); self~emit("CPYNV" r"," i";"); self~place(out); return .RpgValue~number(r,9,0)
  end
  if name=="%STR" then return self~xString0
  if name=="%ALLOC" | name=="%REALLOC" then return self~xAlloc(name)
  if wordpos(name,"%BITAND %BITOR %BITXOR %BITNOT")>0 then return self~xBits(name)
  if wordpos(name,"%PASSED %OMITTED %PARMNUM")>0 then return self~xPassed(name)
  if wordpos(name,"%MAXARR %MINARR %LOOKUPLT %LOOKUPLE %LOOKUPGT %LOOKUPGE")>0 then return self~xArray(name)
  if name=="%LOOKUP" then return self~xLookup("EQ"); if name=="%LOOKUPNE" then return self~xLookup("NEQ")
  if wordpos(name,"%TLOOKUP %TLOOKUPLT %TLOOKUPLE %TLOOKUPGT %TLOOKUPGE")>0 then return self~xTableLookup(name)
  if name=="%PADDR" then do                      /* a pointer to a procedure of this source: the place of one byte that stands for it */
    self~xNeed("("); w=tk[tp][2]; if tk[tp][1]=="S" then w=w~upper; tp=tp+1; self~xNeed(")"); w=self~procedureOf(w); p=self~pointerTemp; self~emit("SETSPP" p", .PP."w";"); return .array~of("P",p)
  end
  if name=="%ADDR" then do                       /* the place of a field */
    self~xNeed("("); if tp>tk~items then call fault "BAD_OPERAND","%ADDR needs a name"; w=tk[tp][2]; tp=tp+1; f=fields[w]; if tk[tp-1][1]\=="I" | (f==.nil & w\=="*IN") then call fault "UNDEFINED_LABEL","%ADDR:" w "is not defined"
    ix=.array~new; if self~xIs("(") & f\==.nil then do; do forever; tp=tp+1; ix~append(self~xIndex(self~xNum(self~xOr),f,ix~items+1)); if \self~xIs(",") then leave; end; self~xNeed(")"); end; if self~xIs(":") then call fault "NOT_MODELLED","%ADDR("w ": *DATA)"; self~xNeed(")"); return .array~of("A",w,ix)
  end
  if name=="%PROC" then do; if self~xIs("(") then do; tp=tp+1; self~xNeed(")"); end; w=scope; if w=="" then w=self~programName; return .array~of("C","",1,w~length,w~length,w); end
  if name=="%PARMS" then do                      /* how many parameters the caller passed to the program */
    if self~xIs("(") then do; tp=tp+1; self~xNeed(")"); end
    if scope\=="" then if procs[scope]~extra then do; t=self~fresh("B"); self~emit("ADDN" t", .NP."scope", 1;"); return .RpgValue~number(t,9,0); end      /* IBM: with RTNPARM the returned value is one more parameter, the first one */
    if scope\=="" then return .RpgValue~number(".NP."scope,9,0)
    t=self~fresh("B"); self~emit("STPLLEN" t";"); return .RpgValue~number(t,9,0)
  end
  if name=="%ERROR" then do; if self~xIs("(") then do; tp=tp+1; self~xNeed(")"); end; self~once(".ERR",'DCL DD .ERR CHAR(1) STAT INIT("0");'); return .array~of("C",".ERR",1,1,1,.nil); end
  if name=="%STATUS" then if tp<tk~items then if self~xIs("(") & tk[tp+1][2]\==")" then do; tp=tp+1; w=tk[tp][2]; g=files[w]; if g==.nil then call fault "UNDEFINED_LABEL","%STATUS:" w "is no file of this program"; tp=tp+1; self~xNeed(")"); self~once(".SF."w,"DCL DD .SF."w "BIN(4) STAT INIT(0);"); return .RpgValue~number(".SF."w,5,0); end
  if name=="%STATUS" then do; if self~xIs("(") then do; tp=tp+1; self~xNeed(")"); end; self~statusField; return .RpgValue~number(".ST",5,0); end
  if wordpos(name,"%TRIM %TRIML %TRIMR %SUBST %ABS %LEN %SCAN %EDITC %CHAR %ELEM %SIZE")=0 then call fault "NOT_MODELLED","the built-in function" name,"Modelled: %TRIM %TRIML %TRIMR %SUBST %ABS %LEN %SIZE %ELEM %SCAN %EDITC %CHAR %STATUS %DIV %REM %INT %INTH %DEC %DECH %DECPOS %MIN %MAX %CHECK %CHECKR %DATE %DAYS %MONTHS %YEARS %DIFF %SUBDT %REPLACE %SCANRPL %SCANR %CONCAT %XFOOT %LEFT %RIGHT %XLATE %UPPER %LOWER %UNS %UNSH %MAXARR %MINARR %LOOKUP %LOOKUPxx %TLOOKUP."
  self~xNeed("(")
  if name=="%ELEM" | name=="%SIZE" then do
    if tp>tk~items then call fault "BAD_OPERAND",name "needs a name"; w=tk[tp][2]; if tk[tp][1]=="S" & name=="%SIZE" then do; n=tk[tp][2]~length; tp=tp+1; self~xNeed(")"); return self~value(n); end
    tp=tp+1; f=self~arrayOf(w); if tk[tp-1][1]\=="I" | f==.nil then call fault "UNDEFINED_LABEL",name":" w "is not defined"
    if f~type=="K" & name=="%SIZE" then do; v=f~value; if v~left(1)=="'" then n=v~length-2; else if v~datatype("N") then n=v~changestr(".","")~changestr("-","")~length%2+1; else call fault "NOT_MODELLED","%SIZE of the constant" w; self~xNeed(")"); return self~value(n); end
    if self~xIs("(") & name=="%SIZE" then do; depth=0; do until depth=0; if tp>tk~items then call fault "BAD_OPERAND","%SIZE:" w "has a bracket that is not closed"; if tk[tp][1]\=="S" then do; if tk[tp][2]=="(" then depth=depth+1; if tk[tp][2]==")" then depth=depth-1; end; tp=tp+1; end; end      /* the index says nothing about the size */
    all=""; if self~xIs(":") then do; tp=tp+1; all=tk[tp][2]; tp=tp+1; end; self~xNeed(")"); many=max(f~dim,f~elements); times=0; if f~type=="D" & many=0 then if f~occurs~datatype("W") then times=f~occurs; if times>0 then many=times
    if name=="%ELEM" then do
      if times>0 & all=="" then return self~value(times)
      if many=0 then call fault "BAD_OPERAND","%ELEM:" w "is no array"; if all\=="" then do; if all\=="*MAX" & all\=="*ALLOC" then call fault "BAD_OPERAND","%ELEM(" w ":" all")"; return self~value(many); end
      n=self~count(f); if n~datatype("W") then return self~value(n); return .RpgValue~number(n,9,0)
    end
    if all\=="" & all\=="*ALL" then call fault "BAD_OPERAND","%SIZE(" w ":" all")"; n=f~native; if f~type=="D" then do; self~layoutKnown(f); n=f~length; end; if f~dt=="D" then n=self~dateSize(f); if all=="*ALL" then n=n*max(1,many); return self~value(n)
  end
  a=.array~new; form=""; do forever; a~append(self~xOr); if name=="%CHAR" & self~xIs(":") then do; form=self~xForm(name); leave; end; if name=="%LEN" & self~xIs(":") then do; tp=tp+1; if \self~xIs("*MAX") then call fault "BAD_OPERAND","%LEN with" tk[tp][2]; tp=tp+1; form="*MAX"; leave; end; if name=="%EDITC" & a~items=2 & self~xIs(":") then do; tp=tp+1; form=tk[tp][2]; tp=tp+1; leave; end; if self~xIs(":") then do; tp=tp+1; iterate; end; leave; end; self~xNeed(")")
  most=word("0 2 2 2 3 1 1 2 3 1",1+wordpos(name,"%TRIM %TRIML %TRIMR %SUBST %ABS %LEN %SCAN %EDITC %CHAR")); if most=0 then call fault "NOT_MODELLED","the built-in function" name,"Modelled: %TRIM %TRIML %TRIMR %SUBST %ABS %LEN %SIZE %ELEM %SCAN %EDITC %CHAR %STATUS %DIV %REM %INT %INTH %DEC %DECH %DECPOS %MIN %MAX %CHECK %CHECKR %DATE %DAYS %MONTHS %YEARS %DIFF %SUBDT %REPLACE %SCANRPL %SCANR %CONCAT %XFOOT %LEFT %RIGHT %XLATE %UPPER %LOWER %UNS %UNSH %MAXARR %MINARR %LOOKUP %LOOKUPxx %TLOOKUP."
  if a~items>most | name=="%SUBST" & a~items<2 | wordpos(name,"%SCAN %EDITC")>0 & a~items<2 then call fault "BAD_OPERAND",name "with" a~items "argument(s)"
  select case name
    when "%ABS" then do; if self~xKind(a[1])=="R" then do; t=self~fresh("C",8); self~emit("CPYBLA" t"(1:8)," a[1][2]";"); self~emit("ANDSTR(S)" t"(1:1), X'7F';"); return .array~of("R",t"(1:8)"); end; v=self~xNum(a[1]); if v~constant\==.nil then return self~value(v~constant~abs); t=self~fresh("N",31,v~decimals); plus=self~fresh("@"); self~emit("CPYNV" t"," v~text";"); self~emit("CMPNV(B)" t", 0 / NLO("plus");"); self~emit("NEG(S)" t";"); self~place(plus); w=.RpgValue~number(t,v~digits,v~decimals); w~shown=v~shown; w~widest=v~widest; if self~integerOf(v)\=="" then w~binary="U"self~integerOf(v)~substr(2); return w; end
    when "%CHAR" then return self~xCharOf(a[1],form)
    when "%LEN" then do; v=a[1]; if form=="*MAX" then return self~value(self~xChar(v)[5]); if self~xKind(v)=="N" then return self~value(self~xShown(v)~digits); v=self~xChar(v); if v[4]~datatype("W") then return self~value(v[4]); return .RpgValue~number(v[4],9,0); end
    when "%SCAN" then do; x=self~xChar(a[1]); y=self~xChar(a[2]); if \x[4]~datatype("W") | \y[4]~datatype("W") then call fault "NOT_MODELLED","%SCAN with characters whose length the program finds while it runs"; if x[4]=0 then call fault "BAD_OPERAND","%SCAN for nothing"; n=self~fresh("B"); self~emit("SCAN" n"," self~xFixed(y)"," self~xFixed(x)";"); return .RpgValue~number(n,9,0); end
    when "%EDITC" then do; v=self~xShown(self~xNum(a[1])); x=self~xChar(a[2]); if x[6]==.nil then call fault "BAD_OPERAND","the edit code of %EDITC is a literal"; if x[6]~length\=1 then call fault "BAD_OPERAND","'"||x[6]"' is no edit code"; e=self~edited(v,x[6]~upper); if form\=="" then return self~xFilled(e,form,v,x[6]~upper); return .array~of("C",e[1]~left(e[1]~pos("(")-1),1,e[2],e[2],.nil); end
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
    otherwise if a~items=2 then return self~xTrimOf(name,a); else do                               /* the three that take blanks away */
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
    if tp>tk~items then call fault "BAD_OPERAND","%XFOOT needs an array"; w=tk[tp][2]; g=fields[w]; if tk[tp][1]\=="I" | \(tp<tk~items & tk[min(tp+1,tk~items)][2]==")") | w~left(1)=="%" then return self~xFootOf; tp=tp+1; self~xNeed(")")
    if g==.nil then call fault "UNDEFINED_LABEL",w "is not defined"; if g~elements=0 | g~type\=="N" then call fault "BAD_OPERAND","%XFOOT adds up an array of numbers, and" w "is none"
    if pos(g~store,"WF")>0 | g~live\=="" then do; tp=tp-2; return self~xFootOf; end
    t=self~fresh("N",31,g~decimals); i=self~fresh("B"); top=self~fresh("@"); self~emit("CPYNV" t", 0;"); self~emit("CPYNV" i", 1;"); self~place(top); self~emit("ADDN(S)" t"," g~name"("i");"); self~emit("ADDN(S)" i", 1;"); self~emit("CMPNV(B)" i"," g~elements "/ NHI("top");")
    return .RpgValue~number(t,min(63,g~length+g~elements~length),g~decimals)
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
      if name=="%SCAN" then do      /* dev108: one instruction of the machine, and no loop */
        self~emit("CMPNV(B)" ln"," x[2] "/ LO("done");"); self~emit("SCAN" r"," y[1]"("st":"||ln")," x[1]"(1:"||x[2]");"); self~emit("CMPNV(B)" r", 0 / EQ("done");")
        if st\==1 then do; self~emit("ADDN(S)" r"," st";"); self~emit("SUBN(S)" r", 1;"); end; self~place(done); return .RpgValue~number(r,9,0)
      end
      self~emit("ADDN" last"," st"," ln";"); self~emit("SUBN(S)" last"," x[2]";")               /* the last place where they can begin */
      self~emit("CPYNV" i"," last";")
      self~place(top); self~emit("CMPNV(B)" i"," st "/ LO("done");")
      self~emit("CMPBLA(B)" y[1]"("i":"||x[2]")," x[1]"(1:"||x[2]") / EQ("hit");"); self~emit("SUBN(S)" i", 1;"); self~emit("B" top";")
      self~place(hit); self~emit("CPYNV" r"," i";"); self~place(done); return .RpgValue~number(r,9,0)
    end
    when "%REPLACE" then do                     /* the source with a part of it replaced: %REPLACE(new : source : place : length) */
      x=self~xRun(a[1]); y=self~xRun(a[2]); m=x[3]+y[3]; if m>self~longest then call fault "NOT_MODELLED","%REPLACE with" m "characters"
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
      m=min(max(32767,2*y[3]),y[3]+(y[3]%least)*max(0,z[3]-least)); t=self~fresh("C",m); i=self~fresh("B"); o=self~fresh("B"); last=self~fresh("B"); e=self~fresh("B"); one=self~fresh("B")
      nothing=self~fresh("@"); self~emit("CMPNV(B)" x[2]", 1 / NLO("nothing");"); self~message("RPG0100","The characters to look for are none.",0); self~place(nothing)
      if n=3 then do; st=1; ln=y[2]; end; else do; st=self~xVar(a[4]); ln=self~xRange(a,4,y[2],st); end
      top=self~fresh("@"); hit=self~fresh("@"); rest=self~fresh("@"); long=self~fresh("@"); fits=self~fresh("@")
      self~emit("SUBN" o"," st", 1;"); self~xPart(t,1,y[1],1,o); self~emit("ADDN(S)" o", 1;"); self~emit("CPYNV" i"," st";"); self~emit("ADDN" last"," st"," ln";"); self~emit("SUBN(S)" last"," x[2]";")
      self~place(top); self~emit("CMPNV(B)" i"," last "/ HI("rest");")
      k=self~fresh("B"); self~emit("SUBN" k"," last"," i";"); self~emit("ADDN(S)" k"," x[2]";"); self~emit("SCAN" one"," y[1]"("i":"||k")," x[1]"(1:"||x[2]");"); self~emit("CMPNV(B)" one", 0 / EQ("rest");")
      self~emit("SUBN(S)" one", 1;"); self~emit("ADDN" e"," o"," one";"); self~emit("CMPNV(B)" e"," m+1 "/ HI("long");"); self~xPart(t,o,y[1],i,one); self~emit("CPYNV" o"," e";"); self~emit("ADDN(S)" i"," one";")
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
  use arg is
  self~xNeed("("); v=self~xOr; self~xNeed(":")
  if tp>tk~items then call fault "BAD_OPERAND","%LOOKUP ends where its array should stand"
  w=tk[tp][2]; if tk[tp][1]=="S" | tk[tp][1]=="N" then call fault "BAD_OPERAND","%LOOKUP: the second parameter is" w", and no array"; tp=tp+1
  f=self~arrayOf(w); if f==.nil then call fault "UNDEFINED_LABEL","%LOOKUP:" w "is not defined"; w=f~name; if f~elements=0 | f~table then call fault "BAD_OPERAND","%LOOKUP:" w "is no array","A table is searched with %TLOOKUP."
  if \f~varying & \f~date & w\==".IN" then self~value(w",1"); from=.nil; count=.nil         /* an array of varying length (dev54): what lies behind the length of an element is blank, and RPG compares characters with blanks behind the shorter one */
  if self~xIs(":") then do; tp=tp+1; from=self~xNum(self~xOr); if self~xIs(":") then do; tp=tp+1; count=self~xNum(self~xOr); end; end
  self~xNeed(")")
  do x over .array~of(from,count); if x\==.nil then do; if x~decimals>0 then call fault "BAD_OPERAND","%LOOKUP: the start and the number of elements are whole numbers"; if x~constant\==.nil then if x~constant<1 | x~constant>f~elements then call fault "BAD_OPERAND","%LOOKUP in" w "with" x~constant", and the array has" f~elements "elements"; end; end
  if f~type=="N" then do; if self~xKind(v)\=="N" & self~xKind(v)\=="Z" then call fault "BAD_OPERAND","%LOOKUP looks for characters in" w", an array of numbers"; a=self~xNum(v)~text; end
  else if f~date then do; if self~xKind(v)\==f~dt then call fault "BAD_OPERAND","%LOOKUP in" w "looks for something that is no" word("date time timestamp",pos(f~dt,"DTS")); a=v[2]; end
  else do; if self~xKind(v)\=="C" then call fault "BAD_OPERAND","%LOOKUP looks for a number in" w", an array of characters"; a=self~xFixed(self~xPadded(self~xChar(v))); end
  i=self~fresh("B"); last=self~fresh("B"); r=self~fresh("B"); top=self~fresh("@"); hit=self~fresh("@"); out=self~fresh("@")
  if from==.nil then self~emit("CPYNV" i", 1;"); else self~emit("CPYNV" i"," from~text";")
  if count==.nil then self~emit("CPYNV" last"," self~count(f)";"); else do; self~emit("ADDN" last"," i"," count~text";"); self~emit("SUBN(S)" last", 1;"); end
  self~place(top); none=self~fresh("@"); self~emit("CMPNV(B)" i"," last "/ HI("none");")
  if f~type=="N" & pos(f~store,"WF")>0 then self~emit("CMPNV(B)" self~xNum(self~xElement(f,i))~text"," a "/" is"("hit");"); else if f~type=="N" then self~emit("CMPNV(B)" w"("i")," a "/" is"("hit");"); else self~emit("CMPBLAP(B)" w"("i")," a', " " /' is'('hit");")
  self~emit("ADDN(S)" i", 1;"); self~emit("B" top";"); self~place(none); self~emit("CPYNV" r", 0;"); self~emit("B" out";")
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
  n=a~items; want=word("2 2 1 1 3 3 1 0 0 0 0 1 1",wordpos(name,"%DIV %REM %INT %INTH %DEC %DECH %DECPOS %MIN %MAX %CHECK %CHECKR %UNS %UNSH"))
  if want>0 & n\=want & \(name=="%DEC" & n=1) then call fault "BAD_OPERAND",name "with" n "argument(s); it takes" want,"%DEC and %DECH of a number take the digits and the decimal positions too."
  select case name
    when "%DIV","%REM" then do                  /* whole numbers: the quotient without its decimal places, or what is left; a division by zero is status 102 */
      x=self~xNum(a[1]); y=self~xNum(a[2]); if x~decimals>0 | y~decimals>0 then call fault "BAD_OPERAND",name "takes numbers without decimal positions"
      if y~constant\==.nil then if y~constant=0 then call fault "BAD_OPERAND",name "by the literal 0"
      t=self~fresh("N",31,0); self~emit(word("DIV REM",1+(name=="%REM")) t"," x~text"," y~text";"); if name=="%DIV" then return .RpgValue~number(t,x~digits,0); return .RpgValue~number(t,y~digits,0)
    end
    when "%INT","%INTH" then do                 /* a whole number: the decimal places are cut, or half adjusted */
      if self~xKind(a[1])=="R" then do; v=self~xDecimal(a[1],0,name=="%INTH"); v~digits=20; return v; end
      if self~xKind(a[1])=="C" then a[1]=self~xCharNumber(a[1],name)
      if self~xKind(a[1])\=="N" then call fault "NOT_MODELLED",name "of a date","Modelled:" name "of a number, and of characters."
      x=a[1]; if x~decimals=0 then return x; t=self~fresh("N",31,0); self~emit("CPYNV"copies("(R)",name=="%INTH") t"," x~text";"); return .RpgValue~number(t,min(20,x~digits-x~decimals+(name=="%INTH")),0)
    end
    when "%UNS","%UNSH" then do                 /* a whole number that is not negative */
      if self~xKind(a[1])=="C" then a[1]=self~xCharNumber(a[1],name)
      x=self~xNum(a[1]); if x~constant\==.nil then do; if x~constant<0 then call fault "BAD_OPERAND",name "of the negative number" x~constant; if x~decimals=0 then return x; end
      t=self~fresh("N",31,0); self~emit("CPYNV"copies("(R)",name=="%UNSH") t"," x~text";"); ok=self~fresh("@"); self~emit("CMPNV(B)" t", 0 / NLO("ok");"); self~message("RPG0103","The result is too large for" name".",0); self~place(ok)
      return .RpgValue~number(t,min(20,x~digits-x~decimals+(name=="%UNSH")),0)
    end
    when "%DEC","%DECH" then do                 /* a number of so many digits: more whole digits than it has is status 103 */
      if name=="%DEC" & a~items=1 then if self~xKind(a[1])=="N" then return a[1]   /* %DEC of a number alone keeps its digits and decimal positions */
      if pos(self~xKind(a[1]),"DTS")>0 then do       /* a date as a number: its digits in its form */
        if a~items>1 then call fault "NOT_MODELLED",name "of a date with a form"; k=self~xKind(a[1]); f=self~formOf(a[1]); w=.RpgRuntime~form(k,f); if w[1]=="*USA" & k=="T" then call fault "BAD_OPERAND",name "of a time in the form *USA"
        v=self~dateChars(a[1],w[1]"0"); return self~digitsOf(v[2]"(1:"v[4]")",v[4])
      end
      if a~items<3 then call fault "BAD_OPERAND",name "needs the digits and the decimal positions:" name"(value : digits : decimal positions)"
      if self~xKind(a[1])=="C" then a[1]=self~xCharNumber(a[1],name)
      if self~xKind(a[1])\=="N" & self~xKind(a[1])\=="R" then call fault "NOT_MODELLED",name "of a date","Modelled:" name "of a number, and of characters."
      if self~xKind(a[1])=="R" then do; q=self~xNum(a[3])~constant; if q==.nil then call fault "BAD_OPERAND","the decimal positions of" name "are a literal"; a[1]=self~xDecimal(a[1],q,name=="%DECH"); end
      x=a[1]; d=self~xNum(a[2])~constant; q=self~xNum(a[3])~constant; if d==.nil | q==.nil then call fault "BAD_OPERAND","the digits and decimal positions of" name "are literals"
      if \d~datatype("W") | \q~datatype("W") then call fault "BAD_OPERAND",name "with" d "digits and" q "decimal positions"; if d<1 | d>63 | q<0 | q>d then call fault "BAD_OPERAND",name "with" d "digits and" q "decimal positions","1 to 63 digits, and not more decimal positions than digits."
      t=self~fresh("N",31,q); self~emit("CPYNV"copies("(R)",name=="%DECH") t"," x~text";")
      if x~digits-x~decimals+(name=="%DECH")>d-q then do; bad=self~fresh("@"); ok=self~fresh("@"); self~emit("CMPNV(B)" t", P'"10**(d-q)"' / NLO("bad");"); self~emit("CMPNV(B)" t", P'-"10**(d-q)"' / HI("ok");"); self~place(bad); self~message("RPG0103","The result is too large for" name".",0); self~place(ok); end
      return .RpgValue~number(t,d,q)
    end
    when "%DECPOS" then do; x=self~xShown(self~xNum(a[1])); return self~value(x~decimals); end
    when "%MIN","%MAX" then do                  /* the smallest or the largest: of numbers, or of characters with blanks behind the shorter ones */
      if n<2 then call fault "BAD_OPERAND",name "takes two values or more"; turn=word("NLO NHI",1+(name=="%MAX"))
      if self~xKind(a[1])=="N" | self~xKind(a[1])=="Z" then do
        q=0; w=0; do x over a; x=self~xNum(x); q=max(q,x~decimals); w=max(w,x~digits-x~decimals); end; if w+q>63 then call fault "NOT_MODELLED",name "of numbers that need" w+q "digits together"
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
::method formOf private
  expose forms
  use arg v
  if v~items>2 then return v[3]; return forms[self~xKind(v)]
::method xBits private                     /* %BITAND %BITOR %BITXOR %BITNOT of characters or of whole numbers */
  expose tk tp
  use arg name
  self~xNeed("("); a=.array~new; do forever; a~append(self~xOr); if self~xIs(":") then do; tp=tp+1; iterate; end; leave; end; self~xNeed(")"); op=name~substr(5)
  if op=="NOT" & a~items\=1 | op\=="NOT" & a~items<2 then call fault "BAD_OPERAND",name "with" a~items "argument(s)"
  if self~xKind(a[1])=="C" then do
    if op=="NOT" then return self~rtBits(op,self~xRun(a[1]),.nil); r=.nil; do x over a; if r==.nil then do; r=x; iterate; end; r=self~rtBits(op,self~xRun(r),self~xRun(x)); end; return r
  end
  unsigned=.false; size=4; do x over a; x=self~xNum(x); if x~decimals>0 then call fault "BAD_OPERAND",name "takes whole numbers"; f=x~field; if f~isA(.RpgField) then if pos(f~store,"IW")>0 then do; if f~unsigned then unsigned=.true; size=max(size,f~size); end; if x~digits>10 & x~constant==.nil & \f~isA(.RpgField) then size=8; end
  r=.nil; f=.RpgField~new; f~name=name; f~type="N"; f~length=20; f~decimals=0; f~elements=0; f~store="W"; f~unsigned=.false
  do x over a; t=self~fresh("C",8); self~xSave(f,t"(1:8)",self~xNum(x),name); if r==.nil then r=t; else do; self~emit(word("AND OR XOR",wordpos(op,"AND OR XOR")) r"(1:8)," r"(1:8)," t"(1:8);"); end; end
  if op=="NOT" then self~emit("NOT" r"(1:8)," r"(1:8);")
  if unsigned & size<8 then self~emit("CPYBREP" r"(1:"||8-size"), X'00';"); f~unsigned=(unsigned & size=8); v=self~xLoad(f,r"(1:8)"); v~digits=word("10 20",1+(size=8)); return v
::method rtBits private
  use arg op,x,y
  if x[3]>200 then call fault "NOT_MODELLED","%BIT"op "with" x[3] "characters"; self~rtPut("A",x[1]"(1:"||x[3]")",x[2]); m=x[3]; if y\==.nil then do; if y[3]>200 then call fault "NOT_MODELLED","%BIT"op "with" y[3] "characters"; self~rtPut("B",y[1]"(1:"y[3]")",y[2]); m=max(m,y[3]); end
  self~rt("BITS",op); r=self~fresh("C",m); k=self~fresh("B"); self~emit("CPYBLA" r"(1:"m"), .RT.R(1:"m");"); self~emit("CPYNV" k", .RT.LR;"); return .array~of("C",r,1,k,m,.nil)
::method xFilled private                   /* %EDITC(number : code : *ASTFILL | *CURSYM | 'c'): what stands before the first digit */
  use arg e,form,v,code
  if pos(code,"XYZ")>0 then call fault "BAD_OPERAND","%EDITC with the code" code "and" form; w=e[2]; r=e[1]~left(e[1]~pos("(")-1); p=self~fresh("B"); none=self~fresh("@")
  if form=="*ASTFILL" then do; t=self~fresh("C",w); self~emit("CPYBLA" t"(1:"w")," r"(1:"w");"); self~emit("VERIFY" p"," t"(1:"w'), " ";'); self~emit("SUBN(S)" p", 1;"); self~emit("CMPNV(B)" p", 1 / LO("none");"); self~emit("CPYBREP" t"(1:"p'), "*";'); self~place(none)
    if pos(code,"24BDKMOQ")>0 then do; some=self~fresh("@"); self~emit("CMPNV(B)" p", -1 / NEQ("some");"); self~emit("CPYBREP" t"(1:"w'), "*";'); self~place(some); end      /* IBM: a complete field of asterisks on a zero balance */
    return .array~of("C",t,1,w,w,.nil); end
  c=form; if form=="*CURSYM" then c=self~currency; if c~length\=1 then call fault "BAD_OPERAND","%EDITC with" form; t=self~fresh("C",w+1); self~emit("CPYBLA" t'(1:1), " ";'); self~emit("CPYBLA" t"(2:"w")," r"(1:"w");"); self~emit("VERIFY" p"," t"(1:"w+1'), " ";'); self~emit("SUBN(S)" p", 1;"); self~emit("CMPNV(B)" p", 1 / LO("none");"); self~emit("CPYBLA" t"("p":1)," self~quoted(c)";"); self~place(none); return .array~of("C",t,1,w+1,w+1,.nil)
::method xTrimOf private                   /* %TRIM(characters : list): any of the characters of the list */
  use arg name,a
  v=self~xRun(a[1]); c=self~xChar(a[2]); if \c[4]~datatype("W") then call fault "NOT_MODELLED",name "with a list of characters whose length the program finds while it runs"; if c[4]=0 then call fault "BAD_OPERAND",name "with an empty list"; list=self~xFixed(c); p=v[1]; n=self~fresh("B"); from=self~fresh("B"); f=self~fresh("B"); self~emit("CPYNV" n"," v[2]";"); self~emit("CPYNV" from", 1;")
  if name\=="%TRIMR" then do; some=self~fresh("@"); done=self~fresh("@"); self~emit("CMPNV(B)" n", 1 / LO("done");"); self~emit("VERIFY" f"," p"(1:"n")," list";"); self~emit("CMPNV(B)" f", 0 / NEQ("some");"); self~emit("CPYNV" n", 0;"); self~emit("B" done";"); self~place(some); self~emit("CPYNV" from"," f";"); self~emit("SUBN(S)" n"," f";"); self~emit("ADDN(S)" n", 1;"); self~place(done); end
  if name\=="%TRIML" then do; top=self~fresh("@"); done=self~fresh("@"); e=self~fresh("B"); self~place(top); self~emit("CMPNV(B)" n", 1 / LO("done");"); self~emit("ADDN" e"," from"," n";"); self~emit("SUBN(S)" e", 1;"); self~emit("VERIFY" f"," p"("e":1)," list";"); self~emit("CMPNV(B)" f", 0 / NEQ("done");"); self~emit("SUBN(S)" n", 1;"); self~emit("B" top";"); self~place(done); end
  return .array~of("C",p,from,n,v[3],.nil)
/* DS.ROW(R).COL as the array of a built-in function, which is DS.ROW.COL(R) here: one index less than the field has.  The inner array is copied into one that
 * stands alone, and the function works on that.  %ELEM needs only the number. */
::method xInner private
  expose tk tp
  use arg name
  if tp>tk~items then return .nil; if tk[tp][2]\=="(" then return .nil; depth=0; last=tk~items
  do k=tp to tk~items; if tk[k][1]=="S" then iterate; if tk[k][2]=="(" then depth=depth+1; if tk[k][2]==")" then do; depth=depth-1; if depth=0 then do; last=k; leave; end; end; end
  hits=self~innerAt(tp,last); if hits~items=0 then return .nil
  if name=="%ELEM" then do; x=hits[1]; tp=x[2]+1; self~xNeed(")"); return x[3]~dims[x[3]~dims~items][1]; end
  self~innerOut(hits); return .nil
::method innerAt private                   /* where such arrays stand among the tokens: from, to, the field */
  expose tk
  use arg from,upto
  hits=.array~new; stop=0
  do k=from to upto-1; if k<=stop | tk[k][1]\=="I" then iterate; if tk[k][2]~left(1)=="%" | tk[k][2]~left(1)=="*" then iterate; g=self~fieldOf(tk[k][2]); if g==.nil then iterate; if g~type=="D" | g~dims~items<2 | tk[k+1][2]\=="(" | tk[k+1][1]=="S" then iterate
    d=0; n=1; do e=k+1 to upto; if tk[e][1]=="S" then iterate; if tk[e][2]=="(" then d=d+1; if tk[e][2]==")" then do; d=d-1; if d=0 then leave; end; if tk[e][2]=="," & d=1 then n=n+1; end
    if n=g~dims~items-1 then do; hits~append(.array~of(k,e,g)); stop=e; end
  end
  return hits
::method innerOut private                  /* each is copied, and its tokens give way to the name of the copy */
  expose tk tp
  use arg hits
  do h=hits~items to 1 by -1; x=hits[h]; f=self~innerLike(x[3]); keep=tk; at=tp; self~innerCopy(x,f,.false); tk=keep; tp=at; do j=x[2] to x[1]+1 by -1; tk~delete(j); end; tk[x[1]]=.array~of("I",f~name); end
/* ---- the operations of the fixed form with fields that only the expressions know ----
 * Kinds: V of varying length, W an integer of 1 or 8 bytes, F floating point, D a date, time or timestamp.
 * IBM: in these operations a field of varying length is like a field of fixed length with the length that it has now, and MOVE MOVEL CAT SUBST XLATE never change that length. */
::method watched private
  use arg o
  return wordpos(o,"CALL CALLB CALLP SCAN CHECK CHEKR SUBST XLATE OCUR ADDDUR SUBDUR EXTRCT")>0
::attribute widely private
::attribute bound private
::method kindOf private
  use arg t
  t=t~strip; if t=="" | t~left(1)=="'" | t~left(1)=="*" | t~left(2)=="X'" then return ""; parse var t t ","; f=self~fieldOf(t); if f==.nil then return ""
  if f~type=="D" | f~type=="K" then return ""; if f~wide then return ""; if f~varying then return "V"; if f~date then return "D"; if f~type=="N" & pos(f~store,"WF")>0 then return f~store; return ""
::method oddPair private
  use arg c
  return pos(self~kindOf(c~one),"VFD")*(self~kindOf(c~one)\=="")+pos(self~kindOf(c~two),"VFD")*(self~kindOf(c~two)\=="")>0
::method odd private
  use arg t
  do x over t~makeArray(" "); k=self~kindOf(x); if k\=="" then if pos(k,"VFD")>0 then return .true; end; return .false
::method place2 private                    /* ARR,X -> ARR(X): a factor as the expressions write it */
  use arg t
  t=t~strip; if t~left(1)=="'" | t~pos(",")=0 then return t; parse var t n "," i; return n"("i")"
::method outputs private                   /* a whole array in an output record: its elements; IBM: with an edit code there are two blanks between them, with an edit word or nothing there are none */
  use arg o,last,f,printer
  if f~external | o~constant\==.nil | o~name\==o~name~translate("","*,(") then return .array~of(o); g=self~fieldOf(o~name); if g==.nil then return .array~of(o); if g~elements=0 | g~table | g~type=="D" then return .array~of(o)
  w=g~length; gap=0; line=o~line; if g~type=="N" then if o~code\=="" | o~word\=="" then do; v=self~need(o~name",1",o,"a field"); if o~code\=="" then do; x=self~edited(v,o~code); w=x[2]; gap=2; if o~word\=="" then w=self~xFilled(x,word("*CURSYM *ASTFILL",1+(o~word=="*")),v,o~code)[4]; end; else w=self~editWord(v,o~word)[4]; end
  else if \printer then w=word(w w%2+1 2+2*(w>4),1+pos(o~format,"PB")*(o~format\==""))
  e=o~end; if e=="" then e=0; else if pos(e~left(1),"+-")=0 then e=e-last-g~elements*w-(g~elements-1)*gap; e=last+e+g~elements*w+(g~elements-1)*gap; a=.array~new; do i=1 to g~elements; x=o~copy; x~name=o~name","i; x~end=e-(g~elements-i)*(w+gap); a~append(x); end; return a
::method relate private                    /* the three indicators of a comparison that the expressions make */
  use arg c
  a=self~place2(c~one); b=self~place2(c~two); d=.directory~new
  do x over .array~of(.array~of(c~hi,">"),.array~of(c~lo,"<"),.array~of(c~eq,"=")); if x[1]=="" then iterate; w=a x[2] b; if d[x[1]]==.nil then d[x[1]]=w; else d[x[1]]=d[x[1]] "OR" w; end
  do i over d~allIndexes~sort; self~ending(i); self~emit("CPYBLA" self~indicator(i)"," self~truth(d[i])";"); end
::method run private                       /* an operation that another one implies */
  use arg c,op,two,one="",into=""
  n=c~copy; n~op=op; n~two=two; n~one=one; n~result=into; n~adjust=""; n~hi=""; n~lo=""; n~eq=""; n~conditions=.nil; n~level=""; n~errExt=.false; n~length=""; n~decimals=""; n~parms=.nil; self~operation(n)
/* ---- EXEC SQL (IbmRpgSql.cls reads it, sqlServe in IbmMi.cls runs it).  A host variable goes through a field of the translator's own with its type, so
 * it can stand wherever a field can: in a structure, in a procedure, based on a pointer. ---- */
::attribute sql private
::method sqlStep private
  expose order lists free
  use arg c
  s=self~sql~statements[c~two~strip("B","'")]; verb=s["VERB"]; what="EXEC SQL" verb; hosts=s["HOSTS"]; ins=hosts~items-s["OUT"]; text=s["TEXT"]; dyn=""; flags=""
  if verb=="OPEN" | verb=="FETCH" | verb=="CLOSE" | s["CURSOR"]\=="" then do
    d=self~sql~cursors[s["CURSOR"]]; if d==.nil then call fault "UNDEFINED_LABEL","the cursor" s["CURSOR"] "is not declared","EXEC SQL DECLARE" s["CURSOR"] "CURSOR FOR ..."
    if verb=="OPEN" then do; dyn=d["DYNAMIC"]; if dyn=="" then do; if ins>0 then call fault "BAD_OPERAND","OPEN" s["CURSOR"] "USING, and the cursor has no prepared statement"; hosts=d["HOSTS"]; ins=hosts~items; text=d["TEXT"]; end; flags=word("- HOLD",1+d["HOLD"]) word("- SCROLL",1+d["SCROLL"]); end
  end
  used=.directory~new; maps=.array~new; args=.array~new; after=.array~new; marks=""; k=0
  rows=s["ROWS"]; relative=s["RELATIVE"]; block=.nil; counts=""
  do z over .array~of(rows,relative)                 /* FOR :n ROWS and RELATIVE :n stand in front of INTO */
    if z==.nil | z=="" then do; counts=counts "-"; iterate; end; if z==("01"x) then counts=counts "?"; else if z~datatype("W") then counts=counts z+0; else call fault "BAD_OPERAND",what "with" z
  end
  many=(rows\=="" & verb=="INSERT"); if many then ins=ins-1; if rows\==""  then block=self~sqlBlock(hosts,ins,what); if many then s["OUT"]=0
  do h over hosts
    k=k+1; out=(k>ins); if many & out then marks=marks (self~sqlColumns(block,what)~words-2)%5; if out & block\==.nil then do; if block~occurs>0 then do; args~append(".O."block~name); self~run(c,"EVAL","%OCCUR("block~name") = 1"); end; else args~append(".A."block~name); leave; end
    fields=self~sqlFields(h[1],what); ind=.nil; if h[2]\=="" then ind=self~sqlIndicator(h[2],fields~items,what)
    j=0; do x over fields
      j=j+1; g=x[2]; sign=g~type g~store g~length g~decimals g~varying g~ahead g~dt g~unsigned; t=self~sqlTwin(g,sign,used); i=self~sqlTwin(.nil,"IND",used)
      maps~append(word("I O",1+out) self~sqlType(g,x[1]) word("- N",1+(ind\==.nil)) x[1]); n=t; if g~varying then n=".VA."t; args~append(n); args~append(i)
      e=""; if ind\==.nil then do; e=ind; if fields~items>1 | ind~pos("()")>0 then e=ind~changestr("()","")"("j")"; end
      if out then after~append(.array~of(x[1],t,e,i)); else do; self~run(c,"EVAL",t "=" x[1]); if e\=="" then self~run(c,"EVAL",i "=" e); end
    end
    if out then marks=marks j; else marks=marks j
  end
  call fits args~items
  a=.array~new; a~append(verb); a~append(word(s["CURSOR"] "-",1)); a~append(word(s["OPTION"] "-",1)); if verb=="DIAGNOSTICS" then a[3]=s["OPTION"]; a~append(word(dyn "-",1) flags); a~append(ins s["OUT"] maps~items); a~append(marks~strip); a~append(counts~strip); a~append(s["LINE"])
  if block==.nil then a~append("-"); else a~append(self~sqlColumns(block,what)); a~appendAll(maps); a~append(text~changestr("0A"x," ")); t=a~toString("L","0A"x); self~rtAreas
  n=self~fresh("@")~substr(3); self~once(".SQD"n,"DCL DD .SQD"n "CHAR("t~length") STAT INIT(X'"t~c2x"');"); ca="SQLCA"; if self~fieldOf2("SQLCA")==.nil then ca=self~sqlAlone
  lists~append("DCL OL .SQA"n "(.RT, .SQD"n"," ca||copies(",",args~items>0) args~toString("L",", ")") ARG;")
  self~emit("CPYNV .RT.LA," t~length";"); self~emit('CPYBLAP .RT.OP, "SQL", " ";'); self~emit("CPYNV .RT.LR, 0;"); self~emit("CALLX .P.MIRPGRT, .SQA"n", *;")
  if ca\=="SQLCA" then do; self~emit("CPYNV SQLCODE, .SQAC;"); self~emit("CPYBLA SQLSTATE, .SQAS;"); end
  came=self~once(".SQN","DCL DD .SQN BIN(4) STAT INIT(0);"); if after~items>0 then self~emit("CPYNV" came", .RT.LR;")      /* an EVAL can call the runtime, which has the same block */
  j=0; do x over after                            /* what the database gave, one after the other, as far as it came */
    j=j+1; none=self~fresh("@"); self~emit("CMPNV(B)" came"," j "/ LO("none");"); null=self~fresh("@"); self~emit("CMPNV(B)" x[4]", 0 / LO("null");"); self~run(c,"EVAL",x[1] "=" x[2]); self~place(null); if x[3]\=="" then self~run(c,"EVAL",x[3] "=" x[4]); self~place(none)
  end
  do w over .array~of("SQLERROR","NOT FOUND","SQLWARNING")
    h=s["HANDLERS"][w]; if h==.nil then iterate; parse var h how where; if free\==.nil then where=free~sqlName(where); no=self~fresh("@")
    select case w
      when "SQLERROR" then self~emit("CMPNV(B) SQLCODE, 0 / NLO("no");")
      when "NOT FOUND" then self~emit("CMPNV(B) SQLCODE, 100 / NEQ("no");")
      otherwise do; yes=self~fresh("@"); if ca=="SQLCA" then self~emit('CMPBLA(B) SQLWN0, "W" / EQ('yes");"); self~emit("CMPNV(B) SQLCODE, 1 / LO("no");"); self~emit("CMPNV(B) SQLCODE, 100 / EQ("no");"); self~place(yes); end
    end
    self~run(c,how,where); self~place(no)
  end
  return
fits: if arg(1)>250 then call fault "NOT_MODELLED",what "with more than 125 host variables"; return
::method sqlAlone private                  /* SET OPTION SQLCA = *NO: SQLCODE and SQLSTATE alone */
  self~once(".SQA","DCL DD .SQA CHAR(136) STAT INIT(X'00');"); self~once(".SQAC","DCL DD .SQAC BIN(4) DEF(.SQA) POS(13);"); self~once(".SQAS","DCL DD .SQAS CHAR(5) DEF(.SQA) POS(132);"); return ".SQA"
::method sqlTwin private                   /* a field of the translator's own like this one; the next statement takes it again */
  use arg g,sign,used
  n=used[sign]; if n==.nil then n=0; n=n+1; used[sign]=n; if self~sqlTwins==.nil then self~sqlTwins=.directory~new; f=self~sqlTwins[sign n]; if f\==.nil then return f
  if g==.nil then do; f=self~ownField("N",5); x=self~fieldOf2(f); x~store="I"; end
  else do; f=self~ownField(g~type,g~length,g~decimals); x=self~fieldOf2(f); do w over .array~of("store","varying","front","dt","fmt","unsigned"); .message~new(x,w"=","A",.array~of(g~send(w)))~send; end; if g~varying then x~addressed=.true; end
  self~sqlTwins[sign n]=f; return f
::attribute sqlTwins private
::method sqlName private
  expose free
  use arg n
  if free\==.nil then return free~sqlName(n); return n~upper
::method sqlFields private                 /* a host variable, or the subfields of a structure -> (name, field) for each */
  expose order
  use arg n,what
  n=self~sqlName(n); f=self~fieldOf(n); if f==.nil then f=self~fieldOf2(n); if f==.nil then call fault "UNDEFINED_LABEL","the host variable :"n "of" what "is not defined"
  a=.array~new; if f~type\=="D" then do; if f~elements>0 then call fault "NOT_MODELLED","the array" n "as a host variable of" what; a~append(.array~of(n,f)); return a; end
  if f~dim>0 then call fault "NOT_MODELLED","the array of structures" n "in" what,"It belongs to FETCH ... FOR n ROWS."
  end_=0; do g over order; if g~owner\==f then iterate; if g~from-g~ahead<=end_ then iterate; end_=g~from-1+g~size*max(1,g~elements); m=g~name; if m~pos("..")>0 then m=m~substr(m~pos("..")+2); if g~elements>0 | g~type=="D" | g~struct then call fault "BAD_OPERAND","the structure" n "in" what "has the subfield" m", an array or a structure","IBM: no subfield of a host structure has DIM."; a~append(.array~of(m,g)); end
  if a~items=0 then call fault "BAD_OPERAND","the structure" n "in" what "has no subfields"; return a
::method sqlIndicator private
  use arg n,many,what
  n=self~sqlName(n); f=self~fieldOf(n); if f==.nil then f=self~fieldOf2(n); if f==.nil then call fault "UNDEFINED_LABEL","the indicator variable :"n "of" what "is not defined"
  if f~type\=="N" | f~decimals\=0 then call fault "BAD_OPERAND","the indicator variable :"n "of" what "is no whole number of 2 bytes"
  if many>1 | f~elements>0 then do; if f~elements<many then call fault "BAD_OPERAND","the indicator :"n "of" what "has" max(1,f~elements) "element(s), and the structure" many "subfields"; return n"()"; end; return n
::method sqlType private                   /* the type for the other side: kind, bytes, digits, decimal positions */
  use arg g,n
  if g~wide | g~type=="P" | g~type=="D" then call fault "NOT_MODELLED","the host variable :"n "of EXEC SQL: UCS-2, a pointer or a structure"
  if g~date then return g~dt~translate("Z","S") g~size 0 0; if g~varying then return "V" g~ahead+g~length g~ahead 0; if g~type=="C" then return "C" g~length 0 0
  k=g~store; if k=="" then k="P"; if k=="I" | k=="W" then k=word("I U",1+g~unsigned); return k g~size g~length g~decimals
::method sqlBlock private                  /* FETCH ... FOR n ROWS INTO :structures */
  use arg hosts,ins,what
  if hosts~items\=ins+1 then call fault "BAD_OPERAND",what "FOR n ROWS takes one array of data structures"; h=hosts[hosts~items]; n=self~sqlName(h[1]); f=self~fieldOf(n); if f==.nil then call fault "UNDEFINED_LABEL","the host variable :"n "of" what "is not defined"
  if f~type\=="D" | f~dim+f~occurs=0 then call fault "NOT_MODELLED",what "FOR n ROWS into" n", which is no array of data structures"; if h[2]\=="" then call fault "NOT_MODELLED",what "FOR n ROWS with an indicator structure"; return f
::method sqlColumns private                /* rows, bytes of a row, then the type and the offset of each column */
  expose order
  use arg f,what
  t=max(f~dim,f~occurs) f~length; end_=0; do g over order; if g~owner\==f then iterate; if g~from-g~ahead<=end_ then iterate; end_=g~from-1+g~size; if g~deep | g~elements\=f~dim*(f~occurs=0) | g~struct then call fault "BAD_OPERAND","the structure" f~name "in" what "has the subfield" g~name", an array or a structure"; t=t self~sqlType(g,g~name) g~from-1-g~ahead; end; return t
::method ownField private                    /* a field of the translator's own */
  use arg type,length,decimals=0,varying=.false
  self~inners=self~inners+1; f=self~define("@@W"self~inners,type,length,decimals); if varying then f~varying=.true; return f~name
::method mixed private                     /* -> .true when the operation is done here */
  expose ops at
  use arg c,o
  p=self~pieces(c~one); q=self~pieces(c~two); a=""; if c~one\=="" & c~one~left(1)\=="'" | c~one~left(1)=="'" then a=self~kindOf(p[1]); b=""; if c~two\=="" & wordpos(o,"EVAL EVALR CALLP RETRN WHEN ELSEIF")=0 then b=self~kindOf(q[1]); r=self~kindOf(c~result); k=a||b||r
  if k=="" then return .false
  move=(o=="MOVE" | o=="MOVEL")
  if move & r=="D" & (c~two=="*HIVAL" | c~two=="*LOVAL") & c~one=="" then do; self~run(c,"EVAL",self~place2(c~result) "=" c~two); return .true; end
  if o=="CLEAR" & pos(r,"WF")>0 & r\=="" & c~one=="" & c~two=="" then do; self~run(c,"EVAL",self~place2(c~result) "= 0"); return .true; end
  if wordpos(o,"ADD SUB MULT DIV Z-ADD Z-SUB SQRT")>0 & pos("F",k)>0 then do       /* floating point: the same as an expression */
    h=self~column53(c,"H"); if at<ops~items then if ops[at]~isA(.RpgOperation) then if o=="DIV" & ops[at]~op=="MVR" then call fault "NOT_MODELLED","MVR behind a division in floating point"
    e=self~place2(c~result); y="("self~place2(c~two)")"; x=e; if c~one\=="" then x=self~place2(c~one)
    select case o; when "Z-ADD" then y=y; when "Z-SUB" then y="0 -" y; when "SQRT" then y="%SQRT"y; otherwise y=x word("+ - * /",wordpos(o,"ADD SUB MULT DIV")) y; end
    n=c~copy; n~op="EVAL"; n~two=e "=" y; n~one=""; n~result=""; n~hi=""; n~lo=""; n~eq=""; n~conditions=.nil; n~level=""; self~assign(n)
    if c~hi c~lo c~eq\="" then do; z=c~copy; z~one=c~result; z~two="0"; self~relate(z); end; return .true
  end
  if o=="XFOOT" & pos(b,"WF")>0 & b\=="" then do; n=c~copy; n~op="EVAL"; n~two=self~place2(c~result) "= %XFOOT("c~two")"; n~result=""; n~hi=""; n~lo=""; n~eq=""; n~conditions=.nil; n~level=""; self~assign(n); if c~hi c~lo c~eq\="" then do; z=c~copy; z~one=c~result; z~two="0"; self~relate(z); end; return .true; end
  if move & (b=="W" | r=="W") & c~one=="" then do
    do x over .array~of(c~two,c~result); if self~kindOf(x)=="W" then do; parse var x x ","; if self~fieldOf(x)~size=8 then call fault "NOT_MODELLED",o "with" x", an integer of 8 bytes"; end; end
    if r=="W" then do; g=self~fieldOf(c~result); if g\==.nil then if g~elements>0 then call fault "NOT_MODELLED",o "into the whole array" c~result; t=self~ownField("N",3); e=self~place2(c~result); n=c~copy; n~result=t; n~conditions=.nil; n~level=""; self~run(c,"EVAL",t "=" e); self~operation(n); self~run(c,"EVAL",e "=" t); return .true; end
  end
  if pos("V",k)=0 then return .false
  if wordpos(o,"SCAN CHECK CHEKR")>0 then do
    self~column53(c,""); if c~hi\=="" then call fault "BAD_OPERAND",o "has no indicator in columns 71 and 72"; if c~lo\=="" then self~set(c~lo,0); if c~errExt then return .false
    g=self~fieldOf(c~result); if g\==.nil then if g~elements>0 then call fault "NOT_MODELLED",o "with a whole array as its result"
    w=self~place2(p[1]); if p[2]\=="" then do; if o\=="SCAN" then call fault "BAD_OPERAND",o "with" c~one; w="%SUBST("w":1:"p[2]")"; end
    t=self~ownField("N",10); from=""; if q[2]\=="" then from=":"q[2]; self~run(c,"EVAL",t "=" word("%SCAN %CHECK %CHECKR",wordpos(o,"SCAN CHECK CHEKR"))"("w":"self~place2(q[1])||from")"); self~widely=1; self~found(c,t); self~widely=0; return .true
  end
  if wordpos(o,"MOVE MOVEL CAT SUBST XLATE")=0 then return .false
  if move & c~one\=="" | pos("D",k)>0 | pos("F",k)>0 then return .false
  pad=self~column53(c,"P"); if c~hi c~lo c~eq\="" then call fault "NOT_MODELLED",o "of a field of varying length with a resulting indicator"
  e=self~place2(c~result); parse value c~result with w ","; g=self~fieldOf(w); if g==.nil then return .false; if g~elements>0 & c~result~pos(",")=0 | g~type=="D" then call fault "NOT_MODELLED",o "of a field of varying length with the result" c~result
  if g~type=="N" then do                       /* into a number: by way of its digits */
    if pad then call fault "NOT_MODELLED",o"(P) of a field of varying length into a number"; t=self~ownField("C",g~length); self~run(c,"MOVE",c~result,,t); n=c~copy; n~result=t; n~conditions=.nil; n~level=""; self~operation(n); self~run(c,"MOVE",t,,c~result); return .true
  end
  most=g~length; L=g~length; if r=="V" then L="%LEN("e")"
  x=self~place2(q[1]); figure=(c~two~left(1)=="*")
  if move & figure then do; t=self~ownField("C",g~length); self~run(c,"MOVE",c~two,,t); self~run(c,"IF",L "> 0"); self~run(c,"EVAL","%SUBST("e":1:"L") = %SUBST("t":1:"L")"); self~run(c,"ENDIF",""); return .true; end
  select
    when move then do; y=x; parse value c~two with w ","; f=self~fieldOf(w); if f\==.nil then if f~type=="N" then do; t=self~ownField("C",f~length); self~run(c,"MOVE",c~two,,t); y=t; end; else if f~type=="K" then y=f~value; if c~two~datatype("N") then do; t=self~ownField("C",c~two~translate(" ",".-+")~space(0)~length); self~run(c,"MOVE",c~two,,t); y=t; end; end
    when o=="CAT" then do; y=e; if c~one\=="" then y=self~place2(c~one); if q[2]\=="" then do; y="%TRIMR("y")"; if q[2]~datatype("W") then do; if q[2]>0 then y=y "+ '"copies(" ",q[2])"'"; end; else do; t=self~ownField("C",1024); u=self~ownField("C",1024,0,.true); z=self~place2(q[2]); self~run(c,"EVAL",t "= *BLANKS"); self~run(c,"EVAL",u "= ''"); self~run(c,"IF",z "> 0"); self~run(c,"EVAL",u "= %SUBST("t":1:"z")"); self~run(c,"ENDIF",""); y=y "+" u; end; end; y=y "+" x; end
    when o=="SUBST" then do; z="1"; if q[2]\=="" then z=q[2]; if c~one\=="" then y="%SUBST("||x":"z":"self~place2(c~one)")"; else y="%SUBST("||x":"z")"; end
    otherwise do; if p[2]=="" then call fault "BAD_OPERAND","XLATE needs from:to"; z=""; if q[2]\=="" then z=":"q[2]; y="%XLATE("self~place2(p[1])":"self~place2(p[2])":"||x||z")"; end
  end
  s=self~ownField("C",32767,0,.true); self~run(c,"EVAL",s "=" y); self~run(c,"IF",L "> 0")
  if pad then self~run(c,"EVAL","%SUBST("e":1:"L") = *BLANKS")
  self~run(c,"IF","%LEN("s") >=" L)
  if o=="MOVE" then self~run(c,"EVAL",e "= %SUBST("s":%LEN("s")-"L"+1:"L")"); else self~run(c,"EVAL",e "= %SUBST("s":1:"L")")
  self~run(c,"ELSE","")
  if o=="MOVE" then self~run(c,"EVAL",e "= %SUBST("e":1:"L"-%LEN("s")) +" s); else self~run(c,"EVAL",e "=" s "+ %SUBST("e":%LEN("s")+1)")
  self~run(c,"ENDIF",""); self~run(c,"ENDIF",""); return .true
::method innerLike private                 /* an array that stands alone, with the type and the length of the inner one */
  use arg g
  self~inners=self~inners+1; f=self~define("@@IN"self~inners,g~type,g~length,g~decimals,g~dims[g~dims~items][1]); do w over .array~of("store","varying","front","dt","fmt","unsigned","ind"); .message~new(f,w"=","A",.array~of(g~send(w)))~send; end; return f
::method innerCopy private                 /* element by element, into the copy or back */
  expose tk
  use arg x,f,back
  t=""; do j=x[1] to x[2]-1; if tk[j][1]=="S" then call fault "BAD_OPERAND","a literal as the index of" x[3]~name; t=t||tk[j][2]" "; end
  z=self~define("@@IX","N",10,0); z~store="I"; c=.RpgOperation~new; c~line=0; c~op="EVAL"; c~one=""; c~two=""; c~result=""; top=self~fresh("@"); self~emit("CPYNV @@IX, 1;"); self~place(top)
  one=f~name"(@@IX)"; two=t", @@IX)"; if back then self~assignText(c,two "=" one); else self~assignText(c,one "=" two)
  self~emit("ADDN(S) @@IX, 1;"); self~emit("CMPNV(B) @@IX," f~elements "/ NHI("top");")
::method innerAssign private               /* an assignment with an inner array on a side -> .true when it is done here */
  expose tk tp
  use arg c,two
  tk=self~xTokens(two); tp=1; at=0; depth=0; do k=1 to tk~items; if tk[k][1]=="S" then iterate; if tk[k][2]=="(" then depth=depth+1; if tk[k][2]==")" then depth=depth-1; if depth=0 & tk[k][2]=="=" then do; at=k; leave; end; end; if at<2 then return .false
  right=self~innerAt(at+1,tk~items); left=self~innerAt(1,at-1); whole=.false; if left~items=1 then whole=(left[1][1]=1 & left[1][2]=at-1)
  if right~items=0 & \whole then return .false
  if right~items>0 then self~innerOut(right); x=.nil; if whole then do; x=left[1]; f=self~innerLike(x[3]); end
  t=""; if x\==.nil then t=f~name; else do j=1 to at-1; t=t||self~innerText(j); end; do j=at to tk~items; t=t||self~innerText(j); end
  keep=tk; n=c~copy; n~two=t; self~assign(n); tk=keep; if x\==.nil then self~innerCopy(x,f,.true); return .true
::method anyInner private                  /* has the program an array inside of an array at all? */
  expose order
  if self~asksInner==order~items then return .false; do g over order; if g~type\=="D" then if g~dims~items>1 then return .true; end; self~asksInner=order~items; return .false
::attribute local_ private                  /* procedures with %ADDR of a field of their own -> line and name of the first one */
::method lineNow private
  expose line
  return line
::attribute basedLater private                 /* BASED of a procedure whose pointer was not one of its own fields yet */
::attribute seconds private                 /* the secondary files, in the order of their specifications */
::attribute unusable private                /* patterns without a field of this machine: NAME -> why */
::attribute asksInner private
::method innerText private
  expose tk
  use arg j
  if tk[j][1]=="S" then return " '"tk[j][2]~changestr("'","''")"'"; return " "tk[j][2]
::attribute inners private
::method xFootOf private                   /* %XFOOT of an expression with arrays */
  expose tk tp fields
  at=tp; depth=0; n=""; do k=tp to tk~items; if tk[k][1]=="S" then iterate; if tk[k][2]=="(" then depth=depth+1; if tk[k][2]==")" then do; if depth=0 then leave; depth=depth-1; end; if tk[k][1]\=="I" then iterate
    if tk[k][2]=="%SUBARR" then do; hold=tp; tp=k+1; a=self~subArraySpan; tp=hold; many=a[4]; end; else do; g=fields[tk[k][2]]; if g==.nil then iterate; if g~elements=0 | g~table then iterate; if tk[k+1][2]=="(" then iterate; if k>2 then if tk[k-2][2]=="%SUBARR" then iterate; many=self~count(g); end
    if n=="" then do; n=self~fresh("B"); self~emit("CPYNV" n"," many";"); iterate; end; less=self~fresh("@"); self~emit("CMPNV(B)" n"," many "/ NHI("less");"); self~emit("CPYNV" n"," many";"); self~place(less); end
  if n=="" then call fault "BAD_OPERAND","%XFOOT of something without an array"
  i=self~fresh("B"); top=self~fresh("@"); out=self~fresh("@"); t=self~fresh("N",31,0); mark=self~fresh("@"); self~emit("B" mark";"); self~emit("CPYNV" i", 1;"); self~place(top); self~emit("CMPNV(B)" i"," n "/ HI("out");"); self~each=i; v=self~xNum(self~xOr); self~each=""; self~xNeed(")"); t=self~fresh("N",31,v~decimals); self~emit("ADDN(S)" t"," v~text";"); self~emit("ADDN(S)" i", 1;"); self~emit("B" top";")
  self~place(mark); self~emit("CPYNV" t", 0;"); self~emit("CPYNV" i", 1;"); self~emit("B" top";"); self~place(out); return .RpgValue~number(t,min(63,v~digits+4),v~decimals)
::method xConcatArray private              /* %CONCATARR(separator : array): the elements with the separator between them */
  expose tk tp fields
  self~xNeed("("); sep=self~xRun(self~xOr); self~xNeed(":"); w=tk[tp][2]; skip=0; part=""; if w=="%SUBARR" then do; tp=tp+1; a=self~subArraySpan; f=a[1]; part=a[4]; skip=a[3]; tp=tp-1; end; else f=fields[w]; if f==.nil then call fault "UNDEFINED_LABEL","%CONCATARR:" w "is not defined"; if f~elements=0 | f~type\=="C" then call fault "BAD_OPERAND","%CONCATARR:" w "is no array of characters"; tp=tp+1; self~xNeed(")"); m=f~elements*(f~length+sep[3]); if m>self~longest then call fault "NOT_MODELLED","%CONCATARR with" m "characters"
  t=self~fresh("C",m); l=self~fresh("B"); i=self~fresh("B"); at=self~fresh("B"); top=self~fresh("@"); out=self~fresh("@"); self~emit("CPYNV" l", 0;"); self~emit("CPYNV" i", 1;"); self~place(top); many=part; if many=="" then many=self~count(f); self~emit("CMPNV(B)" i"," many "/ HI("out");"); one=self~fresh("@"); self~emit("CMPNV(B)" i", 1 / EQ("one");"); self~emit("ADDN" at"," l", 1;"); self~xPart(t,at,sep[1],1,sep[2]); self~emit("ADDN(S)" l"," sep[2]";"); self~place(one)
  e=i; if part\=="" then do; e=self~fresh("B"); self~emit("ADDN" e"," i"," skip";"); self~emit("SUBN(S)" e", 1;"); end; x=self~xRun(self~xElement(f,e)); self~emit("ADDN" at"," l", 1;"); self~xPart(t,at,x[1],1,x[2]); self~emit("ADDN(S)" l"," x[2]";"); self~emit("ADDN(S)" i", 1;"); self~emit("B" top";"); self~place(out); return .array~of("C",t,1,l,m,.nil)
::method xOpened private
  use arg f
  n=f~name; self~fileAreas(f); self~once(".OPN."n,"DCL DD .OPN."n "CHAR(1) DEF(.F."n") POS(26);"); return .array~of("C",".OPN."n,1,1,1,.nil)
::method xPassed private                   /* %PASSED(parameter), %OMITTED(parameter), %PARMNUM(parameter) in a procedure */
  expose tk tp scope procs plists
  use arg name
  self~xNeed("("); w=tk[tp][2]; tp=tp+1; self~xNeed(")"); if scope=="" & name=="%PARMNUM" then do; k=0; at=0; if plists["*ENTRY"]\==.nil then do a over plists["*ENTRY"]; k=k+1; if a~result~strip~upper==w then at=k; end; if at=0 then call fault "BAD_OPERAND","%PARMNUM:" w "is no parameter of the program"; return self~value(at); end; if scope=="" then call fault "NOT_MODELLED",name "in the program itself"; p=procs[scope]; k=0; at=0; do a over p~params; k=k+1; if scope".."a[4]==w | a[4]==w then at=k; end
  if at=0 then call fault "BAD_OPERAND",name":" w "is no parameter of" scope; if name=="%PARMNUM" then return self~value(at+p~extra)
  t=self~fresh("L"); self~emit("CMPBLA(I) .PS."scope"("at':1), "'word("0 1",1+(name=="%OMITTED"))'" / EQ('t");"); return .array~of("L",t)
::method counts private                    /* does this procedure ask what it was given? */
  use arg p
  do a over p~params; if a[5]~hasIndex("*NOPASS") | a[5]~hasIndex("*OMIT") then return .true; end
  do w over p~words; if w~left(6)=="%PARMS" | w~left(7)=="%PASSED" | w~left(8)=="%OMITTED" then return .true; end; return .false
::method xCase private                     /* %UPPER and %LOWER(characters {: start {: length}}): the letters A to Z */
  expose tk tp
  use arg name
  self~xNeed("("); a=.array~new; do forever; a~append(self~xOr); if self~xIs(":") then do; tp=tp+1; iterate; end; leave; end; self~xNeed(")"); k=a~items
  if k>3 then call fault "BAD_OPERAND",name "with" k "argument(s); it takes 1 to 3"
  up='"ABCDEFGHIJKLMNOPQRSTUVWXYZ"'; low='"abcdefghijklmnopqrstuvwxyz"'; if name=="%UPPER" then do; from=low; to=up; end; else do; from=up; to=low; end
  x=self~xRun(a[1]); m=x[3]; r=self~fresh("C",m); self~emit("CPYBLAP" r"(1:"m")," x[1]"(1:"m'), " ";')
  if k=1 then self~emit("XLATE" r"(1:"m")," r"(1:"m")," from"," to";")
  else do; st=self~xVar(a[2]); ln=self~xRange(a,2,x[2],st); skip=self~fresh("@"); self~emit("CMPNV(B)" ln", 1 / LO("skip");"); self~emit("XLATE" r"("st":"ln")," r"("st":"ln")," from"," to";"); self~place(skip); end
  return .array~of("C",r,1,x[4],m,.nil)
::method xArray private                    /* %MAXARR %MINARR(array {: start {: count}}), %LOOKUPxx(value : array {: start {: count}}) -> an index, or 0 */
  expose tk tp fields
  use arg name
  self~xNeed("("); seek=(name~left(7)=="%LOOKUP"); if seek then do; v=self~xOr; self~xNeed(":"); end
  if tp>tk~items then call fault "BAD_OPERAND",name "ends where its array should stand"
  w=tk[tp][2]; if tk[tp][1]\=="I" then call fault "BAD_OPERAND",name":" w "is no array"; tp=tp+1; f=fields[w]; if f==.nil then call fault "UNDEFINED_LABEL",name":" w "is not defined"; if f~elements=0 | f~table then call fault "BAD_OPERAND",name":" w "is no array"
  kind=name~right(2); if seek & f~sequence=="" then call fault "BAD_OPERAND",name "needs an array with ASCEND or DESCEND:" w
  i=self~fresh("B"); last=self~fresh("B"); r=self~fresh("B"); top=self~fresh("@"); next=self~fresh("@"); take=self~fresh("@"); out=self~fresh("@"); n=self~count(f); self~emit("CPYNV" i", 1;"); self~emit("CPYNV" last"," n";"); self~emit("CPYNV" r", 0;")
  if self~xIs(":") then do
    tp=tp+1; self~emit("CPYNV" i"," self~xInt(self~xOr)";"); bad=self~fresh("@"); ok=self~fresh("@"); self~emit("CMPNV(B)" i", 1 / LO("bad");"); self~emit("CMPNV(B)" i"," n "/ HI("bad");")
    if self~xIs(":") then do; tp=tp+1; self~emit("CPYNV" last"," self~xInt(self~xOr)";"); self~emit("CMPNV(B)" last", 0 / LO("bad");"); self~emit("ADDN(S)" last"," i";"); self~emit("SUBN(S)" last", 1;"); self~emit("CMPNV(B)" last"," n "/ HI("bad");"); end
    self~emit("B" ok";"); self~place(bad); self~message("RPG0121","An array index is out of range, in" name".",0); self~place(ok)
  end
  self~xNeed(")")
  self~place(top); self~emit("CMPNV(B)" i"," last "/ HI("out");"); e=self~xElement(f,i)
  if seek then do
    equal=(kind=="LE" | kind=="GE"); below=(kind~left(1)=="L")
    if equal then do; same=self~fresh("@"); self~emit("CMPBLA(B)" self~xCompare(e,"EQ",v)[2]', "1" / EQ('same");"); end
    self~emit("CMPBLA(B)" self~xCompare(e,word("HI LO",1+below),v)[2]', "1" / NEQ('next");"); self~emit("CPYNV" r"," i";")
    if below=(f~sequence=="D") then self~emit("B" out";")     /* the first element on that side is the nearest; otherwise the last */
    if equal then do; self~emit("B" next";"); self~place(same); self~emit("CPYNV" r"," i";"); self~emit("B" out";"); end
  end
  else do
    self~emit("CMPNV(B)" r", 0 / EQ("take");"); self~emit("CMPBLA(B)" self~xCompare(e,word("HI LO",1+(name=="%MINARR")),self~xElement(f,r))[2]', "1" / NEQ('next");"); self~place(take); self~emit("CPYNV" r"," i";")
  end
  self~place(next); self~emit("ADDN(S)" i", 1;"); self~emit("B" top";"); self~place(out); return .RpgValue~number(r,9,0)
::method xPadded private                   /* characters whose length the program finds while it runs, as all their places with blanks behind */
  use arg v
  if v[4]~datatype("W") then return v
  f=self~xFixed(v); return .array~of("C",f~left(f~pos("(")-1),1,v[5],v[5],.nil)
::method colons private                    /* the parts between colons, outside of brackets and apostrophes */
  use arg t
  a=.array~new; quote=.false; depth=0; from=1
  do i=1 to t~length; ch=t~subchar(i); if ch=="'" then quote=\quote; if quote then iterate; if ch=="(" then depth=depth+1; if ch==")" then depth=depth-1; if ch==":" & depth=0 then do; a~append(t~substr(from,i-from)); from=i+1; end; end
  a~append(t~substr(from)); return a
::method assignText private                /* an assignment that an operation implies: FOR */
  use arg c,text
  n=c~copy; n~op="EVAL"; n~two=text; n~result=""; n~one=""; n~adjust=""
  self~assign(n)
::method wholeNames private                /* ARR(*) in an assignment is ARR */
  use arg t
  k=t~pos("(*)"); do while k>0
    b=k-1; do while b>0; if t~subchar(b)~upper~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$.")>0 then leave; b=b-1; end; w=t~substr(b+1,k-b-1)~upper; f=.nil; if w\=="" & t~left(k)~countStr("'")//2=0 then f=self~fieldOf(w)
    if f\==.nil then if f~elements>0 & t~left(b)~strip~right(6)~upper\=="%ADDR(" then do; t=t~left(k-1)||t~substr(k+3); k=t~pos("(*)",k); iterate; end
    k=t~pos("(*)",k+1); end
  return t
::method assign private                    /* EVAL: target = expression.  A number that does not fit is an error here, RPG's status 103 */
  expose tk tp ends vary
  use arg c
  self~none(c,"H"); if c~result\=="" then call fault "BAD_OPERAND","EVAL takes an expression, and no result field"
  two=self~wholeNames(c~two); self~alikeNow=0; parse upper var two a "=" b; a=self~fieldOf(a~strip); b=self~fieldOf(b~strip); if a\==.nil & b\==.nil then if a~type=="D" & b~type=="D" then if a~root==b~root & a~root\=="" then self~alikeNow=1; drop a b
  e=two~pos("=")     /* n += 3 is n = n + (3) */
  if e>3 then if two~substr(e-2,2)=="**" & two~left(e-3)~pos("'")=0 & two~left(e-3)~verify("+-*/=<>","M")=0 then do; two=two~left(e-3)~strip "=" two~left(e-3)~strip "** ("two~substr(e+1)~strip")"; e=0; end
  if e>2 then if pos(two~substr(e-1,1),"+-*/")>0 & two~left(e-2)~pos("'")=0 & two~left(e-2)~verify("+-*/=<>","M")=0 then two=two~left(e-2)~strip "=" two~left(e-2)~strip two~substr(e-1,1) "("two~substr(e+1)~strip")"
  if two~pos(")")>0 then if self~anyInner then if self~innerAssign(c,two) then return
  tk=self~xTokens(two); tp=1; if tk~items<3 | tk[1][1]\=="I" then call fault "BAD_OPERAND","EVAL needs a field, =, and an expression"
  if tk[2][2]=="(" then do; f=self~fieldOf(tk[1][2]); if f\==.nil then if f~type=="P" then call fault "NOT_MODELLED","the pointer" tk[1][2] "inside of an array","Modelled: pointers that stand alone, or in a data structure without DIM."; end
  if tk[1][2]=="%SUBST" then do                 /* the value goes into that part of the field: blanks behind it, or cut off */
    if c~op=="EVALR" | c~adjust\=="" | two\==c~two then call fault "NOT_MODELLED","%SUBST as a target with EVALR, an extender or +=","Modelled: %SUBST(field:start:length) = characters."
    tp=2; self~substTarget; return
  end
  if tk[1][2]=="%ELEM" then do; self~elemTarget; return; end
  if tk[1][2]=="%STR" then do; self~stringTarget; return; end
  if tk[1][2]=="%SUBARR" then do; tp=2; a=self~subArraySpan; self~xNeed("="); self~eachElement(a[1],a[2],.RpgValue~number(a[3],9,0),a[4],""); return; end
  if tk[1][2]=="%LEN" then do; self~lengthTarget; return; end
  if tk[1][2]=="%NULLIND" then do                 /* %NULLIND(field) = *ON: the content of the field stays */
    parse value c~two~strip with "(" w; d=1; do q=1 to w~length while d>0; if w~substr(q,1)=="(" then d=d+1; if w~substr(q,1)==")" then d=d-1; end; rest=w~substr(q); w=w~left(q-2)~strip; parse var w w "(" i; w=self~nullName(w~strip~upper); if i\=="" then i="("i; if rest~strip~left(1)\=="=" then call fault "BAD_OPERAND","%NULLIND takes = *ON or = *OFF"; self~assignText(c,w||i rest); return
  end
  if tk[1][2]=="%OCCUR" then do; tp=2; self~xNeed("("); w=tk[tp][2]; tp=tp+1; self~xNeed(")"); self~xNeed("="); d=c~copy; d~op="OCUR"; d~two=w; n=self~fresh("B"); self~emit("CPYNV" n"," self~xInt(self~xOr)";"); self~occurrenceTo(c,w,n); return; end
  w=tk[1][2]; tp=2; vf=.nil; back=""; if w~left(1)=="%" then call fault "NOT_MODELLED","EVAL into" w
  g=self~fieldOf(w); if g\==.nil then if g~type=="P" then do; self~xNeed("="); v=self~xOr; if tp<=tk~items then call fault "BAD_OPERAND","the expression goes on with '"tk[tp][2]"'"; self~pointerInto(w,v); return; end
  if g\==.nil & self~xIs("(") then if \g~table & (g~elements>0 | g~dim>0 | g~deep | g~struct) then do     /* an element, by one index or more: the bytes of it, and how the value goes into them */
    ix=.array~new; self~growing=1; do forever; tp=tp+1; if self~xIs("*NEXT") then do; tp=tp+1; ix~append(self~nextOf(g)); end; else ix~append(self~xIndex(self~xNum(self~xOr),g,ix~items+1)); if \self~xIs(",") then leave; end; self~growing=0; self~xNeed(")")
    self~xNeed("="); v=self~xOr; if tp<=tk~items then call fault "BAD_OPERAND","the expression goes on with '"tk[tp][2]"'"
    adjust=c~adjust; if c~op=="EVALR" then do; if adjust\=="" then call fault "BAD_OPERAND","EVALR takes no extender"; adjust="R"; end
    self~xPutPart(g,ix,v,w,adjust); return
  end
  if self~xIs("(") then do
    tp=tp-1; r=self~xPrimary; if \r~isA(.array) then nop; if w=="*IN" then self~ending("")
    g=self~fieldOf(w); if g\==.nil then if g~varying then do; vf=g~copy; vf~name=r[7]; r=.array~of("C",r[7],1,g~length,g~length,.nil); end      /* an element of varying length: all its places, and its own length */
  end
  else if w=="*IN" then do                      /* every indicator from 01 to 99 */
    self~ending(""); self~xNeed("="); b=self~xOr; if self~xKind(b)=="C" & b[6]\==.nil then do; if wordpos(b[6],"0 1")=0 then call fault "BAD_OPERAND","*IN takes an indicator as its value"; b=self~quoted(b[6]); end; else b=self~xBool(b); if tp<=tk~items | c~op=="EVALR" | c~adjust\=="" then call fault "BAD_OPERAND","*IN takes an indicator as its value"
    self~emit("CPYBREP .INS," b";"); return
  end
  else do; vary=1; x=self~value(w,.true); vary=0; if x~field~isA(.RpgField) then if x~field~varying then vf=x~field; if x~whole then do; self~xFillArray(x~field,w,c); return; end; if x~kind=="F" then call fault "NOT_MODELLED","EVAL into" w; if x~constant\==.nil | x~hex\==.nil then call fault "BAD_OPERAND","EVAL into" w", which is a constant"; if x~kind=="N" then r=x; else r=.array~of("C",x~text,1,x~length,x~length,.nil); end
  if (c~precise | self~precisely==1) & self~xKind(r)=="N" then self~least=min(63,r~decimals+(c~adjust=="H"))
  self~xNeed("="); v=self~xOr; self~least=.nil; if tp<=tk~items then call fault "BAD_OPERAND","the expression goes on with '"tk[tp][2]"'"
  adjust=c~adjust
  if c~op=="EVALR" then do; if adjust\=="" | e>2 & c~two\==two then call fault "BAD_OPERAND","EVALR puts characters to the right end of a field: no extender and no +="; adjust="R"; end
  self~xStoreInto(r,vf,v,w,adjust)
::method pointerInto private
  use arg w,v
  k=self~xKind(v); if k=="A" then do; self~addressInto(w,v[2],v[3]); return; end; if k\=="P" then call fault "BAD_OPERAND","EVAL puts something that is no pointer into" w; self~emit("CPYBWP" w"," v[2]";")
/* The heap: 32,752 bytes of the program, taken from front to back.  Before every piece stand 16 bytes with its length.  What DEALLOC gives back is
 * used again when it is the last piece. */
::method heap private
  if self~heapMade==1 then return; self~heapMade=1; self~once(".HEAP","DCL DD .HEAP CHAR(32752) STAT BDRY(16) INIT(X'00');"); self~once(".HP","DCL DD .HP BIN(4) STAT INIT(0);"); self~once(".HL","DCL DD .HL BIN(4) BAS(.HQ);"); self~once(".HQ","DCL SPCPTR .HQ;"); self~once(".HV","DCL DD .HV CHAR(32736) BAS(.HQ);"); self~once(".HW","DCL DD .HW CHAR(32736) BAS(.HZ);"); self~once(".HZ","DCL SPCPTR .HZ;")
::attribute heapMade private
::method take private                      /* n bytes -> the pointer to them in .HZ, and its length is noted */
  use arg n
  self~heap; bad=self~fresh("@"); ok=self~fresh("@"); m=self~fresh("B"); self~emit("CMPNV(B)" n", 1 / LO("bad");"); self~emit("ADDN" m"," n", 15;"); self~emit("DIV(S)" m", 16;"); self~emit("MULT(S)" m", 16;"); self~emit("ADDN(S)" m", 16;"); self~emit("ADDN(S)" m", .HP;"); self~emit("CMPNV(B)" m", 32752 / NHI("ok");"); self~place(bad); self~message("RPG0425","Storage of that size cannot be allocated.",0); self~place(ok)
  self~emit("SETSPP .HQ, .HEAP;"); self~emit("ADDSPP .HQ, .HQ, .HP;"); self~emit("CPYNV .HL," n";"); self~emit("ADDSPP .HZ, .HQ, 16;"); self~emit("CPYNV .HP," m";")
::method xAlloc private
  expose tk tp
  use arg name
  self~xNeed("("); old=.nil; if name=="%REALLOC" then do; old=self~xOr; if self~xKind(old)\=="P" then call fault "BAD_OPERAND","%REALLOC takes a pointer and a size"; self~xNeed(":"); end
  n=self~fresh("B"); self~emit("CPYNV" n"," self~xInt(self~xOr)";"); self~xNeed(")"); self~take(n); p=self~pointerTemp; self~emit("CPYBWP" p", .HZ;")
  if old\==.nil then do; l=self~fresh("B"); self~emit("CPYBWP .HQ," old[2]";"); less=self~fresh("@"); self~emit("ADDSPP .HQ, .HQ, -16;"); self~emit("CPYNV" l", .HL;"); self~emit("CMPNV(B)" l"," n "/ NHI("less");"); self~emit("CPYNV" l"," n";"); self~place(less); self~emit("ADDSPP .HQ, .HQ, 16;"); self~emit("CPYBLA .HW(1:"l"), .HV(1:"l");"); end
  return .array~of("P",p)
::method dealloc private                   /* DEALLOC{(N)} pointer */
  use arg c
  parse value c~two with "(" ext ")" w; w=w~strip; f=self~fieldOf(w); if f==.nil then call fault "UNDEFINED_LABEL","DEALLOC:" w "is not defined"; if f~type\=="P" then call fault "BAD_OPERAND","DEALLOC of" w", which is no pointer"
  self~heap; w=f~name; bad=self~fresh("@"); ok=self~fresh("@"); done=self~fresh("@"); self~emit("CMPPTRT(B)" w", X'00' / EQ("bad");"); self~emit("CPYBWP .HQ," w";"); self~emit("ADDSPP .HQ, .HQ, -16;"); self~emit("CMPNV(B) .HL, 1 / NLO("ok");")
  self~place(bad); self~message("RPG0426","The pointer for DEALLOC does not point to allocated storage.",0); self~place(ok); m=self~fresh("B"); o=self~fresh("B"); self~emit("SETSPP .HZ, .HEAP;"); self~emit("SUBSPPFO" o", .HQ, .HZ;"); self~emit("ADDN" m", .HL, 15;"); self~emit("DIV(S)" m", 16;"); self~emit("MULT(S)" m", 16;"); self~emit("ADDN(S)" m", 16;"); self~emit("ADDN(S)" m"," o";"); self~emit("CPYNV .HL, 0;"); self~emit("CMPNV(B)" m", .HP / NEQ("done");"); self~emit("CPYNV .HP," o";"); self~place(done)
  if ext~pos("N")>0 then self~emit("CPYBWP" w", *;")
::method xString0 private                  /* %STR(pointer {: length}): the characters up to a X'00' */
  expose tk tp
  self~xNeed("("); v=self~xOr; n=32767; if self~xIs(":") then do; tp=tp+1; n=self~xInt(self~xOr); end; self~xNeed(")"); if self~xKind(v)=="A" then v=self~xAddress(v); if self~xKind(v)\=="P" then call fault "BAD_OPERAND","%STR takes a pointer"
  self~once(".SQ","DCL SPCPTR .SQ;"); self~once(".SV","DCL DD .SV(32767) CHAR(1) BAS(.SQ);"); self~emit("CPYBWP .SQ," v[2]";"); t=self~fresh("C",32767); i=self~fresh("B"); l=self~fresh("B"); top=self~fresh("@"); out=self~fresh("@"); self~emit("CPYNV" l", 0;"); self~emit("CPYNV" i", 1;")
  self~place(top); self~emit("CMPNV(B)" i"," n "/ HI("out");"); self~emit("CMPBLA(B) .SV("i"), X'00' / EQ("out");"); ok=self~fresh("@"); self~emit("CMPNV(B)" i", 32767 / NHI("ok");"); self~message("ASM0004","%STR of more than 32,767 characters is not modelled.",0); self~place(ok); self~emit("CPYBLA" t"("i":1), .SV("i");"); self~emit("CPYNV" l"," i";"); self~emit("ADDN(S)" i", 1;"); self~emit("B" top";"); self~place(out); return .array~of("C",t,1,l,1024,.nil)
::method stringTarget private              /* %STR(pointer : length) = characters: they and a X'00' behind them */
  expose tk tp
  tp=2; self~xNeed("("); v=self~xOr; self~xNeed(":"); n=self~xVar(self~xOr); self~xNeed(")"); self~xNeed("="); if self~xKind(v)=="A" then v=self~xAddress(v); if self~xKind(v)\=="P" then call fault "BAD_OPERAND","%STR takes a pointer"; x=self~xRun(self~xOr); if tp<=tk~items then call fault "BAD_OPERAND","the expression goes on with '"tk[tp][2]"'"
  self~once(".SQ","DCL SPCPTR .SQ;"); self~once(".SW","DCL DD .SW CHAR(32767) BAS(.SQ);"); self~emit("CPYBWP .SQ," v[2]";"); l=self~fresh("B"); m=self~fresh("B"); self~emit("SUBN" m"," n", 1;"); self~emit("CPYNV" l"," x[2]";"); ok=self~fresh("@"); self~emit("CMPNV(B)" l"," m "/ NHI("ok");"); self~emit("CPYNV" l"," m";"); self~place(ok); none=self~fresh("@"); self~emit("CMPNV(B)" l", 1 / LO("none");"); self~emit("CPYBLA .SW(1:"l")," x[1]"(1:"l");"); self~place(none); self~emit("ADDN(S)" l", 1;"); self~emit("CPYBLA .SW("l":1), X'00';")
/* ---- data areas: IN, OUT, UNLOCK ---- */
::method dataAreaOperation private
  expose order
  use arg c
  parse value c~two with op rest; parse var op op "(" ext ")"; lock=(rest~word(1)=="*LOCK"); if lock then rest=rest~subword(2); w=rest~strip; f=self~fieldOf(w); if w=="*DTAARA" then do; some=0; do g over order; if \g~isA(.RpgField) then iterate; if g~area=="" then iterate; some=some+1; d=c~copy; d~two=op"("ext")" word("- *LOCK",1+lock)~strip("B","-") g~name; self~dataAreaOperation(d); end; if some=0 then call fault "BAD_OPERAND",op "*DTAARA without a data area in the program"; return; end; if f==.nil then call fault "UNDEFINED_LABEL",op":" w "is not defined"; if f~area=="" then call fault "BAD_OPERAND",op "of" w", which has no DTAARA"
  n=f~length; if n>2000 then call fault "NOT_MODELLED","the data area" f~area "of" n "characters"; e=(ext~pos("E")>0); self~once(".DA","DCL DD .DA CHAR(2000) AUTO;"); self~once(".DAL","DCL DD .DAL BIN(4) AUTO;"); self~rtAreas; self~daMade
  number=(f~type=="N"); if number then do; n=f~length%2+1; da=".DA."f~length"."f~decimals; self~once(da,"DCL DD" da "PKD("f~length","f~decimals") DEF(.DA);"); self~emit("CPYNV" da"," f~name";"); end; else self~emit("CPYBLAP .DA," f~name', " ";')
  self~emit("CPYNV .DAL," n";"); self~rtPut("A",'"'f~area'"'); self~emit('CPYBLAP .RT.OP, "DA'op'", " ";'); self~emit('CPYBLAP .RT.F1, "'word("- LOCK",1+lock)'", " ";'); self~emit('CPYBLAP .RT.F2, "'word("C N"f~length"."f~decimals,1+number)'", " ";'); self~emit("CPYNV .RT.ST, 0;"); self~emit("CALLX .P.MIRPGRT, .RTD, *;")
  if e then do; self~once(".ERR",'DCL DD .ERR CHAR(1) STAT INIT("0");'); self~statusField; self~emit('CPYBLA .ERR, "0";'); self~emit("CPYNV .ST, .RT.ST;"); end; ok=self~fresh("@"); done=self~fresh("@"); self~emit("CMPNV(B) .RT.ST, 0 / EQ("ok");")
  if e then self~emit('CPYBLA .ERR, "1";'); else do; do x over .array~of("401 The data area was not found.","411 The data area does not match the field of the program.","412 The data area is not locked for output.","432 The data area is locked already."); parse var x s t; no=self~fresh("@"); self~emit("CMPNV(B) .RT.ST," s "/ NEQ("no");"); self~message("RPG0"s,t,0); self~place(no); end; end
  self~emit("B" done";"); self~place(ok); if op=="IN" then if number then self~emit("CPYNV" f~name"," da";"); else self~emit("CPYBLA" f~name", .DA(1:"n");"); self~place(done)
::method daMade private
  expose lists
  if self~daDone==1 then return; self~daDone=1; lists~append("DCL OL .RTD (.RT, .DA, .DAL) ARG;")
::attribute daDone private
/* ---- the program status data structure ---- */
::method psdsPut private                   /* characters to a place of it, as far as it is long enough */
  use arg at,n,t
  f=self~psds; if f~length<at+n-1 then return; self~emit("CPYBLAP" f~name"("at":"n")," t', " ";')
::method psdsStart private
  f=self~psds; if f==.nil then return; self~emit("CPYBREP" f~name', " ";'); if f~length>=170 then do; self~messageAreas; self~emit('CPYBREP .M.ID, " ";'); end; do x over .array~of("11 5","16 5","37 3","197 3","264 6","270 6","276 6","282 6"); parse var x a n; self~psdsPut(a,n,'"'copies("0",n)'"'); end
  n='"'self~programName~left(10)'"'; self~psdsPut(1,10,n); self~psdsPut(334,10,n); self~psdsPut(344,10,n); self~psdsPut(81,10,'"QTEMP     "'); self~psdsPut(244,10,'"QPADEV0001"'); self~psdsPut(254,10,'"QPGMR     "'); self~psdsPut(358,10,'"QPGMR     "'); self~psdsPut(264,6,'"000001"')
  if f~length>=275 then do; self~rt("DTNOW","D"); self~once(".PSD","DCL DD .PSD CHAR(6) AUTO;"); self~emit("CPYBLA .PSD(1:2), .RT.R(6:2);"); self~emit("CPYBLA .PSD(3:2), .RT.R(9:2);"); self~emit("CPYBLA .PSD(5:2), .RT.R(3:2);"); self~psdsPut(270,6,".PSD"); self~psdsPut(276,6,".PSD"); end
  if f~length>=287 then do; self~rt("DTNOW","T"); self~emit("CPYBLA .PSD(1:2), .RT.R(1:2);"); self~emit("CPYBLA .PSD(3:2), .RT.R(4:2);"); self~emit("CPYBLA .PSD(5:2), .RT.R(7:2);"); self~psdsPut(282,6,".PSD"); end
  if f~length>=39 then do; b=self~fresh("B"); self~emit("STPLLEN" b";"); self~once(".PSC","DCL DD .PSC CHAR(3) AUTO;"); self~once(".PS3","DCL DD .PS3 ZND(3,0) DEF(.PSC);"); self~emit("CPYNV .PS3," b";"); self~psdsPut(37,3,".PSC"); end
::method psdsError private                 /* after an error: the status, the one before, the message and its text */
  use arg again=.false
  f=self~psds; if f==.nil then return; self~once(".PSZC","DCL DD .PSZC CHAR(5) AUTO;"); self~once(".PSZ","DCL DD .PSZ ZND(5,0) DEF(.PSZC);"); self~emit("CPYNV .PSZ, .ST;")
  if f~length>=20 & \again then self~emit("CPYBLA" f~name"(16:5)," f~name"(11:5);"); self~psdsPut(11,5,".PSZC"); if again then return
  if f~length>=46 then do; no=self~fresh("@"); self~emit("CPYBLA" f~name"(40:7), .E.ID;"); self~emit('CMPBLA(B) .E.ID(1:3), "RPG" / NEQ('no");"); self~emit("CPYBLA" f~name'(40:3), "RNX";'); self~place(no); end
  if f~length>=170 then do; self~messageAreas; self~emit("CPYBLAP" f~name'(91:80), .E.ID, " ";'); no=self~fresh("@"); self~emit("CMPBLA(B) .M.ID, .E.ID / NEQ("no");"); self~emit("CPYBLAP" f~name'(91:80), .M.TEXT, " ";'); self~place(no); no=self~fresh("@"); self~emit("CMPNV(B) .ST, 202 / NEQ("no");"); self~emit("CPYBREP" f~name'(91:80), " ";'); self~place(no); end      /* IBM: the text of a CPF message is there with the status 9999 only */
::method xmlEnded private                  /* the status of an XML operation: an error of the program, or with the extender E %ERROR and %STATUS */
  use arg c
  if c~errExt then do; c~errUsed=.true; self~statusField; self~once(".ERR",'DCL DD .ERR CHAR(1) STAT INIT("0");'); end
  ok=self~fresh("@"); done=self~fresh("@"); if c~errExt then do; self~emit('CPYBLA .ERR, "0";'); self~emit("CPYNV .ST, 0;"); end; self~emit("CMPNV(B) .RT.ST, 0 / EQ("ok");")
  if c~errExt then do; self~emit('CPYBLA .ERR, "1";'); self~emit("CPYNV .ST, .RT.ST;"); end
  else do; no=self~fresh("@"); self~emit("CMPNV(B) .RT.ST, 353 / NEQ("no");"); self~message("RPG0353","The XML document does not match the RPG variable.",0); self~place(no); self~message("RPG0351","Error in parsing the XML document.",0); end
  self~place(ok)
/* XML-SAX %HANDLER(procedure : area) %XML(document {: options}).  The runtime takes the document apart; then each event is a call of the procedure, written here
 * as the program would write it.  What the procedure gets stands in fields of the program: @@SXE event, @@SXP pointer, @@SXL length, @@SXX exception */
::method xmlSax private
  expose tk tp decls lists
  use arg c
  t=c~two~strip; tk=self~xTokens(t); tp=1; if \self~xIs("%HANDLER") then call fault "BAD_OPERAND","XML-SAX needs %HANDLER(procedure : area)"; hand=self~handlerOf(t,"XML-SAX"); h=hand[1]; area=hand[2]
  doc=self~xmlSource("XML-SAX","doc ccsid"); self~rtAreas
  if self~saxMade\==1 then do
    self~saxMade=1; k=.directory~new; do x over .array~of("@@SXR I 10","@@SXE I 10","@@SXL I 20","@@SXX I 10"); parse var x n y z; a=self~described(n,y,z,0,k,"P"); self~dressed(self~define(n,a["type"],a["length"],a["decimals"]),a); end
    g=self~define("@@SXP","P",16,0); g~store="P*"; g=self~define("@@SXT","C",32767,0); g~addressed=.true
    decls~append("DCL DD .SX.E BIN(4) AUTO;"); decls~append("DCL DD .SX.L BIN(4) AUTO;"); decls~append("DCL DD .SX.X BIN(4) AUTO;"); lists~append("DCL OL .SXA (.RT, @@SXT, .SX.E, .SX.L, .SX.X) ARG;")
  end
  n=self~fresh("@")~substr(3); lists~append("DCL OL .XA"n "(.RT," doc[1]") ARG;"); self~emit('CPYBLAP .RT.OP, "SAXOPEN", " ";'); self~emit("CPYNV .RT.LA," doc[2]";"); self~emit("CALLX .P.MIRPGRT, .XA"n", *;")
  top=self~fresh("@"); out=self~fresh("@"); has=self~fresh("@"); go=self~fresh("@"); self~place(top)
  self~emit('CPYBLAP .RT.OP, "SAXNEXT", " ";'); self~emit("CALLX .P.MIRPGRT, .SXA, *;"); self~emit("CMPNV(B) .SX.E, 0 / EQ("out");"); self~emit("CPYNV @@SXE, .SX.E;"); self~emit("CPYNV @@SXX, .SX.X;")
  long=self~fresh("N",31,0); self~emit("CPYNV" long", .SX.L;"); self~xSave(self~fieldOf("@@SXL"),"@@SXL",.RpgValue~number(long,10,0)); self~emit("CMPNV(B) .SX.L, 0 / NLO("has");"); self~assignText(c,"@@SXP = *NULL"); self~emit("B" go";"); self~place(has); self~assignText(c,"@@SXP = %ADDR(@@SXT)"); self~place(go)
  self~assignText(c,"@@SXR =" h"("area":@@SXE:@@SXP:@@SXL:@@SXX)"); self~emit("CMPNV(B) @@SXR, 0 / EQ("top");")
  self~emit('CPYBLAP .RT.OP, "SAXSTOP", " ";'); self~emit("CALLX .P.MIRPGRT, .SXA, *;"); self~emit("B" top";")
  self~place(out); self~psdsCode(".SX.X"); self~xmlEnded(c)
::attribute bigFields private
::attribute saxMade private
::method psdsCode private                  /* PSDS places 368 to 371: the return code of the XML parser */
  use arg v
  f=self~psds; if f==.nil then return; if f~length<371 then return; self~once(".PSX","DCL DD .PSX CHAR(4) AUTO;"); self~once(".PSXN","DCL DD .PSXN BIN(4) DEF(.PSX);"); self~emit("CPYNV .PSXN," v";"); self~emit("CPYBLA" f~name"(368:4), .PSX;")
::method xmlSource private                 /* %XML(document {: 'options'}) -> where it is and its length; the options are in xmlOptions */
  expose tk tp
  use arg op,known
  if \self~xIs("%XML") then call fault "BAD_OPERAND",op "needs %XML behind its first operand"; tp=tp+1; self~xNeed("("); doc=self~xRun(self~xOr); opt=""; if self~xIs(":") then do; tp=tp+1; v=self~xChar(self~xOr); if v[6]==.nil then call fault "NOT_MODELLED","the options of %XML as something that is no literal"; opt=v[6]; end; self~xNeed(")"); if tp<=tk~items then call fault "BAD_OPERAND",op "goes on with '"tk[tp][2]"'"
  do o over opt~makearray(" "); parse lower var o k "=" x; if wordpos(k,known)=0 | k=="doc" & x\=="string" | k=="ccsid" & x\=="job" then call fault "NOT_MODELLED","the option '"o"' of %XML","Modelled for" op":" known", with doc=string and ccsid=job."; end
  self~xmlOptions=opt; return doc
::attribute xmlOptions private
::method xmlInto private                   /* XML-INTO target %XML(document {: options}): the runtime gets the document, a map of the target and its storage */
  expose tk tp order decls lists
  use arg c
  tk=self~xTokens(c~two); tp=1; w=tk[1][2]; hand=.nil; if w=="%HANDLER" then do; hand=self~handlerOf(c~two,"XML-INTO"); f=self~handedArray(hand[1]); w=f~name; end; else if tk[1][1]\=="I" then call fault "NOT_MODELLED","XML-INTO" w; f=self~fieldOf(w); if f==.nil then call fault "UNDEFINED_LABEL","XML-INTO:" w "is not defined"; if hand==.nil then tp=2
  if f~deep | f~struct | f~owner\==.nil | f~based\=="" | f~frame\=="" & f~elements>0 then call fault "NOT_MODELLED","XML-INTO into" w,"Modelled: a field, an array or a data structure of its own."
  doc=self~xmlSource("XML-INTO","path case allowmissing allowextra trim doc ccsid"); opt=self~xmlOptions; if hand\==.nil & (" "opt~lower)~pos(" path=")=0 then call fault "BAD_OPERAND","XML-INTO with %HANDLER and without the option path","IBM: the option is needed there; it names the elements."
  many=max(f~dim,f~elements); size=f~native; if f~type=="D" then size=f~length; at=f~name; if many>0 then at=".A."at; if f~varying & f~type\=="D" then call fault "NOT_MODELLED","XML-INTO into" w", which has a varying length and is no subfield"
  map=(w~substr(max(1,w~lastPos("..")+2*(w~pos("..")>0)))) many size f~type"|"; list=.array~of(f); if f~type=="D" then do; list=.array~new; do g over order; if g~owner==f then list~append(g); end; end
  do g over list
    if g~type=="P" then call fault "NOT_MODELLED","XML-INTO into" w "with the pointer" g~name; rel="."; if g\==f then rel=g~name~substr(f~prefix~length+1); d=""; do x over g~dims; if x[2]\=="L" then d=d||x[1]||"*"||x[2]","; end; t=g~type; if t=="N" then t=g~store||copies("U",g~unsigned); if g~date then t="D"g~dt||g~fmt; if g~varying then t="V"; if g~struct then t="D"; pos=1; if g~owner\==.nil then pos=g~from-g~ahead
    map=map||rel t pos g~length g~decimals d~strip("T",",")"|"
  end
  if map~length>32000 then call fault "NOT_MODELLED","XML-INTO into so large a structure"; n=self~fresh("@")~substr(3); decls~append("DCL DD .XM"n "CHAR("map~length") STAT INIT(X'"toEbcdic(map)~c2x"');"); decls~append("DCL DD .XO"n "CHAR("opt~length+1") STAT INIT(X'"toEbcdic(opt" ")~c2x"');"); decls~append("DCL DD .XL"n "CHAR(32) STAT INIT(' ');"~translate('"',"'")); self~rtAreas; lists~append("DCL OL .XA"n "(.RT," doc[1]", .XM"n", .XO"n"," at") ARG;")
  top=max(1,many); if f~live=="VAR" then top=".E."f~name; if f~live=="AUTO" then do; b=self~fresh("B"); self~emit("CPYNV" b"," many";"); self~emit("CPYNV .E."f~name", 0;"); self~fill(f,b); end
  if hand\==.nil then do; skip=self~fresh("B"); again=self~fresh("@"); over=self~fresh("@"); self~emit("CPYNV" skip", 0;"); self~place(again); d=.RpgOperation~new; d~line=c~line; d~op="CLEAR"; d~one=""; d~two=""; d~result=w; if f~type=="D" then self~clearStructure(f); else self~clear(d); top=skip; end
  self~emit('CPYBLAP .RT.OP, "'word("XMLINTO XMLPART",1+(hand\==.nil))'", " ";'); self~emit("CPYNV .RT.LA," doc[2]";"); self~emit("CPYNV .RT.LB," top";"); self~emit("CPYNV .RT.LR," map~length";"); self~emit("CPYNV .RT.ST," opt~length";"); self~emit("CALLX .P.MIRPGRT, .XA"n", *;")
  if f~live=="AUTO" then self~emit("CPYNV .E."f~name", .RT.LR;")
  if hand\==.nil then do                           /* the procedure gets as many elements as its array has, until there are no more */
    self~emit("CMPNV(B) .RT.ST, 0 / NEQ("over");"); self~emit("CMPNV(B) .RT.LR, 0 / EQ("over");"); got=self~fresh("B"); self~emit("CPYNV" got", .RT.LR;"); self~emit("CPYNV @@XIN," got";"); self~assignText(c,"@@XIR =" hand[1]"("hand[2]":"w":@@XIN)")
    go=self~fresh("@"); self~emit("CMPNV(B) @@XIR, 0 / EQ("go");"); self~emit("CPYNV .RT.ST, 351;"); self~once(".XIC","DCL DD .XIC BIN(4) AUTO;"); self~emit("CPYNV .XIC, 301;"); self~psdsCode(".XIC"); self~emit("B" over";"); self~place(go)
    self~emit("ADDN(S)" skip"," got";"); self~emit("CPYNV .RT.ST, 0;"); self~emit("CMPNV(B)" got"," many "/ EQ("again");"); self~place(over)
  end
  self~xmlEnded(c)
::method handlerOf private                 /* %HANDLER(procedure : area) at the beginning of an operation -> both, as they are written */
  expose tk tp
  use arg t,op
  tp=2; self~xNeed("("); h=tk[tp][2]; tp=tp+1; self~xNeed(":"); parse var t "(" . ":" area; d=1; do q=1 to area~length while d>0; if area~substr(q,1)=="(" then d=d+1; if area~substr(q,1)==")" then d=d-1; end; area=area~left(q-2)~strip
  d=1; do while d>0; if tp>tk~items then call fault "BAD_OPERAND",op t; if self~xIs("(") then d=d+1; if self~xIs(")") then d=d-1; tp=tp+1; end; return .array~of(h,area)
::method handedArray private               /* a field of the program like the second parameter of the procedure */
  expose procs order
  use arg h
  p=procs[h]; if p==.nil then call fault "UNDEFINED_LABEL","%HANDLER("h"): the procedure is not in the source"; if p~params~items\==3 then call fault "BAD_OPERAND",h "as the handler of XML-INTO has" p~params~items "parameters","IBM: the area, the array (CONST), and the number of its elements (10U 0, VALUE)."
  g=p~params[2][1]; many=max(g~dim,g~elements); if many=0 then call fault "BAD_OPERAND","the second parameter of" h", which is no array"
  if self~handed==.nil then do; self~handed=.directory~new; k=.directory~new; do x over .array~of("@@XIR I 10","@@XIN U 10"); parse var x n y z; a=self~described(n,y,z,0,k,"P"); self~dressed(self~define(n,a["type"],a["length"],a["decimals"]),a); end; end
  f=self~handed[h]; if f\==.nil then return f; n="@@XI"self~handed~items+1
  if g~type=="D" then f=self~made(n,.array~of("LIKEDS",g),many); else do; f=self~define(n,g~type,g~length,g~decimals,many); f~store=g~store; f~varying=g~varying; f~front=g~front; f~dt=g~dt; f~fmt=g~fmt; f~unsigned=g~unsigned; f~ind=g~ind; end
  self~handed[h]=f; return f
::attribute handed private
::method xEditWord private                 /* %EDITW(number : 'edit word') */
  self~xNeed("("); v=self~xShown(self~xNum(self~xOr)); self~xNeed(":"); w=self~xChar(self~xOr); self~xNeed(")"); if w[6]==.nil then call fault "BAD_OPERAND","the edit word of %EDITW is a literal"; return self~editWord(v,w[6])
::method editWord private
  use arg v,m
  d=v~digits
  /* IBM: a blank takes a digit; the first 0 or * ends zero suppression and takes one too; & is a blank; CR or - behind the digits shows when the number is negative; $ right before the zero floats */
  n=m~length; body=n; do i=n to 1 by -1; if pos(m~subchar(i)," 0*")>0 then do; body=i; leave; end; end; places=0; do i=1 to body; if pos(m~subchar(i)," 0*")>0 then places=places+1; end
  cur=m~left(body)~pos("$"); floating=.false; if cur>0 then do; z1=m~verify("0*","M"); floating=(z1=cur+1); if \floating & cur\=1 then call fault "NOT_MODELLED","the edit word '"m"'","A currency sign stands first, or right before the 0 that ends zero suppression."; if floating then do; m=m~overlay(" ",cur); d=d+1; end; end      /* IBM's examples: the digits fill the place of a floating sign too, and the first place is the one that is left for it */
  if floating then do; d=d-1; if places+1\=d+1 then places=0; else places=d+1; end
  if places\=d & places\=d+1 then call fault "NOT_MODELLED","the edit word '"m"' for" d "digits","Modelled: as many blanks as digits, or one more, with 0 or *, and without $."
  stop=0; fill=" "; do i=1 to body; if pos(m~subchar(i),"0*")>0 then do; stop=i; if m~subchar(i)=="*" then fill="*"; leave; end; end
  z=self~image2(v,.true); if z~left(1)=='"' | z~left(2)=="X'" then do; y=self~fresh("C",d); self~emit("CPYBLA" y"(1:"d")," z";"); z=y; end
  r=self~fresh("C",n); t=""; runs=.array~new; k=0; if places=d+1 then k=-1; do i=1 to body; x=m~subchar(i); if pos(x," 0*")>0 then do; k=k+1; if k>0 then runs~append(.array~of(i,k)); t=t||"0"; end; else t=t||x~translate(" ","&"); end; t=t||m~substr(body+1)~translate(" ","&"); self~emit("CPYBLA" r"(1:"n")," self~quoted(t)";"); do x over runs; self~emit("CPYBLA" r"("||x[1]":1)," z"("||x[2]":1);"); end
  p=self~fresh("B"); list='"0'; do x over t~left(body)~makearray(""); if x\=="0" & list~pos(x)=0 & x\=='"' then list=list||x; end; list=list'"'; last=body; if stop>0 then last=stop; some=self~fresh("@"); none=self~fresh("@"); inside=self~fresh("@"); self~emit("VERIFY" p"," r"(1:"body")," list";"); self~emit("CMPNV(B)" p", 0 / NEQ("some");"); self~emit("CPYNV" p"," body+1";"); self~place(some); self~emit("SUBN(S)" p", 1;"); self~emit("CMPNV(B)" p"," last "/ NHI("inside");"); self~emit("CPYNV" p"," last";"); self~place(inside); self~emit("CMPNV(B)" p", 1 / LO("none");"); self~emit("CPYBREP" r"(1:"p"),"' "'fill'";'); self~place(none)
  if floating then do; f0=self~fresh("B"); self~emit("VERIFY" f0"," r"(1:"body'), " ";'); nof=self~fresh("@"); self~emit("SUBN(S)" f0", 1;"); self~emit("CMPNV(B)" f0", 1 / LO("nof");"); self~emit("CPYBLA" r"("f0':1), "$";'); self~place(nof); end; if cur=1 & \floating then self~emit("CPYBLA" r'(1:1), "$";')
  tail=m~substr(body+1); if tail~pos("CR")>0 | tail~pos("-")>0 then do; plus=self~fresh("@"); at=tail~pos("CR"); l=2; if at=0 then do; at=tail~pos("-"); l=1; end; self~emit("CMPNV(B)" v~text", 0 / LO("plus");"); self~emit("CPYBREP" r"("body+at":"l'), " ";'); self~place(plus); end
  return .array~of("C",r,1,n,n,.nil)
::method occurrenceTo private
  use arg c,w,n
  f=self~fieldOf(w); if f==.nil then call fault "UNDEFINED_LABEL","%OCCUR:" w "is not defined"; if f~type\=="D" | f~occurs=0 then call fault "BAD_OPERAND",w "has no occurrences"; bad=self~fresh("@"); ok=self~fresh("@"); self~emit("CMPNV(B)" n", 1 / LO("bad");"); self~emit("CMPNV(B)" n"," f~occurs "/ NHI("ok");"); self~place(bad); self~message("RPG0122","OCCUR goes outside of the data structure.",0); self~place(ok)
  o=self~fresh("B"); self~emit("CPYNV .K."w"," n";"); self~emit("SUBN" o"," n", 1;"); self~emit("MULT(S)" o"," f~length";"); self~emit("SETSPP .Q."w", .O."w";"); self~emit("ADDSPP .Q."w", .Q."w"," o";")
::method lengthTarget private              /* %LEN(varying field) = n: shorter cuts, longer adds blanks */
  expose tk tp
  tp=2; self~xNeed("("); w=tk[tp][2]; tp=tp+1; f=self~fieldOf(w); if f==.nil then call fault "UNDEFINED_LABEL","%LEN:" w "is not defined"; if \f~varying | f~elements>0 | f~deep then call fault "NOT_MODELLED","%LEN of" w "as a target","Modelled: a field of varying length that is no array."; self~xNeed(")"); self~xNeed("="); n=self~xVar(self~xOr); if tp<=tk~items then call fault "BAD_OPERAND","the expression goes on with '"tk[tp][2]"'"; w=f~name
  bad=self~fresh("@"); ok=self~fresh("@"); self~emit("CMPNV(B)" n", 0 / LO("bad");"); self~emit("CMPNV(B)" n"," f~length "/ NHI("ok");"); self~place(bad); self~message("RPG0115","The length of a varying field is out of range for" w".",0); self~place(ok)
  more=self~fresh("B"); at=self~fresh("B"); less=self~fresh("@"); self~emit("SUBN" more"," n", .V."w";"); self~emit("CMPNV(B)" more", 1 / LO("less");"); self~emit("ADDN" at", .V."w", 1;"); self~emit("CPYBREP" w"("at":"more'), " ";'); self~place(less); self~emit("CPYNV .V."w"," n";")
  rest=self~fresh("@"); self~emit("CMPNV(B)" more", 0 / NLO("rest");"); self~emit("ADDN" at"," n", 1;"); self~emit("SUBN" more"," f~length"," n";"); self~emit("CPYBREP" w"("at":"more'), " ";'); self~place(rest)
::method nextOf private                    /* *NEXT of an array with DIM(*AUTO): one more element */
  use arg f
  if f~live\=="AUTO" then call fault "BAD_OPERAND","*NEXT with" f~name", which has no DIM(*AUTO)"
  b=self~fresh("B"); self~emit("ADDN" b", .E."f~name", 1;"); ok=self~fresh("@"); self~emit("CMPNV(B)" b"," max(f~dim,f~elements) "/ NHI("ok");"); self~message("RPG0124","An array with DIM(*AUTO) cannot grow beyond its largest number of elements:" f~name".",0); self~place(ok); self~grow(f,b); return b
::method elemTarget private                /* %ELEM(array {: *KEEP}) = n, for DIM(*VAR) and DIM(*AUTO) */
  expose tk tp fields
  tp=2; self~xNeed("("); w=tk[tp][2]; tp=tp+1; f=fields[w]; if f==.nil then call fault "UNDEFINED_LABEL","%ELEM:" w "is not defined"; if f~live=="" then call fault "BAD_OPERAND","%ELEM of" w "takes no value: it has no DIM(*VAR) and no DIM(*AUTO)"
  keep=.false; if self~xIs(":") then do; tp=tp+1; if self~xIs("*ALLOC") then do      /* room for that many: here there is room for all from the start, as there is on IBM i below 1 MB or so */
      tp=tp+1; self~xNeed(")"); self~xNeed("="); n=self~xVar(self~xOr); ok=self~fresh("@"); self~emit("CMPNV(B)" n"," max(f~dim,f~elements) "/ NHI("ok");"); self~message("RPG0121","An array index is out of range for" w".",0); self~place(ok); return
    end
    if \self~xIs("*KEEP") then call fault "NOT_MODELLED","%ELEM as a target with" tk[tp][2]; tp=tp+1; keep=.true; end
  self~xNeed(")"); self~xNeed("="); n=self~xVar(self~xOr); if tp<=tk~items then call fault "BAD_OPERAND","the expression goes on with '"tk[tp][2]"'"
  bad=self~fresh("@"); ok=self~fresh("@"); less=self~fresh("@"); done=self~fresh("@"); self~emit("CMPNV(B)" n", 0 / LO("bad");"); self~emit("CMPNV(B)" n"," max(f~dim,f~elements) "/ NHI("ok");"); self~place(bad); self~message("RPG0121","An array index is out of range for" w".",0); self~place(ok)
  self~emit("CMPNV(B)" n", .E."f~name "/ NHI("less");"); if \keep then self~fill(f,n); else self~emit("CPYNV .E."f~name"," n";"); self~emit("B" done";"); self~place(less); self~emit("CPYNV .E."f~name"," n";"); self~place(done)
::method xFillArray private                /* array = expression: for each element, with the elements of the arrays in it at the same place.  IBM: as many as the smallest array has */
  expose tk tp fields
  use arg f,w,c
  self~xNeed("="); if c~op=="EVALR" then call fault "NOT_MODELLED","EVALR into the whole array" w; if c~adjust\=="" & c~adjust\=="H" then call fault "BAD_OPERAND","EVAL("c~adjust") into an array"
  if self~xIs("%LIST") then do                   /* array = %LIST(a : b : c): the elements from the first on; the ones behind them stay */
    if f~dim>0 | f~live\=="" then call fault "NOT_MODELLED","%LIST into" w", whose number of elements varies, or whose elements are structures"; do k=tp to tk~items; if tk[k][1]=="I" & tk[k][2]==w then call fault "NOT_MODELLED","%LIST into" w "with elements of" w; end
    tp=tp+1; self~xNeed("("); all=.array~new; do forever; all~append(self~xOr); if \self~xIs(":") then leave; tp=tp+1; end; self~xNeed(")"); if tp<=tk~items then call fault "BAD_OPERAND","the expression goes on with '"tk[tp][2]"'"; do k=1 to min(all~items,f~elements); self~xPutPart(f,.array~of(k),all[k],w,c~adjust); end; return
  end
  self~eachElement(f,w,self~value("1"),.nil,c~adjust)
::attribute each private                   /* the variable with the place, while an expression is worked out for each element of its arrays; else "" */
::method eachElement private
  expose tk tp fields
  use arg f,w,first,many,adjust
  at=tp; n=self~fresh("B"); self~emit("CPYNV" n"," self~count(f)";"); if many\==.nil then self~emit("CPYNV" n"," many";"); arrays=0
  do k=tp to tk~items; if tk[k][1]\=="I" then iterate
    if tk[k][2]=="%SUBARR" then do; hold=tp; tp=k+1; a=self~subArraySpan; tp=hold; arrays=arrays+1; less=self~fresh("@"); self~emit("CMPNV(B)" n"," a[4] "/ NHI("less");"); self~emit("CPYNV" n"," a[4]";"); self~place(less); iterate; end
    g=fields[tk[k][2]]; if g==.nil then iterate; if (g~elements=0 | g~table) & g~dim=0 then iterate; if k<tk~items then if tk[k+1][2]=="(" & tk[k+1][1]=="O" then iterate; if k>at then if k>2 then if tk[k-1][2]=="(" then if wordpos(tk[k-2][2],"%ELEM %XFOOT %SIZE %SUBARR %MAXARR %MINARR %CONCATARR %LOOKUP")>0 then iterate
    if k>1 then if tk[k-1][2]==":" then if self~insideOf(k)\=="" then iterate; arrays=arrays+1; less=self~fresh("@"); self~emit("CMPNV(B)" n"," self~count(g) "/ NHI("less");"); self~emit("CPYNV" n"," self~count(g)";"); self~place(less); end
  i=self~fresh("B"); top=self~fresh("@"); out=self~fresh("@"); self~emit("CPYNV" i", 1;"); self~place(top); self~emit("CMPNV(B)" i"," n "/ HI("out");"); self~each=i; v=self~xOr; self~each=""; if tp<=tk~items then call fault "BAD_OPERAND","the expression goes on with '"tk[tp][2]"'"
  to=i; if first~constant\==1 then do; to=self~fresh("B"); self~emit("ADDN" to"," i"," first~text";"); self~emit("SUBN(S)" to", 1;"); end
  self~xPutPart(f,.array~of(to),v,w,adjust); self~emit("ADDN(S)" i", 1;"); self~emit("B" top";"); self~place(out)
::method insideOf private                  /* is this token an argument of a built-in function that takes a whole array? */
  expose tk
  use arg k
  depth=0; do j=k-1 to 1 by -1; if tk[j][1]=="S" then iterate; if tk[j][2]==")" then depth=depth+1; if tk[j][2]=="(" then do; if depth=0 then do; if j>1 then if wordpos(tk[j-1][2],"%LOOKUP %LOOKUPNE %LOOKUPLT %LOOKUPLE %LOOKUPGT %LOOKUPGE %CONCATARR %SUBARR %MAXARR %MINARR")>0 then return tk[j-1][2]; return ""; end; depth=depth-1; end; end; return ""
::method xSubArray private                 /* %SUBARR(array : start {: count}) as an operand: the element at start + place - 1 */
  expose tk tp fields
  if self~each=="" then call fault "NOT_MODELLED","%SUBARR here","Modelled: %SUBARR in the assignment to an array, as its target, in %XFOOT, in SORTA and in FOR-EACH."
  i=self~each; self~xNeed("("); w=tk[tp][2]; f=fields[w]; if f==.nil then call fault "UNDEFINED_LABEL","%SUBARR:" w "is not defined"; if max(f~elements,f~dim)=0 then call fault "BAD_OPERAND","%SUBARR:" w "is no array"; tp=tp+1; self~xNeed(":"); self~each=""; st=self~xNum(self~xOr); if self~xIs(":") then do; tp=tp+1; self~xOr; end; self~xNeed(")"); self~each=i
  k=self~fresh("N",31,0); self~emit("ADDN" k"," st~text"," i";"); self~emit("SUBN(S)" k", 1;"); return self~xPart2(f,.array~of(self~xIndex(.RpgValue~number(k,9,0),f,1)))
::method sizeCheck private                 /* characters for a parameter of a program with CONST and *VARSIZE: the field that is handed over holds them all, or the program ends here */
  expose tk tp
  use arg t
  tk=self~xTokens(t); tp=1; c=self~xChar(self~xOr); self~xNeed(":"); n=tk[tp][2]; if c[5]<=n then return
  ok=self~fresh("@"); self~emit("CMPNV(B)" c[4]"," n "/ NHI("ok");"); self~message("ASM0002","Not modelled: more characters than the prototype has, for a parameter with CONST and OPTIONS(*VARSIZE).",0); self~place(ok)
::method subArrayCheck private             /* FOR-EACH in %SUBARR: start and count are looked at once, before the first element */
  expose tk tp
  use arg t
  tk=self~xTokens(t); tp=2; self~subArraySpan
::method subArraySpan private              /* %SUBARR(array : start {: count}) at the tokens from tp on -> field, name, start, count */
  expose tk tp fields
  self~xNeed("("); w=tk[tp][2]; f=fields[w]; if f==.nil then call fault "UNDEFINED_LABEL","%SUBARR:" w "is not defined"; if max(f~elements,f~dim)=0 then call fault "BAD_OPERAND","%SUBARR:" w "is no array"; tp=tp+1; self~xNeed(":"); st=self~fresh("B"); self~emit("CPYNV" st"," self~xInt(self~xOr)";"); n=self~fresh("B"); self~emit("SUBN" n"," self~count(f)"," st";"); self~emit("ADDN(S)" n", 1;")
  if self~xIs(":") then do; tp=tp+1; self~emit("CPYNV" n"," self~xInt(self~xOr)";"); end; self~xNeed(")"); bad=self~fresh("@"); ok=self~fresh("@"); e=self~fresh("B"); self~emit("CMPNV(B)" st", 1 / LO("bad");"); self~emit("CMPNV(B)" n", 1 / LO("bad");"); self~emit("ADDN" e"," st"," n";"); self~emit("SUBN(S)" e", 1;"); self~emit("CMPNV(B)" e"," self~count(f) "/ NHI("ok");"); self~place(bad); self~message("RPG0121","An array index is out of range for" w".",0); self~place(ok); return .array~of(f,w,st,n)
::method xPutPart private                  /* a value into an element */
  use arg g,ix,v,w,adjust=""
  one=(ix~items=1 & \g~struct); i=ix[1]; if one then at=g~name"("i")"; else at=self~spot(g,ix)
  if g~type=="D" | g~struct then do; if self~xKind(v)=="F" then v=self~xFigure(v,.array~of("C","",1,g~length,g~length,.nil)); self~emit("CPYBLAP" at"," self~xFixed(self~xChar(v))', " ";'); return; end
  if g~type=="N" & pos(g~store,"WF")>0 then do; if self~xKind(v)=="F" then v=self~xFigure(v,self~shadow(g)); self~xSave(g,at,v,w); return; end
  if g~type=="N" then do
    if one then do; r=.RpgValue~number(at,g~length,g~decimals); r~store=g~store; r~field=g; self~xStoreInto(r,.nil,v,w,adjust); return; end
    y=self~typed(g~declared,g~size); r=.RpgValue~number(y[2],g~length,g~decimals); r~store=g~store; r~field=g; self~xStoreInto(r,.nil,v,w,adjust); self~emit("CPYBLA" at"," y[1]";"); return
  end
  if g~date then do; self~xStoreInto(.array~of("C",at),.nil,v,w,adjust); return; end
  if \g~varying then do; self~xStoreInto(.array~of("C",at,1,g~length,g~length,.nil),.nil,v,w,adjust); return; end
  vf=g~copy; if one then do; vf~name=g~name"("i")"; self~xStoreInto(.array~of("C",at,1,g~length,g~length,.nil),vf,v,w,adjust); return; end
  t=self~fresh("C",g~length); k=self~fresh("B"); self~once(".V."k,"DCL DD .V."k "BIN(4) AUTO;"); vf~name=k; self~xStoreInto(.array~of("C",t"(1:"g~length")",1,g~length,g~length,.nil),vf,v,w,adjust)
  y=self~typed("BIN(2)",2); self~emit("CPYNV" y[2]", .V."k";"); parse var at b "(" a ":" n ")"; self~emit("CPYBLA" b"("a":2)," y[1]";"); if a~datatype("W") then a=a+2; else do; x=self~fresh("B"); self~emit("ADDN" x"," a", 2;"); a=x; end; self~emit("CPYBLA" b"("a":"g~length")," t"(1:"g~length");")
::method shadow private
  use arg g
  r=.RpgValue~number("",g~length,g~decimals); r~store=g~store; r~field=g; return r
::method substTarget private              /* %SUBST(field {: start {: length}}) = value */
  expose tk tp vary
  self~xNeed("("); if tp>tk~items then call fault "BAD_OPERAND","%SUBST needs a field"
  w=tk[tp][2]; tp=tp+1
  if self~xIs("(") then do
    tp=tp-1; r=self~xPrimary; g=self~fieldOf(w); if g\==.nil then if g~varying then call fault "NOT_MODELLED","%SUBST as a target in the field of varying length" w,"Modelled: characters of fixed length."
  end
  else do
    f=self~fieldOf(w); if f\==.nil then if f~wide then call fault "NOT_MODELLED","a part of the UCS-2 field" w "as a target"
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
  f=self~fieldOf(w); if f\==.nil then if f~type=="P" then do; self~pointerInto(f~name,v); return; end
  vary=1; x=self~value(w,.true); vary=0; vf=.nil; if x~field~isA(.RpgField) then if x~field~varying then vf=x~field
  if x~kind=="N" then r=x; else r=.array~of("C",x~text,1,x~length,x~length,.nil)
  self~xStoreInto(r,vf,v,w,"")
::method xField private                    /* a field that stands alone, as a value of an expression */
  expose vary
  use arg w
  vary=1; x=self~value(w); vary=0; if x~kind=="N" then return x
  if x~field~isA(.RpgField) then if x~field~wide then return self~wideIn(x~field)
  if x~field~isA(.RpgField) then if x~field~varying then return .array~of("C",x~text,1,".V."||x~field~name,x~length,.nil)
  return .array~of("C",x~text,1,x~length,x~length,.nil)
/* ---- UCS-2.  In an expression the characters are those of CCSID 37, and a UCS-2 field is converted when it is taken and when it is set.  IBM converts in
 * assignments and comparisons too, to Unicode; which of two strings is the lower one can differ, so < and > are refused ---- */
::attribute wideSeen private
::method wideLiteral private               /* U'00610062' -> 'ab' */
  use arg t
  h=t~substr(3,t~length-3)~upper; if \h~datatype("X") | h~length//4\=0 then call fault "BAD_OPERAND",t "is no UCS-2 literal: four hexadecimal digits for a character"; return "'"||fromEbcdic(.RpgWide~down(h~x2c))~changestr("'","''")"'"
::method wideCall private
  expose lists
  use arg op,from,n,to,m
  self~rtAreas; k=self~fresh("@")~substr(3); lists~append("DCL OL .XU"k "(.RT," from"," to") ARG;"); self~emit('CPYBLAP .RT.OP, "'op'", " ";'); self~emit("CPYNV .RT.LA," n";"); self~emit("CPYNV .RT.LB," m";"); self~emit("CALLX .P.MIRPGRT, .XU"k", *;")
::method wideIn private
  use arg f
  self~wideSeen=self~wideSeen+1; n=f~length/2; l=n; if f~varying then l=".V."f~name; t=self~fresh("C",n); self~wideCall("WIDEDOWN",f~name,l,t,n); return .array~of("C",t,1,l,n,.nil)
::method wideOut private
  use arg f,v,adjust
  n=f~length/2; if self~xKind(v)=="F" then v=self~xFigure(v,.array~of("C","",1,n,n,.nil)); v=self~xRun(self~xChar(v)); if adjust=="R" then call fault "NOT_MODELLED","EVALR into the UCS-2 field" f~name
  l=self~fresh("B"); self~emit("CPYNV" l"," v[2]";"); ok=self~fresh("@"); self~emit("CMPNV(B)" l"," n "/ NHI("ok");"); self~emit("CPYNV" l"," n";"); self~place(ok); self~wideCall("WIDEUP",v[1],l,f~name,n); if f~varying then self~emit("CPYNV .V."f~name"," l";")
::method xStoreInto private
  use arg r,vf,v,w,adjust
  c=.RpgOperation~new; c~adjust=adjust; g=self~fieldOf(w)
  if g\==.nil then if g~wide then do; self~wideOut(g,v,adjust); return; end
  if self~xKind(v)=="F" then do; if vf\==.nil then call fault "NOT_MODELLED",v[2] "into" w", which has a varying length"; if g\==.nil then if g~date then r=.array~of("D",r[2]); v=self~xFigure(v,r); if self~xKind(r)=="D" then do; self~emit("CPYBLA" r[2]"," v[2]";"); return; end; end
  if g\==.nil then if g~date then do
    k=self~xKind(v); if k\==g~dt then if \(k=="S" | g~dt=="S" & pos(k,"DT")>0) then call fault "BAD_OPERAND","EVAL puts something that is no date, time or timestamp into" w,"%DATE, %TIME and %TIMESTAMP make one of characters or of a number."
    if k\==g~dt then call fault "BAD_OPERAND","EVAL puts a" word("date time timestamp",pos(k,"DTS")) "into" w", which is a" word("date time timestamp",pos(g~dt,"DTS")),"%DATE, %TIME and %TIMESTAMP make one of the other."
    self~yearFits(g,v); self~emit("CPYBLA" r[2]"," v[2]";"); return
  end
  if pos(self~xKind(v),"DTSU")>0 then call fault "BAD_OPERAND","EVAL puts a date or a duration into" w,"%CHAR makes characters of a date."
  if c~adjust=="R" then do                     /* EVALR: the value ends at the right end; what does not fit is lost at the left */
    if self~xKind(r)=="N" | self~xKind(v)\=="C" | vf\==.nil then call fault "NOT_MODELLED","EVALR into" w,"Modelled: characters into a field or an element of fixed length."
    t=r[5]; s=self~xFixed(v); m=max(1,v[5]); if v[4]~datatype("W") then m=max(1,v[4]); b=self~fresh("C",t+m)
    self~emit("CPYBREP" b"(1:"t+m'), " ";'); self~emit("CPYBLAP" b"("t+1":"m")," s', " ";')
    if v[4]~datatype("W") then self~emit("CPYBLA" r[2]"," b"("v[4]+1":"t");")
    else do; at=self~fresh("B"); self~emit("ADDN" at"," v[4]", 1;"); self~emit("CPYBLA" r[2]"," b"("at":"t");"); end
    return
  end
  if self~xKind(r)=="N" then do
    f=r~field; if f~isA(.RpgField) then if pos(f~store,"WF")>0 then do; if c~adjust=="H" & f~store=="W" then do; x=self~fresh("N",31,0); v=self~xNum(v); self~emit("CPYNV(R)" x"," v~text";"); v=.RpgValue~number(x,31,0); end; self~xSave(f,r~text,v,w); return; end
    v=self~xDecimal(v,r~decimals,c~adjust=="H"); v=self~xNum(v); room=r~digits-r~decimals
    if v~constant\==.nil then do; x=v~constant~abs; if c~adjust=="H" then do; numeric digits 40; x=(x*10**r~decimals+0.5)%1/10**r~decimals; end; if x>=10**room then do; self~message("RPG0103","The result is too large for" w".",0); return; end; end
    else if v~digits-v~decimals>room then do; bad=self~fresh("@"); ok=self~fresh("@"); self~emit("CMPNV(B)" v~text", P'"10**room"' / NLO("bad");"); self~emit("CMPNV(B)" v~text", P'-"10**room"' / HI("ok");"); self~place(bad); self~message("RPG0103","The result is too large for" w".",0); self~place(ok); end
    self~calculate("CPYNV",r,v~text,c~adjust=="H"); return
  end
  if c~adjust\=="" then call fault "BAD_OPERAND","EVAL(H) for characters"
  if self~xKind(v)=="L" then do; if r[5]=1 then self~emit("CPYBLA" r[2]"," v[2]";"); else self~emit("CPYBLAP" r[2]"," v[2]', " ";'); if vf\==.nil then self~emit("CPYNV .V."vf~name", 1;"); return; end
  if self~xKind(v)=="Z" & vf==.nil then if r[5]~datatype("W") then v=.array~of("C","",1,r[5],r[5],copies("0",r[5]))
  if self~xKind(v)\=="C" then call fault "BAD_OPERAND","EVAL puts a number into" w", which is characters"
  self~emit("CPYBLAP" r[2]"," self~xFixed(v)', " ";')
  if vf\==.nil then do                          /* as many characters as the value has, and no more than the field holds */
    if v[4]~datatype("W") then self~emit("CPYNV .V."vf~name"," min(v[4],vf~length)";")
    else do; self~emit("CPYNV .V."vf~name"," v[4]";"); if v[5]>vf~length then do; ok=self~fresh("@"); self~emit("CMPNV(B) .V."vf~name"," vf~length "/ NHI("ok");"); self~emit("CPYNV .V."vf~name"," vf~length";"); self~place(ok); end; end
  end

::class RpgProcedure private               /* a procedure of the source */
::constant module_version "0.1-dev97"
::constant module_lastChanged "2027-01-01"
::attribute name
::attribute params                         /* each: its field, V by value, C constant or R by reference, the field that carries it, its name */
::attribute returns                        /* the field of what it returns, or .nil */
::attribute locals
::attribute sites                          /* the labels behind its calls */
::attribute words                          /* the names its calculations use */
::attribute lastOp
::attribute lastBefore                     /* the operation before the one that is translated now */
::attribute hasExit                        /* it has an ON-EXIT section */
::attribute exiting                        /* the translation stands in it */
::attribute files                          /* name -> file */
::attribute extra                          /* RTNPARM */
::attribute hidden                         /* what the program has under the names of its files */
::attribute subs                           /* the names of its subroutines */
::constant deepest 200                     /* calls of one procedure inside each other; fewer when the storage of one call is large: 24000 bytes for all that call themselves */
::method init
  expose name params returns locals sites words lastOp
  use arg name
  self~extra=.false; params=.array~new; returns=.nil; locals=.array~new; sites=.array~new; words=.set~new; lastOp=""; self~files=.directory~new; self~hidden=.array~new; self~lastBefore=""; self~hasExit=.false; self~exiting=.false; self~subs=.set~new

::class RpgOperation private               /* a calculation */
::constant module_version "0.1-dev104"
::constant module_lastChanged "2027-01-02"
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
::attribute precise                        /* the extender R: no intermediate result has fewer decimal positions than the result */
::attribute hi
::attribute lo
::attribute eq
::attribute parms
::method init
  expose level conditions length decimals adjust hi lo eq parms text
  level=""; conditions=.nil; length=""; decimals=""; adjust=""; hi=""; lo=""; eq=""; parms=.nil; text=""; self~noLock=.false; self~errExt=.false; self~errUsed=.false; self~precise=.false

::routine outsideQuotes private            /* without what stands in literals */
  use arg t
  if t~pos("'")=0 then return t; o=.mutableBuffer~new; q=.false
  do c over t~makearray(""); if c=="'" then q=\q; if q then iterate; o~append(c); end
  return o~string
::class RpgField private                   /* N a number, C characters, D a data structure, K a constant */
::constant module_version "0.1-dev108"
::constant module_lastChanged "2027-01-02"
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
::attribute dim                            /* of an array of data structures: how many, or 0 */
::attribute dims                           /* of a subfield: the arrays around it and its own, from the outside in, each (how many, bytes from one to the next); "L" is the length of the structure */
::method step                              /* of a subfield that is one array: bytes from one element to the next ("L": a whole structure), or "" when they lie one behind the other */
  if self~dims~items=0 then return ""; n=self~dims[self~dims~items][2]; if n\=="L" then if n=self~native then return ""; return n
::attribute struct                         /* a subfield that is a structure itself */
::attribute dt                             /* D a date, T a time, S a timestamp, else "" */
::attribute fmt                            /* the form that %CHAR gives it */
::attribute unsigned
::attribute live                           /* DIM(*VAR:n) or DIM(*AUTO:n): VAR or AUTO; how many elements it has now is in .E.name */
::attribute ind                            /* an indicator: *OFF where characters would be blank */
::attribute full                           /* ALIGN(*FULL): the length is a multiple of the widest boundary too */
::attribute boundary
::attribute recordOf                       /* EXTNAME, LIKEREC: the file whose record it is, or "" */
::attribute recordPart                     /* of a display file: *INPUT, *OUTPUT or *ALL */
::attribute loads                          /* an array: the file that fills it before the program begins, or "" */
::attribute stores                         /* the file that gets it at the end, or "" */
::attribute outer                          /* EXTFMT: how its numbers stand in the records, S P B, or "" */
::attribute wide                           /* UCS-2: two bytes for a character */
::attribute nul                            /* the name of its null indicator, or "" */
::attribute aligned                        /* ALIGN: integers and floating point begin at a multiple of their length */
::attribute addressed                      /* %ADDR asks for it */
::attribute based                          /* BASED: the pointer that it lies behind, or "" */
::attribute aims                           /* of a pointer: INZ(%ADDR(name)) */
::attribute area                           /* DTAARA: the name of its data area, or "" */
::attribute sys                            /* 1: INZ(*SYS) */
::attribute starts                         /* first values of an array that are assigned when the program begins: one for each element, or *ALL and one for all */
::attribute root                           /* of a structure: the name of the one that it is like */
::method date; return self~dt\==""
::method deep; return self~dims~items>1    /* an array inside an array: reached by its place, as no variable of the machine has two indexes */
::method native                            /* bytes in a structure: a varying field has its length before it */
  return self~size+self~ahead
::method ahead                             /* bytes of the length before the characters: 2, or 4 for more than 65535 places and for VARYING(4) */
  if \self~varying then return 0; if self~front\==0 then return self~front; return 2+2*(self~length>65535)
::method counted                           /* how the machine declares that length */
  if self~ahead=4 then return "BIN(4)"; if self~length>32767 then return "BIN(2) UNSGND"; return "BIN(2)"
::attribute front                          /* 2 or 4 when the source says it, or 0 */
::attribute all
::attribute value
::attribute parm
::attribute table
::attribute varying                        /* characters of varying length: their number is in .V.name */
::attribute frame                          /* the procedure whose call owns it, or "" */
::attribute prefix                         /* of a data structure: what stands before the names of its subfields, as ORD. , or "" */
::attribute template                       /* a data structure that is only a pattern for LIKEDS */
::method init
  expose store sequence perRecord partner owner occurs all value parm table varying frame prefix template
  self~starts=.nil;  self~dim=0; self~dims=.array~new; self~struct=.false; self~dt=""; self~fmt="*ISO"; self~unsigned=.false; self~live=""; self~root=""; self~addressed=.false; self~wide=.false; self~loads=""; self~stores=""; self~outer=""; self~nul=""; self~recordOf=""; self~recordPart=""; self~aligned=.false; self~full=.false; self~boundary=1; self~ind=.false; self~based=""; self~aims=""; self~area=""; prefix=""; template=.false; table=.false; varying=.false; frame=""; store="P"; self~front=0; sequence=""; perRecord=0; partner=.nil; owner=.nil; occurs=0; all=.false; value=.nil; parm=.false
::method size                              /* bytes of one element */
  expose type length store
  if type\=="N" then return length
  if store=="W" then return 1+7*(length>3); if store=="F" then return length
  if store=="S" then return length; if store=="B" then return 2+2*(length>4); if store=="I" then return length/5*2
  return length%2+1
::method declared
  expose type length decimals store
  if type\=="N" then return "CHAR("length")"
  if store=="W" | store=="F" then return "CHAR("self~size")"
  if store=="B" then return "BIN("2+2*(length>4)")"
  if store=="I" then return "BIN("length/5*2")"||copies(" UNSGND",self~unsigned)
  return word("PKD ZND",1+(store=="S"))"("length","decimals")"
::method lowest                            /* what an integer can hold */
  numeric digits 25
  if self~unsigned then return 0; return -(2**(8*self~size-1))
::method highest
  numeric digits 25
  if self~unsigned then return 2**(8*self~size)-1; return 2**(8*self~size-1)-1
::method inside
  use arg n
  numeric digits 25
  if n<self~lowest | n>self~highest then call fault "BAD_OPERAND","the first value" n "does not fit into" self~name
::method encoded                           /* its bytes for a value */
  expose type length decimals store
  use arg number,text
  if type=="C" then return toEbcdic(text)~left(length,"40"x)
  if store=="B" then return d2c(number,2+2*(length>4))
  if store=="I" | store=="W" then do; self~inside(number); numeric digits 25; return d2c(number~trunc,self~size); end
  if store=="F" then return .RpgRuntime~toFloat(number,length)
  d=(abs(number)*10**decimals)~trunc~right(length,"0"); if abs(number)*10**decimals>=10**length then call fault "BAD_OPERAND","the first value" number "does not fit"
  if store=="S" then return x2c("F"||d~makearray("")~toString("L","F"))~bitAnd(copies("FF"x,length-1)||word("FF"x "DF"x,1+(number<0)))
  return x2c((d||word("F D",1+(number<0)))~right(2*(length%2+1),"0"))

::class RpgValue private                   /* what a factor stands for: N a number, C characters, F a figurative constant */
::constant module_version "0.1-dev94"
::constant module_lastChanged "2027-01-01"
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
::attribute shown                          /* an expression: digits and decimal positions for %EDITC and its like, or .nil */
::attribute binary                         /* an expression of integers: S signed or U unsigned, and 10 or 20 digits */
::attribute widest                         /* an expression: the most digits that one of its fields has */
::attribute elements                       /* of its array, or 0 */
::attribute bytes                          /* the storage of its array */
::attribute index
::attribute whole
::attribute looped
::method init
  expose kind text name digits decimals length constant hex store field elements bytes index whole looped
  use arg kind,text
  name=""; digits=0; decimals=0; length=0; constant=.nil; hex=.nil; store="P"; field=.nil; elements=0; bytes=""; index=""; whole=.false; looped=.false; self~binary=""
::method number class
  use arg t,m,q
  v=self~new("N",t); v~digits=m; v~decimals=q; v~shown=.nil; v~widest=.nil; v~binary=""; return v
::method characters class
  use arg t,n
  v=self~new("C",t); v~length=n; return v
::method figurative class
  use arg n
  v=self~new("F",n); v~name=n; return v

::class RpgFile private                    /* a file of the program */
::constant module_version "0.1-dev107"
::constant module_lastChanged "2027-01-02"
::attribute name
::attribute type                           /* I O U */
::attribute ahead                          /* 1: it has look-ahead fields, with the record number 0 */
::attribute aheadOpen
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
::attribute words                          /* the keywords INFDS INDDS EXTFILE EXTDESC BLOCK FORMLEN FORMOFL */
::attribute label                          /* its name in the source */
::attribute printed                        /* of a printer file that DDS describes: its DdsPrinter, or .nil */
::attribute nulls                          /* how many of its fields can be null */
::attribute described                      /* the DDS that describes it */
::attribute bare                           /* its fields are not fields of the program: QUALIFIED, TEMPLATE, or a file of a procedure */
::attribute outside                        /* the name of the file outside of the program */
::attribute asked                          /* has its INFDS been looked at? */
::attribute declared
::attribute screens                        /* of a workstation file: its display file */
::attribute subfiles                       /* of a workstation file: subfile record -> the field with its relative record number */
::method init
  expose external add uc keyed keys fields format records overflow hasRecord declared length screens subfiles
  self~printed=.nil; self~nulls=0; subfiles=.directory~new; screens=.nil; records=.array~new; overflow=""; external=.false; add=.false; uc=.false; keyed=.false; keys=.array~new; fields=.array~new; format=""; hasRecord=.false; declared=.false; length=0

::class RpgOutput private                  /* an output record */
::constant module_version "0.1-dev98"
::constant module_lastChanged "2027-01-01"
::attribute file
::attribute type                           /* H D T E */
::attribute line
::attribute conditions
::attribute name
::attribute text
::attribute add
::attribute before
::attribute after
::attribute described                      /* of a printer file with DDS: its DdsPrinterFormat */
::attribute fields
::attribute skipBefore
::attribute skipAfter
::method init
  expose add before after fields name skipBefore skipAfter
  skipBefore=0; skipAfter=0; add=.false; before=0; after=0; fields=.array~new; name=""

::class RpgOutField private
::constant module_version "0.1-dev98"
::constant module_lastChanged "2027-01-01"
::attribute conditions
::attribute name
::attribute code
::attribute blankAfter
::attribute end
::attribute format
::attribute line
::attribute constant
::attribute word                           /* an edit word, or * or the currency symbol with an edit code */
::method init
  expose constant word
  constant=.nil; word=""
::method op
  return "the output"

::class RpgRecord private                  /* a record type of a file */
::constant module_version "0.1-dev107"
::constant module_lastChanged "2027-01-02"
::attribute number
::attribute indicator
::attribute marks                          /* the indicator of each alternative, when an OR line has one of its own; else empty */
::attribute groups                         /* alternatives, each a list of codes that must all fit: place, not, C Z or D, character */
::method init
  expose indicator groups
  indicator=""; groups=.array~new; self~marks=.array~new
::method every                             /* all its indicators */
  a=.array~of(self~indicator); a~appendAll(self~marks); b=.array~new; do i over a; if i\=="" then if \b~hasItem(i) then b~append(i); end; return b

::class RpgIvTranslator public subclass RpgTranslator        /* RPG IV: the same translator, with the columns and the expressions of ILE RPG */
::constant module_version "0.1-dev25"
::constant module_lastChanged "2026-12-26"
::method translate
  use arg lines,name,first=1,members=.nil
  return self~translate:super(lines,name,first,members,.true)
