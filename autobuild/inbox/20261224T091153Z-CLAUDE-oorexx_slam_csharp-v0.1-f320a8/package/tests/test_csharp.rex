/* test_csharp.rex -- the C# checker and fixer on its development cases.
 *  Architecture: Tom Dyer.  Code and cases: Claude (Opus 5.6), 2026-12-24.
 *  1. tests/fixtures/csharp_cases.txt: one source a case; hang_on, the edit
 *     codes, the warnings, the text and the suggestion as recorded (each was
 *     read by eye when recorded). A repaired text checks clean, or leans
 *     only on names outside it; a second repair changes nothing.
 *  2. Longer samples: every expected line present.
 *  3. A second opinion that invents a fault is refuted; one that is right is
 *     borne out.
 *  4. CSharpRepair~legal.
 *  5. Work counts are repeatable; NUL and oversized sources are refused.
 *  Usage: rexx tests/test_csharp.rex
 */
here = filespec("location", .context~package~name)
nl = "0a"x
j = .CSharpRepair~new
n = 0; fails = 0
s = .stream~new(here || "fixtures/csharp_cases.txt"); s~open("read")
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
if list~items < 130 then do; fails = fails + 1; say "FAIL only" list~items "cases read"; end

/* 2. longer samples */
call sample "inventory_in.txt", "AMBIGUOUS", .array~of("else stock.Add(name, qty);", "return Price * (decimal) tax;", "return stock.Where(kv => kv.Value < 5).Select(kv => kv.Key).ToList();", 'inv.Add("nut", int.Parse("5"));', "for (int i = 0; i < a.Length; i++)", "long l = (long) (int) o;", 'Console.WriteLine($"avg {avg}");')
r = result
n = n + 1
warns = ""
do e over r["warnings"]; warns = warns e["code"]; end
if warns~strip \== "INT_DIVISION" | r["suggested"]~pos("double avg = (double) a.Sum() / a.Length;") = 0 then do; fails = fails + 1; say "FAIL inventory warnings:" warns; end
call sample "python_in.txt", "AMBIGUOUS", .array~of("static int total(List<int> xs) {", "foreach (var (x, i) in xs.Select((item, index) => (item, index))) {", "if (x % 2 == 0 && !new[] { 2, 4 }.Contains(x)) {", 'var a = new Account("bob", 5.0);', "public double balance;", "public Account(string owner, double balance = 0.0) {", 'throw new ArgumentException($"bad amount {amount:F2}");', "public override string ToString() {", 'return $"{this.owner}: {this.balance:N2}";')
call sample "mixed_in.txt", "AMBIGUOUS", .array~of("public double Average(List<int> prices) {", "foreach (var p in prices) {", "return (double) total / prices.Count;", 'Console.WriteLine($"item {i}");', "if (items.Count == 0) {")
call sample "java_in.txt", "AMBIGUOUS", .array~of("public class ShoppingCart : BaseCart, Runnable {", "private readonly List<Double> prices = new();", "public ShoppingCart(String name) : base(name) {", "public override String ToString() {", 'String.Format("{0} has {1} items", name, prices.Count);', "public double total() {", "for (int i = 0; i < prices.Count; i++) {", "foreach (String s in stock.Keys) {", "public class BaseCart")

/* 3. second opinions */
n = n + 2
good = j~repair(read("inventory_in.txt"))["text"]
if j~check(good) \== "" then do; fails = fails + 1; say "FAIL the repaired sample does not compile"; end
bad = j~check(good~changeStr("return stock.Count;", "return stock.Count"))
if bad \== "line 26: CS1002 ; expected" then do; fails = fails + 1; say "FAIL a missing ; is not reported at line 26:" bad; end

/* 4. what is legal */
n = n + 3
q = j~legal("List", "length")
if q["legal"] | q["type"] \== "List<object>" then do; fails = fails + 1; say "FAIL List.length said to be legal" q["type"]; end
q = j~legal("String", "startswith")
if q["legal"] | q["nearest"]~firstItem \== "StartsWith" then do; fails = fails + 1; say "FAIL String.startswith" q["nearest"]~makeString("L", " "); end
q = j~legal("Dictionary", "TryGetValue")
if \q["legal"] then do; fails = fails + 1; say "FAIL Dictionary.TryGetValue said not to be legal"; end

/* 5. the work counts come out the same twice, and limits hold */
n = n + 3
a = j~repair("int x = 5")["work"]; b = j~repair("int x = 5")["work"]
if a["checks"] \= b["checks"] | a["bytes"] \= 9 | a["checks"] < 2 then do; fails = fails + 1; say "FAIL work counts" a["checks"] b["checks"] a["bytes"]; end
if \refuses(j, "int x = 5;" || "00"x) then do; fails = fails + 1; say "FAIL a NUL character is accepted"; end
if \refuses(j, "/" || "*"~copies(300000) || "/") then do; fails = fails + 1; say "FAIL an oversized source is accepted"; end
if fails = 0 then say "PASS csharp" n "checks"
else say "FAIL csharp:" fails "of" n
exit fails > 0

refuses: procedure
  use arg j, t
  signal on syntax name yes
  x = j~repair(t)
  return .false
yes:
  return .true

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

::requires "RepairCSharp.cls"
