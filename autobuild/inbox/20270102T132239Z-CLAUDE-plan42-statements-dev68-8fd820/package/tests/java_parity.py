"""The lists in Java do what the lists in Python do: python3 java_parity.py OUT club|hall|house
OUT holds the folders python3 and java that were derived from examples/club_bookings.p42,
examples/hall_hire.p42 or examples/guest_house.p42.  2000 random things are asked of both, refused ones among them, and
the answers are compared one by one.  Not compared: sqlite3 takes é and É for two letters when
it finds, and Java for one.  Claude (Opus 5.6), 2 Jan 2027."""
import os, random, subprocess, sys, tempfile

out, essay = os.path.abspath(sys.argv[1]), sys.argv[2]
chance = random.Random(65)
pick = chance.choice
NAMES = ["Ann", "bob", "Zoe", "ann", "Éva", "  Max ", "", " ", "x" * 41, "x" * 40, 'q"uote', "back\\slash", "ta\tb"]
WORDS = ["Ann", "bob", "", "x" * 20]


def club():
    m, c, b = chance.randint(0, 30), chance.randint(0, 20), chance.randint(0, 300)
    return [
        (.08, ("members", "add", pick(NAMES), pick([0, 5, 12.5, 99, 100, -1, 1.234, 0.1]))),
        (.05, ("courts", "add", pick(NAMES))),
        (.02, ("courts", "change", c, pick(NAMES))),
        (.30, ("bookings", "add", m, c, pick(NAMES), pick([9, 10, 60, 240, 241, 30.5]))),
        (.05, ("bookings", "change", b, pick(NAMES), pick([10, 90, 300]))),
        (.12, ("bookings", "act", b, "stretch out", pick([0, 1, 30, 60, 61]))),
        (.06, ("bookings", "remove", b)), (.03, ("members", "remove", m)), (.03, ("courts", "remove", c)),
        (.06, ("members", "find", pick(["a", "AN", "É", "12", "12.5", "0.10", "zz", "\\", '"']))),
        (.05, ("members", "all")), (.05, ("bookings", "count of", m, "members")),
        (.05, ("bookings", "total minutes of", c, "courts")), (.05, ("bookings", "total minutes"))]


def hall():
    """Few things, so that they meet: a room twice in one evening, a closed customer, an empty stock."""
    c, r, e, h = chance.randint(0, 25), chance.randint(0, 12), chance.randint(0, 20), chance.randint(0, 80)
    p, b, k = chance.randint(0, 12), chance.randint(0, 40), chance.randint(0, 12)
    return [
        (.07, ("customers", "add", pick(WORDS), pick([0, 9, 10, 60, 300, 500, 501]), pick([1, 2, 3, 4, 5, 6]))),
        (.05, ("customers", "change", c, pick(WORDS), pick([5, 100, 500]), chance.randint(1, 5))),
        (.02, ("customers", "remove", c)), (.03, ("customers", "close", c)),
        (.05, ("customers", "act", c, pick(["bar", "clear", "clear"]))), (.02, ("customers", "act", c, "charge", pick([1, 50, 51]))),
        (.04, ("rooms", "add", pick(WORDS), chance.randint(1, 5), pick([1, 50, 300]))),
        (.04, ("rooms", "change", r, "Hall", chance.randint(1, 5), pick([1, 50, 300]))),
        (.04, ("evenings", "add", pick(WORDS))),
        (.20, ("hires", "add", c, r, e, pick(WORDS), pick([1, 10, 20, 21, 40]), pick([1, 2, 50, 51]))),
        (.05, ("hires", "change", h, "n", pick([1, 20, 21]), pick([1, 50, 51, 300]))),
        (.03, ("hires", "remove", h)), (.06, ("hires", "close", h)),
        (.01, ("cleanings", "add", r, "mop")), (.01, ("cleanings", "remove", k)),
        (.02, ("products", "add", pick(WORDS), pick([0, 1.25, 99]), pick([0, 5, 20, 60]))),
        (.01, ("products", "change", p, "tea", pick([2.5, 3]), pick([10, 50]))),
        (.02, ("products", "act", p, pick(["sell", "restock"]), pick([1, 20, 21]))),
        (.04, ("bills", "add", c, pick(WORDS))), (.03, ("bills", "act", b, pick(["pay", "cancel", "cancel"]))),
        (.07, ("bill products", "add", b, p, pick([0, 1, 5, 20]))),
        (.03, ("customers", "get", c, pick(["credit", "level", "standing"]))), (.02, ("products", "get", p, "stock")),
        (.01, ("bill products", "get", b, pick(["quantity", "price"]))), (.01, ("bills", "get", b, "state")),
        (.01, ("hires", "open count of", c, "customers")), (.01, ("hires", "open count of", r, "rooms")),
        (.01, ("hires", "count of", e, "evenings")), (.01, ("customers", "all")), (.01, ("hires", "all"))]


