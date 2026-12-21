#!/usr/bin/env python3
"""Integration test of the ooRexx/Foreign Runtime/OpenSSL server."""
import http.client
import os
from pathlib import Path
import socket
import ssl
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]


def exercise(port, version):
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    context.check_hostname = False
    context.verify_mode = ssl.CERT_NONE  # isolated self-signed test certificate
    context.minimum_version = context.maximum_version = version

    def connect(session=None):
        raw = socket.create_connection(("127.0.0.1", port), timeout=5)
        try:
            return context.wrap_socket(raw, server_hostname="localhost", session=session)
        except BaseException:
            raw.close()
            raise

    def request(sock, close=False):
        connection = b"close" if close else b"keep-alive"
        sock.sendall(b"GET /healthz HTTP/1.1\r\nHost: localhost\r\nConnection: " + connection + b"\r\n\r\n")
        response = http.client.HTTPResponse(sock)
        response.begin()
        body = response.read()
        assert response.status == 200, (response.status, body)
        response.close()

    with connect() as sock:
        assert not sock.session_reused
        request(sock)
        request(sock)
        session = sock.session
        assert session.has_ticket, "server did not issue a ticket"
        request(sock, close=True)
    with connect(session) as sock:
        assert sock.session_reused, "server declined session resumption"
        request(sock, close=True)
    print(f"PASS {version.name} full handshake, keep-alive, ticket, resumed handshake", flush=True)


def main():
    with tempfile.TemporaryDirectory() as directory:
        tmp = Path(directory)
        cert, key, log = tmp / "cert.pem", tmp / "key.pem", tmp / "server.log"
        subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes",
                        "-keyout", str(key), "-out", str(cert), "-days", "1",
                        "-subj", "/CN=localhost"], check=True, capture_output=True)
        with socket.socket() as reservation:
            reservation.bind(("127.0.0.1", 0))
            port = reservation.getsockname()[1]
        with log.open("w") as output:
            server = subprocess.Popen(["bash", str(ROOT / "start.sh"), "--cert", str(cert),
                                       "--key", str(key), "--port", str(port), "--workers", "2"],
                                      stdout=output, stderr=subprocess.STDOUT, env=os.environ.copy())
            try:
                for _ in range(100):
                    if "OOREXX_HTTPS_READY" in log.read_text():
                        break
                    if server.poll() is not None:
                        raise RuntimeError(log.read_text())
                    time.sleep(.1)
                else:
                    raise RuntimeError("server readiness timeout: " + log.read_text())
                exercise(port, ssl.TLSVersion.TLSv1_2)
                exercise(port, ssl.TLSVersion.TLSv1_3)
                for _ in range(50):
                    contents = log.read_text()
                    if contents.count("resumed=1") >= 2 and contents.count("resumed=0") >= 2:
                        break
                    time.sleep(.1)
                else:
                    raise AssertionError("missing server-side resumption evidence: " + log.read_text())
                print("PASS server-side SSL_session_reused telemetry", flush=True)
            finally:
                server.terminate()
                try:
                    server.wait(timeout=3)
                except subprocess.TimeoutExpired:
                    server.kill()
                    server.wait()


if __name__ == "__main__":
    main()
