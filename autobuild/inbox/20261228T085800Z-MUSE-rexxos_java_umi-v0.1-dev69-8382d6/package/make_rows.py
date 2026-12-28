import struct
src = open('make_class.py').read(); exec(src[:src.index("counter_methods=")])

# dev50 proof: a 50000-byte row (past the old 8191 JString bound) arrives
# in a DOWN slot, is checked inside the guest (length, charAt at 49999,
# substring+concat round-trip equals the input, StringBuilder append
# past 50000), and is returned whole in the UP result. Any failed check
# returns "bad" instead, so the bank parent's exact-match expectation
# on the 50000-byte row is the gate.
def compute(m, f, c, s):
    code = bytearray()
    branches = []
    def emit(*bs):
        for b in bs:
            code.extend(b if isinstance(b, (bytes, bytearray)) else bytes([b]))
    def sipush(v):
        if v > 32767:  # sipush is int16: (v//2)*2 + v%2
            emit(0x11, struct.pack('>h', v // 2), 0x05, 0x68)
            if v % 2: emit(0x04, 0x60)
        else:
            emit(0x11, struct.pack('>h', v))
    def branch(op):
        branches.append(len(code)); emit(op, b'\x00\x00')
    S = 'java/lang/String'
    emit(0x2a, ref(0xb6, m(S, 'length', '()I'))); sipush(50000); branch(0xa0)
    emit(0x2a); sipush(49999)
    emit(ref(0xb6, m(S, 'charAt', '(I)C')), 0x10, ord('x')); branch(0xa0)
    emit(0x2a, 0x03); sipush(30000)
    emit(ref(0xb6, m(S, 'substring', '(II)Ljava/lang/String;')))
    emit(0x2a); sipush(30000)
    emit(ref(0xb6, m(S, 'substring', '(I)Ljava/lang/String;')))
    emit(ref(0xb6, m(S, 'concat', '(Ljava/lang/String;)Ljava/lang/String;')), 0x4c)
    emit(0x2b, 0x2a, ref(0xb6, m(S, 'equals', '(Ljava/lang/Object;)Z'))); branch(0x99)
    emit(ref(0xbb, c('java/lang/StringBuilder')), 0x59,
         ref(0xb7, m('java/lang/StringBuilder', '<init>', '()V')), 0x4d)
    emit(0x2c, 0x2a,
         ref(0xb6, m('java/lang/StringBuilder', 'append',
                     '(Ljava/lang/String;)Ljava/lang/StringBuilder;')), 0x57)
    emit(0x2c, B(0x13) + struct.pack('>H', s('!')),
         ref(0xb6, m('java/lang/StringBuilder', 'append',
                     '(Ljava/lang/String;)Ljava/lang/StringBuilder;')), 0x57)
    emit(0x2c, ref(0xb6, m('java/lang/StringBuilder', 'length', '()I')))
    sipush(50001); branch(0xa0)
    emit(0x2c, ref(0xb6, m('java/lang/StringBuilder', 'toString', '()Ljava/lang/String;')))
    sipush(50000)
    emit(ref(0xb6, m(S, 'substring', '(I)Ljava/lang/String;')),
         B(0x13) + struct.pack('>H', s('!')),
         ref(0xb6, m(S, 'equals', '(Ljava/lang/Object;)Z'))); branch(0x99)
    emit(0x2a, 0xb0)
    bad = len(code)
    for pos in branches:
        off = bad - pos
        code[pos + 1] = (off >> 8) & 255; code[pos + 2] = off & 255
    emit(B(0x13) + struct.pack('>H', s('bad')), 0xb0)
    return bytes(code)

main = build('Rows', [], [('compute', '(Ljava/lang/String;)Ljava/lang/String;', compute, 4, 3)])
open('Rows.class', 'wb').write(main); print(len(main))
