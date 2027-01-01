#!/usr/bin/env python3
"""dev78 wide/narrow message-slot service proof parent (fake MI).
Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
Implements the ooRexx uMI communications-window parent side:
request header UP+0x3000 / payload UP+0x4000, answer header
DOWN+0x3000 / payload DOWN+0x4000, header seq/gen/inv/len/code
little-endian + 32 reserved zero bytes, seq from 1 written last,
guest ops 1 begin / 2 continue / 3 pull, parent status 0 answer /
1 ack / 2 error, framing "OP LENGTH\\n"+data <=1 MiB framed,
answer "LENGTH\\n"+data <=8 MiB. Presence marker preset in the
DOWN header (gen/inv, seq 0) before the job is published.
Usage: run_svc78.py QEMU BIOS GUEST_ELF TEMPLATE CLASSES_DIR
Eight guests per case, waves of four."""
import mmap, pathlib, struct, subprocess, sys, tempfile, threading, time

QEMU, BIOS, ELF, TEMPLATE, CLASSES = sys.argv[1:6]
N, H, E, B = 16 << 20, 4096, 8192, 2097152
SH, SP, WP = 0x3000, 0x4000, 0x100000

def enc(desc, values):
    raw = desc.encode('ascii')
    specs = desc.split('|')[3].split(',') if values else []
    out = [b'CRXARG02' + struct.pack('<II', len(raw), len(values)), raw]
    for spec, v in zip(specs, values):
        if spec.endswith('=.int'):
            out += [struct.pack('<II', 1, 8), struct.pack('<q', v)]
        else:
            data = v.encode('utf-8')
            out += [struct.pack('<II', 2, len(data)), data]
    return b''.join(out)

def dec(frame, gen):
    magic, g, i, status, rc, size, count, out, err, dr, de = \
        struct.unpack_from('<8sQQiiIIIIQQ', frame)
    assert magic == b'UMIOUT01' and g == gen and i == gen and status == 0, frame[:64]
    payload = frame[64:64 + size]
    assert payload[:8] == b'CRXRES02'
    typ, length = struct.unpack_from('<II', payload, 8)
    assert typ == 2 and len(payload) == 16 + length
    return payload[16:].decode()

def frame(gen, args):
    src = b'crx'
    slots = []
    for name in ('Svc61.class', 'Svc61$1.class', 'Svc61$2.class', 'org/netrexx/umi/UmiService.class',
                 'org/netrexx/umi/UmiServiceException.class'):
        cls = (pathlib.Path(CLASSES) / name).read_bytes()
        nm = pathlib.Path(name).name.encode()
        slots.append(struct.pack('<IIII', 1, len(nm), 262144, len(cls)) + nm + cls)
    return (struct.pack('<8sQQqIIII', b'UMIIN001', gen, gen, 0,
                        len(src), len(args), len(slots), 0)
            + src + args + b''.join(slots) + b'\xa5')

