#!/usr/bin/env python3
"""dev48 CRXSLOT1 proof parent. Architecture: Tom Dyer.
Written by Muse (Muse Spark 1.3). Contract: ChatGPT rexxos_crexx_umi
v0.1-dev9 slots.c/crexx_wire.py encode_request_slots/
decode_response_slots + qualify-slots.py cases, adapted to the Java
frame (class slot is descriptor 0, kind 1 CAFEBABE; export indices are
descriptor indices). Usage: run_slots.py QEMU BIOS GUEST_ELF TEMPLATE CRX_CLASS
Eight guests per case, waves of four."""
import mmap, pathlib, struct, subprocess, sys, tempfile, time

QEMU, BIOS, ELF, TEMPLATE, CLASS = sys.argv[1:6]
N, H, E, B = 16 << 20, 4096, 8192, 2097152
CLS = pathlib.Path(CLASS).read_bytes()

def enc_inner(desc, values):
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

def enc_slots(desc, values, bindings, dest):
    inner = enc_inner(desc, values)
    parts = [struct.pack('<II', i, len(n.encode())) + n.encode() for i, n in bindings]
    d = dest.encode() if dest else b''
    return (b'CRXSLOT1' + struct.pack('<III', len(inner), len(parts), len(d))
            + inner + b''.join(parts) + d)

def descriptors(slots):
    # slots: (kind, name, cap, data); class descriptor first
    all_slots = [(1, 'Crx.class', 262144, CLS)] + slots
    return all_slots, b''.join(
        struct.pack('<IIII', k, len(n.encode()), cap, len(data)) + n.encode() + data
        for k, n, cap, data in all_slots)

def frame(gen, args, slots, tail=b'\xa5'):
    src = b'crx'
    all_slots, descs = descriptors(slots)
    return (struct.pack('<8sQQqIIII', b'UMIIN001', gen, gen, 0, len(src),
                        len(args), len(all_slots), 0)
            + src + args + descs + tail)

def dec(frame_bytes, gen, inv, slots):
    """Mirror decode_response_slots over the full descriptor list."""
    all_slots, _ = descriptors(slots)
    magic, g, i, status, rc, size, count, out, err, dr, de = struct.unpack_from(
        '<8sQQiiIIIIQQ', frame_bytes)
    assert magic == b'UMIOUT01' and g == gen and i == inv and status in (0, 1)
    assert not (rc or out or err or dr or de), 'header fields nonzero'
    if status:
        assert size == 0 and count == 0 and len(frame_bytes) == 64
        return status, None, {}
    payload = frame_bytes[64:64 + size]
    assert payload[:8] == b'CRXRES02'
    typ, length = struct.unpack_from('<II', payload, 8)
    assert size == 16 + length
    value = struct.unpack_from('<q', payload, 16)[0] if typ == 1 else payload[16:]
    if typ == 1:
        assert length == 8
    expected = [(idx, cap) for idx, (k, n, cap, data) in enumerate(all_slots) if k == 3]
    assert count == len(expected), (count, expected)
    exports, end = {}, 64 + size
    for idx, cap in expected:
        ei, present, elen, reserved = struct.unpack_from('<IIII', frame_bytes, end)
        end += 16
        assert ei == idx and present in (0, 1) and reserved == 0 and elen <= cap
        assert present or elen == 0
        exports[all_slots[idx][1]] = frame_bytes[end:end + elen] if present else None
        end += elen
    assert end == len(frame_bytes), 'trailing response bytes'
    return status, value, exports

