/* IbmRpgBind.cls - ILE RPG in several modules: what CRTPGM does with CRTRPGMOD's modules, done with the sources.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *
 * A module begins with   /* CRTRPGMOD: UTILS */   Its source has NOMAIN, and its procedures with EXPORT are for every program of the file
 * that has a prototype for them.  A module without NOMAIN has a main procedure: it is a program of the same name, as CRTPGM would make it.
 *
 * How it is done: the module becomes a program with a dispatcher in front of its procedures.  The dispatcher takes the number of a procedure,
 * the place of what it returns, and the parameters by reference.  In the source that calls, a procedure with the name of the prototype stands
 * behind everything; it hands its parameters over to that program.  Both are written in RPG, so the same translator makes them, with its checks.
 * A module is there once, as in a service program in one activation group: its static storage is shared by all who call it.
 *
 * IBM: the name of a procedure that is exported is in capitals, unless the procedure interface has EXTPROC; a prototype without EXTPROC asks for the
 * name in capitals too.  The names are compared as they are, with regard to capitals. */
::requires "AsmMachineCore.cls"
::options digits 45

::class RpgBinder public
::constant module_version "0.1-dev108"
::constant module_lastChanged "2027-01-02"
::attribute exports get                    /* the name of a procedure -> module, number */
::attribute modules get
::method init
  expose exports modules
  exports=.directory~new; modules=.directory~new
/* ---- a module of the file, before anything is translated ---- */
::method collect                           /* -> .true when it has no main procedure */
  expose exports modules line
  use arg lines,name,first
  line=first; signal on syntax name refused
  a=self~statements(lines); procs=self~procedures(a); nomain=.false
  do s over a; u=s[2]~upper; if s[1]=="F" & u~word(1)=="CTL-OPT" | s[1]=="H" then if (" "u" ")~translate(" ",";")~pos(" NOMAIN ")>0 then nomain=.true; end
  if \nomain then return .false
  list=.array~new
  do p over procs; if \p["EXPORT"] then iterate; line=first+p["LINE"]-1; n=p["NAME"]; if p["EXTPROC"]\=="" then n=p["EXTPROC"]; if n=="?" then n=p["WRITTEN"]
    if exports[n]\==.nil then call fault "LABEL_TWICE","the procedure" n "is exported by the module" exports[n][1] "and by the module" name
    list~append(p); exports[n]=.array~of(name,list~items,p)
  end
  modules[name]=list; return .true
refused: f=faultFrom(condition("O")); if f==.nil then raise propagate; if f~line==.nil then f~line=line; raise syntax 93.900 array(f)
/* ---- the source as its translator has it, /COPY done: lines, and for each one the line it counts as ---- */
::method bind
  expose exports modules line
  use arg lines,name,map,first
  line=first; out=lines~section(1); list=modules[name]; a=.nil; free=.false; if out~items>0 then free=(out[out~first]~string~strip~upper~left(6)=="**FREE")
  if list\==.nil then do; if list~items>0 then a=self~dispatcher(lines,list); end
  if a\==.nil then do; out=a[1]; k=a[2]; n=a[3]; do n; map~insert(map[k],k-1); end; end
  stubs=self~callers(out,name); if stubs~items=0 then return out
  end_=out~items; do k=1 to out~items; if k>1 & out[k]~string~left(2)=="**" then do; end_=k-1; leave; end; end
  do s over stubs; out~insert(s,end_); map~insert(map[end_],end_); end_=end_+1; end; return out
