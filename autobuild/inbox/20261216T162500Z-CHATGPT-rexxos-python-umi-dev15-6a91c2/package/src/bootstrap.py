"""Trusted process commissioning only; NOT a Python sandbox."""
import sys, struct, re, traceback

MIB = 1024 * 1024
CAP = 8 * MIB
LOG_CAP = 65536
REQ = struct.Struct('<8sQQqIIII')
DESC = struct.Struct('<IIII')
RESP = struct.Struct('<8sQQiiIIIIQQ')
NAME = re.compile(rb'[A-Za-z0-9_.-]+(?:/[A-Za-z0-9_.-]+)*\Z')

class BadRequest(Exception): pass
class SlotError(Exception): pass

class Log:
    encoding = 'utf-8'
    errors = 'replace'
    def __init__(self):
        self.data = bytearray()
        self.dropped = 0
    def write(self, text):
        if not isinstance(text, str): raise TypeError('text required')
        # Encode in chunks to bound transient memory independently of log capacity.
        for i in range(0, len(text), 4096):
            b = text[i:i+4096].encode('utf-8', 'replace')
            n = min(len(b), LOG_CAP-len(self.data))
            self.data.extend(b[:n]); self.dropped += len(b)-n
        return len(text)
    def flush(self): pass
    def isatty(self): return False

class Slots:
    def __init__(self, gen, inv, utc, descriptors):
        self.generation, self.invocation, self.utc_us = gen, inv, utc
        self._entries = {n: [k, c, b if k == 1 else None] for k,n,c,b in descriptors}
    def names(self): return tuple(self._entries)
    def read(self, name):
        e = self._entries.get(name)
        if e is None: raise SlotError('unknown slot')
        return e[2] if e[2] is not None else b''
    def write(self, name, data):
        e = self._entries.get(name)
        if e is None or e[0] == 1: raise SlotError('not writable')
        if type(data) is not bytes: raise TypeError('slot write requires bytes')
        if len(data) > e[1]: raise SlotError('capacity exceeded')
        e[2] = data
    def _exports(self, descriptors):
        for i,(kind,name,_,_) in enumerate(descriptors):
            if kind == 3:
                b = self._entries[name][2]
                yield DESC.pack(i, int(b is not None), len(b or b''), 0), b or b''

def exact(stream, n):
    b = stream.read(n)
    if len(b) != n: raise BadRequest('short frame')
    return b

def request(stream, bank=False):
    magic, gen, inv, utc, sn, an, count, reserved = REQ.unpack(exact(stream, REQ.size))
    if magic != b'UMIIN001' or not gen or not inv or reserved or not 0 < sn <= MIB or an > MIB or count > 64:
        raise BadRequest('invalid header')
    source, arg = exact(stream,sn), exact(stream,an)
    entries, names, total = [], set(), 0
    for _ in range(count):
        k, nn, cap, bn = DESC.unpack(exact(stream,DESC.size))
        if k not in (1,2,3) or not 1 <= nn <= 249 or cap > CAP-total or (k == 1 and bn != cap) or (k != 1 and (not cap or bn)):
            raise BadRequest('invalid slot descriptor')
        raw = exact(stream,nn)
        if not NAME.fullmatch(raw) or any(x in (b'.',b'..') for x in raw.split(b'/')) or raw in names or raw in (b'json.cls',b'logicalwrapper.cls',b'rxregexp.cls'):
            raise BadRequest('invalid or duplicate logical name')
        names.add(raw); total += cap
        entries.append((k,raw.decode('ascii'),cap,exact(stream,bn)))
    if bank and exact(stream,1) != b'\xa5': raise BadRequest('missing bank terminator')
    if stream.read(1): raise BadRequest('trailing input')
    return gen,inv,utc,source,arg,entries

def execute(request_data, response_cap=CAP):
    gen,inv,utc,source,arg,descriptors = request_data
    stdout, stderr = Log(), Log()
    old = sys.stdout, sys.stderr
    sys.stdout, sys.stderr = stdout, stderr
    status, result, exports = 0, b'', []
    slots = Slots(gen,inv,utc,descriptors)
    try:
        env = {'__name__':'__umi_job__'}
        exec(compile(source,'<umi-job>','exec'),env)
        result = env['main'](arg,slots)
        if result is None: result = b''
        if type(result) is str: result = result.encode('utf-8')
        if type(result) is not bytes: raise TypeError('main must return bytes, str or None')
        if len(result)>CAP: raise SlotError('result exceeds capacity')
        exports = list(slots._exports(descriptors))
        if RESP.size + len(result) + len(stdout.data) + len(stderr.data) + sum(len(h)+len(b) for h,b in exports) > response_cap:
            raise SlotError('combined result, logs and exports exceed bank capacity')
    except BaseException:
        status, result, exports = 1,b'',[]
        traceback.print_exc(file=stderr)
    finally:
        sys.stdout, sys.stderr = old
    parts = [RESP.pack(b'UMIOUT01',gen,inv,status,0,len(result),len(exports),len(stdout.data),len(stderr.data),stdout.dropped,stderr.dropped), result, stdout.data, stderr.data]
    for hdr,b in exports: parts.extend((hdr,b))
    response = b''.join(parts)
    if len(response) > response_cap: raise BadRequest('response cap')
    return response

class MemoryInput:
    # No io module, fd, stream or host filesystem involvement.
    def __init__(self, frame):
        self.frame, self.at = frame, 0
    def read(self, size):
        result = self.frame[self.at:self.at+size]
        self.at += len(result)
        return result

def run_frame(frame):
    # Entry point retained by the native adapter. The bank transport owns
    # generation/invocation checks and publication, not this function.
    if type(frame) is not bytes or len(frame)>CAP:
        raise BadRequest('invalid bank frame')
    return execute(request(MemoryInput(frame), bank=True))

def run():
    # Historical hosted stream witness only (legacy frames without sentinel).
    transport_in, transport_out, diagnostic = sys.stdin.buffer, sys.stdout.buffer, sys.stderr
    try: response = execute(request(transport_in), response_cap=CAP+2*LOG_CAP+4096)
    except BadRequest as e:
        diagnostic.write('invalid request: '+str(e)+'\n'); raise SystemExit(20)
    transport_out.write(response)
    transport_out.flush()

if __name__ == '__main__':
    run()
