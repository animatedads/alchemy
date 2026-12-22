import struct
cp=[]; boots=[]
def add(e): cp.append(e); return len(cp)
def utf(s): return add((1,s.encode()))
def cls(name): return add((7,utf(name)))
def nat(n,d): return add((12,utf(n),utf(d)))
def mref(c,n,d): return add((10,cls(c),nat(n,d)))
def iref(c,n,d): return add((11,cls(c),nat(n,d)))
def mh(kind,ref): return add((15,kind,ref))
def mtype(d): return add((16,utf(d)))
def string(s): return add((8,utf(s)))
def indy(sam_desc, impl_name, impl_desc, capture_desc):
    # invokedynamic name is SAM method name; descriptor capture -> SAM interface
    sam_name={'(I)Z':'test','(I)I':'applyAsInt','(II)I':'applyAsInt',
              '(Ljava/lang/Object;)Z':'test','(I)V':'accept'}[sam_desc]
    sam_iface={'(I)Z':'Ljava/util/function/IntPredicate;',
               '(I)I':'Ljava/util/function/IntUnaryOperator;',
               '(II)I':'Ljava/util/function/IntBinaryOperator;',
               '(Ljava/lang/Object;)Z':'Ljava/util/function/Predicate;',
               '(I)V':'Ljava/util/function/IntConsumer;'}[sam_desc]
    desc='('+capture_desc+')'+sam_iface
    bsm=mh(6,mref('java/lang/invoke/LambdaMetafactory','metafactory',
      '(Ljava/lang/invoke/MethodHandles$Lookup;Ljava/lang/String;Ljava/lang/invoke/MethodType;Ljava/lang/invoke/MethodType;Ljava/lang/invoke/MethodHandle;Ljava/lang/invoke/MethodType;)Ljava/lang/invoke/CallSite;'))
    boots.append((bsm,[mtype(sam_desc),mh(6,mref('StreamTest',impl_name,impl_desc)),mtype(sam_desc)]))
    return add((18,len(boots)-1,nat(sam_name,desc)))

IS='java/util/stream/IntStream'; ST='java/util/stream/Stream'
def iconst(n):
    if -1<=n<=5: return bytes([0x03+n])
    if -128<=n<=127: return bytes([0x10,n&0xff])
    return bytes([0x11])+struct.pack('>h',n)
def inv(op,ref,count=None):
    b=bytes([op])+struct.pack('>H',ref)
    if op==0xb9: b+=bytes([count,0])
    return b
def indy_code(ref): return bytes([0xba])+struct.pack('>H',ref)+bytes([0,0])

# lambda impls (static)
# even: iload_0 iconst_2 irem ifeq +7 iconst_0 ireturn iconst_1 ireturn
even=bytes([0x1a,0x05,0x70,0x99,0,5,0x03,0xac,0x04,0xac])
square=bytes([0x1a,0x59,0x68,0xac])          # iload_0 dup imul ireturn
inc=bytes([0x1a,0x04,0x60,0xac])
add2=bytes([0x1a,0x1b,0x60,0xac])
eq7=bytes([0x1a,0x10,7,0x9f,0,5,0x03,0xac,0x04,0xac])  # if_icmpeq
# longstr: aload_0 checkcast String invokevirtual length iconst_2 if_icmpge +7 iconst_0 ireturn iconst_1 ireturn
len_ref=mref('java/lang/String','length','()I'); str_cls=cls('java/lang/String')
longstr=bytes([0x2a,0xc0])+struct.pack('>H',str_cls)+inv(0xb6,len_ref)+bytes([0x05,0xa2,0,5,0x03,0xac,0x04,0xac])
# bump: aload_0 invokevirtual AtomicInteger.incrementAndGet pop return
inc_ref=mref('java/util/concurrent/atomic/AtomicInteger','incrementAndGet','()I')
bump=bytes([0x2a])+inv(0xb6,inc_ref)+bytes([0x57,0xb1])

