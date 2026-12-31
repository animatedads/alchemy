#!/usr/bin/env python3
"""Volumes of TK5 (CKD_C370, tracks packed by zlib) to the same format with plain tracks.   unpack.py FROM TO

Why Python and not ooRexx: only for zlib. The emulator reads packed tracks as well, but unpacks them in pure ooRexx, about
a hundred times slower, and MVS reads some ten thousand tracks at every start. No other step of AlchemyOS3xx uses Python.
Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 December 2026."""
import glob, os, struct, sys, zlib


def unpack(source, target):
    with open(source, "rb") as f:
        d = f.read()
    if d[:8] != b"CKD_C370":
        sys.exit("not a CKD_C370 image: " + source)
    n1 = struct.unpack_from("<I", d, 516)[0]
    l1 = list(struct.unpack_from("<%dI" % n1, d, 1024))
    tracks = 0
    with open(target + ".part", "wb") as o:
        o.write(d[:1024] + bytes(4 * n1))
        for g, at in enumerate(l1):
            if at in (0, 0xFFFFFFFF):
                continue
            entries = list(struct.iter_unpack("<IHH", d[at:at + 2048]))
            here = o.tell()
            o.write(bytes(2048))
            new = []
            for pos, length, size in entries:
                if pos in (0, 0xFFFFFFFF) or length < 6:          # a track that is not stored: length says which empty form
                    new.append((pos, length, size))
                    continue
                s = d[pos:pos + length]
                if s[0] == 1:
                    s = b"\0" + s[1:5] + zlib.decompress(s[5:])    # zlib checks its own sum
                elif s[0] != 0:
                    sys.exit("a track of %s is packed in another way: %d" % (source, s[0]))
                new.append((o.tell(), len(s), len(s)))
                o.write(s)
                tracks += 1
            end = o.tell()
            o.seek(here)
            o.write(b"".join(struct.pack("<IHH", *e) for e in new))
            o.seek(end)
            l1[g] = here
        o.seek(1024)
        o.write(struct.pack("<%dI" % n1, *l1))
    os.replace(target + ".part", target)
    return tracks


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    os.makedirs(sys.argv[2], exist_ok=True)
    for path in sorted(glob.glob(os.path.join(sys.argv[1], "*.[0-9][0-9][0-9]"))):
        name = os.path.basename(path)
        print(name, unpack(path, os.path.join(sys.argv[2], name)), "tracks", flush=True)
