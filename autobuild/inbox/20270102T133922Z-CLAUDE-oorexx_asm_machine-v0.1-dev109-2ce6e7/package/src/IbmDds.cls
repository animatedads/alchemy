/* IbmDds.cls - data description specifications of a physical file, as CRTPF reads them, and of a display file, as CRTDSPF reads them.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * The columns are IBM's: A in 6, R or K in 17, the name from 19, the length to 34, the type in 35, decimals in 36 and 37, keywords from 45.
 * The physical file goes by IBM i 7.2, Programming: DDS for physical and logical files (positional entries, pages 4 to 30). */
::requires "IbmMi.cls"
::requires "AsmMachineCore.cls"

::class DdsFile public inherit DdsReferring
::constant module_version "0.1-dev109"
::constant module_lastChanged "2027-01-02"
::attribute name
::attribute format
::attribute fields
::attribute keys
::attribute down                           /* for each key field: does it go down (DESCEND)? */
::attribute unique
::attribute length
::attribute nulls                          /* how many fields can be null (ALWNULL): that many bytes, 0 or 1, stand behind each record */
::method init
  expose name format fields keys unique length down nulls
  use arg name,lines,first=1,members=.nil
  ref="";  self~over=.nil; self~joined=.false; self~defaults=.false; self~pairs=.array~new; self~chosen=.array~new; self~dynamic=.false; self~origin=.directory~new; self~listed=.false; nulls=0; down=.array~new; format=""; fields=.array~new; keys=.array~new; unique=.false; length=0; n=first-1; signal on syntax name refused
  if name~length>10 then call fault "BAD_OPERAND","'"name"' is no name of a file: 10 characters are the most"
  /* First the lines become entries.  A line with nothing in columns 19 to 44 holds keywords only: they belong to what stands before it,
   * or to the file when nothing does.  A + or a - at the end of the keywords says that they go on in the next line. */
  entries=.array~new; more=""
  do l over lines
    n=n+1; if l~substr(7,1)=="*" | l~substr(7)="" then iterate            /* a comment; a line with nothing behind column 6 is one too */
    if l~pos("09"x)>0 then call fault "BAD_DIRECTIVE","there is a tabulator in this line","DDS goes by columns; only blanks fill them."
    if l~length>80 then call fault "BAD_DIRECTIVE","this line has" l~length "characters; a record of the source has 80"
    if pos(l~substr(6,1)~upper,"A ")=0 then call fault "BAD_DIRECTIVE","'"l~substr(6,1)"' in column 6; a line of DDS has A there, or nothing"
    if l~substr(7,1)\==" " then call fault "BAD_DIRECTIVE","'"l~substr(7,1)"' in column 7; only * stands there, for a comment"
    kw=l~substr(45,36)~strip; bare=(l~substr(17,1)==" " & l~substr(19,26)="")
    if more\=="" then do
      if \bare then call fault "BAD_DIRECTIVE","the keywords of the line before go on, and this line begins something new","A + or a - at the end of the keywords says that they go on."
      e=entries[entries~items]; if more=="-" then e["KW"]=e["KW"]||l~substr(45,36)~strip("T"); else e["KW"]=e["KW"]||kw
    end
    else if bare then do
      if kw=="" then iterate                                                  /* columns 8 to 16 and 18 can hold a comment */
      if entries~items=0 then do; e=.directory~new; e["LINE"]=n; e["TEXT"]=l; e["KW"]=""; e["T"]="F"; entries~append(e); end
      e=entries[entries~items]; e["KW"]=(e["KW"] kw)~strip
    end
    else do; e=.directory~new; e["LINE"]=n; e["TEXT"]=l; e["KW"]=kw; e["T"]=l~substr(17,1)~upper; entries~append(e); end
    more=""; if pos(e["KW"]~right(1),"+-")>0 & e["KW"]\=="" then do; more=e["KW"]~right(1); e["KW"]=e["KW"]~left(e["KW"]~length-1); end
  end
  if more\=="" then call fault "BAD_DIRECTIVE","the keywords of the last line go on, and nothing follows"
  do e over entries
    n=e["LINE"]; l=e["TEXT"]; t=e["T"]; kws=self~keywordList(e["KW"]); nm=l~substr(19,10)~strip~upper
    if t\=="F" then do
      if nm\=="" & l~substr(19,1)==" " then call fault "BAD_OPERAND","the name" nm "does not begin in column 19","IBM: names must begin in position 19."
      if nm\=="*NONE" then if nm~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@#$_")>0 | pos(nm~left(1),"0123456789_")>0 then call fault "BAD_OPERAND","'"nm"' is no name"
    end
    select
      when t=="F" then do w over kws
        if w[1]=="REF" then do; ref=w[2]; iterate; end
        if w[1]=="FIFO" & w[2]=="" then iterate      /* equal keys come in the order in which they were written: what this machine does anyway */
        if w[1]=="DYNSLT" & w[2]=="" then do; self~dynamic=.true; iterate; end
        if w[1]=="JDFTVAL" & w[2]=="" then do; self~defaults=.true; iterate; end
        if w[1]\=="UNIQUE" then call fault "NOT_MODELLED","the keyword" w[1] "of the file","Modelled: UNIQUE, REF, FIFO, and DYNSLT of a logical file. LIFO, FCFO and ALTSEQ are not."
        if w[2]\=="" then call fault "BAD_OPERAND","UNIQUE("w[2]")","IBM: this keyword has no parameters."
        unique=.true
      end
      when t=="R" then do
        if format\=="" then call fault "NOT_MODELLED","a second record format; a physical file has one"; if nm=="" then call fault "BAD_OPERAND","the record format has no name"
        if l~substr(29,9)\="" then call fault "BAD_OPERAND","the record format" nm "has an entry in columns 29 to 37; those are for fields"
        do w over kws
          if w[1]=="UNIQUE" then call fault "BAD_DIRECTIVE","UNIQUE is a keyword of the file; it stands before the record format"
          if w[1]=="PFILE" then do; u=w[2]~strip~upper; if u~words\=1 then call fault "NOT_MODELLED","PFILE("w[2]")","Modelled: one physical file."; if u~pos("/")>0 then parse var u . "/" u; m=.nil; if members\==.nil then m=members[u]; if m==.nil then call fault "UNDEFINED_LABEL","the physical file" u "of" name "is not here","Put its DDS into this source file, after /* CRTPF:" u "*/, before the logical file."; if \m~isA(.DdsFile) then call fault "BAD_OPERAND",u "is no physical file"; if m~over\==.nil then call fault "BAD_OPERAND",u "is a logical file","IBM: PFILE names physical files."; self~over=m; iterate; end
          if w[1]=="JFILE" then do; self~over=.DdsJoined~new(self~physical(w[2],name,members)); self~joined=.true; iterate; end
          if w[1]\=="TEXT" then call fault "NOT_MODELLED","the keyword" w[1] "of a record format","Modelled: TEXT, PFILE of a logical file with one format over one physical file, and JFILE over two. FORMAT is not."
        end
        format=nm
      end
      when t=="J" & self~joined then do            /* how two files are joined */
        if fields~items>0 then call fault "BAD_DIRECTIVE","a line with J in column 17 stands behind a field","IBM: it stands before the first field."; if nm\=="" then call fault "BAD_OPERAND","the name" nm "in a line with J in column 17"
        do w over kws
          if w[1]=="JOIN" then do; u=w[2]~upper; if u~words\=2 then call fault "BAD_OPERAND","JOIN("w[2]")"; if self~over~sideOf(u~word(1))\=1 | self~over~sideOf(u~word(2))\=2 then call fault "BAD_OPERAND","JOIN("w[2]")","IBM: from a file to one that stands behind it in JFILE."; end
          else if w[1]=="JFLD" then do
            u=w[2]~upper; if u~words\=2 then call fault "BAD_OPERAND","JFLD("w[2]")","Two fields: one of the first file, and one of the second."; a=self~over~field(u~word(1),1); b=self~over~field(u~word(2),2)
            if a==.nil then call fault "UNDEFINED_LABEL","JFLD:" u~word(1) "is not in the first file"; if b==.nil then call fault "UNDEFINED_LABEL","JFLD:" u~word(2) "is not in the second file"
            if a~type\==b~type | a~digits\=b~digits | a~decimals\=b~decimals | a~dt\==b~dt then call fault "BAD_OPERAND","JFLD: the fields" u~word(1) "and" u~word(2) "are not alike","IBM: the join fields have the same attributes."; if a~nul>0 | b~nul>0 | a~varying | b~varying then call fault "NOT_MODELLED","JFLD with VARLEN or ALWNULL"; self~pairs~append(.array~of(a,b))
          end
          else call fault "NOT_MODELLED","the keyword" w[1] "of a join","Modelled: JOIN and JFLD. JDUPSEQ is not: records of the second file that fit the same one of the first come in the order in which they were written."
        end
      end
      when t=="K" then do
        if format=="" then call fault "BAD_DIRECTIVE","the key field" nm "stands before the record format"
        if self~over\==.nil then do; if self~chosen~items>0 then call fault "BAD_DIRECTIVE","the key field" nm "stands behind S or O"; self~borrow(name); end
        if nm=="*NONE" then call fault "NOT_MODELLED","*NONE as a key field","IBM uses it in logical files with more than one record format."
        f=.nil; do x over fields; if x~name==nm then f=x; end; if f==.nil then call fault "UNDEFINED_LABEL","the key field" nm "is no field of the record"
        if f~nul>0 | f~varying | f~wide then call fault "NOT_MODELLED","the key field" nm "with" word("VARLEN UCS-2 ALWNULL",1+f~wide+2*(f~nul>0)),"Where a null value stands in the order of the keys is not modelled, nor is a key of varying length."
        goesDown=.false
        do w over kws
          select
            when w[1]=="DESCEND" then do; if w[2]\=="" then call fault "BAD_OPERAND","DESCEND("w[2]")","IBM: this keyword has no parameters."; goesDown=.true; end
            when w[1]=="SIGNED" & f~type\=="A" then nop          /* what this file does with a number anyway: IBM's default too */
            when w[1]=="SIGNED" then call fault "BAD_OPERAND","SIGNED for the key field" nm", which is no number","IBM: SIGNED is for a numeric key field."
            when w[1]=="UNSIGNED" & f~type=="A" then nop         /* characters and hexadecimal: bytes as they are */
            when wordpos(w[1],"UNSIGNED ABSVAL DIGIT ZONE")>0 then call fault "NOT_MODELLED","the keyword" w[1] "of the key field" nm,"Modelled: DESCEND; numbers by their value with the sign (SIGNED), characters by their bytes (UNSIGNED)."
            otherwise call fault "BAD_OPERAND","the keyword" w[1] "of the key field" nm,"IBM's keywords of a key field: ABSVAL DESCEND DIGIT SIGNED UNSIGNED ZONE."
          end
        end
        if self~joined then if self~over~fieldsOf(1)~hasItem(self~origin[nm])=.false then call fault "BAD_OPERAND","the key field" nm "is not from the first file of the join","IBM: the key fields come from the primary file."
        keys~append(f); down~append(goesDown)
      end
      when self~over\==.nil & (t=="S" | t=="O" | t==" " & self~chosen~items>0) then do      /* select and omit; a blank in column 17 is a further condition of the one before */
        self~borrow(name); if l~substr(29,16)\="" then call fault "BAD_DIRECTIVE","the select or omit field" nm "has an entry in columns 29 to 44"
        if kws~items\=1 then call fault "BAD_OPERAND","the select or omit field" nm "needs one of COMP, CMP, RANGE, VALUES and ALL"
        if kws[1][1]=="ALL" then do; if nm\=="" | t==" " then call fault "BAD_OPERAND","ALL stands with S or O and without a field"; self~chosen~append(.array~of(t,"")); iterate; end
        if self~chosen~items>0 then if self~chosen[self~chosen~items][2]=="" then call fault "BAD_DIRECTIVE","a condition stands behind ALL","IBM: ALL is the last one."
        t2=self~condition(nm,kws[1]); if t==" " then self~chosen[self~chosen~items][2]=self~chosen[self~chosen~items][2]"&"t2; else self~chosen~append(.array~of(t,t2))
      end
      when t==" " & self~over\==.nil then do               /* a field of a logical file: one of the physical file, perhaps under a new name */
        if keys~items>0 then call fault "BAD_DIRECTIVE","the field" nm "stands behind a key field"; if nm=="" then call fault "BAD_OPERAND","a field without a name; the name begins in column 19"
        if l~substr(29,9)\="" | pos(l~substr(38,1)~upper,word("_B _IN",1+self~joined)~translate(" ","_"))=0 then call fault "NOT_MODELLED","the field" nm "of a logical file with another length, type or usage than in the physical file"
        old=nm; side=0; do w over kws; if w[1]=="RENAME" then old=w[2]~strip~upper; else if w[1]=="JREF" & self~joined then do; side=self~over~sideOf(w[2]~strip~upper); if side=0 then call fault "BAD_OPERAND","JREF("w[2]") names no file of JFILE"; end; else if wordpos(w[1],"TEXT COLHDG ALIAS EDTCDE EDTWRD")=0 then call fault "NOT_MODELLED","the keyword" w[1] "of the field" nm "of a logical file","Modelled: RENAME; TEXT COLHDG ALIAS EDTCDE EDTWRD are without effect on the record."; end
        b=.nil; if self~joined then do; b=self~over~field(old,side); if side=0 & self~over~field(old,1)\==.nil & self~over~field(old,2)\==.nil then call fault "BAD_OPERAND","the field" old "is in both files","IBM: JREF says from which one it comes."; end; else do x over self~over~fields; if x~name==old then b=x; end; if b==.nil then call fault "UNDEFINED_LABEL","the field" old "is not in the physical file" self~over~name
        do x over fields; if x~name==nm then call fault "LABEL_TWICE","there are two fields" nm; end; if b~nul>0 then call fault "NOT_MODELLED","the field" nm "with ALWNULL in a logical file with a list of fields"
        if l~substr(38,1)~upper=="N" then iterate e      /* neither input nor output: it is not in the record */
        f=b~copy; f~name=nm; f~from=length+1; f~edits=b~edits~copy; self~origin[nm]=b; self~listed=.true; fields~append(f); length=length+f~bytes
      end
      when t==" " then do
        if format=="" then call fault "BAD_DIRECTIVE","the field" nm "stands before the record format","A line with R in column 17 names it."
        if keys~items>0 then call fault "BAD_DIRECTIVE","the field" nm "stands behind a key field","The fields of the record come first, then the key fields."
        if nm=="" then call fault "BAD_OPERAND","a field without a name; the name begins in column 19"
        c=l~substr(29,1)~upper; if c=="R" then do; x=self~referred(l,kws,nm,ref,members,fields,"P"); l=x[1]; kws=x[2]; c=" "; end; if c\==" " then call fault "BAD_OPERAND","'"c"' in column 29; R stands there, or nothing","A name has 10 characters at the most, from column 19."
        do w over kws
          if w[1]=="UNIQUE" then call fault "BAD_DIRECTIVE","UNIQUE is a keyword of the file; it stands before the record format"
          if wordpos(w[1],"TEXT COLHDG ALIAS EDTCDE EDTWRD CHECK CHKMSGID CMP COMP RANGE VALUES REFSHIFT ALWNULL VARLEN DATFMT TIMFMT CCSID REFFLD DLTEDT DLTCHK")=0 then call fault "NOT_MODELLED","the keyword" w[1] "of a field","Modelled, and without effect on the record: TEXT COLHDG ALIAS EDTCDE EDTWRD CHECK CHKMSGID CMP COMP RANGE VALUES REFSHIFT."
        end
        do x over fields; if x~name==nm then call fault "LABEL_TWICE","there are two fields" nm; end
        d=l~substr(30,5); q=l~substr(36,2)~strip; y=l~substr(35,1)~upper; u=l~substr(38,1)~upper
        if y==" " then y=word("A P",1+(q\==""))
        if pos(y,"F5JEO")>0 then call fault "NOT_MODELLED","the data type" y "of" nm,"Modelled: A, H, S, P, B, L, T, Z, and G for UCS-2."; if pos(y,"AHSPBLTZG")=0 then call fault "BAD_OPERAND","'"y"' in column 35 is no data type","IBM: P S B F A H L T Z 5, and J E O G."
        words=.directory~new; do w over kws; words[w[1]]=w[2]; end; dt=""; varying=(words["VARLEN"]\==.nil)
        if pos(y,"LTZ")>0 then do                   /* a date, a time, a timestamp: characters in the form *ISO.  IBM: no length is given for them */
          if d\="" | q\=="" then call fault "BAD_OPERAND",nm "has a length, and a date, a time or a timestamp takes none"; k=pos(y,"LTZ"); dt=word("D T S",k); d=word("   10    8   26",k)~right(5); y="A"
          do w over .array~of("DATFMT","TIMFMT"); if words[w]\==.nil then do; if w\==word("DATFMT TIMFMT -",k) then call fault "BAD_OPERAND",w "for" nm; if words[w]~strip~upper\=="*ISO" then call fault "NOT_MODELLED",w"("words[w]") of" nm "in a file","Modelled: *ISO, which IBM takes when nothing is given."; end; end
        end
        else if words["DATFMT"]\==.nil | words["TIMFMT"]\==.nil then call fault "BAD_OPERAND","DATFMT or TIMFMT for" nm", which is no date and no time"
        wide=(y=="G"); code=""; if words["CCSID"]\==.nil then code=words["CCSID"]~strip~word(1); if wide then do; if wordpos(code,"13488 1200")=0 then call fault "NOT_MODELLED","the graphic field" nm "with CCSID("code")","Modelled: G with CCSID(13488) or CCSID(1200), which is UCS-2."; y="A"; end; else if code\=="" then if code\==37 | y\=="A" then call fault "NOT_MODELLED","the keyword CCSID("code") of the field" nm
        if varying then do; if y\=="A" | dt\=="" then call fault "BAD_OPERAND","VARLEN for" nm", which is no characters"; end
        if words["ALWNULL"]\==.nil then if words["ALWNULL"]\=="" then call fault "BAD_OPERAND","ALWNULL("words["ALWNULL"]")","IBM: this keyword has no parameters."
        if d="" then call fault "BAD_OPERAND","the field" nm "has no length","Columns 30 to 34."
        if d~right(1)==" " then call fault "BAD_OPERAND","the length of" nm "does not end in column 34","IBM: the length must be right-aligned; leading zeros are optional."
        d=d~strip; if pos(d~left(1),"+-")>0 then call fault "BAD_OPERAND","the length" d "of" nm "is a change, and" nm "refers to no other field","+n and -n are for a field with R in column 29."
        if d~verify("0123456789")>0 then call fault "BAD_OPERAND","the length of" nm "is '"d"'"; if q\=="" & q~verify("0123456789")>0 then call fault "BAD_OPERAND","the decimal positions of" nm "are '"q"'"
        if u\==" " & u\=="B" then call fault "BAD_OPERAND","'"u"' in column 38 for" nm,"IBM: in a physical file B stands there, or nothing; a field is for input and output."
        hex=(y=="H"); if hex then y="A"
        if y=="A" then do; if q\=="" then call fault "BAD_OPERAND",nm "is" word("characters hexadecimal",1+hex) "and has decimal positions"; if wide & d~datatype("W") then d=2*d; if d<1 | d>32766 then call fault "BAD_OPERAND","the length of" nm "is" d,"IBM: 1 through 32 766."; q=0; end
        else do
          if q=="" then q=0; top=word("63 63 18",pos(y,"SPB")); here=word("31 31 9",pos(y,"SPB"))
          if d<1 | d>top then call fault "BAD_OPERAND",nm "has" d~trunc "digits","IBM:" word("zoned packed binary",pos(y,"SPB")) "has 1 through" top "digits."
          if q>d then call fault "BAD_OPERAND",nm "has" d~trunc "digits and" q~trunc "decimal positions"
          if y=="B" & q>0 & d>9 then call fault "BAD_OPERAND","the binary field" nm "has" d~trunc "digits and decimal positions","IBM: with more than 9 digits the decimal positions of a binary field must be 0."
          if d>here then call fault "NOT_MODELLED",nm "with" d~trunc "digits","Modelled:" here "digits for this type. IBM allows" top"."
          if y=="B" & q>0 then call fault "NOT_MODELLED","the binary field" nm "with decimal positions"
        end
        f=.DdsField~new; f~name=nm; f~type=y; f~hex=hex; f~digits=d~trunc; f~decimals=q~trunc; f~from=length+1; f~dt=dt; f~varying=varying; f~wide=wide; do w over kws; if w[1]=="EDTCDE" | w[1]=="EDTWRD" then f~edits~append(w); end; if words["VARLEN"]\==.nil then f~allocated=words["VARLEN"]; if words["ALWNULL"]\==.nil then do; nulls=nulls+1; f~nul=nulls; end; if words["ALIAS"]\==.nil then f~alias=words["ALIAS"]~strip~upper; fields~append(f); length=length+f~bytes
        if length>32766 then call fault "BAD_OPERAND","the record is" length "bytes long with" nm,"IBM: 32 766 bytes are the most."
      end
      when pos(t,"JSO")>0 then call fault "NOT_MODELLED","'"t"' in column 17: a logical file","Modelled: a logical file over one physical file, which PFILE of its record format names. Joins are not."
      otherwise call fault "BAD_DIRECTIVE","'"t"' in column 17 of DDS","In a physical file: R for the record format, K for a key field, nothing for a field."
    end
  end
  n=first; if self~over\==.nil then do; self~borrow(name); if self~chosen~items>0 & keys~items=0 & \self~dynamic then call fault "BAD_DIRECTIVE",name "has select or omit fields, no key field and no DYNSLT","IBM: one of both is needed."; end
  if self~joined then do; if self~pairs~items=0 then call fault "NO_CODE","the join" name "has no JFLD"; if unique then call fault "BAD_OPERAND","UNIQUE for the join" name; end
  if format=="" | fields~items=0 then call fault "NO_CODE","the DDS of" name "describes no record"
  if unique & keys~items=0 then call fault "BAD_DIRECTIVE","the file" name "is UNIQUE and has no key"
  return
