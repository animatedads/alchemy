import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
BI='java/math/BigInteger'; BB='java/nio/ByteBuffer'
def go(m,f,c,s):
    code=B(0x03,0x3c)
    def add(): return B(0x60,0x3c)
    def loadr(): return B(0x1b)
    code+=loadr()+B(0xbb)+struct.pack('>H',c(BI))+B(0x59,0x12,s('123456789123456789'))
    code+=ref(0xb7,m(BI,'<init>','(Ljava/lang/String;)V'))
    code+=B(0x09)+ref(0xb8,m(BI,'valueOf','(J)L'+BI+';'))
    code+=ref(0xb6,m(BI,'add','(L'+BI+';)L'+BI+';'))
    code+=ref(0xb6,m(BI,'toString','()Ljava/lang/String;'))+ref(0xb6,m('java/lang/String','length','()I'))+add()
    code+=loadr()+B(0x05)+ref(0xb8,m(BI,'valueOf','(J)L'+BI+';'))+B(0x10,64)
    code+=ref(0xb6,m(BI,'pow','(I)L'+BI+';'))+ref(0xb6,m(BI,'toString','()Ljava/lang/String;'))
    code+=ref(0xb6,m('java/lang/String','length','()I'))+add()
    code+=loadr()+B(0x10,100)+ref(0xb8,m(BI,'valueOf','(J)L'+BI+';'))
    code+=B(0x10,7)+ref(0xb8,m(BI,'valueOf','(J)L'+BI+';'))
    code+=ref(0xb6,m(BI,'divide','(L'+BI+';)L'+BI+';'))+ref(0xb6,m(BI,'intValue','()I'))+add()
    code+=loadr()+B(0x10,100)+ref(0xb8,m(BI,'valueOf','(J)L'+BI+';'))
    code+=B(0x10,7)+ref(0xb8,m(BI,'valueOf','(J)L'+BI+';'))
    code+=ref(0xb6,m(BI,'mod','(L'+BI+';)L'+BI+';'))+ref(0xb6,m(BI,'intValue','()I'))+add()
    # ByteBuffer
    code+=B(0x10,16)+ref(0xb8,m(BB,'allocate','(I)L'+BB+';'))+B(0x4d)
    code+=B(0x2c)+B(0x11)+struct.pack('>h',0x0102)+B(0x11)+struct.pack('>h',0x0304)
    # need int 0x01020304: sipush then shift/or simpler: bipush1<<24 etc
    code=code[:-6]
    code+=B(0x04,0x10,24,0x78,0x05,0x10,16,0x78,0x80,0x06,0x08,0x78,0x80,0x07,0x80)
    code+=ref(0xb6,m(BB,'putInt','(I)L'+BB+';'))+B(0x57)
    code+=B(0x2c)+ref(0xb6,m(BB,'flip','()Ljava/nio/Buffer;'))+B(0x57)
    code+=loadr()+B(0x2c)+ref(0xb6,m(BB,'getInt','()I'))+B(0x10,24,0x7c)+add()
    code+=loadr()+B(0xac)
    return code
main=build('Dev27Main',[],[('go','()I',go,4,3)])
open('Dev27Main.class','wb').write(main); print(len(main),18+20+14+2+1)
