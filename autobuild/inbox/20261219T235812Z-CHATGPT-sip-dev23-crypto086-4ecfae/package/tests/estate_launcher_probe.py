"""Boot through the actual estate launcher with a trusted loopback fixture."""
import hashlib
import os
from pathlib import Path
import re
import selectors
import socket
import subprocess

here = Path(__file__).resolve().parent
command = [os.environ["REXX"], str(here.parent / "examples/estate_registrar.rex"),
           str(here / "estate_bootstrap_fixture.rex"), "127.0.0.1", "0", "launcher-test"]
with subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) as server:
    try:
        with selectors.DefaultSelector() as sel:
            sel.register(server.stdout, selectors.EVENT_READ)
            if not sel.select(15):
                raise RuntimeError("estate launcher startup timeout")
            ready = server.stdout.readline().strip()
        match = re.fullmatch(r"SIP ready on 127\.0\.0\.1:(\d+) realm launcher-test", ready)
        if not match:
            raise RuntimeError("estate launcher did not start: " + ready)
        peer = ("127.0.0.1", int(match.group(1)))
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
            sock.bind(("127.0.0.1", 0))
            sock.settimeout(5)
            port = sock.getsockname()[1]
            uri = "sip:127.0.0.1"
            def transact(seq, status, auth=""):
                headers = [f"REGISTER {uri} SIP/2.0",
                           f"Via: SIP/2.0/UDP 127.0.0.1:{port};branch=z9hG4bKlaunch{seq};rport",
                           "From: <sip:1001@127.0.0.1>;tag=launcher",
                           "To: <sip:1001@127.0.0.1>", "Call-ID: launcher-test",
                           f"CSeq: {seq} REGISTER", f"Contact: <sip:1001@127.0.0.1:{port}>",
                           "Expires: 60", "Max-Forwards: 70", "Content-Length: 0"]
                if auth:
                    headers.append("Authorization: " + auth)
                sock.sendto(("\r\n".join(headers) + "\r\n\r\n").encode(), peer)
                result, source = sock.recvfrom(65536)
                if source != peer or not result.startswith(f"SIP/2.0 {status} ".encode()):
                    raise RuntimeError(f"unexpected SIP response: {result.splitlines()[0]}")
                return result
            challenge = transact(1, 401)
            nonce = re.search(rb'nonce="([^"]+)"', challenge).group(1).decode()
            digest = lambda s: hashlib.sha256(s.encode()).hexdigest()
            ha1 = digest("1001:launcher-test:fixture-sip-password")
            ha2 = digest("REGISTER:" + uri)
            response = digest(f"{ha1}:{nonce}:00000001:fixture:auth:{ha2}")
            auth = (f'Digest username="1001", realm="launcher-test", nonce="{nonce}", '
                    f'uri="{uri}", response="{response}", algorithm=SHA-256, '
                    'qop=auth, nc=00000001, cnonce="fixture"')
            transact(2, 200, auth)
        print("PASS actual zonal estate launcher", os.environ.get("SIP_CRYPTO_BACKEND", "native"))
    finally:
        if server.poll() is None:
            server.terminate()
            try:
                server.communicate(timeout=5)
            except subprocess.TimeoutExpired:
                server.kill()
                server.communicate()
