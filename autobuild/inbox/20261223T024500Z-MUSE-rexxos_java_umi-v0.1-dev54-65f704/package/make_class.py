import struct
def build(name,fields,methods,supername='java/lang/Object',interfaces=()):
    cp=[]; idx={}
    def add(key,data):
        if key in idx: return idx[key]
        cp.append(data); idx[key]=len(cp); return len(cp)
    def mutf8(s):
        # classfile modified UTF-8: per UTF-16 unit, NUL as C0 80,
        # astral as a surrogate pair of 3-byte sequences (dev51;
        # ASCII output byte-identical to before)
        units=s.encode('utf-16-be','surrogatepass')
        out=bytearray()
        for i in range(0,len(units),2):
            u=(units[i]<<8)|units[i+1]
            if u==0: out+=b'\xc0\x80'
            elif u<0x80: out.append(u)
            elif u<0x800: out+=bytes((0xc0|(u>>6),0x80|(u&63)))
            else: out+=bytes((0xe0|(u>>12),0x80|((u>>6)&63),0x80|(u&63)))
        return bytes(out)
    def utf8(s):
        b=mutf8(s)
        return add(('u',s),b'\x01'+struct.pack('>H',len(b))+b)
    def cls(n): return add(('c',n),b'\x07'+struct.pack('>H',utf8(n)))
    def nat(n,d): return add(('n',n,d),b'\x0c'+struct.pack('>HH',utf8(n),utf8(d)))
    def mref(c,n,d): return add(('m',c,n,d),b'\x0a'+struct.pack('>HH',cls(c),nat(n,d)))
    def imref(c,n,d): return add(('im',c,n,d),b'\x0b'+struct.pack('>HH',cls(c),nat(n,d)))
    def fref(c,n,d): return add(('f',c,n,d),b'\x09'+struct.pack('>HH',cls(c),nat(n,d)))
    def string(s): return add(('s',s),b'\x08'+struct.pack('>H',utf8(s)))
    def longconst(v):
        if ('l',v) in idx: return idx[('l',v)]
        cp.append(b'\x05'+struct.pack('>q',v)); idx[('l',v)]=len(cp); cp.append(b''); return idx[('l',v)]
    def doubleconst(v):
        if ('d',v) in idx: return idx[('d',v)]
        cp.append(b'\x06'+struct.pack('>d',v)); idx[('d',v)]=len(cp); cp.append(b''); return idx[('d',v)]
    extra={'long':longconst,'double':doubleconst}
    # pre-register refs used in code via placeholders: methods code is callable taking helpers
    built=[]
    for meth in methods:
        mname,desc,codefn,ms,ml=meth[:5]
        ac=codefn.__code__.co_argcount
        code=codefn(mref,fref,cls,string) if ac==4 else codefn(mref,fref,cls,string,imref) if ac==5 else codefn(mref,fref,cls,string,imref,extra)
        exc=meth[5](mref,fref,cls,string) if len(meth)>5 else []
        for _a,_b,_h,_c in exc:
            if _c: cls(_c)  # register catch class in CP before header is written
        built.append((mname,desc,code,ms,ml,exc))
        utf8(mname); utf8(desc)
    for fname,fdesc in fields: utf8(fname); utf8(fdesc)
    utf8('Code'); cls(name); cls(supername)
    for i in interfaces: cls(i)
    out=struct.pack('>IHHH',0xcafebabe,0,52,len(cp)+1)+b''.join(cp)
    out+=struct.pack('>HHH',0x0021,cls(name),cls(supername))
    out+=struct.pack('>H',len(interfaces))+b''.join(struct.pack('>H',cls(i)) for i in interfaces)
    out+=struct.pack('>H',len(fields))
    for fname,fdesc in fields:
        out+=struct.pack('>HHHH',0x0001,utf8(fname),utf8(fdesc),0)
    out+=struct.pack('>H',len(built))
    for mname,desc,code,ms,ml,exc in built:
        et=b''.join(struct.pack('>HHHH',a,b,h,cls(c) if c else 0) for a,b,h,c in exc)
        attr=struct.pack('>HHI',ms,ml,len(code))+code+struct.pack('>H',len(exc))+et+struct.pack('>H',0)
        out+=struct.pack('>HHHHH',0x0009,utf8(mname),utf8(desc),1,utf8('Code'))+struct.pack('>I',len(attr))+attr
    out+=struct.pack('>H',0)
    return out

