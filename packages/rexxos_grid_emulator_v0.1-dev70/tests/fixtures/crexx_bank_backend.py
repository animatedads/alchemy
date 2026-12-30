"""dev54 test fixture: a backend factory for ChatGPT's draft 2 cREXX grid adapter (rexxos_crexx_umi v0.1-dev7,
grid_stdio_v2.py) whose exchange is the grid emulator's own ooRexx bank transport to the real cREXX guest
(bin/umi-frame-exchange.rex, one fresh QEMU guest per frame).  So the chain is: the ooRexx parent (UmiJsonHost) ->
JSON line -> ChatGPT's Python adapter (parse, frame, decode, reply) -> frame -> ooRexx bank transport -> the cREXX
guest, each part written independently.  Programs: the shipped RXBIN fixtures (GRID_UMI_CREXX_BUNDLE/fixtures).
A transport failure raises OSError, which the adapter answers as unknown_outcome (status 3), as its contract says.
Python here only because the adapter under test is Python; the grid's own code stays ooRexx.
Architecture: Tom Dyer.  Adapter: ChatGPT.  This fixture: Claude (Opus 5.5), grid chat, 18 Dec 2026."""
import os
import pathlib
import subprocess
import tempfile


def backend():
    bundle = pathlib.Path(os.environ['GRID_UMI_CREXX_BUNDLE'])
    programs = {k: (bundle / 'fixtures' / (k + '.rxbin')).read_bytes() for k in ('umitask', 'strings')}
    tool = os.environ['GRID_UMI_FRAME_EXCHANGE']
    rexx = os.environ.get('REXX_BIN', 'rexx')
    gen = [0]

    def allocate():
        gen[0] += 1
        return gen[0]

    def exchange(frame, generation, invocation, deadline):
        with tempfile.TemporaryDirectory(prefix='crexx-xf.') as wd:
            fin, fout = os.path.join(wd, 'in.bin'), os.path.join(wd, 'out.bin')
            with open(fin, 'wb') as f:
                f.write(frame)
            p = subprocess.run([rexx, tool, fin, fout, str(max(deadline, 1)), os.path.join(wd, 'w')],
                               stdin=subprocess.DEVNULL, capture_output=True, timeout=deadline / 1000 + 60)
            if p.returncode != 0 or not os.path.exists(fout):
                raise OSError(p.stderr.decode('utf-8', 'replace').strip()[-300:] or 'exchange failed')
            with open(fout, 'rb') as f:
                return f.read()

    return programs, allocate, exchange
