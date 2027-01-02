"""The views in Python, which ask the database in SQL, and the views in ooRexx, which go through
the lists, give the same lines: python3 view_parity.py OUT corner|hall
OUT holds the folders python3 and oorexx that were derived from examples/shop_views.p42 or
examples/hall_hire.p42.  The lists are filled with random things, in every state, and each view is
asked many times.  Not compared: letters that are not of the 26.  Claude (Opus 5.6), 2 Jan 2027."""
import os, random, re, subprocess, sys, tempfile

out, pack = os.path.abspath(sys.argv[1]), sys.argv[2]
chance = random.Random(68)
pick = chance.choice
days = ["2026-10-01", "2026-12-15", "2026-12-16", "2027-01-31", "2027-02-01", "2027-02-28", "2027-03-14", "2027-03-15", "2027-03-16", "2028-02-29"]
TEXT = ["Ann", "ann", "bob", "Zoe", "Paisley", "paisley road", "", "mmm", 'q"uote', "it's"]
POOL = {"day": days, "delivered": days + [""] * 6, "kind": [1, 2, 3], "state": [1, 2, 3], "standing": [1, 2], "price": [0.01, 0.1, 1.15, 2.5, 99.99, 500],
        "quantity": [1, 2, 3, 4, 5, 19, 99], "stock": [0, 5], "credit": [0, 500], "level": [1, 2, 3, 4, 5], "grade": [1, 2], "seats": [1, 30],
        "hours": [1, 20, 21], "guests": [1, 5]}
sys.path.insert(0, out + "/python3/" + pack)
here = tempfile.mkdtemp()
os.chdir(here)
from app import lists_of
from views import VIEWS
lists = lists_of(path=here + "/views.db")
# the lists, each after what it belongs to
order = list(lists)
rexx, held = [], {}
made = {}
for line in open(out + "/oorexx/" + pack + "/test_views.rex"):
    found = re.match(r"thing = (\.(\w+)~new\(.*\))$", line.strip())
    if found:
        made.setdefault(found[2].lower(), found[1])


def q(value):
    return '"' + value.replace('"', '""') + '"' if isinstance(value, str) else repr(value)


for plural in order:
    store = lists[plural]
    table = plural.replace(" ", "_")
    columns = [row[1] for row in store.db.run("PRAGMA table_info(" + table + ")").fetchall()]
    owners = [name for name in columns if name.endswith("_number")]
    kind = type(store).__name__[:-4].lower()
    held[plural] = []
    if kind not in made:
        continue          # no view looks at it
    for number in range(1, {True: 12, False: 60}[not owners] + 1):
        if chance.random() < .1:
            continue
        values = {"number": number}
        for name in columns[1:]:
            if name in owners:
                above = [other for other in order if type(lists[other]).__name__[:-4].lower() == name[:-7].replace("_", "")][0]
                # some have nothing that belongs to them
                values[name] = pick(held[above][:max(1, len(held[above]) * 2 // 3)] or [0])
            elif name == "closed":
                values[name] = pick(["", "", "2027-03-01 10:00:00"])
            elif name == "added":
                values[name] = "2027-03-15 09:00:00"
            else:
                values[name] = pick(POOL.get(name.rstrip("_"), TEXT))
        if any(values[name] == 0 for name in owners):
            continue
        held[plural].append(number)
        store.db.run("INSERT INTO " + table + " (" + ", ".join(values) + ") VALUES (" + ", ".join("?" * len(values)) + ")", tuple(values.values()))
        rexx.append("thing = " + made[kind])
        for name, value in values.items():
            if name in ("number", "closed", "added") or name in owners:
                continue
            first, *more = name.rstrip("_").split("_")
            rexx.append('call setOf thing, "' + first + "".join(x.capitalize() for x in more) + '", ' + q(value))
        rexx.append("owners = .directory~new")
        for name in owners:
            above = [other for other in order if type(lists[other]).__name__[:-4].lower() == name[:-7].replace("_", "")][0]
            rexx.append('owners["' + above + '"] = ' + str(values[name]))
        rexx.append('lists["' + plural + '"]~put(' + str(number) + ', thing, owners, "' + values.get("closed", "") + '")')

answers, asked = [], []
for view in VIEWS:
    view.clock = lambda: "2027-03-15"
    rexx.append('view = appViews()["' + view.name + '"]')
    rexx.append('view~clock = "2027-03-15"')
    for turn in range(1 if not view.asks else 12):
        given = {ask.name: str(pick({"choice": [1, 2, 3, ""], "number": [1, 2, 3, 4, 5, ""], "date": days + [""], "text": ["a", "O", "paisley", "", "'"]}[ask.kind])) for ask in view.asks}
        lines = view.lines(lists, given)
        asked.append((view.name, given))
        answers.append([(number, [round(float(x), 6) if not isinstance(x, str) else x for x in values]) for number, values in lines])
        rexx.append("given = .directory~new")
        rexx += ['given["' + name + '"] = ' + q(value) for name, value in given.items()]
        rexx.append("call show view~lines(lists, given)")
whole = open(out + "/oorexx/" + pack + "/test_views.rex").read()
start = "lists = .directory~new\n" + "".join('lists["' + plural + '"] = .StandIn~new\n' for plural in order)
tail = whole[whole.index("::routine numbers"):]
script = (start + "\n".join(rexx) + '''
exit 0
::routine setOf
  use strict arg thing, name, value
  if \\thing~hasMethod(name) then name = name"_"
  thing~send(name"=", value)
::routine show
  use strict arg lines
  say "==" lines~items
  do line over lines
    text = line[1]
    do value over line[2]
      text = text || "01"x || value
    end
    say text
  end
''' + tail)
open(out + "/oorexx/" + pack + "/view_parity.rex", "w").write(script)
run = subprocess.run(["rexx", "view_parity.rex"], cwd=out + "/oorexx/" + pack, capture_output=True, text=True)
blocks, rows = [], run.stdout.split("\n")
for row in rows:
    if row.startswith("== "):
        blocks.append([])
    elif row:
        number, *values = row.split("\x01")
        blocks[-1].append((int(number), values))
if len(blocks) != len(answers):
    sys.exit("FAIL ooRexx gave %d answers of %d: %s" % (len(blocks), len(answers), (run.stdout[-300:] + run.stderr)[-700:]))
total = 0
for (name, given), one, other in zip(asked, answers, blocks):
    total += len(one)
    same = len(one) == len(other)
    for (n, values), (m, seen) in zip(one, other):
        same = same and n == m and len(values) == len(seen) and all(x == y if isinstance(x, str) else abs(x - float(y)) < 1e-6 for x, y in zip(values, seen))
    if not same:
        sys.exit("FAIL %s %s\n python3 %s\n ooRexx  %s" % (name, given, one[:6], other[:6]))
if "-v" in sys.argv:
    for (name, given), one in zip(asked, answers):
        print(name, given, len(one), one[:2])
print("%s: %d views asked %d times over %d random things: SQL and ooRexx give the same %d lines" % (pack, len(VIEWS), len(asked), sum(map(len, held.values())), total))
