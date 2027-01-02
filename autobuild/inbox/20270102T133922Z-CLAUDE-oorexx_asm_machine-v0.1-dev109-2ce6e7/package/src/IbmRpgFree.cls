/* IbmRpgFree.cls - RPG IV in free form, turned into the specifications that IbmRpg.cls reads.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 *
 * A source that begins with **FREE is free form throughout.  In a source in fixed form, the lines between /FREE and
 * /END-FREE are free form, and so is a line that has nothing in columns 1 to 7.
 *
 * Each statement becomes one specification of the fixed form: a definition (D), a calculation (C) or a control
 * specification (H).  So there is one translator, and what a statement means is decided in one place.
 * A line made here starts with a mark and the number of the source line it came from, and it may be longer than
 * 80 characters:  ^00012     C ...   The reader in IbmRpg.cls knows the mark.  A line of the fixed form that is
 * passed on unchanged gets the mark ~ and keeps its 80 columns.
 * What the fixed form of this translator does not have is refused there, by its name; what has no fixed form
 * at all is refused here. */
::requires "IbmMi.cls"
::requires "AsmMachineCore.cls"
::options digits 45

::class RpgFreeForm public
::constant module_version "0.1-dev109"
::constant module_lastChanged "2027-01-02"
::method isFree class                      /* is there anything for this class to do? */
  use arg lines
  n=0
  do l over lines
    n=n+1; if l~left(1)=="01"x | l~left(1)=="02"x then return .true
    if n=1 then if l~strip~upper~left(6)=="**FREE" then return .true
    if l~left(2)=="**" then return .false          /* the data at the end */
    if l~substr(7,1)=="/" then if wordpos(l~substr(8)~word(1)~upper,"FREE END-FREE")>0 then return .true
    if l~substr(6,2)="" & l~substr(8)\="" then return .true
    t=l~substr(6,1)~upper; if l~substr(7,1)\=="*" then do; if t=="P" then return .true; if t=="D" then do; if l~strip("T")~right(3)=="..." then return .true; if wordpos(l~substr(24,2)~upper,"PR PI")>0 then return .true; if openLiteral(l~substr(44,37)) then return .true; end; if (t=="D" | t=="F") & l~substr(7,37)="" & l~substr(44)\="" then return .true; if t=="C" then if openLiteral(l~substr(36,45)) then return .true; end
    if l\="" & l~substr(7,1)\=="*" & l~substr(7,1)\=="/" & pos(l~substr(6,1)~upper,"HFDICOP")=0 then return .true      /* neither fixed form nor free form in its columns: this class says so */
  end
  return .false
::method init
  expose out pending start inDs inPi opcodes procedures inProc inPr klists programs temps longNames shortOf externals enums inEnum selects overloads goesOn proto longName joined dsAt nests declared
  overloads=.directory~new; goesOn=""; self~fully=.false; self~fieldLists=.directory~new; declared=.set~new; proto=""; longName=""; joined=.nil; dsAt=.array~new; nests=0
  enums=.directory~new; inEnum=""; selects=.array~new
  longNames=.directory~new; shortOf=.directory~new; externals=.directory~new
  programs=.directory~new; temps=0; klists=0; out=.array~new; pending=""; start=0; inDs=.false; inPi=.false; procedures=.directory~new; inProc=""; inPr=.false
  opcodes="IF ELSEIF ELSE ENDIF DOW DOU ENDDO FOR ENDFOR SELECT WHEN OTHER ENDSL LEAVE ITER RETURN BEGSR ENDSR EXSR EVAL EVALR DSPLY CLEAR",
    "SORTA RESET DEALLOC READE READP READPE CHAIN SETLL SETGT UPDATE DELETE OPEN CLOSE EXCEPT",
    "CALL IN OUT UNLOCK TEST XFOOT DUMP EVAL-CORR ON-EXIT SND-MSG DATA-INTO DATA-GEN XML-INTO XML-SAX ACQ REL COMMIT ROLBK FEOD FORCE NEXT POST"
::method convert                           /* the lines of a source -> the lines for the reader of the fixed form */
  expose unused linear inPr programs externals out pending start procedures program proto joined
  use arg lines,program=""
  program=program~upper
  whole=.false; region=.false; raw=.false; n=0; unused=.directory~new; linear=""
  forms=.array~new; if lines~items>0 then source=(lines[lines~first]~strip~upper~left(6)=="**FREE"); plain=.array~new      /* the lines of a copy member of the other form have a mark in front */
  do l over lines; if l~left(1)=="01"x then do; plain~append(l~substr(2)); forms~append(.true); end; else if l~left(1)=="02"x then do; plain~append(l~substr(2)); forms~append(.false); end; else do; plain~append(l); forms~append(source); end; end
  lines=plain
  do l over lines; if l~left(2)=="**" & l~upper~left(6)\=="**FREE" then leave; if l~substr(6,1)~upper=="P" & l~substr(7,1)\=="*" & l~substr(24,1)~upper=="B" & l~strip("L")~left(4)\=="**FR" then do; t=l~substr(7,15)~strip; if t=="" then t=held; else if l~strip("T")~right(3)=="..." then nop; procedures[self~shortName(t)~upper]=1; end; if l~substr(6,1)~upper=="P" & l~strip("T")~right(3)=="..." then held=l~substr(7)~strip~changestr("...",""); end
  do l over lines                                 /* the procedures of this source: their prototypes say nothing new, and their names are calls */
    u=l~strip~upper~translate(" ",";"); if u~word(1)=="DCL-PROC" & u~words>1 then procedures[self~shortName(u~word(2))]=1
  end
  do l over lines
    n=n+1
    if raw then do; out~append(l); iterate; end
    if whole\==forms[n] & n>1 then do; if pending~strip\=="" & l~strip\=="" then self~unfinished(n); if proto\=="" then self~closeProto(n); if joined\==.nil then self~flush; whole=forms[n]; region=.false; end; self~fully=whole
    u=l~strip~upper
    if n=1 & u~left(6)=="**FREE" then do; whole=.true; self~fully=.true; out~append(self~mark("~",n,"")); iterate; end
    if l~left(2)=="**" then do                    /* the data at the end of the source: as it is, to its last line */
      if joined\==.nil then self~flush; self~unfinished(n); raw=.true; out~append(l); iterate
    end
    if \whole then do
      if l~substr(7,1)=="/" | l~left(7)="" & (u=="/FREE" | u=="/END-FREE") then do
        w=u~substr(2); if l~substr(7,1)=="/" then w=l~substr(8)~word(1)~upper
        if w=="FREE" then do; region=.true; out~append(self~mark("~",n,"")); iterate; end
        if w=="END-FREE" then do; self~unfinished(n); region=.false; out~append(self~mark("~",n,"")); iterate; end
      end
      /* IBM, ILE RPG Reference, Free-Form Statements: without **FREE a free-form statement is coded in columns 8 to 80, and columns 6 and 7
       * are blank.  Columns 1 to 5 are for a sequence number or a comment, and what stands behind column 80 is a comment. */
      free=region | (l~substr(6,2)="" & l~substr(8)\="")
      if \free & l\="" & l~substr(7,1)\=="*" & l~substr(7,1)\=="/" & pos(l~substr(6,1)~upper,"HFDICOP")=0 then do
        self~problem(n,"BAD_DIRECTIVE","this line has '"l~substr(6,2)"' in columns 6 and 7, and the source has no **FREE in its first line","Without **FREE, free-form code stands in columns 8 to 80, and columns 6 and 7 are blank; a fixed-form line has H, F, D, I, C, O or P in column 6. **FREE in column 1 of line 1 makes the whole source free form, from column 1 on."); iterate
      end
      if \free then do; self~unfinished(n); self~fixed(l,n); iterate; end
      if joined\==.nil & l\="" then self~flush; if proto\=="" & l\="" & l~strip~left(2)\=="//" then self~closeProto(n)
      if l~substr(6,2)\="" then do; self~problem(n,"BAD_DIRECTIVE","this line of free form has '"l~substr(6,2)"' in columns 6 and 7","Between /FREE and /END-FREE too, free-form code stands in columns 8 to 80, and columns 6 and 7 are blank."); iterate; end
      l=copies(" ",7)l~substr(8,73)
    end
    self~text(l,n)
  end
  if \raw then self~unfinished(n+1)
  if proto\=="" then self~closeProto(n)
  if joined\==.nil then self~flush
  return self~inOrder(out)
/* LIKEDS can name a structure that the source defines farther down: its definition goes in front of the one that wants it.  Every line keeps its number. */
::method inOrder private
  use arg a
  if a~items=0 then return a; seen=.set~new; late=.set~new      /* a constant with a literal can stand behind the definition that uses it: it goes to the front */
  do l over a; if l~substr(7,1)~upper=="P" | l~substr(27,10)~strip~upper=="PROC" then leave; if l~substr(7,1)~upper\=="D" then iterate; if l~substr(25,2)~strip~upper=="C" then if seen~hasIndex(l~substr(8,15)~strip~upper) then late~put(l~substr(8,15)~strip~upper); do x over self~barewords(l~substr(45)~upper); seen~put(x); end; end
  if late~items>0 then do; front=.array~new; rest=.array~new; first=0; main=.true
    do l over a; if l~substr(7,1)~upper=="P" | l~substr(27,10)~strip~upper=="PROC" then main=.false; v=l~substr(45)~strip; if v~upper~left(6)=="CONST(" then v=v~substr(7,v~length-7)~strip
      if main & l~substr(7,1)~upper=="D" & l~substr(25,2)~strip~upper=="C" & late~hasIndex(l~substr(8,15)~strip~upper) & (v~datatype("N") | v~right(1)=="'" & (v~left(1)=="'" | v~substr(2,1)=="'")) then front~append(l); else do; rest~append(l); if first=0 & l~substr(7,1)~upper=="D" then first=rest~items; end; end
    a=rest~section(1,max(0,first-1)); a~appendAll(front); a~appendAll(rest~section(max(1,first))); end
  at=.directory~new; a=a~makearray; later=.false; n=0
  do l over a; n=n+1; if l~substr(7,1)~upper=="D" & l~substr(25,2)~upper=="DS" then do; nm=l~substr(8,15)~strip~upper; if nm\=="" then if at[nm]==.nil then at[nm]=n; end; else if l~substr(7,1)~upper=="P" | l~substr(27,10)~strip~upper=="PROC" then leave; end      /* of the main part only */
  do 200
    moved=.false; n=0; from=0
    do l over a
      n=n+1; if l~left(1)\=="^" & l~left(1)\=="~" then iterate; if l~substr(7,1)~upper\=="D" then do; if l~substr(7)~strip\=="" & l~substr(8,1)\=="*" then from=0; iterate; end
      if l~substr(25,2)\="" | from=0 then from=n
      u=l~substr(45)~upper~space(0); p=u~pos("LIKEDS("); if p=0 then iterate; y=u~substr(p+7); y=y~left(max(0,y~pos(")")-1)); k=at[y]; if k==.nil then iterate; if k<=n then iterate
      last=k; do j=k+1 to a~items; if a[j]~substr(7,1)~upper\=="D" | a[j]~substr(25,2)\="" then leave; last=j; end
      b=a~section(1,from-1); b~appendAll(a~section(k,last-k+1)); b~appendAll(a~section(from,k-from)); b~appendAll(a~section(last+1)); a=b; moved=.true; leave
    end
    if \moved then leave; at~empty; n=0
    do l over a; n=n+1; if l~substr(7,1)~upper=="D" & l~substr(25,2)~upper=="DS" then do; nm=l~substr(8,15)~strip~upper; if nm\=="" then if at[nm]==.nil then at[nm]=n; end; else if l~substr(7,1)~upper=="P" then leave; end
  end
  do 200                                         /* LIKE can name a field that stands farther down, a parameter of the program for instance: the definition goes behind it */
    at~empty; n=0; do l over a; n=n+1; if l~substr(7,1)~upper=="P" | l~substr(27,10)~strip~upper=="PROC" then leave; if l~substr(7,1)~upper\=="D" | (l~left(1)\=="^" & l~left(1)\=="~") then iterate; nm=l~substr(8,15)~strip~upper; if nm\=="" then if at[nm]==.nil then at[nm]=n; end
    moved=.false; n=0; do l over a
      n=n+1; if l~substr(7,1)~upper=="P" | l~substr(27,10)~strip~upper=="PROC" then leave; if l~substr(7,1)~upper\=="D" | l~substr(25,2)~strip~upper\=="S" then iterate; u=l~substr(45)~upper~space(0); p=u~pos("LIKE("); if p=0 then iterate; y=u~substr(p+5)~translate(" ",":).(")~word(1); k=at[y]; if k==.nil then iterate; if k<=n then iterate
      last=k; do j=k+1 to a~items; if a[j]~substr(7,1)~upper\=="D" | a[j]~substr(25,2)\="" then leave; last=j; end
      b=a~section(1,n-1); b~appendAll(a~section(n+1,last-n)); b~append(l); b~appendAll(a~section(last+1)); a=b; moved=.true; leave
    end
    if \moved then leave
  end
  return a