def B(*xs): return bytes(xs)
def ref(op,i): return bytes([op])+struct.pack('>H',i)

counter_methods=[
 ('<init>','(I)V',lambda m,f,c,s: B(0x2a,0x1b,ref(0xb5,f('Counter','value','I'))[1:][0] if False else 0) if False else
   B(0x2a,0x1b)+ref(0xb5,f('Counter','value','I'))+B(0x2a,0x04)+ref(0xb5,f('Counter','step','I'))+B(0xb1),2,2),
 ('inc','()I',lambda m,f,c,s: B(0x2a)+ref(0xb4,f('Counter','value','I'))+B(0x2a)+ref(0xb4,f('Counter','step','I'))+B(0x60,0x59,0x2a,0x5f)+ref(0xb5,f('Counter','value','I'))+B(0xac),3,1),
 ('get','()I',lambda m,f,c,s: B(0x2a)+ref(0xb4,f('Counter','value','I'))+B(0xac),1,1),
]
counter=build('Counter',[('value','I'),('step','I')],counter_methods)

def run_code(m,f,c,s):
    # Counter c=new Counter(40); c.inc(); c.inc(); return c.get()+7  (40+1+1+7=49)
    return (ref(0xbb,c('Counter'))+B(0x59,0x10,40)+ref(0xb7,m('Counter','<init>','(I)V'))+B(0x4c)
      +B(0x2b)+ref(0xb6,m('Counter','inc','()I'))+B(0x57)
      +B(0x2b)+ref(0xb6,m('Counter','inc','()I'))+B(0x57)
      +B(0x2b)+ref(0xb6,m('Counter','get','()I'))+B(0x10,7,0x60,0xac))
def greet_code(m,f,c,s):
    # return "uMI-Java".length()  -> 8 ; ldc string, invokevirtual String.length
    return B(0x12,s('uMI-Java'))+ref(0xb6,m('java/lang/String','length','()I'))+B(0xac)
def shout_code(m,f,c,s):
    # return "uMI".concat("-Java")  -> string, areturn
    return B(0x12,s('uMI'),0x12,s('-Java'))+ref(0xb6,m('java/lang/String','concat','(Ljava/lang/String;)Ljava/lang/String;'))+B(0xb0)

jobs_methods=[
 ('square','(I)I',lambda m,f,c,s: B(0x1a,0x1a,0x68,0xac),2,1),
 ('sum','(I)I',lambda m,f,c,s: B(0x03,0x3c,0x04,0x3d,0x1c,0x1a,0xa3,0x00,0x0d,0x1b,0x1c,0x60,0x3c,0x84,0x02,0x01,0xa7,0xff,0xf4,0x1b,0xac),2,3),
 ('fib','(I)I',lambda m,f,c,s: B(0x1a,0x05,0xa2,0x00,0x05,0x1a,0xac,0x1a,0x04,0x64)+ref(0xb8,m('Jobs','fib','(I)I'))+B(0x1a,0x05,0x64)+ref(0xb8,m('Jobs','fib','(I)I'))+B(0x60,0xac),2,1),
 ('arraySum','(I)I',lambda m,f,c,s: B(0x1a,0xbc,0x0a,0x4c,0x03,0x3d,0x1c,0x1a,0xa2,0x00,0x0f,0x2b,0x1c,0x1c,0x1c,0x68,0x4f,0x84,0x02,0x01,0xa7,0xff,0xf2,0x03,0x3e,0x03,0x3d,0x1c,0x1a,0xa2,0x00,0x0f,0x1d,0x2b,0x1c,0x2e,0x60,0x3e,0x84,0x02,0x01,0xa7,0xff,0xf2,0x1d,0xac),4,4),
 ('run','()I',run_code,3,1),
 ('greet','()I',greet_code,1,0),
 ('shout','()Ljava/lang/String;',shout_code,2,0),
]
boom_methods=[('<init>','()V',lambda m,f,c,s: B(0xb1),1,1)]
boom=build('Boom',[],boom_methods,supername='java/lang/Exception')