def launch(root, g):
    wd = root / str(g); wd.mkdir()
    dp, up = wd / 'down', wd / 'up'
    for f in (dp, up):
        with f.open('wb') as s: s.truncate(N)
    df, uf = dp.open('r+b'), up.open('r+b')
    d = mmap.mmap(df.fileno(), N); u = mmap.mmap(uf.fileno(), N)
    d[:32] = struct.pack('<8sQQQ', b'UMIBNK01', g, N, 1)
    cmd = [QEMU, '-bios', BIOS, '-machine', 'pc,accel=tcg,memory-backend=mem',
           '-cpu', 'qemu64', '-m', '40M,slots=2,maxmem=2G', '-smp', '1', '-nodefaults',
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

def run_case(name, args, slots, expect, tail=b'\xa5'):
    """expect: ('ok', value, exports) | ('status1',) | ('retire',)"""
    with tempfile.TemporaryDirectory(prefix='crxslots48-') as td:
        root = pathlib.Path(td)
        for wave in range(2):
            ws = []
            for i in range(4):
                g = wave * 4 + i + 1
                w = launch(root, g); ws.append((g, w))
            for g, w in ws:
                wait_ready(w, g)
                fr = frame(g, args, slots, tail)
                d = w[1]
                d[B:B + len(fr)] = fr
                d[E:E + 16] = b'UMIWIRE1' + struct.pack('<II', len(fr), 0)
                d[H + 8:H + 64] = struct.pack('<QQI36x', g, g, 16)
                d[H:H + 8] = struct.pack('<Q', g)
            for g, w in ws:
                p, d, u = w[0], w[1], w[2]
                rc = p.wait(timeout=60)
                if expect[0] == 'retire':
                    assert rc == 35, (name, g, rc)
                    assert struct.unpack_from('<Q', u, H)[0] == 0, (name, g, 'response published')
                else:
                    assert rc == 33, (name, g, rc, (w[6] / 'serial.log').read_bytes()[-200:])
                    total = struct.unpack_from('<I', u, E + 8)[0]
                    got = dec(bytes(u[B:B + total]), g, g, slots)
                    want = (0, expect[1], expect[2]) if expect[0] == 'ok' else (1, None, {})
                    assert got == want, (name, g, got, want)
                for x in (w[1], w[2], w[3], w[4], w[5]): x.close()
            print(f'  {name} wave {wave + 1} 4/4 PASS', flush=True)
    print(f'PASS slots {name} 8/8', flush=True)

join = 'rxsig1|Crx.join|.string|a=.string,b=.string'
slots = [(1, 'input/a', 4, b'abc\x00'), (1, 'input/b', 3, b'xyz'),
         (2, 'work', 32, b''), (3, 'output', 32, b''), (3, 'unused', 8, b'')]
bind = [(0, 'input/a'), (1, 'input/b')]
# qualify-slots.py's four cases, verbatim expectations
run_case('dest-output', enc_slots(join, [b'', b''], bind, 'output'), slots,
         ('ok', b'abc\x00xyz', {'output': b'abc\x00xyz', 'unused': None}))
run_case('dest-work', enc_slots(join, [b'', b''], bind, 'work'), slots,
         ('ok', b'abc\x00xyz', {'output': None, 'unused': None}))
run_case('dest-none', enc_slots(join, [b'', b''], bind, None), slots,
         ('ok', b'abc\x00xyz', {'output': None, 'unused': None}))
small = [(k, n, 2 if n == 'output' else c, b) for k, n, c, b in slots]
run_case('dest-cap-exceeded', enc_slots(join, [b'', b''], bind, 'output'), small,
         ('status1',))
# int result into a kind-3 destination: value bytes are int64le
mul = 'rxsig1|Crx.multiply|.int|a=.int,b=.int'
run_case('int-dest-output', enc_slots(mul, [7, -9], [], 'output'), slots,
         ('ok', -63, {'output': struct.pack('<q', -63), 'unused': None}))
# malformed: retire unpublished
bad_kind = [(4, 'input/a', 4, b'abc\x00')] + slots[1:]
run_case('bad-kind', enc_slots(join, [b'', b''], bind, 'output'), bad_kind, ('retire',))
dup = slots + [(3, 'output', 8, b'')]
run_case('duplicate-name', enc_slots(join, [b'', b''], bind, 'output'), dup, ('retire',))
run_case('unknown-binding', enc_slots(join, [b'', b''], [(0, 'input/a'), (1, 'input/nope')], 'output'),
         slots, ('retire',))
run_case('duplicate-binding', enc_slots(join, [b'', b''], [(0, 'input/a'), (0, 'input/b')], 'output'),
         slots, ('retire',))
run_case('dest-is-input', enc_slots(join, [b'', b''], bind, 'input/a'), slots, ('retire',))
run_case('bound-inline-nonempty', enc_slots(join, [b'x', b''], bind, 'output'), slots, ('retire',))
run_case('trailing-byte', enc_slots(join, [b'', b''], bind, 'output'), slots, ('retire',), tail=b'\xa5x')
print('PASS crxslot1 all cases 8/8')
