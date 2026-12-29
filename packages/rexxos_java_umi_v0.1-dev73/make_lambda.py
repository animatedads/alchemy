import struct
cp=[]
def add(e): cp.append(e); return len(cp)
def utf(s): return add((1,s.encode()))
def cls(name): return add((7,utf(name)))
def nat(n,d): return add((12,utf(n),utf(d)))
def mref(c,n,d): return add((10,cls(c),nat(n,d)))
def iref(c,n,d): return add((11,cls(c),nat(n,d)))
def mh(kind,ref): return add((15,kind,ref))
def mtype(d): return add((16,utf(d)))
def indy(boot,n,d): return add((18,boot,nat(n,d)))
this=cls('LambdaTest'); super_=cls('java/lang/Object')
code_name=utf('Code'); boot_name=utf('BootstrapMethods')
indy_ref=indy(0,'apply','(I)LIntFn;')
bsm_ref=mref('java/lang/invoke/LambdaMetafactory','metafactory',
 '(Ljava/lang/invoke/MethodHandles$Lookup;Ljava/lang/String;Ljava/lang/invoke/MethodType;Ljava/lang/invoke/MethodType;Ljava/lang/invoke/MethodHandle;Ljava/lang/invoke/MethodType;)Ljava/lang/invoke/CallSite;')
bsm_mh=mh(6,bsm_ref)
sam_type=mtype('(I)I')
impl_ref=mref('LambdaTest','lambda$go$0','(II)I')
impl_mh=mh(6,impl_ref)
inst_type=mtype('(I)I')
apply_ref=iref('IntFn','apply','(I)I')
go_name=utf('go'); go_desc=utf('()I')
lam_name=utf('lambda$go$0'); lam_desc=utf('(II)I')
# go: bipush 40; invokedynamic; bipush 2; invokeinterface apply; ireturn
go_code=bytes([0x10,40,0xba])+struct.pack('>H',indy_ref)+bytes([0,0,0x05,0xb9])+struct.pack('>H',apply_ref)+bytes([2,0,0xac])
# lambda: iload_0 iload_1 iadd ireturn
lam_code=bytes([0x1a,0x1b,0x60,0xac])
out=struct.pack('>IHHH',0xcafebabe,0,52,len(cp)+1)
for e in cp:
    out+=bytes([e[0]])
    if e[0]==1: out+=struct.pack('>H',len(e[1]))+e[1]
    elif e[0] in (7,8,16): out+=struct.pack('>H',e[1])
    elif e[0] in (10,11,12,18): out+=struct.pack('>HH',e[1],e[2])
    elif e[0]==15: out+=bytes([e[1]])+struct.pack('>H',e[2])
out+=struct.pack('>HHH',0x21,this,super_)
out+=struct.pack('>H',0)+struct.pack('>H',0)+struct.pack('>H',2)
for name,desc,code,ms,ml in [(go_name,go_desc,go_code,2,1),(lam_name,lam_desc,lam_code,2,2)]:
    attr=struct.pack('>HHI',ms,ml,len(code))+code+struct.pack('>HH',0,0)
    out+=struct.pack('>HHHH',0x9,name,desc,1)
    out+=struct.pack('>HI',code_name,len(attr))+attr
boot_attr=struct.pack('>HHHHHH',1,bsm_mh,3,sam_type,impl_mh,inst_type)
out+=struct.pack('>H',1)
out+=struct.pack('>HI',boot_name,len(boot_attr))+boot_attr
open('LambdaTest.class','wb').write(out); print('LambdaTest',len(out))
