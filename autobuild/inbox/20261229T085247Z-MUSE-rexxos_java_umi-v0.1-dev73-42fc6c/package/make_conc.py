import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
AI='java/util/concurrent/atomic/AtomicInteger'
AL='java/util/concurrent/atomic/AtomicLong'
CDL='java/util/concurrent/CountDownLatch'
SEM='java/util/concurrent/Semaphore'
EXS='java/util/concurrent/Executors'
ES='java/util/concurrent/ExecutorService'
FUT='java/util/concurrent/Future'
def init_obj(m,f,c,s): return B(0x2a)+ref(0xb7,m('java/lang/Object','<init>','()V'))+B(0xb1)
def task_init(m,f,c,s):
    return (B(0x2a)+ref(0xb7,m('java/lang/Object','<init>','()V'))
      +B(0x2a,0x2b)+ref(0xb5,f('ConcTask','ai','L'+AI+';'))
      +B(0x2a,0x2c)+ref(0xb5,f('ConcTask','latch','L'+CDL+';'))+B(0xb1))
def task_run(m,f,c,s):
    code=B(0x03,0x3c)                      # i=0 (local1)
    loop=len(code)
    code+=B(0x1b)+B(0x11)+struct.pack('>h',1000)+B(0xa2)  # if_icmpge end
    patch=len(code); code+=B(0,0)
    code+=B(0x2a)+ref(0xb4,f('ConcTask','ai','L'+AI+';'))
    code+=ref(0xb6,m(AI,'incrementAndGet','()I'))+B(0x57)
    code+=B(0x84,0x01,0x01)               # i++
    code+=B(0xa7)+struct.pack('>h',loop-len(code))
    end=len(code)
    code=code[:patch]+struct.pack('>h',end-(patch-1))+code[patch+2:]
    code+=B(0x2a)+ref(0xb4,f('ConcTask','latch','L'+CDL+';'))
    code+=ref(0xb6,m(CDL,'countDown','()V'))+B(0xb1)
    return code
task=build('ConcTask',[('ai','L'+AI+';'),('latch','L'+CDL+';')],
 [(' <init>'.strip(),'(L'+AI+';L'+CDL+';)V',task_init,2,3),
  ('run','()V',task_run,3,2)],interfaces=('java/lang/Runnable',))
open('ConcTask.class','wb').write(task); print('ConcTask',len(task))
def call_code(m,f,c,s):
    return B(0x10,42)+ref(0xb8,m('java/lang/Integer','valueOf','(I)Ljava/lang/Integer;'))+B(0xb0)
call=build('ConcCall',[],
 [(' <init>'.strip(),'()V',init_obj,1,1),
  ('call','()Ljava/lang/Object;',call_code,1,1)],
 interfaces=('java/util/concurrent/Callable',))
open('ConcCall.class','wb').write(call); print('ConcCall',len(call))
def go(m,f,c,s,im,x):
    # locals: 0 ai, 1 latch, 2 pool, 3 future, 4 sem, 5 futval, 6 semscore, 7 longscore
    code=(ref(0xbb,c(AI))+B(0x59,0x03)+ref(0xb7,m(AI,'<init>','(I)V'))+B(0x4b)
      +ref(0xbb,c(CDL))+B(0x59,0x05)+ref(0xb7,m(CDL,'<init>','(I)V'))+B(0x4c)
      +B(0x05)+ref(0xb8,m(EXS,'newFixedThreadPool','(I)L'+ES+';'))+B(0x4d)
      # submit two tasks
      +B(0x2c)+ref(0xbb,c('ConcTask'))+B(0x59,0x2a,0x2b)
      +ref(0xb7,m('ConcTask','<init>','(L'+AI+';L'+CDL+';)V'))
      +ref(0xb9,im(ES,'submit','(Ljava/lang/Runnable;)L'+FUT+';'))+B(0x02,0x00)+B(0x57)
      +B(0x2c)+ref(0xbb,c('ConcTask'))+B(0x59,0x2a,0x2b)
      +ref(0xb7,m('ConcTask','<init>','(L'+AI+';L'+CDL+';)V'))
      +ref(0xb9,im(ES,'submit','(Ljava/lang/Runnable;)L'+FUT+';'))+B(0x02,0x00)+B(0x57)
      # submit callable
      +B(0x2c)+ref(0xbb,c('ConcCall'))+B(0x59)
      +ref(0xb7,m('ConcCall','<init>','()V'))
      +ref(0xb9,im(ES,'submit','(Ljava/util/concurrent/Callable;)L'+FUT+';'))+B(0x02,0x00)+B(0x4e)
      # latch.await(); futval=((Integer)future.get()).intValue()
      +B(0x2b)+ref(0xb6,m(CDL,'await','()V'))
      +B(0x2d)+ref(0xb9,im(FUT,'get','()Ljava/lang/Object;'))+B(0x01,0x00)
      +ref(0xc0,c('java/lang/Integer'))
      +ref(0xb6,m('java/lang/Integer','intValue','()I'))+B(0x36,0x05)
      # pool.shutdown(); pool.awaitTermination(1,null)
      +B(0x2c)+ref(0xb9,im(ES,'shutdown','()V'))+B(0x01,0x00)
      +B(0x2c,0x0a,0x01)+ref(0xb9,im(ES,'awaitTermination','(JLjava/util/concurrent/TimeUnit;)Z'))+B(0x03,0x00)+B(0x57)
      # semaphore: acquire, tryAcquire=0, release, tryAcquire=1 -> semscore 1
      +ref(0xbb,c(SEM))+B(0x59,0x04)+ref(0xb7,m(SEM,'<init>','(I)V'))+B(0x3a,0x04)
      +B(0x19,0x04)+ref(0xb6,m(SEM,'acquire','()V'))
      +B(0x19,0x04)+ref(0xb6,m(SEM,'tryAcquire','()Z'))+B(0x36,0x06)
      +B(0x19,0x04)+ref(0xb6,m(SEM,'release','()V'))
      +B(0x19,0x04)+ref(0xb6,m(SEM,'tryAcquire','()Z'))+B(0x15,0x06,0x60,0x36,0x06)
      # long constants: (5000000001L-5000000000L)=1 -> longscore
      +ref(0x14,x['long'](5000000001))+ref(0x14,x['long'](5000000000))
      +B(0x65,0x88,0x36,0x07)
      # AtomicLong(5000000000).addAndGet(1)==5000000001 -> longscore++
      +ref(0xbb,c(AL))+B(0x59)+ref(0x14,x['long'](5000000000))
      +ref(0xb7,m(AL,'<init>','(J)V'))
      +B(0x0a)+ref(0xb6,m(AL,'addAndGet','(J)J'))
      +ref(0x14,x['long'](5000000001))+B(0x94,0x9a))
    patch=len(code); code+=B(0,0)
    code+=B(0x84,0x07,0x01)
    end=len(code)
    code=code[:patch]+struct.pack('>h',end-(patch-1))+code[patch+2:]
    code+=(B(0x2a)+ref(0xb6,m(AI,'get','()I'))
      +B(0x15,0x05,0x60,0x15,0x06,0x60,0x15,0x07,0x60,0xac))
    return code
main=build('ConcMain',[],[('go','()I',go,4,8)])
open('ConcMain.class','wb').write(main); print('ConcMain',len(main))
