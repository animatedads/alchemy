#!/usr/bin/env rexx
/* test_coverage.rex - how much of Enterprise PL/I is there.                  */
/* Architecture: Tom Dyer. Code: Claude (Sonnet 5.6).                         */
/*                                                                            */
/*   rexx tests/test_coverage.rex [--write]                                   */
/* It fails when any call makes the interpreter itself fail.                  */
/* The built-in names are those of the contents pages of IBM Enterprise PL/I  */
/* for z/OS 5.3 Language Reference (SC27-8940), tests/ibm_builtins.txt. Each  */
/* is called in small programs with several lists of arguments. RUNS: one of  */
/* them ran to its end. KNOWN: the name is taken as a built-in but none of    */
/* the lists ran. NOT THERE: refused as unknown. A RUNS says the call is      */
/* accepted, not that every argument form or value is right. Statements are   */
/* one small program each. tests/coverage.txt is written.                     */
signal on syntax name failed
parse source . . me
here = me~left(me~lastPos("/"))
names = .stream~new(here"ibm_builtins.txt")~arrayIn
call time "R"
say time() "coverage:" names~items "built-in names"
head = " T: PROCEDURE OPTIONS(MAIN);" || "0A"x ||,
  "   DCL A(3) FIXED BIN(31) INIT(1,2,3), C(3) BIT(1) INIT('1'B,'0'B,'1'B), S CHAR(10) INIT('abc'), D CHAR(8) INIT('20000101');" || "0A"x ||,
  "   DCL B BIT(8) INIT('10100000'B), X FLOAT BIN(53) INIT(0.5), Y FLOAT DEC(16) INIT(2), F FIXED DEC(5,2) INIT(1.25), N FIXED BIN(31) INIT(2);" || "0A"x ||,
  "   DCL P POINTER, V CHAR(20) VARYING INIT('abc'), CT CHAR(4) CONTROLLED; P = ADDR(N); ALLOCATE CT; CT = 'ab';" || "0A"x
tail = "0A"x || " END T;" || "0A"x
lists = .array~of("", "1", "1,2", "S", "S,1", "S,'a'", "S,1,2", "A", "C", "B", "X", "Y", "F", "N", "V", "CT", "P", "P,1", "P,P",,
  "A,1", "1,2,3", "0.5", "1,2,3,4", "F,5,2", "1,2,5,0", "S,'a','b'", "S,'ab',V", "B,B", "B,B,'0110'B", "'1'B,1,2", "D,'YYYYMMDD'", "152385",,
  "13166064000", "SYSPRINT", "Y,1", "B,1", "N,1,2", "S,S", "S,S,S", "A,N", "N,A")
crashes = .array~new
runs = .array~new
known = .array~new
absent = .array~new
do name over names
  verdict = "ABSENT"
  why = ""
  /* a name that is unknown with one argument is unknown with any: PLI names are also CALLed */
  if name~left(3) \== "PLI" then do
    r = .PlEngine~new~run(head || "   PUT LIST("name"(1));" || tail, "")
    if r["outcome"] == "REFUSE" & r["code"] == "UNKNOWN" then do
      absent~append(name)
      iterate
    end
  end
  do list over lists
    calls = .array~of("   PUT LIST("name"("list"));")
    if name~left(3) == "PLI" then calls~append("   CALL" name"("list");")
    calls~append("   P =" name"("list"); IF P = SYSNULL() THEN; ")
    do c over calls
      r = .PlEngine~new~run(head || c || tail, "")
      o = r["outcome"]
      /* a failure of the interpreter itself is never coverage: say so and count it */
      if o == "INTERNAL" then do
        crashes~append(name"("list")")
        iterate
      end
      if o == "RETURN" | o == "STOP" then verdict = "RUNS"
      else if \(o == "REFUSE" & r["code"] == "UNKNOWN") then do
        if verdict == "ABSENT" then verdict = "KNOWN"
        why = o r["code"] r["name"]
      end
      if verdict == "RUNS" then leave
    end
    if verdict == "RUNS" then leave
  end
  select
    when verdict == "RUNS" then runs~append(name)
    when verdict == "KNOWN" then known~append(name)
    otherwise absent~append(name)
  end
end
say time() "built-ins done in" format(time("E"), , 1) "s"

