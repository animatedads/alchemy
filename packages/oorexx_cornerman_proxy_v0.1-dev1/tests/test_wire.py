"""test_wire.py - the proxy's TCP listener spoken to byte by byte. Python: a judge that shares no code with it.
Architecture: Tom Dyer. Code: Claude (Opus 5.6)."""
import base64, os, re, socket, sys, threading, time
B, W, T = int(os.environ["B"]), os.environ["W"], os.environ["TOKEN"]; O = f"http://127.0.0.1:{B}"; n = bad = 0
def ok(what, good, more=""):
    global n, bad; n += 1
    if not good: bad += 1; print("  FAIL", what, str(more)[:300])
def sign(user, token=T): return "Proxy-Authorization: Basic " + base64.b64encode(f"{user}:{token}".encode()).decode() + "\r\n"
def raw(data, port=B + 2, wait=15):
    s = socket.create_connection(("127.0.0.1", port)); s.settimeout(wait); s.sendall(data); out = b""
    try:
        while True:
            d = s.recv(65536)
            if not d: break
            out += d
    except (TimeoutError, ConnectionResetError): pass
    s.close(); return out
def get(url, user="tom", h="", method="GET", body=b"", port=B + 2, token=T):
    if body: h += f"Content-Length: {len(body)}\r\n"
    a = raw(f"{method} {url} HTTP/1.1\r\nHost: x\r\nAccept: text/html\r\nConnection: close\r\n{sign(user, token)}{h}\r\n".encode() + body, port)
    head, _, b = a.partition(b"\r\n\r\n"); m = re.match(rb"HTTP/1.1 (\d+)", head)
    return int(m[1]) if m else 0, head.decode("latin-1"), b
def seen(path): return sum(1 for l in open(W + "/log") if f" {path} " in l)
def last(path): return [l for l in open(W + "/log") if f" {path} " in l][-1]
P = "http://proxy.cornerman"; C = "X-Cornerman-Control: 1\r\n"
# who may use it
ok("no user: 407", b" 407 " in raw(f"GET {O}/two HTTP/1.1\r\nHost: x\r\n\r\n".encode())); ok("a wrong token: 407", get(O + "/two", token="0" * 32)[0] == 407)
ok("CONNECT without a user: 407", b" 407 " in raw(f"CONNECT localhost:{B+1} HTTP/1.1\r\n\r\n".encode())); ok("an unknown route in the name: 407", get(O + "/two", "tom@mars")[0] == 407)
# the ways into the estate that a proxy must not be
for u, s in ((f"http://127.0.0.1:{B+2}/", 403), ("http://169.254.169.254/latest/meta-data/", 403), ("http://10.0.0.1/", 403), ("http://localhost:22/", 403), ("ftp://127.0.0.1/", 400), ("http://a@127.0.0.1/", 400), ("file:///etc/passwd", 400)):
    r = get(u); ok(f"refused: {u}", r[0] == s, r)
for t in ("127.0.0.1:22", "localhost:22", "169.254.169.254:443", "10.0.0.1:443"): ok("CONNECT refused: " + t, b" 403 " in raw(f"CONNECT {t} HTTP/1.1\r\n{sign('tom')}\r\n".encode()))
ok("our own fields do not go out, nor the token", "pa=[]" in (get(O + "/five", h="X-Cornerman-Test: 1\r\n") and last("/five")) and "xc=[False]" in last("/five"), last("/five"))
# messages that two programs could read differently
for what, m in (("two lengths", "Content-Length: 4\r\nTransfer-Encoding: chunked\r\n"), ("different lengths", "Content-Length: 4\r\nContent-Length: 5\r\n"), ("a signed length", "Content-Length: +4\r\n"), ("a folded line", "X-A: 1\r\n b\r\n"), ("a blank before the colon", "Content-Length : 4\r\n"), ("a bare line feed", "X-A: 1\nX-B: 2\r\n"), ("an unknown transfer coding", "Transfer-Encoding: gzip, chunked\r\n")):
    a = raw(f"POST {O}/take HTTP/1.1\r\nHost: x\r\n{sign('tom')}{m}\r\nabcd".encode(), wait=3); ok("400: " + what, a.startswith(b"HTTP/1.1 400"), a)
