"""A MySQL client in a few lines, so that these tests need nothing but Python. Code: Claude (Opus 5.6)."""
import socket, hashlib, struct
class Lost(Exception): pass
class Tiny:
    def __init__(s, port, user=b'cats', pw=b'pw', db=None, timeout=60):
        s.k = socket.create_connection(('127.0.0.1', port), timeout=timeout); s.b = b''
        g = s.get(); i = g.index(b'\0', 1) + 5; salt = g[i:i+8]; i += 9 + 2 + 1 + 2 + 2 + 1 + 10; salt += g[i:i+12]
        h = lambda x: hashlib.sha1(x).digest(); a = h(pw); tok = bytes(x ^ y for x, y in zip(a, h(salt + h(a))))
        caps = 0x1 | 0x4 | 0x200 | 0x2000 | 0x8000 | 0x80000 | (8 if db else 0)
        s.n = 1; s.put(struct.pack('<IIB23x', caps, 1 << 24, 45) + user + b'\0' + bytes([20]) + tok + ((db + b'\0') if db else b'') + b'mysql_native_password\0')
        r = s.get()
        if r[:1] == b'\xfe':                       # the server asks for the old way of proving the password
            salt = r[r.index(b'\0', 1) + 1:][:20]; s.put(bytes(x ^ y for x, y in zip(a, h(salt + h(a))))); r = s.get()
        if r[:1] == b'\xff': raise Lost(r)
    def put(s, p): s.k.sendall(struct.pack('<I', len(p))[:3] + bytes([s.n]) + p)
    def need(s, n):
        while len(s.b) < n:
            x = s.k.recv(65536)
            if not x: raise Lost('line lost')
            s.b += x
        r, s.b = s.b[:n], s.b[n:]; return r
    def get(s):
        h = s.need(4); s.n = h[3] + 1; return s.need(h[0] | h[1] << 8 | h[2] << 16)
    @staticmethod
    def num(p, i):
        c = p[i]
        if c < 251: return c, i + 1
        w = {252: 2, 253: 3, 254: 8}[c]; return int.from_bytes(p[i+1:i+1+w], 'little'), i + 1 + w
    def ask(s, sql):
        """['ok', rows, id, status] or ['error', number] or ['rows', names, [[text or None]]]; bytes are given as latin-1"""
        s.n = 0; s.put(b'\x03' + sql); p = s.get()
        if p[0] == 255: return ['error', p[1] | p[2] << 8]
        if p[0] == 0:
            a, i = s.num(p, 1); d, i = s.num(p, i); return ['ok', a, d, (p[i] | p[i+1] << 8) & 3]
        n = p[0]; names = []
        for _ in range(n):
            c = s.get(); i = 0; f = []
            for _ in range(5): l, i = s.num(c, i); f.append(c[i:i+l]); i += l
            names.append(f[4].decode('latin-1'))
        s.get(); rows = []
        while True:
            r = s.get()
            if r[0] == 254 and len(r) < 9: return ['rows', names, rows]
            if r[0] == 255: return ['error', r[1] | r[2] << 8]
            i = 0; row = []
            for _ in range(n):
                if r[i] == 251: row.append(None); i += 1; continue
                l, i = s.num(r, i); row.append(r[i:i+l].decode('latin-1')); i += l
            rows.append(row)
