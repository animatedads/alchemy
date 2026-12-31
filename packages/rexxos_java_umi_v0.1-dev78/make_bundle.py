import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
helper=build('Helper',[('calls','I')],[
 ('twice','(I)I',lambda m,f,c,s: B(0x1a,0x05,0x68,0xac),2,1),
 ('bump','()I',lambda m,f,c,s: ref(0xb2,f('Helper','calls','I'))+B(0x04,0x60,0x59)+ref(0xb3,f('Helper','calls','I'))+B(0xac),2,0),
])
# Main.compute(n): switch(n){case0:return Helper.twice(n)+100;case1:return 200;default:return Helper.bump()+n;}
def compute(m,f,c,s):
    # tableswitch at pc1: pad to 4 -> pc4 default,lo,hi,offsets...
    # layout: 0 iload_0, 1 aa, 2-3 pad, 4 def,8 lo=0,12 hi=1,16 off0,20 off1, 24 case0, ...
    case0=B(0x1a)+ref(0xb8,m('Helper','twice','(I)I'))+B(0x10,100,0x60,0xac)
    case1=B(0x11,0x00,0xc8,0xac)
    default=ref(0xb8,m('Helper','bump','()I'))+B(0x1a,0x60,0xac)
    off0=24-1; off1=24+len(case0)-1; offd=24+len(case0)+len(case1)-1
    hdr=B(0x1a,0xaa,0,0)+struct.pack('>iii',offd,0,1)+struct.pack('>ii',off0,off1)
    return hdr+case0+case1+default
main=build('Main',[],[('compute','(I)I',compute,2,1)])
open('Helper.class','wb').write(helper); open('Main.class','wb').write(main)
print('Helper',len(helper),'Main',len(main))
