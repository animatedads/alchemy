#!/usr/bin/env rexx
/* test_host.rex - the hooks by which a host system (AlchemyOS4, a bench)     */
/* makes PL/I one of its languages: check, arguments of the main procedure,   */
/* CALL of a program of the host, files opened on demand, records in EBCDIC.  */
/* Asked for by lane as400-platform, REQ-00016445.                            */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2).                          */
/* The package folder src must be on REXX_PATH. Exit 0 only if all pass.      */
signal on syntax name failed
fails = 0
nl = "0A"x

call progress "host: check parses and runs nothing"
good = .array~of(" P: PROC(A, N) OPTIONS(MAIN);", "   DCL A CHAR(*), N FIXED DEC(5);", "   DCL STOCK FILE RECORD INPUT;", "   DCL TAXCALC ENTRY EXTERNAL;", "   DCL Q PIC'ZZ9';", "   PUT LIST('RAN');", " END P;")
e = .PlEngine~new
r = e~check(good)
call check r["outcome"] == "CHECKED", "a good source is CHECKED, got" r["outcome"] r["what"]
call check r["main"] == "P" & r["parameters"]~items = 2, "main procedure and its parameters are told"
call check r["files"]~hasItem("STOCK"), "the declared file is told"
call check r["externals"]~hasItem("TAXCALC"), "the external entry is told"
r = e~check(" P: PROC OPTIONS(MAIN);" || nl || "   X = (1 + ;" || nl || " END P;")
call check r["outcome"] == "REFUSE" & r["code"] == "SYNTAX" & r["line"] = 2, "a bad source is REFUSE SYNTAX at line 2:" r["outcome"] r["code"] r["line"]
r = e~check(" P: PROC OPTIONS(MAIN);" || nl || "   DCL Q PIC'9Q9';" || nl || " END P;")
call check r["outcome"] == "REFUSE" & r["code"] == "PICTURE", "a bad picture is refused by check"
e2 = .PlEngine~new
e2~dialect = .PlDialectF~new
r = e2~check(" P: PROC OPTIONS(MAIN);" || nl || "   DO I = 1 TO 3; LEAVE; END;" || nl || " END P;")
call check r["outcome"] == "REFUSE" & r["code"] == "FLAVOUR", "check asks the flavour"

call progress "host: the compiler options of one source are not those of the next"
e3 = .PlEngine~new
given = .PlDialectEnterpriseZos~new
e3~dialect = given
plain = " M: PROC OPTIONS(MAIN); PUT LIST(LENGTH('A')); END M;"
first = e3~run(plain)["output"]
own = e3~run("*PROCESS BIFPREC(31) PREFIX(SIZE);" || nl || plain)["output"]
call check own~length = first~length + 5, "BIFPREC(31) in the source is taken:" own~length first~length
call check e3~run(plain)["output"] == first, "the next source has the options of the caller again"
call check e3~dialect == given, "and the engine the flavour that the caller gave"
r = e3~check("*PROCESS LIMITS(FIXEDDEC(15,15));" || nl || plain)
call check e3~run(plain)["output"] == first, "after check too"

call progress "host: a source given as an array of lines runs"
r = e~run(.array~of(" P: PROC OPTIONS(MAIN);", "   PUT LIST('FROM AN ARRAY');", " END P;"))
call check r["outcome"] == "RETURN" & r["output"] == "FROM AN ARRAY", "array source:" r["outcome"] r["what"]

call progress "host: arguments of the main procedure, in and back"
src = " P: PROC(NAME, COUNT, CODE) OPTIONS(MAIN);"       || nl ||,
      "   DCL NAME CHAR(*), COUNT FIXED DEC(5), CODE CHAR(3);" || nl ||,
      "   PUT LIST(LENGTH(NAME), COUNT);"               || nl ||,
      "   COUNT = COUNT * 2;"                           || nl ||,
      "   CODE = 'OK';"                                 || nl ||,
      " END P;"
