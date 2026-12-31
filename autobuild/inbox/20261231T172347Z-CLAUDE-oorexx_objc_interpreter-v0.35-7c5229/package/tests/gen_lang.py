#!/usr/bin/env python3
"""gen_lang.py KIND SEED -- a random C program about one part of the language.
layout: structs, unions, bit fields; their sizes, offsets, bytes and { }
jump:   switch, goto, loops into each other
number: whole numbers of all types, constants as C types them, casts, compound assignment
Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-26."""
import random, sys
kind, seed = sys.argv[1], int(sys.argv[2]); R = random.Random(kind + str(seed))
out = ['#include <stdio.h>', '#include <string.h>', '#include <stddef.h>', '#include <stdint.h>']
P = out.append
INT = {'char': 8, 'signed char': 8, 'unsigned char': 8, 'short': 16, 'unsigned short': 16, 'int': 32, 'unsigned': 32, 'long': 64, 'unsigned long': 64, 'uint8_t': 8, 'int16_t': 16}
def signed(t): return not (t.startswith('unsigned') or t.startswith('uint'))

def layout():
    structs = []                                   # name, fields (type, name, bits, array)
    def field(i, depth):
        r = R.random()
        if r < .16 and structs: return ('S', R.choice(structs), f'f{i}', R.choice([0, 0, 2]))
        if r < .34: 
            t = R.choice(['unsigned', 'int', 'unsigned char', 'unsigned short']); return ('B', t, f'f{i}', R.randint(1, INT[t]))
        if r < .42 and depth < 2: return ('A', R.choice(['struct', 'union']), [field(f'{i}{c}', depth + 1) for c in 'ab'[:R.randint(1, 2)]], None)
        if r < .52: return ('N', R.choice(['float', 'double']), f'f{i}', 0)
        return ('N', R.choice(list(INT)), f'f{i}', R.choice([0, 0, 0, 2, 3]))
    def text(f):
        k, t, n, x = f
        if k == 'S': return f'struct {t[0]} {n}' + (f'[{x}]' if x else '') + ';'
        if k == 'B': return f'{t} {n} : {x};'
        if k == 'A': return f'{t} {{ ' + ' '.join(text(g) for g in n) + ' };'
        return f'{t} {n}' + (f'[{x}]' if x else '') + ';'
    def leaves(fs, pre):                           # (path, type, bits) in order; of a union the first
        for k, t, n, x in fs:
            if k == 'S':
                for i in ([''] if not x else [f'[{j}]' for j in range(x)]): yield from leaves(t[1], f'{pre}{n}{i}.')
            elif k == 'A': yield from leaves(n if t == 'struct' else n[:1], pre)
            elif k == 'B': yield pre + n, t, x
            else:
                for i in ([''] if not x else [f'[{j}]' for j in range(x)]): yield pre + n + i, t, 0
    def value(t, bits):
        if t in ('float', 'double'): return R.choice(['1.5', '-2.25', '0', '100', '0.5f'])
        w = bits or INT[t]
        if signed(t): return str(R.randint(-2 ** (min(w, 31) - 1), 2 ** (min(w, 31) - 1) - 1)) if w > 1 else R.choice(['0', '-1'])
        return str(R.randint(0, 2 ** min(w, 31) - 1))
    def init(fs, brace=True):                      # { } with or without inner braces, some fields by name
        v = []
        for k, t, n, x in fs:
            if R.random() < .12: break
            if k == 'S':
                one = lambda: init(t[1])
                v.append(('{' + ', '.join(one() for _ in range(R.randint(1, x))) + '}') if x else one())
            elif k == 'A': v.append(init(n if t == 'struct' else n[:1]))
            elif k == 'B': v.append(value(t, x))
            elif x:
                if R.random() < .5: v.append('{' + ', '.join(value(t, 0) for _ in range(R.randint(1, x))) + '}')
                elif R.random() < .5: v.append(', '.join(value(t, 0) for _ in range(x)))
                else: v.append('{' + f'[{x - 1}] = ' + value(t, 0) + '}')
            else: v.append(value(t, 0))
            if k in 'BN' and not x and R.random() < .25: v[-1] = f'.{n} = {v[-1]}'
        return '{' + ', '.join(v) + '}' if v else '{0}'
    def show(name, l):
        for p, t, b in l:
            if t in ('float', 'double'): P(f'  printf("%g ", {name}.{p});')
            else: P(f'  printf("{"%ld" if signed(t) else "%lu"} ", ({"long" if signed(t) else "unsigned long"}){name}.{p});')
        P('  printf("\\n");')
    for s in range(R.randint(2, 3)):
        fs = [field(i, 0) for i in range(R.randint(2, 5))]
        structs.append((f'T{s}', fs)); packed = ' __attribute__((packed))' if R.random() < .12 else ''
        P(f'struct{packed} T{s} {{ ' + ' '.join(text(f) for f in fs) + ' };')
    P('static void bytes(const void *p, size_t n) { const unsigned char *b = p; for (size_t i = 0; i < n; i++) printf("%02x", b[i]); printf("\\n"); }')
    P('int main(void) {')
    for n, fs in structs:
        P(f'  printf("{n} %zu %zu\\n", sizeof(struct {n}), _Alignof(struct {n}));')
        for k, t, f, x in fs:
            if k in 'SN': P(f'  printf("%zu ", offsetof(struct {n}, {f}));')
        P('  printf("\\n");')
        l = list(leaves(fs, ''))
        P(f'  struct {n} a{n} = {init(fs)};'); show('a' + n, l)
        P(f'  struct {n} b{n}; memset(&b{n}, {R.choice(["0", "0", "0xff", "0x41"])}, sizeof b{n});')
        for p, t, b in l:
            if R.random() < .6: P(f'  b{n}.{p} = {value(t, b)};')
        P(f'  bytes(&b{n}, sizeof b{n});')
        P(f'  {{ unsigned char *q = (unsigned char *)&b{n}; q[{R.randint(0, 40)} % sizeof b{n}] ^= {R.randint(1, 60)}; }}')
        whole = [x for x in l if x[1] not in ('float', 'double')]; show('b' + n, whole)
        P(f'  struct {n} c{n}[2]; memcpy(&c{n}[1], &b{n}, sizeof b{n}); c{n}[0] = c{n}[1]; bytes(&c{n}[1], sizeof b{n}); '); show(f'c{n}[0]', whole)
        P(f'  printf("%d\\n", memcmp(&c{n}[1], &b{n}, sizeof b{n}));')
    P('  return 0; }')

