# dev53: generate proof53/Re53.class from text, so the regex
# code-point waves gate in the source-only Autobuild submission
# instead of skipping for absent binary classfiles. Same cases as
# proof53/Re53.java; class bytes need not match javac's.
# Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
src = open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
S = 'Ljava/lang/String;'
SB = 'java/lang/StringBuilder'
PAT = 'java/util/regex/Pattern'
MAT = 'java/util/regex/Matcher'
EM = '\U0001F600'
AL, BE, GA, DE = '\u03b1', '\u03b2', '\u0393', '\u03b4'

def check_code(m, f, c, s):
    code = bytearray()
    def emit(*xs): code.extend(xs)
    def ldc_str(x):
        i = s(x)
        if i <= 255: emit(0x12, i)
        else: emit(0x13, i >> 8, i & 255)
    def iconst(n):
        if -1 <= n <= 5: emit(0x03 + n)
        elif -128 <= n <= 127: emit(0x10, n & 255)
        else: emit(0x11, (n >> 8) & 255, n & 255)
    def inv(op, cls, name, desc):
        code.extend(ref(op, m(cls, name, desc)))
    def aload(i): emit(0x2a + i if i <= 3 else 0x19, *([] if i <= 3 else [i]))
    def astore(i): emit(0x4b + i if i <= 3 else 0x3a, *([] if i <= 3 else [i]))
    # out = new StringBuilder()  (local 1; input 0, matcher 2)
    code.extend(ref(0xbb, c(SB))); emit(0x59)
    inv(0xb7, SB, '<init>', '()V'); astore(1)
    def app(desc, expr):
        aload(1); expr()
        inv(0xb6, SB, 'append', '(' + desc + ')L' + SB + ';'); emit(0x57)
    def sep(x=','): app(S, lambda: ldc_str(x))
    def app_bool(expr): app('Z', expr)
    def app_int(expr): app('I', expr)
    def app_str(expr): app(S, expr)
    def matches(subj, pat):
        def e():
            ldc_str(subj); ldc_str(pat)
            inv(0xb6, 'java/lang/String', 'matches', '(' + S + ')Z')
        app_bool(e)
    def replace(subj, pat, rep, first=False):
        def e():
            ldc_str(subj); ldc_str(pat); ldc_str(rep)
            inv(0xb6, 'java/lang/String',
                'replaceFirst' if first else 'replaceAll',
                '(' + S + S + ')' + S)
        app_str(e)
    def split_len(subj, pat, limit=None):
        def e():
            ldc_str(subj); ldc_str(pat)
            if limit is None:
                inv(0xb6, 'java/lang/String', 'split', '(' + S + ')[' + S)
            else:
                iconst(limit)
                inv(0xb6, 'java/lang/String', 'split', '(' + S + 'I)[' + S)
            emit(0xbe)
        app_int(e)
    def split_elem(subj, pat, idx, limit=None):
        def e():
            ldc_str(subj); ldc_str(pat)
            if limit is None:
                inv(0xb6, 'java/lang/String', 'split', '(' + S + ')[' + S)
            else:
                iconst(limit)
                inv(0xb6, 'java/lang/String', 'split', '(' + S + 'I)[' + S)
            iconst(idx); emit(0x32)
        app_str(e)
    def matcher(pat, subj, flag=None):
        ldc_str(pat)
        if flag is None:
            inv(0xb8, PAT, 'compile', '(' + S + ')L' + PAT + ';')
        else:
            code.extend(ref(0xb2, f(PAT, flag, 'I')))
            inv(0xb8, PAT, 'compile', '(' + S + 'I)L' + PAT + ';')
        ldc_str(subj)
        inv(0xb6, PAT, 'matcher', '(Ljava/lang/CharSequence;)L' + MAT + ';')
        astore(2)
    def m_bool(name):
        app_bool(lambda: (aload(2), inv(0xb6, MAT, name, '()Z')))
    def m_int(name, arg=None):
        def e():
            aload(2)
            if arg is None: inv(0xb6, MAT, name, '()I')
            else: iconst(arg); inv(0xb6, MAT, name, '(I)I')
        app_int(e)
    def m_group(arg=None):
        def e():
            aload(2)
            if arg is None: inv(0xb6, MAT, 'group', '()' + S)
            else: iconst(arg); inv(0xb6, MAT, 'group', '(I)' + S)
        app_str(e)

    matches('foobar', 'foo(?=bar)bar'); sep()
    matches('foobaz', 'foo(?=bar)baz'); sep()
    matches('foobaz', 'foo(?!bar)baz'); sep()
    matches('foobar', 'foo(?!bar)bar'); sep(';')
    replace('foobar', '(?<=foo)bar', 'X'); sep()
    replace('xbar', '(?<=foo)bar', 'X'); sep()
    replace('foobar', '(?<!foo)bar', 'X'); sep()
    replace('xbar', '(?<!foo)bar', 'X'); sep(';')
    matches('abcabc', '(abc)\\1'); sep()
    matches('abcabd', '(abc)\\1'); sep()
    matches('ababab', '(ab)+\\1'); sep()
    matches('ABab', '(?i)(ab)\\1'); sep()
    matches('b', '(a)?b\\1'); sep(';')
    replace('cat scatter cat', '\\bcat\\b', 'dog'); sep()
    replace('scatter', 's\\Bcat', 'X'); sep()
    matches(AL, '\\b' + AL + '\\b'); sep(';')
    matcher('(?=(a+))a', 'aaa')
    m_bool('find'); sep(); m_group(); sep(); m_group(1); sep()
    m_int('end'); sep(';')
    matches('aaaa', '(a)\\1+'); sep()
    matches('aaa', '(a)\\1{2}'); sep()
    matches('aba', '(a)?b\\1'); sep()
    matches('foobar', '(foo(?=bar))bar'); sep(';')
    matches('a', '(a)\\1'); sep()
    replace('a1b2', '\\w(?=\\d)', 'X'); sep()
    matches('foobar', 'foo(?=b(?=a))bar'); sep()
    matches('aa', '(a)\\1'); sep()
    matches('foobar', 'foo(?=bar)'); sep(';')
    app_int(lambda: (aload(0),
                     inv(0xb6, 'java/lang/String', 'length', '()I')))
    aload(1)
    inv(0xb6, SB, 'toString', '()' + S)
    emit(0xb0)
    return bytes(code)

methods = [('check', '(' + S + ')' + S, check_code, 8, 4)]
data = build('Re53', [], methods)
import pathlib
pathlib.Path('proof53/classes').mkdir(parents=True, exist_ok=True)
pathlib.Path('proof53/classes/Re53.class').write_bytes(data)
print(len(data))
