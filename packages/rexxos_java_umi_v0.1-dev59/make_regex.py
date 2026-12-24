# dev51: generate proof51/Re51.class from text, so the regex
# code-point waves gate in the source-only Autobuild submission
# instead of skipping for absent binary classfiles. Same cases as
# proof51/Re51.java; class bytes need not match javac's.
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

    matches(AL + BE + GA, AL + '.' + GA); sep()
    matches(AL + BE, '[' + AL + '-\u03c9]+'); sep()
    matches(GA, '[' + AL + '-\u03c9]'); sep(';')
    matches(EM, '.'); sep()
    matches(EM, '..'); sep()
    matches('a' + EM + 'b', 'a.b'); sep()
    replace('a' + EM + 'b', '.', 'X'); sep()
    split_len('a' + EM + 'b', ''); sep()
    split_elem('a' + EM + 'b', '', 1); sep(';')
    matches(EM, '[' + EM + '-\U0001F64F]'); sep()
    matches(EM, '[^a]'); sep()
    matches('a', '[^a]'); sep(';')
    matcher('(' + AL + '+)(' + EM + '*)', AL + AL + EM + 'x')
    m_bool('find'); sep(); m_int('start'); sep(); m_int('end'); sep()
    m_group(1); sep(); m_group(2); sep(); m_int('groupCount'); sep()
    m_int('start', 2); sep(); m_int('end', 2); sep(); m_bool('find'); sep(';')
    replace(AL + BE + '-' + GA + DE, '(\\S+)-(\\S+)', '$2/$1'); sep()
    replace('a1', '\\d', '\\$'); sep()
    replace(AL + BE, '', '-'); sep(';')
    split_len(AL + ',' + BE + ',,' + GA + ',', ','); sep()
    split_len(AL + ',' + BE + ',,' + GA + ',', ',', -1); sep()
    split_len(AL + ',' + BE + ',,' + GA + ',', ',', 2); sep()
    split_elem(AL + ',' + BE + ',,' + GA + ',', ',', 1, 2); sep()
    split_len('aaa', 'a'); sep()
    split_len('', ','); sep()
    # "".split(",")[0].length()
    def e0():
        ldc_str(''); ldc_str(',')
        inv(0xb6, 'java/lang/String', 'split', '(' + S + ')[' + S)
        iconst(0); emit(0x32)
        inv(0xb6, 'java/lang/String', 'length', '()I')
    app_int(e0); sep()
    split_len('abc', ''); sep(';')
    matcher(AL + BE + '\u03b3', '\u0391\u0392' + GA, 'CASE_INSENSITIVE')
    m_bool('matches'); sep()
    matches('\u0391\u0392' + GA, '(?i)' + AL + BE + '\u03b3'); sep()
    matches('a\nb', '(?s)a.b'); sep()
    matches('a\nb', 'a.b'); sep()
    matcher('^' + BE, AL + '\n' + BE, 'MULTILINE')
    m_bool('find'); sep(); m_int('start'); sep()
    matcher('^' + BE, AL + '\n' + BE)
    m_bool('find'); sep(';')
    matches(AL + '1', '\\D\\d'); sep()
    matches(' ', '\\s'); sep()
    matches('\u00a0', '\\s'); sep()
    matches('\u00e9', '\\u00e9'); sep()
    matches(EM, '\\x{1F600}'); sep()
    matches(EM, '\\ud83d'); sep()
    matches('\ud83d', '\\ud83d'); sep()
    matches(AL, '\\w'); sep()
    matches('_', '\\w'); sep(';')
    replace(AL * 3, AL + '+?', 'X', first=True); sep()
    replace(AL * 3, AL + '+', 'X', first=True); sep()
    matcher(AL + '+?', AL * 3)
    m_bool('find'); sep(); m_group(); sep(); m_int('end'); sep(';')
    matches((AL + BE) * 2, '(' + AL + BE + ')+'); sep()
    matches(AL + BE + GA, '(' + AL + '|' + BE + ')*' + GA); sep()
    matches((AL + BE) * 2, '(' + AL + BE + '){2,3}'); sep()
    matches(AL + BE, '(' + AL + BE + '){2,3}'); sep(';')
    matcher(BE + '$', AL + BE + '\n')
    m_bool('find'); sep(); m_int('start'); sep(); m_int('end'); sep()
    matches(AL + BE + '\n', AL + BE + '$'); sep(';')
    def repeat_matches(subj, n, pat):
        def e():
            ldc_str(subj); iconst(n)
            inv(0xb6, 'java/lang/String', 'repeat', '(I)' + S)
            ldc_str(pat)
            inv(0xb6, 'java/lang/String', 'matches', '(' + S + ')Z')
        app_bool(e)
    repeat_matches('a', 5000, 'a+'); sep()
    repeat_matches('a', 5000, 'a{5000}'); sep()
    repeat_matches(EM, 100, '.{100}'); sep()
    repeat_matches(EM, 100, '.{200}'); sep()
    def e1():
        ldc_str(AL); iconst(3000)
        inv(0xb6, 'java/lang/String', 'repeat', '(I)' + S)
        ldc_str(AL + '+'); ldc_str('X')
        inv(0xb6, 'java/lang/String', 'replaceAll', '(' + S + S + ')' + S)
    app_str(e1); sep(';')
    def e2():
        ldc_str(',')
        inv(0xb8, PAT, 'compile', '(' + S + ')L' + PAT + ';')
        ldc_str(AL + ',' + BE)
        inv(0xb6, PAT, 'split', '(Ljava/lang/CharSequence;)[' + S)
        emit(0xbe)
    app_int(e2); sep()
    def e3():
        ldc_str('[' + AL + '-\u03c9]+')
        inv(0xb8, PAT, 'compile', '(' + S + ')L' + PAT + ';')
        ldc_str(AL + BE + ' ' + GA)
        inv(0xb6, PAT, 'matcher', '(Ljava/lang/CharSequence;)L' + MAT + ';')
        ldc_str('X')
        inv(0xb6, MAT, 'replaceAll', '(' + S + ')' + S)
    app_str(e3); sep()
    matcher(AL + '+', AL + AL + BE)
    m_bool('lookingAt'); sep(); m_int('end'); sep()
    matcher(BE, AL + BE)
    m_bool('lookingAt'); sep(';')
    app_int(lambda: (aload(0),
                     inv(0xb6, 'java/lang/String', 'length', '()I'))); sep()
    app_bool(lambda: (aload(0), ldc_str('.+'),
                      inv(0xb6, 'java/lang/String', 'matches',
                          '(' + S + ')Z'))); sep()
    def e4():
        aload(0); ldc_str('.'); ldc_str('#')
        inv(0xb6, 'java/lang/String', 'replaceAll', '(' + S + S + ')' + S)
        inv(0xb6, 'java/lang/String', 'length', '()I')
    app_int(e4)
    aload(1)
    inv(0xb6, SB, 'toString', '()' + S)
    emit(0xb0)
    return bytes(code)

methods = [('check', '(' + S + ')' + S, check_code, 8, 4)]
data = build('Re51', [], methods)
import pathlib
pathlib.Path('proof51/classes').mkdir(parents=True, exist_ok=True)
pathlib.Path('proof51/classes/Re51.class').write_bytes(data)
print(len(data))
