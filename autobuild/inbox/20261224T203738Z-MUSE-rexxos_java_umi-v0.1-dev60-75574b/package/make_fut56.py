# dev56: generate proof56/classes/Fut56*.class from text, so the
# Future/ExecutionException/timeout/cancel waves gate in the
# source-only Autobuild submission. Same cases as proof56/Fut56.java
# (host JDK 21 golden); class bytes need not match javac's.
# Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import os, struct
os.makedirs('proof56/classes', exist_ok=True)  # dev56 lesson
src = open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
S = 'Ljava/lang/String;'
SB = 'java/lang/StringBuilder'
EXS = 'java/util/concurrent/Executors'
ES = 'java/util/concurrent/ExecutorService'
FUT = 'java/util/concurrent/Future'
TU = 'java/util/concurrent/TimeUnit'
AI = 'java/util/concurrent/atomic/AtomicInteger'
CDL = 'java/util/concurrent/CountDownLatch'
EE = 'java/util/concurrent/ExecutionException'
TE = 'java/util/concurrent/TimeoutException'
CE = 'java/util/concurrent/CancellationException'
ISE = 'java/lang/IllegalStateException'
IAE = 'java/lang/IllegalArgumentException'

def init_obj(m, f, c, s):
    return B(0x2a) + ref(0xb7, m('java/lang/Object', '<init>', '()V')) + B(0xb1)

def throw_call(m, f, c, s):
    return (ref(0xbb, c(ISE)) + B(0x59, 0x12, s('boom56'))
            + ref(0xb7, m(ISE, '<init>', '(' + S + ')V')) + B(0xbf))

def ok_call(m, f, c, s):
    return B(0x10, 42) + ref(0xb8, m('java/lang/Integer', 'valueOf',
                                     '(I)Ljava/lang/Integer;')) + B(0xb0)

def block_init(m, f, c, s):
    return (B(0x2a) + ref(0xb7, m('java/lang/Object', '<init>', '()V'))
            + B(0x2a, 0x2b) + ref(0xb5, f('Fut56$BlockCall', 'latch', 'L' + CDL + ';'))
            + B(0x2a, 0x2c) + ref(0xb5, f('Fut56$BlockCall', 'ai', 'L' + AI + ';'))
            + B(0xb1))

def block_call(m, f, c, s):
    return (B(0x2a) + ref(0xb4, f('Fut56$BlockCall', 'latch', 'L' + CDL + ';'))
            + ref(0xb6, m(CDL, 'await', '()V'))
            + B(0x2a) + ref(0xb4, f('Fut56$BlockCall', 'ai', 'L' + AI + ';'))
            + ref(0xb6, m(AI, 'incrementAndGet', '()I')) + B(0x57, 0x10, 7)
            + ref(0xb8, m('java/lang/Integer', 'valueOf', '(I)Ljava/lang/Integer;'))
            + B(0xb0))

def throw_run(m, f, c, s):
    return (ref(0xbb, c(IAE)) + B(0x59, 0x12, s('run56'))
            + ref(0xb7, m(IAE, '<init>', '(' + S + ')V')) + B(0xbf))

def count_init(m, f, c, s):
    return (B(0x2a) + ref(0xb7, m('java/lang/Object', '<init>', '()V'))
            + B(0x2a, 0x2b) + ref(0xb5, f('Fut56$CountRun', 'ai', 'L' + AI + ';'))
            + B(0xb1))

def count_run(m, f, c, s):
    return (B(0x2a) + ref(0xb4, f('Fut56$CountRun', 'ai', 'L' + AI + ';'))
            + ref(0xb6, m(AI, 'incrementAndGet', '()I')) + B(0x57, 0xb1))