r = e~run(src, "", .array~of("HENDERSON", "21", ""))
call check r["outcome"] == "RETURN", "run with arguments:" r["outcome"] r["what"]
call check r["args"][1] == "HENDERSON" & r["args"][2] = 42 & r["args"][3] == "OK ", "arguments come back changed:" r["args"]~makeString("L", "|")
r = e~run(src, "", .array~of("A"))
call check r["outcome"] == "REFUSE" & r["code"] == "ARGUMENTS", "a wrong number of arguments is refused"

call progress "host: CALL of a program of the host"
src = " P: PROC OPTIONS(MAIN);"                          || nl ||,
      "   DCL TAXCALC ENTRY EXTERNAL;"                   || nl ||,
      "   DCL GROSS FIXED DEC(7,2) INIT(1000);"          || nl ||,
      "   DCL TAX FIXED DEC(7,2) INIT(0);"               || nl ||,
      "   CALL TAXCALC(GROSS, TAX, 'UK');"               || nl ||,
      "   PUT LIST(TAX);"                                || nl ||,
      "   CALL NOSUCH(GROSS);"                           || nl ||,
      " END P;"
e = .PlEngine~new
h = .Host~new
e~commander = h
r = e~run(src)
call check h~calls[1] == "TAXCALC 1000|0|UK", "the host saw the call and the values:" h~calls[1]
call check r["output"]~strip == "200.00", "what the host changed is stored back:" r["output"]
call check r["outcome"] == "REFUSE" & r["code"] == "UNKNOWN" & r["line"] = 7, "a program the host has not is refused:" r["outcome"] r["code"] r["line"]

call progress "host: files on demand; a program reads what it wrote"
src = " P: PROC OPTIONS(MAIN);"                          || nl ||,
      "   DCL WORK FILE RECORD;"                         || nl ||,
      "   DCL PAX FILE RECORD INPUT;"                    || nl ||,
      "   DCL R CHAR(4), MORE BIT(1) INIT('1'B);"        || nl ||,
      "   ON ENDFILE(PAX) MORE = '0'B;"                  || nl ||,
      "   ON ENDFILE(WORK) MORE = '0'B;"                 || nl ||,
      "   OPEN FILE(WORK) OUTPUT;"                       || nl ||,
      "   READ FILE(PAX) INTO(R);"                       || nl ||,
      "   DO WHILE(MORE);"                               || nl ||,
      "     WRITE FILE(WORK) FROM(R);"                   || nl ||,
      "     READ FILE(PAX) INTO(R);"                     || nl ||,
      "   END;"                                          || nl ||,
      "   CLOSE FILE(WORK), FILE(PAX);"                  || nl ||,
      "   OPEN FILE(WORK) INPUT;"                        || nl ||,
      "   MORE = '1'B;"                                  || nl ||,
      "   READ FILE(WORK) INTO(R);"                      || nl ||,
      "   DO WHILE(MORE);"                               || nl ||,
      "     PUT LIST(R);"                                || nl ||,
      "     READ FILE(WORK) INTO(R);"                    || nl ||,
      "   END;"                                          || nl ||,
      " END P;"
e = .PlEngine~new
h = .Host~new
h~store["PAX"] = .array~of("1D  ", "2A  ")
e~fileHost = h
r = e~run(src)
call check r["outcome"] == "RETURN", "files on demand:" r["outcome"] r["what"]
call check r["output"]~space(1) == "1D 2A", "the program read back what it wrote:" r["output"]
call check h~log~makeString("L", " ") == "open:WORK:OUTPUT open:PAX:INPUT close:WORK:OUTPUT:2: close:PAX:INPUT:: open:WORK:INPUT close:WORK:INPUT::RETURN", "the host was asked in order:" h~log~makeString("L", " ")
e = .PlEngine~new
e~fileHost = .Host~new
r = e~run(src)
call check r["outcome"] == "CONDITION" & r["name"] == "UNDEFINEDFILE:PAX", "a file the host has not raises UNDEFINEDFILE:" r["outcome"] r["name"]
call progress "host: without a host object the same program runs from datasets"
e = .PlEngine~new
e~datasets["PAX"] = .array~of("1D  ", "2A  ")
r = e~run(src)
call check r["output"]~space(1) == "1D 2A" & r["files"]["WORK"]~items = 2, "datasets and r[files] as before"

