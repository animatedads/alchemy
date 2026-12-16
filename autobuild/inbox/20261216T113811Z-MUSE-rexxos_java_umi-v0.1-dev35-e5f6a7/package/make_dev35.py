import struct
src=open('make_class.py').read(); exec(src[:src.index("counter_methods=")])
SR='java/security/SecureRandom'; NSA='java/security/NoSuchAlgorithmException'
UUID='java/util/UUID'; RAND='java/util/Random'
# Result bits (deterministic regardless of random values):
#  1  new SecureRandom() + nextInt(1000) in range
#  2  constructor refused with NoSuchAlgorithmException
#  4  SecureRandom.getInstance(..) + nextInt(1000) in range
#  8  getInstance refused with NoSuchAlgorithmException
# 16  UUID.randomUUID().version()==4   (ordinary randomness)
# 32  new Random().nextInt(1000) in range (ordinary randomness)
# With RDRAND expect 53; without expect 58.
# dev34 without RDRAND is expected to give 54 if getInstance bypasses refusal.
EXC=[]
def go(m,f,c,s):
    code=bytearray(); labels={}; fixups=[]
    def emit(*bs):
        for b in bs:
            if isinstance(b,(bytes,bytearray)): code.extend(b)
            else: code.append(b)
    def label(name): labels[name]=len(code)
    def branch(op,target):
        fixups.append((len(code),target)); emit(op,0,0)
    def addbit(bit):
        emit(0x1a)                      # iload_0
        if bit<=5: emit(0x03+bit)
        else: emit(0x10,bit)            # bipush
        emit(0x60,0x3b)                 # iadd istore_0
    def checkrange(bit):
        emit(0x1d); branch(0x9b,'skip'+str(bit))          # iload_3 iflt
        emit(0x1d,0x11,0x03,0xe8); branch(0xa2,'skip'+str(bit))  # if_icmpge 1000
        addbit(bit); label('skip'+str(bit))
    emit(0x03,0x3b)                     # iconst_0 istore_0
    label('try1')
    emit(ref(0xbb,c(SR)),0x59,ref(0xb7,m(SR,'<init>','()V')),0x4c)  # new dup init astore_1
    emit(0x2b,0x11,0x03,0xe8,ref(0xb6,m(SR,'nextInt','(I)I')),0x3e) # aload_1 sipush1000 nextInt istore_3
    label('try1end')
    checkrange(1)
    branch(0xa7,'after1')
    label('catch1'); emit(0x4d); addbit(2)   # astore_2
    label('after1')
    label('try2')
    emit(B(0x13)+struct.pack('>H',s('SHA1PRNG')),
         ref(0xb8,m(SR,'getInstance','(Ljava/lang/String;)L'+SR+';')),0x4c)
    emit(0x2b,0x11,0x03,0xe8,ref(0xb6,m(SR,'nextInt','(I)I')),0x3e)
    label('try2end')
    checkrange(4)
    branch(0xa7,'after2')
    label('catch2'); emit(0x4d); addbit(8)
    label('after2')
    emit(ref(0xb8,m(UUID,'randomUUID','()L'+UUID+';')),
         ref(0xb6,m(UUID,'version','()I')),0x07)   # iconst_4
    branch(0xa0,'skip16')                            # if_icmpne
    addbit(16); label('skip16')
    emit(ref(0xbb,c(RAND)),0x59,ref(0xb7,m(RAND,'<init>','()V')),0x4c)
    emit(0x2b,0x11,0x03,0xe8,ref(0xb6,m(RAND,'nextInt','(I)I')),0x3e)
    checkrange(32)
    emit(0x1a,0xac)                                  # iload_0 ireturn
    for pos,target in fixups:
        off=labels[target]-pos
        code[pos+1]=(off>>8)&0xff; code[pos+2]=off&0xff
    EXC.append((labels['try1'],labels['try1end'],labels['catch1'],NSA))
    EXC.append((labels['try2'],labels['try2end'],labels['catch2'],NSA))
    return bytes(code)
def exc(m,f,c,s): return EXC
main=build('Dev35Main',[],[('go','()I',go,3,4,exc)])
open('Dev35Main.class','wb').write(main)
print('Dev35Main.class',len(main),'expect rdrand=53 no-rdrand=58')
