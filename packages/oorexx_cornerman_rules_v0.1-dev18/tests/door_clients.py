"""door_clients.py -- programs of a customer against the real core over TLS: the snippets as rules.snippet
gives them, and hostile addresses sent as raw bytes. python3 door_clients.py DIR PORT KEY KEY2 KEY3 CA
Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24."""
import os, shutil, socket, ssl, subprocess, sys, tempfile, time
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(here); D, port, key, key2, key3, ca = sys.argv[1:7]; A = "https://localhost:" + port
env = {k: v for k, v in os.environ.items() if "proxy" not in k.lower()}; env.update(CORNERMAN_URL=A, SSL_CERT_FILE=ca, NODE_EXTRA_CA_CERTS=ca, CURL_CA_BUNDLE=ca); code = {}
for n in ("python", "javascript", "php", "oorexx", "curl"): code[n] = open("%s/snip.%s" % (D, n)).read().replace("https://cornerman.rasenfalcon.com", A)
bad = []
def run(name, cmd, text, file, want, k=key, extra=()):
    if not shutil.which(cmd[0]): print("SKIP", name); return
    with tempfile.TemporaryDirectory() as d:
        open(d + "/" + file, "w").write(text)
        for x in extra: shutil.copy(root + "/clients/" + x, d)
        r = subprocess.run(cmd + [file], cwd=d, env=dict(env, CORNERMAN_KEY=k, REXX_PATH=d + ":" + env.get("REXX_PATH", "")), capture_output=True, text=True, timeout=60)
    if not want("IT IS YES" in r.stdout, r.returncode, r.stdout + r.stderr): bad.append("%s rc=%d %s %s" % (name, r.returncode, r.stdout[-300:], r.stderr[-400:]))
def both(name, cmd, text, file, extra=()):
    old = text; new = text
    for a, b in (("age=0", "age=44"), ('"age":0', '"age":44'), ("'age' => 0", "'age' => 44"), ('"age", 0', '"age", 44')): new = new.replace(a, b)
    run(name + " yes", cmd, new, file, lambda y, c, o: y and c == 0, extra=extra); run(name + " no", cmd, old, file, lambda y, c, o: not y and c == 0, extra=extra)
    
    for what, k in (("wrong key", "cmk_" + "0" * 65), ("no key", "")):
        run(name + " " + what, cmd, new, file, lambda y, c, o, k=k: not y and c != 0 and "CORNERMAN_KEY" in o and "UNAUTHENTICATED" in o and (not k or k not in o), k, extra)
    run(name + " no such endpoint", cmd, new.replace("checkPermitted", "nowhere"), file, lambda y, c, o: not y and c != 0 and "NOT_FOUND" in o and "nowhere" in o, extra=extra)
both("python", ["python3"], code["python"].replace("    ...", "    print('IT IS YES')"), "a.py", ["cornerman_rules.py"])
both("javascript", ["node"], code["javascript"].replace("  // ...", "  console.log('IT IS YES')"), "a.mjs")
both("php", ["php", "-d", "curl.cainfo=" + ca], code["php"].replace("  // ...", "  echo 'IT IS YES';"), "a.php")
both("oorexx", ["rexx"], code["oorexx"].replace('say "..."', 'say "IT IS YES"'), "a.rex", ["decide.cls"])
run("curl", ["sh"], code["curl"], "a.sh", lambda y, c, o: '"permitted":"no"' in o)
print("SNIPPETS", "ok" if not bad else " | ".join(bad))
# hostile addresses: the bytes go out as they are; what no HTTP request line can hold is left out
ctx = ssl.create_default_context(cafile=ca); un = lambda h: bytes.fromhex(h[1:])
def raw(line, heads, k):
    with ctx.wrap_socket(socket.create_connection(("127.0.0.1", int(port)), 20), server_hostname="localhost") as s:
        s.sendall(line + b" HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\nAuthorization: Bearer " + k.encode() + b"\r\n" + heads + b"\r\n"); b = b""
        while True:
            x = s.recv(65536)
            if not x: return b
            b += x
n = 0; slow = []; ins = open(D + "/roads.in", "w"); outs = open(D + "/roads.out", "w")
for l in open(D + "/roads.txt"):
    name, p, q, v = l.split(); a, b, c = un(p), un(q), un(v)
    if name != "move" or any(x < 33 or x in b"#?" for x in a) or any(x < 33 or x in b"#" for x in b) or any(x < 32 for x in c) or n == 200: continue
    t = time.time(); r = raw(b"GET /api/gateway/move" + a + (b"?" + b if b else b""), b"Decision-Stage: dev\r\nX-Client: " + c + b"\r\n", key2 if n < 100 else key3); slow.append(time.time() - t); n += 1
    head = r.split(b"\r\n\r\n")[0].decode("latin1").split("\r\n"); st = head[0].split()[1]; loc = [h.split(": ", 1)[1] for h in head if h.lower().startswith("location:")]
    ins.write(l); outs.write(st + " " + (loc[0] if loc else "") + "\n")
ins.close(); outs.close()
r = subprocess.run(["python3", "-I", here + "/roads.py", "judge", D + "/roads.in", D + "/roads.out"], capture_output=True, text=True); print("ROADS", r.stdout.strip().replace("\n", " | "))
r = raw(b"GET /api/gateway/twice", b"X-Region: UK\r\nX-Region: EU\r\n", key); print("TWICE", r.split(b"\r\n\r\n", 1)[1].decode()[:300])
slow.sort(); print("TIME a gateway call over TLS, a new connection each: middle %.0f ms, slowest %.0f ms" % (slow[len(slow) // 2] * 1000, slow[-1] * 1000))