/* the parts of a source that matter here: kind (F free, or the letter of the specification), text, line */
::method statements private
  use arg lines
  a=.array~new; free=.false; if lines~items>0 then free=(lines[lines~first]~string~strip~upper~left(6)=="**FREE"); whole=free; n=0; text=""; from=0; block=.false; long=""
  do l over lines
    l=l~string; n=n+1; if n=1 & whole then iterate; if n>1 & l~left(2)=="**" then leave
    if l~left(1)=="01"x then do; free=.true; l=l~substr(2); end; else if l~left(1)=="02"x then do; free=.false; l=l~substr(2); end; else free=whole      /* a copy member of the other form */
    u=l~upper; isFree=(free | block | l~left(7)~strip=="" & l~substr(8)~strip\==""); d=u~substr(7)~strip; if free then d=u~strip
    if d~left(1)=="/" & d~left(2)\=="//" then do; if d~word(1)=="/FREE" then block=.true; if d~word(1)=="/END-FREE" then block=.false; iterate; end
    if \isFree then do; t=u~substr(6,1); if l~substr(7,1)=="*" | l~strip=="" then iterate; if (t=="D" | t=="P") & l~strip("T")~right(3)=="..." then do; long=long||l~substr(7)~strip~left(l~substr(7)~strip~length-3)~strip; iterate; end; if t==" " then iterate; a~append(.array~of(t,l,n,long)); long=""; iterate; end
    x=self~clean(l); if x=="" then iterate; if text=="" then from=n; text=(text x)~strip
    if text~right(1)==";" then do; a~append(.array~of("F",text~left(text~length-1)~strip,from,"")); text=""; end
  end
  return a
::method clean private                     /* without the comment */
  use arg l
  quote=.false; do i=1 to l~length; c=l~subchar(i); if c=="'" then quote=\quote; if \quote & l~substr(i,2)=="//" then return l~left(i-1)~strip; end; return l~strip
::method procedures private                /* each procedure: NAME EXPORT EXTPROC RETURNS PARAMETERS LINE */
  use arg a
  list=.array~new; p=.nil; i=0
  do while i<a~items
    i=i+1; s=a[i]; u=s[2]~upper
    if s[1]=="F" & u~word(1)=="DCL-PROC" then do; p=.directory~new; p["NAME"]=u~word(2); p["WRITTEN"]=s[2]~word(2); p["EXPORT"]=(" "u~subword(3)" ")~pos(" EXPORT ")>0 | u~subword(3)~space(0)~left(7)=="EXPORT("; p["EXTPROC"]=""; p["RETURNS"]=""; p["PARAMETERS"]=.array~new; p["LINE"]=s[3]; list~append(p); iterate; end
    if s[1]=="P" & u~substr(24,1)=="B" then do; p=.directory~new; p["NAME"]=s[4]~upper; p["WRITTEN"]=s[4]; if s[4]=="" then do; p["NAME"]=u~substr(7,15)~strip; p["WRITTEN"]=s[2]~substr(7,15)~strip; end; p["EXPORT"]=(" "u~substr(44,37)" ")~pos(" EXPORT ")>0; p["EXTPROC"]=""; p["RETURNS"]=""; p["PARAMETERS"]=.array~new; p["LINE"]=s[3]; list~append(p); iterate; end
    if p==.nil then iterate
    if s[1]=="F" & u~word(1)=="DCL-PI" | s[1]=="D" & u~substr(24,2)=="PI" then do; x=self~interface(a,i); p["RETURNS"]=x[2]; p["PARAMETERS"]=x[3]; p["EXTPROC"]=x[4]; i=x[5]; p=.nil; end
  end
  return list
