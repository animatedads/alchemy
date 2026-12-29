#!/usr/bin/env python3
"""dev69 exact-double/sqrt proof parent (CRXARG02 transport). Architecture: Tom Dyer.
Written by Muse (Muse Spark 1.3). Contract: ChatGPT crexx_wire.py
encode_arguments_v2/decode_response_v2 (rexxos_crexx_umi v0.1-dev9);
encoder/decoder reimplemented here from that code, samples mirror
qualify-strings.py. Usage: run_crx.py QEMU BIOS GUEST_ELF TEMPLATE CRX_CLASS
Eight guests per case, waves of four."""
import mmap, pathlib, struct, subprocess, sys, tempfile, time

QEMU, BIOS, ELF, TEMPLATE, CLASS = sys.argv[1:6]
N, H, E, B = 16 << 20, 4096, 8192, 2097152

def enc(desc, values):
    raw = desc.encode('ascii')
    specs = desc.split('|')[3].split(',') if values else []
    out = [b'CRXARG02' + struct.pack('<II', len(raw), len(values)), raw]
    for spec, v in zip(specs, values):
        if spec.endswith('=.int'):
            out += [struct.pack('<II', 1, 8), struct.pack('<q', v)]
        else:
            data = v.encode('utf-8') if isinstance(v, str) else v
            out += [struct.pack('<II', 2, len(data)), data]
    return b''.join(out)

def dec(frame, gen, inv):
    magic, g, i, status, rc, size, count, out, err, dr, de = struct.unpack_from('<8sQQiiIIIIQQ', frame)
    assert magic == b'UMIOUT01' and g == gen and i == inv and status in (0, 1)
    assert not (rc or count or out or err or dr or de), 'header fields nonzero'
    assert len(frame) == 64 + size
    if status:
        assert size == 0
        return status, None
    payload = frame[64:]
    assert payload[:8] == b'CRXRES02'
    typ, length = struct.unpack_from('<II', payload, 8)
    assert len(payload) == 16 + length
    if typ == 1:
        assert length == 8
        return 0, struct.unpack_from('<q', payload, 16)[0]
    assert typ == 2
    return 0, payload[16:]

def frame(gen, args):
    src = b'crx'
    slots = []
    files = [pathlib.Path(CLASS)/'Dec70.class'] + [f for f in sorted(pathlib.Path(CLASS).glob('Dec70*.class')) if f.name != 'Dec70.class']
    for f in files:
        cls = f.read_bytes(); name = f.name.encode()
        slots.append(struct.pack('<IIII', 1, len(name), 262144, len(cls)) + name + cls)
    return (struct.pack('<8sQQqIIII', b'UMIIN001', gen, gen, 0, len(src), len(args), len(slots), 0)
            + src + args + b''.join(slots) + b'\xa5')