def boom_code(m,f,c,s):
    return ref(0xbb,c('Boom'))+B(0x59)+ref(0xb7,m('Boom','<init>','()V'))+B(0xbf)
def caught_code(m,f,c,s):  # try boom() catch Boom -> 42
    return ref(0xb8,m('Jobs','boom','()I'))+B(0xac,0x4b,0x10,42,0xac)
def middle_code(m,f,c,s):
    return ref(0xb8,m('Jobs','boom','()I'))+B(0xac)
def caught_nested_code(m,f,c,s):  # unwinds through middle() -> 43
    return ref(0xb8,m('Jobs','middle','()I'))+B(0xac,0x4b,0x10,43,0xac)
def divzero_code(m,f,c,s):  # 1/0 caught -> 71
    return B(0x04,0x03,0x6c,0xac,0x4b,0x10,71,0xac)
def oob_code(m,f,c,s):  # new int[3][5] caught -> 88
    return B(0x10,3,0xbc,0x0a,0x4b,0x2a,0x10,5,0x2e,0xac,0x4c,0x10,88,0xac)
jobs_methods+=[
 ('boom','()I',boom_code,2,0),
 ('caught','()I',caught_code,1,1,lambda m,f,c,s:[(0,3,4,'Boom')]),
 ('middle','()I',middle_code,1,0),
 ('caughtNested','()I',caught_nested_code,1,1,lambda m,f,c,s:[(0,3,4,'Boom')]),
 ('divZero','()I',divzero_code,2,1,lambda m,f,c,s:[(0,3,4,'java/lang/ArithmeticException')]),
 ('arrayOob','()I',oob_code,2,2,lambda m,f,c,s:[(0,9,10,'java/lang/ArrayIndexOutOfBoundsException')]),
]
def fast_code(m,f,c,s):
    # Counter c=new FastCounter(40); c.inc(); return c.get() -> 42 (override step x2)
    return (ref(0xbb,c('FastCounter'))+B(0x59,0x10,40)+ref(0xb7,m('FastCounter','<init>','(I)V'))+B(0x4c)
      +B(0x2b)+ref(0xb6,m('Counter','inc','()I'))+B(0x57)
      +B(0x2b)+ref(0xb6,m('Counter','get','()I'))+B(0xac))
def churn_code(m,f,c,s):
    body=(ref(0xbb,c('Counter'))+B(0x59,0x1b)+ref(0xb7,m('Counter','<init>','(I)V'))
      +ref(0xb6,m('Counter','inc','()I'))+B(0x57)
      +B(0x12,s('x'),0x12,s('y'))+ref(0xb6,m('java/lang/String','concat','(Ljava/lang/String;)Ljava/lang/String;'))+B(0x57))
    # 0:iconst_0 1:istore_1 2:iload_1 3:iload_0 4:if_icmpge->33 7:body(20) 27:iinc 30:goto->2 33:iload_0 34:ireturn
    return B(0x03,0x3c,0x1b,0x1a,0xa2,0x00,29)+body+B(0x84,0x01,0x01,0xa7,0xff,0xe4,0x1a,0xac)
jobs_methods+=[('fast','()I',fast_code,3,1),('churn','(I)I',churn_code,3,2)]
fast_methods=[
 ('<init>','(I)V',lambda m,f,c,s: B(0x2a,0x1b)+ref(0xb7,m('Counter','<init>','(I)V'))+B(0xb1),2,2),
 ('inc','()I',lambda m,f,c,s: B(0x2a)+ref(0xb4,f('Counter','value','I'))+B(0x2a)+ref(0xb4,f('Counter','step','I'))+B(0x05,0x68,0x60,0x59,0x2a,0x5f)+ref(0xb5,f('Counter','value','I'))+B(0xac),4,1),
]
fast=build('FastCounter',[],fast_methods,supername='Counter')
jobs=build('Jobs',[],jobs_methods)
open('Jobs.class','wb').write(jobs)
open('Counter.class','wb').write(counter)
open('Boom.class','wb').write(boom)
open('FastCounter.class','wb').write(fast)
print('Jobs',len(jobs),'Counter',len(counter),'Boom',len(boom),'Fast',len(fast))
