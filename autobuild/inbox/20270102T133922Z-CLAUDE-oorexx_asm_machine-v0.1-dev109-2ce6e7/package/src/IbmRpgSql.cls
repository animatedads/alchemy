/* Embedded SQL in ILE RPG: what stands between EXEC SQL and its end is read here, and it is run here too.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The door to the database has the shape of the one of the PL/I interpreter (PlSql.cls), so one host
 * serves both.  IBM's precompiler makes declarations and calls of a statement.  Here it stays one operation, SQLX, with the number of the statement.
 * There is no database in this package.  The host gives one:   machine~environment~sqlHost = object
 *   answer = object~sql(text, values, info)
 *   text    the statement with ? for each host variable, without INTO
 *   values  an array with the values as text; .nil is NULL
 *   info    a directory: VERB, LITERAL (the text with the values written in), TYPES, LINE, CURSOR, and for WHERE CURRENT OF the POSITION and the ROW of the cursor
 *   answer  a directory: CODE (the SQLCODE), ROWS (an array of arrays of text or .nil), and if there is a reason STATE, MESSAGE, COUNT, WARN; or .nil, no answer */
::requires "AsmMachineCore.cls"
::class RpgSqlSource public
::constant module_version "0.1-dev109"
::constant module_lastChanged "2027-01-02"
::attribute statements get
::attribute cursors get                    /* NAME -> its DECLARE CURSOR */
::attribute map get                        /* the line of the source for each line, when lines were put in, or .nil */
::method init
  expose statements cursors map handlers alone
  statements=.array~new; cursors=.directory~new; map=.nil; handlers=.directory~new; alone=.false
/* Every EXEC SQL becomes one line with SQLX, or none when it says something to the precompiler only.  -> the lines */
::method lift
  expose statements cursors map handlers alone line
  use arg lines,first,copyMap
  hit=.false; do l over lines; if l~upper~pos("EXEC SQL")>0 then do; hit=.true; leave; end; end; if \hit then return lines
  source=(lines[lines~first]~strip~upper~left(6)=="**FREE"); out=.array~new; k=0; n=lines~items; at=0; busy=.false
  do while k<n
    k=k+1; l=lines[k]~string; line=first+k-1; if copyMap\==.nil then line=copyMap[k]; mark=""; whole=source; if l~left(1)=="01"x then do; mark="01"x; whole=.true; l=l~substr(2); end; else if l~left(1)=="02"x then do; mark="02"x; whole=.false; l=l~substr(2); end
    if l~left(2)=="**" & l~strip~upper~left(6)\=="**FREE" then do; do j=k to n; out~append(lines[j]); end; leave; end
    u=l~strip~upper~space; fixed=(\whole & l~substr(7,1)=="/" & l~substr(8)~space~upper~left(8)=="EXEC SQL")
    if at=0 & \busy then do      /* the SQLCA stands behind what the control specification and the files say */
      w=u~word(1)~translate(" ",";")~strip; c=l~substr(6,1)~upper
      if whole | l~left(7)="" then do; if wordpos(w,"CTL-OPT DCL-F DCL-C")>0 then busy=(l~pos(";")=0); else if u=="/FREE" then at=out~items+1; else if u\=="" & u~left(2)\=="//" & u~left(6)\=="**FREE" & w~left(1)\=="/" & w\=="DCL-F" & w\=="DCL-C" then at=out~items+1; end
      else if l\="" & l~substr(7,1)\=="*" & pos(c,"HF")=0 & \(l~substr(7,1)=="/" & \fixed) then at=out~items+1
    end
    else if busy then busy=(l~pos(";")=0)
    if fixed then do                                /* C/EXEC SQL, C+, C/END-EXEC: place 80 of a line is followed by place 9 of the next */
      t=l~left(80); t=t~substr(t~upper~pos("SQL")+3); out~append(mark); start=line; done=.false
      do while k<n
        k=k+1; l=lines[k]~string; if l~left(1)=="01"x | l~left(1)=="02"x then l=l~substr(2); out~append(""); c=l~substr(7,1)
        if c=="/" & l~substr(8)~strip~upper~left(8)=="END-EXEC" then do; done=.true; leave; end
        if c=="*" | l="" then iterate; if c\=="+" then do; line=start; call fault "BAD_DIRECTIVE","the statement EXEC SQL has no /END-EXEC"; end
        t=self~uncommented(t)||l~left(80)~substr(9)
      end
      if \done then do; line=start; call fault "BAD_DIRECTIVE","the statement EXEC SQL has no /END-EXEC"; end
      p=self~read(self~uncommented(t),start); if p\==.nil then out[out~items]=mark"     C                   SQLX      '"p"'"; iterate
    end
    if (whole | l~left(7)="") & u~left(8)=="EXEC SQL" then do
      if \whole then l=copies(" ",7)l~substr(8,73); t=l~substr(l~upper~pos("SQL")+3); start=line; top=out~items+1; out~append(mark); held=""
      do forever
        t=self~uncommented(held||t); e=self~ends(t); if e>0 then leave; if k>=n then do; line=start; call fault "BAD_DIRECTIVE","the statement EXEC SQL has no semicolon"; end
        k=k+1; l=lines[k]~string; if l~left(1)=="01"x | l~left(1)=="02"x then l=l~substr(2); if \whole then l=copies(" ",7)l~substr(8,73); out~append("")
        if e<0 then do; t=t~strip("T"); if t~right(1)=="+" then do; held=t~left(t~length-1); t=l~strip("L"); end; else if t~right(1)=="-" then do; held=t~left(t~length-1); t=l; end; else do; held=t; t=l; end; end; else do; held=t" "; t=l; end
      end
      if t~substr(e+1)\="" then do; line=start; call fault "BAD_DIRECTIVE","something stands behind the semicolon of EXEC SQL:" t~substr(e+1)~strip; end
      p=self~read(t~left(e-1),start); if p\==.nil then if whole then out[top]=mark"sqlx" p";"; else out[top]=mark||copies(" ",7)"sqlx" p";"; iterate
    end
    out~append(mark||l)
  end
  if at=0 then at=1; old=copyMap; if old==.nil then do; old=.array~new; do j=1 to out~items; old~append(first+j-1); end; end
  new=.array~new; map=.array~new; m=""; if source then m="02"x
  do j=1 to out~items
    if j=at then do c over self~area(alone); new~append(m||c); map~append(old[j]); end
    new~append(out[j]); map~append(old[j])
  end
  return new