::method interface private                 /* a prototype or an interface that begins at i -> name, type that it returns, parameters (text), EXTPROC, its last statement */
  expose line
  use arg a,i
  s=a[i]; given=.array~new; e=""; name=""
  if s[1]=="F" then do
    t=s[2]~subword(3); name=s[2]~word(2)~upper; u=t~upper; over=.false; do w over .array~of("END-PI","END-PR"); if (" "u)~right(7)==" "w then do; over=.true; t=t~left(t~length-6)~strip; end; end
    words=self~words(t); ret=""; do w over words; v=w~upper; if v~left(8)=="EXTPROC(" then do; e=self~procedureName(w,name); iterate; end; if v=="OPDESC" then iterate; if wordpos(v,"RTNPARM")>0 | v~left(8)=="OVERLOAD" | v~left(7)=="EXTPGM(" | v=="EXTPGM" | v~left(4)=="DIM(" | v~left(9)=="REQPROTO(" then do; if v~left(9)\=="REQPROTO(" then ret=ret "?"v; iterate; end; ret=ret w; end
    do while \over & i<a~items
      i=i+1; x=a[i]; v=x[2]~upper~word(1); if x[1]\=="F" then leave; if v=="END-PI" | v=="END-PR" then leave
      q=x[2]; if v=="DCL-PARM" then q=q~subword(2); given~append(self~parameter(self~words(q~subword(2))))
    end
    return .array~of(name,ret~strip,given,e,i)
  end
  name=s[4]~upper; if name=="" then name=s[2]~substr(7,15)~strip~upper
  t=self~columns(s[2]); more=s[2]~substr(44,37)~strip; params=.array~new
  do while i<a~items                          /* a line without a name and a type goes on with the keywords of the line before */
    x=a[i+1]; if x[1]\=="D" then leave; if x[2]~substr(24,2)~strip\=="" then leave; i=i+1; l=x[2]; w=l~substr(44,37)~strip
    if x[4]=="" & l~substr(7,15)~strip=="" & l~substr(26,18)~strip=="" then do; if params~items=0 then more=more w; else params[params~items]=params[params~items] w; iterate; end
    params~append(self~columns(l) w)
  end
  ret=""; do w over self~words(t more); v=w~upper; if v~left(8)=="EXTPROC(" then do; e=self~procedureName(w,name); iterate; end; if v=="OPDESC" then iterate; if wordpos(v,"RTNPARM EXTPGM")>0 | v~left(7)=="EXTPGM(" | v~left(4)=="DIM(" then do; ret=ret "?"v; iterate; end; ret=ret w; end
  do w over params; given~append(self~parameter(self~words(w))); end
  return .array~of(name,ret~strip,given,e,i)
::method procedureName private             /* EXTPROC('name') EXTPROC(*DCLCASE) EXTPROC(*CL:'name') */
  use arg w,name
  t=w~substr(9,w~length-9)~strip; if t~upper=="*DCLCASE" then return "?"; q=t~pos("'"); if q=0 then return "*"; return t~substr(q+1)~strip~strip("T","'")
::method words private                     /* words, with what stands in brackets in one piece */
  use arg t
  a=.array~new; x=""; depth=0; quote=.false; t=t~strip
  do i=1 to t~length
    c=t~subchar(i); if c=="'" then quote=\quote; if \quote then do; if c=="(" then do; depth=depth+1; if depth=1 & x=="" & a~items>0 then x=a~delete(a~last); end; if c==")" then depth=depth-1; end
    if c==" " & depth=0 & \quote then do; if x\=="" then a~append(x); x=""; end; else x=x||c
  end
  if x\=="" then a~append(x); return a
::method parameter private                 /* TYPE: the words of its type; CONST VALUE NOPASS OMIT, OPTIONS */
  use arg words
  p=.directory~new; t=""; p["MODE"]="R"; p["OPTIONS"]=""; p["NOPASS"]=.false; p["KIND"]="S"
  do w over words; v=w~upper~space(0)
    if v=="CONST" then p["MODE"]="C"; else if v=="VALUE" then p["MODE"]="V"; else if v~left(8)=="OPTIONS(" then do; p["OPTIONS"]=w; if v~pos("*NOPASS")>0 then p["NOPASS"]=.true; if v~pos("*OMIT")>0 then p["OMIT"]=1; end
    else do; if v~left(7)=="LIKEDS(" | v~left(8)=="LIKEREC(" then p["KIND"]="D"; if v=="POINTER" | v=="POINTER(*PROC)" then p["KIND"]="P"; t=t w; end
  end
  p["TYPE"]=t~strip; return p
