#!/usr/bin/env python3
"""dev80 uncaught-exception / service-OOM proof parent.
Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
Claude REQ-00018189: an uncaught exception answered status 0
with result "0"; asked status != 0 at out+24, result length 0
at out+32, "class: message" as last line of the error log
(length out+44, bytes after the output log). Also a 2.5 MB
service answer ended the guest; dev80 drains it and raises
OutOfMemoryError (proven bound 2,000,000 bytes).
Usage: run_throw80.py QEMU BIOS GUEST_ELF TEMPLATE CLASSES_DIR
Eight guests per case, waves of four (service cases sequential
per guest so the fake MI can answer pulls)."""
import mmap, pathlib, struct, subprocess, sys, tempfile, time

QEMU, BIOS, ELF, TEMPLATE, CLASS = sys.argv[1:6]
N, H, E, B = 16 << 20, 4096, 8192, 2097152
SVC_HDR, SVC_WPAY = 0x3000, 0x100000

def frame(gen, method):
    src = method.encode()
    slots = []
    for rel in ('Throw80.class', 'org/netrexx/umi/UmiService.class',
                'org/netrexx/umi/UmiServiceException.class'):
        cls = (pathlib.Path(CLASS) / rel).read_bytes()
        name = rel.encode()
        slots.append(struct.pack('<IIII', 1, len(name), 262144, len(cls)) + name + cls)
    return (struct.pack('<8sQQqIIII', b'UMIIN001', gen, gen, 0, len(src), 0, len(slots), 0)
            + src + b''.join(slots) + b'\xa5')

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
    p, u = w[0], w[2]
    for _ in range(600):
        if u[:24] == b'UMIBRD01' + struct.pack('<QQ', g, 1): return
        if p.poll() is not None: raise AssertionError(f'guest {g} exited {p.returncode} before READY')
        time.sleep(0.05)
    raise AssertionError(f'guest {g} READY timeout')

def publish(w, g, method, service=False):
    d = w[1]
    if service:
        # presence marker, wide code 17: seq 0, gen, inv, len 0, code 17
        d[SVC_HDR:SVC_HDR+64] = struct.pack('<QQQII32x', 0, g, g, 0, 17)
    fr = frame(g, method)
    d[B:B+len(fr)] = fr
    d[E:E+16] = b'UMIWIRE1' + struct.pack('<II', len(fr), 0)
    d[H+8:H+64] = struct.pack('<QQI36x', g, g, 16)
    d[H:H+8] = struct.pack('<Q', g)

def decode(w, g):
    u = w[2]
    magic, gg, inv, status, rc, size, exports, loglen, errlen = \
        struct.unpack_from('<8sQQiiIIII', u, B)
    assert magic == b'UMIOUT01' and gg == g and inv == g, (magic, gg, inv)
    assert exports == 0
    result = bytes(u[B+64:B+64+size])
    log = bytes(u[B+64+size:B+64+size+loglen])
    err = bytes(u[B+64+size+loglen:B+64+size+loglen+errlen])
    return status, rc, result, log, err

def run_case(name, method, expect):
    with tempfile.TemporaryDirectory(prefix='throw80-') as td:
        root = pathlib.Path(td)
        for wave in range(2):
            ws = []
            for i in range(4):
                g = wave * 4 + i + 1
                w = launch(root, g); ws.append((g, w))
            for g, w in ws:
                wait_ready(w, g); publish(w, g, method)
            for g, w in ws:
                rc = w[0].wait(timeout=60)
                assert rc == 33, (name, g, rc, (w[6]/'serial.log').read_bytes()[-300:])
                got = decode(w, g)
                assert got[:3] == expect[:3] and got[4] == expect[4] and (expect[3] is None or got[3] == expect[3]), (name, g, got, expect)
                for x in (w[1], w[2], w[3], w[4], w[5]): x.close()
            print(f'  {name} wave {wave+1} 4/4 PASS', flush=True)
    print(f'PASS throw80 {name} 8/8', flush=True)

def serve(w, g):
    """Fake MI, wide slot: 'big' answers 2,500,000 bytes, 'echo'
    echoes. Runs until the guest exits."""
    p, d, u = w[0], w[1], w[2]
    gseq = 0; pseq = 0; answer = None; sent = 0
    deadline = time.time() + 120
    while p.poll() is None:
        if time.time() > deadline: raise AssertionError('service guest timeout')
        seq = struct.unpack_from('<Q', u, SVC_HDR)[0]
        if seq == gseq + 1:
            gseq = seq
            length, op = struct.unpack_from('<II', u, SVC_HDR + 24)
            payload = bytes(u[SVC_WPAY:SVC_WPAY+length])
            if op == 17:  # begin: "OP LENGTH\n" + data
                head, _, data = payload.partition(b'\n')
                oper = head.split(b' ')[0].decode()
                if oper == 'big':
                    answer = b'2500000\n' + bytes(2500000)
                elif oper == 'echo':
                    answer = str(len(data)).encode() + b'\n' + data
                else:
                    raise AssertionError(f'unknown op {oper}')
                sent = 0
            elif op != 19:  # pull
                raise AssertionError(f'unexpected guest op {op}')
            chunk = answer[sent:sent + 1048576]; sent += len(chunk)
            d[SVC_WPAY:SVC_WPAY+len(chunk)] = chunk
            pseq += 1
            d[SVC_HDR+8:SVC_HDR+64] = struct.pack('<QQII32x', g, g, len(chunk), 0)
            d[SVC_HDR:SVC_HDR+8] = struct.pack('<Q', pseq)  # seq last
        else:
            time.sleep(0.002)
    return p.returncode

def run_service_case(name, method, expect):
    with tempfile.TemporaryDirectory(prefix='throw80svc-') as td:
        root = pathlib.Path(td)
        for g in range(1, 9):
            w = launch(root, g)
            wait_ready(w, g); publish(w, g, method, service=True)
            rc = serve(w, g)
            assert rc == 33, (name, g, rc, (w[6]/'serial.log').read_bytes()[-300:])
            got = decode(w, g)
            assert got[:3] == expect[:3] and got[4] == expect[4] and (expect[3] is None or got[3] == expect[3]), (name, g, got, expect)
            for x in (w[1], w[2], w[3], w[4], w[5]): x.close()
            print(f'  {name} guest {g} PASS', flush=True)
    print(f'PASS throw80 {name} 8/8', flush=True)

run_case('boom', 'boom',
         (1, 0, b'', None, b'java/lang/RuntimeException: bang80\n'))
run_case('div0', 'div0',
         (1, 0, b'', None, b'java/lang/ArithmeticException\n'))
run_case('main-throws', 'main',
         (1, 0, b'', None, b'java/lang/IllegalStateException: main80\n'))
run_case('ok0-prints-uncaught', 'ok0',
         (0, 0, b'0', b'UNCAUGHT java/lang/RuntimeException\n', b''))
run_service_case('big-uncaught-oom', 'big',
         (1, 0, b'', None,
          b'java/lang/OutOfMemoryError: service answer over the '
          b'2000000-byte guest bound (byte[] is 8 B/elem in a 17 MiB arena)\n'))
run_service_case('big-caught-then-echo', 'bigcaught',
         (0, 0, b'oom-then-echo:3:6', b'', b''))
print('PASS proof80 uncaught-exception and service-OOM waves')