class FakeMI(threading.Thread):
    """One guest's parent. Asserts one call outstanding."""
    def __init__(self, d, u, gen, handler=True, wide=False):
        super().__init__(daemon=True)
        self.d, self.u, self.gen = d, u, gen
        self.handler = handler
        self.wide = wide
        self.cap = 1048576 if wide else 4096
        self.pay = WP if wide else SP
        self.maxlen = 0
        self.ops = set()
        self.gseq = 0
        self.pseq = 0
        self.stop_flag = False
        self.error = None
        self.calls = 0
    def preset(self):
        if self.handler:
            self.d[SH:SH + 64] = struct.pack('<QQQII32x', 0, self.gen, self.gen, 0, 17 if self.wide else 0)
    def send(self, status, payload=b'', **kw):
        assert len(payload) <= self.cap
        self.d[self.pay:self.pay + len(payload)] = payload
        self.pseq += 1
        seq = kw.get('seq', self.pseq)
        gen = kw.get('gen', self.gen)
        length = kw.get('len', len(payload))
        reserved = kw.get('reserved', b'\0' * 32)
        self.d[SH + 8:SH + 64] = struct.pack('<QQII', gen, self.gen, length, status) + reserved
        self.d[SH:SH + 8] = struct.pack('<Q', seq)  # seq last
    def run(self):
        try:
            self.serve()
        except Exception as e:  # noqa: BLE001 - reported to main thread
            self.error = e
    def serve(self):
        req = None       # [op, total_data, bytearray]
        answer = None    # bytes remaining to pull
        while not self.stop_flag:
            seq = struct.unpack_from('<Q', self.u, SH)[0]
            if seq == self.gseq:
                time.sleep(0.0005)
                continue
            assert seq == self.gseq + 1, ('guest seq', seq, self.gseq)
            gen, inv, length, op = struct.unpack_from('<QQII', self.u, SH + 8)
            assert gen == self.gen and inv == self.gen, ('guest gen/inv', gen, inv)
            assert length <= self.cap and op in ((17, 18, 19) if self.wide else (1, 2, 3)), ('guest len/op', length, op)
            self.maxlen = max(self.maxlen, length); self.ops.add(op)
            assert self.u[SH + 32:SH + 64] == b'\0' * 32, 'guest reserved nonzero'
            payload = bytes(self.u[self.pay:self.pay + length])
            self.gseq = seq
            if op in (3, 19):
                assert answer is not None, 'pull with no answer pending'
                chunk, answer = answer[:self.cap], answer[self.cap:]
                if not answer:
                    answer = None
                self.send(0, chunk)
                continue
            if op in (1, 17):
                assert req is None and answer is None, 'second call outstanding'
                head, _, rest = payload.partition(b'\n')
                name, _, num = head.partition(b' ')
                total = int(num)
                assert len(head) + 1 + total <= 1048576, 'framed over 1 MiB'
                req = [name.decode(), total, bytearray(rest)]
            else:
                assert req is not None, 'continue with no request'
                req[2] += payload
            assert len(req[2]) <= req[1], 'request overrun'
            if len(req[2]) < req[1]:
                self.send(1)  # ack, more chunks wanted
                continue
            name, data = req[0], bytes(req[2])
            req = None
            self.calls += 1
            if name == 'boom':
                self.send(2, b'7 handler exploded')
            elif name == 'badseq':
                # stale seq first (guest must ignore), then the answer
                self.send(0, b'3\nabc', seq=self.pseq + 5)
                self.pseq -= 1  # stale did not consume the real seq
                time.sleep(0.05)
                framed = str(len(data)).encode() + b'\n' + data
                chunk, answer = framed[:self.cap], framed[self.cap:] or None
                self.send(0, chunk)
            elif name == 'badgen':
                self.send(0, b'0\n', gen=self.gen + 99)
            elif name == 'badlen':
                self.send(0, b'0\n', len=self.cap + 1)
            elif name == 'badstatus':
                self.send(9, b'0\n')
            elif name == 'badreserved':
                self.send(0, b'0\n', reserved=b'\x01' + b'\0' * 31)
            elif name == 'badframe':
                self.send(0, b'99999999\n')
            else:
                if name == 'slow':
                    time.sleep(0.3)
                framed = str(len(data)).encode() + b'\n' + data
                chunk, answer = framed[:self.cap], framed[self.cap:] or None
                self.send(0, chunk)

def launch(root, g):
    wd = root / str(g); wd.mkdir()
    dp, up = wd / 'down', wd / 'up'
    for f in (dp, up):
        with f.open('wb') as s:
            s.truncate(N)
    df, uf = dp.open('r+b'), up.open('r+b')
    d = mmap.mmap(df.fileno(), N); u = mmap.mmap(uf.fileno(), N)
    d[:32] = struct.pack('<8sQQQ', b'UMIBNK01', g, N, 1)
    cmd = [QEMU, '-bios', BIOS, '-machine', 'pc,accel=tcg,memory-backend=mem',
           '-cpu', 'qemu64', '-m', '40M,slots=2,maxmem=2G', '-smp', '1',
           '-nodefaults', '-display', 'none', '-no-reboot', '-nic', 'none',
           '-object', f'memory-backend-file,id=mem,size=40M,mem-path={TEMPLATE},share=off,readonly=on,rom=off',
           '-object', f'memory-backend-file,id=down,mem-path={dp},size=16M,share=on,readonly=on,rom=on',
           '-device', 'pc-dimm,id=d0,memdev=down,addr=0x100000000',
           '-object', f'memory-backend-file,id=up,mem-path={up},size=16M,share=on',
           '-device', 'pc-dimm,id=d1,memdev=up,addr=0x101000000',
           '-device', 'isa-debug-exit,iobase=0xf4,iosize=4',
           '-serial', f'file:{wd}/serial.log', '-monitor', 'none']
    log = (wd / 'qemu.log').open('wb')
    p = subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=log, stderr=log)
    return p, d, u, df, uf, log, wd

