"""What does each language derive?  It is measured, and not written by hand: one small
essay for each thing that can be said, put through every language.
  python3 languages.py ENGINE(bin/plan42.rex) OUT [> docs/LANGUAGES.md]
RPG III needs the packages of the AS/400 platform; without them its column says "not run".
Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2 Jan 2027."""
import os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

engine, out = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
LANGS = ["python3", "oorexx", "rpg3", "java", "c", "objc", "rules"]
TITLE = {"python3": "Python", "oorexx": "ooRexx", "rpg3": "RPG III", "java": "Java", "c": "C", "objc": "Objective-C", "rules": "Rules"}
THING = """Make me a class tank in the package plant.
A tank has a label and a level.
The label is text from 1 to 30 letters.
The level is a number from 0 to 9000 with 0 decimal places.
The volume is a number from 1 to 500 with 0 decimal places.
I can fill a tank. The level goes up by the volume. Call it fill."""
LIST = THING + """
I keep a list of tanks.
I can add a tank to the list.
The title of the screen is Tanks.
The screen shows the list of tanks."""
STATE = LIST.replace("a label and a level", "a label, a level and a state") + ""
STATE = STATE.replace("The volume is", "The state is one of open and closed.\nA new tank starts with a state of open.\nThe volume is", 1)
SHUT = STATE.replace("I keep a list", "I can close a tank. The state becomes closed. Call it shut.\nI keep a list", 1)
READ = """
Make me a class reading in the package plant.
A reading has a note and a depth.
The note is text from 1 to 30 letters.
The depth is a number from 1 to 100 with 0 decimal places.
I keep a list of readings.
I can add a reading to the list.
The title of the screen is Readings.
The screen shows the list of readings.
A reading belongs to a tank."""
TWO = LIST + READ
LOG = "\nThe app needs a log on.\nThe accounts are kept in the database."
ASK = "\nThe app uses the known API llm from claude with the model some-model.\nI can ask the llm about a tank. Call it judge.\nThe API question of a judge is: Is it dangerous?\nThe API question of a judge sends the label.\nThe API response to a judge is one of yes and no."


def put(text, before, line):
    assert before in text, before
    return text.replace(before, line + "\n" + before, 1)


CASES = [
    ("A thing and what it may do", [
        ("a class with texts and numbers in limits, and an action", THING),
        ("a text that is too short or too long, when a thing is added", LIST.replace("from 1 to 30", "from 2 to 5").replace("The level is a number", "The level is a number", 1)),
        ("a value that is worked out: The room left is 9000 minus the level", THING + "\nThe room left is 9000 minus the level."),
        ("a limit in an action: The level must not go over 8000", THING + "\nThe level must not go over 8000."),
        ("one of some words, and an action that changes it", SHUT.split("\nI keep")[0]),
        ("In a fill the state must be open", SHUT.split("\nI keep")[0] + "\nIn a fill the state must be open."),
    ]),
    ("Days", [
        ("a date that is typed", put(LIST, "The volume is", "The next service is a date.").replace("a label and a level", "a label, a level and a next service")),
        ("a date, or empty, and The X becomes today", put(put(LIST, "The volume is", "The last service is a date, or empty.\nA new tank starts with a last service of empty."), "I keep", "I can service a tank. The last service becomes today. Call it service.").replace("a label and a level", "a label, a level and a last service")),
        ("due some days after it was added, and marked when overdue", LIST + "\nA tank is due 30 days after it was added.\nA tank is marked on the screen when it is overdue."),
    ]),
    ("A list with a screen", [
        ("a list that is kept, with add and its actions", LIST + "\nThe list is kept."),
        ("change and remove", LIST + "\nI can change a tank in the list.\nI can remove a tank from the list."),
        ("close, and how many are open", LIST + "\nI can close a tank in the list.\nThe screen shows how many tanks are open."),
        ("the total of a number", LIST + "\nThe screen shows the total of the level of the tanks."),
        ("find by a word", LIST + "\nI can find a tank by the label."),
        ("I can show the tanks where the state is closed", STATE + "\nI can show the tanks where the state is closed."),
        ("tell the outside", LIST + "\nWhen I add a tank I tell the outside engineer."),
    ]),
    ("Things that belong together", [
        ("a thing belongs to another", TWO),
        ("how many each one has", TWO + "\nThe screen shows how many readings a tank has."),
        ("the total for each one", TWO + "\nThe screen shows the total of the depth of the readings a tank has."),
        ("When I add a reading I fill the tank with the depth", TWO + "\nWhen I add a reading I fill the tank with the depth."),
        ("In a new reading the state of the tank must be open", SHUT + READ + "\nIn a new reading the state of the tank must be open."),
        ("a rule with a condition", SHUT + READ + "\nIn a new reading the depth of the reading must be at most 50 when the state of the tank is open."),
        ("many things in one: An order contains several products", LIST.replace("tank", "product").replace("plant", "shop") + "\nMake me a class order in the package shop.\nAn order has a customer.\nThe customer is text from 1 to 30 letters.\nI keep a list of orders.\nI can add an order to the list.\nThe title of the screen is Orders.\nThe screen shows the list of orders.\nAn order contains several products, each with a quantity.\nThe quantity is a number from 1 to 99 with 0 decimal places."),
    ]),
    ("Questions to the database", [
        ("a view over two lists, with a condition on each", TWO + "\nA view called deep readings is the readings where the depth is over 5 and the level of the tank is under 100.\nThe view deep readings shows the label of the tank and the depth."),
        ("a view of who has none, or many", TWO + "\nA view called quiet tanks is the tanks where it has no readings."),
        ("a view with one line for each, with totals", TWO + "\nA view called work is the readings.\nThe view work has one line for each tank.\nThe view work shows the label of the tank, how many and the total of the depth."),
    ]),
    ("Who may do what", [
        ("a log on, and Only the owner can add a tank", LIST + LOG + "\nOnly the owner can add a tank."),
    ]),
    ("Services that are charged", [
        ("a question to a language model", LIST + ASK),
        ("a decision by the customer's own rules", LIST + "\nI can ask rules.decide at tankCheck for the verdict of a tank. Call it judge.\nThe API question of a judge sends the level.\nThe API response to a judge is one of yes and no."),
    ]),
]