/* ---- a line of fixed form in a source that has free form or procedures: PR, PI and P lines become the statements of the free form that
 * say the same; a name that ends with ... stands for the name of the next line; a literal that goes on is put together. ---- */
::method fixed private
  expose out proto longName joined
  use arg l,n
  t=l~substr(6,1)~upper; note=(l~substr(7,1)=="*" | l~substr(7,1)=="/" | l="")
  if note then do; if joined==.nil then out~append(self~mark("~",n,l~substr(6))); return; end
  if joined\==.nil then do                      /* what goes on from the line before */
    from=word("44 36",1+(joined[1]=="C")); if joined[4]=="K" then do      /* keywords of a definition or of a file on a line of their own */
      if t==joined[1] & l~substr(7,37)="" & l~substr(44)\="" then do; joined[3]=joined[3]~left(max(43,joined[3]~length))" "l~substr(44,37)~strip; joined[5]=.true; self~goOn; return; end
    end
    else if joined[4]=="P" & t==joined[1] & l~substr(7,from-7)="" then do; joined[3]=joined[3] l~substr(from,81-from)~strip; return; end
    else if joined[4]\=="P" & t==joined[1] & l~substr(7,from-7)="" then do; rest=l~substr(from,81-from); if joined[4]=="+" then rest=rest~strip("L"); joined[3]=joined[3]||rest~strip("T"); self~goOn; return; end
    self~flush
  end
  if (t=="D" | t=="P") & l~strip("T")~right(3)=="..." then do; longName=longName||l~substr(7)~strip~changestr("...",""); return; end
  nm=l~substr(7,15)~strip; if longName\=="" & nm=="" & (t=="D" | t=="P") then do; nm=self~shortName(longName); longName=""; l=l~overlay(nm~left(15),7); end
  if t=="D" & (wordpos(l~substr(24,2)~upper,"PR PI")>0 | proto\=="" & l~substr(24,2)="") & openLiteral(l~substr(44,37)) | (t=="D" | t=="C") & openLiteral(l~substr(word("44 36",1+(t=="C")),45)) then do; joined=.array~of(t,n,l~strip("T"),"",.true); self~goOn; return; end
  if t=="D" | t=="F" then do; joined=.array~of(t,n,l,"K",.false); return; end
  if t=="C" & l~substr(7,19)="" & l~substr(26,10)~strip~upper~left(5)=="CALLP" then do; joined=.array~of(t,n,l~left(80)~strip("T"),"P",.true); return; end      /* the call goes on in lines with nothing in front of column 36 */
  self~taken(l,n)
::method goOn private                      /* does the text that is put together end with a + or - inside of a literal once more? */
  expose joined
  x=joined[3]; if openLiteral(x~substr(word("44 36",1+(joined[1]=="C")))) then do; joined[4]=x~right(1); joined[3]=x~left(x~length-1); end; else if joined[1]=="C" then self~flush; else joined[4]="K"
::method flush private
  expose joined
  a=joined; joined=.nil; if a\==.nil then self~taken(a[3],a[2],a[5]==.true)
::method taken private                     /* one whole line of fixed form */
  expose out proto inProc programs overloads
  use arg l,n,long=.false
  t=l~substr(6,1)~upper; dt=l~substr(24,2)~strip~upper
  if t=="D" & (dt=="PR" | dt=="PI") then do; if proto\=="" then self~closeProto(n); nm=l~substr(7,15)~strip; if nm=="" then nm="*N"; proto=dt; x=self~typeText(l); self~safely("DCL-"dt nm x,n); if x~upper~pos("OVERLOAD(")>0 then proto=""; return; end
  if t=="D" & proto\=="" & dt=="" then do       /* a parameter, or more keywords of the line before */
    nm=l~substr(7,15)~strip; x=self~typeText(l); if nm=="" & l~substr(7,37)="" then do; self~problem(n,"NOT_MODELLED","keywords of a prototype or procedure interface on a line of their own",""); return; end; if nm=="" then nm="P#"n; self~safely("DCL-PARM" nm x,n); return
  end
  if proto\=="" then self~closeProto(n)
  if t=="P" then do
    b=l~substr(24,1)~upper; if b=="B" then self~safely("DCL-PROC" l~substr(7,15)~strip l~substr(44)~strip,n); else if b=="E" then self~safely("END-PROC",n); else self~problem(n,"BAD_OPERAND","'"||b||"' in column 24 of a procedure specification","B where it begins, and E where it ends."); return
  end
  if t=="C" then do
    parse value l~substr(26,10)~strip~upper with op "(" ext; if op=="CALLP" & l~substr(7,19)="" then do; if ext\=="" then ext="("ext; self~safely("CALLP"ext l~substr(36)~strip,n); return; end
  end
  if t=="C" | t=="D" then do; from=word("44 36",1+(t=="C")); if \long & t=="C" & wordpos(op,"EVAL EVALR IF DOW DOU WHEN ELSEIF FOR RETURN")=0 then out~append(self~mark("~",n,l~substr(6))); else do; x=l~left(from-1)||self~short(l~substr(from)); out~append(self~mark(word("~ ^",1+long),n,x~substr(6)~strip("T"))); end; return; end
  out~append(self~mark(word("~ ^",1+(long & t=="F")),n,l~substr(6)))
::method closeProto private
  expose proto
  use arg n
  p=proto; proto=""; self~safely("END-"p,n)
::method typeText private                  /* length, type and keywords of a definition in columns -> a type as the free form writes it */
  use arg l
  len=l~substr(33,7)~strip; ty=l~substr(40,1)~upper; dec=l~substr(41,2)~strip; kw=l~substr(44)~strip; u=self~upper(kw); head=""
  do w over .array~of("LIKEDS(","LIKEREC(","LIKE("); p=u~pos(w); if p>0 then if p=1 | u~substr(max(1,p-1),1)==" " then do; q=self~closing(u,p+w~length-1); head=kw~substr(p,q-p+1); kw=kw~left(p-1)||kw~substr(q+1); if len\=="" & w=="LIKE(" then head=head~left(head~length-1)":"len")"; return (head kw~strip)~strip; end; end
  vary=wordpos("VARYING",u); if vary>0 then kw=kw~delword(vary,1)
  select
    when ty=="D" then head="DATE"; when ty=="T" then head="TIME"; when ty=="Z" then head="TIMESTAMP"; when ty=="*" then head="POINTER"; when ty=="N" then head="IND"
    when len=="" & dec=="" & ty==" " then head=""
    when ty=="A" | ty==" " & dec=="" then head=word("CHAR VARCHAR",1+(vary>0))"("len")"
    when ty=="I" then head="INT("len")"; when ty=="U" then head="UNS("len")"; when ty=="F" then head="FLOAT("len")"; when ty=="S" then head="ZONED("len":"word(dec 0,1)")"; when ty=="B" then head="BINDEC("len":"word(dec 0,1)")"; when ty=="P" | ty==" " then head="PACKED("len":"word(dec 0,1)")"
    otherwise call fault "NOT_MODELLED","the type" ty "in column 40"
  end
  return (head kw~strip)~strip
/* The columns of the fixed form hold a name of 14 characters.  A longer name of the free form gets a short one for them: its first 10
 * characters, # and a number.  The translator says the name as it was written in its refusals; a listing shows the short one. */
::attribute fieldLists                     /* UPDATE with %FIELDS: a name for it -> the fields */
::attribute fully private
::attribute overloads get                  /* NAME -> the procedures that OVERLOAD names */
::attribute externals get                  /* prototypes with EXTPROC of procedures that are not in the source: NAME -> (name of the procedure as written, what it returns, parameters) */
::attribute longNames get                  /* the short name -> the name as the source first wrote it */
::method shortName
  expose longNames shortOf
  use arg w
  u=w~upper; if u~length<=14 then return w
  a=shortOf[u]; if a==.nil then do; a=u~left(10)"#"shortOf~items+1; shortOf[u]=a; longNames[a]=w; end
  return a
::method sqlName; use arg w; return self~upper(self~short(w))      /* a host variable of EXEC SQL */
::method short private                     /* a statement with its long names made short; what stands between apostrophes is left alone */
  use arg s
  id="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_#@$"
  if s~length<15 then return s
  t=""; i=1; n=s~length; quote=.false
  do while i<=n
    c=s~subchar(i)
    if c=="'" then quote=\quote
    if quote | id~pos(c)=0 then do; t=t||c; i=i+1; iterate; end
    j=s~verify(id,"N",i); if j=0 then j=n+1; w=s~substr(i,j-i); before=" "; if i>1 then before=s~substr(i-1,1)
    if w~length>14 & \w~left(1)~datatype("W") & pos(before,"%*")=0 then w=self~shortName(w)
    t=t||w; i=j
  end
  return t
::method problem private                   /* a refusal travels as a line, so that it is reported with its own line number */
  expose out
  use arg n,code,message,hint
  out~append(self~mark("^",n,"!"code"|"message"|"hint))
/* A prototype says what a call would look like.  One that is refused and never called changes nothing in the program, as an unused prototype
 * binds nothing on IBM i: the refusal waits for the first statement with its name. */
::method safely private                    /* one statement; what is refused in it becomes a line */
  expose unused inPr procedures programs externals
  use arg s,n
  signal on syntax name refused
  self~statement(s,n)
  return
refused:
  f=faultFrom(condition("O")); w=self~upper(s~word(2))~strip("T",";")
  if s~word(1)~upper=="DCL-PR" then if procedures[self~shortName(w)~upper]==.nil then do; w=self~shortName(w)~upper; unused[w]=f; programs~remove(w); externals~remove(w); inPr=(s~upper~strip("T",";")~strip~right(6)\=="END-PR"); if inPr then inPr="?"w; return; end
  if inPr\==.false & inPr\==.true then if s~word(1)~upper\=="END-PR" then do; w=inPr; if w~left(2)=="X:" then w=w~substr(3); if w~left(1)\=="?" then do; unused[w]=f; programs~remove(w); externals~remove(w); inPr="?"w; end; return; end
  self~problem(n,f~code,f~message,f~hint)
::method mark private                      /* the mark, the line number, and the line from its column 6 on */
  use arg m,n,rest
  if n>99999 then n=99999
  return m||n~right(5,"0")||rest
::method unfinished private
  expose pending start
  use arg n
  if pending~strip\=="" then self~problem(start,"BAD_DIRECTIVE","the statement that begins here has no semicolon at its end","")
  pending=""
