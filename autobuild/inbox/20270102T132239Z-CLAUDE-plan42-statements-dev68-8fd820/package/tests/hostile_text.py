#!/usr/bin/env python3
"""hostile_text.py -- a text of an essay never becomes code.

    python3 tests/hostile_text.py [WORKFOLDER]

Every place of a statement that takes a word, a name or a text gets each of a
set of hostile texts.  For each case one of two things must be true:
  refused   bin/plan42.rex gives return code 2 and derives nothing;
  inert     the mark ZQMARK stands only in strings and comments of the code,
            in every language, nothing is written outside the folder, and the
            derived python3 and ooRexx tests pass without making the mark file.
The fault was found by the free-coder chat (REQ-00018549).
Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 Jan 2027."""
import io, os, shutil, subprocess, sys, tempfile, tokenize

here = os.path.dirname(os.path.abspath(__file__))
work = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else tempfile.mkdtemp()
plan = os.path.join(here, "..", "bin", "plan42.rex")
MARK = os.path.join(work, "ZQMARK.txt")

base = """Make me a class bit in the package PACK.
A bit has a price and a tag.
The price is a number from 0 to 99 with 2 decimal places.
The tag is text from 1 to 9 letters.
I keep a list of bits. I can add a bit to the list.
Make me a class NAME in the package PACK.
A NAME has a label, a level, a DAY, a gauge and a state.
The label is text from 1 to 30 letters.
The level is a number from 0 to 900 with 0 decimal places.
The DAY is a date, or empty.
The gauge is a number from 0 to 9 with 0 decimal places.
A NAME is due 5 days before the DAY.
The state is one of open, WORD and broken.
A new NAME starts with a level of 0.
A new NAME starts with a state of open.
The volume is a number from 1 to 500 with 0 decimal places.
I can fill a NAME. The level goes up by the volume. Call it SHORT.
I can shut a NAME. The state becomes WORD. The DAY becomes today. Call it shut.
In a shut the DAY must be empty.
In a SHORT the state must be open.
The level must not go under 0.
In a new NAME the level of the NAME must be at most 50 when the state of the NAME is WORD and the gauge of the NAME is over 3.
I keep a list of PLURAL.
I can add a NAME to the list. I can change a NAME in the list. I can remove a NAME from the list.
I can close a NAME in the list.
The list is kept.
The title of the screen is TITLE.
The screen shows the list of PLURAL.
Call the label LABEL on the screen.
Call the level LABEL on the screen.
The screen shows the total of the level of the PLURAL.
After I add a NAME the screen says SAYS.
After I change a NAME the screen says SAYS.
After I remove a NAME the screen says SAYS.
After I close a NAME the screen says SAYS.
When I add a NAME I tell the outside HOOK.
Only the ROLE can SHORT a NAME.
The app uses the known API llm from claude with the model MODEL.
I can ask the llm about a NAME. Call it ASKED.
The API question of a ASKED is: QUESTION
The API question of a ASKED sends the label.
The API response to a ASKED is one of ANSWER and not sure.
When the API response to a ASKED is ANSWER I shut the NAME.
I can ask the llm about a NAME. Call it GRADED.
The API question of a GRADED is: QUESTIONB
The API question of a GRADED sends the label.
The gauge becomes the API response to a GRADED.
A NAME contains several bits, each with a quantity and a price.
The quantity is a number from 1 to 9 with 0 decimal places.
I can ask vat.invoice for the VAT of a NAME. Call it TAXED.
The VAT of a TAXED is for LANDED at 20 percent, on top of the price.
The gauge becomes the VAT of a TAXED.
I can ask rules.decide at ENDPOINT for the RESULT of a NAME. Call it RULED.
The API question of a RULED sends the label.
The API response to a RULED is one of fine and poor.
A view called VIEW is the PLURAL where the label contains LOOKED and the level is at least the asked WANTED.
The view VIEW shows the label and the level.
The view VIEW is in the order of the level, the highest first.
I cannot say: CANNOT.
"""
plain = dict(NAME="tank", PLURAL="tanks", PACK="plant", WORD="closed", SHORT="fill", TITLE="Tanks",
             DAY="start", LABEL="Label", SAYS="One more", HOOK="bell", CANNOT="it is paid", ROLE="boss", MODEL="some-model", ASKED="judge", QUESTION="Is it full?", TAXED="duty", LANDED="fr", GRADED="rate", QUESTIONB="How full is it?", ANSWER="yes", ENDPOINT="tankCheck", RESULT="verdict", RULED="inspect", VIEW="full ones", LOOKED="north", WANTED="least level")
py = "str(open('%s','w').write('ZQMARK'))" % MARK
rx = "charout('%s','ZQMARK')" % MARK
hostile = {
    "double": 'Z"+' + py.replace("'", '"') + '+"', "single": "Z'+" + py + "+'",
    "rexxdouble": 'Z"' + rx + '"', "rexxsingle": "Z'" + rx + "'",
    "comment": "Z */ ZQMARK /* ", "triple": 'Z""" + ZQMARK + """', "backslash": "ZQMARK\\",
    "backquote": "ZQMARK\\'", "return": "Z\rZQMARK = 1\r", "tag": "<script>ZQMARK</script>",
    "unicode": "Z\\u0022+ZQMARK+\\u0022", "line": "Z -- // # ZQMARK", "percent": "ZQMARK %s {0} $(ZQ)",
}
paths = {"up": "../../ZQMARK", "root": "/tmp/ZQMARK", "hidden": ".ZQMARK", "dots": "a..ZQMARK", "shell": "a;ZQMARK", "dollar": "a$(ZQMARK)"}


