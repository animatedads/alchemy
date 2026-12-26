# dev57: generate proof57/classes/Fut57*.class from text, so the
# shutdownNow/uncaught-handler waves gate in the source-only
# Autobuild submission. Same cases as proof57/Fut57.java (host
# golden by construction of the cases); class bytes need not match
# javac's. Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
import os, struct
os.makedirs('proof57/classes', exist_ok=True)  # dev56 lesson
src = open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
S = 'Ljava/lang/String;'
SB = 'java/lang/StringBuilder'
EXS = 'java/util/concurrent/Executors'
ES = 'java/util/concurrent/ExecutorService'
FUT = 'java/util/concurrent/Future'
TU = 'java/util/concurrent/TimeUnit'
AI = 'java/util/concurrent/atomic/AtomicInteger'
CDL = 'java/util/concurrent/CountDownLatch'
CE = 'java/util/concurrent/CancellationException'
IAE = 'java/lang/IllegalArgumentException'
THR = 'java/lang/Thread'
UEH = 'java/lang/Thread$UncaughtExceptionHandler'
LIST = 'java/util/List'

def handler_init(m, f, c, s):
    return (B(0x2a) + ref(0xb7, m('java/lang/Object', '<init>', '()V'))
            + B(0x2a, 0x2b) + ref(0xb5, f('Fut57$Handler', 'latch', 'L' + CDL + ';'))
            + B(0xb1))

def handler_ue(m, f, c, s):
    # this.msg = e.getMessage(); this.latch.countDown()
    return (B(0x2a, 0x2c) + ref(0xb6, m('java/lang/Throwable', 'getMessage', '()' + S))
            + ref(0xb5, f('Fut57$Handler', 'msg', S))
            + B(0x2a) + ref(0xb4, f('Fut57$Handler', 'latch', 'L' + CDL + ';'))
            + ref(0xb6, m(CDL, 'countDown', '()V')) + B(0xb1))

def throw_init(m, f, c, s):
    return (B(0x2a) + ref(0xb7, m('java/lang/Object', '<init>', '()V'))
            + B(0x2a, 0x2b) + ref(0xb5, f('Fut57$ThrowRun', 'm', S)) + B(0xb1))

def throw_run(m, f, c, s):
    return (ref(0xbb, c(IAE)) + B(0x59, 0x2a)
            + ref(0xb4, f('Fut57$ThrowRun', 'm', S))
            + ref(0xb7, m(IAE, '<init>', '(' + S + ')V')) + B(0xbf))

def block_init(m, f, c, s):
    return (B(0x2a) + ref(0xb7, m('java/lang/Object', '<init>', '()V'))
            + B(0x2a, 0x2b) + ref(0xb5, f('Fut57$BlockCall', 'latch', 'L' + CDL + ';'))
            + B(0x2a, 0x2c) + ref(0xb5, f('Fut57$BlockCall', 'started', 'L' + CDL + ';'))
            + B(0x2a, 0x2d) + ref(0xb5, f('Fut57$BlockCall', 'ai', 'L' + AI + ';'))
            + B(0xb1))

def block_call(m, f, c, s):
    return (B(0x2a) + ref(0xb4, f('Fut57$BlockCall', 'started', 'L' + CDL + ';'))
            + ref(0xb6, m(CDL, 'countDown', '()V'))
            + B(0x2a) + ref(0xb4, f('Fut57$BlockCall', 'latch', 'L' + CDL + ';'))
            + ref(0xb6, m(CDL, 'await', '()V'))
            + B(0x2a) + ref(0xb4, f('Fut57$BlockCall', 'ai', 'L' + AI + ';'))
            + ref(0xb6, m(AI, 'incrementAndGet', '()I')) + B(0x57, 0x10, 7)
            + ref(0xb8, m('java/lang/Integer', 'valueOf', '(I)Ljava/lang/Integer;'))
            + B(0xb0))

def count_init(m, f, c, s):
    return (B(0x2a) + ref(0xb7, m('java/lang/Object', '<init>', '()V'))
            + B(0x2a, 0x2b) + ref(0xb5, f('Fut57$CountRun', 'ai', 'L' + AI + ';'))
            + B(0xb1))

def count_run(m, f, c, s):
    return (B(0x2a) + ref(0xb4, f('Fut57$CountRun', 'ai', 'L' + AI + ';'))
            + ref(0xb6, m(AI, 'incrementAndGet', '()I')) + B(0x57, 0xb1))