::method columns private                   /* the type of a D specification as the free form writes it */
  expose line
  use arg l
  n=l~substr(33,7)~strip; ty=l~substr(40,1)~upper; q=l~substr(41,2)~strip; k=" "l~substr(44,37)~upper" "; if n=="" & ty==" " then return ""
  if ty==" " then ty=word("A P",1+(q\==""))
  select case ty
    when "A" then if k~pos(" VARYING ")>0 then return "VARCHAR("n")"; else return "CHAR("n")"
    when "P" then return "PACKED("n":"word(q 0,1)")"; when "S" then return "ZONED("n":"word(q 0,1)")"; when "B" then return "BINDEC("n":"word(q 0,1)")"
    when "I" then return "INT("n")"; when "U" then return "UNS("n")"; when "F" then return "FLOAT("n")"; when "N" then return "IND"; when "*" then return "POINTER"
    when "D" then return "DATE"; when "T" then return "TIME"; when "Z" then return "TIMESTAMP"
    otherwise call fault "NOT_MODELLED","the type" ty "in a prototype of another module"
  end
/* ---- what is written ---- */
::method checked private
  expose line
  use arg n,p
  if p["RETURNS"]~pos("?")>0 then call fault "NOT_MODELLED","the procedure" n "of a module with" p["RETURNS"]~substr(p["RETURNS"]~pos("?")+1)~word(1)
  k=0; m=0; do x over p["PARAMETERS"]; k=k+1; if x["OMIT"]==1 then m=m+1; if m>6 then call fault "NOT_MODELLED","the procedure" n "of a module with more than 6 parameters that have OPTIONS(*OMIT)"; if x["TYPE"]=="" then call fault "BAD_OPERAND","parameter" k "of" n "has no type"; end
::method typeWords private                 /* VARYING is in VARCHAR already; a date stays as it is */
  use arg t
  if t~upper~left(8)=="VARCHAR(" then do; o=""; do w over self~words(t); if w~upper\=="VARYING" then o=o w; end; return o~strip; end; return t
::method declared private                  /* a field for a type: DCL-S or DCL-DS, and a pointer inside of a structure */
  use arg name,p,tail=""
  if tail=="static" & p["KIND"]\=="S" then tail=""; t=self~typeWords(p["TYPE"]); if p["KIND"]=="P" then return .array~of("dcl-ds" name "qualified" tail";","p" t";","end-ds;"); if p["KIND"]=="D" then return .array~of("dcl-ds" name t tail";"); return .array~of("dcl-s" name t tail";")
::method returned private
  use arg p
  if p["RETURNS"]=="" then return .nil; x=self~parameter(self~words(p["RETURNS"])); return x