::method text private                      /* a line of free form: its statements end with a semicolon and can go over lines */
  expose pending start out goesOn
  use arg l,n
  if l~pos("09"x)>0 then l=l~translate(" ","09"x)
  quote=.false; t=""; ended=.false; glue=" "
  if goesOn\=="" then do                         /* the rest of a literal: with + from its first character, with - from the first column on */
    if goesOn=="+" then l=l~strip("L"); else if \self~fully then l=l~substr(8); goesOn=""; quote=.true; glue=""
  end
  do i=1 to l~length
    c=l~subchar(i)
    if c=="'" then quote=\quote
    if \quote then do
      if c=="/" & l~substr(i+1,1)=="/" then leave
      /* one statement for each line: what stands behind the semicolon is blank or a comment.  IBM's compiler takes no second statement there */
      if ended & c\==" " then do
        self~problem(n,"BAD_OPERAND","a second statement stands behind the semicolon: '"l~substr(i)~strip~left(30)~strip"'","In ILE RPG a line holds one statement. Behind the semicolon the line is blank, or has a comment that begins with //. Put each statement on a line of its own.")
        return
      end
      if c==";" then do
        if pending~strip=="" then start=n
        self~safely((pending||glue||t)~strip,start); pending=""; t=""; glue=" "; ended=.true; iterate
      end
    end
    t=t||c
  end
  if quote then do; u=t~strip("T"); if u~right(1)=="+" | u~right(1)=="-" then do; goesOn=u~right(1); if pending~strip=="" then start=n; pending=pending||glue||u~left(u~length-1); return; end; end
  if quote then do; self~problem(n,"BAD_DIRECTIVE","a literal in free form does not end on its line","A literal that goes on ends its line with + or -."); return; end
  if t~strip\=="" then do
    if t~strip~left(1)=="/" & pending~strip=="" then do      /* a directive has no semicolon */
      out~append(self~mark("^",n," "t~strip)); return
    end
    if pending~strip=="" then start=n
    if glue=="" then pending=pending||t~strip("T"); else pending=pending t~strip
  end
/* teams(i).emps(*).no, or emps(*).tags(2), in an expression: a column with one index that stands still.  Its elements go into an array of the
 * translator's own first, and the statement works with that.  For a condition that is asked again and again it stays refused. */
::method column private
  expose temps
  use arg n,s,w
  if s~pos("(*)")=0 then return .false
  id="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_#@$."; k=1; hit=.false
  do forever
    k=s~pos("(*)",k); if k=0 then leave; if (s~left(k-1)~length-s~left(k-1)~changestr("'","")~length)//2=1 then do; k=k+1; iterate; end
    a=k-1; do while a>0; c=s~subchar(a); if id~pos(c)>0 then do; a=a-1; iterate; end
      if c==")" then do; if s~substr(a+1,1)\=="." then leave; depth=0; do a=a by -1 to 1; if s~subchar(a)==")" then depth=depth+1; if s~subchar(a)=="(" then do; depth=depth-1; if depth=0 then leave; end; end; a=a-1; iterate; end; leave; end
    a=a+1; b=k+3; do while b<=s~length; c=s~subchar(b); if id~pos(c)>0 then do; b=b+1; iterate; end
      if c=="(" & s~substr(b-1,1)\==")" then do; b=self~closing(s,b)+1; if s~substr(b,1)=="." then iterate; end; leave; end
    before=s~substr(a,k-a); after=s~substr(k+3,b-k-3); if before~pos("(")=0 & after~pos("(")=0 then do; k=b; iterate; end
    if after=="" then do; s=s~left(k-1)||s~substr(b); hit=.true; iterate; end
    if after~left(1)\=="." then return .false
    left=(s~left(a-1)~strip=="" | w=="EVAL" & s~left(a-1)~strip~words=1); if wordpos(w,"IF DSPLY RETURN EVAL")=0 & s~pos("=")=0 | wordpos(w,"DOW DOU WHEN ELSEIF FOR SORTA CALLP")>0 then return .false
    temps=temps+1; i="CI#"temps; self~field(n,i,"S","INT(10)"); plain=self~bare(before);
    if left then do                              /* the column is what is assigned to */
      value=s~substr(b)~strip; if value~left(1)\=="=" | value~pos("(")>0 then return .false
      self~calc(n,"FOR",i "= 1 TO %ELEM("self~upper(before)")"); self~calc(n,"EVAL",self~upper(before)"("i")"self~upper(after) self~upper(value)); self~calc(n,"ENDFOR"); return .true
    end
    v="CV#"temps; self~field(n,v,"S","LIKE("plain||self~bare(after)") DIM(%ELEM("plain"))")
    self~calc(n,"FOR",i "= 1 TO %ELEM("v")"); self~calc(n,"EVAL",v"("i") =" self~upper(before)"("i")"self~upper(after)); self~calc(n,"ENDFOR")
    s=s~left(a-1)||v||s~substr(b); k=a+v~length; hit=.true
  end
  if \hit then return .false; self~statement(s,n); return .true
::method bare private                      /* a name without its indexes */
  use arg t
  o=""; depth=0; do c over t~makearray(""); if c=="(" then depth=depth+1; if depth=0 then o=o||c; if c==")" then depth=depth-1; end; return o
/* SORTA teams(i).emps(*).name: one array inside of an element.  The sort stands here as the statements that do it: each element goes down to its place. */
::method innerSort private
  expose temps
  use arg n,w,rest,glued; if w\=="SORTA" then return .false
  t=rest; down=.false; if glued then do; q=t~pos(")"); down=(t~left(q)~upper~space(0)=="(D)"); t=t~substr(q+1)~strip; end
  k=t~pos("(*)"); from=2; to=""; least=1; u=t~upper~space(0); inner=.false
  if u~left(8)=="%SUBARR(" then do; a=self~parts(t~substr(t~pos("(")+1,t~length-t~pos("(")-1)); if t~right(1)\==")" then return .false; t=a[1]~strip; k=t~pos("(*)"); end; else a=.nil
  if k=0 then do; if t~left(1)=="%" | t~upper~pos("%FIELDS")>0 | t~pos("(")=0 | t~pos(".")=0 | t~right(1)==")" then return .false; inner=.true; k=t~length+1; end      /* ds(i).arr: an array of fields inside of an element */
  before=t~left(k-1); after=t~substr(k+3)~strip; if before~pos("(")=0 & after~pos("(")=0 then return .false; if \inner & after~left(1)\=="." then call fault "BAD_OPERAND","SORTA" rest
  base=""; depth=0; do c over before~makearray(""); if c=="(" then depth=depth+1; if depth=0 then base=base||c; if c==")" then depth=depth-1; end; base=base~space(0)
  temps=temps+1; h="SH#"temps; i="SI#"temps; j="SJ#"temps; m="SM#"temps; l="SL#"temps
  if inner then self~field(n,h,"S","LIKE("base~upper")"); else self~emit(n,"     D"h~left(15)"  DS"copies(" ",18)"LIKEDS("base~upper")"); do x over .array~of(i,j,m,l); self~field(n,x,"S","INT(10)"); end
  if a==.nil then do; self~calc(n,"EVAL",l "= 1"); self~calc(n,"EVAL",m "= %ELEM("before~upper")"); end
  else do; self~calc(n,"EVAL",l "=" self~upper(a[2]~strip)); if a~items>2 then self~calc(n,"EVAL",m "=" l "+ ("self~upper(a[3]~strip)") - 1"); else self~calc(n,"EVAL",m "= %ELEM("before~upper")"); end
  b=self~upper(before); after=self~upper(after)
  self~calc(n,"EVAL",i "=" l "+ 1"); self~calc(n,"DOW",i "<=" m); self~calc(n,"EVAL",h "=" b"("i")"); self~calc(n,"EVAL",j "=" i "- 1")
  self~calc(n,"DOW",j ">=" l); self~calc(n,"IF",b"("j")"after word("<= >=",1+down) h||after); self~calc(n,"LEAVE"); self~calc(n,"ENDIF"); self~calc(n,"EVAL",b"("j "+ 1) =" b"("j")"); self~calc(n,"EVAL",j "=" j "- 1"); self~calc(n,"ENDDO")
  self~calc(n,"EVAL",b"("j "+ 1) =" h); self~calc(n,"EVAL",i "=" i "+ 1"); self~calc(n,"ENDDO"); return .true
::method glue private                      /* LIKEDS (X) -> LIKEDS(X): in a definition the bracket belongs to the word before it */
  use arg t
  if t~pos(" (")=0 then return t; o=""; quote=.false; id="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_#@$"
  do c over t~makearray(""); if c=="'" then quote=\quote; if \quote & c=="(" then do; p=o~strip("T"); if p\=="" then if id~pos(p~right(1))>0 then o=p; end; o=o||c; end
  return o
::method tight private                     /* char( 10 ) -> char(10) */
  use arg t
  o=""; quote=.false; depth=0; do c over t~makearray(""); if c=="'" then quote=\quote; if \quote then do; if c=="(" then do; depth=depth+1; o=o~strip("T"); end; if c==")" then depth=depth-1; if c==" " & depth>0 then iterate; end; o=o||c; end
  return o
::method upper private                     /* not inside quotes */
  use arg t
  o=""; quote=.false
  do c over t~makearray(""); if c=="'" then quote=\quote; if quote then o=o||c; else o=o||c~upper; end
  return o
::method emit private
  expose out
  use arg n,line
  out~append(self~mark("^",n,line~substr(6)))
::method calc private                      /* a calculation with an expression, or with factor 2 and a result */
  use arg n,op,ext="",one="",two="",into=""
  if ext\=="" then do; self~emit(n,"     C"copies(" ",19)op~left(10)ext); return; end
  if max(one~length,two~length,into~length)>14 then call fault "NOT_MODELLED",op "with" one two into", a name of more than 14 characters in this place"
  self~emit(n,("     C"copies(" ",5)one~left(14)op~left(10)two~left(14)into~left(14))~strip("T"))
::method name private                      /* a name as the columns of a definition can hold it */
  use arg w,what
  if w=="*N" then return ""
  if w~length>14 then call fault "NOT_MODELLED","the name" w "of" w~length "characters","Names have up to 14 characters in this translator."
  return w
::method barewords private                 /* the names in a statement, without literals and without what stands behind a dot */
  use arg u
  a=.array~new; t=""; q=.false; do c over u~makearray(""); if c=="'" then q=\q; if q | c=="'" then t=t" "; else t=t||c; end
  id="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$"; i=1; do while i<=t~length; i=t~verify(id,"M",i); if i=0 then leave; j=t~verify(id,"N",i); if j=0 then j=t~length+1; if i=1 then b=""; else b=t~subchar(i-1); if b\=="." & b\=="%" & b\=="*" & b\=="-" | b=="-" & i>1 & \t~left(i-1)~word(1)~startsWith("DCL") then a~append(t~substr(i,j-i)); i=j; end
  return a
