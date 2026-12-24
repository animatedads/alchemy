/* test_java.rex -- the Java checker and fixer on its development cases.
 *  Architecture: Tom Dyer.  Code and cases: Claude (Opus 5.6), 2026-12-22;
 *  the cart is Tom Dyer's.
 *  1. tests/fixtures/java_cases.txt: one source a case; hang_on, the edit
 *     codes, the warnings, the text and the suggestion as recorded (each was
 *     read by eye when recorded). A repaired text checks clean, or leans
 *     only on names outside it; a second repair changes nothing.
 *  2. Longer samples: every expected line present.
 *  3. A second opinion that invents a fault is refuted; one that is right is
 *     borne out.
 *  4. JavaRepair~legal.
 *  Usage: rexx tests/test_java.rex
 */
here = filespec("location", .context~package~name)
nl = "0a"x
j = .JavaRepair~new
n = 0; fails = 0
s = .stream~new(here || "fixtures/java_cases.txt"); s~open("read")
c = .nil; list = .array~new
do while s~lines > 0
  l = s~linein
  k = l~left(1); r = l~substr(2)
  select case k
    when "#" then do
      c = .directory~new; list~append(c)
      parse var r id "|" hang "|" codes "|" warns
      c["id"] = id~strip; c["hang"] = hang~strip; c["codes"] = codes~strip; c["warns"] = warns~strip
      c["out"] = .nil; c["sug"] = .nil
    end
    when "<" then c["in"] = r~changeStr("\n", nl)
    when ">" then c["out"] = r~changeStr("\n", nl)
    when "?" then c["sug"] = r~changeStr("\n", nl)
    otherwise nop
  end
end
s~close
do c over list
  n = n + 1; why = ""
  r = j~repair(c["in"])
  if r["hang_on"] \== c["hang"] then why = why "hang_on" r["hang_on"]
  codes = ""; warns = ""
  do e over r["edits"]; codes = codes e["code"]; end
  do e over r["warnings"]; warns = warns e["code"]; end
  if codes~strip \== c["codes"] then why = why "edits" codes
  if warns~strip \== c["warns"] then why = why "warnings" warns
  if c["hang"] == "REFUSED" then do
    if r["text"] \== c["in"] then why = why "a refused text was changed"
  end
  else do
    if r["text"] \== c["out"] then why = why "text" r["text"]~changeStr(nl, "\n")
    if j~check(r["text"]) \== "" then why = why "does not check:" j~check(r["text"])
    again = j~repair(r["text"])
    if again["edits"]~items > 0 then why = why "a second repair changes it"
  end
  if c["sug"] \== .nil then do
    if \r~hasIndex("suggested") then why = why "no suggestion"
    else if r["suggested"] \== c["sug"] then why = why "suggestion" r["suggested"]~changeStr(nl, "\n")
  end
  else if r~hasIndex("suggested") then why = why "an unexpected suggestion"
  if why \== "" then do; fails = fails + 1; say "FAIL" c["id"] || ":" why; end
end
if list~items < 70 then do; fails = fails + 1; say "FAIL only" list~items "cases read"; end

/* 2. longer samples */
call sample "scores_in.txt", "AMBIGUOUS", .array~of("private List<String> names = new ArrayList<>();", "if (n > 1 && !s.names.isEmpty()) {", "String[] a = s.names.toArray(new String[0]);", "ArrayList<String> c = new ArrayList<>(Arrays.asList(a));", 'int x = Integer.parseInt("42");', "String first = s.names.get(0);", "System.out.println(first.toUpperCase());")
call sample "python_in.txt", "AMBIGUOUS", .array~of("static double average(List<Integer> values) {", "for (var v : values) {", "return (double) total / values.size();", 'if (score >= 90 && !"Bob".equals(name)) {', "Math.floorDiv((score + 1), 2) * 3;", 'throw new IllegalArgumentException("bad");')
call sample "fragment_in.txt", "AMBIGUOUS", .array~of("int cents = (int) (total * 100);", "if (0 < cents && cents < 500) {", 'm.put("a", 1);', 'int q = m.getOrDefault("b", 0);', "int[] ys = {1, 2, 3};")
call sample "cart_in.txt", "", .array~of("for (int i = 0; i < prices.length; i++) {", 'return status == "ACTIVE";')
r = result
n = n + 1
warns = ""
do e over r["warnings"]; warns = warns e["code"]; end
if warns~strip \== "EMPTY_NOT_DECIDED STRING_IDENTITY" | r["suggested"]~pos('"ACTIVE".equals(status)') = 0 then do; fails = fails + 1; say "FAIL cart warnings:" warns; end

/* 3. second opinions (Gemini said line 20 of the first sample lacked a ;) */
n = n + 2
good = j~repair(read("scores_in.txt"))["text"]
if j~check(good) \== "" then do; fails = fails + 1; say "FAIL the repaired sample does not compile"; end
if j~check(good~changeStr("first.toUpperCase());", "first.toUpperCase())")) \== "line 20: ';' expected" then do; fails = fails + 1; say "FAIL a missing ; is not reported at line 20"; end

/* 4. what is legal */
n = n + 3
q = j~legal("List", "length")
if q["legal"] | q["type"] \== "java.util.List" then do; fails = fails + 1; say "FAIL List.length said to be legal"; end
q = j~legal("String", "startswith")
if q["legal"] | q["nearest"]~firstItem \== "startsWith" then do; fails = fails + 1; say "FAIL String.startswith" q["nearest"]~makeString("L", " "); end
q = j~legal("java.util.Map", "getOrDefault")
if \q["legal"] then do; fails = fails + 1; say "FAIL Map.getOrDefault said not to be legal"; end
j~close
if fails = 0 then say "PASS java" n "checks"
else say "FAIL java:" fails "of" n
exit fails > 0

read: procedure expose here
  use arg f
  p = here || "fixtures/" || f
  t = charin(p, 1, chars(p)); call stream p, "C", "CLOSE"
  return t

sample: procedure expose here j n fails
  use arg f, hang, want
  n = n + 1
  r = j~repair(read(f))
  why = ""
  if r["hang_on"] \== hang then why = "hang_on" r["hang_on"]
  do w over want
    if r["text"]~pos(w) = 0 then why = why "| missing:" w
  end
  if why \== "" then do; fails = fails + 1; say "FAIL" f why; end
  return r

::requires "RepairJava.cls"
