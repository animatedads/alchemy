import struct
cp=[]
def add(e):
    cp.append(e); return len(cp)
def utf(s): return add((1,s.encode()))
def cls(name): return add((7,utf(name)))
def string(s): return add((8,utf(s)))
def nat(n,d): return add((12,utf(n),utf(d)))
def mref(c,n,d): return add((10,cls(c),nat(n,d)))
def mh(kind,ref): return add((15,kind,ref))
def indy(boot,n,d): return add((18,boot,nat(n,d)))
this=cls('ConcatTest'); super_=cls('java/lang/Object')
code_name=utf('Code'); boot_name=utf('BootstrapMethods')
recipe=string('x=\x01!')
indy_ref=indy(0,'makeConcatWithConstants','(I)Ljava/lang/String;')
bsm_ref=mref('java/lang/invoke/StringConcatFactory','makeConcatWithConstants',
 '(Ljava/lang/invoke/MethodHandles$Lookup;Ljava/lang/String;Ljava/lang/invoke/MethodType;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/invoke/CallSite;')
bsm_mh=mh(6,bsm_ref)
go_name=utf('go'); go_desc=utf('()I')
# bipush 7; invokedynamic; dup; length; ireturn  (length via String.length)
len_ref=mref('java/lang/String','length','()I')
code=bytes([0x10,7,0xba])+struct.pack('>H',indy_ref)+bytes([0,0,0x59])+bytes([0xb6])+struct.pack('>H',len_ref)+bytes([0xac])
out=struct.pack('>IHHH',0xcafebabe,0,52,len(cp)+1)
for e in cp:
    out+=bytes([e[0]])
    if e[0]==1: out+=struct.pack('>H',len(e[1]))+e[1]
    elif e[0] in (7,8): out+=struct.pack('>H',e[1])
    elif e[0] in (10,12,18): out+=struct.pack('>HH',e[1],e[2])
    elif e[0]==15: out+=bytes([e[1]])+struct.pack('>H',e[2])
out+=struct.pack('>HHH',0x21,this,super_)
out+=struct.pack('>H',0)  # interfaces
out+=struct.pack('>H',0)  # fields
out+=struct.pack('>H',1)  # methods
code_attr=struct.pack('>HHI',2,1,len(code))+code+struct.pack('>HH',0,0)
out+=struct.pack('>HHHH',0x9,go_name,go_desc,1)
out+=struct.pack('>HI',code_name,len(code_attr))+code_attr
boot_attr=struct.pack('>HHHH',1,bsm_mh,1,recipe)
out+=struct.pack('>H',1)
out+=struct.pack('>HI',boot_name,len(boot_attr))+boot_attr
open('ConcatTest.class','wb').write(out); print('ConcatTest',len(out))