/* IBM, Embedded SQL programming, "Defining the SQL communication area in ILE RPG applications that use SQL" */
::method area private
  use arg alone
  a=.array~new; if alone then do; a~append("     DSQLCODE          S             10I 0 INZ"); a~append("     DSQLSTATE         S              5A   INZ"); return a; end
  a~append("     DSQLCA            DS                  INZ")
  do x over .array~of("SQLCAID 8A X","SQLAID 8A SQLCAID","SQLCABC 10I","SQLABC 9B SQLCABC","SQLCODE 10I","SQLCOD 9B SQLCODE","SQLERRML 5I","SQLERL 4B SQLERRML","SQLERRMC 70A","SQLERM 70A SQLERRMC","SQLERRP 8A","SQLERP 8A SQLERRP","SQLERR 24A","SQLER1 9B SQLERR","SQLER2 9B SQLERR:*NEXT","SQLER3 9B SQLERR:*NEXT","SQLER4 9B SQLERR:*NEXT","SQLER5 9B SQLERR:*NEXT","SQLER6 9B SQLERR:*NEXT","SQLERRD 10I DIM(6)_OVERLAY(SQLERR)","SQLWRN 11A","SQLWN0 1A SQLWRN","SQLWN1 1A SQLWRN:*NEXT","SQLWN2 1A SQLWRN:*NEXT","SQLWN3 1A SQLWRN:*NEXT","SQLWN4 1A SQLWRN:*NEXT","SQLWN5 1A SQLWRN:*NEXT","SQLWN6 1A SQLWRN:*NEXT","SQLWN7 1A SQLWRN:*NEXT","SQLWN8 1A SQLWRN:*NEXT","SQLWN9 1A SQLWRN:*NEXT","SQLWNA 1A SQLWRN:*NEXT","SQLWARN 1A DIM(11)_OVERLAY(SQLWRN)","SQLSTATE 5A","SQLSTT 5A SQLSTATE")
    parse var x nm len over; t=len~right(1); len=len~left(len~length-1); k=""; if over=="X" then k="INZ(X'0000000000000000')"; else if over~left(3)=="DIM" then k=over~translate(" ","_"); else if over\=="" then k="OVERLAY("over")"
    a~append("     D "nm~left(20)"   "||len~right(9)||t||word("-- -0",1+(t\=="A"))~translate(" ","-")" "k)
  end
  return a
