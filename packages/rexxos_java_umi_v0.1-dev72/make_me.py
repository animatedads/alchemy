import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
def go(m,f,c,s):
    # Random(42).nextInt(1000) -> local1
    code=(B(0xbb)+struct.pack('>H',c('java/util/Random'))+B(0x59,0x10,42)
      +ref(0xb7,m('java/util/Random','<init>','(J)V'))+B(0x3b)
      +B(0x1a)+B(0x11,0x03,0xe8)+ref(0xb6,m('java/util/Random','nextInt','(I)I'))+B(0x3c)
      # Vector add 10,20,30 sum elementAt
      +B(0xbb)+struct.pack('>H',c('java/util/Vector'))+B(0x59)
      +ref(0xb7,m('java/util/Vector','<init>','()V'))+B(0x3d)
      +B(0x1c,0x10,10)+ref(0xb6,m('java/util/Vector','addElement','(Ljava/lang/Object;)V'))
      +B(0x1c,0x10,20)+ref(0xb6,m('java/util/Vector','addElement','(Ljava/lang/Object;)V'))
      +B(0x1c,0x10,30)+ref(0xb6,m('java/util/Vector','addElement','(Ljava/lang/Object;)V'))
      +B(0x1b,0x1c,0x04)+ref(0xb6,m('java/util/Vector','elementAt','(I)Ljava/lang/Object;'))+B(0x60,0x3c)
      # Hashtable put "k" -> 7 ; get
      +B(0xbb)+struct.pack('>H',c('java/util/Hashtable'))+B(0x59)
      +ref(0xb7,m('java/util/Hashtable','<init>','()V'))+B(0x3e)
      +B(0x1d,0x12,s('k'),0x10,7)+ref(0xb6,m('java/util/Hashtable','put','(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;'))+B(0x57)
      +B(0x1b,0x1d,0x12,s('k'))+ref(0xb6,m('java/util/Hashtable','get','(Ljava/lang/Object;)Ljava/lang/Object;'))+B(0x60,0x3c)
      # ByteArrayOutputStream + DataOutputStream writeInt 12345, read back
      +B(0xbb)+struct.pack('>H',c('java/io/ByteArrayOutputStream'))+B(0x59)
      +ref(0xb7,m('java/io/ByteArrayOutputStream','<init>','()V'))+B(0x3a,0x04)
      +B(0xbb)+struct.pack('>H',c('java/io/DataOutputStream'))+B(0x59,0x19,0x04)
      +ref(0xb7,m('java/io/DataOutputStream','<init>','(Ljava/io/OutputStream;)V'))+B(0x3a,0x05)
      +B(0x19,0x05)+B(0x11,0x30,0x39)+ref(0xb6,m('java/io/DataOutputStream','writeInt','(I)V'))
      +B(0x19,0x04)+ref(0xb6,m('java/io/ByteArrayOutputStream','toByteArray','()[B'))+B(0x3a,0x06)
      +B(0xbb)+struct.pack('>H',c('java/io/ByteArrayInputStream'))+B(0x59,0x19,0x06)
      +ref(0xb7,m('java/io/ByteArrayInputStream','<init>','([B)V'))+B(0x3a,0x07)
      +B(0xbb)+struct.pack('>H',c('java/io/DataInputStream'))+B(0x59,0x19,0x07)
      +ref(0xb7,m('java/io/DataInputStream','<init>','(Ljava/io/InputStream;)V'))+B(0x3a,0x08)
      +B(0x1b,0x19,0x08)+ref(0xb6,m('java/io/DataInputStream','readInt','()I'))+B(0x60,0x3c)
      # System.getProperty("microedition.configuration").length()
      +B(0x1b,0x12,s('microedition.configuration'))
      +ref(0xb8,m('java/lang/System','getProperty','(Ljava/lang/String;)Ljava/lang/String;'))
      +ref(0xb6,m('java/lang/String','length','()I'))+B(0x60)
      +B(0xac))
    return code
cls=build('MeTest',[],[('go','()I',go,9,4)])
open('MeTest.class','wb').write(cls); print('MeTest',len(cls))