tasks = [
    ('Fut57$Handler', [('latch', 'L' + CDL + ';'), ('msg', S)],
     [('<init>', '(L' + CDL + ';)V', handler_init, 2, 2),
      ('uncaughtException', '(L' + THR + ';Ljava/lang/Throwable;)V',
       handler_ue, 2, 3)], (UEH,)),
    ('Fut57$ThrowRun', [('m', S)],
     [('<init>', '(' + S + ')V', throw_init, 2, 2),
      ('run', '()V', throw_run, 3, 1)], ('java/lang/Runnable',)),
    ('Fut57$BlockCall', [('latch', 'L' + CDL + ';'), ('started', 'L' + CDL + ';'),
                         ('ai', 'L' + AI + ';')],
     [('<init>', '(L' + CDL + ';L' + CDL + ';L' + AI + ';)V', block_init, 2, 4),
      ('call', '()Ljava/lang/Object;', block_call, 1, 1)],
     ('java/util/concurrent/Callable',)),
    ('Fut57$CountRun', [('ai', 'L' + AI + ';')],
     [('<init>', '(L' + AI + ';)V', count_init, 2, 2),
      ('run', '()V', count_run, 1, 1)], ('java/lang/Runnable',)),
]
for name, fields, methods, ifaces in tasks:
    data = build(name, fields, methods, interfaces=ifaces)
    open('proof57/classes/' + name + '.class', 'wb').write(data)
    print(name, len(data))

