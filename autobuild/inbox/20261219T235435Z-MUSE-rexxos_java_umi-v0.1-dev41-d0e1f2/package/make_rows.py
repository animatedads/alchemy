import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
def compute(m,f,c,s):
    code=bytearray()
    code+=bytes([0x2a])+ref(0xb6,m('java/lang/String','length','()I'))+bytes([0x10,11])
    pos=len(code); code+=bytes([0xa0,0,0])  # if_icmpne bad
    code+=B(0x13)+struct.pack('>H',s('25 1037'))+bytes([0xb0])
    bad=len(code); off=bad-pos; code[pos+1]=(off>>8)&255; code[pos+2]=off&255
    code+=B(0x13)+struct.pack('>H',s('bad'))+bytes([0xb0])
    return bytes(code)
main=build('Rows',[],[('compute','(Ljava/lang/String;)Ljava/lang/String;',compute,2,1)])
open('Rows.class','wb').write(main); print(len(main))