DAYS = ["2027-02-28", "2027-03-01", "2028-02-29", "2027-02-29", "2027-12-31", "2028-01-01", "", "2027-1-1", "0999-12-31",
        "8999-12-31", "9000-01-01", "soon", " 2027-06-01 ", "2027-06-01", "2027-06-02", "2027-06-03", "2027-06-30", "2027-13-01"]


def house():
    """Days that are typed, days that the clock gives, and the clock goes on, and back."""
    g, s, k = chance.randint(0, 15), chance.randint(0, 45), chance.randint(0, 25)
    return [
        (.08, ("clock", "clock", pick([x for x in DAYS if x[:2] == "20" and x[4:] not in ("-02-29", "-13-01", "-1-1")] + ["2028-02-29"]) + " 12:00:00")),
        (.05, ("guests", "add", pick(WORDS))), (.02, ("guests", "change", g, pick(WORDS))),
        (.25, ("stays", "add", g, pick(DAYS), pick(DAYS), pick(DAYS))), (.08, ("stays", "change", s, pick(DAYS), pick(DAYS), pick(DAYS))),
        (.12, ("stays", "act", s, pick(["receive", "send away", "forget", "inspect"]))),
        (.02, ("stays", "remove", s)), (.03, ("stays", "close", s)),
        (.04, ("stays", "due", s)), (.07, ("stays", "overdue", s)), (.02, ("stays", "added", s)), (.02, ("stays", "all")),
        (.05, ("checks", "add", pick(WORDS), pick(DAYS))), (.02, ("checks", "change", k, pick(WORDS), pick(DAYS))),
        (.04, ("checks", "act", k, "perform")), (.03, ("checks", "due", k)), (.03, ("checks", "overdue", k)),
        (.03, ("stays", "get", s, pick(["came", "inspected", "booked", "state"])))]


ESSAYS = {"club": (club, ["members", "courts", "bookings"], []),
          "hall": (hall, ["customers", "rooms", "evenings", "hires", "cleanings", "products", "bills", "bill products"],
                   [("customers", x) for x in ("credit", "level", "standing")] + [("rooms", "grade"), ("rooms", "seats"),
                    ("hires", "hours"), ("hires", "guests"), ("products", "stock"), ("bills", "state"), ("bill products", "price")]),
          "house": (house, ["guests", "stays", "checks"], [("guests", "member since"), ("checks", "last done")] +
                    [("stays", x) for x in ("arrival", "departure", "booked", "came", "inspected", "state")])}
one, LISTS, ENDS = ESSAYS[essay]
HOLD = {"stays": ["guests"], "bookings": ["members", "courts"], "hires": ["customers", "rooms", "evenings"], "cleanings": ["rooms"],
        "bills": ["customers"], "bill products": ["bills", "products"]}
# enough good things to begin with, so that the rules between the lists are what refuses
START = [("clock", "clock", "2027-02-20 08:00:00")] + [("guests", "add", "Ann")] * 6 + [
    ("stays", "add", 1 + n % 6, "2027-%02d-28" % (2 + n % 8), "2027-12-31", "" if n % 2 else "2027-06-03") for n in range(40)]
ops = START if essay == "house" else [] if essay == "club" else [op for n in range(1, 11) for op in (
    ("customers", "add", "Ann", 500, 1 + n % 5), ("customers", "add", "Bob", 60 * n, 5), ("rooms", "add", "Hall", 1 + n % 4, 30 * n),
    ("evenings", "add", "day"), ("products", "add", "tea", 1.25 * n, 6 * n), ("bills", "add", n, "b"))]
while len(ops) < 2000:
    at = chance.random()
    for part, op in one():
        at -= part
        if at < 0:
            break
    ops.append(op)
# at the end: what every thing of every list holds
ops += [(who, "all") for who in LISTS] + [(who, "get", n, what) for who, what in ENDS for n in range(1, 60)]


def camel(name):
    first, *more = name.split(" ")
    return first + "".join(x.capitalize() for x in more)


def kind(plural):
    return "".join(x.capitalize() for x in plural[:-1].split(" ")) + "List"


def j(v):
    if isinstance(v, str):
        plain = v.replace("\\", "\\\\").replace('"', '\\"').replace("\t", "\\t")
        return '"' + "".join("\\u%04x" % ord(x) if ord(x) > 126 else x for x in plain) + '"'
    return repr(v)