::method statement private
  expose unused linear inDs inPi opcodes pending procedures inProc inPr program programs externals enums inEnum selects temps overloads out dsAt nests declared
  use arg s,n
  if s=="" then return
  if inEnum\=="" then do                        /* one constant of an enumeration */
    w=s~word(1)~upper; if w=="END-ENUM" then do; if enums[inEnum][2]~items=0 then call fault "BAD_OPERAND","the enumeration" inEnum "has no constant"; inEnum=""; return; end
    v=s~subword(2)~strip; if v~upper~left(6)=="CONST(" & v~right(1)==")" then v=v~substr(7,v~length-7)~strip; if v=="" then call fault "BAD_OPERAND","the constant" w "of" inEnum "has no value"
    first=(enums[inEnum][2]~items=0); if v~words>1 & v~word(v~words)~upper=="DFT" then do; if enums[inEnum][4]=="" then call fault "BAD_OPERAND","DFT in the enumeration" inEnum", which has no data type"; v=v~subword(1,v~words-1); enums[inEnum][5]=v; end; else if first then enums[inEnum][5]=v
    enums[inEnum][6][w]=v; e=enums[inEnum]; if e[1] then e[3][w]=v; else do; held=inEnum; inEnum=""; self~statement("DCL-C" w v,n); inEnum=held; end; e[2]~append(v); return
  end
  if s~upper~space(0)~pos("EXTPROC(*DCLCASE)")>0 then do; at=s~upper~pos("EXTPROC"); to=s~pos(")",at); s=s~left(at-1)"EXTPROC('"s~word(2)~strip("T",";")"')"s~substr(to+1); end      /* the name as the prototype writes it */
  if wordpos(s~word(1)~upper,"DCL-PI DCL-PR")>0 & inProc\=="" | s~word(1)~upper=="DCL-PR" then do; k=wordpos("OPDESC",s~upper~translate(" ",";")); if k>0 then s=s~delword(k,1)~strip; end
  if s~word(1)~upper=="DCL-PI" & s~upper~pos("EXTPROC(")>0 then do; at=s~upper~pos("EXTPROC("); s=(s~left(at-1) s~substr(self~closing(s,at+7)+1))~strip; end      /* the name for other modules */
  if enums~items>0 then do; s=self~likeEnum(s); s=self~numbered(s); end
  if inDs | inPi\==.false | inPr\==.false | s~left(4)~upper=="DCL-" & s~left(6)~upper\=="DCL-C " then s=self~glue(s)
  s=self~short(s)
  u=self~upper(s); w=u~word(1); rest=s~subword(2)~strip; urest=u~subword(2)~strip; glued=(w~pos("(")>1)
  p=w~pos("("); if p>1 then do; w=w~left(p-1); rest=s~substr(s~pos("("))~strip; urest=self~upper(rest); end
  if inPr\==.false then do                      /* a prototype: of a procedure of this source it says nothing new; of a program it has the parameters */
    if w=="END-PR" then do; inPr=.false; return; end
    if inPr~left(1)=="?" then return; if inPr\==.true then do
      t=rest; if w=="DCL-PARM" then t=rest~subword(2); if t~strip=="" then call fault "BAD_OPERAND","the parameter" w "of the prototype" inPr~changestr("X:","") "has no type"
      if inPr~left(2)=="X:" then externals[inPr~substr(3)][3]~append(self~upper(t)~strip); else programs[inPr][2]~append(self~tight(t~strip))
    end
    return
  end
  if unused~items>0 & w\=="DCL-PR" & w\=="DCL-PI" & w\=="DCL-PROC" then do x over self~barewords(u); if unused[x]\==.nil then do; f=unused[x]; call fault f~code,f~message,f~hint; end; end
  if w=="SQLX" then do; self~calc(n,"SQLX",,,"'"rest~strip"'"); return; end      /* EXEC SQL: IbmRpgSql.cls has read it */
  if w=="CTL-OPT" & urest~space(0)~pos("MAIN(")>0 then parse value urest~space(0) with "MAIN(" linear ")"
  /* ---- inside a data structure or a procedure interface: one subfield or one parameter each ---- */
  if inDs then do
    if w=="END-DS" then do
      if dsAt~items<2 then do; inDs=.false; dsAt=.array~new; return; end
      a=dsAt[dsAt~items]; dsAt~delete(dsAt~items); made=out; out=a[1]; b=dsAt[dsAt~items]; k=b[2]; do x over made; if k=1 then out~insert(x,.nil); else out~insert(x,k-1); k=k+1; end; b[2]=k      /* its pattern stands before the structure around it */
      self~emit(n,("     D"a[3]~left(15)copies(" ",22)"LIKEDS("a[4]") INZ(*LIKEDS)" a[5])~strip("T")); return
    end
    if w=="DCL-DS" then do                        /* a structure inside of it: a pattern of its own, and a subfield like that pattern */
      nests=nests+1; t="NS#"nests; dsAt~append(.array~of(out,1,self~name(u~word(2),"a structure"),t,self~upper(s)~subword(3)~strip)); if u~pos("LIKEDS(")>0 then do; a=dsAt[dsAt~items]; dsAt~delete(dsAt~items); self~emit(n,("     D"a[3]~left(15)copies(" ",22)a[5])~strip("T")); return; end
      out=.array~new; self~emit(n,"     D"t~left(15)"  DS"copies(" ",18)"QUALIFIED TEMPLATE"); return
    end
    if w=="DCL-SUBF" then do; s=rest; u=urest; w=u~word(1); rest=s~subword(2)~strip; end
    self~field(n,self~name(w,"a subfield"),"",rest); return
  end
  if inPi\==.false then do
    if w=="END-PI" then do; inPi=.false; return; end
    if w=="DCL-PARM" then do; s=rest; u=urest; w=u~word(1); rest=s~subword(2)~strip; end
    if inProc\=="" then do; self~field(n,self~name(w,"a parameter"),"PA",rest); return; end
    /* a parameter of the program.  OPTIONS(*NOPASS): the caller can leave it out, and every parameter behind it too; %PARMS says how many came */
    k=self~upper(rest)~space(0)~pos("OPTIONS(")
    if k>0 then do
      ur=self~upper(rest); k=ur~pos("OPTIONS"); q=self~closing(ur,ur~pos("(",k)); o=ur~substr(k,q-k+1)~space(0)
      if o\=="OPTIONS(*NOPASS)" then call fault "NOT_MODELLED",o "for the parameter" w "of the program","Modelled: OPTIONS(*NOPASS)."
      rest=(rest~left(k-1) rest~substr(q+1))~strip; inPi="NOPASS"
    end
    else if inPi=="NOPASS" then call fault "BAD_OPERAND","the parameter" w "stands behind one with OPTIONS(*NOPASS), and has it not","IBM: every parameter behind one with OPTIONS(*NOPASS) has OPTIONS(*NOPASS) too."
    if self~upper(rest)~left(7)=="LIKEDS(" then self~emit(n,("     D"self~name(w,"a parameter")~left(15)"  DS"copies(" ",18)self~upper(rest))~strip("T")); else self~field(n,self~name(w,"a parameter"),"S",rest)
    self~calc(n,"PARM",,,,w); return
  end
  parse value u~space(0) with left "=" right; if right~left(7)=="%SPLIT(" & left~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$.")=0 then do      /* array = %SPLIT(...): a piece for each element, as long as there are both */
    temps=temps+1; i="SI#"temps; v="SV#"temps; self~field(n,i,"S","INT(10)"); self~field(n,v,"S","VARCHAR(4096)"); self~calc(n,"EVAL",i "= 0"); self~calc(n,"AUTOZERO",,,left); self~statement("FOR-EACH" v "IN" s~substr(s~pos("=")+1)~strip,n); self~calc(n,"EVAL",i "=" i "+ 1"); self~calc(n,"IF",i "> %ROOM("left")"); self~calc(n,"LEAVE"); self~calc(n,"ENDIF"); self~calc(n,"EVAL",left"("i") =" v); self~calc(n,"ENDFOR"); return
  end
  if self~column(n,s,w) then return
  select
    when urest~left(1)=="=" | (pos(urest~left(1),"+-*/")>0 & urest~substr(2,1)=="=") then self~calc(n,"EVAL",u)      /* a field can have the name of an operation */
    when w=="CTL-OPT" then self~emit(n,"     H "urest)
    when w=="DCL-S" then do; nm=u~word(2); text=s~subword(3)
      if u~pos("INZ(")>0 then do; t=""; do k over self~pieces(s~subword(3),"DCL-S" nm); e=self~upper(k); if e~left(4)=="INZ(" then if enums[e~substr(5,e~length-5)~strip]\==.nil then do; k="INZ(*LIST"; do v over enums[e~substr(5,e~length-5)~strip][2]; k=k":"v; end; k=k")"; end; t=t k; end; text=t~strip; end
      self~field(n,self~name(nm,"a field"),"S",text); end
    when w=="DCL-C" then do
      nm=u~word(2); v=s~subword(3)~strip; if self~upper(v)~left(6)=="CONST(" & v~right(1)==")" then v=v~substr(7,v~length-7)
      self~emit(n,"     D"self~name(nm,"a constant")~left(15)"  C"copies(" ",19)"CONST("v")")
    end
    when w=="DCL-DS" then do
      nm=u~word(2); kw=u~subword(3)~strip
      ended=(kw~right(6)=="END-DS"); if ended then kw=kw~left(kw~length-6)~strip
      self~emit(n,("     D"self~name(nm,"a data structure")~left(15)"  DS"copies(" ",18)kw)~strip("T")); dsAt=.array~of(.array~of(.nil,out~items)); if ended then return
      /* a structure that is laid out like another one, or like a file, has no subfields of its own and no END-DS */
      if kw~pos("LIKEDS(")=0 & kw~pos("LIKEREC(")=0 then inDs=.true
    end
    when w=="DCL-PI" & inProc\=="" then do        /* what a procedure returns, and its parameters */
      if u~word(2)\=="*N" & u~word(2)\==inProc then call fault "BAD_OPERAND","DCL-PI" u~word(2) "in the procedure" inProc
      t=s~subword(3)~strip; ended=(self~upper(t)~right(6)=="END-PI"); if ended then t=t~left(t~length-6)~strip
      if self~upper(t)~left(6)=="EXTPGM" & linear==inProc then do; t=t~substr(7)~strip; if t~left(1)=="(" then t=t~substr(t~pos(")")+1)~strip; end      /* the main procedure of a program: the program is called by its name */
      if t\=="" then self~field(n,inProc,"PV",t)
      inPi=\ended
    end
    when w=="DCL-PI" then do                      /* the parameters of the program: its entry parameter list */
      /* the name is *N or the name of the program itself; EXTPGM says the same thing once more */
      if u~word(2)\=="*N" & u~word(2)\==program & programs[u~word(2)]==.nil then call fault "NOT_MODELLED","DCL-PI" u~word(2) "in the program" program,"Modelled: DCL-PI *N or DCL-PI" program", the parameters of the program itself. Procedures need DCL-PROC."
      k=u~subword(3)~space(0); ended=(k~right(6)=="END-PI"); if ended then k=k~left(k~length-6)
      if k\=="" & k\=="EXTPGM" & k\=="EXTPGM('"program"')" then call fault "NOT_MODELLED","a program that returns a value, or keywords of DCL-PI:" u~subword(3),"Modelled: EXTPGM, and EXTPGM('"program"')."
      self~calc(n,"PLIST",,"*ENTRY"); inPi=\ended
    end
    when w=="DCL-PR" & u~space(0)~pos("OVERLOAD(")>0 then do; t=u~substr(u~pos("OVERLOAD")+8)~strip; q=self~closing(t,1); a=.array~new; do x over self~parts(t~substr(2,q-2)); a~append(x~strip); end; overloads[u~word(2)]=a; end
    when w=="DCL-PR" & u~subword(3)~space(0)~left(6)=="EXTPGM" then do        /* a program: it is called with its parameters, as CALL and PARM do */
      nm=u~word(2); k=u~subword(3)~space(0); ended=(k~right(6)=="END-PR"); if ended then k=k~left(k~length-6)
      pgm=nm; if k~left(7)=="EXTPGM(" & k~substr(8,1)\=="'" & k~right(1)==")" then pgm="="k~substr(8,k~length-8); else if k\=="EXTPGM" then do; parse var k "EXTPGM('" pgm "')" more; if pgm=="" | more\=="" then call fault "NOT_MODELLED","the prototype" nm "with" u~subword(3),"Modelled: EXTPGM, and EXTPGM('NAME'), with no other keyword and no value that comes back."; end
      if pgm~length>10 & pgm~left(1)\=="=" then call fault "BAD_OPERAND","EXTPGM('"pgm"'): the name of a program has 10 characters at the most"
      programs[nm]=.array~of(pgm,.array~new); if \ended then inPr=nm
    end
    when w=="DCL-PR" then do
      k=u~subword(3)~space(0); if k~left(9)=="EXTPROC('" then do; parse var k "EXTPROC('" other "')" .; other=self~shortName(other); if other\==u~word(2) & procedures[other]\==.nil then call fault "NOT_MODELLED","the prototype" u~word(2) "of the procedure" other", under another name","Modelled: a prototype with the name of its procedure."; end
      if procedures[u~word(2)]==.nil & u~pos("EXTPROC(")>0 then do      /* a procedure outside of the source: the host can have it */
        nm=self~name(u~word(2),"a prototype"); e=u~pos("EXTPROC("); q=s~pos("'",e); q2=0; if q>0 then q2=s~pos("'",q+1)
        by=u~substr(e+8,max(0,self~closing(u,e+7)-e-8))~strip; if by~left(1)\=="'" & by~left(1)\=="*" & by\=="" then do      /* EXTPROC(pointer): which procedure it is, the pointer says at the call */
          ret=u~left(e-1)~subword(3)~space(0); tail=u~substr(self~closing(u,e+7)+1)~strip; ended=(tail~right(6)=="END-PR"); if ended then tail=tail~left(tail~length-6)~strip; if tail\=="" then call fault "NOT_MODELLED","the prototype" nm "with" tail
          externals[nm]=.array~of("*"self~name(by,"a pointer"),ret,.array~new); if \ended then inPr="X:"nm; return
        end
        if q2=0 then call fault "NOT_MODELLED","the prototype" nm "with" u~substr(e)~word(1),"Modelled: EXTPROC('name')."
        ret=u~left(e-1)~subword(3)~space(0); tail=u~substr(self~closing(u,e+7)+1)~strip; ended=(tail~right(6)=="END-PR"); if ended then tail=tail~left(tail~length-6)~strip
        if tail=="OPDESC" then tail=""             /* descriptors of the parameters: only CEEDOD and CEEGSI read them */
        if tail\=="" then call fault "NOT_MODELLED","the prototype" nm "with" tail
        externals[nm]=.array~of(s~substr(q+1,q2-q-1),ret,.array~new); if \ended then inPr="X:"nm
        return
      end
      if procedures[u~word(2)]==.nil then call fault "NOT_MODELLED","the prototype" u~word(2) "of something outside of this source","Modelled: procedures that stand in the same source. Programs call each other with CALL and PARM."
      if u~right(6)\=="END-PR" then inPr=.true
    end
    when w=="DCL-PROC" then do
      if inProc\=="" then call fault "BAD_DIRECTIVE","DCL-PROC stands inside the procedure" inProc
      if wordpos(u~subword(3)~space,"EXPORT SERIALIZE")=0 & u~subword(3)~strip\=="" & u~subword(3)~space\=="EXPORT SERIALIZE" then call fault "NOT_MODELLED","DCL-PROC with" u~subword(3)~strip,"Modelled: DCL-PROC NAME, and EXPORT, which changes nothing in a program of one source."
      inProc=self~name(u~word(2),"a procedure"); self~calc(n,"PROC",,inProc)
    end
    when w=="END-PROC" then do; if inProc=="" then call fault "BAD_DIRECTIVE","END-PROC ends nothing here"; inProc=""; self~calc(n,"PROCEND"); end
    when w=="CALLP" & glued then do               /* CALLP(E): an error is %ERROR and %STATUS, and the program goes on */
      q=urest~pos(")"); x=urest~left(q)~space(0); t=rest~substr(q+1)~strip; if x~strip("B","(")~strip("B",")")~verify("EMR")>0 then call fault "BAD_OPERAND","CALLP" x; if x~pos("E")>0 then do; self~calc(n,"MONITOR"); self~calc(n,"SETERR",0); end
      self~statement("CALLP" t,n); if x~pos("E")>0 then do; self~calc(n,"ON-ERROR"," "); self~calc(n,"SETERR",1); self~calc(n,"ENDMON"); end
    end
    when (overloads[w]\==.nil & urest~left(1)\=="=") then self~calc(n,"CALLP",u)
    when w=="ON-EXIT" then self~calc(n,"ONEXIT",urest" ")
    when w=="EVAL-CORR" then self~calc(n,"EVALCORR",urest)
    when w=="SND-MSG" then self~calc(n,"SNDMSG",self~upper(rest))
    when w=="DEALLOC" then do; if glued then do; q=urest~pos(")"); t=urest~left(q) urest~substr(q+1)~strip; end; else t="()" urest; self~calc(n,"DEALLOCX",t); end
    when w=="UNLOCK" & urest~words=1 & declared~hasIndex(urest) then self~calc(n,"UNLOCK",,,urest)
    when w=="IN" | w=="OUT" | w=="UNLOCK" then do; if glued then do; q=urest~pos(")"); t=w||urest~left(q)~space(0) urest~substr(q+1)~strip; end; else t=w"()" urest; self~calc(n,"DTAAREA",t); end
    when w=="XML-INTO" | w=="XML-SAX" then do; x=""; t=rest; if glued then do; q=urest~pos(")"); x=urest~left(q)~space(0); t=rest~substr(q+1)~strip; end; self~calc(n,w~changestr("-","")||x,self~upper(t)); end
    when w=="ASSERT-T" | w=="ASSERT-F" then do; t=rest; op="ASSERT"w~right(1); if glued & urest~space(0)~left(3)=="(A)" then do; op=op"A"; t=rest~substr(rest~pos(")")+1); end; self~calc(n,op,self~upper(t~strip)); end
    when w=="ON-EXCP" then self~calc(n,"ON-ERROR","@"urest)
    when w=="FEOD" then self~calc(n,"FEOD",,,urest~word(urest~words))
    when w=="UNLOCK" & urest~words=1 & declared~hasIndex(urest) then self~calc(n,"UNLOCK",,,urest)
    when w=="DUMP" then self~calc(n,"DUMP"||copies("(A)",glued))
    when w=="CALLP" & programs[urest~translate(" ","(")~word(1)]\==.nil then self~callProgram(n,urest~translate(" ","(")~word(1),rest~substr(rest~verify(" (","M")))
    when w=="CALLP" then self~calc(n,"CALLP",urest)
    when programs[w]\==.nil & urest~left(1)\=="=" then self~callProgram(n,w,rest)
    when procedures[w]\==.nil & urest~left(1)\=="=" then self~calc(n,"CALLP",u)
    when externals[w]\==.nil & urest~left(1)\=="=" then self~calc(n,"CALLP",u)
    when w=="DCL-F" then self~file(n,urest)
    when w=="DCL-ENUM" then do
      nm=s~word(2)~upper; k=u~subword(3)~strip; q=wordpos("QUALIFIED",k); ty=k; if q>0 then do; ty=k~delword(q,1)~strip; k="QUALIFIED"; end; else k=""; if nm=="" then call fault "BAD_OPERAND","DCL-ENUM needs a name"
      enums[nm]=.array~of(k\=="",.array~new,.directory~new,ty,"",.directory~new); inEnum=nm
    end
    when w=="END-ENUM" then call fault "BAD_DIRECTIVE","END-ENUM ends nothing here"
    when w=="END-DS" | w=="END-PI" | w=="END-PR" then call fault "BAD_DIRECTIVE",w "ends nothing here"
    when w=="DSPLY" then self~display(n,rest)
    when w=="EXCEPT" & \glued & urest~strip~words<=1 then self~calc(n,"EXCPT",,,urest~strip)   /* the exception records of the output specifications, by name or those without one */
    when wordpos(w,"EXFMT WRITE READ READC READE READP UPDATE CHAIN SETLL SETGT DELETE OPEN CLOSE READPE")>0 then self~fileOperation(n,w,urest,glued)
    when w=="COMMIT" | w=="ROLBK" then do                 /* commitment control is the host's: the command goes to its commander */
      if urest\=="" then call fault "NOT_MODELLED",w urest,"Modelled:" w "alone."
      self~calc(n,word("COMIT ROLBK",1+(w=="ROLBK")))
    end
    when w=="BEGSR" then self~calc(n,w,,self~name(urest,"a subroutine"))
    when w=="EXSR" then self~calc(n,w,,,self~name(urest,"a subroutine"))
    when w=="CLEAR" | w=="RESET" then do; if urest=="" then call fault "NOT_MODELLED",w "without a name"; self~calc(n,w"X",urest); end
    when w=="RETURN" then do
      if rest\=="" & inProc=="" then call fault "BAD_OPERAND","RETURN with a value outside of a procedure","A program returns no value."
      if rest\=="" then self~calc(n,"RETURN",self~upper(rest)); else self~calc(n,"RETURN")
    end
    when w=="EVAL" | w=="EVALR" then do
      op=w; if rest~left(1)=="(" then do; p=rest~pos(")"); op=w||self~upper(rest~left(p))~space(0); rest=rest~substr(p+1)~strip; end
      self~calc(n,op,self~upper(rest))
    end
    when w=="TEST" then do; if glued then do; q=urest~pos(")"); t=urest~left(q)~space(0) urest~substr(q+1)~strip; end; else t="()" urest; self~calc(n,"TESTX",t); end
    when self~innerSort(n,w,rest,glued) then nop
    when w=="SORTA" & (urest~pos("%SUBARR(")>0 | urest~pos("%FIELDS(")>0) then do; p=""; t=urest; if glued then do; q=urest~pos(")"); p=urest~left(q)~space(0)~strip("B","(")~strip("B",")"); t=urest~substr(q+1)~strip; end; self~calc(n,"SORTAX","("p")" t); end
    when w=="SORTA" then do; p=rest~left(1)=="("; op="SORTA"; if p then do; p=urest~pos(")"); op="SORTA"urest~left(p)~space(0); urest=urest~substr(p+1)~strip; end; if urest~length>14 then self~calc(n,"SORTAX","("op~substr(6)~strip("B","(")~strip("B",")")")" urest); else self~calc(n,op,,,urest); end
    when w=="SELECT" & rest\=="" then do          /* with an operand: each WHEN-IS and WHEN-IN asks about it */
      do x over self~upper(rest)~translate(copies(" ",12),"+-*/=<>():,'")~makearray(" "); if procedures[x]\==.nil | externals[x]\==.nil then call fault "NOT_MODELLED","SELECT with the procedure" x "in its operand"; end
      selects~append(self~upper(rest)); self~calc(n,"SELECT")
    end
    when w=="WHEN-IS" | w=="WHEN-IN" then do
      of=""; if selects~items>0 then of=selects[selects~items]; if of=="" then call fault "BAD_OPERAND",w "stands in a SELECT without an operand"; if rest=="" then call fault "BAD_OPERAND",w "needs a value"
      if w=="WHEN-IS" then self~calc(n,"WHEN","("of") = ("self~upper(rest)")"); else self~calc(n,"WHEN","("of") IN" self~upper(rest))
    end
    when w=="FOR-EACH" then do                     /* FOR-EACH item IN array, %LIST(...) or an enumeration */
      item=u~word(2); if u~word(3)\=="IN" | u~words<4 then call fault "BAD_OPERAND","FOR-EACH needs: FOR-EACH item IN array"; set=s~substr(s~wordIndex(4))~strip; us=self~upper(set)
      temps=temps+1; f="FE#"temps; self~field(n,f,"S","INT(10)")
      if us~left(5)=="%LIST" then do
        t=us~substr(6)~strip; a=self~parts(t~substr(2,t~length-2)); self~calc(n,"FOR",f "= 1 TO" a~items); self~calc(n,"SELECT"); k=0
        do x over a; k=k+1; self~calc(n,"WHEN",f "=" k); self~calc(n,"EVAL",item "=" x~strip); end; self~calc(n,"ENDSL")
      end
      else do
        if us~left(7)=="%SPLIT(" then do        /* the pieces of the characters: one after the other */
          t=us~substr(7); a=self~parts(t~substr(2,t~length-2)); sep="' '"; if a~items>1 then sep=a[2]~strip; if a~items>2 then call fault "NOT_MODELLED","%SPLIT with" a~items "arguments"; v="SP#"temps; self~field(n,v,"S","VARCHAR(4096)"); self~field(n,"SX#"temps,"S","INT(10)"); self~calc(n,"EVAL",v "= %TRIML("a[1]~strip":"sep")")
          self~calc(n,"FOR",f "= 1 TO 4096"); self~calc(n,"IF","%LEN("v") = 0"); self~calc(n,"LEAVE"); self~calc(n,"ENDIF"); self~calc(n,"EVAL","SX#"temps "= %SCANSET("sep":"v")"); self~calc(n,"IF","SX#"temps "= 0"); self~calc(n,"EVAL",item "=" v); self~calc(n,"EVAL",v "= ''"); self~calc(n,"ELSE"); self~calc(n,"EVAL",item "= %SUBST("v":1:SX#"temps "- 1)"); self~calc(n,"EVAL",v "= %TRIML(%SUBST("v":SX#"temps"):"sep")"); self~calc(n,"ENDIF"); return
        end
        if us~left(8)=="%SUBARR(" then do; t=us~substr(9,us~length-9); a=self~parts(t); if a~items<2 | a~items>3 then call fault "BAD_OPERAND",us
          v="SA#"temps; self~field(n,v,"S","INT(10)"); self~field(n,"SE#"temps,"S","INT(10)"); self~calc(n,"EVAL",v "=" a[2]~strip); if a~items=3 then self~calc(n,"EVAL","SE#"temps "=" a[3]~strip "+" v "- 1"); else self~calc(n,"EVAL","SE#"temps "= %ELEM("wholeName(a[1])")")
          self~calc(n,"SUBARRCHK",us); self~calc(n,"FOR",f "=" v "TO SE#"temps); self~calc(n,"EVAL",item "=" oneOf(a[1]~strip,f)); return
        end
        if us~changestr("(*)","")~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$.")>0 then call fault "NOT_MODELLED","FOR-EACH in" set,"Modelled: an array, %LIST, %SUBARR, %SPLIT, or an enumeration."
        self~calc(n,"FOR",f "= 1 TO %ELEM("wholeName(us)")"); self~calc(n,"EVAL",item "=" oneOf(us,f))
      end
    end
    when wordpos(w,"IF ELSEIF DOW DOU WHEN FOR")>0 then do
      if glued & "MR"~pos(urest~substr(2,1))>0 & urest~substr(3,1)==")" then do; if urest~substr(2,1)=="R" then call fault "NOT_MODELLED",w"(R)"; rest=rest~substr(4)~strip; end      /* (M) is how it is done anyway */
      if rest=="" then call fault "BAD_OPERAND",w "needs an expression"
      self~calc(n,w,self~upper(rest))
    end
    when w=="ON-ERROR" then self~calc(n,"ON-ERROR",urest" ")
    when w=="ENDSR" & rest\=="" then self~calc(n,"ENDSR",,,self~upper(rest))
    when wordpos(w,"ELSE ENDIF ENDDO ENDFOR SELECT OTHER ENDSL LEAVE LEAVESR ITER ENDSR MONITOR ENDMON")>0 then do
      if rest\=="" then call fault "BAD_OPERAND",w "takes nothing behind it:" rest
      if w=="SELECT" then selects~append(""); if w=="ENDSL" & selects~items>0 then selects~delete(selects~items)
      self~calc(n,w)
    end
    when wordpos(w,opcodes)>0 then call fault "NOT_MODELLED","the operation" w "in free form","Modelled in free form: assignments, IF ELSEIF ELSE ENDIF, DOW DOU ENDDO, FOR ENDFOR, SELECT WHEN OTHER ENDSL, LEAVE ITER, BEGSR ENDSR EXSR, DSPLY, CLEAR, RETURN."
    otherwise
      if self~assigns(u) then self~calc(n,"EVAL",u)
      else call fault "NOT_MODELLED","the statement" s~left(40)~strip,"An assignment, or one of:" opcodes~subword(1,24)". A call of a procedure by its name alone is not modelled."
  end
