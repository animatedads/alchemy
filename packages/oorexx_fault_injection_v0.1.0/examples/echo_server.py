#!/usr/bin/env python3
"""Tiny echo server for the socket fault examples.

Usage: python3 echo_server.py [PORT]   (default 18765)
Serves connections until killed; replies PONG to each line.
"""
import socket
import sys
import threading

port = int(sys.argv[1]) if len(sys.argv) > 1 else 18765
srv = socket.socket()
srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
srv.bind(("127.0.0.1", port))
srv.listen(5)
print(f"echo server on 127.0.0.1:{port}", flush=True)


def serve(conn):
    with conn:
        buf = b""
        while True:
            data = conn.recv(4096)
            if not data:
                return
            buf += data
            while b"\n" in buf:
                line, buf = buf.split(b"\n", 1)
                conn.sendall(b"PONG " + line + b"\n")


while True:
    conn, _ = srv.accept()
    threading.Thread(target=serve, args=(conn,), daemon=True).start()
