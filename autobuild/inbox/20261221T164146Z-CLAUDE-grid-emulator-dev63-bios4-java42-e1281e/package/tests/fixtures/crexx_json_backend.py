"""dev47 test fixture: a stand-in bank exchange for ChatGPT's grid_stdio.py (rexxos_crexx_umi v0.1-dev6), so the
grid emulator's ooRexx parent can be tested in JSON mode against the Python adapter's own JSON codec and checks.
It decodes the native request ChatGPT's crexx_wire.py builds (CRXARG01, the umitask int64 operations) and answers
the way the cREXX µMI does (UMIOUT01 + CRXRES01).  No cREXX runs here: the point is the JSON layer, both ways.
Python here only because the adapter under test is Python; the grid's own code stays ooRexx.
Architecture: Tom Dyer.  Adapter: ChatGPT.  This fixture: Claude (Opus 5.5), grid chat, 17 Dec 2026."""
import struct

REQUEST = struct.Struct('<8sQQqIIII')
RESPONSE = struct.Struct('<8sQQiiIIIIQQ')
OPS = {'umitask.multiply': lambda a, b: a * b, 'umitask.add': lambda a, b: a + b,
       'umitask.twice': lambda a: a * 2, 'umitask.identity': lambda a: a,
       'umitask.sumrows': lambda f, c: sum(i * i + 3 * i for i in range(f, f + c))}


def backend():
    gen = [0]

    def allocate():
        gen[0] += 1
        return gen[0]

    def exchange(frame, generation, invocation, deadline):
        magic, g, i, _, plen, alen, _, _ = REQUEST.unpack_from(frame)
        assert magic == b'UMIIN001' and g == generation and i == invocation
        args = frame[REQUEST.size + plen:REQUEST.size + plen + alen]
        assert args[:8] == b'CRXARG01'
        dlen, count = struct.unpack_from('<II', args, 8)
        desc = args[16:16 + dlen].decode('ascii')
        vals = [struct.unpack_from('<q', args, 16 + dlen + 8 * k)[0] for k in range(count)]
        value = OPS[desc.split('|')[1]](*vals)
        if not -(1 << 63) <= value < (1 << 63):
            return RESPONSE.pack(b'UMIOUT01', generation, invocation, 1, 0, 0, 0, 0, 0, 0, 0)
        body = b'CRXRES01' + struct.pack('<q', value)
        return RESPONSE.pack(b'UMIOUT01', generation, invocation, 0, 0, len(body), 0, 0, 0, 0, 0) + body

    return b'cReXx008' + b'\0' * 8, allocate, exchange
