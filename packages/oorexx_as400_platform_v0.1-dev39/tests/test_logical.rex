/* test_logical.rex - logical files with the examples of IBM i 7.2 "DDS for Physical and Logical files"; the page is named with each.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
root = SysTempFileName("/tmp/as400-test-??????"); src = root".src"; call SysMkDir src; s = .As400System~new(root); j = s~newJob("D", "QSECOFR"); .local~j = j; .local~s = s; .local~src = src
o = attach("L"); call ok "CHGCURLIB L"; call ok "ADDLIBLE L"
say "join (54, 55, 56)"
call made "PF1", "pf", " /R/REC1", " /  NAME/10A", " /  ADDR/20A"; call made "PF2", "pf", " /R/REC2", " /  NAME/10A", " /  BAL/5S 2"
call load "PF1", "'Anne','120 1st St.'", "'Doug','40 Pillsbury'", "'Mark','2 Lakeside Dr.'", "'Sue','120 Broadway'"; call load "PF2", "'Anne',5.00", "'Doug',6.50", "'Sue',2.00"
call made "JD", "lf", "//JDFTVAL", " /R/RECORD1//JFILE(PF1 PF2)", " /J///JOIN(PF1 PF2)", "////JFLD(NAME NAME)", " /  NAME//JREF(1)", " /  ADDR", " /  BAL"
call is "JD", "Anne|120 1st St.|5.00 Doug|40 Pillsbury|6.50 Mark|2 Lakeside Dr.|0.00 Sue|120 Broadway|2.00", "JDFTVAL"
call made "JN", "lf", " /R/RECORD1//JFILE(PF1 PF2)", " /J///JFLD(NAME NAME)", " /  NAME//JREF(1)", " /  ADDR", " /  BAL"
call is "JN", "Anne|120 1st St.|5.00 Doug|40 Pillsbury|6.50 Sue|120 Broadway|2.00", "without it, and JOIN left out"
call made "JD2", "lf", "//JDFTVAL", " /R/RECORD1//JFILE(PF1 PF2)", " /J///JFLD(NAME NAME)", " /  NAME//JREF(2)", " /  ADDR", " /  BAL"
call is "JD2", "Anne|120 1st St.|5.00 Doug|40 Pillsbury|6.50 |2 Lakeside Dr.|0.00 Sue|120 Broadway|2.00", "JREF(2) instead of JREF(1)"
call made "PA", "pf", " /R/REC1", " /  NAME1/10A", " /  ADDR/20A"; call made "PB", "pf", " /R/REC2", " /  NAME2/12A", " /  PHONE/8A"
call load "PA", "'Anne','120 1st St.'", "'Doug','40 Pillsbury'", "'Mark','2 Lakeside Dr.'"; call load "PB", "'Anne','555-1111'", "'Anne','555-6666'", "'Anne','555-2222'", "'Doug','555-5555'"
call made "JU", "lf", " /R/JREC//JFILE(PA PB)", " /J///JOIN(PA PB)", "////JFLD(NAME1 NAME2)", "////JDUPSEQ(PHONE)", " /  NAME1", " /  ADDR", " /  PHONE"
call is "JU", "Anne|120 1st St.|555-1111 Anne|120 1st St.|555-2222 Anne|120 1st St.|555-6666 Doug|40 Pillsbury|555-5555", "JDUPSEQ, texts of another length"
call made "JV", "lf", " /R/JREC//JFILE(PA PB)", " /J///JOIN(1 2) JFLD(NAME1 NAME2) JDUPSEQ(PHONE *DESCEND)", " /  NAME1", " /  PHONE"
call is "JV", "Anne|555-6666 Anne|555-2222 Anne|555-1111 Doug|555-5555", "*DESCEND"
say "four files (61), a file with itself, fields of another form"
call made "VENDORS", "pf", " /R/V", " /  VNBR/5  0", " /  VNAME/25A"; call made "PARTS", "pf", " /R/P", " /  VNUM/5  0", " /  PNBR/5  0", " /  DESCRP/20A"; call made "PARTWARE", "pf", " /R/PW", " /  PNBR/5  0", " /  WNBR/3  0", " /  QOH/6  0"; call made "WAREHOUSE", "pf", " /R/W", " /  WNBR/3  0", " /  WNAME/10A"
call load "VENDORS", "1,'Acme'", "2,'Bolt'"; call load "PARTS", "1,10,'Nut'", "2,20,'Gear'", "1,11,'Cog'"; call load "PARTWARE", "10,1,5", "20,2,7", "11,2,9", "10,2,1"; call load "WAREHOUSE", "1,'Paisley'", "2,'Oban'"
call made "J3", "lf", " /R/J3//JFILE(VENDORS PARTS PARTWARE WAREHOUSE)", " /J///JOIN(1 2) JFLD(VNBR VNUM)", " /J///JOIN(2 3) JFLD(PNBR PNBR)", " /J///JOIN(3 4) JFLD(WNBR WNBR)", " /  VNAME", " /  PNBR//JREF(2)", " /  WNAME", " /  QOH"
call is "J3", "Acme|10|Paisley|5 Acme|10|Oban|1 Acme|11|Oban|9 Bolt|20|Oban|7", "four files"
call made "PEOPLE", "pf", " /R/PEO", " /  NO/3S 0", " /  WHO/10A", " /  BOSS/3A"; call load "PEOPLE", "1,'Tom',''", "2,'Ann','001'", "3,'Eve','001'"
call made "BOSSES", "lf", " /R/BOS//JFILE(PEOPLE PEOPLE)", " /J///JOIN(1 2) JFLD(B NO)", " /  WHO//JREF(1)", " /  CHIEF//JREF(2) RENAME(WHO)", " /  B/3S 0N/JREF(1) RENAME(BOSS)"
call refused "BOSSES", "CPF5035", "a blank is no number: a mapping error"
call ok "RUNSQL SQL('UPDATE PEOPLE SET BOSS = ''000'' WHERE NO = 1')"; call is "BOSSES", "Ann|Tom Eve|Tom", "a file joined with itself; characters as zoned digits, N: not for the program"
call check "  and the program does not get it", j~locate("BOSSES", "*FILE")~definition~fields~items = 2
say "merged by their keys (14, 15, 16, 17)"
call made "CLSHSTP", "pf", " /R/CLSHST", " /  EMPNBR/4S 0", " /  CLSDTE/4S 0", " /  WHATC/10A"; call made "JOBHSTP", "pf", " /R/JOBHST", " /  EMPNBR/4S 0", " /  JOBDTE/4S 0", " /  WHATJ/10A"
call load "CLSHSTP", "1005,7903,'class'", "1005,7904,'left'", "1005,7906,'class'", "1006,7905,'moved'", "1006,7903,'class'", "1007,7908,'ill'"
call load "JOBHSTP", "1005,7904,'job'", "1006,7901,'job'", "1006,7902,'job'", "1007,7907,'job'", "1007,7901,'job'", "1007,7904,'job'"
call made "HIST1", "lf", " /R/CLSHST//PFILE(CLSHSTP)", " /K/EMPNBR", " /K/CLSDTE", " /R/JOBHST//PFILE(JOBHSTP)", " /K/EMPNBR", " /K/JOBDTE"
call is "HIST1", "1005|7903|class 1005|7904|left 1005|7904|job 1005|7906|class 1006|7901|job 1006|7902|job 1006|7903|class 1006|7905|moved 1007|7901|job 1007|7904|job 1007|7907|job 1007|7908|ill", "example 1, the table on page 14"
call made "HIST2", "lf", " /R/CLSHST//PFILE(CLSHSTP)", " /K/EMPNBR", " /K/CLSDTE", " /R/JOBHST//PFILE(JOBHSTP)", " /K/EMPNBR", " /K/*NONE", " /K/JOBDTE"
call is "HIST2", "1005|7903|class 1005|7904|left 1005|7906|class 1005|7904|job 1006|7903|class 1006|7905|moved 1006|7901|job 1006|7902|job 1007|7908|ill 1007|7901|job 1007|7904|job 1007|7907|job", "example 2 with *NONE, the table on page 15"
call made "EMPMSTP", "pf", " /R/EMPMST", " /  EMPNBR/4S 0", " /  NAME/10A"; call made "CLSREGP", "pf", " /R/CLSREG", " /  EMPNBR/4S 0", " /  CLSDTE/4S 0", " /  WHATR/10A"; call made "ACTHSTP", "pf", " /R/ACTHST", " /  EMPNBR/4S 0", " /  ACTDTE/4S 0", " /  WHATA/10A"
call load "EMPMSTP", "1006,'Ann'", "1005,'Tom'"; call load "CLSREGP", "1005,7905,'reg'"; call load "ACTHSTP", "1005,7901,'act'", "1006,7902,'act'"
five = .array~of(" /R/EMPMST//PFILE(EMPMSTP)", " /K/EMPNBR", " /R/CLSREG//PFILE(CLSREGP)", " /K/EMPNBR", " /K/CLSDTE", " /R/CLSHST//PFILE(CLSHSTP)", " /K/EMPNBR", " /K/CLSDTE", " /R/JOBHST//PFILE(JOBHSTP)", " /K/EMPNBR", " /K/*NONE", " /K/JOBDTE", " /R/ACTHST//PFILE(ACTHSTP)", " /K/EMPNBR", " /K/*NONE", " /K/ACTDTE")
call madeOf "HIST3", "lf", five; call is "HIST3", "1005|Tom 1005|7903|class 1005|7904|left 1005|7905|reg 1005|7906|class 1005|7901|act 1005|7904|job 1006|Ann 1006|7903|class 1006|7905|moved 1006|7901|job 1006|7902|job 1006|7902|act 1007|7908|ill 1007|7901|job 1007|7904|job 1007|7907|job", "example 3: five files, sets of formats"
swapped = five~section(1, 5); swapped~appendAll(five~section(9, 4)); swapped~appendAll(five~section(6, 3)); swapped~appendAll(five~section(13)); call madeOf "HIST4", "lf", swapped
call check "  the order of the formats decides (17): registered and past classes are no set now", rowsOf("HIST4")~pos("1005|Tom 1005|7905|reg 1005|7904|job 1005|7903|class 1005|7904|left 1005|7906|class 1005|7901|act") = 1, rowsOf("HIST4")
call wrongLf "K3", "stands in place 2", " /R/CLSHST//PFILE(CLSHSTP)", " /K/EMPNBR", " /K/WHATC", " /R/JOBHST//PFILE(JOBHSTP)", " /K/EMPNBR", " /K/JOBDTE"
call check "DSPPFM names the format of each record", shown("DSPPFM HIST1")~pos("JOBHST     EMPNBR=1005 JOBDTE=7904 WHATJ=job") > 0, shown("DSPPFM HIST1")
call refusal "CPYF HIST1 X CRTFILE(*YES)", "CPF2817"; call refusal "RUNSQL SQL('SELECT * FROM HIST1')", "SQL7001"
call made "BOTHJ", "lf", " /R/JOBHST//PFILE(JOBHSTP JOBHSTP)", " /K/JOBDTE"; call check "one format over two files", rowsOf("BOTHJ")~words = 12, rowsOf("BOTHJ")
say "the order of keys (31, 71, 78, 48, 81)"
call made "N", "pf", " /R/NR", " /  V/2S 0", " /  T/3A"; call load "N", "98,'C4J'", "0,'CMA'", "-98,'3D1'", "97,'A'", "20,'B'", "99,'E'"
call orders "V", "", "-98 0 20 97 98 99"; call orders "V", "SIGNED DESCEND", "99 98 97 20 0 -98"; call orders "V", "ABSVAL", "0 20 97 98 -98 99"; call orders "V", "UNSIGNED", "0 20 -98 97 98 99"
call made "DIG", "lf", " /R/NR//PFILE(N)", " /K/T//DIGIT", " /K/V"; call check "DIGIT: C4J CMA and 3D1 have the same key", rowsOf("DIG")~pos("-98|3D1 0|CMA 98|C4J") > 0, rowsOf("DIG")
call made "ZON", "lf", " /R/NR//PFILE(N)", " /K/T//ZONE", " /K/V"; call check "ZONE: A B E have the same key", rowsOf("ZON")~pos("20|B 97|A 99|E") > 0, rowsOf("ZON")
call wrongLf "K1", "do not go together", " /R/NR//PFILE(N)", " /K/V//ABSVAL SIGNED"; call wrongLf "K2", "is characters", " /R/NR//PFILE(N)", " /K/T//ABSVAL"
call made "EQ", "pf", " /R/ER", " /  K1/1A", " /  NR/2S 0"; call load "EQ", "'B',1", "'A',2", "'B',3", "'A',4"
call made "EQL", "lf", "//LIFO", " /R/ER//PFILE(EQ)", " /K/K1"; call is "EQL", "A|4 A|2 B|3 B|1", "LIFO"; call made "EQF", "lf", "//FIFO", " /R/ER//PFILE(EQ)", " /K/K1"; call is "EQF", "A|2 A|4 B|1 B|3", "FIFO"
call wrongLf "K4", "two answers", "//LIFO", "//UNIQUE", " /R/ER//PFILE(EQ)", " /K/K1"
say "fields made of others (41, 42, 70, 72)"
call made "D", "pf", " /R/DR", " /  MTH/2S 0", " /  DAY/2S 0", " /  YEAR/2S 0", " /  NAME/8A", " /  AMT/7P 2", " /  CODE/4A"; call load "D", "1,3,81,'Tom Dyer',12.34,'0042'"
call made "D1", "lf", " /R/RECORD1//PFILE(D)", " /  DATE//CONCAT(MTH DAY YEAR)", " /  LAST/   I/SST(NAME 5 4)", " /  Q//RENAME(AMT)", " /  MIX//CONCAT(MTH NAME)", " /  WHOLE/5P 0/RENAME(AMT)", " /  NUM/4S 0/RENAME(CODE)"
call is "D1", "10381|Dyer|12.34|01Tom_Dyer|12|42", "CONCAT, SST, RENAME, other lengths and types"
call writes "D1R", "D1", "D1W", "RECORD1", "DATE = 020581"
call check "example 2 of CONCAT on page 42: the last field that is named wins; here MIX puts 01 back into the month", rowsOf("D") == "1|5|81|Tom_Dyer|12.00|0042", rowsOf("D")
call wrongLf "S1", "input only", " /R/RECORD1//PFILE(D)", " /  LAST//SST(NAME 5 4)"; call wrongLf "S2", "is not inside", " /R/RECORD1//PFILE(D)", " /  LAST/   I/SST(NAME 6 4)"; call wrongLf "S3", "decimal positions", " /R/RECORD1//PFILE(D)", " /  X//CONCAT(MTH AMT)"
say "selecting (18, 19, 50, 51)"
call made "PT", "pf", " /R/PREC", " /  PNO/3S 0", " /  DSC/10A", " /  UPR/5P 2", " /  QOH/3S 0"; call load "PT", "1,'HAMMER',9,1", "2,'SAW',6,3", "3,'SAW',4,3", "4,'NAIL',7,50"
call made "S11", "lf", " /R/PREC//PFILE(PT)", " /K/PNO", " /S/UPR//COMP(GT 5.00)", " /  QOH//COMP(LT 10)", " /O///ALL"; call is "S11", "1|HAMMER|9.00|1 2|SAW|6.00|3", "figure 11"
call made "S12", "lf", " /R/PREC//PFILE(PT)", " /K/PNO", " /O/DSC//COMP(EQ 'HAMMER')", " /S/UPR//COMP(GT 5.00)", " /  QOH//COMP(LT 10)", " /O///ALL"; call is "S12", "2|SAW|6.00|3", "figure 12"
call made "P5", "pf", " /R/R1", " /  FLD1/1S 0", " /  FLD2/4A"; call load "P5", "1,'aaaa'", "2,'dddd'", "3,'jjjj'", "4,'bbbb'"
call made "DY1", "lf", "//DYNSLT", " /R/RECORD1//PFILE(P5)", " /  FLD1", " /  FLD2", " /S/FLD1//COMP(GT 2)"; call is "DY1", "3|jjjj 4|bbbb", "DYNSLT without a key"
call wrongLf "DY0", "DYNSLT", " /R/RECORD1//PFILE(P5)", " /  FLD1", " /  FLD2", " /S/FLD1//COMP(GT 2)"
call made "DY2", "lf", " /R/RECORD1//PFILE(P5)", " /  FLD1", " /  FLD2", " /K/FLD1", " /S/FLD2//COMP(GT 'bbbb')"; call is "DY2", "2|dddd 3|jjjj", "example 2 on page 50"
call made "P6", "pf", " /R/R2", " /  FLD3/1S 0", " /  FLD4/1S 0"; call load "P6", "1,0", "2,5", "3,2"
three = .array~of("//DYNSLT", " /R/RECORD1//JFILE(P5 P6)", " /J///JFLD(FLD1 FLD3)", " /  FLD1//JREF(P5)", " /  FLD2//JREF(P5)", " /  FLD3//JREF(P6)", " /  FLD4//JREF(P6)", " /S/FLD1//COMP(GT FLD4)")
call madeOf "DY3", "lf", three; call is "DY3", "1|aaaa|1|0 3|jjjj|3|2", "example 3: fields of two files compared"
three[1] = " /* no DYNSLT"; three~insert(" /K/FLD1", 7); call wrongOf "DY4", "several files need DYNSLT", three
say "DFT, FORMAT, REFACCPTH, UNIQUE (48, 54, 68, 77)"
call made "DF", "pf", " /R/RECORD1", " /  C1/20A/DFT('It''s a sample of 20')", " /  C2/5A/DFT(X'C1C2C3C4C5')", " /  N1/5S 0/DFT(99999)", " /  N2/5S 2/DFT(999.99)", " /  N3/5S 2/DFT(999)", " /  N4/5S 2"
call ok "INZPFM DF TOTRCDS(1)"; call is "DF", "It's_a_sample_of_20|ABCDE|99999|999.99|999.00|0.00", "the first values, over two lines too"
call wrongPf "DF1", "stand in quotes", " /R/R1", " /  C/5A/DFT(5)"; call wrongPf "DF2", "longer than", " /R/R1", " /  C/2A/DFT('abc')"; call wrongPf "DF3", "does not fit", " /R/R1", " /  C/2S 0/DFT(100)"; call wrongPf "DF5", "are no text", " /R/R1", " /  C/5A/DFT(X'D985955185')"; call wrongPf "DF4", "10 hexadecimal", " /R/R1", " /  C/5A/DFT(X'C1')"
call made "DFL", "lf", " /R/SOME//PFILE(DF)", " /  N1"; call ok "CRTPF ONE1 RCDLEN(5)"; f = j~locate("DFL", "*FILE"); f~add(.array~of(.array~of(7))); call check "a record written through fewer fields: the others get DFT", rowsOf("DF")~word(2) == "It's_a_sample_of_20|ABCDE|7|999.99|999.00|0.00", rowsOf("DF")
call made "NEW1", "pf", " /R/RECORD1//FORMAT(DF)", " /K/N1"; call ok "INZPFM NEW1 TOTRCDS(1)"; call check "FORMAT: the fields of another file, with their first values", rowsOf("NEW1") == rowsOf("DF")~word(1), rowsOf("NEW1"); call wrongPf "NEW2", "the name is the same", " /R/OTHER//FORMAT(DF)"
call made "RA", "lf", "//REFACCPTH(L/S12)", " /R/PREC//PFILE(PT)"; call is "RA", rowsOf("S12"), "REFACCPTH: keys and selections of another file"; call ok "DLTF S12"; call is "RA", "2|SAW|6.00|3", "  also when that one is gone"
call wrongLf "RB", "is over", "//REFACCPTH(RA)", " /R/DR//PFILE(D)"
call made "PTU", "lf", "//UNIQUE", " /R/PREC//PFILE(PT)", " /  DSC", " /  UPR", " /K/DSC", " /K/UPR"; call refusal "RUNSQL SQL('INSERT INTO PT VALUES (5, ''SAW'', 4, 0)')", "CPF5009"; call check "  taken back", rowsOf("PT")~words = 4, rowsOf("PT"); call ok "RUNSQL SQL('INSERT INTO PT VALUES (5, ''SAW'', 5, 0)')"; call refusal "RUNSQL SQL('UPDATE PT SET UPR = 4 WHERE PNO = 5')", "CPF5009"; call check "  taken back", rowsOf("PT")~word(5) == "5|SAW|5.00|0", rowsOf("PT")
call wrongLf "PTV", "two records with the key SAW", "//UNIQUE", " /R/PREC//PFILE(PT)", " /K/DSC"
say "copying"
call made "TO", "pf", " /R/TR", " /  DSC/4A", " /  PNO/5P 0", " /  WHEN/6S 0/DFT(271226)"; call refusal "CPYF PT TO", "CPF2817"; call refusal "CPYF PT TO FMTOPT(*MAP)", "CPF2817"; call ok "CPYF PT TO FMTOPT(*MAP *DROP)"; call check "*MAP and *DROP", rowsOf("TO")~word(1) == "HAMM|1|271226" & rowsOf("TO")~words = 5, rowsOf("TO")
call ok "CPYF EQL EQ2 CRTFILE(*YES)"; call check "in the order of the key, and the new file has the fields", rowsOf("EQ2") == "A|4 A|2 B|3 B|1", rowsOf("EQ2")
say "programs"
call program "JREAD", .array~of("     FJD        IF   E             DISK", rpg("READ", "JD", 90), rpg("DOW", "NOT *IN90"), rpg("DSPLY", "NAME"), rpg("READ", "JD", 90), rpg("ENDDO"), rpg("EVAL", "*INLR = *ON")); t = shown("CALL JREAD"); call check "RPG reads a join logical file", t~pos("Mark") > 0 & t~pos("Sue") > t~pos("Mark"), t
call program "JWRITE", .array~of("     FJD        UF   E             DISK", rpg("READ", "JD", 90), rpg("EVAL", "NAME = 'X'"), rpg("UPDATE", "RECORD1"), rpg("EVAL", "*INLR = *ON")); call refusal "CALL JWRITE", "ALC0062"
call check "two formats: refused by name when the program is made", program("H", .array~of("     FHIST1     IF   E             DISK", rpg("EVAL", "*INLR = *ON")))~pos("ALC0063") > 0
call made "ND", "lf", " /R/NR//PFILE(N)", " /K/V//ABSVAL"; call check "a key without its sign: refused, with the reason", program("ND1", .array~of("     FND        IF   E           K DISK", rpg("EVAL", "*INLR = *ON")))~pos("ABSVAL") > 0
call made "NDN", "lf", " /R/NR//PFILE(N)", " /K/V//DESCEND"; call check "down: LF" , down("NDN") == "99 98 97 20 0 98-", down("NDN"); call made "NDP", "pf", " /R/NP", " /  V/3P 0", " /K/V//DESCEND"
do v over .array~of(98, 0, -98, 97, 20, 99); call ok "RUNSQL SQL('INSERT INTO NDP VALUES ("v")')"; end; call check "down: PF", down("NDP") == "99 98 97 20 0 98-", down("NDP")
call program "ND2", .array~of("     FND        IF   E             DISK", rpg("READ", "ND", 90), rpg("DSPLY", "T"), rpg("EVAL", "*INLR = *ON")); call check "  without K it is read as the records came", shown("CALL ND2")~pos("C4J") > 0, shown("CALL ND2")
say "what it shows, saving, a power down"
t = shown("DSPFD JU"); call check "DSPFD of a join", t~pos("Join") > 0 & t~pos("L/PA L/PB") > 0, t; t = shown("DSPFD HIST2"); call check "DSPFD of several formats", t~pos("JOBHST, key EMPNBR *NONE JOBDTE") > 0, t; t = shown("DSPDBR PA"); call check "DSPDBR", t~pos("L/JU") > 0 & t~pos("L/JV") > 0, t; call refusal "DLTF PB", "ALC0010"
all = "JD JN J3 BOSSES HIST1 HIST2 HIST3 EQL D1 DY3 RA PTU DF"; was = .directory~new; do n over all~makeArray(" "); was[n] = rowsOf(n) j~locate(n, "*FILE")~levels; end
call ok "CRTSAVF SV"; call ok "SAVLIB LIB(L) SAVF(L/SV)"
s~powerDown; s = .As400System~new(root); j = s~newJob("D", "QSECOFR"); .local~j = j; call ok "CHGCURLIB L"; do n over all~makeArray(" "); t = rowsOf(n) j~locate(n, "*FILE")~levels; call check "  over a power down:" n, t == was[n], t; end; call refusal "RUNSQL SQL('INSERT INTO PT VALUES (6, ''SAW'', 4, 0)')", "CPF5009"
call ok "CRTLIB M"; call ok "RSTLIB SAVLIB(L) SAVF(L/SV) RSTLIB(M)"; call ok "RUNSQL SQL('INSERT INTO M/PF2 VALUES (''Mark'', 1)')"; call check "restored into another library: over the files there", rowsOf("M/JD")~pos("Mark|2 Lakeside Dr.|1.00"~translate("_", " ")) > 0 & rowsOf("JD") == was["JD"]~subWord(1, rowsOf("JD")~words), rowsOf("M/JD")
s~powerDown; address system "rm -rf '"root"' '"src"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0

/* " /K/NAME/5S 0/KEYWORDS": place 17, the name from 19, length type decimals usage, keywords on as many lines as they need */
dds: procedure; use arg list; out = .array~new
  do l over list
    if l~substr(3, 1) == "*" then do; out~append("     A*"); iterate; end
    if l~left(2) == "//" then do; out~appendAll(ddsLines("     A", l~strip("L", "/"))); iterate; end
    parse var l . "/" t "/" n "/" a "/" w
    if t~length > 1 then do; n = t~strip; parse var l . "/" . "/" a "/" w; t = " "; end
    x = "     A          "t~left(1)" "n~strip~left(10)" "; if a \= "" then do; k = a~verify("0123456789"); d = a; r = ""; if k > 0 then do; d = a~left(k - 1); r = a~substr(k); end; x = x || d~right(5) || r; end
    out~appendAll(ddsLines(x, w~strip))
  end
  return out
