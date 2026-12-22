import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
def init(m,f,c,s):
    return B(0x2a)+ref(0xb7,m('java/lang/Object','<init>','()V'))+B(0xb1)
def run(m,f,c,s):
    # locals 0=this 1=i; for i<1000 { synchronized(lock){counter++} Thread.yield(); }
    body=(ref(0xb2,f('JWorker','lock','Ljava/lang/Object;'))+B(0x59,0xc2)
      +ref(0xb2,f('JWorker','counter','I'))+B(0x04,0x60)+ref(0xb3,f('JWorker','counter','I'))
      +B(0xc3)+ref(0xb8,m('java/lang/Thread','yield','()V')))
    end=9+len(body)+3+3
    return (B(0x03,0x3c,0x1b)+B(0x11,0x03,0xe8)+B(0xa2)+struct.pack('>h',end-6)+body
      +B(0x84,0x01,0x01,0xa7)+struct.pack('>h',2-(9+len(body)+3))+B(0xb1))
worker=build('JWorker',[('counter','I'),('lock','Ljava/lang/Object;')],[
 ('<init>','()V',init,1,1),('run','()V',run,2,2)],interfaces=('java/lang/Runnable',))
open('JWorker.class','wb').write(worker); print('JWorker',len(worker))
def main(m,f,c,s):
    # lock=new Object; t1=new Thread(new JWorker); t2=...; start both; join both; return counter
    return (B(0xbb)+struct.pack('>H',c('java/lang/Object'))+B(0x59)
      +ref(0xb7,m('java/lang/Object','<init>','()V'))
      +ref(0xb3,f('JWorker','lock','Ljava/lang/Object;'))
      +B(0xbb)+struct.pack('>H',c('java/lang/Thread'))+B(0x59)
      +B(0xbb)+struct.pack('>H',c('JWorker'))+B(0x59)
      +ref(0xb7,m('JWorker','<init>','()V'))
      +ref(0xb7,m('java/lang/Thread','<init>','(Ljava/lang/Runnable;)V'))+B(0x3b)
      +B(0xbb)+struct.pack('>H',c('java/lang/Thread'))+B(0x59)
      +B(0xbb)+struct.pack('>H',c('JWorker'))+B(0x59)
      +ref(0xb7,m('JWorker','<init>','()V'))
      +ref(0xb7,m('java/lang/Thread','<init>','(Ljava/lang/Runnable;)V'))+B(0x3c)
      +B(0x1a)+ref(0xb6,m('java/lang/Thread','start','()V'))
      +B(0x1b)+ref(0xb6,m('java/lang/Thread','start','()V'))
      +B(0x1a)+ref(0xb6,m('java/lang/Thread','join','()V'))
      +B(0x1b)+ref(0xb6,m('java/lang/Thread','join','()V'))
      +ref(0xb2,f('JWorker','counter','I'))+B(0xac))
maincls=build('JMain',[],[('go','()I',main,3,3)])
open('JMain.class','wb').write(maincls); print('JMain',len(maincls))