stmts = .array~of(,
  .array~of("assignment", "N = 1;"),,
  .array~of("ALLOCATE", "DCL Z CHAR(1) CONTROLLED; ALLOCATE Z;"),,
  .array~of("ASSERT", "ASSERT TRUE(N = 2);"),,
  .array~of("ATTACH", "ATTACH Q THREAD(N); Q: PROCEDURE; END Q;"),,
  .array~of("BEGIN", "BEGIN; END;"),,
  .array~of("CALL", "CALL Q; Q: PROCEDURE; END Q;"),,
  .array~of("CANCEL THREAD", "CANCEL THREAD(N);"),,
  .array~of("CLOSE", "CLOSE FILE(SYSPRINT);"),,
  .array~of("DECLARE", "DCL Z FIXED;"),,
  .array~of("DEFAULT", "DEFAULT RANGE(Z) FIXED BINARY;"),,
  .array~of("DEFINE ALIAS", "DEFINE ALIAS LEN FIXED BIN(31);"),,
  .array~of("DEFINE ORDINAL", "DEFINE ORDINAL DAY (MON, TUE);"),,
  .array~of("DEFINE STRUCTURE", "DEFINE STRUCTURE 1 PT, 2 X FIXED BIN(31);"),,
  .array~of("DELAY", "DELAY(1);"),,
  .array~of("DELETE", "DCL K FILE RECORD KEYED ENV(INDEXED), Z CHAR(3) INIT('abc'), J CHAR(1) INIT('a'); OPEN FILE(K) OUTPUT; WRITE FILE(K) FROM(Z) KEYFROM(J); CLOSE FILE(K); OPEN FILE(K) UPDATE; DELETE FILE(K) KEY(J);"),,
  .array~of("DETACH", "DETACH THREAD(N);"),,
  .array~of("DISPLAY", "DISPLAY('a');"),,
  .array~of("DO", "DO N = 1 TO 2; END;"),,
  .array~of("ENTRY", "CALL E; Q: PROCEDURE; E: ENTRY; END Q;"),,
  .array~of("EXIT", "EXIT;"),,
  .array~of("FETCH", "FETCH Q;"),,
  .array~of("FLUSH", "FLUSH FILE(SYSPRINT);"),,
  .array~of("FORMAT", "PUT EDIT(N) (R(L)); L: FORMAT(F(3));"),,
  .array~of("FREE", "FREE CT;"),,
  .array~of("GET", "GET STRING('''abc''') LIST(V);"),,
  .array~of("GO TO", "GO TO L; L: ;"),,
  .array~of("IF", "IF N = 2 THEN N = 3; ELSE N = 4;"),,
  .array~of("ITERATE", "DO N = 1 TO 2; ITERATE; END;"),,
  .array~of("LEAVE", "DO N = 1 TO 2; LEAVE; END;"),,
  .array~of("LOCATE", "DCL O FILE RECORD OUTPUT, 1 R BASED(P), 2 Z CHAR(3); LOCATE R FILE(O); Z = 'a';"),,
  .array~of("null", ";"),,
  .array~of("ON", "ON ERROR SNAP; "),,
  .array~of("OPEN", "DCL O FILE STREAM OUTPUT; OPEN FILE(O);"),,
  .array~of("PACKAGE", ""),,
  .array~of("PROCEDURE", "Q: PROCEDURE; END Q;"),,
  .array~of("PUT", "PUT LIST(1);"),,
  .array~of("QUALIFY", "QUALIFY; END;"),,
  .array~of("READ", "DCL I FILE RECORD, Z CHAR(3) INIT('a'); WRITE FILE(I) FROM(Z); CLOSE FILE(I); OPEN FILE(I) INPUT; READ FILE(I) INTO(Z);"),,
  .array~of("REINIT", "DCL Z FIXED INIT(1); REINIT Z;"),,
  .array~of("RELEASE", "RELEASE Q;"),,
  .array~of("RESIGNAL", "ON ERROR BEGIN; ON ERROR SYSTEM; RESIGNAL; END;"),,
  .array~of("RETURN", "RETURN;"),,
  .array~of("REVERT", "ON ERROR SNAP; REVERT ERROR;"),,
  .array~of("REWRITE", "DCL I FILE RECORD SEQUENTIAL, Z CHAR(3) INIT('a'); OPEN FILE(I) OUTPUT; WRITE FILE(I) FROM(Z); CLOSE FILE(I); OPEN FILE(I) UPDATE; READ FILE(I) INTO(Z); REWRITE FILE(I) FROM(Z);"),,
  .array~of("SELECT / WHEN / OTHERWISE", "SELECT(N); WHEN(2) N = 1; OTHERWISE; END;"),,
  .array~of("SIGNAL", "ON CONDITION(Z) N = 1; SIGNAL CONDITION(Z);"),,
  .array~of("STOP", "STOP;"),,
  .array~of("WAIT", "WAIT THREAD(N);"),,
  .array~of("WRITE", "DCL O FILE RECORD OUTPUT, Z CHAR(3) INIT('a'); WRITE FILE(O) FROM(Z);"))
sRuns = .array~new
sNot = .array~new
do s over stmts
  text = head"   "s[2]tail
  if s[1] == "PACKAGE" then text = " K: PACKAGE EXPORTS(T);" || "0A"x || head || tail || " END K;" || "0A"x
  e = .PlEngine~new
  e~keyed("K", 1, 1)    /* the host says where the key of file K lies */
  e~library["Q"] = "Q: PROC; END Q;"   /* what FETCH Q may load */
  r = e~run(text, "")
  o = r["outcome"]
  if o == "RETURN" | o == "STOP" | o == "EXIT" then sRuns~append(s[1])
  else do
    extra = r["code"]
    if extra == .nil then extra = r["name"]
    sNot~append(s[1]" ("o extra")")
  end
end
out = .array~new
out~append("Enterprise PL/I coverage, workstation flavour, measured by tests/test_coverage.rex")
out~append("Built-in names in IBM's list:" names~items". Runs:" runs~items". Known, no call ran:" known~items". Not there:" absent~items".")
out~append("Statements:" stmts~items". Run:" sRuns~items". Not:" sNot~items".")
do pair over .array~of(.array~of("RUNS", runs), .array~of("KNOWN, NO CALL RAN", known), .array~of("NOT THERE", absent), .array~of("STATEMENTS THAT RUN", sRuns), .array~of("STATEMENTS THAT DO NOT", sNot))
  out~append("")
  out~append(pair[1]":")
  line = " "
  do n over pair[2]
    if line~length + n~length > 100 then do
      out~append(line)
      line = " "
    end
    line = line n","
  end
  out~append(line~strip("T", ","))
end
if .sysCArgs~hasItem("--write") then do
  f = .stream~new(here"coverage.txt")
  f~open("write replace")
  f~arrayOut(out)
  f~close
  say time() "written:" here"coverage.txt"
end
say "interpreter failures:" crashes~items crashes~makeString("L", " ")
say out[2]
say out[3]
if crashes~items > 0 then exit 1
exit 0
failed:
  say "test_coverage: line" sigl":" condition("O")~message
  exit 1
::requires "PlEngine.cls"