J = ["package %s;" % essay, "import java.util.*;", "public class Parity {",
     "  static StringBuilder out = new StringBuilder();",
     "  static void say(java.util.function.Supplier<Object> ask) { String s; try { s = String.valueOf(ask.get()); } catch (IllegalStateException e) { s = \"refused\"; why.merge(e.getMessage().replaceAll(\"[0-9]+\", \"N\"), 1, Integer::sum); } out.append(s).append('\\n'); }",
     "  static TreeMap<String, Integer> why = new TreeMap<>();",
     "  static Object done(Runnable r) { r.run(); return \"done\"; }",
     "  static String num(double v) { return String.format(Locale.ROOT, \"%.2f\", v); }",
     "  static String num(String v) { return v; }",
     "  static String now = \"2027-06-01 08:00:00\";"]
J += ["  static %s %s = new %s(%s);" % (kind(x), camel(x), kind(x), ", ".join([camel(y) for y in HOLD.get(x, [])] + ["null"])) for x in LISTS]
calls = []
for who, what, *a in ops:
    given = [j(v) for v in a]
    if what == "act":
        given[1] = j(camel(a[1]))
    call = camel(who) + "." + {"close": "closeOne"}.get(what, camel(what)) + "(" + ", ".join(given) + ")"
    if what in ("change", "remove", "close", "act"):
        call = "done(() -> %s)" % call
    if what.startswith("total"):
        call = "num(%s)" % call
    if what == "get":
        call = "num(%s.get(%d).get%s())" % (camel(who), a[0], camel(a[1])[0].upper() + camel(a[1])[1:])
    calls.append("now = %s; say(() -> now);" % given[0] if who == "clock" else "say(() -> %s);" % call)
if essay == "house":
    calls = ["%s.clock = () -> now;" % x for x in LISTS] + calls
for n in range(0, len(calls), 200):
    J += ["  static void part%d() {" % (n // 200)] + ["    " + x for x in calls[n:n + 200]] + ["  }"]
J += ["  public static void main(String[] x) throws Exception {"] + ["    part%d();" % (n // 200) for n in range(0, len(calls), 200)]
J += ['    System.out.write(out.toString().getBytes("UTF-8")); System.out.flush(); why.forEach((k, v) -> System.err.println(v + " " + k));', "  }", "}"]
open(out + "/java/%s/Parity.java" % essay, "w").write("\n".join(J) + "\n")
r = subprocess.run("javac -encoding UTF-8 %s/*.java && java -cp . %s.Parity" % (essay, essay), shell=True, cwd=out + "/java", capture_output=True)
java = r.stdout.decode().split("\n")[:-1]

sys.path.insert(0, out + "/python3/" + essay)
os.chdir(tempfile.mkdtemp())
from app import lists_of
from rule_broken import RuleBroken
L = lists_of(None)


now = ["2027-06-01 08:00:00"]
if essay == "house":
    for store in L.values():
        store.clock = lambda: now[0]


def ask(who, what, *a):
    if who == "clock":
        now[0] = a[0]
        return a[0]
    store = L[who]
    if what == "act":
        store.act(a[0], a[1].replace(" ", "_"), *a[2:])
        return "done"
    if what == "get":
        value = getattr(store.get(a[0]), a[1].replace(" ", "_"))
        return value if isinstance(value, str) else "%.2f" % value
    if what == "added":
        return store.get(a[0]).added
    got = getattr(store, {"close": "close_one"}.get(what, what.replace(" ", "_")))(*a)
    if what in ("change", "remove", "close"):
        return "done"
    if what in ("find", "all"):
        return [n for n, _ in got]
    if what == "overdue":
        return "true" if got else "false"
    return "%.2f" % got if what.startswith("total") else got


python = []
for o in ops:
    try:
        python.append(str(ask(*o)))
    except RuleBroken:
        python.append("refused")
if len(java) != len(python):
    sys.exit("FAIL %d answers of Java: %s" % (len(java), r.stderr.decode()[:500]))
bad = [(n, o, p, x) for n, (o, p, x) in enumerate(zip(ops, python, java)) if p != x]
if bad:
    sys.exit("FAIL %d differ, the first: %s" % (len(bad), bad[:4]))
if "-v" in sys.argv:
    tally = {}
    for o, x in zip(ops[:2000], java):
        t = tally.setdefault(o[0] + " " + o[1], [0, 0])
        t[x == "refused"] += 1
    for name in sorted(tally):
        print("%-28s done %4d  refused %4d" % (name, *tally[name]))
    print(r.stderr.decode())
print("%s: 2000 random things asked of the lists in Python and in Java: the same answers (%d refused), and the lists hold the same" % (essay, java[:2000].count("refused")))