refused:
  f=faultFrom(condition("O")); if f~line=0 then do; f~line=n; k=n-first+1; if k>0 & k<=lines~items then f~source=lines[k]~strip; end
  /* the columns of the line, as IBM's editor heads them for a physical file, and the line under them */
  k=f~line-first+1; if k>0 & k<=lines~items & f~hint~pos("T.Name+")=0 then f~hint=(f~hint "The columns of this line:")~strip||"0A"x"     A..........T.Name++++++RLen++TDpB......Functions++++++++++++++++++++++++++++"||"0A"x||lines[k]~strip("T")
  raise syntax 93.900 array(f)
::method marker                            /* the line that tells the machine of the file: library/name, record length, keys as place.bytes.type, unique or not */
  expose name fields keys unique length down nulls
  t=""; j=0; do k over keys; j=j+1; at=k~from; if self~over\==.nil then at=self~origin[k~name]~from; t=t","at"."k~bytes"."k~type||copies("D",down[j]); end; if t=="" then t=",-"
  more=""; if self~over\==.nil then do      /* a logical file: the physical one, which records it has, and where the fields of its record stand there */
    sel=""; do x over self~chosen; sel=sel";"||x[1]||x[2]; end; map="-"; if self~listed then do; map=""; do x over fields; b=self~origin[x~name]; map=map","||b~from"."||b~bytes; end; do b over self~over~fields; hit=.false; do x over fields; if self~origin[x~name]==b then hit=.true; end; if \hit then map=map",~"||b~from"."||b~bytes"."||b~type; end; map=map~substr(2); end
    more="QGPL/"self~over~name word("-" sel~substr(2),1+(sel\=="")) map" "; if self~joined then more=more||self~over~linked(self~pairs,self~defaults)" "
  end
  return "/* MIFILE: QGPL/"name length+nulls t~substr(2) word("N U",1+unique) more||"*/"
