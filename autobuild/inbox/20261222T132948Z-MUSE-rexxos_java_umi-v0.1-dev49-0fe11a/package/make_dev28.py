import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
BD='java/math/BigDecimal'
def newbd(m,f,c,s,val):
    return B(0xbb)+struct.pack('>H',c(BD))+B(0x59,0x12,s(val))+ref(0xb7,m(BD,'<init>','(Ljava/lang/String;)V'))
def go(m,f,c,s):
    code=B(0x03,0x3c)
    def add(): return B(0x60,0x3c)
    def loadr(): return B(0x1b)
    code+=loadr()+newbd(m,f,c,s,'1.20')+newbd(m,f,c,s,'3.4')
    code+=ref(0xb6,m(BD,'add','(L'+BD+';)L'+BD+';'))+B(0x4d)
    code+=B(0x2c)+ref(0xb6,m(BD,'toString','()Ljava/lang/String;'))+ref(0xb6,m('java/lang/String','length','()I'))+add()
    code+=loadr()+B(0x2c)+ref(0xb6,m(BD,'scale','()I'))+add()
    code+=loadr()+newbd(m,f,c,s,'2.50')+newbd(m,f,c,s,'4')
    code+=ref(0xb6,m(BD,'multiply','(L'+BD+';)L'+BD+';'))
    code+=ref(0xb6,m(BD,'toString','()Ljava/lang/String;'))+ref(0xb6,m('java/lang/String','length','()I'))+add()
    code+=loadr()+newbd(m,f,c,s,'1')+newbd(m,f,c,s,'3')+B(0x07,0x06)
    code+=ref(0xb6,m(BD,'divide','(L'+BD+';II)L'+BD+';'))
    code+=ref(0xb6,m(BD,'toString','()Ljava/lang/String;'))+ref(0xb6,m('java/lang/String','length','()I'))+add()
    code+=loadr()+newbd(m,f,c,s,'2.5')+newbd(m,f,c,s,'2.50')
    code+=ref(0xb6,m(BD,'compareTo','(L'+BD+';)I'))+B(0x04,0x60)+add()
    code+=loadr()+B(0xac)
    return code
main=build('Dev28Main',[],[('go','()I',go,4,3)])
open('Dev28Main.class','wb').write(main); print(len(main),4+2+5+6+1)
