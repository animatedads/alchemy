import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
def init(m,f,c,s): return B(0x2a)+ref(0xb7,m('java/lang/Object','<init>','()V'))+B(0xb1)
def run(m,f,c,s):
    # synchronized(lock){ while(count==0) lock.wait(); result=count; }
    code=ref(0xb2,f('PC','lock','Ljava/lang/Object;'))+B(0x59,0xc2)
    loop=len(code)
    code+=ref(0xb2,f('PC','count','I'))+B(0x9a)  # ifne -> done
    ifne_pos=len(code); code+=B(0,0)
    code+=ref(0xb2,f('PC','lock','Ljava/lang/Object;'))
    code+=ref(0xb6,m('java/lang/Object','wait','()V'))
    code+=B(0xa7)+struct.pack('>h',loop-len(code))
    done=len(code)
    code=code[:ifne_pos]+struct.pack('>h',done-(ifne_pos-1))+code[ifne_pos+2:]
    code+=ref(0xb2,f('PC','count','I'))+ref(0xb3,f('PC','result','I'))
    code+=B(0xc3,0xb1)
    return code
pc=build('PC',[('lock','Ljava/lang/Object;'),('count','I'),('result','I')],
 [(' <init>'.strip(),'()V',init,1,1),('run','()V',run,2,2)],interfaces=('java/lang/Runnable',))
open('PC.class','wb').write(pc); print('PC',len(pc))
def main(m,f,c,s):
    code=(B(0xbb)+struct.pack('>H',c('java/lang/Object'))+B(0x59)
      +ref(0xb7,m('java/lang/Object','<init>','()V'))
      +ref(0xb3,f('PC','lock','Ljava/lang/Object;'))
      +B(0x03)+ref(0xb3,f('PC','count','I'))
      +B(0xbb)+struct.pack('>H',c('java/lang/Thread'))+B(0x59)
      +B(0xbb)+struct.pack('>H',c('PC'))+B(0x59)
      +ref(0xb7,m('PC','<init>','()V'))
      +ref(0xb7,m('java/lang/Thread','<init>','(Ljava/lang/Runnable;)V'))+B(0x3c)
      +B(0x2b)+ref(0xb6,m('java/lang/Thread','start','()V'))
      +ref(0xb8,m('java/lang/Thread','yield','()V'))
      +ref(0xb8,m('java/lang/Thread','yield','()V'))
      # synchronized(lock){count=42; lock.notify();}
      +ref(0xb2,f('PC','lock','Ljava/lang/Object;'))+B(0x59,0xc2)
      +B(0x10,42)+ref(0xb3,f('PC','count','I'))
      +ref(0xb2,f('PC','lock','Ljava/lang/Object;'))
      +ref(0xb6,m('java/lang/Object','notify','()V'))
      +B(0xc3)
      +B(0x2b)+ref(0xb6,m('java/lang/Thread','join','()V'))
      +ref(0xb2,f('PC','result','I'))+B(0xac))
    return code
maincls=build('PCMain',[],[('go','()I',main,3,3)])
open('PCMain.class','wb').write(maincls); print('PCMain',len(maincls))
