#!/usr/bin/env rexx
/* test_bench.rex - stepping forward and back, breakpoints, stops, and a      */
/* program that waits for a person.                                           */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2).                          */
/* The package folder src must be on REXX_PATH. Exit 0 only if all pass.      */
signal on syntax name failed
fails = 0
nl = "0A"x
src = " T: PROC OPTIONS(MAIN);"                           || nl ||,
      "   DCL BALANCE FIXED DEC(7,2) INIT(100);"          || nl ||,
      "   DCL (I, D) FIXED BIN(15);"                      || nl ||,
      "   DO I = 1 TO 3;"                                 || nl ||,
      "     BALANCE = BALANCE - 30;"                      || nl ||,
      "     CALL SHOW(I);"                                || nl ||,
      "   END;"                                           || nl ||,
      "   D = 0;"                                         || nl ||,
      "   I = 10 / D;"                                    || nl ||,
      "   PUT SKIP LIST('NOT REACHED');"                  || nl ||,
      " SHOW: PROC(N);"                                   || nl ||,
      "   DCL N FIXED BIN(15);"                           || nl ||,
      "   PUT SKIP LIST('PASS', N, BALANCE);"             || nl ||,
      " END SHOW;"                                        || nl ||,
      " END T;"

call progress "bench: start, step forward, look at the frames"
e = .PlEngine~new
b = .PlBench~new(e, src)
r = b~start
call check r["outcome"] == "PAUSED" & r["why"] == "STEP" & r["line"] = 4 & b~at = 0, "start stops before the first statement, line 4:" r["outcome"] r["why"] r["line"] b~at
r = b~step
call check r["line"] = 5 & b~at = 1, "one step: the loop statement is done, line 5 is next:" r["line"] b~at
r = b~step(3)
call check r["line"] = 5 & r["vars"]["BALANCE"] = 70 & r["vars"]["I"] = 2, "three more steps: second pass, BALANCE 70, I 2:" r["line"] r["vars"]["BALANCE"] r["vars"]["I"]
r = b~step(2)
call check r["frames"]~items = 2 & r["frames"][1]["procedure"] == "SHOW" & r["frames"][1]["vars"]["N"] = 2 & r["frames"][2]["procedure"] == "T", "inside SHOW there are two frames, N is 2:" r["frames"]~items r["frames"][1]["procedure"]
call check r["output"]~pos("PASS") > 0 & r["output"]~countStr("PASS") = 1, "the output so far has one line"

call progress "bench: step back"
r = b~back(4)
call check b~at = 2 & r["vars"]["BALANCE"] = 70 & r["vars"]["I"] = 1 & r["output"] == "", "four steps back: BALANCE 70, I 1, nothing printed:" b~at r["vars"]["BALANCE"] r["vars"]["I"]
r = b~back(10)
call check b~at = 0 & r["line"] = 4, "back beyond the start stops at the start"

call progress "bench: breakpoint, then continue to the fault"
e~breakAt(13, 3)
r = b~continue
call check r["outcome"] == "PAUSED" & r["why"] == "LINE" & r["line"] = 13 & r["frames"][1]["vars"]["N"] = 3, "the third arrival at line 13 pauses, N is 3:" r["outcome"] r["why"] r["line"]
e~clearBreaks
e~stopOnCondition("ZERODIVIDE")
r = b~continue
call check r["outcome"] == "PAUSED" & r["why"]~word(1) == "CONDITION:ZERODIVIDE" & r["line"] = 9 & r["vars"]["D"] = 0, "the run pauses where ZERODIVIDE is raised, D is 0:" r["outcome"] r["why"] r["line"]
r = b~back
call check r["line"] = 9 & r["vars"]["D"] = 0, "one step back from the fault: line 9 is still to run"
r = b~back
call check r["line"] = 8 & r["vars"]["D"] == "?", "another step back: D has no value yet:" r["line"] r["vars"]["D"]
e~clearBreaks
r = b~continue
call check r["outcome"] == "CONDITION" & r["name"] == "ZERODIVIDE" & b~finished, "with the stop taken away the program ends by the condition:" r["outcome"] r["name"]

call progress "bench: stop when a variable changes"
e = .PlEngine~new
e~stopOnChange("balance")
b = .PlBench~new(e, src)
b~start
r = b~continue
call check r["outcome"] == "PAUSED" & r["why"] == "CHANGE:BALANCE 100 -> 70" & r["line"] = 6, "the first change pauses after its statement:" r["why"] r["line"]
r = b~continue
call check r["why"] == "CHANGE:BALANCE 70 -> 40", "continue goes to the next change:" r["why"]

