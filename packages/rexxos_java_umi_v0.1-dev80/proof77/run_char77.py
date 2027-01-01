#!/usr/bin/env python3
"""dev77 Character classification proof parent (CRXARG02 transport). Architecture: Tom Dyer.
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
    files = [pathlib.Path(CLASS)/'Char77.class'] + [f for f in sorted(pathlib.Path(CLASS).glob('Char77*.class')) if f.name != 'Char77.class']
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

check = 'rxsig1|Char77.check|.string|input=.string'
golden = '1;true;false;true;true;true;false;false;false;false;false;true;true;true;10;10;-1;65;2;true;false;true;true;false;true;false;false;false;false;true;true;true;10;10;-1;65;9;false;true;true;false;false;false;false;false;false;false;true;false;true;0;0;0;48;12;false;false;false;false;false;false;false;true;true;false;true;false;false;-1;-1;-1;32;15;false;false;false;false;false;false;false;true;false;true;true;false;false;-1;-1;-1;9;15;false;false;false;false;false;false;false;true;false;true;true;false;false;-1;-1;-1;28;15;false;false;false;false;false;false;false;false;false;true;true;false;true;-1;-1;-1;127;15;false;false;false;false;false;false;false;false;false;true;true;false;true;-1;-1;-1;133;12;false;false;false;false;false;false;false;false;true;false;true;false;false;-1;-1;-1;160;16;false;false;false;false;false;false;false;false;false;false;true;false;true;-1;-1;-1;173;11;false;false;false;false;false;false;false;false;false;false;true;false;false;2;-1;-1;178;11;false;false;false;false;false;false;false;false;false;false;true;false;false;3;-1;-1;179;11;false;false;false;false;false;false;false;false;false;false;true;false;false;-2;-1;-1;188;1;true;false;true;true;true;false;false;false;false;false;true;true;true;-1;-1;-1;192;2;true;false;true;true;false;true;false;false;false;false;true;true;true;-1;-1;-1;223;1;true;false;true;true;true;false;false;false;false;false;true;true;true;-1;-1;-1;304;2;true;false;true;true;false;true;false;false;false;false;true;true;true;-1;-1;-1;73;1;true;false;true;true;true;false;false;false;false;false;true;true;true;-1;-1;-1;453;3;true;false;true;true;false;false;true;false;false;false;true;true;true;-1;-1;-1;453;2;true;false;true;true;false;true;false;false;false;false;true;true;true;-1;-1;-1;453;3;true;false;true;true;false;false;true;false;false;false;true;true;true;-1;-1;-1;498;6;false;false;false;false;false;false;false;false;false;false;true;false;true;-1;-1;-1;769;0;false;false;false;false;false;false;false;false;false;false;false;false;false;-1;-1;-1;888;2;true;false;true;true;false;true;false;false;false;false;true;true;true;-1;-1;-1;913;5;true;false;true;true;false;false;false;false;false;false;true;true;true;-1;-1;-1;1488;5;true;false;true;true;false;false;false;false;false;false;true;true;true;-1;-1;-1;1575;9;false;true;true;false;false;false;false;false;false;false;true;false;true;0;0;0;1632;9;false;true;true;false;false;false;false;false;false;false;true;false;true;9;9;9;1641;9;false;true;true;false;false;false;false;false;false;false;true;false;true;0;0;0;1776;6;false;false;false;true;false;false;false;false;false;false;true;false;true;-1;-1;-1;2305;9;false;true;true;false;false;false;false;false;false;false;true;false;true;0;0;0;2406;9;false;true;true;false;false;false;false;false;false;false;true;false;true;0;0;0;3046;5;true;false;true;true;false;false;false;false;false;false;true;true;true;-1;-1;-1;3585;11;false;false;false;false;false;false;false;false;false;false;true;false;false;10000;-1;-1;4988;9;false;true;true;false;false;false;false;false;false;false;true;false;true;0;0;0;7248;12;false;false;false;false;false;false;false;false;true;false;true;false;false;-1;-1;-1;8199;16;false;false;false;false;false;false;false;false;false;false;true;false;true;-1;-1;-1;8203;13;false;false;false;false;false;false;false;true;true;false;true;false;false;-1;-1;-1;8232;14;false;false;false;false;false;false;false;true;true;false;true;false;false;-1;-1;-1;8233;12;false;false;false;false;false;false;false;false;true;false;true;false;false;-1;-1;-1;8239;23;false;false;false;false;false;false;false;false;false;false;true;true;true;-1;-1;-1;8255;23;false;false;false;false;false;false;false;false;false;false;true;true;true;-1;-1;-1;8256;12;false;false;false;false;false;false;false;true;true;false;true;false;false;-1;-1;-1;8287;26;false;false;false;false;false;false;false;false;false;false;true;true;true;-1;-1;-1;8364;10;false;false;false;true;true;false;false;false;false;false;true;true;true;1;-1;-1;8544;10;false;false;false;true;true;false;false;false;false;false;true;true;true;12;-1;-1;8555;10;false;false;false;true;false;true;false;false;false;false;true;true;true;1;-1;-1;8544;10;false;false;false;true;false;false;false;false;false;false;true;true;true;5000;-1;-1;8577;11;false;false;false;false;false;false;false;false;false;false;true;false;false;1;-1;-1;9312;11;false;false;false;false;false;false;false;false;false;false;true;false;false;0;-1;-1;9450;12;false;false;false;false;false;false;false;true;true;false;true;false;false;-1;-1;-1;12288;5;true;false;true;true;false;false;false;false;false;false;true;true;true;-1;-1;-1;12354;5;true;false;true;true;false;false;false;false;false;false;true;true;true;-1;-1;-1;20013;19;false;false;false;false;false;false;false;false;false;false;true;false;false;-1;-1;-1;55296;18;false;false;false;false;false;false;false;false;false;false;true;false;false;-1;-1;-1;57344;1;true;false;true;true;true;false;false;false;false;false;true;true;true;10;10;-1;65313;2;true;false;true;true;false;true;false;false;false;false;true;true;true;10;10;-1;65313;9;false;true;true;false;false;false;false;false;false;false;true;false;true;0;0;0;65296;11;false;false;false;false;false;false;false;false;false;false;true;false;false;2000;-1;-1;65827;1;true;false;true;true;true;false;false;false;false;false;true;true;true;-1;-1;-1;66560;2;true;false;true;true;false;true;false;false;false;false;true;true;true;-1;-1;-1;66560;8;false;false;false;false;false;false;false;false;false;false;true;false;true;-1;-1;-1;119141;5;true;false;true;true;false;false;false;false;false;false;true;true;true;-1;-1;-1;131072;0;false;false;false;false;false;false;false;false;false;false;false;false;false;-1;-1;-1;1114111;0;false;false;false;false;false;false;false;false;false;false;false;false;false;-1;-1;-1;1114112;48;57;97;122;0;0;0;0;0;35;-1;0;10;-1;-1;true;true;3;false;true;453;'
run_case('char77-golden', enc(check, ['input']), ('ok', golden.encode('utf-8')))
run_case('char77-golden2', enc(check, ['other']), ('ok', golden.encode('utf-8')))
print('PASS proof77 Character classification waves')
