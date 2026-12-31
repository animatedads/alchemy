"""origin.py HTTPPORT LOG [HTTPSPORT CERT KEY] - the web server at the other end, for the tests. Python on purpose:
a judge that shares no code with the proxy. Every request that arrives is one line in LOG.
Architecture: Tom Dyer. Code: Claude (Opus 5.6)."""
import gzip, http.server, ssl, sys, threading, time
from urllib.parse import urlsplit
port, log = int(sys.argv[1]), sys.argv[2]; lock = threading.Lock()
ARTICLE = """<!doctype html><html><head><title>Rasen &amp; Falcon shipping news</title>
<script src="http://www.google-analytics.com/ga.js"></script><script>var kept = "</b>needle-in-script";</script>
<link rel=preconnect href="//doubleclick.net"></head><body><h1>Harbour report</h1>
<p>The mice in the harbour ate the caf&eacute; ledger on Tuesday.</p>
<img src="http://pixel.example.net/p.gif" width="1" height="1"><img src="/chart.png" width=10 height=10>
<a href="/two" ping="http://pixel.example.net/ping">Second page</a> <a href="/three">Third</a> <a href="/logout">Log out</a>
<a href="/report.pdf">File</a> <a href="/chart.png">Picture</a> <a href="/four?x=1">Query</a> <a rel=nofollow href="/five">No</a>
<a href="http://elsewhere.example/">Out</a></body></html>"""
P = lambda t, b: f"<!doctype html><html><head><title>{t}</title></head><body>{b}</body></html>"
class H(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def log_message(self, *a): pass
    def out(self, body, status=200, type_="text/html; charset=utf-8", h=(), raw=False):
        if isinstance(body, str): body = body.encode()
        self.send_response(status); self.send_header("Content-Type", type_)
        if status != 304: self.send_header("Content-Length", str(len(body)))
        for k, v in h: self.send_header(k, v)
        self.end_headers()
        if self.command != "HEAD" and status != 304: self.wfile.write(body)
    def do(self):
        n = int(self.headers.get("Content-Length") or 0); data = self.rfile.read(n)
        if self.headers.get("Transfer-Encoding"):
            while True:
                k = int(self.rfile.readline(), 16); data += self.rfile.read(k); self.rfile.readline()
                if not k: break
        p = urlsplit(self.path).path; s = "https" if isinstance(self.connection, ssl.SSLSocket) else "http"
        with lock, open(log, "a") as f:
            f.write(f"{s} {self.command} {self.path} from={self.client_address[0]} cookie=[{self.headers.get('Cookie','')}] referer=[{self.headers.get('Referer','')}] purpose=[{self.headers.get('Sec-Purpose','')}] cond=[{self.headers.get('If-None-Match','')}] pa=[{self.headers.get('Proxy-Authorization','')}] xc=[{'x-cornerman' in str(self.headers).lower()}] body=[{data[:60].decode('latin-1')}]\n")
        M = [("Cache-Control", "max-age=600")]
        if p == "/article": time.sleep(0.4); return self.out(ARTICLE, h=M + [("ETag", '"a1"')])
        if p in ("/two", "/three", "/five", "/four", "/logout"): return self.out(P("Page " + p[1:], f"<p>This is page {p[1:]}, about lighthouses.</p>"), h=M)
        if p == "/plain": return self.out(P("Plain", "<p>nothing said about time</p>"))
        if p == "/nostore": return self.out(P("NS", str(time.time())), h=[("Cache-Control", "no-store")])
        if p == "/private": return self.out(P("Mine", "<p>for " + self.headers.get("Cookie", "nobody") + "</p>"), h=[("Cache-Control", "private, max-age=600")])
        if p == "/account": return self.out(P("Account", "<p>balance of " + self.headers.get("Cookie", "nobody") + " walrus</p>"), h=M)
        if p == "/setcookie": return self.out(P("SC", "<p>x</p>"), h=M + [("Set-Cookie", "sid=1"), ("Set-Cookie", "b=2, x")])
        if p == "/etag":
            if self.headers.get("If-None-Match") == '"e1"': return self.out("", 304, h=[("ETag", '"e1"')])
            return self.out(P("Tagged", "<p>tag</p>"), h=[("ETag", '"e1"'), ("Cache-Control", "no-cache")])
        if p == "/vary": return self.out(P("V", "<p>" + self.headers.get("Accept-Language", "-") + "</p>"), h=M + [("Vary", "Accept-Language, Accept-Encoding")])
        if p == "/where": return self.out(P("Where", "<p>Same line.</p><p>You are in %s.</p>" % {"127.0.0.2": "London", "127.0.0.3": "New York"}.get(self.client_address[0], "Paisley")), h=M)
        if p == "/chart.png": return self.out(b"\x89PNG" + bytes(range(256)) * 40, type_="image/png", h=M)
        if p == "/big.bin":
            self.send_response(200); self.send_header("Content-Type", "application/octet-stream"); self.send_header("Transfer-Encoding", "chunked"); self.end_headers()
            for i in range(200):
                c = bytes([i]) * 50000; self.wfile.write(b"%x\r\n" % len(c) + c + b"\r\n")
            return self.wfile.write(b"0\r\n\r\n")
        if p == "/gz": return self.out(gzip.compress(P("Zipped", "<p>a compressed porcupine</p>").encode()), h=M + [("Content-Encoding", "gzip")])
        if p == "/xss": return self.out(P("<script>alert(1)</script>", "<p>&lt;img src=x onerror=alert(2)&gt; badger</p>"), h=M)
        if p == "/short":
            self.send_response(200); self.send_header("Content-Type", "text/html"); self.send_header("Content-Length", "5000"); self.end_headers(); self.wfile.write(b"<p>cut"); self.close_connection = True; return
        if p == "/twolengths": self.wfile.write(b"HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nContent-Length: 3\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n\r\n"); self.close_connection = True; return
        if p == "/spoof": return self.out(P("S", "s"), h=[("X-Cornerman-Proxy", "HIT"), ("Connection", "x-secret-hop"), ("X-Secret-Hop", "1")])
        if p == "/take": return self.out(P("Took", "<p>took " + data.decode("latin-1") + "</p>"))
        return self.out(P("404", "none"), 404)
    do_GET = do_POST = do_HEAD = do_PUT = do
S = type("S", (http.server.ThreadingHTTPServer,), {"request_queue_size": 100})
if len(sys.argv) > 3:
    t = S(("127.0.0.1", int(sys.argv[3])), H); c = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain(sys.argv[4], sys.argv[5]); t.socket = c.wrap_socket(t.socket, server_side=True)
    threading.Thread(target=t.serve_forever, daemon=True).start()
S(("127.0.0.1", port), H).serve_forever()
