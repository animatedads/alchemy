/* faults.rex -- ocRun: requests, faults by the number of the call, and each
 *  call that may fail made to fail in its turn. The one text for a µMI must
 *  be the classes as they are, and answer the same.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
parse source . . me
here = me~left(me~lastPos("/")); n = 0; bad = 0
nl = "0a"x; src = file(here"replay/faults.m")
call says "as it is", .nil, "9 1 0 none"
call says "second objectForKey:", .array~of("ANSWER", "-[NSDictionary objectForKey:]", 2, "nil"), "7 1 0 none"
call says "a number instead", .array~of("ANSWER", "twice", 2, "50"), "55 1 0 none"
call says "NO with an error", .array~of("ANSWER", "-[Shop open:error:]", 1, "NO"), "not open: InjectedFault/9 1 0 InjectedFault"
call says "nil with an error", .array~of("ANSWER", "-[Shop load:error:]", 1, "nil"), "caught NSInvalidArgumentException/9 0 0 InjectedFault"
call says "another text", .array~of("ANSWER", "-[Shop load:error:]", 1, '@"y"'), "9 1 0 none"
call says "an exception", .array~of("RAISE", "-[NSMutableArray addObject:]", 1, "Odd", "put in"), "caught Odd/9 0 0 none"
call says "a third call never comes", .array~of("ANSWER", "-[NSDictionary objectForKey:]", 3, "nil"), "9 1 0 none"
call says "no alloc", .array~of("ALLOC", 1), "not open: (null)/caught NSInvalidArgumentException/9 0 1 none"
call says "a dummy", .array~of("DUMMY", "twice", "=7", "=8"), "18 1 0 none"
call says "an answer that does not fit", .array~of("ANSWER", "twice", 1, "x"), "REFUSE CHANGE_DOES_NOT_FIT"
/* explore: the calls that may fail, each in its turn */
q = .OcRequest~new(src); q~calls = .true; r = .OcRecording~read(ocRun(q~string)); list = .array~new; found = ""
do e over r~events; if e[4] == "CALL" then list~append(e); end
do e over list
  q = .OcRequest~new(src); if e[5] == "alloc" then q~fault("ALLOC", e[6]); else q~fault("ANSWER", e[5], e[6], e[7])
  x = .OcRecording~read(ocRun(q~string)); found = found || e[5] e[6]":" x~final["output"]~changeStr("0a"x, "/")"; "
  call check "again, to the byte" e[5] e[6], x~confirm(.OcEngine~new), 1