ok("none of them reached the server", seen("/take") == 0)
r = get(O + "/twolengths"); ok("an answer with two lengths: 502", r[0] == 502, r); r = get(O + "/short"); ok("an answer that breaks off is not given as whole, nor kept", r[0] == 502 and get(O + "/short")[0] == 502, r)
r = get(O + "/spoof"); ok("a server cannot speak as the proxy", "HIT" not in r[1] and "secret-hop" not in r[1].lower(), r[1])
# passing on
r = get(O + "/take", method="POST", body=b"a=1&b=2"); ok("POST arrives whole", b"took a=1&b=2" in r[2], r); get(O + "/take", method="POST", body=b"a=1&b=2"); ok("POST is never kept", seen("/take") == 2)
a = raw(f"POST {O}/take HTTP/1.1\r\nHost: x\r\nTransfer-Encoding: chunked\r\nConnection: close\r\n{sign('tom')}\r\n3\r\nabc\r\n4;x=1\r\ndefg\r\n0\r\n\r\n".encode()); ok("a chunked POST arrives whole", b"took abcdefg" in a, a)
a = raw(f"POST {O}/take HTTP/1.1\r\nHost: x\r\nExpect: 100-continue\r\nContent-Length: 2\r\nConnection: close\r\n{sign('tom')}\r\nhi".encode()); ok("100-continue", a.startswith(b"HTTP/1.1 100") and b"took hi" in a, a)
a = raw(f"GET {O}/big.bin HTTP/1.1\r\nHost: x\r\nConnection: close\r\n{sign('tom')}\r\n".encode()); b = a.split(b"\r\n\r\n", 1)[1]; out = b""
while b:
    k, _, b = b.partition(b"\r\n"); k = int(k, 16); out += b[:k]; b = b[k + 2:]
    if not k: break
