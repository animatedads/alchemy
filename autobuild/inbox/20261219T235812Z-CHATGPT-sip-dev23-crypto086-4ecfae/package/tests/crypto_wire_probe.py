"""Independent hashlib UAC verifies real SocketProvider SIP, all algorithms."""
import hashlib
import os
import pathlib
import re
import selectors
import socket
import subprocess
import time

here = pathlib.Path(__file__).resolve().parent
backend = os.environ.get("SIP_CRYPTO_BACKEND", "native")
prefix = [os.environ["REXX"]]
for algorithm, hash_name in (("MD5", "md5"), ("SHA-256", "sha256"),
                             ("SHA-512-256", "sha512_256")):
    def digest(data):
        return hashlib.new(hash_name, data.encode()).hexdigest()

    with subprocess.Popen(prefix + [str(here / "crypto_wire_server.rex"), algorithm],
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) as server:
        try:
            with selectors.DefaultSelector() as sel:
                sel.register(server.stdout, selectors.EVENT_READ)
                if not sel.select(15):
                    raise RuntimeError("SIP startup timeout")
                ready = server.stdout.readline().strip()
            if not ready.startswith("READY "):
                out, _ = server.communicate(timeout=5)
                raise RuntimeError(ready + "\n" + out)
            peer = ("127.0.0.1", int(ready.split()[1]))
            with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
                sock.bind(("127.0.0.1", 0))
                sock.settimeout(5)
                port = sock.getsockname()[1]
                uri = "sip:127.0.0.1"

                def request(seq, auth="", expires=300):
                    headers = [f"REGISTER {uri} SIP/2.0",
                               f"Via: SIP/2.0/UDP 127.0.0.1:{port};branch=z9hG4bKcrypto{seq};rport",
                               "From: <sip:1001@127.0.0.1>;tag=crypto-wire",
                               "To: <sip:1001@127.0.0.1>", "Call-ID: crypto-wire-test",
                               f"CSeq: {seq} REGISTER", f"Contact: <sip:1001@127.0.0.1:{port}>",
                               f"Expires: {expires}", "Max-Forwards: 70", "Content-Length: 0"]
                    if auth:
                        headers.append("Authorization: " + auth)
                    return ("\r\n".join(headers) + "\r\n\r\n").encode()

                def transact(data, code):
                    sock.sendto(data, peer)
                    reply, source = sock.recvfrom(65536)
                    assert source == peer and reply.startswith(f"SIP/2.0 {code} ".encode())
                    return reply

                def authorization(reply, password):
                    challenge = re.search(rb"(?im)^WWW-Authenticate: (.*)\r$", reply).group(1).decode()
                    nonce = re.search(r'nonce="([^"]+)"', challenge).group(1)
                    assert f"algorithm={algorithm}" in challenge
                    ha1 = digest("1001:crypto-wire:" + password)
                    ha2 = digest("REGISTER:" + uri)
                    response = digest(f"{ha1}:{nonce}:00000001:fixed-cnonce:auth:{ha2}")
                    return (f'Digest username="1001", realm="crypto-wire", nonce="{nonce}", '
                            f'uri="{uri}", response="{response}", algorithm={algorithm}, '
                            'qop=auth, nc=00000001, cnonce="fixed-cnonce"')

                start = time.perf_counter()
                challenge = transact(request(1), 401)
                bad = transact(request(2, authorization(challenge, "wrong-password")), 401)
                auth = authorization(bad, "fixture-only")
                valid = request(3, auth)
                accepted = transact(valid, 200)
                assert transact(valid, 200) == accepted
                replay = transact(request(4, auth), 401)
                transact(request(5, authorization(replay, "fixture-only"), 0), 200)
                elapsed = (time.perf_counter() - start) * 1000
            out, _ = server.communicate(timeout=10)
            print(out, end="")
            assert server.returncode == 0, server.returncode
            assert f"PASS independent wire crypto {backend} {algorithm}" in out
            print(f"BENCH {backend} {algorithm} six REGISTER exchanges {elapsed:.3f} ms")
        finally:
            if server.poll() is None:
                server.kill()
                server.wait()