::attribute over                           /* the physical file of a logical file, or .nil */
::attribute joined get                     /* JFILE: a logical file over two files, for reading only */
::attribute joined set private
::attribute defaults private               /* JDFTVAL: a record of the first file without one of the second is there too */
::attribute pairs private                  /* JFLD */
::method physical private                  /* the files of JFILE */
  use arg t,name,members
  a=.array~new; if t~words\=2 then call fault "NOT_MODELLED","JFILE("t")","Modelled: two physical files."
  do u over t~upper~makearray(" "); if u~pos("/")>0 then parse var u . "/" u; m=.nil; if members\==.nil then m=members[u]; if m==.nil then call fault "UNDEFINED_LABEL","the physical file" u "of" name "is not here","Put its DDS into this source file, after /* CRTPF:" u "*/, before the logical file."; if \m~isA(.DdsFile) then call fault "BAD_OPERAND",u "is no physical file"; if m~over\==.nil then call fault "BAD_OPERAND",u "is a logical file","IBM: JFILE names physical files."; a~append(m); end
  return a
::attribute chosen private                 /* select and omit: S or O, and the conditions */
::attribute dynamic private                /* DYNSLT */
::attribute listed private                 /* the logical file has a list of fields */
::attribute origin private                 /* name of a field -> the field of the physical file */
::method borrow private                    /* a logical file without a list of fields has the record of the physical file */
  expose fields length nulls format
  use arg name
  if fields~items>0 then return; if self~joined then call fault "NO_CODE","the join" name "has no fields","IBM: a join logical file names each field."; if format\==self~over~format then call fault "BAD_OPERAND","the format" format "of" name "has no fields, and the format of" self~over~name "is" self~over~format,"IBM: without fields the name must be the one of the format of the physical file."
  do b over self~over~fields; fields~append(b); self~origin[b~name]=b; end; length=self~over~length; nulls=self~over~nulls
::method condition private                 /* COMP(EQ 'A'), RANGE(1 5), VALUES('A' 'B') -> place.bytes.type.operation.values, for the machine */
  expose fields
  use arg nm,w
  b=self~origin[nm]; if b==.nil then do x over self~origin~allItems; if x~name==nm then b=x; end; if b==.nil then call fault "UNDEFINED_LABEL","the select or omit field" nm "is not in the record"
  if b~nul>0 | b~varying | b~wide then call fault "NOT_MODELLED","the select or omit field" nm "with VARLEN, ALWNULL or UCS-2"; v=self~literals(w[2]); kind=w[1]; op=kind
  if kind=="COMP" | kind=="CMP" then do; if v~items\=2 then call fault "BAD_OPERAND",kind"("w[2]")"; op=v[1]~upper; if wordpos(op,"EQ NE LT NL GT NG LE GE")=0 then call fault "BAD_OPERAND",kind"("w[2]")","IBM: EQ NE LT NL GT NG LE GE."; op=word("EQ NE LT GE GT LE LE GE",wordpos(op,"EQ NE LT NL GT NG LE GE")); v~delete(1); end
  else if kind=="RANGE" then do; if v~items\=2 then call fault "BAD_OPERAND","RANGE("w[2]")"; end
  else if kind=="VALUES" then do; if v~items=0 then call fault "BAD_OPERAND","VALUES()"; op="IN"; end
  else call fault "BAD_OPERAND",kind "with the select or omit field" nm,"IBM: COMP, RANGE, VALUES and ALL."
  t=b~from"."||b~bytes"."||b~type"."op"."; do x over v; t=t||self~image(b,x)","; end; return t~left(t~length-1)