::method dispatcher private                /* -> the lines, where the new ones stand, how many */
  expose line
  use arg lines,list
  o=.array~new; most=0; do p over list; self~checked(p["NAME"],p); most=max(most,p["PARAMETERS"]~items); end
  o~append("dcl-pi *n;"); o~append("@$OP int(10);"); do k=0 to most; o~append("@$A"k "char(1) options(*nopass);"); end; o~append("end-pi;"); do k=0 to most; o~append("dcl-s @$Q"k "pointer;"); end
  n=0; calls=.array~new
  do p over list
    n=n+1; r=self~returned(p); if r\==.nil then o~appendAll(self~declared("@$R"n,r,"based(@$Q0)")); k=0; least=p["PARAMETERS"]~items; args=.array~new
    do x over p["PARAMETERS"]; k=k+1; if x["NOPASS"] then least=min(least,k-1); o~appendAll(self~declared("@$P"n"_"k,x,"based(@$Q"k")")); t="@$P"n"_"k; if x["KIND"]=="P" then t=t".P"; args~append(t); end
    do m=least to args~items; free=.array~new; do k=1 to m; if p["PARAMETERS"][k]["OMIT"]==1 then free~append(k); end      /* *OMIT: the number of the procedure and 1000 for the first parameter that can be omitted, 2000 for the second, 4000 ... */
     do mix=0 to 2**free~items-1; given=args~section(1,m); do j=1 to free~items; if mix%2**(j-1)//2=1 then given[free[j]]="*OMIT"; end
      t=p["NAME"]"("given~toString("L"," : ")")"; if r\==.nil then do; to="@$R"n; if r["KIND"]=="P" then to=to".P"; t=to "=" t; end; calls~append("when @$OP =" n+1000*mix "and %parms =" m+2";"); calls~append(t";")
     end
    end
  end
  do k=0 to most; o~append("if %parms >" k+1";"); o~append("@$Q"k "= %addr(@$A"k");"); o~append("endif;"); end
  o~append("select;"); o~appendAll(calls); o~append("endsl;"); o~append("return;")
  out=.array~new; at=0; k=0
  do l over lines
    k=k+1; l=l~string; u=l~upper; if at=0 then if u~strip~word(1)=="DCL-PROC" | u~substr(6,1)=="P" & l~substr(7,1)\=="*" & u~strip~left(3)\=="DCL" & lines[lines~first]~string~strip~upper~left(6)\=="**FREE" then do; at=k; do x over o; do while x~length>72; c=x~lastPos(" ",72); if c<2 then leave; out~append("       "||x~left(c)); x=copies(" ",2)||x~substr(c)~strip; end; out~append("       "||x); end; end
    if at=0 then if (" "u~translate(" ",";"))~pos(" NOMAIN")>0 then do; q=u~pos("NOMAIN"); l=l~overlay(copies(" ",6),q); end
    out~append(l)
  end
  return .array~of(out,at,o~items)
