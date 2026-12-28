import json, sys
from xml.etree.ElementTree import canonicalize
cases={json.loads(l)["id"]:json.loads(l) for l in open(sys.argv[1])}
outs=[json.loads(l) for l in open(sys.argv[2])]
ok=0; bad=[]
for o in outs:
    c=cases[o["id"]]
    try: got=canonicalize(o["text"])
    except Exception as e: got=None
    if c["expect"]=="":
        good = got is not None and o["hang_on"]=="INCOMPLETE"
    else:
        good = got is not None and got==canonicalize(c["expect"]) and o["hang_on"] in ("",)
        if not good and got is not None and o["hang_on"]=="AMBIGUOUS": good=None  # flagged, not silently wrong
    if good: ok+=1
    else: bad.append((o["id"], o["hang_on"], o["edits"], c["kinds"], good))
flagged=sum(1 for b in bad if b[4] is None)
print("right",ok,"of",len(outs),"| flagged AMBIGUOUS (not counted right):",flagged,"| wrong:",len(bad)-flagged)
for b in bad[:12]: print("  ",b)