def run(job):
    n, lang, text = job
    path = os.path.join(out, "%d_%s" % (n, lang))
    with open(path + ".p42", "w") as f:
        f.write(text + "\n")
    r = subprocess.run(["rexx", engine, path + ".p42", path, lang, "run"], capture_output=True, text=True, env=dict(os.environ, PLAN42_QUIET="1"), timeout=900)
    said = r.stdout
    unread = re.findall(r"^\s*\? line.*", said, re.M)
    if unread or "condition" in r.stderr:
        sys.exit("the essay itself is wrong: %s %s" % (unread, r.stderr[:300]))
    files = re.search(r"^DERIVE: %s: \d+ files" % lang, said, re.M)
    passed = re.findall(r"^TEST: %s: PASS" % lang, said, re.M)
    failed = re.findall(r"^TEST: %s: (?:FAILED|no|not).*" % lang, said, re.M)
    notes = [l for l in re.findall(r"^DERIVE: %s: (.*)" % lang, said, re.M) if not re.match(r"\d+ files", l)]
    with open(path + ".txt", "w") as f:
        f.write(said)
    if failed:
        return "FAILS", failed[0]
    # a limit that the language has no words for became a condition that is never true (until dev63, texts in Java, C and Objective-C)
    for top, _, names in os.walk(path):
        for name in names:
            if re.search(r"if \(?1 == 0", open(os.path.join(top, name), errors="replace").read()):
                return "FAILS", name + " has a rule that is never checked"
    if not files:
        return "no", notes[0] if notes else ""
    if any("not tested" in l for l in notes):
        return "not run", "; ".join(l for l in notes if "not tested" in l)
    if not passed:
        return "not run", said[-300:]
    gone = [l for l in notes if re.search("the list of .* is left out", l)]
    if gone:
        return "class only", "; ".join(re.sub(".*not derived in Java yet: ", "", l) for l in gone)
    page = any("the lists have no page in Java" in l for l in notes)
    notes = [l for l in notes if "the lists have no page in Java" not in l]
    notes = [l for l in notes if not re.search("who can open those files needs no log on|cases from running the facts|are not in a declaration", l)]      # told, and nothing is left out
    rest = [l for l in notes if "the list and its storage are not derived" not in l]
    if len(rest) < len(notes):
        return "class only", "; ".join(rest)
    if notes:
        return "in part", "; ".join(notes)
    if page:
        return "no page", ""
    return "yes", ""


os.makedirs(out, exist_ok=True)
jobs, rows = [], []
for head, cases in CASES:
    for what, text in cases:
        rows.append((head, what))
        for lang in LANGS:
            jobs.append((len(rows), lang, text))
with ThreadPoolExecutor(int(os.environ.get("JOBS", "4"))) as pool:
    got = list(pool.map(run, jobs))
version = re.search(r"0\.1-dev\d+", open(os.path.join(os.path.dirname(engine), "../integration.json")).read()).group()
print("# What each language derives\n")
print("Measured with plan42_statements %s by `python3 tests/languages.py bin/plan42.rex OUT`: one small essay for each line, derived and its derived test run. **yes**: everything in it is there and its test passes. **in part**: some of it is left out, and the report says what. **class only**: the thing and its actions are there and tested; the list, its storage, its screen and what is said of the list are not. **no page**: the list, its storage and its rules are there and tested, and there is no screen. **no**: nothing is written, and the report says why. Rules: a declaration decides on an action, so the limits of a text, which count when a thing is made, are in no row of that column.\n" % version)
print("| What is said | " + " | ".join(TITLE[l] for l in LANGS) + " |")
print("|---" * (len(LANGS) + 1) + "|")
last, k, parts = "", 0, []
for n, (head, what) in enumerate(rows):
    if head != last:
        print("| **" + head + "** |" + " |" * len(LANGS))
        last = head
    cells = []
    for lang in LANGS:
        state, why = got[k]
        cells.append(state)
        if state not in ("yes", "no", "no page", "class only") or (state == "class only" and why):
            parts.append((what, lang, state, why))
        k += 1
    print("| " + what + " | " + " | ".join(cells) + " |")
if parts:
    print("\n## What is left out besides\n")
    for what, lang, state, why in parts:
        print("- %s, %s: %s" % (TITLE[lang], what, why if state in ("in part", "class only") else state + ": " + why[:200]))
bad = [p for p in parts if p[2] == "FAILS"]
print("\nArchitecture: Tom Dyer. Measured by: Claude (Opus 5.6).")
sys.exit(1 if bad else 0)
