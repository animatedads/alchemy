#!/usr/bin/env python3
"""Reference client for the MQ personality on the MAS wire."""
import socket, struct, sys

def frame(op, payload=b'', session=1, req=1):
    total = 48 + len(payload)
    h = b'ALCH' + bytes([1, 0]) + struct.pack('>H', 48) + struct.pack('>I', total)
    h += struct.pack('>Q', session) + struct.pack('>Q', req) + struct.pack('>I', 0)
    h += struct.pack('>H', op) + struct.pack('>H', 0) + struct.pack('>I', 0)
    h += struct.pack('>I', 0) + struct.pack('>I', len(payload))
    assert len(h) == 48
    return h + payload

def val(t, tag, value):
    return bytes([t, 0, len(tag), 0]) + struct.pack('>I', len(value)) + tag.encode() + value

def char(tag, s): return val(2, tag, struct.pack('>H', 819) + s.encode())
def bytesv(tag, b): return val(1, tag, b)
def u32(tag, n): return val(3, tag, struct.pack('>I', n))
def handle(tag, n): return val(6, tag, struct.pack('>I', n))

def parse(payload):
    out = {}
    p = 0
    while p < len(payload):
        t, flags, tl = payload[p], payload[p+1], payload[p+2]
        vl = struct.unpack('>I', payload[p+4:p+8])[0]
        tag = payload[p+8:p+8+tl].decode()
        v = payload[p+8+tl:p+8+tl+vl]
        if t == 2: v = v[2:]
        elif t in (3, 6): v = struct.unpack('>I', v)[0]
        out[tag] = v
        p += 8 + tl + vl
    return out

class Client:
    def __init__(self, port=37075):
        self.s = socket.create_connection(('127.0.0.1', port), timeout=10)
        self.req = 0
    def call(self, op, payload=b''):
        self.req += 1
        self.s.sendall(frame(op, payload, req=self.req))
        hdr = self._exact(48)
        assert hdr[:4] == b'ALCH', hdr
        rop = struct.unpack('>H', hdr[32:34])[0]
        status = struct.unpack('>I', hdr[36:40])[0]
        reason = struct.unpack('>I', hdr[40:44])[0]
        plen = struct.unpack('>I', hdr[44:48])[0]
        body = self._exact(plen) if plen else b''
        return rop, status, reason, parse(body)
    def _exact(self, n):
        out = b''
        while len(out) < n:
            c = self.s.recv(n - len(out))
            if not c: raise EOFError
            out += c
        return out
    def close(self): self.s.close()

if __name__ == '__main__':
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 37075
    c = Client(port)
    print('HELLO', c.call(1, char('NAME', 'PY')))
    print('DEFINE', c.call(4118, char('NAME', 'SHOP.ORDERS') + u32('MAXDEPTH', 100)))
    print('MQCONN bad qmgr', c.call(4112, char('NAME', 'NOPE')))
    _, st, rs, v = c.call(4112, char('NAME', 'ALCH')); hc = v['HANDLE']
    print('MQCONN', st, rs, hc)
    print('MQOPEN undefined', c.call(4113, handle('HANDLE', hc) + char('NAME', 'NO.SUCH.Q')))
    _, st, rs, v = c.call(4113, handle('HANDLE', hc) + char('NAME', 'SHOP.ORDERS')); ho = v['HANDLE']
    print('MQOPEN', st, rs, ho)
    print('MQPUT', c.call(4114, handle('HANDLE', ho) + bytesv('DATA', b'hello from python\x00\xff')))
    print('DISPLAY', c.call(4120, char('NAME', 'SHOP.ORDERS')))
    print('MQGET browse', c.call(4115, handle('HANDLE', ho) + u32('WAIT', 0) + u32('OPTIONS', 1)))
    print('MQGET', c.call(4115, handle('HANDLE', ho) + u32('WAIT', 0) + u32('OPTIONS', 0)))
    print('MQGET empty', c.call(4115, handle('HANDLE', ho) + u32('WAIT', 200) + u32('OPTIONS', 0)))
    print('DISPLAY QMGR', c.call(4121))
    print('MQCLOSE', c.call(4116, handle('HANDLE', ho)))
    print('MQDISC', c.call(4117, handle('HANDLE', hc)))
    print('DISCONNECT', c.call(19))
    c.close()
    print('PASS MQ CLIENT')