::method uncommented private               /* without what stands behind -- and between the signs of a comment */
  use arg t
  o=""; q=""; i=1; n=t~length
  do while i<=n
    c=t~subchar(i); if q\=="" then do; if c==q then q=""; o=o||c; i=i+1; iterate; end
    if c=="'" | c=='"' then do; q=c; o=o||c; i=i+1; iterate; end
    if t~substr(i,2)=="--" | t~substr(i,2)=="//" then leave
    if t~substr(i,2)=="/*" then do; e=t~pos("*/",i+2); if e=0 then return o||t~substr(i); o=o" "; i=e+2; iterate; end
    o=o||c; i=i+1
  end
  return o
::method ends private                      /* the place of the semicolon; 0: there is none; -1: none, and a string is open */
  use arg t
  q=""; do i=1 to t~length; c=t~subchar(i); if q\=="" then do; if c==q then q=""; end; else if c=="'" | c=='"' then q=c; else if c==";" then return i; end
  return word("0 -1",1+(q\==""))
/* ---- one statement -> its number, or .nil when nothing of it is left for the run ---- */
::method read private
  expose statements cursors handlers line alone
  use arg t,at
  line=at; t=t~translate(" ",xrange("00"x,"1F"x))~strip; if t=="" then call fault "BAD_DIRECTIVE","EXEC SQL without a statement"
  s=self~marked(t); u=s["UPPER"]~space; w=u~word(1); s["LINE"]=line; s["VERB"]=w; s["CURSOR"]=""; s["OPTION"]=""; s["OUT"]=0; s["ROWS"]=""
  select
    when w=="INCLUDE" then do; if u~word(2)=="SQLCA" | u~word(2)=="SQLDA" then do; if u~word(2)=="SQLDA" then call fault "NOT_MODELLED","EXEC SQL INCLUDE SQLDA"; return .nil; end; call fault "NOT_MODELLED","EXEC SQL INCLUDE" u~word(2),"/COPY or /INCLUDE brings a member of source."; end
    when u~subword(1,3)=="BEGIN DECLARE SECTION" | u~subword(1,3)=="END DECLARE SECTION" then return .nil
    when u~subword(1,2)=="SET OPTION" then do; z=u~space(0); if z~pos("SQLCA=*NO")>0 then alone=.true; return .nil; end      /* the other options are about how IBM's precompiler works */
    when w=="WHENEVER" then do
      k=3; what=u~word(2); if what=="NOT" then do; what="NOT FOUND"; k=4; end; if wordpos(what~word(1),"SQLERROR SQLWARNING NOT")=0 then call fault "BAD_OPERAND","WHENEVER" u~subword(2)
      v=u~subword(k); if v=="CONTINUE" then do; handlers~remove(what); return .nil; end
      parse var v a b; if a=="GO" then do; a="GOTO"; b=b~subword(2); end; if a=="DO" then do; if b~word(1)=="EXSR" then b=b~subword(2); a="EXSR"; end; b=b~strip~strip("L",":"); if (a\=="GOTO" & a\=="EXSR") | b~words\=1 then call fault "BAD_OPERAND","WHENEVER" what v,"IBM: CONTINUE, GOTO label, or DO EXSR subroutine."
      if s["HOSTS"]~items>0 then b=s["HOSTS"][1][1]~upper; handlers[what]=a b; return .nil
    end
    when w=="DECLARE" then do
      c=u~word(2)~strip("B",'"'); z=s["UPPER"]; f=self~find(z," FOR "); if u~pos(" CURSOR")=0 | f=0 then do; if u~subword(3,3)=="GLOBAL TEMPORARY TABLE" | u~subword(2,3)=="GLOBAL TEMPORARY TABLE" then nop; else if wordpos("STATEMENT",u)>0 | wordpos("TABLE",u)>0 then return .nil; else call fault "NOT_MODELLED","EXEC SQL DECLARE" u~subword(2); end
      else do
        if cursors[c]\==.nil then call fault "LABEL_TWICE","the cursor" c "is declared twice"; head=z~left(f)~space; b=s["TEXT"]~substr(f+5)~strip; s["TEXT"]=b; s["NAME"]=c; s["HOLD"]=(head~pos(" WITH HOLD")>0 & head~pos(" WITHOUT HOLD")=0); s["SCROLL"]=(head~pos(" SCROLL")>0 & head~pos(" NO SCROLL")=0); s["DYNAMIC"]=""
        if b~words=1 then do; s["DYNAMIC"]=b~upper; s["TEXT"]=""; end; cursors[c]=s; return .nil
      end
    end
    when w=="OPEN" then do; s["CURSOR"]=u~word(2)~strip("B",'"'); z=u~word(3); if z\=="" & z\=="USING" then call fault "NOT_MODELLED","EXEC SQL" u~translate("?","01"x); if z=="USING" & u~word(4)=="DESCRIPTOR" then call fault "NOT_MODELLED","OPEN with USING DESCRIPTOR"; s["TEXT"]=""; end
    when w=="CLOSE" then do; s["CURSOR"]=u~word(2)~strip("B",'"'); s["TEXT"]=""; end
    when w=="FETCH" then do
      parse value u~subword(2) with b "INTO" o; b=b~strip; rows=""; if b~right(5)==" ROWS" then do; p=b~lastPos(" FOR "); rows=b~substr(p+5)~word(1); b=b~left(p)~strip; end
      if wordpos(b~word(1),"NEXT PRIOR FIRST LAST BEFORE AFTER CURRENT RELATIVE")>0 & b~words>1 then do; s["OPTION"]=b~word(1); b=b~subword(2); if s["OPTION"]=="RELATIVE" then do; s["RELATIVE"]=b~word(1); b=b~subword(2); end; end; else s["OPTION"]="NEXT"
      if b~word(1)=="FROM" then b=b~subword(2); if b~words\=1 then call fault "BAD_OPERAND","EXEC SQL FETCH" b; s["CURSOR"]=b~strip("B",'"'); s["TEXT"]=""; s["ROWS"]=rows
      if o~strip=="" & wordpos(s["OPTION"],"BEFORE AFTER")=0 then call fault "BAD_OPERAND","FETCH" s["CURSOR"] "without INTO"; if o~word(1)=="DESCRIPTOR" | o~pos("USING")>0 then call fault "NOT_MODELLED","FETCH with a descriptor"; if o~verify(", "||"01"x)>0 then call fault "BAD_OPERAND","FETCH INTO" o~translate("?","01"x)
      s["OUT"]=o~length-o~changestr("01"x,"")~length
    end
    when w=="SELECT" | w=="VALUES" | w=="WITH" then do
      z=s["UPPER"]; i=self~find(z," INTO "); if i=0 then call fault "NOT_MODELLED","EXEC SQL" w "without INTO","A result goes to a cursor, or with INTO to host variables."
      e=0; if w\=="VALUES" then e=self~find(z," FROM ",i+5); if e=0 then e=z~length+1; o=z~substr(i+5,e-i-5); if o~verify(", "||"01"x)>0 then call fault "BAD_OPERAND","INTO" o~translate("?","01"x)
      self~outputs(s,i,e); s["VERB"]=word("SELECT VALUES",1+(w=="VALUES"))
    end
    when w=="PREPARE" then do; s["OPTION"]=u~word(2); if u~word(3)\=="FROM" | s["HOSTS"]~items>1 then call fault "NOT_MODELLED","EXEC SQL" u~translate("?","01"x); s["TEXT"]=s["TEXT"]~substr(self~find(s["UPPER"]," FROM ")+6)~strip; end
    when w=="EXECUTE" then do; s["OPTION"]=u~word(2); if s["OPTION"]=="IMMEDIATE" then s["TEXT"]=s["TEXT"]~subword(3)~strip; else do; if u~words>2 & u~word(3)\=="USING" | u~word(4)=="DESCRIPTOR" then call fault "NOT_MODELLED","EXEC SQL" u~translate("?","01"x); s["TEXT"]=""; end; end
    when w=="DESCRIBE" | w=="CALL" | w=="ALLOCATE" | w=="DEALLOCATE" | w=="CONNECT" | w=="DISCONNECT" | w=="RELEASE" | w=="BEGIN" | w=="ASSOCIATE" | w=="SIGNAL" | w=="FREE" | w=="HOLD" then call fault "NOT_MODELLED","EXEC SQL" w,"Modelled: SELECT INTO, VALUES INTO, SET, cursors, INSERT, UPDATE, DELETE, MERGE, PREPARE, EXECUTE, COMMIT, ROLLBACK, GET DIAGNOSTICS, WHENEVER, and CREATE, DROP, ALTER and DECLARE GLOBAL TEMPORARY TABLE as they stand."
    when w=="SET" then if s["TEXT"]~subword(2)~strip~left(1)=="01"x | s["TEXT"]~subword(2)~strip~left(1)=="(" then do      /* SET :a = value, or (:a, :b) = (value, value): VALUES INTO */
      z=s["TEXT"]; q=self~find(z,"="); if q=0 then call fault "BAD_OPERAND","EXEC SQL SET"; o=z~left(q-1)~subword(2)~translate("  ","()"); if o~verify(", "||"01"x)>0 then call fault "BAD_OPERAND","EXEC SQL SET" z~translate("?","01"x)
      if self~find(z~substr(q+1),"01"x)=.nil then nop; s["OUT"]=o~length-o~changestr("01"x,"")~length; if s["OUT"]=1 & self~comma(z~substr(q+1)) then call fault "NOT_MODELLED","EXEC SQL SET with more than one assignment"; s["TEXT"]="VALUES" z~substr(q+1)~strip; s["VERB"]="VALUES"
      a=s["HOSTS"]; b=a~section(s["OUT"]+1); b~appendAll(a~section(1,s["OUT"])); s["HOSTS"]=b
    end
    when w=="GET" then do
      z=u~subword(2)~strip; if z~word(1)=="CURRENT" then z=z~subword(2); if z~word(1)\=="DIAGNOSTICS" then call fault "NOT_MODELLED","EXEC SQL GET" z~word(1); z=z~subword(2); if z~word(1)=="CONDITION" | z~word(1)=="EXCEPTION" then do; if z~word(2)\=="1" then call fault "NOT_MODELLED","GET DIAGNOSTICS for the condition" z~word(2)~translate("?","01"x); z=z~subword(3); end
      list=""; do x over z~makearray(","); parse var x a "=" b; a=a~strip; b=b~strip; if a\=="01"x | wordpos(b,"ROW_COUNT MESSAGE_TEXT MESSAGE_LENGTH RETURNED_SQLSTATE DB2_RETURNED_SQLCODE DB2_MESSAGE_ID DB2_LAST_ROW DB2_ROW_LENGTH NUMBER")=0 | b=="DB2_MESSAGE_ID" then call fault "NOT_MODELLED","GET DIAGNOSTICS" x~strip~translate("?","01"x); list=list b; end
      s["OPTION"]=list~strip; s["TEXT"]=""; s["OUT"]=list~words; s["VERB"]="DIAGNOSTICS"
    end
    when w=="COMMIT" | w=="ROLLBACK" then s["OPTION"]=word("- HOLD",1+(wordpos("HOLD",u)>0))
    when w=="INSERT" & s["UPPER"]~space~pos(" ROWS VALUES")>0 then do      /* INSERT INTO t n ROWS VALUES(:structures): the same INSERT for each of them */
      t=s["TEXT"]~space; p=t~upper~pos(" ROWS VALUES"); c=t~left(p)~strip; rows=c~word(c~words); z=t~substr(p+12)~space(0)
      if z\==("("||"01"x")") | (rows\==("01"x) & \rows~datatype("W")) then call fault "NOT_MODELLED","EXEC SQL INSERT with" rows~translate("?","01"x) "ROWS VALUES" z~translate("?","01"x); s["ROWS"]=rows; s["TEXT"]=c~subword(1,c~words-1) "VALUES("||"01"x")"
    end
    otherwise nop
  end
  if w=="UPDATE" | w=="DELETE" then do; p=u~pos(" WHERE CURRENT OF "); if p>0 then s["CURSOR"]=u~substr(p+18)~word(1)~strip("B",'"'); end
  s["HANDLERS"]=.directory~new; do h over handlers~allIndexes; s["HANDLERS"][h]=handlers[h]; end
  statements~append(s); return statements~items
