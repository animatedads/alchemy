import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
shape=build('Shape',[],[('area','()I',lambda m,f,c,s: B(0x03,0xac),1,1)])
# Circle r field; area()I = (int)(3.14f*r*r) via float ops
def area(m,f,c,s):
    return (B(0x2a)+ref(0xb4,f('Circle','r','I'))+B(0x86,0x59,0x6a)
      +B(0x12,0))  # placeholder replaced below
# need ldc float 3.14: use sipush/i2f trick instead: 314/100 float division
def area2(m,f,c,s):
    return (B(0x11,0x01,0x3a,0x86,0x10,100,0x86,0x6e)      # 3.14f
      +B(0x2a)+ref(0xb4,f('Circle','r','I'))+B(0x86,0x59,0x6a,0x6a,0x8b,0xac))
circle=build('Circle',[('r','I')],[
 ('<init>','(I)V',lambda m,f,c,s: B(0x2a,0x1b)+ref(0xb5,f('Circle','r','I'))+B(0xb1),2,2),
 ('area','()I',area2,3,1),
],interfaces=('Shape',))
def measure(m,f,c,s,im):
    # Shape sh=new Circle(n); return sh.area() via invokeinterface + (sh instanceof Shape ? 0 : 1000)
    return (ref(0xbb,c('Circle'))+B(0x59,0x1a)+ref(0xb7,m('Circle','<init>','(I)V'))+B(0x4c)
      +B(0x2b)+ref(0xb9,im('Shape','area','()I'))+B(1,0)
      +B(0x2b)+ref(0xc1,c('Shape'))+B(0x9a,0x00,0x06,0x11,0x03,0xe8,0x60,0xac))
geom=build('Geom',[],[('measure','(I)I',measure,2,2)])
for n,d in [('Shape',shape),('Circle',circle),('Geom',geom)]:
    open(n+'.class','wb').write(d); print(n,len(d))