call progress "host: records with CHARACTER and PICTURE as EBCDIC bytes"
src = " P: PROC OPTIONS(MAIN);"                          || nl ||,
      "   DCL 1 REC, 2 SEAT CHAR(2), 2 AGE PIC'99', 2 FARE FIXED DEC(5,2);" || nl ||,
      "   DCL (PAX, OUT) FILE RECORD;"                   || nl ||,
      "   READ FILE(PAX) INTO(REC);"                     || nl ||,
      "   PUT LIST(SEAT, AGE + 1, FARE);"                || nl ||,
      "   AGE = AGE + 1;"                                || nl ||,
      "   WRITE FILE(OUT) FROM(REC);"                    || nl ||,
      "   READ FILE(PAX) INTO(REC);"                     || nl ||,
      "   PUT LIST(AGE - 1);"                              || nl ||,
      " END P;"
e = .PlEngine~new
e~dialect = .PlDialectEnterpriseZos~new
e~dialect~ebcdicRecords = .true
e~datasets["PAX"] = .array~of("F1C4F0F912345C"x, "F1C4C1F912345C"x)
r = e~run(src)
call check r["output"]~space(1) == "1D 10 123.45", "an EBCDIC record is read:" r["output"]
call check r["files"]["OUT"][1]~c2x == "F1C4F1F012345C", "and written as EBCDIC:" r["files"]["OUT"][1]~c2x
call check r["outcome"] == "CONDITION" & r["name"] == "CONVERSION", "a picture field with a letter (X'C1F9') raises CONVERSION at its use:" r["outcome"] r["name"] r["what"]

call progress "host: keyed and UPDATE files, one record at a time through the host"
src = " P: PROC OPTIONS(MAIN);"                          || nl ||,
      "   DCL PAX FILE RECORD KEYED;"                    || nl ||,
      "   DCL 1 R, 2 SEAT CHAR(3), 2 NAME CHAR(6);"      || nl ||,
      "   DCL MORE BIT(1) INIT('1'B);"                   || nl ||,
      "   ON ENDFILE(PAX) MORE = '0'B;"                  || nl ||,
      "   ON KEY(PAX) PUT SKIP LIST('KEY', ONCODE(), ONKEY());" || nl ||,
      "   OPEN FILE(PAX) UPDATE; READ FILE(PAX) INTO(R) KEY('02A');" || nl ||,
      "   PUT SKIP LIST(SEAT, NAME);"                    || nl ||,
      "   NAME = 'MOVED';"                               || nl ||,
      "   REWRITE FILE(PAX) FROM(R);"                    || nl ||,
      "   READ FILE(PAX) INTO(R) KEY('99Z') OPTIONS(KEYSEARCH(EQLAFT) RECORD('PAXREC'));" || nl ||,
      "   DELETE FILE(PAX) KEY('01D');"                  || nl ||,
      "   SEAT = '03C'; NAME = 'NEW';"                   || nl ||,
      "   WRITE FILE(PAX) FROM(R) KEYFROM(SEAT);"        || nl ||,
      "   WRITE FILE(PAX) FROM(R) KEYFROM(SEAT);"        || nl ||,
      "   CLOSE FILE(PAX);"                              || nl ||,
      "   OPEN FILE(PAX) INPUT;"                         || nl ||,
      "   READ FILE(PAX) INTO(R);"                       || nl ||,
      "   DO WHILE(MORE);"                               || nl ||,
      "     PUT SKIP LIST(SEAT || NAME);"                || nl ||,
      "     READ FILE(PAX) INTO(R);"                     || nl ||,
      "   END;"                                          || nl ||,
      " END P;"
