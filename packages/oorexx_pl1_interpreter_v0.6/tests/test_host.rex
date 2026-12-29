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

say time() "host: check parses and runs nothing"
good = .array~of(" P: PROC(A, N) OPTIONS(MAIN);", "   DCL A CHAR(*), N FIXED DEC(5);", "   DCL STOCK FILE RECORD INPUT;", "   DCL TAXCALC ENTRY EXTERNAL;", "   DCL Q PIC'ZZ9';", "   PUT LIST('RAN');", " END P;")
e = .PlEngine~new
r = e~check(good)
call check r["outcome"] == "CHECKED", "a good source is CHECKED, got" r["outcome"] r["what"]
call check r["main"] == "P" & r["parameters"]~items = 2, "main procedure and its parameters are told"
call check r["files"]~hasItem("STOCK"), "the declared file is told"
call check r["externals"]~hasItem("TAXCALC"), "the external entry is told"
r = e~check(" P: PROC OPTIONS(MAIN);" || nl || "   X = (1 + ;" || nl || " END P;")
call check r["outcome"] == "REFUSE" & r["code"] == "SYNTAX" & r["line"] = 2, "a bad source is REFUSE SYNTAX at line 2:" r["outcome"] r["code"] r["line"]
r = e~check(" P: PROC OPTIONS(MAIN);" || nl || "   DCL Q PIC'9K9';" || nl || " END P;")
call check r["outcome"] == "REFUSE" & r["code"] == "PICTURE", "a bad picture is refused by check"
e2 = .PlEngine~new
e2~dialect = .PlDialectF~new
r = e2~check(" P: PROC OPTIONS(MAIN);" || nl || "   DO I = 1 TO 3; LEAVE; END;" || nl || " END P;")
call check r["outcome"] == "REFUSE" & r["code"] == "FLAVOUR", "check asks the flavour"

say time() "host: a source given as an array of lines runs"
r = e~run(.array~of(" P: PROC OPTIONS(MAIN);", "   PUT LIST('FROM AN ARRAY');", " END P;"))
call check r["outcome"] == "RETURN" & r["output"] == "FROM AN ARRAY", "array source:" r["outcome"] r["what"]

say time() "host: arguments of the main procedure, in and back"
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

say time() "host: CALL of a program of the host"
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

say time() "host: files on demand; a program reads what it wrote"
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
say time() "host: without a host object the same program runs from datasets"
e = .PlEngine~new
e~datasets["PAX"] = .array~of("1D  ", "2A  ")
r = e~run(src)
call check r["output"]~space(1) == "1D 2A" & r["files"]["WORK"]~items = 2, "datasets and r[files] as before"

say time() "host: records with CHARACTER and PICTURE as EBCDIC bytes"
src = " P: PROC OPTIONS(MAIN);"                          || nl ||,
      "   DCL 1 REC, 2 SEAT CHAR(2), 2 AGE PIC'99', 2 FARE FIXED DEC(5,2);" || nl ||,
      "   DCL (PAX, OUT) FILE RECORD;"                   || nl ||,
      "   READ FILE(PAX) INTO(REC);"                     || nl ||,
      "   PUT LIST(SEAT, AGE + 1, FARE);"                || nl ||,
      "   AGE = AGE + 1;"                                || nl ||,
      "   WRITE FILE(OUT) FROM(REC);"                    || nl ||,
      "   READ FILE(PAX) INTO(REC);"                     || nl ||,
      "   PUT LIST(AGE);"                                || nl ||,
      " END P;"
e = .PlEngine~new
e~dialect = .PlDialectEnterpriseZos~new
e~dialect~ebcdicRecords = .true
e~datasets["PAX"] = .array~of("F1C4F0F912345C"x, "F1C4C1F912345C"x)
r = e~run(src)
call check r["output"]~space(1) == "1D 10 123.45", "an EBCDIC record is read:" r["output"]
call check r["files"]["OUT"][1]~c2x == "F1C4F1F012345C", "and written as EBCDIC:" r["files"]["OUT"][1]~c2x
call check r["outcome"] == "CONDITION" & r["name"] == "CONVERSION", "a picture field with a letter (X'C1F9') raises CONVERSION at its use:" r["outcome"] r["name"] r["what"]

say time() "host: keyed and UPDATE files, one record at a time through the host"
src = " P: PROC OPTIONS(MAIN);"                          || nl ||,
      "   DCL PAX FILE RECORD KEYED UPDATE;"             || nl ||,
      "   DCL 1 R, 2 SEAT CHAR(3), 2 NAME CHAR(6);"      || nl ||,
      "   DCL MORE BIT(1) INIT('1'B);"                   || nl ||,
      "   ON ENDFILE(PAX) MORE = '0'B;"                  || nl ||,
      "   ON KEY(PAX) PUT SKIP LIST('KEY', ONCODE(), ONKEY());" || nl ||,
      "   READ FILE(PAX) INTO(R) KEY('02A');"            || nl ||,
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
call check k~lastOptions == "KEYSEARCH ( EQLAFT ) RECORD ( PAXREC )", "OPTIONS(...) is handed to the host as text:" k~lastOptions
call check r["files"]~items = 0, "nothing is handed over in r[files] for a record-at-a-time file"

if fails = 0 then say time() "PASS host"
else say time() "FAIL host:" fails "check(s) failed"
exit (fails > 0)

check: procedure expose fails
  use arg ok, label
  if \ok then do
    fails = fails + 1
    say "FAIL" label
  end
  return

failed:
  say "test_host: failed, rc="rc "sigl="sigl "condition("condition("C")")" condition("D")
  exit 4

::requires "PlEngine.cls"

/* a host: it has one program, TAXCALC, and keeps files in a directory */
::class Host
::attribute calls
::attribute log
::attribute store
::method init
  expose calls log store
  calls = .array~new
  log = .array~new
  store = .directory~new
::method callProgram
  expose calls
  use arg name, values
  calls~append(name values~makeString("L", "|"))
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

/* a host that keeps a keyed file itself, in EBCDIC, and gives one record at a time */
::class KeyedHost
::attribute log
::attribute lastOptions
::method init
  expose log recs dialect pos lastKey lastOptions
  use arg dialect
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
  use arg name
  log~append("readNext")
  order = recs~allIndexes~sort
  pos = pos + 1
  if pos > order~items then return .nil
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
