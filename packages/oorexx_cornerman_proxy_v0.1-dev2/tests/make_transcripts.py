"""make_transcripts.py FOLDER CERT KEY - records TLS connections made by OpenSSL (through Python's ssl,
not our code) with their key log lines, one set of files for each version and cipher."""
import os, socket, ssl, sys, threading
folder, cert, key = sys.argv[1:4]
def one(name, version, ciphers12=None, rekey=False, big=False):
    s = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); s.load_cert_chain(cert, key)
    c = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT); c.load_verify_locations(cert)
    s.minimum_version = s.maximum_version = c.minimum_version = c.maximum_version = version
    if ciphers12: c.set_ciphers(ciphers12)
    c.keylog_filename = os.path.join(folder, name + ".keys")
    a, b, x, y = ssl.MemoryBIO(), ssl.MemoryBIO(), ssl.MemoryBIO(), ssl.MemoryBIO()
    cl, sv = c.wrap_bio(a, b, server_hostname="localhost"), s.wrap_bio(x, y, server_side=True)
    up, down = b"", b""
    def move():
        nonlocal up, down
        d = b.read(); up += d; x.write(d)
        d = y.read(); down += d; a.write(d)
    for _ in range(6):
        for o in (cl, sv):
            try: o.do_handshake()
            except ssl.SSLWantReadError: pass
            move()
    body = (b"needle in the page " * (9000 if big else 3))
    cl.write(b"GET /secret-page HTTP/1.1\r\nhost: localhost\r\n\r\n"); move(); sv.read(9999)
    answer = b"HTTP/1.1 200 OK\r\ncontent-type: text/plain\r\ncontent-length: %d\r\n\r\n" % len(body) + body
    for i in range(0, len(answer), 16000): sv.write(answer[i:i+16000]); move()
    open(os.path.join(folder, name + ".up"), "wb").write(up); open(os.path.join(folder, name + ".down"), "wb").write(down)
    open(os.path.join(folder, name + ".answer"), "wb").write(answer)
    print(name, cl.version(), cl.cipher()[0])
V = ssl.TLSVersion
one("t13", V.TLSv1_3); one("t13big", V.TLSv1_3, big=True)
for n, c in (("t12a", "ECDHE-RSA-AES128-GCM-SHA256"), ("t12b", "ECDHE-RSA-AES256-GCM-SHA384"), ("t12c", "ECDHE-RSA-CHACHA20-POLY1305"), ("t12cbc", "ECDHE-RSA-AES128-SHA256")): one(n, V.TLSv1_2, c)