e = .PlEngine~new
e~dialect = .PlDialectEnterpriseZos~new
e~dialect~ebcdicRecords = .true
k = .KeyedHost~new(e~dialect)
k~put("01D", "ALFIE")
k~put("02A", "GRACE")
e~fileHost = k
r = e~run(src)
call check r["outcome"] == "RETURN", "record at a time:" r["outcome"] r["what"]
flat = r["output"]~translate(" ", "0A"x)~space(1)
call check flat == "02A GRACE KEY 51 99Z KEY 52 03C 02AMOVED 03CNEW", "the program saw the host's records and its own changes:" flat
call check k~log~makeString("L", " ") == "open:UPDATE readKey:02A rewrite:02A readKey:99Z delete:01D write:03C write:03C close open:INPUT readNext readNext readNext close", "the host saw each operation:" k~log~makeString("L", " ")
call check k~keys == "02A 03C", "the host's file holds what the program left:" k~keys
/* REGIONAL(1) held by the host: it must say which region it gave (wrong in v0.92) */
src = " P: PROC OPTIONS(MAIN);" || nl ||,
      " DCL F FILE RECORD KEYED ENV(REGIONAL(1)), R CHAR(4), K CHAR(8), V CHAR(8) VARYING;" || nl ||,
      " OPEN FILE(F) SEQUENTIAL INPUT;" || nl ||,
      " READ FILE(F) INTO(R) KEYTO(K); PUT LIST(R, K); READ FILE(F) INTO(R) KEYTO(V); PUT LIST(R, V);" || nl ||,
      " END P;"
do h over .array~of(.RegionHostTold~new, .RegionHost~new)
  e = .PlEngine~new
  e~dialect = .PlDialectEnterpriseZos~new
  e~fileHost = h
  r = e~run(src)
  if h~hasMethod("regionOf") then call check r["output"]~space(1) == "REC1 00000000 REC2 1", "the region the host names:" r["output"]~space(1) r["what"]
  else call check r["outcome"] == "REFUSE", "a host that cannot name the region is refused:" r["outcome"] r["what"]
end
/* REGIONAL(3): the data set that is handed over has all its tracks, each record with its key in front; and it can be given again */
src = " P: PROC OPTIONS(MAIN); DCL F FILE RECORD KEYED ENV(F(3) REGIONAL(3)), R CHAR(3) INIT('ONE'); OPEN FILE(F) SEQUENTIAL OUTPUT; WRITE FILE(F) FROM(R) KEYFROM('AAAA       1'); END P;"
e = .PlEngine~new
e~dialect = .PlDialectF~new
call check e~regional("F", 4, 2, 3) == "", "the disk of a REGIONAL file is taken"
call check e~regional("F", 0, 2, 3) \== "", "a recorded key of no characters is refused"
r = e~run(src)
d = r["files"]["F"]
call check d~items = 6 & d[3] == "AAAAONE" & d[1]~left(1) == "FF"x & d[6]~left(1) == "FF"x, "six records on three tracks, five of them dummies:" d~items
e = .PlEngine~new
e~dialect = .PlDialectF~new
e~regional("F", 4, 2, 3)
e~datasets["F"] = d
r = e~run(" P: PROC OPTIONS(MAIN); DCL F FILE RECORD KEYED ENV(F(3) REGIONAL(3)), R CHAR(3); OPEN FILE(F) DIRECT INPUT; READ FILE(F) INTO(R) KEY('AAAA       0'); PUT LIST(R); END P;")
call check r["output"]~strip == "ONE", "the same data set read by another program:" r["output"]~strip r["what"]
call check k~lastOptions == "KEYSEARCH ( EQLAFT ) RECORD ( PAXREC )", "OPTIONS(...) is handed to the host as text:" k~lastOptions
call check r["files"]~items = 0, "nothing is handed over in r[files] for a record-at-a-time file"