call progress "bench: a program that waits for a person"
ask = " ASK: PROC OPTIONS(MAIN);"                         || nl ||,
      "   DCL (A, B) FIXED BIN(15);"                      || nl ||,
      "   DCL ANSWER CHAR(3);"                            || nl ||,
      "   PUT LIST('FIRST NUMBER?');"                     || nl ||,
      "   GET LIST(A);"                                   || nl ||,
      "   PUT SKIP LIST('SECOND NUMBER?');"               || nl ||,
      "   GET LIST(B);"                                   || nl ||,
      "   DISPLAY('PRINT THE SUM? YES OR NO') REPLY(ANSWER);" || nl ||,
      "   IF ANSWER = 'YES' THEN PUT SKIP LIST('SUM', A + B);" || nl ||,
      " END ASK;"
e = .PlEngine~new
e~waitForInput = .true
r = e~run(ask, "")
call check r["outcome"] == "PAUSED" & r["why"] == "WAIT:SYSIN" & r["line"] = 5 & r["output"] == "FIRST NUMBER?", "it waits at the first GET:" r["outcome"] r["why"] r["line"]
r = e~run(ask, "20")
call check r["why"] == "WAIT:SYSIN" & r["line"] = 7 & r["output"]~pos("SECOND NUMBER?") > 0, "given 20 it waits at the second GET:" r["why"] r["line"]
r = e~run(ask, "20 22")
call check r["why"] == "WAIT:REPLY" & r["display"][1] == "PRINT THE SUM? YES OR NO", "given both it waits for the reply, and the question is told:" r["why"]
e~replies = .array~of("YES")
r = e~run(ask, "20 22")
call check r["outcome"] == "RETURN" & r["output"]~pos("42") > 0, "given the reply it ends and prints 42:" r["outcome"]
e = .PlEngine~new
r = e~run(ask, "20 22")
call check r["outcome"] == "REFUSE" & r["code"] == "REPLY", "without waitForInput a missing reply is refused:" r["outcome"] r["code"]

/* a CICS dialogue is counted from its first task to its last, and can be walked back */
call progress "bench: a CICS dialogue"
e = .PlEngine~new
region = .PlCicsRegion~new("TRANSID T" || "0A"x || "INPUT PF1" || "0A"x || "INPUT PF2")
e~cicsHost = region
b = .PlBench~new(e, " M: PROC(P) OPTIONS(MAIN); DCL P POINTER, 1 C BASED(P), 2 N FIXED BIN(31), K FIXED BIN(31) INIT(0);" || "0A"x ||,
  " IF EIBCALEN > 0 THEN K = C.N;" || "0A"x ||,
  " K = K + 1; EXEC CICS WRITEQ TS QUEUE('Q') FROM(K);" || "0A"x ||,
  " EXEC CICS RETURN TRANSID('T') COMMAREA(K); END M;")
r = b~goto(100000)
total = r["steps"]
call check b~finished & r["outcome"] == "RETURN", "the dialogue runs to its end, got" r["outcome"]
call check region~queue(.false, "Q")~items = 3, "three tasks wrote three items, got" region~queue(.false, "Q")~items
r = b~back(1)
call check r["outcome"] == "PAUSED" & r["line"] = 4, "one statement back stands at line 4, got" r["outcome"] r["line"]
call check r["vars"]["K"] = 3, "K is 3 in the third task, got" r["vars"]["K"]
r = b~goto(2)
call check region~task = 1, "the second statement is in task 1, got" region~task
call check r["vars"]["K"] = 0, "K is 0 there, got" r["vars"]["K"]
r = b~goto(total - 3)
call check region~task = 3, "near the end it is task 3, got" region~task
call check region~queue(.false, "Q")~items = 2, "the queue has what the first two tasks wrote, got" region~queue(.false, "Q")~items

if fails = 0 then call progress "PASS bench"
else call progress "FAIL bench:" fails "check(s) failed"
exit (fails > 0)

check: procedure expose fails
  use arg ok, label
  if \ok then do
    fails = fails + 1
    call progress "FAIL" label
  end
  return

failed:
  say "test_bench: failed, rc="rc "sigl="sigl "condition("condition("C")")" condition("D")
  exit 4

::requires "PlBench.cls"
::requires "PlProgress.cls"