::method literals private                  /* the words of a parameter; a literal in quotes is one */
  use arg t
  a=.array~new; t=t~strip; do while t\==""; if t~left(1)=="'" then do; q=1; do forever; q=t~pos("'",q+1); if q=0 then call fault "BAD_OPERAND","the constant" t "has no closing quote"; if t~substr(q+1,1)\=="'" then leave; q=q+1; end; a~append(t~left(q)); t=t~substr(q+1)~strip; end; else do; parse var t x t; a~append(x); t=t~strip; end; end
  return a
::method image private                     /* a literal as the bytes of a field, in hexadecimal; or @place of another field */
  use arg f,x
  if x~left(1)=="'" then do; if f~type\=="A" then call fault "BAD_OPERAND",x "for the number" f~name; x=x~substr(2,x~length-2)~changestr("''","'"); if x~length>f~digits then call fault "DOES_NOT_FIT","'"||x"' for" f~name; return toEbcdic(x~left(f~digits))~c2x; end
  if x~datatype("N") then do
    if f~type=="A" then call fault "BAD_OPERAND","the number" x "for" f~name", which is characters"; numeric digits 40; v=x*10**f~decimals; if \v~datatype("W") | abs(v)>=10**f~digits then call fault "DOES_NOT_FIT",x "for" f~name; v=v~format(,0); m=abs(v)~right(f~digits,"0"); neg=(v<0)
    if f~type=="S" then do; h=""; do i=1 to f~digits; h=h||word("F" word("F D",1+neg),1+(i=f~digits))||m~subchar(i); end; return h; end
    if f~type=="P" then return (m||word("F D",1+neg))~right(2*f~bytes,"0"); return d2x(v,2*f~bytes)
  end
  b=self~origin[x~upper]; if b==.nil then call fault "NOT_MODELLED","the value" x "for" f~name,"Modelled: a literal, or a field of the same type and length."; if b~type\==f~type | b~digits\=f~digits | b~decimals\=f~decimals then call fault "BAD_OPERAND","the fields" f~name "and" x "are not alike"; return "@"||b~from

/* Two physical files as one: the record of the second stands behind the one of the first */
::class DdsJoined private
::constant module_version "0.1-dev102"
::constant module_lastChanged "2027-01-02"
::attribute fields get
::attribute length get
::method init
  expose files fields length sides
  use arg files
  length=0; fields=.array~new; sides=.array~of(.array~new,.array~new)
  do k=1 to 2; do x over files[k]~fields; y=x~copy; y~from=x~from+length; fields~append(y); sides[k]~append(y); end; length=length+files[k]~length+files[k]~nulls; end
::method name; expose files; return files[1]~name
::method format; return "*JOIN"
::method nulls; return 0
::method fieldsOf; expose sides; use arg k; return sides[k]
::method sideOf                            /* a name or a number -> 1, 2, or 0 */
  expose files
  use arg t
  if t~pos("/")>0 then parse var t . "/" t; if t=1 | t=2 then return t; if files[1]~name==files[2]~name then return 0; do k=1 to 2; if files[k]~name~upper==t then return k; end; return 0
::method field                             /* a name, and 1, 2 or 0 for both */
  expose sides
  use arg n,k=0
  do i=1 to 2; if k=0 | k=i then do x over sides[i]; if x~name==n then return x; end; end; return .nil
::method linked                            /* for the machine: second file | D with JDFTVAL | length of the first record | pairs of fields | what stands for a missing record */
  expose files sides
  use arg pairs,defaults
  t=""; do p over pairs; t=t","p[1]~from"."p[1]~bytes"."p[1]~type"."p[2]~from-files[1]~length-files[1]~nulls; end
  d=copies("40",files[2]~length)||copies("F0",files[2]~nulls); do x over files[2]~fields; select case x~type; when "S" then h=copies("F0",x~bytes); when "P" then h="0F"~right(2*x~bytes,"0"); when "B" then h=copies("00",x~bytes); otherwise h=copies("40",x~bytes); end; if x~dt\=="" then h=toEbcdic(word("0001-01-01 00.00.00 0001-01-01-00.00.00.000000",pos(x~dt,"DTS")))~c2x; d=d~overlay(h,2*x~from-1); end
  return "QGPL/"files[2]~name"|"word("I D",1+defaults)"|"files[1]~length+files[1]~nulls"|"t~substr(2)"|"d

/* What the three kinds of files have in common: fields that refer to other fields, and the keywords of a line */
::class DdsReferring public mixinclass Object
::constant module_version "0.1-dev98"
::constant module_lastChanged "2027-01-01"
/* R in column 29: the line with the length, the type and the decimal positions of the field that it refers to, and the keywords with what is copied.
 * IBM, "Reference (position 29)": a length, a type or decimal positions of its own, and no editing is copied; a type of characters, and no decimal
 * positions are.  ALWNULL is not among the attributes that are copied.  for: P physical file, D display file, O printer file. */
::method referred private
  use arg l,kws,nm,ref,members,own,for
  field=nm; file=ref~strip~upper~word(1); said=.false; edit=""; words=""
  do w over kws
    words=words w[1]; if w[1]\=="REFFLD" then iterate
    parse value w[2]~strip~upper with field f2 .; said=.true; if field~pos("/")>0 then parse var field . "/" field; if f2\=="" then file=f2
  end
  if file~pos("/")>0 then parse var file . "/" file; if \said & file=="" then call fault "BAD_OPERAND","the field" nm "has R in column 29, and there is neither REF nor REFFLD"
  if file=="" | file=="*SRC" then do; list=own; file="*SRC"; if field==nm then call fault "BAD_OPERAND","the field" nm "refers to itself","IBM: the referenced field cannot have the same name if it is in the file that is being defined."; end
  else do
    m=.nil; if members\==.nil then m=members[file]; if m==.nil then call fault "UNDEFINED_LABEL","the file" file "that" nm "refers to is not here","Put its DDS into this source file, after /* CRTPF:" file "*/, before this one."
    if \m~isA(.DdsFile) then call fault "BAD_OPERAND",file "is no file"; if m~isA(.DdsDisplay) | m~isA(.DdsPrinter) then call fault "BAD_OPERAND","the file" file "that" nm "refers to is no database file"; list=m~fields
  end
  b=.nil; do x over list; if x~name==field then b=x; end; if b==.nil then call fault "UNDEFINED_LABEL",word("this the",1+(file\=="*SRC")) "file" file~strip("B","*") "has no field" field "before" nm
  d=l~substr(30,5)~strip; y=l~substr(35,1)~upper; q=l~substr(36,2)~strip; fresh=(d||y~strip||q==""); type=b~type; size=b~digits; if b~hex==.true then type="H"; if b~wide then do; type="G"; size=size%2; end
  if b~dt\=="" then type=word("L T Z",pos(b~dt,"DTS")); if for\=="P" then do; if pos(type,"PB")>0 then type="S"; if b~varying | b~wide then call fault "NOT_MODELLED",nm", which refers to" field "of varying length or of UCS-2, in a display or printer file"; if type=="H" then type="A"; end
  if b~dt\=="" then do; if \fresh then call fault "NOT_MODELLED",nm "with another length or type than the date, time or timestamp" field; new=l~left(28)" "||copies(" ",5)||type"  "; end
  else do
    if y\==" " then type=y; if pos(d~left(1),"+-")>0 & d\=="" then do; if \d~substr(2)~datatype("W") then call fault "BAD_OPERAND","the length of" nm "is '"d"'"; size=size+d; end; else if d\=="" then do; if \d~datatype("W") then call fault "BAD_OPERAND","the length of" nm "is '"d"'"; size=d~trunc; end
    dec=b~decimals; if pos(type,"AHG")>0 then dec=""; if b~type=="A" & pos(type,"AHG")=0 & q=="" then call fault "BAD_OPERAND",nm "is a number, refers to characters and has no decimal positions"
    if q\=="" then do; if pos(q~left(1),"+-")>0 then do; if \q~substr(2)~datatype("W") | dec=="" then call fault "BAD_OPERAND","the decimal positions of" nm "are '"q"'"; dec=dec+q; end; else dec=q; end
    new=l~left(28)" "||size~right(5)||type||dec~right(2)
  end
  out=.array~new; do w over kws; out~append(w); end; if fresh & for\=="D" then if wordpos("EDTCDE",words)+wordpos("EDTWRD",words)+wordpos("DLTEDT",words)=0 then out~appendAll(b~edits)
  if for=="P" then do; if b~varying & wordpos("VARLEN",words)=0 then out~append(.array~of("VARLEN",b~allocated)); if b~wide & wordpos("CCSID",words)=0 then call fault "NOT_MODELLED",nm", which refers to the UCS-2 field" field "and has no CCSID of its own"; end
  return .array~of(new||l~substr(38),out)
::method keywordsOf private                /* the keywords of a line -> name and what stands in its brackets */
  use arg kw
  a=.array~new; x=""; depth=0; quote=.false
  do c over (kw" ")~makearray("")
    if c=="'" then quote=\quote; if \quote then do; if c=="(" then depth=depth+1; if c==")" then depth=depth-1; end
    if c==" " & depth<=0 & \quote then do
      if x\=="" then do; parse var x w "(" r; if r~right(1)==")" then r=r~left(r~length-1); a~append(.array~of(w~upper,r)); end
      x=""; depth=0; iterate
    end
    x=x||c
  end
  return a