::method callers private                   /* a procedure for each prototype of a procedure that a module exports */
  expose exports line
  use arg lines,name
  a=self~statements(lines); own=.set~new; do p over self~procedures(a); own~put(p["NAME"]); end; o=.array~new; seen=.set~new; i=0
  do while i<a~items
    i=i+1; s=a[i]; u=s[2]~upper; if \(s[1]=="F" & u~word(1)=="DCL-PR" | s[1]=="D" & u~substr(24,2)=="PR") then iterate
    line=line~copy; x=self~interface(a,i); i=x[5]; n=x[1]; e=x[4]; if e=="" then e=n; if e=="?" then do; e=s[2]~word(2); if s[1]=="D" then e=s[2]~substr(7,15)~strip; if s[4]\=="" then e=s[4]; end
    if own~hasIndex(n) | seen~hasIndex(n) | x[2]~pos("?EXTPGM")>0 then iterate; g=exports[e]; if g==.nil then iterate
    if g[1]==name then iterate; seen~put(n)
    p=.directory~new; p["RETURNS"]=x[2]; p["PARAMETERS"]=x[3]; self~checked(n,p); r=self~returned(p); theirs=g[3]
    if theirs["PARAMETERS"]~items\=x[3]~items | (theirs["RETURNS"]=="")\=(r==.nil) then call fault "BAD_OPERAND","the prototype" n "has" x[3]~items "parameter(s), and the procedure" e "of the module" g[1] "has" theirs["PARAMETERS"]~items||word(" ,_one_returning_a_value",1+((theirs["RETURNS"]=="")\=(r==.nil)))~translate(" ","_"),"The prototype and the procedure interface say the same."
    k=0; do y over x[3]; k=k+1; z=theirs["PARAMETERS"][k]; if (y["OMIT"]==1)\=(z["OMIT"]==1) then call fault "BAD_OPERAND","parameter" k "has OPTIONS(*OMIT) in the prototype" n "or in the procedure" e", and not in both"; if (y["MODE"]=="V")\=(z["MODE"]=="V") then call fault "BAD_OPERAND","parameter" k "of the prototype" n "and of the procedure" e "are not passed in the same way: one has VALUE"; self~alike(y["TYPE"],z["TYPE"],"parameter" k "of the prototype" n,e); end
    if r\==.nil then self~alike(x[2],theirs["RETURNS"],"what the prototype" n "returns",e)
    t="dcl-pi *n"; if r\==.nil then t=t self~typeWords(x[2]); o~append("dcl-proc" n";"); o~append(t";"); k=0; least=x[3]~items
    do y over x[3]; k=k+1; if y["NOPASS"] then least=min(least,k-1); o~append("@$"k self~typeWords(y["TYPE"]) word("- CONST VALUE",1+wordpos(y["MODE"],"C V"))~strip("B","-") y["OPTIONS"]";"); end; o~append("end-pi;")
    o~append("dcl-pr @$C"seen~items "extpgm('"g[1]"');"); o~append("*n int(10);"); if r==.nil then o~append("*n char(1);"); else o~append("*n" self~passed(r)";")
    do y over x[3]; t=self~passed(y); if y["NOPASS"] then t=t "options(*nopass)"; o~append("*n" t";"); end; o~append("end-pr;")
    o~append("dcl-s @$O int(10);"); if r==.nil then o~append("dcl-s @$R char(1) static;"); else o~appendAll(self~declared("@$R",r,"static")); k=0; args=.array~new; before=.array~new; after=.array~new
    do y over x[3]; k=k+1; t="@$L"k; o~appendAll(self~declared(t,y,"static")); q=t; if y["KIND"]=="P" then q=q".P"; before~append(.array~of(k,q "= @$"k";")); if y["MODE"]=="R" then after~append(.array~of(k,"@$"k "=" q";")); args~append(t); end      /* copies: what a procedure has for itself cannot all be passed to a program */
    o~append("@$O =" g[2]";"); j=1000; do b over before; o~append("if %parms >=" b[1]";"); if x[3][b[1]]["OMIT"]==1 then do; o~append("if %omitted(@$"||b[1]");"); o~append("@$O +=" j";"); o~append("else;"); j=2*j; end; o~append(b[2]); if x[3][b[1]]["OMIT"]==1 then o~append("endif;"); o~append("endif;"); end
    if least<x[3]~items then o~append("select;")
    do m=x[3]~items to least by -1; if least<x[3]~items then o~append("when %parms =" m";"); t="@$C"seen~items"(@$O : @$R"; if m>0 then t=t ":" args~section(1,m)~toString("L"," : "); o~append(t");"); end
    if least<x[3]~items then o~append("endsl;")
    do b over after; o~append("if %parms >=" b[1]";"); if x[3][b[1]]["OMIT"]==1 then o~append("if not %omitted(@$"||b[1]");"); o~append(b[2]); if x[3][b[1]]["OMIT"]==1 then o~append("endif;"); o~append("endif;"); end
    if r\==.nil then do; t="@$R"; if r["KIND"]=="P" then t=t".P"; o~append("return" t";"); end; o~append("end-proc;")
  end
  do k=1 to o~items; o[k]="       "o[k]; end; return o
::method alike private                     /* two numbers of different kinds: IBM's binder does not see it, and the program works with wrong values; here it is an error */
  use arg a,b,what,e
  x=self~plainType(a); y=self~plainType(b); if x=="" | y=="" then return
  if x\==y then call fault "BAD_OPERAND",what "is" x", and in the procedure" e "it is" y,"The machine would go on with a wrong value."
::method plainType private
  use arg t
  t=self~words(t); if t~items=0 then return ""; w=t[1]~upper~space(0); parse var w k "("; if wordpos(k,"INT UNS PACKED ZONED FLOAT BINDEC")=0 then return ""; return w~changestr(":0)",")")
::method passed private                    /* the type of a parameter of the program */
  use arg p
  if p["KIND"]=="P" then return "char(16)"; return self~typeWords(p["TYPE"])