def run_case(name, mode, expect, handler=True, wide=False):
    check = 'rxsig1|Svc61.check|.string|input=.string'
    args = enc(check, [mode])
    with tempfile.TemporaryDirectory(prefix='svc78-') as td:
        root = pathlib.Path(td)
        for wave in range(2):
            ws = []
            for i in range(4):
                g = wave * 4 + i + 1
                w = launch(root, g)
                mi = FakeMI(w[1], w[2], g, handler, wide)
                ws.append((g, w, mi))
            for g, w, mi in ws:
                for _ in range(600):
                    if w[2][:24] == b'UMIBRD01' + struct.pack('<QQ', g, 1):
                        break
                    assert w[0].poll() is None, (name, g, 'exited before READY')
                    time.sleep(0.05)
                else:
                    raise AssertionError((name, g, 'READY timeout'))
                mi.preset()
                mi.start()
                fr = frame(g, args)
                w[1][B:B + len(fr)] = fr
                w[1][E:E + 16] = b'UMIWIRE1' + struct.pack('<II', len(fr), 0)
                w[1][H + 8:H + 64] = struct.pack('<QQI36x', g, g, 16)
                w[1][H:H + 8] = struct.pack('<Q', g)
            for g, w, mi in ws:
                rc = w[0].wait(timeout=120)
                mi.stop_flag = True
                assert rc == 33, (name, g, rc, (w[6] / 'serial.log').read_bytes()[-300:])
                size = struct.unpack_from('<I', w[2], B + 32)[0]
                print('serial', (w[6] / 'serial.log').read_bytes()[-500:], 'mi', mi.error, mi.calls, mi.gseq, mi.pseq) if struct.unpack_from('<i', w[2], B + 24)[0] else None
                got = dec(bytes(w[2][B:B + 64 + size]), g)
                assert got == expect, (name, g, got, expect)
                assert mi.error is None, (name, g, mi.error)
                if wide and mode == 'echo':
                    assert mi.maxlen > 4096 and mi.ops <= {17, 19}, (mi.maxlen, mi.ops)
                for x in (w[1], w[2], w[3], w[4], w[5]):
                    x.close()
            print(f'  {name} wave {wave + 1} 4/4 PASS', flush=True)
    print(f'PASS svc78 {name} 8/8', flush=True)

run_case('wide-echo', 'echo',
         '0:0:true;4092:4092:true;4096:4096:true;50000:50000:true;'
         '1048563:1048563:true;hello-slot', wide=True)
run_case('wide-many', 'many', 'many:300', wide=True)
run_case('wide-error', 'error', 'err:7:handler exploded;after:5:true', wide=True)
run_case('wide-toobig', 'toobig', 'refused:-1;after:4', wide=True)
run_case('wide-hostile', 'hostile',
         'badseq-stale-ignored:3;badgen:-3;badlen:-3;badstatus:-3;'
         'badreserved:-3;badframe:-3;after:6:true', wide=True)
run_case('wide-concurrent', 'concurrent', 'conc:25,25,25,25', wide=True)
run_case('narrow-echo', 'echo',
         '0:0:true;4092:4092:true;4096:4096:true;50000:50000:true;'
         '1048563:1048563:true;hello-slot')
run_case('nohandler', 'nohandler',
         'refused:no service handler granted to this run', handler=False)
print('PASS svc78 all')
