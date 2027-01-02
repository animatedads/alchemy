"""The lists in Java do what the lists in Python do: python3 java_parity.py OUT
OUT holds the folders python3 and java that were derived from examples/club_bookings.p42.
2000 random things are asked of both, refused ones among them, and the answers are compared
one by one.  Not compared: sqlite3 takes é and É for two letters when it finds, and Java for
one.  Claude (Opus 5.6), 2 Jan 2027."""
import os, random, subprocess, sys, tempfile
out = os.path.abspath(sys.argv[1])
chance = random.Random(65)
NAMES = ["Ann", "bob", "Zoe", "ann", "Éva", "  Max ", "", " ", "x" * 41, "x" * 40, 'q"uote', "back\\slash", "ta\tb"]
ops = []
for _ in range(2000):
    k = chance.random()
    m, c, b = chance.randint(0, 30), chance.randint(0, 20), chance.randint(0, 300)
    if k < .08: ops.append(("members", "add", chance.choice(NAMES), chance.choice([0, 5, 12.5, 99, 100, -1, 1.234, 0.1])))
    elif k < .13: ops.append(("courts", "add", chance.choice(NAMES)))
    elif k < .15: ops.append(("courts", "change", c, chance.choice(NAMES)))
    elif k < .45: ops.append(("bookings", "add", m, c, chance.choice(NAMES), chance.choice([9, 10, 60, 240, 241, 30.5])))
    elif k < .50: ops.append(("bookings", "change", b, chance.choice(NAMES), chance.choice([10, 90, 300])))
    elif k < .62: ops.append(("bookings", "act", b, chance.choice([0, 1, 30, 60, 61])))
    elif k < .68: ops.append(("bookings", "remove", b))
    elif k < .71: ops.append(("members", "remove", m))
    elif k < .74: ops.append(("courts", "remove", c))
    elif k < .80: ops.append(("members", "find", chance.choice(["a", "AN", "É", "12", "12.5", "0.10", "zz", "\\", '"'])))
    elif k < .85: ops.append(("members", "all"))
    elif k < .90: ops.append(("bookings", "count", m))
    elif k < .95: ops.append(("bookings", "total", c))
    else: ops.append(("bookings", "sum"))


def j(v):
    if isinstance(v, str):
        plain = v.replace("\\", "\\\\").replace('"', '\\"').replace("\t", "\\t")
        return '"' + "".join("\\u%04x" % ord(x) if ord(x) > 126 else x for x in plain) + '"'
    return repr(v)


J = ["package club;", "import java.util.*;", "public class Parity {",
     "  static StringBuilder out = new StringBuilder();",
     "  static void say(java.util.function.Supplier<Object> ask) { String s; try { s = String.valueOf(ask.get()); } catch (IllegalStateException e) { s = \"refused\"; } out.append(s).append('\\n'); }",
     "  static Object done(Runnable r) { r.run(); return \"done\"; }",
     "  static String num(double v) { return String.format(Locale.ROOT, \"%.2f\", v); }",
     "  static MemberList members = new MemberList(null); static CourtList courts = new CourtList(null); static BookingList bookings = new BookingList(members, courts, null);"]
calls = []
for o in ops:
    who, what, a = o[0], o[1], [j(v) for v in o[2:]]
    if what == "add": calls.append("say(() -> %s.add(%s));" % (who, ", ".join(a)))
    elif what == "change": calls.append("say(() -> done(() -> %s.change(%s)));" % (who, ", ".join(a)))
    elif what == "act": calls.append('say(() -> done(() -> bookings.act(%s, "stretchOut", %s)));' % tuple(a))
    elif what == "remove": calls.append("say(() -> done(() -> %s.remove(%s)));" % (who, a[0]))
    elif what == "find": calls.append("say(() -> members.find(%s));" % a[0])
    elif what == "all": calls.append("say(() -> members.all());")
    elif what == "count": calls.append('say(() -> bookings.countOf(%s, "members"));' % a[0])
    elif what == "total": calls.append('say(() -> num(bookings.totalMinutesOf(%s, "courts")));' % a[0])
    else: calls.append("say(() -> num(bookings.totalMinutes()));")
for n in range(0, len(calls), 200):
    J += ["  static void part%d() {" % (n // 200)] + ["    " + x for x in calls[n:n + 200]] + ["  }"]
J += ["  public static void main(String[] x) throws Exception {"] + ["    part%d();" % (n // 200) for n in range(0, len(calls), 200)]
J += ['    System.out.write(out.toString().getBytes("UTF-8")); System.out.flush();', "  }", "}"]
open(out + "/java/club/Parity.java", "w").write("\n".join(J) + "\n")
r = subprocess.run("javac -encoding UTF-8 club/*.java && java -cp . club.Parity", shell=True, cwd=out + "/java", capture_output=True)
java = r.stdout.decode().split("\n")[:-1]

sys.path.insert(0, out + "/python3/club")
os.chdir(tempfile.mkdtemp())
from app import lists_of
from rule_broken import RuleBroken
L = lists_of(None)


def ask(o):
    store, what, a = L[o[0]], o[1], o[2:]
    if what == "add": return store.add(*a)
    if what == "act": store.act(a[0], "stretch_out", a[1]); return "done"
    if what in ("change", "remove"): getattr(store, what)(*a); return "done"
    if what == "find": return [n for n, _ in store.find(a[0])]
    if what == "all": return [n for n, _ in store.all()]
    if what == "count": return store.count_of(a[0], "members")
    if what == "total": return "%.2f" % store.total_minutes_of(a[0], "courts")
    return "%.2f" % store.total_minutes()


python = []
for o in ops:
    try:
        python.append(str(ask(o)))
    except RuleBroken:
        python.append("refused")
if len(java) != len(python):
    sys.exit("FAIL %d answers of Java: %s" % (len(java), r.stderr.decode()[:500]))
bad = [(n, o, p, x) for n, (o, p, x) in enumerate(zip(ops, python, java)) if p != x]
if bad:
    sys.exit("FAIL %d differ, the first: %s" % (len(bad), bad[:4]))
print("2000 random things asked of the lists in Python and in Java: the same answers (%d refused)" % java.count("refused"))
