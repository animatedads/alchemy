"""client_server.py -- runs every snippet that rules.snippet gives against the real desk over
HTTP. With "browser" it also serves the page for browser_decide.mjs.
Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23."""
import http.server, os, shutil, subprocess, sys, tempfile, threading
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(here); lock = threading.Lock(); seen = []; mode = {"down": False, "refuse": None}
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def out(self, code, head, body):
        self.send_response(code)
        for k, v in head: self.send_header(k, v)
        self.send_header("content-length", str(len(body))); self.end_headers(); self.wfile.write(body)
    def do_GET(self):
        if self.path == "/decide.js": return self.out(200, [("content-type", "text/javascript")], open(root + "/clients/decide.js", "rb").read())
        if self.path == "/down": mode["down"] = True; return self.out(200, [], b"")
        if self.path == "/up": mode["down"] = False; return self.out(200, [], b"")
        if self.path == "/page": return self.out(200, [("content-type", "text/html; charset=utf-8")], page.encode())
        self.out(404, [], b"")
    def go(self):
        body = self.rfile.read(int(self.headers.get("content-length", 0))); seen.append((self.path, self.headers.get("authorization"), self.headers.get("decision-key"), body))
        if mode["down"]: return self.out(502, [], b"broken")
        if mode["refuse"]: return self.out(mode["refuse"][0], [("content-type", "application/json")], mode["refuse"][1])
        with lock:
            desk.stdin.write("%s %s %s %s\n" % (self.command, self.path, self.headers.get("origin", "none"), body.hex())); desk.stdin.flush(); a = desk.stdout.readline().split()
        self.out(int(a[0]), [tuple(x.split(": ", 1)) for x in bytes.fromhex(a[1][1:]).decode().splitlines()], bytes.fromhex(a[2][1:]))
    do_POST = go; do_OPTIONS = go
api = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H); shop = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H)
for s in (api, shop): threading.Thread(target=s.serve_forever, daemon=True).start()
A = "http://127.0.0.1:%d" % api.server_port; S = "http://127.0.0.1:%d" % shop.server_port
desk = subprocess.Popen(["rexx", here + "/serve.rex", str(shop.server_port)], cwd=root, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True); code = {}
for l in desk.stdout:
    if l.startswith("READY"): break
    if not l.startswith("SNIPPET"): print(l); continue
    w = l.split(); code[w[1]] = bytes.fromhex(w[2]).decode().replace("https://cornerman.rasenfalcon.com", A)
page = "<!doctype html><title>shop</title><body>" + code["html"]
if sys.argv[1:] == ["browser"]:
    print(S + "/page", flush=True); sys.stdin.readline(); desk.kill(); sys.exit()
bad = 0; env = dict(os.environ, CORNERMAN_KEY="k-123", CORNERMAN_URL=A)
def run(name, cmd, text, file, want, extra=()):
    global bad
    if not shutil.which(cmd[0]): print("SKIP", name, "is not on this machine"); return
    with tempfile.TemporaryDirectory() as d:
        open(d + "/" + file, "w").write(text)
        for x in extra: shutil.copy(root + "/clients/" + x, d)
        e = dict(env, REXX_PATH=d + ":" + env.get("REXX_PATH", "")); r = subprocess.run(cmd + [file], cwd=d, env=e, capture_output=True, text=True, timeout=60)
    ok = want(r.stdout, r.stderr, r.returncode); print("PASS" if ok else "FAIL", name, "" if ok else r.stdout[-500:] + r.stderr[-500:]); bad += not ok
def both(name, cmd, text, file, yes, extra=()):   # the snippet says yes for an adult, nothing for a child, and stops when nobody answers
    run(name + " yes", cmd, text.replace("age=0", "age=44").replace('"age":0', '"age":44').replace("'age' => 0", "'age' => 44").replace('"age", 0', '"age", 44'), file, lambda o, e, c: "IT IS YES" in o and c == 0, extra)
    run(name + " no", cmd, text, file, lambda o, e, c: "IT IS YES" not in o and c == 0, extra); mode["down"] = True
    run(name + " no answer stops", cmd, text, file, lambda o, e, c: "IT IS YES" not in o and c != 0 and "502" in o + e, extra); mode["down"] = False
    mode["refuse"] = (429, b'{"code":"ALLOWANCE_USED","detail":"the allowance of 5 WLU is \\"used\\"","requestId":"R1"}')
    run(name + " says why Cornerman refused", cmd, text, file, lambda o, e, c: "IT IS YES" not in o and c != 0 and "ALLOWANCE_USED" in o + e and "the allowance of 5 WLU" in o + e and "k-123" not in o + e, extra); mode["refuse"] = None
    old = env["CORNERMAN_KEY"]; env["CORNERMAN_KEY"] = "k-123\n"
    run(name + " a key with a line end", cmd, text, file, lambda o, e, c: c == 0 and "k-123" not in o + e, extra); env["CORNERMAN_KEY"] = "k-SECRET\nx: y"
    run(name + " a broken key is not printed", cmd, text, file, lambda o, e, c: c != 0 and "SECRET" not in o + e and "CORNERMAN_KEY" in o + e, extra)
    env["CORNERMAN_KEY"] = old
both("python", ["python3"], code["python"].replace("    ...", "    print('IT IS YES')"), "a.py", 0, ["cornerman_rules.py"])
both("javascript", ["node"], code["javascript"].replace("  // ...", "  console.log('IT IS YES')"), "a.mjs", 0)
both("php", ["php"], code["php"].replace("  // ...", "  echo 'IT IS YES';"), "a.php", 0)
both("oorexx", ["rexx"], code["oorexx"].replace('say "..."', 'say "IT IS YES"'), "a.rex", 0, ["decide.cls"])
run("curl", ["sh"], code["curl"], "a.sh", lambda o, e, c: '"permitted":"no"' in o)
run("python needs", ["python3"], "from cornerman_rules import *\ntry: decide('checkPermitted', place='UK')\nexcept NoDecision as e: print(e.status, e.needs)\ntry: decide('checkPermitted', age=44, place='FR')\nexcept NoDecision as e: print(e.status)\nprint(decide('checkPermitted', age=44, place='UK').answer['rulesChangeOn'])", "a.py", lambda o, e, c: o.split("\n")[:3] == ["INVALID ['age']", "GAP", "2027-02-01"], ["cornerman_rules.py"])
ok = all(a == "Bearer k-123" for p, a, k, b in seen) and all("?" not in p for p, *_ in seen); print("PASS" if ok else "FAIL", "the key travels in a header, and no address holds a parameter"); bad += not ok
desk.kill(); print("test_clients:", bad, "FAIL"); sys.exit(bad > 0)