::method comma private
  use arg t
  d=0; q=""; do i=1 to t~length; c=t~subchar(i); if q\=="" then do; if c==q then q=""; iterate; end; if c=="'" | c=='"' then q=c; if c=="(" then d=d+1; if c==")" then d=d-1; if c=="," & d=0 then return .true; end; return .false
::method find private                      /* something outside of brackets and strings -> its place, or 0.  The text has its strings blanked */
  use arg z,what,from=1
  d=0; do i=1 to z~length; c=z~subchar(i); if c=="(" then d=d+1; if c==")" then d=d-1; if i>=from & d=0 then if z~substr(i,what~length)==what then return i; end; return 0
::method outputs private                   /* the host variables between i and e go to the end of the list, and out of the text */
  use arg s,i,e
  z=s["TEXT"]; before=z~left(i); mid=z~substr(i+1,e-i-1); m1=before~length-before~changestr("01"x,"")~length; m2=mid~length-mid~changestr("01"x,"")~length; a=s["HOSTS"]
  b=a~section(1,m1); if m1=0 then b=.array~new; c=a~section(m1+1,m2); if a~items>m1+m2 then b~appendAll(a~section(m1+m2+1)); b~appendAll(c); s["HOSTS"]=b; s["OUT"]=m2; s["TEXT"]=(before" "z~substr(e))~strip