# check(String)String. locals: 0 input, 1 out, 2 h, 3 pool, 4 ai,
# 5 one, 6 latch, 7 bf, 8 q1, 9 q2, 10 list, 11 h2, 12 exc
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
    def inv(op, cls, name, desc, count=None):
        code.extend(ref(op, (im if op == 0xb9 else m)(cls, name, desc)))
        if op == 0xb9: emit(count, 0)
    def aload(i): emit(0x2a + i) if i <= 3 else emit(0x19, i)
    def astore(i): emit(0x4b + i) if i <= 3 else emit(0x3a, i)
    def app(desc, expr):
        aload(1); expr(); inv(0xb6, SB, 'append', '(' + desc + ')L' + SB + ';'); emit(0x57)
    def sep(v=','): app(S, lambda: ldc_str(v))
    def new_latch(store):
        code.extend(ref(0xbb, c(CDL))); emit(0x59); iconst(1)
        inv(0xb7, CDL, '<init>', '(I)V'); astore(store)
    def new_handler(latch_local, store):
        code.extend(ref(0xbb, c('Fut57$Handler'))); emit(0x59); aload(latch_local)
        inv(0xb7, 'Fut57$Handler', '<init>', '(L' + CDL + ';)V'); astore(store)
    def set_default(local):
        if local is None: emit(0x01)
        else: aload(local)
        inv(0xb8, THR, 'setDefaultUncaughtExceptionHandler', '(L' + UEH + ';)V')
    def await_term(pool):
        def e():
            aload(pool); emit(0x0a)  # lconst_1
            code.extend(ref(0xb2, f(TU, 'SECONDS', 'L' + TU + ';')))
            inv(0xb9, ES, 'awaitTermination',
                '(JLjava/util/concurrent/TimeUnit;)Z', 4)
        return e

    code.extend(ref(0xbb, c(SB))); emit(0x59)
    inv(0xb7, SB, '<init>', '()V'); astore(1)

    # handler + execute() throw
    new_latch(6); new_handler(6, 2); set_default(2)
    inv(0xb8, EXS, 'newSingleThreadExecutor', '()L' + ES + ';'); astore(3)
    aload(3)
    code.extend(ref(0xbb, c('Fut57$ThrowRun'))); emit(0x59); ldc_str('exec57')
    inv(0xb7, 'Fut57$ThrowRun', '<init>', '(' + S + ')V')
    inv(0xb9, ES, 'execute', '(Ljava/lang/Runnable;)V', 2)
    aload(6); inv(0xb6, CDL, 'await', '()V')
    app(S, lambda: (aload(2), code.extend(ref(0xb4, f('Fut57$Handler', 'msg', S)))))
    sep(';')
    aload(3); inv(0xb9, ES, 'shutdown', '()V', 1)
    app('Z', await_term(3)); sep(';')

    # shutdownNow drains queued tasks
    code.extend(ref(0xbb, c(AI))); emit(0x59); iconst(0)
    inv(0xb7, AI, '<init>', '(I)V'); astore(4)
    inv(0xb8, EXS, 'newSingleThreadExecutor', '()L' + ES + ';'); astore(5)
    new_latch(6); new_latch(13)
    aload(5)
    code.extend(ref(0xbb, c('Fut57$BlockCall'))); emit(0x59)
    aload(6); aload(13); aload(4)
    inv(0xb7, 'Fut57$BlockCall', '<init>',
        '(L' + CDL + ';L' + CDL + ';L' + AI + ';)V')
    inv(0xb9, ES, 'submit', '(Ljava/util/concurrent/Callable;)L' + FUT + ';', 2)
    astore(7)
    aload(13); inv(0xb6, CDL, 'await', '()V')
    for store in (8, 9):
        aload(5)
        code.extend(ref(0xbb, c('Fut57$CountRun'))); emit(0x59); aload(4)
        inv(0xb7, 'Fut57$CountRun', '<init>', '(L' + AI + ';)V')
        inv(0xb9, ES, 'submit', '(Ljava/lang/Runnable;)L' + FUT + ';', 2)
        astore(store)
    aload(5); inv(0xb9, ES, 'shutdownNow', '()Ljava/util/List;', 1); astore(10)
    app('I', lambda: (aload(10), inv(0xb9, LIST, 'size', '()I', 1))); sep()
    app('Z', lambda: (aload(8), inv(0xb9, FUT, 'isCancelled', '()Z', 1))); sep()
    start = here()
    aload(8); inv(0xb9, FUT, 'get', '()Ljava/lang/Object;', 1); emit(0x57)
    app(S, lambda: ldc_str('nocancel'))
    end = here(); goto('after')
    handler = here(); astore(12)
    app('Z', lambda: iconst(1))
    label('after')
    EXC.append((start, end, handler, CE))
    sep()
    aload(6); inv(0xb6, CDL, 'countDown', '()V')
    def bf_get():
        aload(7); inv(0xb9, FUT, 'get', '()Ljava/lang/Object;', 1)
        code.extend(ref(0xc0, c('java/lang/Integer')))
        inv(0xb6, 'java/lang/Integer', 'intValue', '()I')
    app('I', bf_get); sep()
    app('I', lambda: (aload(4), inv(0xb6, AI, 'get', '()I'))); sep()
    app('Z', await_term(5)); sep(';')

    # plain thread throw to default handler
    new_latch(6); new_handler(6, 11); set_default(11)
    code.extend(ref(0xbb, c(THR))); emit(0x59)
    code.extend(ref(0xbb, c('Fut57$ThrowRun'))); emit(0x59); ldc_str('thread57')
    inv(0xb7, 'Fut57$ThrowRun', '<init>', '(' + S + ')V')
    inv(0xb7, THR, '<init>', '(Ljava/lang/Runnable;)V')
    inv(0xb6, THR, 'start', '()V')
    aload(6); inv(0xb6, CDL, 'await', '()V')
    app(S, lambda: (aload(11), code.extend(ref(0xb4, f('Fut57$Handler', 'msg', S)))))
    sep(';')
    set_default(None)
    def cleared():
        inv(0xb8, THR, 'getDefaultUncaughtExceptionHandler', '()L' + UEH + ';')
        emit(0xc6); patches.append((here(), 'isnull')); emit(0, 0)
        iconst(0); goto('cleared')
        label('isnull'); iconst(1)
        label('cleared')
    app('Z', cleared); sep(';')

    app('I', lambda: (aload(0), inv(0xb6, 'java/lang/String', 'length', '()I')))
    aload(1); inv(0xb6, SB, 'toString', '()' + S); emit(0xb0)
    for pos, name in patches:
        off = labels[name] - (pos - 1)
        code[pos:pos + 2] = struct.pack('>h', off)
    return bytes(code)

main = build('Fut57', [], [('check', '(' + S + ')' + S, check_code, 4, 14,
                            lambda m, f, c, s: EXC)])
open('proof57/classes/Fut57.class', 'wb').write(main)
print('Fut57', len(main), 'handlers', len(EXC))