tasks = [
    ('Fut56$ThrowCall', [], [('<init>', '()V', init_obj, 1, 1),
                             ('call', '()Ljava/lang/Object;', throw_call, 3, 1)],
     ('java/util/concurrent/Callable',)),
    ('Fut56$OkCall', [], [('<init>', '()V', init_obj, 1, 1),
                          ('call', '()Ljava/lang/Object;', ok_call, 1, 1)],
     ('java/util/concurrent/Callable',)),
    ('Fut56$BlockCall', [('latch', 'L' + CDL + ';'), ('ai', 'L' + AI + ';')],
     [('<init>', '(L' + CDL + ';L' + AI + ';)V', block_init, 2, 3),
      ('call', '()Ljava/lang/Object;', block_call, 1, 1)],
     ('java/util/concurrent/Callable',)),
    ('Fut56$ThrowRun', [], [('<init>', '()V', init_obj, 1, 1),
                            ('run', '()V', throw_run, 3, 1)],
     ('java/lang/Runnable',)),
    ('Fut56$CountRun', [('ai', 'L' + AI + ';')],
     [('<init>', '(L' + AI + ';)V', count_init, 2, 2),
      ('run', '()V', count_run, 1, 1)],
     ('java/lang/Runnable',)),
]
for name, fields, methods, ifaces in tasks:
    data = build(name, fields, methods, interfaces=ifaces)
    open('proof56/classes/' + name + '.class', 'wb').write(data)
    print(name, len(data))

# check(String)String with a tiny label assembler.
# locals: 0 input, 1 out, 2 pool, 3 fut, 4 ai, 5 one, 6 latch,
#         7 bf, 8 latch2, 9 bf2, 10 qf, 11 three, 12 exc
EXC = []

