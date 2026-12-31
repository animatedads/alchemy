import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
def square(m,f,c,s): return B(0x10,49,0xac)
def go(m,f,c,s):
    code=b''
    # list = new ArrayList; for i in 0..999 list.add(i)
    code+=B(0xbb)+struct.pack('>H',c('java/util/ArrayList'))+B(0x59)
    code+=ref(0xb7,m('java/util/ArrayList','<init>','()V'))+B(0x3b)
    code+=B(0x03,0x3c)  # i=0 local2
    loop=len(code)
    code+=B(0x2b,0x1c)+ref(0xb6,m('java/util/ArrayList','add','(Ljava/lang/Object;)Z'))+B(0x57)
    code+=B(0x84,0x02,0x01)  # iinc 2,1
    code+=B(0x1c)+B(0x11,0x03,0xe8)
    code+=B(0xa1)+struct.pack('>h',loop-len(code))
    # result = size + get(999) + remove(0) ... remove returns 0; then size again
    code+=B(0x2b)+ref(0xb6,m('java/util/ArrayList','size','()I'))+B(0x3e)
    code+=B(0x1d,0x2b)+B(0x11,0x03,0xe7)+ref(0xb6,m('java/util/ArrayList','get','(I)Ljava/lang/Object;'))+B(0x60,0x3e)
    code+=B(0x2b,0x03)+ref(0xb6,m('java/util/ArrayList','remove','(I)Ljava/lang/Object;'))+B(0x57)
    code+=B(0x1d,0x2b)+ref(0xb6,m('java/util/ArrayList','size','()I'))+B(0x60,0x3e)
    # map put k=1, put k=2 (replace), get k, containsKey, remove k, size
    code+=B(0xbb)+struct.pack('>H',c('java/util/HashMap'))+B(0x59)
    code+=ref(0xb7,m('java/util/HashMap','<init>','()V'))+B(0x36,0x04)
    code+=B(0x19,0x04,0x12,s('k'),0x04)+ref(0xb6,m('java/util/HashMap','put','(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;'))+B(0x57)
    code+=B(0x19,0x04,0x12,s('k'),0x05)+ref(0xb6,m('java/util/HashMap','put','(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;'))+B(0x57)
    code+=B(0x1d,0x19,0x04,0x12,s('k'))+ref(0xb6,m('java/util/HashMap','get','(Ljava/lang/Object;)Ljava/lang/Object;'))+B(0x60,0x3e)
    code+=B(0x1d,0x19,0x04)+ref(0xb6,m('java/util/HashMap','size','()I'))+B(0x60,0x3e)
    code+=B(0x12,s('CollTest'))+ref(0xb8,m('java/lang/Class','forName','(Ljava/lang/String;)Ljava/lang/Class;'))
    code+=B(0x12,s('square'),0x01)+ref(0xb6,m('java/lang/Class','getMethod','(Ljava/lang/String;[Ljava/lang/Class;)Ljava/lang/reflect/Method;'))
    code+=B(0x01,0x01)+ref(0xb6,m('java/lang/reflect/Method','invoke','(Ljava/lang/Object;[Ljava/lang/Object;)Ljava/lang/Object;'))
    code+=B(0x1d,0x5f,0x60,0xac)
    return code
cls=build('CollTest',[],[('square','()I',square,1,1),('go','()I',go,4,4)])
open('CollTest.class','wb').write(cls); print('CollTest',len(cls))
