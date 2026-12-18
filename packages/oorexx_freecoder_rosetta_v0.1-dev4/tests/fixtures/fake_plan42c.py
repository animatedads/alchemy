# Test stand-in for Plan42's tools/plan42c.py (dev9 command line): --validate answers rc 0, or rc 4
# with the unknown ops; --compatibility writes a python3 status file. Fixture only: the real
# plan42c.py is ChatGPT's and the plan42-harvest chat's (plan42_alchemy_bridge).
# Architecture: Tom Dyer.  Code: Claude (Opus 5.5), free-coder chat, 18 Dec 2026.
import json, sys
args = sys.argv[1:]
spec = json.load(open(args[0]))
text = json.dumps(spec)
if "--validate" in args:
    if "made_up_op" in text:
        print(json.dumps([{"op": "made_up_op", "path": "nodes[0].body[1]", "near": ["output"]}]))
        sys.exit(4)
    print("[]")
    sys.exit(0)
if "--compatibility" in args:
    path = args[args.index("--compatibility") + 1]
    status = "unresolved" if "made_up_op" in text else "native"
    json.dump({"target": "python3", "status": status}, open(path, "w"))
    sys.exit(0)
sys.exit(2)