ok("10 MB pass without a changed byte", out == b"".join(bytes([i]) * 50000 for i in range(200)), len(out))
a = raw(f"GET {O}/big.bin HTTP/1.0\r\n{sign('tom')}\r\n".encode()).split(b"\r\n\r\n", 1)[1]; ok("the same to an HTTP/1.0 client, which knows no chunks", a == out, len(a))
r = get(O + "/chart.png"); ok("a picture passes byte for byte", r[2] == b"\x89PNG" + bytes(range(256)) * 40); get(O + "/chart.png"); ok("and is kept once a browser asked", seen("/chart.png") == 1)
s = socket.create_connection(("127.0.0.1", B + 2)); s.settimeout(10); two = b""
s.sendall((f"GET {O}/three HTTP/1.1\r\nHost: x\r\n{sign('tom')}\r\n" * 2).encode()); t0 = time.time()
while two.count(b"lighthouses") < 2 and time.time() - t0 < 8: two += s.recv(65536)
s.close(); ok("two requests on one connection", two.count(b"HTTP/1.1 200") == 2, two)
r = get(O + "/chart.png", method="HEAD"); ok("HEAD has no body", r[0] == 200 and r[2] == b"", r)
r = get(O + "/gz"); ok("gzip that nobody asked for is opened", b"compressed porcupine" in r[2] and "content-encoding" not in r[1].lower(), r)
# what is kept, for whom, how long
get(O + "/nostore"); get(O + "/nostore"); ok("no-store is not kept", seen("/nostore") == 2)
get(O + "/plain"); r = get(O + "/plain", "ann"); ok("our own period, when the server says nothing", seen("/plain") == 1 and "HIT" in r[1], r[1])
get(O + "/plain", h="Cache-Control: no-cache\r\n"); ok("a reload asks the server", seen("/plain") == 2)
r = get(O + "/private", h="Cookie: tom\r\n"); q = get(O + "/private", "ann"); ok("a private page is not for another user", b"for tom" in r[2] and b"for nobody" in q[2], q)
r = get(O + "/account", h="Cookie: tom=7\r\n"); q = get(O + "/account", "ann"); ok("a signed-in page is not for another user, though the server did not say private", b"tom=7" in r[2] and b"tom" not in q[2], q)
q = get(O + "/account", "ann", "Cookie: ann=8\r\n"); ok("nor is the page for everybody given to who is signed in", b"ann=8" in q[2], q); get(O + "/account", h="Cookie: tom=7\r\n"); ok("but its own user gets it from the shelf", seen("/account") == 3, seen("/account"))
r = get(O + "/setcookie"); ok("both cookies arrive, apart", r[1].count("Set-Cookie: ") == 2, r[1]); r = get(O + "/setcookie", "ann"); ok("a page with cookies is not for another user", seen("/setcookie") == 2); r = get(O + "/setcookie"); ok("and a kept one gives no cookie again", "Set-Cookie" not in r[1] and "HIT" in r[1], r[1])
get(O + "/etag"); r = get(O + "/etag"); ok("asked again by its tag, and given from here", "RENEWED" in r[1] and b"<p>tag</p>" in r[2] and 'cond=["e1"]' in last("/etag"), r)
r = get(O + "/etag", h='If-None-Match: "e1"\r\n'); ok("the client's own tag: 304", r[0] == 304 and r[2] == b"", r)
get(O + "/vary", h="Accept-Language: en\r\n"); r = get(O + "/vary", h="Accept-Language: cy\r\n"); q = get(O + "/vary", h="Accept-Language: en\r\n"); ok("Vary is kept to", b">cy<" in r[2] and b">en<" in q[2] and seen("/vary") == 2, (r, q))
r = get(O + "/nothing-here", h="Cache-Control: only-if-cached\r\n"); ok("only-if-cached asks nobody", r[0] == 504 and seen("/nothing-here") == 0)
got = []; th = [threading.Thread(target=lambda i=i: got.append(get(O + "/article?crowd", "tom" if i % 2 else "ann")[0])) for i in range(12)]; [t.start() for t in th]; [t.join() for t in th]; ok("twelve at once, one retrieval", got == [200] * 12 and seen("/article?crowd") == 1, (got, seen("/article?crowd")))
got = []; th = [threading.Thread(target=lambda: got.append(get(O + "/nostore?crowd")[2])) for i in range(8)]; [t.start() for t in th]; [t.join() for t in th]; ok("eight at once for what may not be kept: each its own", len(set(got)) == 8, len(set(got)))
# trackers
r = get("http://www.google-analytics.com/ga.js"); ok("a tracker is refused", r[0] == 403, r); ok("over CONNECT too", b" 403 " in raw(f"CONNECT stats.g.doubleclick.net:443 HTTP/1.1\r\n{sign('tom')}\r\n".encode()))
r = get(O + "/two?utm_source=x&gclid=1&a=b"); ok("tracking is taken off the address, the rest stays", seen("/two?a=b") == 1, open(W + "/log").read()[-600:])
get(O + "/five?r", h="Referer: http://other.example/private/path?id=9\r\n"); ok("another site is told where from, not which page", "referer=[http://other.example/]" in last("/five?r"), last("/five?r"))
r = get(O + "/article?t"); t = r[2].decode(); ok("a tracker's script, link, one-point picture and ping are taken out, the rest of the page is as it was", not re.search("google|doubleclick|pixel", t) and 'needle-in-script' in t and '/chart.png" width=10' in t and '<a href="/two">Second page</a>' in t, t)
get(O + "/five?c", h="Cookie: id=1\r\nSec-Fetch-Site: cross-site\r\nSec-Fetch-Dest: image\r\n"); ok("a third party gets no cookie", "cookie=[]" in last("/five?c"), last("/five?c"))
# prefetch
time.sleep(1.5); log = open(W + "/log").read(); pre = {l.split()[2] for l in log.splitlines() if "purpose=[prefetch]" in l}
ok("prefetched: the pages it leads to, and only those", pre == {"/two", "/three"} or pre == {"/two"} or pre == {"/three"}, pre)
ok("prefetch carries no cookie", all("cookie=[]" in l for l in log.splitlines() if "prefetch" in l)); ok("never a picture, a file, a log-out, a query or nofollow", not pre & {"/chart.png", "/report.pdf", "/logout", "/four?x=1", "/five"})
# search: one place, one session
def find(q, user="tom"): return get(P + "/search?as=text&q=" + q, user)[2].decode()
ok("found by another form of the word", "/article" in find("mouse"), find("mouse")); ok("the text extender's language", "matches 1 " in find('%22walrus%22%20%26%20%22tom%22') or "/account" in find('%22walrus%22%20%26%20%22tom%22'), find('%22walrus%22%20%26%20%22tom%22'))
ok("nothing from inside a script", "matches 0" in find("needle-in-script"), find("needle-in-script")); ok("another session of the same user finds nothing", "matches 0 of 0" in find("mouse", "tom+other"), find("mouse", "tom+other"))
ok("another user does not find tom's page", "tom" not in find("walrus", "ann"), find("walrus", "ann")); ok("a question that cannot be read says why", find("%22open").startswith("problem"), find("%22open"))
get(O + "/xss"); r = get(P + "/search?q=badger"); ok("a page's words are only words on the search page", b"<script>alert" not in r[2] and b"<img src=x" not in r[2] and b"badger" in r[2] and "default-src 'none'" in r[1], r)
i = re.search(r"/page\?id=(\d+)", r[2].decode())[1]; r = get(P + f"/page?id={i}&q=badger"); ok("as you read it, marked", b"<mark>badger</mark>" in r[2] and b"<img src=x" not in r[2], r); ok("another session cannot open it", get(P + f"/page?id={i}", "ann")[0] == 404)
ok("another site cannot search in the user's name", get(P + "/search?q=mouse", h="Sec-Fetch-Site: cross-site\r\n")[0] == 403); ok("nor end the session", get(P + "/end", method="POST", body=b"x")[0] == 403)
ok("junk is not a key", get(P + "/keys", h=C, method="POST", body=b"CLIENT_RANDOM zz 11\n")[0] == 400)
# routes
for u, w in (("tom", "Paisley"), ("tom@london", "London"), ("tom@newyork", "New York")): r = get(O + "/where", u); ok(f"{u} is in {w}", f"You are in {w}".encode() in r[2], r)
ok("each route has its own copy", seen("/where") == 3); r = get(O + "/where", h="X-Cornerman-Route: newyork\r\n"); ok("a route for one request", b"New York" in r[2] and "HIT" in r[1], r)
r = get(P + f"/compare?as=text&a=london&b=newyork&url=http%3A%2F%2F127.0.0.1%3A{B}%2Fwhere"); t = r[2].decode(); ok("compare", "same 0" in t and "- You are in London." in t and "+ You are in New York." in t and "Same line" not in t, t)
ok("compare: an unknown route", get(P + "/compare?a=mars&b=london&url=http%3A%2F%2F127.0.0.1%2F")[0] == 400)
ok("a circle is broken", get(O + "/five?loop", h="Via: 1.1 proxy-a\r\n")[0] == 508)
# the end
r = get(P + "/end", h=C, method="POST", body=b"x"); ok("the session ends", r[2] == b"ended\n", r); ok("and what it read is gone", "matches 0 of 0" in find("mouse"), find("mouse")); k = seen("/private"); get(O + "/private", h="Cookie: tom\r\n"); ok("its shelf too", seen("/private") == k + 1)
log = open(W + "/a.log").read(); ok("the log has no path, token, cookie or word of a page", not re.search(r"/two|/private|ledger|cookie|" + T, log), re.findall(r".*(?:/two|/private|ledger|cookie).*", log)[:3]); ok("no request failed inside the proxy", "FAILED" not in log and "INTERROGATOR" not in log, [l for l in log.splitlines() if "FAILED" in l or "INTERROG" in l])
print("FAIL" if bad else "PASS", f"test_wire ({n} checks, {bad} bad)"); sys.exit(bad > 0)
