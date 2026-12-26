import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
def init(m,f,c,s): return B(0x2a)+ref(0xb7,m('java/lang/Object','<init>','()V'))+B(0xb1)
def trun(m,f,c,s): return B(0x10,33)+ref(0xb3,f('TT','value','I'))+B(0xb1)
tt=build('TT',[('value','I')],[('<init>','()V',init,1,1),('run','()V',trun,1,1)],supername='java/util/TimerTask')
open('TT.class','wb').write(tt); print('TT',len(tt))
def go(m,f,c,s):
    code=b''
    # int[] a={5,2,9,1}; Arrays.sort(a); result=binarySearch(a,9)+a[0]*10+a[3]
    code+=B(0x07,0xbc,0x0a,0x3b) # newarray int, astore_0? locals:0 arg, use 1: astore_1=4c
    code=code[:-1]+B(0x4c)
    for i,v in enumerate([5,2,9,1]):
        code+=B(0x2b)+B(0x03+i)+B(0x10,v)+B(0x4f)
    code+=B(0x2b)+ref(0xb8,m('java/util/Arrays','sort','([I)V'))
    code+=B(0x2b,0x10,9)+ref(0xb8,m('java/util/Arrays','binarySearch','([II)I'))+B(0x3d) # istore_2? 3d=istore_2 yes result local2
    code+=B(0x1c,0x2b,0x03,0x2e,0x10,10,0x68,0x60,0x2b,0x06,0x2e,0x60,0x3d)
    # StringBuilder sb=new StringBuilder("abcd"); sb.insert(1,"XY"); sb.delete(0,1); sb.reverse(); result+=sb.length()+sb.charAt(0)
    code+=B(0xbb)+struct.pack('>H',c('java/lang/StringBuilder'))+B(0x59,0x12,s('abcd'))
    code+=ref(0xb7,m('java/lang/StringBuilder','<init>','(Ljava/lang/String;)V'))+B(0x4d) # astore_2? conflict result int local2; use astore_3=4e
    code=code[:-1]+B(0x4e)
    code+=B(0x2d,0x04,0x12,s('XY'))+ref(0xb6,m('java/lang/StringBuilder','insert','(ILjava/lang/String;)Ljava/lang/StringBuilder;'))+B(0x57)
    code+=B(0x2d,0x03,0x04)+ref(0xb6,m('java/lang/StringBuilder','delete','(II)Ljava/lang/StringBuilder;'))+B(0x57)
    code+=B(0x2d)+ref(0xb6,m('java/lang/StringBuilder','reverse','()Ljava/lang/StringBuilder;'))+B(0x57)
    code+=B(0x1c,0x2d)+ref(0xb6,m('java/lang/StringBuilder','length','()I'))+B(0x60)
    code+=B(0x2d,0x03)+ref(0xb6,m('java/lang/StringBuilder','charAt','(I)C'))+B(0x60,0x3d)
    # LinkedBlockingQueue q; q.put(7); result+=q.take()
    code+=B(0xbb)+struct.pack('>H',c('java/util/concurrent/LinkedBlockingQueue'))+B(0x59)
    code+=ref(0xb7,m('java/util/concurrent/LinkedBlockingQueue','<init>','()V'))+B(0x3a,0x04)
    code+=B(0x19,0x04,0x10,7)+ref(0xb6,m('java/util/concurrent/LinkedBlockingQueue','put','(Ljava/lang/Object;)V'))
    code+=B(0x1c,0x19,0x04)+ref(0xb6,m('java/util/concurrent/LinkedBlockingQueue','take','()Ljava/lang/Object;'))+B(0x60,0x3d)
    # Timer t; t.schedule(new TT(),0); yield x3; result+=TT.value
    code+=B(0xbb)+struct.pack('>H',c('java/util/Timer'))+B(0x59)
    code+=ref(0xb7,m('java/util/Timer','<init>','()V'))+B(0x3a,0x05)
    code+=B(0x19,0x05)+B(0xbb)+struct.pack('>H',c('TT'))+B(0x59)
    code+=ref(0xb7,m('TT','<init>','()V'))+B(0x09)
    code+=ref(0xb6,m('java/util/Timer','schedule','(Ljava/util/TimerTask;J)V'))
    code+=ref(0xb8,m('java/lang/Thread','yield','()V'))
    code+=ref(0xb8,m('java/lang/Thread','yield','()V'))
    code+=B(0x1c)+ref(0xb2,f('TT','value','I'))+B(0x60,0xac)
    return code
main=build('Dev21Main',[],[('go','()I',go,4,6)])
open('Dev21Main.class','wb').write(main); print('Dev21Main',len(main))