end
call check "calls that may fail", list~items, 5
call check "what comes of them", found, "-[NSDictionary objectForKey:] 1: 8 1 0 none/; -[NSDictionary objectForKey:] 2: 7 1 0 none/; alloc 1: not open: (null)/caught NSInvalidArgumentException/9 0 1 none/; -[Shop open:error:] 1: not open: InjectedFault/9 1 0 InjectedFault/; -[Shop load:error:] 1: caught NSInvalidArgumentException/9 0 0 InjectedFault/; "
/* requests */
nl = "0a"x; h = "OBJC_RUN/1" || nl
call not "", "an empty request"
call not "hello", "the request does not begin with OBJC_RUN/1"
call not h || "UNTIL x", "UNTIL takes a whole number"
call not h, "there is no SOURCE"
call not h || "FAULT ODD", "no fault is called ODD"
call not h || "CHANGE 1", "CHANGE takes four fields"
q = .OcRequest~new("#import <Foundation/Foundation.h>" || nl || 'int main() { int a = 0; char w[9] = ""; int n = scanf("%d %8s", &a, w); printf("%d %d [%s]\n", n, a, w); while (getchar() != EOF) a++; printf("%d\n", a); return 0; }')
q~input = "41 two  words" || "0a"x; r = .OcRecording~read(ocRun(q~string)); call check "INPUT", r~final["output"]~changeStr(nl, "/") (r~madeFrom["input"] == q~input), "2 41 [two]/49/ 1"
call check "INPUT, run again", r~confirm(.OcEngine~new), 1
t = ocRun(q~string); q~input = ""; r = .OcRecording~read(ocRun(q~string)); call check "no INPUT", r~final["output"]~changeStr(nl, "/") (ocRun(q~string)~pos(nl"INPUT") = 0) (t~pos(nl"INPUT") > 0), "-1 0 []/0/ 1 1"
q = .OcRequest~new(src); q~until = 9; r = .OcRecording~read(ocRun(q~string)); call check "UNTIL", r~final["outcome"] r~steps, "STOPPED 9"
q = .OcRequest~new(src); q~bytes = 3000; r = .OcRecording~read(ocRun(q~string)); call check "BYTES", r~final["code"] (r~steps > 1) r~at(r~steps)["outcome"], "RECORDING_FULL 1 STOPPED"
q = .OcRequest~new("int main() { while (1) { } return 0; }"); q~steps = 50; r = .OcRecording~read(ocRun(q~string)); call check "STEPS", r~final["code"], "STEP_LIMIT"
q = .OcRequest~new("int main( {"); r = .OcRecording~read(ocRun(q~string)); call check "not Objective-C", r~final["outcome"] r~final["code"] r~steps, "REFUSE PARSE 0"
q = .OcRequest~new(src); q~change(4, "main", "sum", "100"); r = .OcRecording~read(ocRun(q~string)); call check "CHANGE", r~final["output"]~word(1) r~confirm(.OcEngine~new), "109 1"
e = .OcEngine~new; e~keepJournal = .true; e~change(4, "main", "sum", "100"); m = e~run(src)["recording"]
call check "events with a change by hand", all(r), all(m)
q = .OcRequest~new("int f(int n) { return n; } int main() { int s = 0; for (int i = 0; i < 6; i++) { s += f(1); } printf(" || '"%d"' || ", s); return 0; }"); q~fault("ANSWER", "f", 4, 100)
r = .OcRecording~read(ocRun(q~string)); call check "the fourth call", r~final["output"], 105
q = .OcRequest~new(src); q~fault("ANSWER", "twice", 9, "1"); r = .OcRecording~read(ocRun(q~string)); call check "no CALL unless asked for", all(r)~pos("CALL"), 0
/* the one text */
t = here"../umi/objc_run.rex"; tmp = SysTempFileName("/tmp/oneXXXXX?????")
address system "rexx '"here"../tools/one_text.rex' '"tmp"'" with output stem o.
call check "the one text is up to date", file(tmp) == file(t), 1; call SysFileDelete tmp
q = .OcRequest~new(src); q~calls = .true; p = .Package~new("one", file(t)~makeArray(nl))
call check "and answers the same", p~findRoutine("ocRun")~call(q~string, "job", 1) == ocRun(q~string), 1
/* a recording from its file runs again, also where nothing was alive at the end */
do f over .array~of("refuse/c_ub_zero.m", "refuse/m_uninit.m", "apple/day28_enums.m")
  e = .OcEngine~new; e~keepJournal = .true; x = .OcRecording~load(e~run(file(here || f))["recording"]~freeze); call check "from its file, again:" f, x~confirm(.OcEngine~new), 1
end
say (n - bad) "of" n "fault and request checks right"
exit bad > 0
all: procedure
  use arg r; b = .mutableBuffer~new; do e over r~events; b~append(e~toString("L", " "), "0a"x); end
  return b~string
says:
  q = .OcRequest~new(src); if arg(2) \== .nil then q~sendWith("fault", arg(2))
  r = .OcRecording~read(ocRun(q~string)); got = r~final["output"]~strip("T", nl)~changeStr(nl, "/")
  if r~final["outcome"] \== "RETURN" then got = r~final["outcome"] r~final["code"]
  call check arg(1), got, arg(3); return
not: call check "not a request", ocRun(arg(1)), "OBJC_NOT_RUN/1" || nl || "WHY" arg(2) || nl; return
file: procedure
  parse arg f; t = charin(f, 1, chars(f)); call stream f, "c", "close"; return t
check:
  n = n + 1
  if arg(2) \== arg(3) then do; bad = bad + 1; say "WRONG" arg(1) || ": wanted" arg(3) "and got" arg(2); end
  return
::requires "OcRun.cls"
