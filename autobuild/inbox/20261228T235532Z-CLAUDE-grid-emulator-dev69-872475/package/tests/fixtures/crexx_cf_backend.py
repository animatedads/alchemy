"""dev65 test fixture: a backend factory for ChatGPT's cREXX grid adapter as of rexxos_crexx_umi v0.1-dev10
(grid_stdio_v2.py, whose factory returns program, descriptor, allocator, exchange).  The program is that package's
compiled CustomerFile procedure (fixtures/customerfile.rxbin, descriptor customerfile.compute); the exchange is the
grid emulator's own ooRexx bank transport to a real cREXX guest (bin/umi-frame-exchange.rex, one fresh QEMU guest
per frame, under µMI BIOS 4).  So a CustomerFile step goes: the ooRexx parent (UmiJsonHost) -> JSON line ->
ChatGPT's adapter -> frame -> ooRexx bank transport -> the cREXX guest, each part written independently.
A transport failure raises OSError, which the adapter answers as its contract says.
Python here only because the adapter under test is Python; the grid's own code stays ooRexx.
Settings: GRID_CREXX_UMI_PKG (the rexxos_crexx_umi package directory), GRID_UMI_FRAME_EXCHANGE, REXX_BIN.
Architecture: Tom Dyer.  Adapter and CustomerFile procedure: ChatGPT.  This fixture: Claude (Fable 5.2), grid chat,
22 Dec 2026."""
import os
import pathlib
import subprocess
import tempfile

import grid_task_wire_v2 as grid


def backend():
    pkg = pathlib.Path(os.environ['GRID_CREXX_UMI_PKG'])
    program = (pkg / 'fixtures' / 'customerfile.rxbin').read_bytes()
    tool = os.environ['GRID_UMI_FRAME_EXCHANGE']
    rexx = os.environ.get('REXX_BIN', 'rexx')
    gen = [0]

    def allocate():
        gen[0] += 1
        return gen[0]

    def exchange(frame, generation, invocation, deadline):
        with tempfile.TemporaryDirectory(prefix='crexx-cf.') as wd:
            fin, fout = os.path.join(wd, 'in.bin'), os.path.join(wd, 'out.bin')
            with open(fin, 'wb') as f:
                f.write(frame)
            p = subprocess.run([rexx, tool, fin, fout, str(max(deadline, 1)), os.path.join(wd, 'w')],
                               stdin=subprocess.DEVNULL, capture_output=True, timeout=deadline / 1000 + 60)
            if p.returncode != 0 or not os.path.exists(fout):
                raise OSError(p.stderr.decode('utf-8', 'replace').strip()[-300:] or 'exchange failed')
            with open(fout, 'rb') as f:
                return f.read()

    return program, grid.CUSTOMERFILE_DESCRIPTOR, allocate, exchange