def launch(root, g):
    wd = root / str(g); wd.mkdir()
    dp, up = wd / 'down', wd / 'up'
    for f in (dp, up):
        with f.open('wb') as s: s.truncate(N)
    df, uf = dp.open('r+b'), up.open('r+b')
    d = mmap.mmap(df.fileno(), N); u = mmap.mmap(uf.fileno(), N)
    d[:32] = struct.pack('<8sQQQ', b'UMIBNK01', g, N, 1)
    cmd = [QEMU, '-bios', BIOS, '-machine', 'pc,accel=tcg,memory-backend=mem',
           '-cpu', 'qemu64,+rdrand', '-m', '40M,slots=2,maxmem=2G', '-smp', '1', '-nodefaults',
           '-display', 'none', '-no-reboot', '-nic', 'none',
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

def wait_ready(w, g):
    p, d, u = w[0], w[1], w[2]
    for _ in range(600):
        if u[:24] == b'UMIBRD01' + struct.pack('<QQ', g, 1): return
        if p.poll() is not None: raise AssertionError(f'guest {g} exited {p.returncode} before READY')
        time.sleep(0.05)
    raise AssertionError(f'guest {g} READY timeout')

LAST_SERIAL = []
def run_case(name, args, expect):
    """expect: ('ok', value) | ('status1',) | ('retire',)"""
    with tempfile.TemporaryDirectory(prefix='crx47-') as td:
        root = pathlib.Path(td)
        for wave in range(2):
            ws = []
            for i in range(4):
                g = wave * 4 + i + 1
                w = launch(root, g); ws.append((g, w))
            for g, w in ws:
                wait_ready(w, g)
                fr = frame(g, args)
                d = w[1]
                d[B:B+len(fr)] = fr
                d[E:E+16] = b'UMIWIRE1' + struct.pack('<II', len(fr), 0)
                d[H+8:H+64] = struct.pack('<QQI36x', g, g, 16)
                d[H:H+8] = struct.pack('<Q', g)
            for g, w in ws:
                p, d, u = w[0], w[1], w[2]
                rc = p.wait(timeout=60)
                if expect[0] == 'retire':
                    assert rc == 35, (name, g, rc)
                    assert struct.unpack_from('<Q', u, H)[0] == 0, (name, g, 'response published')
                else:
                    assert rc == 33, (name, g, rc, (w[6]/'serial.log').read_bytes()[-200:])
                    size = struct.unpack_from('<I', u, B + 32)[0]
                    LAST_SERIAL.append((w[6]/'serial.log').read_bytes())
                    got = dec(bytes(u[B:B+64+size]), g, g)
                    want = (0, expect[1]) if expect[0] == 'ok' else (1, None)
                    assert got == want, (name, g, got, want, (w[6]/'serial.log').read_bytes()[-3000:])
                for x in (w[1], w[2], w[3], w[4], w[5]): x.close()
            print(f'  {name} wave {wave+1} 4/4 PASS', flush=True)
    print(f'PASS crx {name} 8/8', flush=True)

check = 'rxsig1|Dec70.check|.string|input=.string'
golden = '0.1000000000000000055511151231257827021181583404541015625;55;1.5;-2.5;0;0;10000000;123456789.12345679104328155517578125;1074;751;309;0.10000;0.1000000;nfe;nfe;0.1;1;1.0E+7;-6;0.00010;5;1234567.0;1;1.5;1;-2.5;1;1.0E+21;-20;1.0E-7;8;0.0;1;0.0;1;3.141592653589793;15;0.001;3;0.00010;5;100.0;1;9999999.0;1;1.0E+7;-6;2.2250738585072014E-308;324;4.9E-324;325;1.7976931348623157E+308;-292;0.30000000000000004;17;123.456;3;nfe;nfe;123.45;-123;-1.2E+2;9.9E+4;nfe;nfe;nfe;nfe;ae;x;1.4142;4;1.4142135624;10;1;0;ae;x;1.4142;4;1.4142135624;10;1;0;2;0;2;0;2;0;2;0;2.0;1;2.0;1;2.0;1;2;0;2.00;2;2.00;2;2.00;2;2;0;10;0;10;0;10;0;1E+1;-1;10.0;1;10.0;1;10.0;1;1E+1;-1;1E+1;-1;1E+1;-1;1E+1;-1;1E+1;-1;1.0;1;1.0;1;1.0;1;1;0;0.1;1;0.1;1;0.1;1;0.1;1;0.10;2;0.10;2;0.10;2;0.1;1;2.5;1;2.5;1;2.5;1;3;0;2.50;2;2.50;2;2.50;2;3;0;0;0;0;0;0;0;0;0;0.0;1;0.0;1;0.0;1;0.0;1;0E+1;-1;0E+1;-1;0E+1;-1;0E+1;-1;0.0;1;0.0;1;0.0;1;0.0;1;3E+5;-5;3E+5;-5;3E+5;-5;3E+5;-5;0.00001;5;0.00001;5;0.00001;5;0.00001;5;ae;x;11111;0;11111.111061;6;1E+4;-4;ae;x;1.7321;4;1.7320508076;10;2;0;ae;x;0.63246;5;0.63245553203;11;0.6;1;20;0;20;0;20;0;2E+1;-1;123456789;0;1.2346E+8;-4;123456789;0;1E+8;-8;1.5;1.4;1.5;1.4;1.4;2.5;ae;ae;0.6324555320;1.414213562373095;1.414213562373095048801688724209698;'
run_case('dec70-golden', enc(check, ['input']), ('ok', golden.encode('utf-8')))
run_case('dec70-golden2', enc(check, ['other']), ('ok', golden.encode('utf-8')))
print('PASS proof70 exact double + sqrt waves')
