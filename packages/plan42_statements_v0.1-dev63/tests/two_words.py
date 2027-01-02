"""dev62: every example of THE_LANGUAGE.md once more, with short names of two and
three words.  Each rule must find its place as it does with one word.
  python3 two_words.py THE_LANGUAGE.md PLAN42.rex OUT
Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2 Jan 2027."""
import os, re, subprocess, sys

doc, engine, out = sys.argv[1:]
LONGER = {"fill": "fill up", "drain": "drain off", "visit": "visit again", "shut": "shut down",
          "mend": "mend well", "store": "store away", "use": "use up", "bar": "bar out",
          "check": "check off", "tax": "work tax out", "assess": "assess risk", "rate": "rate well",
          "judge": "judge it now"}
tour = [l.strip()[2:] for l in open(doc, encoding="utf-8") if l.strip().startswith("> ")]
named = {m for l in tour for m in re.findall(r"Call it (\w+)\.", l)}
if named - set(LONGER):
    sys.exit("FAIL no longer name for: " + ", ".join(sorted(named - set(LONGER))))


def longer(line):
    for short, name in LONGER.items():
        if "known API" in line:
            continue
        # not a value that has the same word, such as "the rate"
        line = re.sub(r"(?<!the )\b%s\b" % short, name, line)
    return line


def run(name, lines):
    path = os.path.join(out, name + ".p42")
    os.makedirs(out, exist_ok=True)
    open(path, "w", encoding="utf-8").write("\n".join(lines) + "\n")
    r = subprocess.run(["rexx", engine, path, os.path.join(out, name), "python3,oorexx", "run"],
                       capture_output=True, text=True, env=dict(os.environ, PLAN42_QUIET="1"))
    text = r.stdout
    return (text.count("RULE PLACED"), text.count("PASS"), len(re.findall(r"^CLARIFY \d+: Line", text, re.M)),
            len(re.findall(r"^\s*\? line", text, re.M)), text.count("FAIL")), text


one, text1 = run("one", tour)
two, text2 = run("two", [longer(l) for l in tour])
if one != two or one[4]:
    for l in text2.split("\n"):
        if re.match(r"CLARIFY \d+: Line|\s*\? line|.*FAIL", l):
            print("  ", l[:300])
    sys.exit("FAIL placed, passed, asked, not read, failed: one word %s, more words %s" % (one, two))
print("%d short names of two or three words: %d rules placed and %d tests passed, as with one word" % (len(named), two[0], two[1]))
