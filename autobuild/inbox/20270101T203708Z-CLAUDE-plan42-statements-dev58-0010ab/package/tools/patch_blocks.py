import sys
target, blocks = sys.argv[1], sys.argv[2]
s = open(target).read()
old = new = None; mode = None; n = 0
def flush():
    global s, n
    o = "".join(old); w = "".join(new)
    o = o[:-1] if o.endswith("\n") else o
    w = w[:-1] if w.endswith("\n") else w
    c = s.count(o)
    if c != 1:
        print("BLOCK", n + 1, "found", c, "times:", o[:90].replace("\n", "|")); sys.exit(1)
    s = s.replace(o, w); n += 1
for line in open(blocks):
    if line.startswith("@@@@ OLD"): old = []; new = []; mode = "o"
    elif line.startswith("@@@@ NEW"): mode = "n"
    elif line.startswith("@@@@ END"): flush(); mode = None
    elif mode == "o": old.append(line)
    elif mode == "n": new.append(line)
open(target, "w").write(s)
print("applied", n, "blocks")
