import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
def go(m,f,c,s):
    code=B(0x03,0x3c)
    def add(): return B(0x60,0x3c)
    def loadr(): return B(0x1b)
    # Integer.valueOf(40).intValue()+2
    code+=loadr()+B(0x10,40)+ref(0xb8,m('java/lang/Integer','valueOf','(I)Ljava/lang/Integer;'))+B(0x4d)
    code+=B(0x2c)+ref(0xb6,m('java/lang/Integer','intValue','()I'))+B(0x05,0x60)+add()
    # ArrayList add Integer.valueOf(5); get(0) cast Integer intValue
    code+=B(0xbb)+struct.pack('>H',c('java/util/ArrayList'))+B(0x59)+ref(0xb7,m('java/util/ArrayList','<init>','()V'))+B(0x4e)
    code+=B(0x2d,0x10,5)+ref(0xb8,m('java/lang/Integer','valueOf','(I)Ljava/lang/Integer;'))
    code+=ref(0xb6,m('java/util/ArrayList','add','(Ljava/lang/Object;)Z'))+B(0x57)
    code+=loadr()+B(0x2d,0x03)+ref(0xb6,m('java/util/ArrayList','get','(I)Ljava/lang/Object;'))
    code+=B(0xc0)+struct.pack('>H',c('java/lang/Integer'))+ref(0xb6,m('java/lang/Integer','intValue','()I'))+add()
    # Field reflection static counter
    code+=B(0x12,s('Dev26Main'))+ref(0xb8,m('java/lang/Class','forName','(Ljava/lang/String;)Ljava/lang/Class;'))
    code+=B(0x12,s('counter'))+B(0x01)+ref(0xb6,m('java/lang/Class','getField','(Ljava/lang/String;[Ljava/lang/Class;)Ljava/lang/reflect/Field;'))+B(0x3a,0x04)
    code+=B(0x19,0x04,0x01,0x10,7)+ref(0xb6,m('java/lang/reflect/Field','setInt','(Ljava/lang/Object;I)V'))
    code+=loadr()+B(0x19,0x04,0x01)+ref(0xb6,m('java/lang/reflect/Field','getInt','(Ljava/lang/Object;)I'))+add()
    # exception message length
    code+=loadr()+B(0xbb)+struct.pack('>H',c('java/lang/RuntimeException'))+B(0x59,0x12,s('boom!'))
    code+=ref(0xb7,m('java/lang/RuntimeException','<init>','(Ljava/lang/String;)V'))
    code+=ref(0xb6,m('java/lang/RuntimeException','getMessage','()Ljava/lang/String;'))
    code+=ref(0xb6,m('java/lang/String','length','()I'))+add()
    code+=loadr()+B(0xac)
    return code
main=build('Dev26Main',[('counter','I')],[('go','()I',go,4,5)])
open('Dev26Main.class','wb').write(main); print(len(main),42+5+7+5)