g=b''
# 1) rangeClosed(1,10).filter(even).map(square).sum() = 220 -> local0
g+=iconst(1)+iconst(10)+inv(0xb8,mref(IS,'rangeClosed','(II)L'+IS+';'))
g+=indy_code(indy('(I)Z','lambda$even','(I)Z',''))
g+=inv(0xb9,iref(IS,'filter','(Ljava/util/function/IntPredicate;)L'+IS+';'),2)
g+=indy_code(indy('(I)I','lambda$square','(I)I',''))
g+=inv(0xb9,iref(IS,'map','(Ljava/util/function/IntUnaryOperator;)L'+IS+';'),2)
g+=inv(0xb9,iref(IS,'sum','()I'),1)+bytes([0x3b])  # istore_0
# 2) range(0,5).map(inc).reduce(0,add) = 15
g+=iconst(0)+iconst(5)+inv(0xb8,mref(IS,'range','(II)L'+IS+';'))
g+=indy_code(indy('(I)I','lambda$inc','(I)I',''))
g+=inv(0xb9,iref(IS,'map','(Ljava/util/function/IntUnaryOperator;)L'+IS+';'),2)
g+=iconst(0)+indy_code(indy('(II)I','lambda$add','(II)I',''))
g+=inv(0xb9,iref(IS,'reduce','(ILjava/util/function/IntBinaryOperator;)I'),3)
g+=bytes([0x1a,0x60,0x3b])
# 3) Arrays.stream({3,1,3,2}).distinct().sorted().limit(2).sum() = 3
g+=iconst(4)+bytes([0xbc,10])
for i,v in enumerate([3,1,3,2]): g+=bytes([0x59])+iconst(i)+iconst(v)+bytes([0x4f])
g+=inv(0xb8,mref('java/util/Arrays','stream','([I)L'+IS+';'))
g+=inv(0xb9,iref(IS,'distinct','()L'+IS+';'),1)
g+=inv(0xb9,iref(IS,'sorted','()L'+IS+';'),1)
g+=iconst(2)+bytes([0x85])+inv(0xb9,iref(IS,'limit','(J)L'+IS+';'),3)
g+=inv(0xb9,iref(IS,'sum','()I'),1)+bytes([0x1a,0x60,0x3b])
# 4) Stream.of("a","bb","ccc").filter(longstr).count() = 2
g+=iconst(3)+bytes([0xbd])+struct.pack('>H',str_cls)
for i,s in enumerate(['a','bb','ccc']):
    g+=bytes([0x59])+iconst(i)+bytes([0x12,string(s),0x53])