::method keywordList private               /* KEYWORD KEYWORD(parameters) ... -> pairs of the name and what stands in its brackets */
  use arg t
  a=.array~new; t=t~strip
  do while t\==""
    p=t~verify(" (","M"); if p=0 then do; a~append(.array~of(t~upper,"")); leave; end
    w=t~left(p-1)~upper; if w=="" then call fault "BAD_OPERAND","a keyword is missing before" t~left(12)
    if t~substr(p,1)==" " then do; a~append(.array~of(w,"")); t=t~substr(p)~strip; iterate; end
    depth=0; quote=.false; q=0
    do k=p to t~length
      c=t~substr(k,1); if c=="'" then quote=\quote; if quote then iterate
      if c=="(" then depth=depth+1; if c==")" then do; depth=depth-1; if depth=0 then do; q=k; leave; end; end
    end
    if q=0 then call fault "BAD_OPERAND","the keyword" w "has a bracket or a quote that nothing closes"
    a~append(.array~of(w,t~substr(p+1,q-p-1))); t=t~substr(q+1)
    if t\=="" & t~left(1)\==" " then call fault "BAD_OPERAND","'"t~left(12)~strip"' stands directly behind the keyword" w,"A blank separates two keywords."
    t=t~strip
  end
  return a
::method keywordsAfter private             /* the keywords of the lines behind line k that hold nothing else: they belong to the same field */
  use arg lines,k
  a=.array~new; kw=""; do i=k to lines~items; l=lines[i]; if l~substr(7,1)=="*" & i>k then iterate; if i>k & l~substr(17,28)\="" then leave; x=l~substr(45,36)~strip; if kw~right(1)=="+" | kw~right(1)=="-" then kw=kw~left(kw~length-1)||x; else kw=kw x; end
  do w over self~keywordsOf(kw); if w[1]=="REFFLD" then a~append(w); end; return a

::class DdsField public
::constant module_version "0.1-dev109"
::constant module_lastChanged "2027-01-02"
::attribute name
::attribute type                           /* A characters, S zoned, P packed, B binary */
::attribute digits                         /* or characters */
::attribute decimals
::attribute from
::attribute hex                            /* type H: bytes that the system does not read as characters; it is laid out and compared like A */
::attribute dt                             /* D a date, T a time, S a timestamp (characters, *ISO), else "" */
::attribute alias
::attribute varying                        /* VARLEN: 2 bytes with the length stand before the characters */
::attribute wide                           /* UCS-2: two bytes for a character; digits counts the bytes */
::attribute nul                            /* ALWNULL: which of the bytes behind the record says that it is null, or 0 */
::attribute edits                          /* EDTCDE or EDTWRD: for the display and printer files that refer to the field */
::attribute allocated                      /* what stands in the brackets of VARLEN */
::attribute level
::attribute relation                       /* field record relation of an input field: its indicator, or "" */
::attribute match                          /* M1 to M9 of an input field: 1 to 9, else "" */
::attribute record                         /* the number of its record type in an RPG program */
::attribute plus                           /* field indicators of RPG */
::attribute minus
::attribute zero
::attribute usage                          /* in a display file: I input, O output, B both, H hidden */
::attribute row                            /* in a display file: the line and the position; the program does nothing with them */
::attribute column
::method init
  expose level record plus minus zero usage row column hex dt varying nul wide edits allocated
  self~alias=""; self~match=""; self~relation=""; edits=.array~new; allocated="";  wide=.false; dt=""; varying=.false; nul=0; hex=.false; level=0; record=1; plus=""; minus=""; zero=""; usage=""; row=0; column=0
::method bytes
  expose type digits varying
  if varying then return digits+2; if type=="P" then return digits%2+1; if type=="B" then return 2+2*(digits>4)
  return digits
::method declared
  expose type digits decimals
  select case type; when "A" then return "CHAR("digits")"; when "S" then return "ZND("digits","decimals")"; when "P" then return "PKD("digits","decimals")"; otherwise return "BIN("2+2*(digits>4)")"; end

/* A printer file, as CRTPRTF reads it.  By IBM i, Programming: DDS for printer files.  What is kept: where a field stands, its type and editing, spacing and
 * skipping, and the option indicators of fields and keywords.  Keywords that change how the paper looks (fonts, colors, lines) are read past. */
::class DdsPrinter public inherit DdsReferring
::constant module_version "0.1-dev99"
::constant module_lastChanged "2027-01-01"
::attribute formats                        /* in the order of the source: DdsPrinterFormat */
::attribute width                          /* the last column that something is printed in */
::attribute indara
::method init
  expose name formats width
  use arg name,lines,first=1,members=.nil
  self~indara=.false; formats=.array~new; width=0; n=first-1; cur=.nil; x=.nil; last=0; ref=""; more=""; held=""; signal on syntax name refused
  if name~length>10 then call fault "BAD_OPERAND","'"name"' is no name of a file: 10 characters are the most"
  do l over lines
    n=n+1; if l~substr(7,1)=="*" | l~substr(6)="" then iterate
    if l~pos("09"x)>0 then call fault "BAD_DIRECTIVE","there is a tabulator in this line","DDS goes by columns; only blanks fill them."
    if l~length>80 then call fault "BAD_DIRECTIVE","this line has" l~length "characters; a record of the source has 80"
    if pos(l~substr(6,1)~upper,"A ")=0 then call fault "BAD_DIRECTIVE","'"l~substr(6,1)"' in column 6; a line of DDS has A there, or nothing"
    if more\=="" then do                         /* the keywords of the line before go on */
      if l~substr(17,28)\="" then call fault "BAD_DIRECTIVE","the keywords of the line before go on, and this line begins something new"
      kw=l~substr(45,36); if more=="-" then kw=held||kw~strip("T"); else kw=held||kw~strip; cond=heldCond; t=" "; bare=.true
    end
    else do; kw=l~substr(45,36)~strip; cond=self~optionsOf(l); t=l~substr(17,1)~upper; bare=(l~substr(17,28)=""); heldLine=l; heldCond=cond; heldBare=bare; end
    m=kw~right(1); if (m=="+" | m=="-") & kw\=="" then do; more=m; held=kw~left(kw~length-1); iterate; end
    if more\=="" then do; more=""; l=heldLine; bare=heldBare; t=l~substr(17,1)~upper; end
    kws=self~wordsOf(kw); nm=l~substr(19,10)~strip~upper
    if t=="R" then do
      do y over formats; if y~name==nm then call fault "LABEL_TWICE","there are two record formats" nm; end; if nm=="" then call fault "BAD_OPERAND","the record format has no name"
      if cond~items>0 then call fault "BAD_DIRECTIVE","the record format" nm "has an option indicator","The indicators of RPG condition the output of a record."
      cur=.DdsPrinterFormat~new(nm); formats~append(cur); x=.nil; last=0; self~take(kws,cur,cond); iterate
    end
    if t\==" " then call fault "BAD_DIRECTIVE","'"t"' in column 17 of a printer file","R for a record format, or nothing."
    if bare then do                              /* keywords alone: of the field before, of the format, or of the file */
      if cur==.nil then do; do w over kws; if w[1]=="INDARA" then self~indara=.true; if w[1]=="REF" then ref=w[2]; else if wordpos(w[1],"INDARA TEXT INDTXT")=0 then call fault "NOT_MODELLED","the keyword" w[1] "of the printer file","Modelled: REF and INDARA."; end; iterate; end
      first2=.array~new; do w over kws; if x==.nil & wordpos(w[1],"DFT DATE TIME PAGNBR")>0 then call fault "BAD_OPERAND",w[1] "needs a place in columns 39 to 44"; first2~append(w); end
      if x==.nil then self~take(first2,cur,cond); else self~take(first2,x,cond); iterate
    end
    if cur==.nil then call fault "BAD_DIRECTIVE","a field stands before the record format","A line with R in column 17 names it."
    x=.DdsPrinterField~new; x~name=nm; x~cond=cond; x~usage="O"
    ln=l~substr(39,3)~strip; ps=l~substr(42,3)~strip; u=l~substr(38,1)~upper; if u=="P" then call fault "NOT_MODELLED","the program-to-system field" nm; if pos(u," O")=0 then call fault "BAD_OPERAND","'"u"' in column 38 of a printer file","O, P or nothing."
    if nm\=="" then do
      if l~substr(29,1)~upper=="R" then do; before=.array~new; do y over formats; do g over y~fields; if g~name\=="" then before~append(g); end; end; all=.array~new; do w over kws; if w[1]\=="REFFLD" then all~append(w); end; all~appendAll(self~keywordsAfter(lines,n-first+1)); y=self~referred(l,all,nm,ref,members,before,"O"); l=y[1]; kws=y[2]; end
      else if l~substr(29,1)\==" " then call fault "BAD_OPERAND","'"l~substr(29,1)"' in column 29; R stands there, or nothing"
      self~typed(x,l,kws)
    end
    else do; kind=""; do w over kws; if wordpos(w[1],"DFT DATE TIME PAGNBR")>0 then kind=w[1]; end; if kind=="" then call fault "BAD_OPERAND","a field without a name and without a constant","'text', DFT, DATE, TIME or PAGNBR."; end
    if ln\=="" then do; if \ln~datatype("W") | ln<1 | ln>255 then call fault "BAD_OPERAND","'"ln"' in columns 39 to 41 is no line"; x~row=ln~trunc; cur~numbered=.true; end
    self~take(kws,x,cond); long=x~printed
    if ps=="" then call fault "BAD_OPERAND","the field" nm "has no position in columns 42 to 44"
    if ps~left(1)=="+" then do; ps=ps~substr(2); if \ps~datatype("W") then call fault "BAD_OPERAND","'+"ps"' in columns 42 to 44"; x~column=last+ps+1; if x~row=0 & cur~fields~items>0 then x~row=cur~fields[cur~fields~items]~row; end
    else do; if \ps~datatype("W") then call fault "BAD_OPERAND","'"ps"' in columns 42 to 44 is no position"; x~column=ps~trunc; end
    if x~column<1 | x~column+long-1>378 then call fault "BAD_OPERAND","the field" nm "goes to column" x~column+long-1
    x~source=n; cur~fields~append(x); last=x~column+long-1
  end
  if more\=="" then call fault "BAD_DIRECTIVE","the keywords of the last line go on, and nothing follows"
  n=first; if formats~items=0 then call fault "NO_CODE","the DDS of" name "describes no record"
  do y over formats
    spaced=(y~before~items+y~after~items>0)
    do f over y~fields; n=f~source; if f~before~items+f~after~items>0 then spaced=.true; if y~numbered & f~row=0 then call fault "BAD_OPERAND","the field" f~name "of" y~name "has no line, and another field of this record has one","IBM: once one field has a line number, every field of the record needs one."; width=max(width,f~column+f~printed-1); end
    if y~numbered & spaced then call fault "BAD_OPERAND","the record" y~name "has line numbers together with SPACEA, SPACEB, SKIPA or SKIPB","IBM: the line numbers are flagged as errors."
    y~settle
  end
  return
