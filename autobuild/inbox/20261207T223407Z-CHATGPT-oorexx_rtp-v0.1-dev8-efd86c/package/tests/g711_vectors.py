#!/usr/bin/env python3
"""Independent integer reference; test all PCM inputs and all G.711 codewords."""
import os
from pathlib import Path
import struct
import subprocess
import tempfile


def alaw_encode(v):
    mag = v if v >= 0 else -v - 1
    seg = max(0, mag.bit_length() - 8)
    shift = 4 if seg == 0 else seg + 3
    return ((128 if v >= 0 else 0) | seg * 16 | ((mag >> shift) & 15)) ^ 85


def decode(code, pt):
    x = code ^ (85 if pt == 8 else 255)
    seg = (x & 112) >> 4
    low = x & 15
    if pt == 8:
        mag = 16 * low + 8 if seg == 0 else (16 * low + 264) * 2**(seg - 1)
        return mag if x & 128 else -mag
    mag = (8 * low + 132) * 2**seg - 132
    return -mag if x & 128 else mag


samples = range(-32768, 32768)
with tempfile.TemporaryDirectory(prefix="rtp-vectors-") as temp:
    root = Path(temp)
    (root / "pcm.in").write_bytes(struct.pack("<65536h", *samples))
    subprocess.run([os.environ.get("REXX", "rexx"), str(Path(__file__).with_suffix(".rex")), temp],
                   check=True, timeout=30)
    for pt in (0, 8):
        enc = (root / f"{pt}.enc").read_bytes()
        dec = struct.unpack("<256h", (root / f"{pt}.dec").read_bytes())
        roundtrip = struct.unpack("<65536h", (root / f"{pt}.round").read_bytes())
        assert dec == tuple(decode(c, pt) for c in range(256))
        assert roundtrip == tuple(decode(c, pt) for c in enc)
        if pt == 8:
            assert enc == bytes(map(alaw_encode, samples))
            assert enc[32768+1000] == 0xFA and roundtrip[32768+1000] == 1008
            assert enc[32768-1000] == 0x7A and roundtrip[32768-1000] == -1008
        maximum = max(abs(v - r) for v, r in zip(samples, roundtrip))
        assert maximum <= (512 if pt == 8 else 644), maximum
        print(f"PASS RTP PT{pt}: all 65,536 PCM inputs + 256 decode codewords; max error {maximum}")