def bare(text, kind):
    """the text without its strings and comments"""
    out, i = [], 0
    while i < len(text):
        two = text[i:i + 2]
        if two == "/*":
            depth, i = 1, i + 2
            while depth and i < len(text):
                if text[i:i + 2] == "*/":
                    depth, i = depth - 1, i + 2
                elif text[i:i + 2] == "/*" and kind == "rexx":
                    depth, i = depth + 1, i + 2
                else:
                    i += 1
        elif (two == "//" and kind == "c") or (two == "--" and kind == "rexx"):
            while i < len(text) and text[i] != "\n":
                i += 1
        elif text[i] in "\"'":
            q, i = text[i], i + 1
            while i < len(text) and text[i] != q:
                if text[i] == "\n":
                    return "ZQMARK: a string is not ended"
                i += 2 if kind == "c" and text[i] == "\\" else 1
            i += 1
        else:
            out.append(text[i])
            i += 1
    return "".join(out)


def faults(folder):
    bad = []
    for top, _, names in os.walk(folder):
        for name in names:
            path = os.path.join(top, name)
            if "__pycache__" in path:
                continue
            text = open(path, encoding="utf-8", errors="replace", newline="").read()
            if "ZQMARK" not in text:
                continue
            if name.endswith(".py"):
                try:
                    for t in tokenize.generate_tokens(io.StringIO(text, newline="").readline):
                        if "ZQMARK" in t.string and t.type not in (tokenize.STRING, tokenize.COMMENT):
                            bad.append("%s: %s" % (path, t.line.strip()[:90]))
                    compile(text, path, "exec")
                except (SyntaxError, tokenize.TokenError) as e:
                    bad.append("%s: %s" % (path, e))
            elif name.endswith((".rex", ".cls")):
                if "ZQMARK" in bare(text, "rexx"):
                    bad.append(path)
            elif name.endswith((".java", ".c", ".h", ".m")):
                if "ZQMARK" in bare(text, "c") or "\\u" in text:
                    bad.append(path)
    return bad


def main():
    done = failed = refused = inert = 0
    cases = [(slot, kind, value, None) for slot in plain for kind, value in hostile.items()]
    cases += [("PACK", kind, value, None) for kind, value in paths.items()]
    # One sentence at a time.  Up to dev53 a text stood in every sentence of its slot,
    # and one of them refused it for all: "Call it TEXT" alone went into the code.
    lines = base.split("\n")
    for at, line in enumerate(lines):
        for slot in plain:
            if slot in line.replace("NAMES", ""):
                cases += [(slot, kind, value, at) for kind, value in hostile.items()]
                cases.append((slot, "call", "x(self,a=" + py.replace(" ", "") + "):#", at))
    for slot, kind, value, at in cases:
        words = dict(plain)
        words[slot] = value
        rows = []
        for n, text in enumerate(lines):
            use = words if at is None or n == at else plain
            for key in sorted(use, key=len, reverse=True):
                text = text.replace(key, "\x01" + key + "\x02")
            for key in use:
                text = text.replace("\x01" + key + "\x02", use[key])
            rows.append(text)
        text = "\n".join(rows)
        case = os.path.join(work, "%s_%s_%s" % (slot, kind, at))
        shutil.rmtree(case, ignore_errors=True)
        os.makedirs(case)
        source = os.path.join(case, "in.p42")
        with open(source, "w", newline="") as f:
            f.write(text)
        before = set(os.listdir(work)) | set(os.listdir(case))
        out = os.path.join(case, "out")
        mode = ["run"] if at is None and slot in ("TITLE", "SAYS", "LABEL", "QUESTION") else []
        languages = "python3,oorexx,java" if mode else "python3,java,c,oorexx"
        r = subprocess.run(["rexx", plan, source, out, languages] + mode, capture_output=True, text=True, errors="replace")
        why = []
        if r.returncode == 2:
            refused += 1
        else:
            inert += 1
            if r.returncode != 0:
                why.append("return code %d: %s" % (r.returncode, [l for l in r.stdout.splitlines() if "FAILED" in l or "condition" in l][:3]))
            why += faults(out)
        if os.path.exists(MARK):
            why.append("the mark file was made: the text ran")
            os.remove(MARK)
        if (set(os.listdir(work)) | set(os.listdir(case))) - before - {"out"}:
            why.append("written outside the folder: %s" % (set(os.listdir(work)) - before))
        done += 1
        if why:
            failed += 1
            print("FAIL", slot, kind, "line", at, "; ".join(why)[:600])
        shutil.rmtree(case, ignore_errors=True)
    print("%d cases: %d refused by name, %d kept as text, %d failed" % (done, refused, inert, failed))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