call progress "host: zoned fields with the sign in the last digit (PICTURE R), asked in REQ-00016593"
src = .array~of(" P: PROC OPTIONS(MAIN);",,
  "   DCL OUT FILE RECORD OUTPUT;",,
  "   DCL IN FILE RECORD INPUT;",,
  "   DCL 1 REC, 2 A PICTURE '99R', 2 B PICTURE '999V9R';",,
  "   DCL 1 GOT, 2 A PICTURE '99R', 2 B PICTURE '999V9R';",,
  "   DCL TEXT CHARACTER(12);",,
  "   REC.A = -12; REC.B = 12.34;",,
  "   WRITE FILE(OUT) FROM(REC);",,
  "   READ FILE(IN) INTO(GOT);",,
  "   PUT STRING(TEXT) EDIT(GOT.A, GOT.B * 100) (F(4), F(8));",,
  "   CALL SHOW(TEXT);",,
  " END P;")
e = .PlEngine~new
e~dialect = .PlDialectEnterpriseZos~new
e~dialect~ebcdicRecords = .true
e~datasets["IN"] = .array~of("F3F2D1F0F0F0F5D5"x)
h = .Host~new
e~commander = h
r = e~run(src)
call check r["outcome"] == "RETURN", "PICTURE R:" r["outcome"] r["code"] r["what"]
call check r["files"]["OUT"][1]~c2x == "F0F1D2F0F1F2F3F4", "-12 in '99R' is F0F1D2 and 12.34 in '999V9R' is F0F1F2F3F4:" r["files"]["OUT"][1]~c2x
call check h~calls[1]~space(1) == "SHOW -321 -55", "F3F2D1 is read as -321 and F0F0F0F5D5 as -0.55:" h~calls[1]
e~dialect = .PlDialectAs400~new
r = e~check(.array~of(" P: PROC OPTIONS(MAIN);", "   DCL A PICTURE '99R';", "   A = -1;", " END P;"))
call check r["outcome"] == "CHECKED", "the as400 flavour takes PICTURE '99R':" r["outcome"] r["what"]
e = .PlEngine~new
e~dialect = .PlDialectEnterpriseZos~new
e~dialect~ebcdicRecords = .true
e~datasets["IN"] = .array~of("F3F2C1F0F0F0F5D5"x)
r = e~run(src)
call check r["outcome"] == "CONDITION" & r["name"] == "CONVERSION", "a last byte C1 is no value of '99R' and raises CONVERSION:" r["outcome"] r["name"]

call progress "host: readNext answers KEY; describe tells the attributes; a called program ends with an escape message"
src = .array~of(" P: PROC OPTIONS(MAIN);",,
  "   DCL PAX FILE RECORD INPUT SEQUENTIAL KEYED ENVIRONMENT(INDEXED BLKSIZE(80));",,
  "   DCL REC CHARACTER(9);",,
  "   DCL (ONCODE, ONFILE) BUILTIN;",,
  "   DCL TEXT CHARACTER(20);",,
  "   ON KEY(PAX) BEGIN;",,
  "     PUT STRING(TEXT) EDIT('KEY', ONCODE, ONFILE) (A, F(4), X(1), A);",,
  "     CALL SHOW(TEXT);",,
  "   END;",,
  "   ON ERROR BEGIN;",,
  "     PUT STRING(TEXT) EDIT('ERROR', ONCODE) (A, F(6));",,
  "     CALL SHOW(TEXT);",,
  "     GO TO DONE;",,
  "   END;",,
  "   READ FILE(PAX) INTO(REC) KEY('02A');",,
  "   READ FILE(PAX) INTO(REC) OPTIONS(POSITION(NXTEQL));",,
  "   CALL SHOW(REC);",,
  "   READ FILE(PAX) INTO(REC) OPTIONS(POSITION(NXTEQL));",,
  "   CALL BROKEN;",,
  " DONE:",,
  " END P;")