/* A field that is defined LIKE an enumeration with a data type.  IBM: its values are the constants of the enumeration, another field of the same kind, *HIVAL and *LOVAL;
 * a literal or an expression is an error even with the right value.  CLEAR gives it the constant with DFT, or the first one. */
::method likeEnum private
  expose enums ofEnum inProc inDs inPi inPr
  use arg s
  if \var("ofEnum") then ofEnum=.directory~new; u=self~upper(s); w=u~word(1); at=u~pos("LIKE(")
  if at>0 then do
    x=u~substr(at+5,max(0,u~pos(")",at)-at-5))~strip; e=enums[x]; if e==.nil then do; y=self~enumOf(x); if y\=="" then do; e=enums[y]; x=y; end; end
    if e\==.nil then do
      if e[4]=="" then call fault "BAD_OPERAND","LIKE("||x"): the enumeration has no data type"; if w\=="DCL-S" then call fault "NOT_MODELLED","LIKE("||x") of an enumeration outside of DCL-S","Modelled: a field that stands alone."
      nm=u~word(2); ofEnum[inProc"."nm]=x; i=u~pos("INZ("); if i=0 then s=s "INZ("e[5]")"; else do; v=u~substr(i+4,max(0,self~closing(u,i+3)-i-4))~strip; if self~ofThat(v,x)==.false then call fault "BAD_OPERAND","INZ("v") for" nm,"IBM: a constant of the enumeration" x"."; end
      at=s~upper~pos("LIKE("); return s~left(at-1)||e[4]||s~substr(s~pos(")",at)+1)
    end
  end
  if w=="DCL-S" & inProc\=="" then do; ofEnum[inProc"."u~word(2)~strip("T",";")]=""; return s; end
  if w=="CLEAR" then do; x=self~enumOf(u~word(2)); if x\=="" & u~words=2 then return s~word(2) "=" enums[x][5]; return s; end
  if w=="EVAL" then u=u~subword(2); p=u~pos("="); if p=0 then return s; nm=u~left(p-1)~strip; if nm~right(1)~pos("+")+nm~right(1)~pos("-")+nm~right(1)~pos("*")+nm~right(1)~pos("/")>0 then do; if self~enumOf(nm~left(nm~length-1)~strip)\=="" then call fault "BAD_OPERAND","arithmetic into" nm~left(nm~length-1)~strip", which is like an enumeration"; return s; end
  if nm~words\=1 then return s; x=self~enumOf(nm); if x=="" then return s
  if \self~ofThat(u~substr(p+1)~strip,x) then call fault "BAD_OPERAND",nm "=" u~substr(p+1)~strip,nm "is like the enumeration" x". IBM: only its constants, another field that is like it, *HIVAL and *LOVAL."
  v=u~substr(p+1)~strip; if v=="*HIVAL" | v=="*LOVAL" then return nm "=" self~edge(x,v=="*HIVAL"); return s