refused:
  f=faultFrom(condition("O")); if f~line=0 then do; f~line=n; k=n-first+1; if k>0 & k<=lines~items then f~source=lines[k]~strip; end
  raise syntax 93.900 array(f)
::method format
  expose formats
  use arg w; do x over formats; if x~name==w then return x; end; return .nil
::method optionsOf private                 /* columns 7 to 16: up to three indicators, each with N or without */
  use arg l
  a=.array~new; if pos(l~substr(7,1)~upper,"AO")>0 then call fault "NOT_MODELLED","more than one line of option indicators (A or O in column 7)"
  do k=8 to 14 by 3; w=l~substr(k,3); if w="" then iterate; no=w~left(1)~upper; i=w~substr(2)~strip; if pos(no," N")=0 | \i~datatype("W") | i~length\=2 then call fault "BAD_OPERAND","'"w"' is no option indicator"; a~append(.array~of("I",no=="N",i)); end
  if l~substr(7,1)\==" " then call fault "BAD_DIRECTIVE","'"l~substr(7,1)"' in column 7"; return a
::method wordsOf private                   /* keywords; a literal alone is DFT */
  use arg kw
  kw=kw~strip; if kw~left(1)\=="'" then return self~keywordList(kw)
  q=1; do forever; q=kw~pos("'",q+1); if q=0 then call fault "BAD_OPERAND","the constant" kw "has no closing quote"; if kw~substr(q+1,1)=="'" then do; q=q+1; iterate; end; leave; end
  a=self~keywordList(kw~substr(q+1)); a~insert(.array~of("DFT",kw~left(q)),.nil); return a
::method typed private                     /* length, type and decimal positions, or those of another field */
  use arg x,l,kws
  d=l~substr(30,5)~strip; y=l~substr(35,1)~upper; q=l~substr(36,2)~strip
  if y==" " then y=word("A S",1+(q\==""))
  if pos(y,"LTZ")>0 then do; if d q\="" then call fault "BAD_OPERAND",x~name "has a length, and a date, a time or a timestamp takes none"; k=pos(y,"LTZ"); x~dt=word("D T S",k); x~type="A"; x~digits=word("10 8 26",k); x~decimals=0
    do w over kws; if (w[1]=="DATFMT" | w[1]=="TIMFMT") & w[2]~strip~upper\=="*ISO" then call fault "NOT_MODELLED",w[1]"("w[2]") of" x~name,"Modelled: *ISO."; end; return; end
  if pos(y,"AS")=0 then call fault "NOT_MODELLED","the type" y "of" x~name "in a printer file","Modelled: A, S, L, T and Z."
  if \d~datatype("W") | d<1 then call fault "BAD_OPERAND","the length of" x~name "is '"d"'"; if y=="A" & q\=="" then call fault "BAD_OPERAND",x~name "is characters and has decimal positions"; if q=="" then q=0; if \q~datatype("W") then call fault "BAD_OPERAND","the decimal positions of" x~name "are '"q"'"
  x~type=y; x~digits=d~trunc; x~decimals=q~trunc; if y=="S" & (d>31 | q>d) then call fault "NOT_MODELLED",x~name "with" d "digits and" q "decimal positions"
::method take private                      /* the keywords of a format or of a field */
  use arg kws,x,cond
  do w over kws
    k=w[1]; v=w[2]~strip
    select
      when wordpos(k,"SPACEA SPACEB SKIPA SKIPB")>0 then do; if \v~datatype("W") then call fault "BAD_OPERAND",k"("v")"; if v<(k~left(2)=="SK") | v>255 then call fault "BAD_OPERAND",k"("v")"; kind=word("SP SK",1+(k~left(2)=="SK")); use2=cond; if x~isA(.DdsPrinterField) then if x~fresh then use2=.array~new; e=.array~of(kind,v~trunc,use2); if k~right(1)=="A" then x~after~append(e); else x~before~append(e); end
      when wordpos(k,"TEXT UNDERLINE HIGHLIGHT COLOR CPI LPI FONT FNTCHRSET CDEFNT CHRID PRTQLTY DRAWER DUPLEX TRNSPY REFFLD INDTXT ALIAS DATFMT TIMFMT")>0 then nop
      when k=="DLTEDT" then do; x~code=""; x~word=""; end
      when x~isA(.DdsPrinterFormat) then call fault "NOT_MODELLED","the keyword" k "of the record format" x~name,"Modelled: SPACEA, SPACEB, SKIPA and SKIPB."
      when k=="DFT" then do; if x~name\=="" then call fault "BAD_OPERAND","the field" x~name "has a name and a constant"; if v~left(1)\=="'" then call fault "NOT_MODELLED","DFT("v")"; x~kind="DFT"; x~text=v~substr(2,v~length-2)~changestr("''","'"); end
      when k=="DATE" then do; if wordpos(v~space(1)~upper,"*JOB *Y *YY")=0 & v\=="" then if wordpos(v~space(0)~upper,"*JOB*Y *JOB*YY")=0 then call fault "NOT_MODELLED","DATE("v")","Modelled: the date of the job."; x~kind="DATE"; x~digits=6+2*(v~upper~right(3)=="*YY"); x~type="S"; x~decimals=0; end
      when k=="TIME" then do; x~kind="TIME"; x~digits=6; x~type="S"; x~decimals=0; if x~word=="" then x~word="0 :  :  "; end
      when k=="PAGNBR" then do; x~kind="PAGE"; x~digits=4; x~type="S"; x~decimals=0; if \x~fresh then x~reset=cond; else if cond~items>0 then do; x~reset=cond; end; end
      when k=="EDTCDE" then do; parse var v c fill; c=c~upper; if pos(c,"1234ABCDJKLMNOPQXYZ")=0 | c~length\=1 then call fault "NOT_MODELLED","the edit code" c "of" x~name; fill=fill~strip; if fill\=="" & fill\=="*" & fill\=="$" then call fault "NOT_MODELLED","EDTCDE("v")"; x~code=c; x~fill=fill; x~word=""; x~edits=.array~of(w); end
      when k=="EDTWRD" then do; x~word=v~substr(2,v~length-2)~changestr("''","'"); x~code=""; x~edits=.array~of(w); end
      otherwise call fault "NOT_MODELLED","the keyword" k "of" (x~name x~kind)~strip "in a printer file","Modelled: SPACEA SPACEB SKIPA SKIPB EDTCDE EDTWRD DFT DATE TIME PAGNBR REFFLD; fonts, colors, TEXT and the like are read past."
    end
  end
  if x~isA(.DdsPrinterField) then x~fresh=.false

::class DdsPrinterFormat public
::constant module_version "0.1-dev98"
::constant module_lastChanged "2027-01-01"
::attribute name
::attribute fields
::attribute before                         /* each: SP or SK, how many lines or to which line, the option indicators */
::attribute after
::attribute numbered                       /* the fields have line numbers */
::method init
  use arg n; self~name=n; self~fields=.array~new; self~before=.array~new; self~after=.array~new; self~numbered=.false
::method settle                            /* IBM: with line numbers the fields go by line and position, in whatever order they stand */
  if \self~numbered then return
  a=self~fields; do i=2 to a~items; x=a[i]; j=i-1; do while j>0; y=a[j]; if y~row<x~row | y~row=x~row & y~column<=x~column then leave; a[j+1]=y; j=j-1; end; a[j+1]=x; end