/* TEXT has X'01' for each host variable, UPPER is the same in capitals with its strings blanked, HOSTS has (name, name of the indicator or "") */
::method marked private
  expose line
  use arg t
  o=""; h=.array~new; i=1; n=t~length; z=""; id="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_#@$."
  do while i<=n
    c=t~subchar(i)
    if c=="'" | c=='"' then do; e=t~pos(c,i+1); if e=0 then call fault "BAD_DIRECTIVE","a string of EXEC SQL has no end"; x=t~substr(i,e-i+1); o=o||x; if c=="'" then z=z||"'"copies("_",x~length-2)"'"; else z=z||x~upper; i=e+1; iterate; end
    if c==":" & t~substr(i+1)~strip("L")~left(1)~verify(id)=0 & t~substr(i+1)~strip("L")\=="" then do
      do while t~subchar(i+1)==" "; i=i+1; end; e=t~verify(id,"N",i+1); if e=0 then e=n+1; nm=t~substr(i+1,e-i-1)~strip("T","."); i=i+1+nm~length
      if t~substr(i,1)=="(" then call fault "NOT_MODELLED","the host variable :"nm"(...) of EXEC SQL","IBM: an element of an array is no host variable."
      j=t~verify(" ","N",i); last=.false; if h~items>0 then if h[h~items][3] & z~strip("T")~right(1)=="01"x & h[h~items][2]=="" then last=.true
      if last then h[h~items][2]=nm; else do; h~append(.array~of(nm,"",.true)); o=o||"01"x; z=z||"01"x; end; iterate
    end
    if t~substr(i,10)~upper=="INDICATOR " & z~strip("T")~right(1)=="01"x then do; i=i+10; iterate; end
    o=o||c; z=z||c~upper; i=i+1
  end
  d=.directory~new; d["TEXT"]=o; d["UPPER"]=z; d["HOSTS"]=h; return d