::method enumOf private                    /* the enumeration that a field is like, or "" */
  expose ofEnum inProc
  use arg nm
  if \var("ofEnum") then return ""; if inProc\=="" then if ofEnum~hasIndex(inProc"."nm) then return ofEnum[inProc"."nm]; x=ofEnum["."nm]; if x==.nil then return ""; return x
::method ofThat private
  expose enums
  use arg v,x
  e=enums[x]; if v=="*HIVAL" | v=="*LOVAL" then return .true; if v~left(7)=="%HIVAL(" | v~left(7)=="%LOVAL(" then do; y=v~substr(8,v~length-8)~strip; return y==x | self~enumOf(y)==x; end
  if e[1] then do; parse var v q "." k; if q==x & e[3][k]\==.nil then return .true; end; else if e[6][v]\==.nil then return .true
  return self~enumOf(v)==x
::method edge private                      /* the highest or the lowest constant */
  expose enums
  use arg x,high
  best=.nil; do v over enums[x][2]; if best==.nil then do; best=v; iterate; end
    if v~left(1)=="'" then do; m=max(v~length,best~length); a=toEbcdic(v~strip("B","'")~left(m)); b=toEbcdic(best~strip("B","'")~left(m)); more=(a>>b); less=(a<<b); end; else if v~datatype("N") then do; more=(v>best); less=(v<best); end; else call fault "NOT_MODELLED","the highest or lowest constant of" x", whose constants are no numbers and no characters"
    if high & more | \high & less then best=v; end
  return best
::method numbered private                  /* ENUM.CONSTANT is its value, and IN ENUM asks about all of them */
  expose enums
  use arg s
  id="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_#@$."
  do f over .array~of("%HIVAL(","%LOVAL("); from=1; do forever; at=s~upper~pos(f,from); if at=0 then leave; to=s~pos(")",at); if to=0 then leave; x=s~substr(at+7,to-at-7)~strip~upper; if enums[x]==.nil then x=self~enumOf(x); from=at+7; if x\=="" then if s~left(at-1)~countStr("'")//2=0 then s=s~left(at-1)||self~edge(x,f=="%HIVAL(")||s~substr(to+1); end; end
  t=""; i=1; n=s~length; quote=.false; before=""
  do while i<=n
    c=s~subchar(i)
    if c=="'" then quote=\quote
    if quote | id~pos(c)=0 then do; t=t||c; if c\==" " then before=""; i=i+1; iterate; end
    j=s~verify(id,"N",i); if j=0 then j=n+1; w=s~substr(i,j-i); u=w~upper; i=j; parse var u q "." k
    if k\=="" then do; e=enums[q]; if e\==.nil then do; if e[3][k]==.nil then call fault "UNDEFINED_LABEL",w "is no constant of the enumeration" q; w=e[3][k]; end; end
    else if before=="IN" & enums[u]\==.nil then do; w="%LIST("; do v over enums[u][2]; w=w||v":"; end; w=w~left(w~length-1)")"; end
    before=u; t=t||w
  end
  return t
::method assigns private                   /* is there an = that assigns, outside of quotes and brackets, behind a name? */
  use arg u
  quote=.false; depth=0
  do i=1 to u~length
    c=u~subchar(i)
    if c=="'" then quote=\quote
    if quote then iterate
    if c=="(" then depth=depth+1; if c==")" then depth=depth-1
    if c=="=" & depth=0 then return i>1
  end
  return .false
/* DCL-F name device keywords -> a file specification.  The file is described outside of the program: DISK or WORKSTN, with *EXT or without.
 * USAGE says what the program does with it; without USAGE a disk file is read, and a display file is written and read. */