::class DdsPrinterField public
::constant module_version "0.1-dev98"
::constant module_lastChanged "2027-01-01"
::attribute name
::attribute kind                           /* DFT, DATE, TIME, PAGE, or "" for a field of the program */
::attribute text
::attribute type                           /* A or S */
::attribute digits
::attribute decimals
::attribute dt
::attribute varying
::attribute wide
::attribute nul
::attribute usage
::attribute row
::attribute column
::attribute cond                           /* option indicators of the field */
::attribute reset                          /* of PAGNBR: the option indicators of the keyword, or .nil */
::attribute code
::attribute fill
::attribute word
::attribute before
::attribute after
::attribute edits
::attribute hex
::attribute fresh                          /* its first line is being read */
::attribute source
::method init
  self~edits=.array~new; self~hex=.false; self~name=""; self~kind=""; self~text=""; self~type="A"; self~digits=0; self~decimals=0; self~dt=""; self~varying=.false; self~wide=.false; self~nul=0; self~usage="O"; self~row=0; self~column=0; self~cond=.array~new; self~reset=.nil; self~code=""; self~fill=""; self~word=""; self~before=.array~new; self~after=.array~new; self~fresh=.true; self~source=0
::method printed                           /* how many columns it takes */
  if self~kind=="DFT" then return self~text~length; if self~word\=="" then return self~word~length
  n=self~digits; if self~type=="A" | self~code=="" | self~code=="X" then return n; c=self~code
  if c=="Y" then return n+2; if c=="Z" then return n; m=n+(self~decimals>0); w=n-self~decimals; if pos(c,"12ABJKNO")>0 then m=m+max(0,(w-1)%3); if pos(c,"ABCD")>0 then m=m+2; if pos(c,"JKLMNOPQ")>0 then m=m+1; return m+(self~fill=="$")

/* A display file.  The program needs of it: the record formats, their named fields with type, length and usage, and the command keys
 * (CAnn and CFnn) with the indicators they set.  Where a field stands, and every keyword that only changes how the screen looks,
 * is read past; the line and the position of a field are kept for whoever shows the screen.
 * Columns: A in 6, conditions in 7 to 16, R in 17, the name from 19, the length to 34, the type in 35, decimals in 36 and 37,
 * the usage in 38, the line in 39 to 41, the position in 42 to 44, keywords from 45. */
::class DdsDisplay public inherit DdsReferring
::constant module_version "0.1-dev105"
::constant module_lastChanged "2027-01-02"
::attribute name
::attribute formats                        /* in the order of the source */
::attribute keys                           /* of the whole file: an array of key and indicator, as CA03 03 */
::attribute length                         /* of the longest record */
::attribute indara                         /* INDARA: the indicators stand in an area of their own; the program can name it with INDDS */
::method init
  expose name formats keys length
  use arg name,lines,first=1,members=.nil
  self~indara=.false; ref="";  formats=.array~new; keys=.array~new; length=0; n=first-1; cur=.nil; signal on syntax name refused
  if name~length>10 then call fault "BAD_OPERAND","'"name"' is no name of a file: 10 characters are the most"
  do l over lines
    n=n+1; if l="" | l~substr(7,1)=="*" then iterate
    if l~pos("09"x)>0 then call fault "BAD_DIRECTIVE","there is a tabulator in this line","DDS goes by columns; only blanks fill them."
    if l~length>80 then call fault "BAD_DIRECTIVE","this line has" l~length "characters; a record of the source has 80"
    if pos(l~substr(6,1)~upper,"A ")=0 then call fault "BAD_DIRECTIVE","'"l~substr(6,1)"' in column 6; a line of DDS has A there"
    t=l~substr(17,1)~upper; nm=l~substr(19,10)~strip~upper; kw=l~substr(45,36)~strip; conditioned=(l~substr(7,10)\="")
    if conditioned & cur\==.nil & t\=="R" & l~substr(19,26)\="" then do i over l~substr(7,10)~translate("   ","NAO")~makearray(" "); if i~datatype("W") & i~length=2 then if \cur~conditions~hasItem(i) then cur~conditions~append(i); end      /* of a field or of a constant */
    if t=="R" then do
      if nm=="" then call fault "BAD_OPERAND","the record format has no name"
      do x over formats; if x~name==nm then call fault "LABEL_TWICE","there are two record formats" nm; end
      cur=.DdsFormat~new(nm); formats~append(cur)
    end
    do k over self~keysOf(kw)                     /* command keys: of the file before the first format, else of the format */
      if conditioned then call fault "NOT_MODELLED","the key" k[1] "with a condition in columns 7 to 16"
      if cur==.nil then keys~append(k); else cur~keys~append(k)
    end
    do w over self~keywordsOf(kw)                 /* subfiles: the records are the job's, the pages are the workstation's */
      u=w[1]; if u=="REF" & cur==.nil then ref=w[2]
      if wordpos(u,"SFLDROP SFLFOLD SFLLIN SFLMSG SFLMSGID SFLROLVAL SFLSCROLL SFLENTER SFLCSRRRN SFLMODE SFLRNA SFLDLT SFLSNGCHC SFLMLTCHC SFLRTNSEL SFLCHCCTL SFLCSRPRG SFLFIL")>0 then call fault "NOT_MODELLED","the keyword" u "of a subfile","Modelled: SFL, SFLCTL, SFLSIZ, SFLPAG, SFLDSP, SFLDSPCTL, SFLCLR, SFLINZ, SFLEND, SFLRCDNBR, SFLNXTCHG, and the keys PAGEUP, PAGEDOWN, ROLLUP, ROLLDOWN."
      if wordpos(u,"SFL SFLCTL SFLSIZ SFLPAG SFLDSP SFLDSPCTL SFLCLR SFLINZ SFLEND SFLNXTCHG SFLMSGRCD")=0 then iterate
      if cur==.nil then call fault "BAD_DIRECTIVE","the keyword" u "stands before a record format"
      if u\=="SFLRCDNBR" & nm\=="" & t\=="R" then call fault "BAD_DIRECTIVE","the keyword" u "stands at the field" nm", and belongs to the record format"
      select
        when u=="SFL" then cur~kind="SFL"
        when u=="SFLCTL" then do
          r=w[2]~strip~upper; y=self~format(r); if y==.nil then call fault "UNDEFINED_LABEL","SFLCTL("r"): there is no record format" r "before this one"
          if y~kind\=="SFL" then call fault "BAD_OPERAND","SFLCTL("r"):" r "has no keyword SFL"; cur~kind="SFLCTL"; cur~subfile=r
        end
        when u=="SFLSIZ" | u=="SFLPAG" then do
          v=w[2]~strip; if \v~datatype("W") then call fault "NOT_MODELLED",u"("v")","A number, as SFLSIZ(0050). A program-to-system field for the size is not modelled."
          if v<1 | v>9999 then call fault "BAD_OPERAND",u"("v"): 1 to 9999"; if u=="SFLSIZ" then cur~size=v~trunc; else cur~page=v~trunc
        end
        otherwise cur~options[u]=self~conditionOf(l)
      end
    end
    do w over self~keywordsOf(kw); u=w[1]
      if u=="INDARA" then do; if cur\==.nil then call fault "BAD_DIRECTIVE","INDARA stands behind a record format","IBM: a keyword of the file."; if w[2]\=="" then call fault "BAD_OPERAND","INDARA("w[2]")","IBM: this keyword has no parameters."; self~indara=.true; end
      if u=="WINDOW" & w[2]~pos("&")>0 then call fault "NOT_MODELLED","WINDOW("w[2]"): a window whose place is in fields of the program","Modelled: WINDOW with numbers, *DFT or the name of a format. It says where the screen shows the record; the program sees no difference."
      if wordpos(u,"USRDFN MNUBAR PULLDOWN")>0 then call fault "NOT_MODELLED","the keyword" u "of a display file","Modelled: record formats with fields, command keys, subfiles and windows."
    end
    select
      when t=="R" then nop
      when t\==" " then call fault "NOT_MODELLED","'"t"' in column 17 of the DDS of a display file","Modelled: R for a record format, blank for a field."
      when nm=="" then nop                        /* a constant, or a keyword alone: how the screen looks */
      otherwise do
        if cur==.nil then call fault "BAD_DIRECTIVE","the field" nm "stands before a record format","A line with R in column 17 names it."
        special=""; do w over self~keywordsOf(kw); if w[1]=="SFLMSGKEY" then special="A4"; if w[1]=="SFLPGMQ" then do; v=w[2]~strip; if v=="" then v=10; if wordpos(v,"10 276")=0 then call fault "BAD_OPERAND","SFLPGMQ("v")","IBM: 10 or 276."; special="A"v; end; end
        if special\=="" then do                  /* the two fields of a message subfile have their length from the keyword, and are hidden */
          if l~substr(29,16)\="" then call fault "BAD_OPERAND",nm "has a length, a type or a place, and" kw,"IBM: the name and the keyword are all that stands there."; l=l~left(80)~overlay(special~substr(2)~right(5),30)~overlay("A",35)~overlay("H",38); if special\=="A4" & cur~kind=="SFLCTL" then cur~options["SFLPGMQ"]=nm
        end
        if l~substr(29,1)~upper=="R" then do; before=.array~new; do x over formats; before~appendAll(x~fields); end; x=self~referred(l,self~keywordsAfter(lines,n-first+1),nm,ref,members,before,"D"); l=x[1]; end
        if l~substr(29,1)\==" " then call fault "BAD_OPERAND","'"l~substr(29,1)"' in column 29; R stands there, or nothing"
        do x over cur~fields; if x~name==nm then call fault "LABEL_TWICE","there are two fields" nm "in the format" cur~name; end
        d=l~substr(30,5)~strip; q=l~substr(36,2)~strip; y=l~substr(35,1)~upper; g=l~substr(38,1)~upper; if g==" " then g="O"
        if \d~datatype("W") then call fault "BAD_OPERAND","the length of" nm "is '"d"'"; if q\=="" & \q~datatype("W") then call fault "BAD_OPERAND","the decimal positions of" nm "are '"q"'"
        if y==" " then y=word("A S",1+(q\=="")); if y=="Y" then y="S"; if y=="D" then y=word("A S",1+(q\=="")); if "AS"~pos(y)=0 then call fault "NOT_MODELLED","the data type" y "of" nm "in a display file","Modelled: A, S and Y."
        if g=="P" then do; if y\=="A" then call fault "BAD_OPERAND","the field" nm "of the usage P is no characters"; g="H"; end; if "IOBH"~pos(g)=0 then call fault "NOT_MODELLED","the usage" g "of" nm,"Modelled: I input, O output, B both, H hidden."
        if y=="A" then do; if q\=="" then call fault "BAD_OPERAND",nm "is characters and has decimal positions"; if d<1 | d>1920 then call fault "BAD_OPERAND","the length of" nm "is" d; q=0; end
        else do; if q=="" then q=0; if d<1 | d>31 | q>d then call fault "BAD_OPERAND",nm "has" d "digits and" q "decimal positions"; end
        f=.DdsField~new; f~name=nm; f~type=y; f~digits=d~trunc; f~decimals=q~trunc; f~usage=g; f~from=cur~length+1
        r=l~substr(39,3)~strip; c=l~substr(42,3)~strip; if r~datatype("W") then f~row=r~trunc; if c~datatype("W") then f~column=c~trunc
        cur~fields~append(f); cur~length=cur~length+f~bytes; length=max(length,cur~length)
      end
    end
  end
  n=first; if formats~items=0 then call fault "NO_CODE","the DDS of" name "describes no record format"
  do x over formats
    if x~kind=="SFLCTL" then do
      if x~page=0 then call fault "BAD_DIRECTIVE","the subfile control format" x~name "has no SFLPAG"; if x~size=0 then call fault "BAD_DIRECTIVE","the subfile control format" x~name "has no SFLSIZ"
      if x~size<x~page then call fault "BAD_OPERAND","SFLSIZ("||x~size") of" x~name "is less than SFLPAG("||x~page")"
      do y over formats; if y\==x & y~kind=="SFLCTL" & y~subfile==x~subfile then call fault "LABEL_TWICE","the subfile" x~subfile "has two control formats"; end
    end
    else if x~size+x~page>0 then call fault "BAD_DIRECTIVE","SFLSIZ and SFLPAG belong to a format with SFLCTL, and" x~name "has none"
  end
  do x over formats; if x~kind=="SFL" then do; own=.false; do y over formats; if y~subfile==x~name then own=.true; end; if \own then call fault "BAD_DIRECTIVE","the subfile record" x~name "has no control format","A format behind it names it: SFLCTL("||x~name")."; end; end
  return