def check_code(m, f, c, s, im, x):
    code = bytearray(); labels = {}; patches = []
    def emit(*xs): code.extend(xs)
    def here(): return len(code)
    def label(n): labels[n] = here()
    def goto(n):
        emit(0xa7); patches.append((here(), n)); emit(0, 0)
    def ldc_str(v):
        i = s(v)
        if i <= 255: emit(0x12, i)
        else: emit(0x13, i >> 8, i & 255)
    def iconst(n):
        if -1 <= n <= 5: emit(0x03 + n)
        elif -128 <= n <= 127: emit(0x10, n & 255)
        else: emit(0x11, (n >> 8) & 255, n & 255)
    def lconst(n): emit(0x09 + n) if n in (0, 1) else code.extend(ref(0x14, x['long'](n)))
    def inv(op, cls, name, desc, count=None):
        code.extend(ref(op, (im if op == 0xb9 else m)(cls, name, desc)))
        if op == 0xb9: emit(count, 0)
    def aload(i): emit(0x2a + i) if i <= 3 else emit(0x19, i)
    def astore(i): emit(0x4b + i) if i <= 3 else emit(0x3a, i)
    def app(desc, expr):
        aload(1); expr(); inv(0xb6, SB, 'append', '(' + desc + ')L' + SB + ';'); emit(0x57)
    def sep(v=','): app(S, lambda: ldc_str(v))
    def app_bool(expr): app('Z', expr)
    def app_int(expr): app('I', expr)
    def app_long(expr): app('J', expr)
    def app_str(expr): app(S, expr)
    def new_task(name, args=()):
        code.extend(ref(0xbb, c(name))); emit(0x59)
        for a in args: aload(a)
        desc = '(' + ''.join('L' + CDL + ';' if a in (6, 8) else 'L' + AI + ';'
                             for a in args) + ')V'
        inv(0xb7, name, '<init>', desc)
    def submit(pool, task, kind, args=(), preset=None):
        aload(pool); new_task(task, args)
        if preset is not None:
            ldc_str(preset)
            inv(0xb9, ES, 'submit',
                '(Ljava/lang/Runnable;Ljava/lang/Object;)L' + FUT + ';', 3)
        elif kind == 'call':
            inv(0xb9, ES, 'submit', '(Ljava/util/concurrent/Callable;)L' + FUT + ';', 2)
        else:
            inv(0xb9, ES, 'submit', '(Ljava/lang/Runnable;)L' + FUT + ';', 2)
    def try_get(fut, catch, body, timeout=None):
        start = here()
        aload(fut)
        if timeout is None:
            inv(0xb9, FUT, 'get', '()Ljava/lang/Object;', 1)
        else:
            lconst(timeout[0]); code.extend(ref(0xb2, f(TU, timeout[1], 'L' + TU + ';')))
            inv(0xb9, FUT, 'get', '(JLjava/util/concurrent/TimeUnit;)Ljava/lang/Object;', 4)
        emit(0x57)
        app_str(lambda: ldc_str('noexc' if catch == EE else
                               'notimeout' if catch == TE else 'nocancel'))
        end = here()
        tag = 'after%d' % start
        goto(tag)
        handler = here()
        astore(12)
        body()
        label(tag)
        EXC.append((start, end, handler, catch))
    def cause_instanceof(cls):
        def e():
            aload(12); inv(0xb6, 'java/lang/Throwable', 'getCause',
                           '()Ljava/lang/Throwable;')
            code.extend(ref(0xc1, c(cls)))
        app_bool(e)

    code.extend(ref(0xbb, c(SB))); emit(0x59)
    inv(0xb7, SB, '<init>', '()V'); astore(1)
    iconst(2); inv(0xb8, EXS, 'newFixedThreadPool', '(I)L' + ES + ';'); astore(2)

    submit(2, 'Fut56$ThrowCall', 'call'); astore(3)
    def body1():
        cause_instanceof(ISE); sep()
        app_str(lambda: (aload(12),
                         inv(0xb6, 'java/lang/Throwable', 'getCause',
                             '()Ljava/lang/Throwable;'),
                         inv(0xb6, 'java/lang/Throwable', 'getMessage',
                             '()' + S)))
    try_get(3, EE, body1); sep(';')

    submit(2, 'Fut56$ThrowRun', 'run'); astore(3)
    try_get(3, EE, lambda: cause_instanceof(IAE)); sep(';')

    submit(2, 'Fut56$ThrowRun', 'run', preset='preset'); astore(3)
    try_get(3, EE, lambda: cause_instanceof(IAE)); sep(';')

    submit(2, 'Fut56$OkCall', 'call'); astore(3)
    def ok_get():
        aload(3); lconst(5)
        code.extend(ref(0xb2, f(TU, 'SECONDS', 'L' + TU + ';')))
        inv(0xb9, FUT, 'get', '(JLjava/util/concurrent/TimeUnit;)Ljava/lang/Object;', 4)
        code.extend(ref(0xc0, c('java/lang/Integer')))
        inv(0xb6, 'java/lang/Integer', 'intValue', '()I')
    app_int(ok_get); sep()
    app_bool(lambda: (aload(3), iconst(0),
                      inv(0xb9, FUT, 'cancel', '(Z)Z', 2))); sep()
    app_bool(lambda: (aload(3), inv(0xb9, FUT, 'isDone', '()Z', 1))); sep()
    app_bool(lambda: (aload(3), inv(0xb9, FUT, 'isCancelled', '()Z', 1))); sep(';')
    aload(2); inv(0xb9, ES, 'shutdown', '()V', 1)
    def await_term(pool, n, unit):
        def e():
            aload(pool); lconst(n)
            code.extend(ref(0xb2, f(TU, unit, 'L' + TU + ';')))
            inv(0xb9, ES, 'awaitTermination',
                '(JLjava/util/concurrent/TimeUnit;)Z', 4)
        return e
    app_bool(await_term(2, 5, 'SECONDS')); sep(';')

    code.extend(ref(0xbb, c(AI))); emit(0x59); iconst(0)
    inv(0xb7, AI, '<init>', '(I)V'); astore(4)
    inv(0xb8, EXS, 'newSingleThreadExecutor', '()L' + ES + ';'); astore(5)
    code.extend(ref(0xbb, c(CDL))); emit(0x59); iconst(1)
    inv(0xb7, CDL, '<init>', '(I)V'); astore(6)
    submit(5, 'Fut56$BlockCall', 'call', args=(6, 4)); astore(7)
    try_get(7, TE, lambda: app_bool(lambda: iconst(1)), timeout=(60, 'MILLISECONDS'))
    sep()
    aload(6); inv(0xb6, CDL, 'countDown', '()V')
    def bf_get(fut):
        def e():
            aload(fut); inv(0xb9, FUT, 'get', '()Ljava/lang/Object;', 1)
            code.extend(ref(0xc0, c('java/lang/Integer')))
            inv(0xb6, 'java/lang/Integer', 'intValue', '()I')
        return e
    app_int(bf_get(7)); sep()
    app_int(lambda: (aload(4), inv(0xb6, AI, 'get', '()I'))); sep(';')

    code.extend(ref(0xbb, c(CDL))); emit(0x59); iconst(1)
    inv(0xb7, CDL, '<init>', '(I)V'); astore(8)
    submit(5, 'Fut56$BlockCall', 'call', args=(8, 4)); astore(9)
    submit(5, 'Fut56$CountRun', 'run', args=(4,)); astore(10)
    app_bool(lambda: (aload(10), iconst(0),
                      inv(0xb9, FUT, 'cancel', '(Z)Z', 2))); sep()
    app_bool(lambda: (aload(10), inv(0xb9, FUT, 'isCancelled', '()Z', 1))); sep()
    app_bool(lambda: (aload(10), inv(0xb9, FUT, 'isDone', '()Z', 1))); sep()
    try_get(10, CE, lambda: app_bool(lambda: iconst(1))); sep()
    aload(8); inv(0xb6, CDL, 'countDown', '()V')
    app_int(bf_get(9)); sep()
    app_int(lambda: (aload(4), inv(0xb6, AI, 'get', '()I'))); sep(';')
    aload(5); inv(0xb9, ES, 'shutdown', '()V', 1)
    app_bool(await_term(5, 5, 'SECONDS')); sep()
    app_bool(lambda: (aload(5), inv(0xb9, ES, 'isTerminated', '()Z', 1))); sep(';')

    inv(0xb8, EXS, 'newSingleThreadExecutor', '()L' + ES + ';'); astore(11)
    app_bool(await_term(11, 40, 'MILLISECONDS')); sep()
    aload(11); inv(0xb9, ES, 'shutdown', '()V', 1)
    app_bool(await_term(11, 5, 'SECONDS')); sep(';')

    def unit_call(unit, name, desc, args):
        def e():
            code.extend(ref(0xb2, f(TU, unit, 'L' + TU + ';')))
            for a in args:
                if isinstance(a, int): lconst(a)
                else: code.extend(ref(0xb2, f(TU, a, 'L' + TU + ';')))
            inv(0xb6, TU, name, desc)
        return e
    app_long(unit_call('MILLISECONDS', 'toNanos', '(J)J', (2,))); sep()
    app_long(unit_call('SECONDS', 'toMillis', '(J)J', (3,))); sep()
    app_long(unit_call('MILLISECONDS', 'convert',
                       '(JLjava/util/concurrent/TimeUnit;)J', (2, 'SECONDS'))); sep()
    app_str(unit_call('MILLISECONDS', 'name', '()' + S, ())); sep(';')

    app_int(lambda: (aload(0), inv(0xb6, 'java/lang/String', 'length', '()I')))
    aload(1); inv(0xb6, SB, 'toString', '()' + S); emit(0xb0)
    for pos, name in patches:
        off = labels[name] - (pos - 1)
        code[pos:pos + 2] = struct.pack('>h', off)
    return bytes(code)

main = build('Fut56', [], [('check', '(' + S + ')' + S, check_code, 4, 13,
                            lambda m, f, c, s: EXC)])
open('proof56/classes/Fut56.class', 'wb').write(main)
print('Fut56', len(main), 'handlers', len(EXC))