::method file private
  expose klists declared inProc
  use arg n,t
  nm=t~word(1); declared~put(nm); if nm=="" then call fault "BAD_OPERAND","DCL-F needs the name of a file"; if nm~length>10 then call fault "BAD_OPERAND","the name" nm "of a file has" nm~length "characters; 10 are the most"
  device=""; length=""; keyed=.false; in=.false; out=.false; upd=.false; said=.false; kw=""
  do k over self~pieces(t~subword(2),"DCL-F" nm)
    parse var k w "(" v; w=w~strip; if v\=="" then v=v~left(v~length-1)~space(0)
    select
      when (w=="DISK" | w=="PRINTER") & v~datatype("W") then do      /* a file that the program describes: its records have that many bytes */
        if device\=="" then call fault "BAD_OPERAND","DCL-F" nm "names two devices"; device=w; length=v
      end
      when w=="OFLIND" then kw=kw "OFLIND("v")"
      when w=="DISK" | w=="WORKSTN" | w=="PRINTER" then do
        if device\=="" then call fault "BAD_OPERAND","DCL-F" nm "names two devices"; if v\=="" & v\=="*EXT" then call fault "NOT_MODELLED","DCL-F" nm w"("v"): a file that the program describes","Modelled in free form: a file that is described outside of the program," w "or" w"(*EXT)."
        device=w
      end
      when w=="SEQ" | w=="SPECIAL" then call fault "NOT_MODELLED","DCL-F" nm "with the device" w||copies("("v")",v\==""),"Modelled in free form: DISK, WORKSTN and PRINTER."
      when w=="KEYED" then do; if v\=="" then call fault "NOT_MODELLED","DCL-F" nm "KEYED("v"): a file that the program describes"; keyed=.true; end
      when w=="USAGE" then do
        said=.true
        do x over v~makearray(":")
          select case x
            when "*INPUT" then in=.true
            when "*OUTPUT" then out=.true
            when "*UPDATE" then do; upd=.true; in=.true; end
            when "*DELETE" then do; upd=.true; in=.true; end
            otherwise call fault "BAD_OPERAND","USAGE("v") of" nm,"IBM: *INPUT, *OUTPUT, *UPDATE and *DELETE, with colons between."
          end
        end
      end
      when w=="USROPN" then kw=kw "USROPN"
      when wordpos(w,"BLOCK MAXDEV FORMLEN FORMOFL EXTFILE EXTDESC EXTMBR INFDS INFSR STATIC DATFMT TIMFMT COMMIT EXTIND RECNO INDDS QUALIFIED TEMPLATE LIKEFILE")>0 then kw=kw w||copies("("v~changestr("","")")",v\=="")
      when w=="PREFIX" then kw=kw "PREFIX("v")"
      when w=="RENAME" then kw=kw "RENAME("v")"
      when w=="SFILE" then kw=kw "SFILE("v")"
      otherwise call fault "NOT_MODELLED","the keyword" w "of DCL-F" nm,"Modelled: DISK, WORKSTN, PRINTER, KEYED, USAGE, USROPN, SFILE, PREFIX, RENAME, QUALIFIED, TEMPLATE, LIKEFILE and the keywords of the fixed form."
    end
  end
  if kw~pos(" LIKEFILE(")>0 then if device\=="" | said | keyed then call fault "BAD_OPERAND","DCL-F" nm "with LIKEFILE and a device, KEYED or USAGE of its own","The file has them from the one it is like."
  if device=="" then device="DISK"
  if device=="PRINTER" then do; if said & (in | upd) then call fault "BAD_OPERAND","USAGE of the printer file" nm; in=.false; out=.true; said=.true; end
  if length\=="" & keyed then call fault "NOT_MODELLED","DCL-F" nm "KEYED: a file that the program describes"
  if device=="WORKSTN" then do
    if said & \(in & out & \upd) then call fault "NOT_MODELLED","a display file with this USAGE","Modelled: a display file that is written and read, USAGE(*INPUT:*OUTPUT), which is what it has without USAGE."
    if keyed then call fault "BAD_OPERAND","KEYED for the display file" nm; ty="C"; add=" "
  end
  else do
    if \said then in=.true
    add=" "; if upd then do; ty="U"; if out then add="A"; end; else if in then do; ty="I"; if out then add="A"; end; else ty="O"
  end
  self~emit(n,("     F"nm~left(10)||ty||word("F -",1+(ty=="O"))~translate(" ","-")" "add||" "||word("E F",1+(length\==""))||word(copies("_",11) length~right(5,"_")"______",1+(length\==""))~translate(" ","_")||copies("K",keyed)~left(1)" "device~left(7)" "kw~strip)~strip("T"))
::method pieces private                    /* words, and brackets hold together what stands in them */
  use arg t,what
  a=.array~new; w=""; depth=0; quote=.false
  do c over (t" ")~makearray("")
    if c=="'" then quote=\quote; if quote then do; w=w||c; iterate; end
    if c=="(" then depth=depth+1; if c==")" then depth=depth-1
    if c==" " & depth=0 then do; if w\=="" then a~append(w); w=""; iterate; end
    if c\==" " then w=w||c; else w=w||c
  end
  if depth\=0 then call fault "BAD_OPERAND","a bracket is not closed in" what
  return a
/* An operation on a file.  What it works on is the last word: a file, or a record format.  Before it stands the key of CHAIN, SETLL, SETGT,
 * READE and DELETE: one field or literal, or a list (A : B), which becomes a KLIST of its own. */
