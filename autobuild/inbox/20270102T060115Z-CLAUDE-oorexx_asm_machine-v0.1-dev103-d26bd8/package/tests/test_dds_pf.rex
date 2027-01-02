/* test_dds_pf.rex - the DDS of a physical file, by IBM i 7.2 "Programming: DDS for physical and logical files" (positional entries).
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  The examples named "figure" have the columns of IBM's figures; the names in them are IBM's. */
.local~passed=0; .local~failed=0; nl="0A"x
/* figure 3: a composite key, with sequence numbers in columns 1 to 5, a comment, and a line that holds A alone */
f3="00010A* SAMPLE COMPOSITE KEY (PHYSICAL FILE)"nl"00020A          R RECORD"nl"00030A            FIELDA         3  0"nl"00040A            FIELDB         3  0"nl||,
   "00050A            FIELDC         3  0"nl"00060A            FIELDD         3  0"nl"00070A          K FIELDA"nl"00080A          K FIELDB"nl"00090A          K FIELDC"nl"     A"nl
call is "figure 3: a composite key; the last line has A alone and is a comment",mark("CKEY",f3),"/* MIFILE: QGPL/CKEY 8 1.2.P,3.2.P,5.2.P N */"
call is "figure 3: without a type and with decimal positions a field is packed",types("CKEY",f3),"FIELDA P 3,0 FIELDB P 3,0 FIELDC P 3,0 FIELDD P 3,0"
call is "column 6 can be empty",mark("T",l("R","REC")l("","CODE","3","A")~overlay(" ",6)),"/* MIFILE: QGPL/T 3 - N */"
call is "columns 8 to 16 and 18 can hold a comment",mark("T",l("R","REC")~overlay("first",8)l("","CODE","3","A")),"/* MIFILE: QGPL/T 3 - N */"
call is "another letter in column 6 is refused",bad("T",l("R","REC")~overlay("C",6)l("","CODE","3","A"))~subword(1,5),"BAD_DIRECTIVE 'C' in column 6;"
call is "a keyword on a line of its own belongs to the field before it",mark("T",l("R","REC")l("","CODE","3","A")k("TEXT('a code')")k("COLHDG('Code')")),"/* MIFILE: QGPL/T 3 - N */"
call is "two keywords on one line",mark("T",l("R","REC")l("","CODE","3","A",,"TEXT('a (code') COLHDG('Co' 'de')")),"/* MIFILE: QGPL/T 3 - N */"
call is "a keyword that goes on in the next line with +",mark("T",l("R","REC")l("","CODE","3","A",,"TEXT('a +")k("code')")),"/* MIFILE: QGPL/T 3 - N */"
call is "keywords that go on, and a line that begins something new",bad("T",l("R","REC")l("","CODE","3","A",,"TEXT('a +")l("","MORE","3","A"))~subword(1,9),"BAD_DIRECTIVE the keywords of the line before go on,"
call is "keywords that change nothing of the record are read",mark("T",l("R","REC")l("","AMT","7","P","2","EDTCDE(J) ALIAS(AMOUNT)")l("","ST","2","A",,"VALUES('NY' 'NJ')")),"/* MIFILE: QGPL/T 6 - N */"
call is "a keyword that would change it is refused by name",bad("T",l("R","REC")l("","CODE","3","A",,"CCSID(273)"))~subword(1,4),"NOT_MODELLED the keyword CCSID(273)"
call is "a bracket that nothing closes",bad("T",l("R","REC")l("","CODE","3","A",,"TEXT('abc'"))~subword(1,5),"BAD_OPERAND the keyword TEXT has"
call is "UNIQUE on its own line before the record",mark("T",k("UNIQUE")l("R","REC")l("","CODE","3","A")l("K","CODE")),"/* MIFILE: QGPL/T 3 1.3.A U */"
call is "UNIQUE behind the record format is in the wrong place",bad("T",l("R","REC")k("UNIQUE")l("","CODE","3","A"))~subword(1,8),"BAD_DIRECTIVE UNIQUE is a keyword of the file;"
call is "figure 14: a length that does not end in column 34 is refused",bad("T",l("R","REC")"     A            FIELD1       7"nl)~subword(1,9),"BAD_OPERAND the length of FIELD1 does not end in"
call is "figure 14: the same length in its place",mark("T",l("R","REC")"     A            FIELD2         7"nl),"/* MIFILE: QGPL/T 7 - N */"
call is "leading zeros in the length are optional",types("T",l("R","REC")"     A            FIELD2     00007"nl),"FIELD2 A 7,0"
call is "a name begins in column 19",bad("T",l("R","REC")"     A             CODE          3A"nl)~subword(1,8),"BAD_OPERAND the name CODE does not begin in"
call is "a field without a length",bad("T",l("R","REC")"     A            CODE"nl)~subword(1,7),"BAD_OPERAND the field CODE has no length"
call is "R in column 29 needs REF or REFFLD (since dev98)",bad("T",l("R","REC")"     A            SUPNBR    R   +2"nl)~word(1),"BAD_OPERAND"
call is "+2 without R is wrong",bad("T",l("R","REC")"     A            SUPNBR        +2"nl)~subword(1,5),"BAD_OPERAND the length +2 of"
call is "type H is laid out as bytes",types("T",l("R","REC")l("","RAW","4","H")),"RAW A 4,0"
call is "and the field knows that it is hexadecimal",hexOf("T",l("R","REC")l("","RAW","4","H")),1
call is "type H with decimal positions",bad("T",l("R","REC")l("","RAW","4","H","0"))~subword(1,5),"BAD_OPERAND RAW is hexadecimal and"
call is "binary: 4 digits are 2 bytes, 9 digits are 4",mark("T",l("R","REC")l("","A1","4","B","0")l("","A2","9","B","0")),"/* MIFILE: QGPL/T 6 - N */"
call is "zoned with 40 digits: IBM has it, this file not",bad("T",l("R","REC")l("","BIG","40","S","0"))~subword(1,6),"NOT_MODELLED BIG with 40 digits"
call is "zoned with 64 digits: nobody has it",bad("T",l("R","REC")l("","BIG","64","S","0"))~subword(1,5),"BAD_OPERAND BIG has 64 digits"
call is "binary with 12 digits and decimal positions is wrong by the book",bad("T",l("R","REC")l("","BIG","12","B","2"))~word(1),"BAD_OPERAND"
call is "binary with 12 digits is not modelled",bad("T",l("R","REC")l("","BIG","12","B","0"))~word(1),"NOT_MODELLED"
call is "floating point is refused by its type",bad("T",l("R","REC")"     A            DAY            8F"nl)~subword(1,6),"NOT_MODELLED the data type F of"
call is "a date with a length",bad("T",l("R","REC")"     A            DAY           10L"nl)~subword(1,1),"BAD_OPERAND"
call is "ALWNULL takes no parameters",bad("T",l("R","REC")l("","CODE","3","A",,"ALWNULL(1)"))~subword(1,1),"BAD_OPERAND"
call is "a key field that can be null is refused",bad("T",l("R","REC")l("","CODE","3","A",,"ALWNULL")l("K","CODE"))~subword(1,1),"NOT_MODELLED"
call is "a letter that is no type",bad("T",l("R","REC")l("","CODE","3","X"))~subword(1,6),"BAD_OPERAND 'X' in column 35 is"
call is "B in column 38 is the default, said aloud",mark("T",l("R","REC")l("","CODE","3","A")~overlay("B",38)),"/* MIFILE: QGPL/T 3 - N */"
call is "I in column 38 is for a logical file",bad("T",l("R","REC")l("","CODE","3","A")~overlay("I",38))~subword(1,5),"BAD_OPERAND 'I' in column 38"
call is "SIGNED on a numeric key is what happens anyway",mark("T",l("R","REC")l("","NUM","5","S","0")l("K","NUM",,,,"SIGNED")),"/* MIFILE: QGPL/T 5 1.5.S N */"
call is "SIGNED on characters is wrong",bad("T",l("R","REC")l("","CODE","3","A")l("K","CODE",,,,"SIGNED"))~word(1),"BAD_OPERAND"
call is "UNSIGNED on characters is the default",mark("T",l("R","REC")l("","CODE","3","A")l("K","CODE",,,,"UNSIGNED")),"/* MIFILE: QGPL/T 3 1.3.A N */"
call is "DESCEND: the key goes down, and its word ends in D",mark("T",l("R","REC")l("","CODE","3","A")l("K","CODE",,,,"DESCEND")),"/* MIFILE: QGPL/T 3 1.3.AD N */"
call is "ABSVAL is refused by name",bad("T",l("R","REC")l("","NUM","3","S","0")l("K","NUM",,,,"ABSVAL"))~subword(1,4),"NOT_MODELLED the keyword ABSVAL"
call is "a second record format: a physical file has one",bad("T",l("R","REC")l("","CODE","3","A")l("R","REC2"))~word(1),"NOT_MODELLED"
call is "S in column 17 is a logical file",bad("T",l("R","REC")l("","CODE","3","A")l("S","CODE",,,,"COMP(GT 5)"))~subword(1,7),"NOT_MODELLED 'S' in column 17: a logical"
call is "a field behind a key field",bad("T",l("R","REC")l("","CODE","3","A")l("K","CODE")l("","MORE","3","A"))~subword(1,8),"BAD_DIRECTIVE the field MORE stands behind a key"
call is "the refusal names the line",lineOf("T",l("R","REC")"     A"nl"     A* note"nl||l("","CODE","3","X")),4
/* figure 1 has REF and R in column 29: since dev98 REF is read, and the first field needs the file */
f1="00020A                                      REF(INVENCTL/INVENTORY)"nl"00030A                                      UNIQUE"nl"00040A          R ORDFMT                    TEXT('Format for Purchase Orders')"nl
call is "figure 1: the file that REF names is looked for",bad("ORDERS",f1"00080A            ITEM      R"nl)~subword(1,4),"UNDEFINED_LABEL the file INVENTORY"
say .passed "passed," .failed "failed"
exit .failed>0
is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
/* a line of DDS: the type of name in 17, the name from 19, the length to 34, the type in 35, decimals to 37, keywords from 45 */
l: procedure; use arg t,name,len="",type="",dec="",kw=""; return ("     A"~left(16)||t~left(2)||name~left(11)||len~right(5)||type~left(1)||dec~right(2))~left(44)||kw||"0A"x
k: procedure; use arg kw; return "     A"~left(44)||kw||"0A"x
mark: procedure; use arg name,text; signal on syntax name refusedHere; return .DdsFile~new(name,text~makearray)~marker
refusedHere: f=faultFrom(condition("O")); return f~code f~message
types: procedure; use arg name,text; d=.DdsFile~new(name,text~makearray); t=""; do f over d~fields; t=t f~name f~type f~digits","f~decimals; end; return t~strip
hexOf: procedure; use arg name,text; return .DdsFile~new(name,text~makearray)~fields[1]~hex
bad: procedure; use arg name,text; signal on syntax name isBad; d=.DdsFile~new(name,text~makearray); return "accepted"
isBad: f=faultFrom(condition("O")); return f~code f~message
lineOf: procedure; use arg name,text; signal on syntax name atLine; d=.DdsFile~new(name,text~makearray); return 0
atLine: f=faultFrom(condition("O")); return f~line
::requires "IbmDds.cls"