e = .PlEngine~new
e~dialect = .PlDialectEnterpriseZos~new
e~dialect~ebcdicRecords = .true
k = .KeyedHost~new(e~dialect)
k~put("02A", "GRACE")
k~put("02B", "HOPPER")
k~put("03C", "ADA")
e~fileHost = k
h = .Host~new
h~escape = "BROKEN"
e~commander = h
r = e~run(src)
call check r["outcome"] == "RETURN", "readNext KEY and ESCAPE:" r["outcome"] r["code"] r["what"]
call check k~described == "PAX PAX RECORD INPUT SEQUENTIAL KEYED / INDEXED BLKSIZE ( 80 )", "describe tells attributes and ENVIRONMENT:" k~described
call check h~calls~makeString("L", "|")~space(1) == "SHOW 02BHOPPER|SHOW KEY 51 PAX |BROKEN |SHOW ERROR 9000", "the next record with the same key, then KEY 51, then ERROR 9000:" h~calls~makeString("L", "|")~space(1)

/* EXEC SQL: the host is asked with ? for the host variables, the values apart */
call progress "host: EXEC SQL"
e = .PlEngine~new
db = .Database~new
e~sqlHost = db
r = e~run(" M: PROC OPTIONS(MAIN); EXEC SQL INCLUDE SQLCA; DCL X CHAR(4) VARYING INIT('it''s'), N FIXED DEC(5,2) INIT(2.50), I FIXED BIN(15) INIT(-1);" || "0A"x ||,
          " EXEC SQL DECLARE C CURSOR FOR SELECT A FROM T WHERE B = :X AND C = :N; EXEC SQL OPEN C; EXEC SQL FETCH C INTO :X; EXEC SQL FETCH C INTO :X;" || "0A"x ||,
          " EXEC SQL UPDATE T SET D = :N:I WHERE CURRENT OF C; PUT LIST(X, SQLERRD(3)); END M;")
call check r["outcome"] == "RETURN", "EXEC SQL with a host returns, got" r["outcome"]
call check db~asked~items = 2, "the host was asked twice:" db~asked~items
call check db~asked[1] == "SELECT A FROM T WHERE B = ? AND C = ?/it's 2.5/CHARACTER(4) VARYING FIXED DECIMAL(5,2)/0", "OPEN asked:" db~asked[1]
call check db~asked[2] == "UPDATE T SET D = ? WHERE CURRENT OF C/NIL/FIXED DECIMAL(5,2)/2", "CURRENT OF asked:" db~asked[2]
call check r["output"]~pos("two") > 0, "the second row was fetched"
call check r["sql"]~items = 2, "the result lists what was asked"

if fails = 0 then call progress "PASS host"
else call progress "FAIL host:" fails "check(s) failed"
exit (fails > 0)

check: procedure expose fails
  use arg ok, label
  if \ok then do
    fails = fails + 1
    call progress "FAIL" label
  end
  return

failed:
  say "test_host: failed, rc="rc "sigl="sigl "condition("condition("C")")" condition("D")
  exit 4

::requires "PlEngine.cls"

/* a host: it has one program, TAXCALC, and keeps files in a directory */
::class Database
::attribute asked
::method init
  expose asked
  asked = .array~new
::method sql
  expose asked
  use arg text, values, info
  v = ""
  do x over values
    if x == .nil then v = v "NIL"
    else v = v x
  end
  asked~append(text"/"v~strip"/"info["TYPES"]~makeString("L", " ")"/"info["POSITION"])
  a = .directory~new
  a["CODE"] = 0
  a["COUNT"] = 1
  a["ROWS"] = .array~of(.array~of("one"), .array~of("two"))
  return a

::class Host
::attribute calls
::attribute log
::attribute store
::attribute escape
::method init
  expose calls log store escape
  escape = ""
  calls = .array~new
  log = .array~new
  store = .directory~new