made: procedure; a = .array~new; do i = 3 to arg(); a~append(arg(i)); end; call madeOf arg(1), arg(2), a; return
madeOf: procedure; t = put(arg(1)"."arg(2), dds(arg(3))); call check "  made:" arg(1), t~pos("is NOT") = 0, t; return
wrongLf: a = .array~new; do i = 3 to arg(); a~append(arg(i)); end; call wrongOf arg(1), arg(2), a; return
wrongPf: a = .array~new; do i = 3 to arg(); a~append(arg(i)); end; call wrongOf arg(1), arg(2), a, "pf"; return
wrongOf: procedure; k = "lf"; if arg(4, "E") then k = arg(4); t = put(arg(1)"."k, dds(arg(3))); call check "  refused:" arg(2), t~pos("is NOT") > 0 & t~pos(arg(2)) > 0, t; return
down: procedure; n = "W"random(10000, 99999); call program n, .array~of("     F"arg(1)~left(10)"IF   E           K DISK", rpg("READ", arg(1), 90), rpg("DOW", "NOT *IN90"), rpg("DSPLY", "V"), rpg("READ", arg(1), 90), rpg("ENDDO"), rpg("EVAL", "*INLR = *ON")); return shown("CALL" n)~changeStr("DSPLY", "")~translate(" ", "0A"x)~space
program: procedure; .local~made = put(arg(1)".rpgle", arg(2)); return .made
load: procedure; do i = 2 to arg(); call ok "RUNSQL SQL('INSERT INTO" arg(1) "VALUES ("arg(i)~changeStr("'", "''")")')"; end; return
rowsOf: procedure; signal off syntax; f = .j~locate(arg(1)~substr(arg(1)~pos("/") + 1), "*FILE", word("*LIBL" arg(1)~left(max(0, arg(1)~pos("/") - 1)), 1 + (arg(1)~pos("/") > 0))); t = ""
  if f~isView then do; do r over f~mixed; t = t r[2]~toString("L", "|")~translate("_", " "); end; end; else do r over f~rows; t = t r~toString("L", "|")~translate("_", " "); end; return t~strip