def jump():
    labels = [0]; n = [0]
    def cond(): return R.choice(['x % 2', 'x > 5', 'y < 3', '(x ^ y) & 1', 'x == y', 'y % 3 == 1'])
    def act(): n[0] += 1; return R.choice(['x += {0};', 'y ^= {0};', 'x = x * 3 % 101;', 'y = (y + x) % 17;', 'printf("{0} ");', 'printf("%d,%d ", x, y);']).format(n[0])
    def body(d, loop, sw):
        s = []
        for _ in range(R.randint(1, 3)): s.append(stmt(d + 1, loop, sw))
        return ' '.join(s)
    def stmt(d, loop, sw):
        r = R.random()
        if d > 4 or r < .4: return act()
        if r < .52: return f'if ({cond()}) {{ {body(d, loop, sw)} }}' + (f' else {{ {body(d, loop, sw)} }}' if R.random() < .5 else '')
        if r < .6: return f'for (int i{d} = 0; i{d} < {R.randint(1, 4)} && ++z < 200; i{d}++) {{ {body(d, True, sw)} }}'
        if r < .68: return f'do {{ {body(d, True, sw)} }} while (++z < 200 && {cond()});'
        if r < .86:                                # case labels also inside other statements
            k = R.randint(2, 4); parts = []; deep = R.random() < .5
            for c in range(k):
                lab = 'default' if c == k - 1 and R.random() < .6 else f'case {c}' + (f' ... {c}' if R.random() < .2 else '')
                t = f'{lab}: {body(d, loop, True)}' + (' break;' if R.random() < .55 else '')
                if deep and c == 1: t = f'if ({cond()}) {{ {act()} {lab}: {act()} }}'
                if deep and c == 2: t = f'do {{ {act()} {lab}: {act()} }} while (++z < 200 && {cond()});'
                parts.append(t)
            return f'switch ((unsigned)(x + {R.randint(0, 3)}) % {k}) {{ {" ".join(parts)} }}'
        if r < .93 and loop: return f'if ({cond()}) {R.choice(["break", "continue"])};'
        labels[0] += 1; l = f'l{labels[0]}'
        w = R.randint(0, 2)
        if w == 0: return f'{l}: {act()} if (++z < 200 && {cond()}) goto {l};'
        if w == 1: return f'if ({cond()}) goto {l}; {act()} {l}: {act()}'
        return f'if ({cond()}) goto {l}; if ({cond()}) {{ {act()} {l}: {act()} }} '
    for f in range(3): P(f'static int f{f}(int x, int y) {{ int z = 0; {" ".join(stmt(0, False, False) for _ in range(R.randint(3, 5)))} return x * 100 + y; }}')
    P('int main(void) { for (int i = 0; i < 6; i++) { printf("| %d %d %d\\n", f0(i, 3), f1(i * 2, i), f2(7, i)); } return 0; }')