::method callProgram
  expose calls escape
  use arg name, values
  calls~append(name values~makeString("L", "|"))
  if name == "SHOW" then return .true
  if name == escape then return "ESCAPE CPF9898 IT BROKE"
  if name \== "TAXCALC" then return .false
  values[2] = values[1] * 0.2
  return .true
::method open
  expose log store
  use arg name, title, mode, kind
  log~append("open:"title":"mode)
  if mode == "OUTPUT" then return .array~new
  return store[title]
::method close
  expose log store
  use arg name, title, mode, kind, data, ended
  n = ""
  if data \== .nil then do
    n = data~items
    store[title] = data
  end
  log~append("close:"title":"mode":"n":"ended)

/* the same for a REGIONAL(1) file: three regions, one record at a time */
::class RegionHost
::attribute pos
::method init
  expose pos
  pos = 0
::method open
  return "RECORD-AT-A-TIME"
::method close
::method readNext
  expose pos
  pos = pos + 1
  if pos > 3 then return .nil
  return "REC"pos
::method readKey
  expose pos
  use arg name, key
  if key~strip > 2 then return .nil
  pos = key~strip + 1
  return "REC"pos
::class RegionHostTold subclass RegionHost
::method regionOf
  return self~pos - 1

/* a host that keeps a keyed file itself, in EBCDIC, and gives one record at a time */
::class KeyedHost
::attribute log
::attribute lastOptions
::attribute described
::method describe
  expose described
  use arg name, title, attributes, environment
  described = name title attributes "/" environment
::method init
  expose log recs dialect pos lastKey lastOptions described
  use arg dialect
  described = ""
  lastOptions = ""
  log = .array~new
  recs = .directory~new
  pos = 0
  lastKey = ""
::method put
  expose recs dialect
  use arg key, name
  recs[key] = dialect~toRecord(key || name~left(6))
::method keys
  expose recs
  return recs~allIndexes~sort~makeString("L", " ")
::method open
  expose log pos
  use arg name, title, mode, kind
  log~append("open:"mode)
  pos = 0
  return "RECORD-AT-A-TIME"
::method close
  expose log
  use arg name, title, mode, kind, data, ended
  log~append("close")
::method readKey
  expose log recs dialect lastKey pos lastOptions
  use arg name, key, options = .nil
  if options \== .nil then lastOptions = options
  k = dialect~fromRecord(key)
  log~append("readKey:"k)
  if \recs~hasIndex(k) then return .nil
  lastKey = k
  pos = recs~allIndexes~sort~index(k)
  return recs[k]
::method readNext
  expose log recs pos lastKey
  use arg name, options = .nil
  log~append("readNext")
  order = recs~allIndexes~sort
  pos = pos + 1
  if pos > order~items then return .nil
  /* NXTEQL: the next record only if its key begins as the last one did */
  if options \== .nil then if options~pos("NXTEQL") > 0 then if order[pos]~left(2) \== lastKey~left(2) then do
    pos = pos - 1
    return "KEY"
  end
  lastKey = order[pos]
  return recs[lastKey]
::method rewrite
  expose log recs dialect lastKey
  use arg name, record, key
  k = lastKey
  if key \== .nil then k = dialect~fromRecord(key)
  log~append("rewrite:"k)
  if \recs~hasIndex(k) then return .false
  recs[k] = record
  return .true
::method delete
  expose log recs dialect lastKey
  use arg name, key
  k = lastKey
  if key \== .nil then k = dialect~fromRecord(key)
  log~append("delete:"k)
  if \recs~hasIndex(k) then return .false
  recs~remove(k)
  return .true
::method write
  expose log recs dialect
  use arg name, record, key
  k = dialect~fromRecord(key)
  log~append("write:"k)
  if recs~hasIndex(k) then return .false
  recs[k] = record
  return .true
::requires "PlProgress.cls"
