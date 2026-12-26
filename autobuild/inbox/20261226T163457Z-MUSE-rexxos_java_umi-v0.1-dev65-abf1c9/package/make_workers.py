import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
def worker(m,f,c,s):
    # locals 0=n 1=i ; for i<n { lock; counter++; unlock; yield; } return counter
    body=(ref(0xb8,m('umi/Thread','lock','()V'))
      +ref(0xb2,f('Workers','counter','I'))+B(0x04,0x60)+ref(0xb3,f('Workers','counter','I'))
      +ref(0xb8,m('umi/Thread','unlock','()V'))
      +ref(0xb8,m('umi/Thread','yield','()V')))
    # 0 iconst0 1 istore1 2 iload1 3 iload0 4 ifge end 7 body 7+len iinc goto2 end getstatic ireturn
    end=7+len(body)+3+3
    return (B(0x03,0x3c,0x1b,0x1a,0xa2)+struct.pack('>h',end-4)+body
      +B(0x84,0x01,0x01,0xa7)+struct.pack('>h',2-(7+len(body)+3))
      +ref(0xb2,f('Workers','counter','I'))+B(0xac))
def run(m,f,c,s):
    return (B(0x12,s('worker'),0x11,0x03,0xe8)+ref(0xb8,m('umi/Thread','start','(Ljava/lang/String;I)I'))+B(0x3b)
      +B(0x12,s('worker'),0x11,0x03,0xe8)+ref(0xb8,m('umi/Thread','start','(Ljava/lang/String;I)I'))+B(0x3c)
      +B(0x1a)+ref(0xb8,m('umi/Thread','join','(I)I'))+B(0x57)
      +B(0x1b)+ref(0xb8,m('umi/Thread','join','(I)I'))+B(0x57)
      +ref(0xb2,f('Workers','counter','I'))+B(0xac))
workers=build('Workers',[('counter','I')],[
 ('worker','(I)I',worker,2,2),
 ('run','(I)I',run,2,2),
])
open('Workers.class','wb').write(workers); print('Workers',len(workers))