refused:
  f=faultFrom(condition("O")); if f~line=0 then do; f~line=n; k=n-first+1; if k>0 & k<=lines~items then f~source=lines[k]~strip; end
  /* the columns of the line, as IBM's editor heads them for a display file, and the line under them */
  k=f~line-first+1; if k>0 & k<=lines~items & f~hint~pos("T.Name+")=0 then f~hint=(f~hint "The columns of this line:")~strip||"0A"x"     AAN01N02N03T.Name++++++RLen++TDpBLinPosFunctions++++++++++++++++++++++++++++"||"0A"x||lines[k]~strip("T")
  raise syntax 93.900 array(f)
::method conditionOf private               /* columns 7 to 16: up to three indicators, each with N or without -> "40 N41", or "" for always */
  use arg l
  if l~substr(7,1)\==" " then call fault "NOT_MODELLED","'"l~substr(7,1)"' in column 7 of DDS: a condition over more than one line"
  t=""
  do p=8 to 14 by 3
    w=l~substr(p,3)~upper; if w="" then iterate
    i=w~substr(2,2); if \i~datatype("W") | i~pos(" ")>0 | i<1 | "N "~pos(w~left(1))=0 then call fault "BAD_OPERAND","'"w"' in columns" p "to" p+2 "is no indicator","An indicator is 01 to 99, with N before it for off."
    t=t w~strip
  end
  return t~strip
::method keysOf private                    /* CA03(03 'Exit') CF05(05) in the keywords of a line -> key and indicator; PAGEDOWN(26) and its sisters -> PGDN and indicator */
  use arg kw
  a=.array~new; u=kw~upper; p=1
  do w over self~keywordsOf(kw)
    at=wordpos(w[1],"PAGEUP PAGEDOWN ROLLDOWN ROLLUP"); if at=0 then iterate
    i=w[2]~word(1); if i==.nil then i=""; if i=="" then i="00"; else if \i~datatype("W") | i~length\=2 | i<1 then call fault "NOT_MODELLED","the key" w[1] "without a response indicator from 01 to 99"
    a~append(.array~of(word("PGUP PGDN PGUP PGDN",at),i))
  end
  do forever
    p1=u~pos("CA",p); p2=u~pos("CF",p); if p1=0 then p1=p2; else if p2>0 then p1=min(p1,p2); if p1=0 then leave
    w=u~substr(p1,4); p=p1+2
    if \w~substr(3,2)~datatype("W") | pos(u~substr(p1+4,1),"( ")=0 then iterate; if p1>1 then if u~substr(p1-1,1)\==" " then iterate
    if w~right(2)<1 | w~right(2)>24 then call fault "BAD_OPERAND",w "is no command key: 01 to 24"
    /* IBM: CAnn[(response-indicator ['text'])].  Without an indicator the key is valid all the same; control comes back to the program and no
     * indicator says which key it was.  Such a key has the indicator 00 here. */
    i="00"
    if u~substr(p1+4,1)=="(" then do
      i=u~substr(p1+5)~translate(" ",")")~word(1); if i~left(1)=="'" | i=="" then i="00"
      else if \i~datatype("W") | i~length\=2 | i<1 then call fault "BAD_OPERAND","the command key" w "with '"i"' in its brackets","IBM:" w", or" w"(nn), or" w"(nn 'text'), with a response indicator from 01 to 99."
    end
    a~append(.array~of(w,i))
  end
  return a
::method when private                      /* the condition of a keyword of a format for the marker: - not there, * always, or 40+N41 */
  use arg x,k
  c=x~options[k]; if c==.nil then return "-"; if c=="" then return "*"
  return c~translate("+"," ")
::method format                            /* by its name, or .nil */
  expose formats
  use arg n
  do x over formats; if x~name==n then return x; end
  return .nil
::method marker                            /* the line that tells the machine of the file: for each format its name, length, fields and keys */
  expose name formats keys
  t="/* MIDSPF: QGPL/"name
  do x over formats
    fl=""; do f over x~fields; fl=fl","f~name"."f~type"."f~digits"."f~decimals"."f~usage"."f~from; end; if fl=="" then fl=",-"
    kl=""; do k over keys; kl=kl","k[1]"."k[2]; end; do k over x~keys; kl=kl","k[1]"."k[2]; end; if kl=="" then kl=",-"
    sf="-"                                        /* a subfile record: S and when SFLNXTCHG holds; its control format: C, the record, size, page, when SFLCLR and SFLINZ hold */
    if x~kind=="SFL" then sf="S,"self~when(x,"SFLNXTCHG")copies(",M",x~options["SFLMSGRCD"]\==.nil)
    if x~kind=="SFLCTL" then sf="C,"||x~subfile","||x~size","||x~page","self~when(x,"SFLCLR")","self~when(x,"SFLINZ"); if x~options["SFLPGMQ"]\==.nil & x~kind=="SFLCTL" then sf=sf||","||x~options["SFLPGMQ"]
    t=t x~name":"||x~length":"fl~substr(2)":"kl~substr(2)":"sf
  end
  return t "*/"

::class DdsFormat public                   /* a record format of a display file */
::constant module_version "0.1-dev97"
::constant module_lastChanged "2027-01-01"
::attribute name
::attribute fields
::attribute keys
::attribute length
::attribute kind                           /* "", SFL for a subfile record, SFLCTL for its control format */
::attribute subfile                        /* of a control format: the name of its subfile record */
::attribute size                           /* SFLSIZ */
::attribute page                           /* SFLPAG */
::attribute conditions                     /* the indicators in columns 7 to 16 of its fields and constants */
::attribute options                        /* SFLDSP SFLDSPCTL SFLCLR SFLINZ SFLEND SFLNXTCHG -> the condition, "" for always */
::method init
  expose name fields keys length kind subfile size page options
  use arg name
  fields=.array~new; keys=.array~new; length=0; kind=""; subfile=""; size=0; page=0; options=.directory~new; self~conditions=.array~new