is: procedure; signal on syntax name broken; t = rowsOf(arg(1)); w = arg(2)
  if t~translate(" ", "_") \== w~translate(" ", "_") then call check arg(1)":" arg(3), .false, t; else call check arg(1), .true; return
  broken: call check arg(1)":" arg(3), .false, as400Caught(condition("O"))~string; return
refused: procedure; signal on syntax name thrown; t = rowsOf(arg(1)); call check arg(3), .false, t; return; thrown: m = as400Caught(condition("O")); call check arg(3), m~id == arg(2), m~string; return
orders: procedure; n = "O"random(10000, 99999); call made n, "lf", " /R/NR//PFILE(N)", " /K/"arg(1)"//"arg(2); t = ""; do r over .j~locate(n, "*FILE")~rows; t = t r[1]; end; call check "  key" arg(2), t~strip == arg(3), t; return
writes: procedure; call program arg(3), .array~of("     F"arg(2)~left(10)"UF   E             DISK", rpg("READ", arg(2), 90), rpg("EVAL", arg(5)), rpg("UPDATE", arg(4)), rpg("EVAL", "*INLR = *ON")); call ok "CALL" arg(3); return
attach: procedure; return .s~attach(.j, .src, arg(1))~makeString("L", "0A"x)
put: procedure; f = .src"/"arg(1); t = .stream~new(f); t~open("write replace"); do l over arg(2); t~lineOut(l); end; t~close; r = .s~attach(.j, f, "L"); call SysFileDelete f; return r~makeString("L", "0A"x)
shown: procedure; o = .j~do(arg(1)); return o~text
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refusal: procedure; c = arg(1); o = .j~do(c); m = "nothing"; if o~message \== .nil then m = o~message~id; call check "  " || arg(2) || ":" c, m == arg(2), c "->" o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
rpg: procedure
  l = "     C"~left(25) || arg(1)~left(10) || arg(2); if arg(1) == "DSPLY" then l = "     C     "~left(11) || arg(2)~left(14) || "DSPLY"
  if arg(3, "E") then l = l~left(74) || arg(3)
  return l
::requires "As400System.cls"