g+=inv(0xb8,mref(ST,'of','([Ljava/lang/Object;)L'+ST+';'))
g+=indy_code(indy('(Ljava/lang/Object;)Z','lambda$longstr','(Ljava/lang/Object;)Z',''))
g+=inv(0xb9,iref(ST,'filter','(Ljava/util/function/Predicate;)L'+ST+';'),2)
g+=inv(0xb9,iref(ST,'count','()J'),1)+bytes([0x88,0x1a,0x60,0x3b])
# 5) rangeClosed(5,9).filter(even).findFirst().orElse(99) = 6
g+=iconst(5)+iconst(9)+inv(0xb8,mref(IS,'rangeClosed','(II)L'+IS+';'))
g+=indy_code(indy('(I)Z','lambda$even','(I)Z',''))
g+=inv(0xb9,iref(IS,'filter','(Ljava/util/function/IntPredicate;)L'+IS+';'),2)
g+=inv(0xb9,iref(IS,'findFirst','()Ljava/util/OptionalInt;'),1)
g+=iconst(99)+inv(0xb6,mref('java/util/OptionalInt','orElse','(I)I'))
g+=bytes([0x1a,0x60,0x3b])
# 6) AtomicInteger a; range(0,4).forEach(x->a.increment) ; a.get() = 4
ai_cls=cls('java/util/concurrent/atomic/AtomicInteger')
g+=bytes([0xbb])+struct.pack('>H',ai_cls)+bytes([0x59])
g+=inv(0xb7,mref('java/util/concurrent/atomic/AtomicInteger','<init>','()V'))
g+=bytes([0x4c])  # astore_1
g+=iconst(0)+iconst(4)+inv(0xb8,mref(IS,'range','(II)L'+IS+';'))
g+=bytes([0x2b])+indy_code(indy('(I)V','lambda$bump','(Ljava/util/concurrent/atomic/AtomicInteger;I)V','Ljava/util/concurrent/atomic/AtomicInteger;'))
g+=inv(0xb9,iref(IS,'forEach','(Ljava/util/function/IntConsumer;)V'),2)
g+=bytes([0x2b])+inv(0xb6,mref('java/util/concurrent/atomic/AtomicInteger','get','()I'))
g+=bytes([0x1a,0x60,0x3b])
# 7) range(0,10).anyMatch(eq7) ? 1 : 0
g+=iconst(0)+iconst(10)+inv(0xb8,mref(IS,'range','(II)L'+IS+';'))
g+=indy_code(indy('(I)Z','lambda$eq7','(I)Z',''))
g+=inv(0xb9,iref(IS,'anyMatch','(Ljava/util/function/IntPredicate;)Z'),2)
# ifeq +10 ; iconst_1 goto +7 ; iconst_0 ; iload_0 iadd istore_0 iload_0 ireturn
g+=bytes([0x99,0,7,0x04,0xa7,0,4,0x03,0x1a,0x60,0x3b,0x1a,0xac])

methods=[('go','()I',g,8,2),('lambda$even','(I)Z',even,2,1),('lambda$square','(I)I',square,2,1),
 ('lambda$inc','(I)I',inc,2,1),('lambda$add','(II)I',add2,2,2),('lambda$eq7','(I)Z',eq7,2,1),
 ('lambda$longstr','(Ljava/lang/Object;)Z',longstr,2,1),
 ('lambda$bump','(Ljava/util/concurrent/atomic/AtomicInteger;I)V',bump,1,2)]
this=cls('StreamTest'); super_=cls('java/lang/Object')
code_name=utf('Code'); boot_name=utf('BootstrapMethods')
meth_utf=[(utf(n),utf(d)) for n,d,_,_,_ in methods]
out=struct.pack('>IHHH',0xcafebabe,0,52,len(cp)+1)
for e in cp:
    out+=bytes([e[0]])
    if e[0]==1: out+=struct.pack('>H',len(e[1]))+e[1]
    elif e[0] in (7,8,16): out+=struct.pack('>H',e[1])
    elif e[0] in (10,11,12,18): out+=struct.pack('>HH',e[1],e[2])
    elif e[0]==15: out+=bytes([e[1]])+struct.pack('>H',e[2])
out+=struct.pack('>HHH',0x21,this,super_)
out+=struct.pack('>H',0)+struct.pack('>H',0)+struct.pack('>H',len(methods))
for (n,d,code,ms,ml),(nu,du) in zip(methods,meth_utf):
    attr=struct.pack('>HHI',ms,ml,len(code))+code+struct.pack('>HH',0,0)
    out+=struct.pack('>HHHH',0x9,nu,du,1)
    out+=struct.pack('>HI',code_name,len(attr))+attr
boot_attr=struct.pack('>H',len(boots))
for bsm,args in boots:
    boot_attr+=struct.pack('>HH',bsm,len(args))+b''.join(struct.pack('>H',a) for a in args)
out+=struct.pack('>H',1)+struct.pack('>HI',boot_name,len(boot_attr))+boot_attr
open('StreamTest.class','wb').write(out)
print('StreamTest',len(out),'expected 220+15+3+2+6+4+1=251')