def number():
    v = []
    def const():
        r = R.random()
        if r < .3: return str(R.choice([0, 1, 2, 7, 100, 255, 32767, 2147483647, 65535]))
        if r < .55: return hex(R.choice([0xff, 0xffff, 0x7fffffff, 0xffffffff, 0x80000000, 0x1234567, 0xdeadbeef])) + R.choice(['', '', 'u', 'L'])
        if r < .65: return R.choice(['017', '0b1011', "'a'", "'\\377'", '0777u'])
        if r < .8: return R.choice(['4294967295', '2147483648', '1L << 40', '3u', '1ul', '~0u', '~0ul'])
        return R.choice(v)[1] if v else '5'
    def ex(d):
        r = R.random()
        if d > 2 or r < .3: return '(' + const() + ')'
        if r < .42: return f'({R.choice(list(INT))}){ex(d + 1)}'
        if r < .5: return R.choice(['~', '!']) + ex(d + 1)
        if r < .6: return f'({ex(d + 1)} {R.choice(["<", ">", "==", "!=", "<=", ">="])} {ex(d + 1)})'
        if r < .68: return f'({ex(d + 1)} ? {ex(d + 1)} : {ex(d + 1)})'
        if r < .76: return f'({ex(d + 1)} >> {R.randint(0, 7)})'
        if r < .84: return f'((unsigned long){ex(d + 1)} {R.choice(["+", "-", "*", "<<"])} {R.randint(1, 31)})'
        if r < .9: return f'((unsigned long){ex(d + 1)} {R.choice(["/", "%"])} {R.randint(1, 999)})'
        return f'({ex(d + 1)} {R.choice(["&", "|", "^"])} {ex(d + 1)})'
    P('#define kind(x) _Generic((x), char: "c", signed char: "sc", unsigned char: "uc", short: "s", unsigned short: "us", int: "i", unsigned: "u", long: "l", unsigned long: "ul", default: "?")')
    P('int main(void) {')
    for i in range(14):
        t = R.choice(list(INT)); e = ex(0); P(f'  {t} v{i} = ({t}){e}; printf("%ld ", (long)v{i});'); v.append((t, f'v{i}'))
        e = ex(1); P(f'  printf("%zu %lx %d\\n", sizeof({e}), (unsigned long){e}, ({e}) != 0);')
        if R.random() < .6: j = R.randrange(len(v)); P(f'  v{j} {R.choice(["|=", "&=", "^=", ">>="])} {R.randint(0, 6)}; printf("%ld ", (long)v{j});')
        if R.random() < .4: P(f'  printf("%d ", (int)({ex(1)} < {ex(1)}));')
    P('  return 0; }')
{'layout': layout, 'jump': jump, 'number': number}[kind]()
print('\n'.join(out))