::method fileOperation private
  expose klists temps
  use arg n,w,t,glued
  if glued then do                              /* the operation extender */
    q=t~pos(")"); x=t~left(q)~space(0); t=t~substr(q+1)~strip
    xl=x~strip("B","(")~strip("B",")")~upper; x="("xl")"
    if xl=="" | xl~verify("EN")>0 | xl~pos("N")>0 & wordpos(w,"READ READE READP READPE CHAIN")=0 | xl~pos("E")>0 & wordpos(w,"READ READE READP READPE CHAIN SETLL SETGT WRITE UPDATE DELETE OPEN CLOSE")=0 then call fault "NOT_MODELLED","the operation extender" x "of" w,"Modelled: N on READ, READE, READP, READPE and CHAIN: the record is read and not locked. E on the operations of a disk file: %ERROR and %STATUS say what happened."
  end
  op0=""; if glued then op0=x
  a=self~pieces(t,w); if a~items=0 then call fault "BAD_OPERAND",w "needs the name of a file or of a record format"
  into=""; part=""; takes=takes(w)                        /* the last word can be a data structure for the record: READ FILE DS.  With a key before it there are three */
  if wordpos(w,"READ READP READE READPE CHAIN WRITE UPDATE EXFMT")>0 & a~items>1 then do
    x=a[a~items]~upper; hit=(takes=0 | a~items>2 & x~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$.")=0 & pos(a[a~items-1]~right(1),"+-*/")=0)
    if x~left(8)=="%FIELDS(" & w=="UPDATE" then do; temps=temps+1; into="%F#"temps; lists=self~fieldLists; lists[into]=self~parts(x~substr(9,x~length-9)); a~delete(a~items); end
    else if x~pos("(")>1 & x~right(1)\=="'" & x~left(1)\=="'" & x~left(1)\=="%" & x~left(1)\=="(" & (takes=0 | a~items>2) then do      /* an element of an array of structures: the record goes through a structure like it */
      part=x; temps=temps+1; into="RD#"temps; self~emit(n,"     D"into~left(15)"  DS"copies(" ",18)"LIKEDS("self~bare(part)")"); self~calc(n,"EVAL",into "=" part); a~delete(a~items)
    end
    else if hit then do; into=self~name(x,"the data structure of" w); a~delete(a~items); end
  end
  if a~items>2 then if takes(w)>0 then do          /* a key that is an expression with blanks in it: KEY + 1 */
    op=.false; do k=2 to a~items-1; if wordpos(a[k],"+ - * /")>0 | pos(a[k]~left(1),"+-*/")>0 & a[k]~length>1 & a[k]~left(1)\=="*" then op=.true; end; if pos(a[1]~right(1),"+-/")>0 then op=.true
    if op then do; k=a[1]; do j=2 to a~items-1; k=k a[j]; end; nm=a[a~items]; a=.array~of(k,nm); end
  end
  key=""; if a~items>1 then key=a[1]; nm=a[a~items]
  if a~items>2 | (a~items=2 & takes=0) then do
    if takes=0 then call fault "NOT_MODELLED",w t,"Modelled:" w "and one name. A data structure for the record is not."
    call fault "NOT_MODELLED",w t,"Modelled:" w", a key, and the name of a file or record format. A data structure for the record is not; a key is one field or literal, or a list in brackets."
  end
  if takes=1 & key=="" then call fault "BAD_OPERAND",w "needs a key before the name" nm,w "KEY" nm"; or" w "(KEY1 : KEY2)" nm";"
  if nm=="*ALL" & w\=="CLOSE" then call fault "BAD_OPERAND",w "*ALL"
  nm=self~name(nm,"a file or record format"); if key\=="" then key=self~keyOf(n,key,w)
  select case w
    when "EXFMT" then self~calc(n,"EXFMT",,,nm,into)
    when "WRITE" then self~calc(n,"DSPWRITE"op0,,,nm,into)
    when "READ" then self~calc(n,"DSPREAD"op0,,,nm,into)
    when "UPDATE" then self~calc(n,"UPDAT"op0,,,nm,into)
    when "DELETE" then self~calc(n,"DELET"op0,,key,nm)
    otherwise self~calc(n,w||op0,,key,nm,into)
  end
  if part\=="" & w\=="WRITE" & w\=="UPDATE" then self~calc(n,"EVAL",part "=" into)
::method keyOf private                     /* the key of a file operation -> what factor 1 can hold */
  expose klists
  use arg n,key,w
  if key~left(1)\=="(" then do
    if key~left(5)~upper=="%KDS(" then do           /* the subfields of a data structure are the parts of the key (dev81) */
      if key~right(1)\==")" then call fault "BAD_OPERAND","%KDS of" w "has a bracket that nothing closes"
      a=self~parts(key~substr(6,key~length-6)); ds=a[1]~strip~upper; many=""; if a~items>1 then many=a[2]~strip
      if a~items>2 | ds=="" | ds~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$.")>0 then call fault "BAD_OPERAND",key,"%KDS(data structure) or %KDS(data structure : number of keys)."
      if a~items=2 then if \many~datatype("W") | many<1 then call fault "NOT_MODELLED",key,"Modelled: a number of keys that is a literal, 1 or more."
      klists=klists+1; id="KL#"klists; self~calc(n,"KLIST",,id); self~calc(n,"KFLDX","%KDS" ds many); return id
    end
    if key~left(1)=="*" then return key
    if \(key~length>14 | key~verify("+-/(","M")>0 & key~left(1)\=="'" & \key~datatype("N")) then return key
    key="("key")"                                /* an expression: a key of one part */
  end
  klists=klists+1; id="KL#"klists
  self~calc(n,"KLIST",,id)
  do f over self~parts(key~substr(2,key~length-2))
    f=f~strip; if f=="" then call fault "BAD_OPERAND","the key list of" w "has an empty part:" key
    if f~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$.")>0 | f~left(1)~datatype("W") | f~length>14 then self~calc(n,"KFLDX",f)      /* a literal or an expression */
    else self~calc(n,"KFLD",,,,self~name(f,"a key field"))
  end
  return id
::method parts private                     /* the parts between colons, outside of brackets and apostrophes */
  use arg t
  a=.array~new; quote=.false; depth=0; from=1
  do i=1 to t~length
    ch=t~subchar(i); if ch=="'" then quote=\quote; if quote then iterate
    if ch=="(" then depth=depth+1; if ch==")" then depth=depth-1
    if ch==":" & depth=0 then do; a~append(t~substr(from,i-from)); from=i+1; end
  end
  a~append(t~substr(from)); return a
/* NAME(A : B) for a prototype with EXTPGM: CALL 'PROGRAM' with one PARM for each.  A parameter with CONST takes any expression: its
 * value goes into a field of the type that the prototype gives, and that field is handed over.  Without CONST the program can change
 * what it gets, so a field stands there. */
::method callProgram private
  expose programs temps
  use arg n,nm,rest
  p=programs[nm]; t=rest~strip; if t~left(1)=="(" then do; if t~right(1)\==")" then call fault "BAD_OPERAND","the call of" nm "has a bracket that nothing closes"; t=t~substr(2,t~length-2); end
  args=.array~new; depth=0; quote=.false; w=""
  do c over t~makearray("")
    if c=="'" then quote=\quote
    if \quote then do; if c=="(" then depth=depth+1; if c==")" then depth=depth-1; if c==":" & depth=0 then do; args~append(w~strip); w=""; iterate; end; end
    w=w||c
  end
  if w~strip\=="" | args~items>0 then args~append(w~strip)
  types=.array~new; asked=.array~new; least=p[2]~items; k=0                 /* OPTIONS(*NOPASS): the call can leave such a parameter out, and every one behind it (dev82) */
  do ty over p[2]
    k=k+1; u=self~upper(ty); at=u~pos("OPTIONS")
    if at>0 then do
      close=u~pos(")",at); o=""; if close>0 then o=u~substr(at,close-at+1)~space(0)
      opts=.set~new; do w over o~substr(9,max(0,o~length-9))~makearray(":"); if wordpos(w,"*NOPASS *OMIT *VARSIZE *TRIM *RIGHTADJ")=0 then call fault "NOT_MODELLED","the parameter" k "of the prototype" nm":" ty,"Modelled for a program: OPTIONS with *NOPASS, *OMIT, *VARSIZE, *TRIM and *RIGHTADJ."; opts~put(w); end
      ty=(ty~left(at-1) ty~substr(close+1))~strip; if opts~hasIndex("*NOPASS") then least=min(least,k-1)
    end
    else opts=.set~new; asked~append(opts)
    if \opts~hasIndex("*NOPASS") & least<p[2]~items then call fault "BAD_OPERAND","the parameter" k "of" nm "stands behind one with OPTIONS(*NOPASS), and has it not","IBM: every parameter behind one with OPTIONS(*NOPASS) has OPTIONS(*NOPASS) too."
    types~append(ty)
  end
  if args~items>p[2]~items | args~items<least then call fault "BAD_OPERAND",nm "is called with" args~items "parameter(s), and its prototype has" p[2]~items
  names=.array~new; back=.array~new
  do k=1 to args~items
    a=args[k]; ty=types[k]; opts=asked[k]; if self~upper(a)=="*OMIT" then call fault "NOT_MODELLED","*OMIT for the parameter" k "of the program" nm; u=self~upper(ty); const=(wordpos("CONST",u)>0)
    if wordpos("VALUE",u)>0 then call fault "NOT_MODELLED","the parameter" k "of the prototype" nm":" ty,"IBM: a program gets its parameters by reference, so VALUE is for procedures."
    if const then do
      if opts~hasIndex("*TRIM") then a="%TRIM("a")"
      if opts~hasIndex("*VARSIZE") then do      /* an expression goes into a field of the length in the prototype: whether it fits is looked at while the program runs, when the lengths do not say it */
        v=self~upper(ty)~word(1); parse var v v "(" len ")"; if wordpos(v,"CHAR VARCHAR")=0 | \len~datatype("W") then call fault "NOT_MODELLED","the parameter" k "of the prototype" nm":" ty,"Modelled with *VARSIZE and CONST: CHAR(n)."
        self~calc(n,"VARSIZECHK",self~upper(a)":"len)
      end
      temps=temps+1; f="PR#"temps; self~field(n,f,"S",ty~subword(1,wordpos("CONST",u)-1) ty~subword(wordpos("CONST",u)+1)); self~calc(n,word("EVAL EVALR",1+opts~hasIndex("*RIGHTADJ")),f "=" a); names~append(f)
    end
    else if a~pos("(")>1 & a~right(1)==")" & a~left(1)\=="%" then do      /* an element: a field of the type in the prototype goes to the program and comes back */
      if opts~hasIndex("*VARSIZE") then call fault "NOT_MODELLED","the element" a "for the parameter" k "of" nm "with *VARSIZE"
      temps=temps+1; f="PR#"temps; self~field(n,f,"S",ty); self~calc(n,"EVAL",f "=" a); names~append(f); back~append(a "=" f)
    end
    else do
      if a=="" | a~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_#@$.")>0 then call fault "BAD_OPERAND","the parameter" k "of" nm "is '"a"', and the prototype has no CONST for it","Without CONST the called program can change what it gets, so a field stands there. With CONST in the prototype an expression can."
      names~append(self~name(a,"a parameter"))
    end
  end
  if p[1]~left(1)=="=" then self~calc(n,"CALL",,,p[1]~substr(2)); else self~calc(n,"CALL",,,"'"p[1]"'"); do f over names; self~calc(n,"PARM",,,,f); end; do t over back; self~calc(n,"EVAL",self~upper(t)); end
::method operand private                   /* one name, as a result field can hold it */
  use arg t,op
  if t=="" | t~words>1 then call fault "NOT_MODELLED",op t,op "of one field, array or data structure is modelled."
  return self~name(t,"a field")
::method display private                   /* DSPLY expression [message queue [answer]] */
  use arg n,rest
  if rest=="" then call fault "BAD_OPERAND","DSPLY needs something to show"
  quote=.false; depth=0; cut=0
  do i=1 to rest~length
    c=rest~subchar(i)
    if c=="'" then quote=\quote
    if quote then iterate
    if c=="(" then depth=depth+1; if c==")" then depth=depth-1
    if c==" " & depth=0 then do
      /* a blank ends the operand, unless an operator stands before or behind it */
      before=rest~left(i)~strip~right(1); after=rest~substr(i)~strip~left(1)
      if pos(before,"+-*/<>=:")=0 & pos(after,"+-*/<>=")=0 then do; cut=i; leave; end
    end
  end
  tail=""; if cut>0 then tail=rest~substr(cut)~strip; if tail\=="" then do      /* a message queue, and a field for the answer */
    q=self~upper(tail~word(1)); if q\=="''" & q\=="*EXT" & q\=="'*EXT'" & q\=="'QSYSOPR'" then call fault "NOT_MODELLED","DSPLY to" tail~word(1); rest=rest~left(cut)~strip; if tail~words=2 then do; self~calc(n,"DSPLYX","|"self~upper(tail~word(2))"|"self~upper(rest)); return; end; if tail~words>2 then call fault "BAD_OPERAND","DSPLY goes on with" tail
  end
  self~calc(n,"DSPLYX",self~upper(rest~strip))
/* a field, subfield or parameter: NAME TYPE(...) keywords -> a definition specification */
::method field private
  use arg n,nm,dt,rest
  rest=rest~strip; u=self~upper(rest); if u~words>1 & u~word(2)~left(1)=="(" & u~word(1)~pos("(")=0 then do; rest=rest~word(1)||rest~subword(2); u=self~upper(rest); end; ty=u~word(1); kw=""; len=""; dec=""; code=" "
  p=ty~pos("("); args=""
  if p>0 then do
    /* the type and what stands in its brackets; keywords follow behind the closing bracket */
    q=self~closing(u,u~pos("(")); args=u~substr(u~pos("(")+1,q-u~pos("(")-1)~space(0); kw=self~upper(rest)~strip~substr(q+1)~strip; ty=ty~left(p-1)
  end
  else kw=u~subword(2)
  parts=self~parts(args); a1=""; a2=""; if parts~items>0 then a1=parts[1]~strip; if parts~items>1 then a2=parts[2]~strip
  if wordpos(ty,"DIM INZ POS OVERLAY ASCEND DESCEND CONST VALUE OPTIONS STATIC EXTFLD SAMEPOS")>0 then do     /* LIKE or LIKEDS can stand behind other keywords */
    if u~pos("LIKE(")=0 & u~pos("LIKEDS(")=0 & u~pos("EXTFLD")=0 then call fault "BAD_OPERAND",nm "has no type"
    self~emit(n,("     D"nm~left(15)"  "dt~left(2)copies(" ",18)u)~strip("T")); return
  end
  if wordpos(ty,"*STATUS *PROC *ROUTINE *PARMS *FILE *OPCODE *RECORD")>0 then do; self~emit(n,"     D"nm~left(15)"    "ty); return; end
  select
    when ty=="CHAR" then do; code="A"; len=a1; end
    when ty=="VARCHAR" then do; code="A"; len=a1; kw="VARYING"||copies("("a2")",a2\=="") kw; end
    when ty=="INT" then do; code="I"; len=a1; dec=0; end
    when ty=="UNS" then do; code="U"; len=a1; dec=0; end
    when ty=="PACKED" then do; code="P"; len=a1; dec=word(a2 0,1); end
    when ty=="ZONED" then do; code="S"; len=a1; dec=word(a2 0,1); end
    when ty=="BINDEC" then do; code="B"; len=a1; dec=word(a2 0,1); end
    when ty=="IND" then do; code="N"; len=1; end
    when ty=="DATE" then do; code="D"; if args\=="" then kw="DATFMT("args")" kw; end
    when ty=="TIME" then code="T"
    when ty=="TIMESTAMP" then code="Z"
    when ty=="POINTER" then code="*"
    when ty=="FLOAT" then do; code="F"; len=a1; end
    when ty=="UCS2" then do; code="C"; len=a1; end
    when ty=="VARUCS2" then do; code="C"; len=a1; kw="VARYING" kw; end
    when ty=="GRAPH" | ty=="VARGRAPH" | ty=="OBJECT" then call fault "NOT_MODELLED","the type" ty "of" nm
    when ty=="LIKE" then kw="LIKE("args")" kw
    when ty=="LIKEDS" & dt=="" then do; code=" "; len=""; dec=""; kw="LIKEDS("args")" kw; end      /* a subfield that is a structure itself */
    when ty=="LIKEDS" then do; code=" "; len=""; dec=""; kw="LIKEDS("args")" kw; end
    when ty=="LIKEREC" then call fault "NOT_MODELLED",ty "for" nm
    when ty=="" & dt=="" then do; code=" "; len=""; dec=""; kw="LIKE("nm")" kw; end      /* a subfield without a type is a field of a file, and has the type of that one */
    when ty=="" then call fault "BAD_OPERAND",nm "has no type"
    otherwise call fault "BAD_OPERAND","'"ty"' is no type for" nm,"CHAR(n), INT(n), PACKED(d:p), ZONED(d:p), BINDEC(d:p), IND, LIKE(name)."
  end
  if wordpos(code,"A I U P S B F")>0 then do      /* a length that is a named constant, %SIZE, %LEN or %ELEM: its value is known when the definitions are read */
    if \len~datatype("W") then do; if len=="" then call fault "BAD_OPERAND",nm "has no length"; kw="XLENX("len")" kw; len="1"; end; if dec\=="" & \dec~datatype("W") then do; kw="XDECX("dec")" kw; dec="0"; end
  end
  self~emit(n,("     D"nm~left(15)"  "dt~left(2)copies(" ",7)len~right(7)code||dec~right(2)" "kw~strip)~strip("T"))
::method closing private                   /* the bracket that closes the one at p */
  use arg t,p
  depth=0; quote=.false
  do i=p to t~length
    c=t~subchar(i)
    if c=="'" then quote=\quote
    if quote then iterate
    if c=="(" then depth=depth+1
    if c==")" then do; depth=depth-1; if depth=0 then return i; end
  end
  call fault "BAD_OPERAND","a bracket is not closed in" t~left(40)
::routine takes                            /* a key of an operation on a file: 0 none, 1 needed, 2 can be */
  use arg w
  return word("0 0 0 0 1 0 0 1 1 1 2 0 0 1",wordpos(w,"EXFMT WRITE READ READC READE READP UPDATE CHAIN SETLL SETGT DELETE OPEN CLOSE READPE"))
::routine openLiteral                      /* does this text end inside of a literal, with + or - as its last character? */
  use arg t
  t=t~strip("T"); if t~right(1)\=="+" & t~right(1)\=="-" then return .false; q=0; do c over t~makearray(""); if c=="'" then q=1-q; end; return q=1
::routine oneOf private                    /* ARR -> ARR(I); DS(*).SUB -> DS(I).SUB */
  use arg t,i
  if t~pos("(*)")>0 then return t~changestr("(*)","("i")"); return t"("i")"
::routine wholeName private                /* DS(*).SUB -> DS */
  use arg t
  t=t~strip; k=t~pos("(*)"); if k>0 then return t~left(k-1); return t
