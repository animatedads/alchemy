# ghidra_ppc.py CASEFILE [LISTFILE] - Ghidra's description of the 64-bit PowerPC as witness for the ppc64 chip.
#
# The package pypcode (pip install pypcode) carries the processor descriptions of Ghidra (SLEIGH) and turns one
# machine instruction into p-code: a list of small operations on registers and memory.  This script executes that
# p-code and compares registers, CR, the bits of XER, the next address and memory with what the chip did, each only
# where the chip says the value is defined.  The cases come from random_ppc.rex.
#
# What is whose: the meaning of every PowerPC instruction is Ghidra's.  The few lines here that execute p-code
# (add, shift, compare, load, store, branch) know no processor.
#
# Where Ghidra's description (as in pypcode 4.1.0) departs from the Power ISA book, the book decides, and the case is
# compared without that one fact.  Three such places were found by this comparison:
#   1. BCLR and BCCTR: the book drops the two low bits of LR and CTR to form the address; Ghidra keeps them.
#   2. DIVW DIVWU DIVD DIVDU without O: the book leaves OV and SO alone; Ghidra's description writes them.
#   3. SRADI with a dot: the book records CR0; Ghidra's description does not.
# Not compared at all: STWCX. and STDCX. (Ghidra keeps no reservation), MFSPR and MTSPR of XER (its XER is a register
# of its own), the instructions its description does not know, and those it hands to its host (CALLOTHER).
# Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
import sys
import pypcode
from pypcode import OpCode as O
SCRATCH,SIZE,CODE=0x20000000,0x4000,0x10000000
ctx=pypcode.Context("PowerPC:BE:64:default")
REG=ctx.registers
init=bytes((i*167+(i>>5)*13+7)&255 for i in range(SIZE))
class Undefined(Exception): pass
class Machine:
    def __init__(self):
        self.reg={}; self.uni={}; self.mem=bytearray(init); self.wrote=False
    def space(self,v):
        n=v.space.name
        if n=="register": return self.reg
        if n=="unique": return self.uni
        raise Undefined("space "+n)
    def get(self,v):
        if v.space.name=="const": return v.offset&((1<<(8*v.size))-1)
        if v.space.name=="ram": return self.load(v.offset,v.size)
        s=self.space(v); r=0
        for i in range(v.size): r=(r<<8)|s.get(v.offset+i,0)
        return r
    def put(self,v,x):
        if v.space.name=="ram": return self.store(v.offset,v.size,x)
        s=self.space(v); x&=(1<<(8*v.size))-1
        for i in range(v.size): s[v.offset+i]=(x>>(8*(v.size-1-i)))&255
    def load(self,a,n):
        a&=0xFFFFFFFFFFFFFFFF
        if not SCRATCH<=a<=SCRATCH+SIZE-n: raise Undefined("address")
        return int.from_bytes(self.mem[a-SCRATCH:a-SCRATCH+n],"big")
    def store(self,a,n,x):
        a&=0xFFFFFFFFFFFFFFFF
        if not SCRATCH<=a<=SCRATCH+SIZE-n: raise Undefined("address")
        self.mem[a-SCRATCH:a-SCRATCH+n]=(x&((1<<(8*n))-1)).to_bytes(n,"big")
def sgn(x,n): return x-(1<<(8*n)) if x>>(8*n-1) else x
def run(m,ops,pc):
    """one instruction; returns the next address"""
    i=0; nxt=pc+4
    while i<len(ops):
        op=ops[i]; c=op.opcode; a=op.inputs; out=op.output; i+=1
        g=m.get
        if c==O.IMARK: continue
        if c==O.COPY: r=g(a[0])
        elif c==O.LOAD:
            if a[0].getSpaceFromConst().name=="const": r=g(a[1])          # Ghidra writes a computed mask so
            else: r=m.load(g(a[1]),out.size)
        elif c==O.STORE: m.store(g(a[1]),a[2].size,g(a[2])); continue
        elif c in (O.BRANCH,O.CALL):
            if a[0].space.name=="const": i=i-1+sgn(a[0].offset,a[0].size); continue
            return a[0].offset
        elif c==O.CBRANCH:
            if g(a[1])&1:
                if a[0].space.name=="const": i=i-1+sgn(a[0].offset,a[0].size); continue
                return a[0].offset
            continue
        elif c in (O.BRANCHIND,O.CALLIND,O.RETURN): return g(a[0])
        elif c==O.INT_EQUAL: r=g(a[0])==g(a[1])
        elif c==O.INT_NOTEQUAL: r=g(a[0])!=g(a[1])
        elif c==O.INT_LESS: r=g(a[0])<g(a[1])
        elif c==O.INT_LESSEQUAL: r=g(a[0])<=g(a[1])
        elif c==O.INT_SLESS: r=sgn(g(a[0]),a[0].size)<sgn(g(a[1]),a[1].size)
        elif c==O.INT_SLESSEQUAL: r=sgn(g(a[0]),a[0].size)<=sgn(g(a[1]),a[1].size)
        elif c==O.INT_ZEXT: r=g(a[0])
        elif c==O.INT_SEXT: r=sgn(g(a[0]),a[0].size)
        elif c==O.INT_ADD: r=g(a[0])+g(a[1])
        elif c==O.INT_SUB: r=g(a[0])-g(a[1])
        elif c==O.INT_CARRY: r=(g(a[0])+g(a[1]))>>(8*a[0].size)
        elif c==O.INT_SCARRY: t=sgn(g(a[0]),a[0].size)+sgn(g(a[1]),a[1].size); r=not(-(1<<(8*a[0].size-1))<=t<(1<<(8*a[0].size-1)))
        elif c==O.INT_SBORROW: t=sgn(g(a[0]),a[0].size)-sgn(g(a[1]),a[1].size); r=not(-(1<<(8*a[0].size-1))<=t<(1<<(8*a[0].size-1)))
        elif c==O.INT_2COMP: r=-g(a[0])
        elif c==O.INT_NEGATE: r=~g(a[0])
        elif c==O.INT_XOR: r=g(a[0])^g(a[1])
        elif c==O.INT_AND: r=g(a[0])&g(a[1])
        elif c==O.INT_OR: r=g(a[0])|g(a[1])
        elif c==O.INT_LEFT: s=g(a[1]); r=g(a[0])<<s if s<8*out.size else 0
        elif c==O.INT_RIGHT: s=g(a[1]); r=g(a[0])>>s if s<8*a[0].size else 0
        elif c==O.INT_SRIGHT: s=g(a[1]); r=sgn(g(a[0]),a[0].size)>>min(s,8*a[0].size-1)
        elif c==O.INT_MULT: r=g(a[0])*g(a[1])
        elif c in (O.INT_DIV,O.INT_REM,O.INT_SDIV,O.INT_SREM):
            x=g(a[0]); y=g(a[1])
            if y==0: raise Undefined("division by zero")
            if c in (O.INT_SDIV,O.INT_SREM): x=sgn(x,a[0].size); y=sgn(y,a[1].size)
            q=abs(x)//abs(y); q=-q if (x<0)!=(y<0) else q
            r=q if c in (O.INT_DIV,O.INT_SDIV) else x-q*y
        elif c==O.BOOL_NEGATE: r=not(g(a[0])&1)
        elif c==O.BOOL_XOR: r=(g(a[0])^g(a[1]))&1
        elif c==O.BOOL_AND: r=g(a[0])&g(a[1])&1
        elif c==O.BOOL_OR: r=(g(a[0])|g(a[1]))&1
        elif c==O.PIECE: r=(g(a[0])<<(8*a[1].size))|g(a[1])
        elif c==O.SUBPIECE: r=g(a[0])>>(8*g(a[1]))
        elif c==O.POPCOUNT: r=bin(g(a[0])).count("1")
        elif c==O.LZCOUNT: r=8*a[0].size-g(a[0]).bit_length()
        else: raise Undefined("p-code "+c.name)
        m.put(out,int(r))
    return nxt
FPR=[REG["f%d"%i] for i in range(32)]          # the floating-point registers (dev56): columns 12 to 14 of a case
GPR=[REG["r%d"%i] for i in range(32)]; LR=REG["LR"]; CTR=REG["CTR"]; CRF=[REG["cr%d"%i] for i in range(8)]
XB={0x80000000:REG["xer_so"],0x40000000:REG["xer_ov"],0x20000000:REG["xer_ca"]}
names=["r%d"%i for i in range(32)]+["lr","ctr"]
n=bad=ref=cannot=undef=apart=third=floats=vectors=0; why={}; kinds={}
alone=set(int(x) for x in open(sys.argv[2]).read().split()) if len(sys.argv)>2 else set()          # the lines that QEMU does not run, from unicorn_ppc.py
for line in open(sys.argv[1]):
    p=line.rstrip("\n").split("\t"); n+=1
    if p[4]!="OK": ref+=1; continue
    text=p[0]; regs_in=[int(v,16) for v in p[2].split()]; xer_in=int(p[3],16)
    want=[int(v,16) for v in p[5].split()]; known=[int(v,16) for v in p[6].split()]; crk=int(p[11],16)
    xer_out=int(p[7],16); xer_known=int(p[8],16); pc_out=int(p[9],16)
    base=text.split()[0].rstrip(".")
    nm=text.split()[0]
    if (base[0]=="f" or base[:2]=="lf" or base[:3]=="stf" or base in ("mffs","mtfsf","mtfsfi","mtfsb0","mtfsb1","mcrfs")) and nm not in ("lfd","lfdu","lfdx","lfdux","stfd","stfdu","stfdx","stfdux","fmr","lfs","lfsx"):
        floats+=1; continue          # the floating-point facility (dev57): Ghidra keeps no FPSCR as the book has it; float_ppc.py asks QEMU.  The moves of 64 bits and LFS are compared here
    if (base[0]=="v" or base[:2]=="lv" or base[:3]=="stv" or base in ("mfvscr","mtvscr")): vectors+=1; continue          # the vector facility (dev70): Ghidra leaves most of it to its host; vector_ppc.py asks QEMU
    if base in ("stwcx","stdcx","stbcx","sthcx") or (base in ("mfspr","mtspr") and "1" in (text.split()[1].split(",")[0],text.split()[1].split(",")[-1]) and (text.endswith(",1") or text.split()[1].startswith("1,"))):
        apart+=1; continue          # Ghidra keeps no reservation, and its XER is not made of the bits its instructions set
    try: ops=ctx.translate(bytes.fromhex(p[1]),CODE).ops
    except Exception: cannot+=1; why[text.split()[0].rstrip(".")]=why.get(text.split()[0].rstrip("."),0)+1; continue
    m=Machine()
    for v,x in zip(GPR+[LR,CTR],regs_in[:34]): m.put(v,x)
    f_in=[int(v,16) for v in p[12].split()] if len(p)>14 else []; f_want=[int(v,16) for v in p[13].split()] if len(p)>14 else []; f_known=[int(v,16) for v in p[14].split()] if len(p)>14 else []
    for v,x in zip(FPR,f_in): m.put(v,x)
    for f in range(8): m.put(CRF[f],(regs_in[34]>>(28-4*f))&15)
    for bit,v in XB.items(): m.put(v,1 if xer_in&bit else 0)
    try: pc=run(m,ops,CODE)
    except Undefined as e:
        undef+=1; k="("+str(e)+")"; why[k]=why.get(k,0)+1; continue
    msg=[]
    if n in alone: third+=1
    for i,v in enumerate(GPR+[LR,CTR]):
        g=m.get(v)
        if (g^want[i])&known[i]: msg.append("%s %x, Ghidra %x (of %x)"%(names[i],want[i],g,known[i]))
    for i in range(len(f_in)):
        g=m.get(FPR[i])
        if (g^f_want[i])&f_known[i]: msg.append("f%d %x, Ghidra %x (of %x)"%(i,f_want[i],g,f_known[i]))
    cr=0
    for f in range(8): cr=(cr<<4)|(m.get(CRF[f])&15)
    if text.split()[0]=="sradi.": crk&=0x0fffffff          # departure 3
    if (cr^want[34])&crk: msg.append("cr %x, Ghidra %x (of %x)"%(want[34],cr,crk))
    for bit,v in XB.items():
        if bit!=0x20000000 and base in ("divw","divwu","divd","divdu"): continue          # departure 2
        if xer_known&bit and bool(xer_out&bit)!=bool(m.get(v)&1): msg.append("xer bit %x is %d, Ghidra %d"%(bit,bool(xer_out&bit),m.get(v)&1))
    pc&=0xFFFFFFFFFFFFFFFF
    if base.rstrip("l") in ("bclr","bcctr"): pc&=~3          # departure 1
    if pc!=pc_out: msg.append("pc %x, Ghidra %x"%(pc_out,pc))
    mem=bytearray(init)
    for w in p[10].rstrip("-").split(","):
        if w:
            a,d=w.split(":"); a=int(a,16)-SCRATCH; d=bytes.fromhex(d); mem[a:a+len(d)]=d
    if mem!=m.mem:
        i=next(i for i in range(SIZE) if mem[i]!=m.mem[i]); msg.append("memory +%x is %02x, Ghidra %02x"%(i,mem[i],m.mem[i]))
    if msg:
        bad+=1
        kinds[text.split()[0]]=kinds.get(text.split()[0],0)+1
        if bad<=40: print(text+": "+"; ".join(msg)+"   in "+" ".join(p[2].split()[:36])[:400]+" xer "+p[3])
print("%d ppc64 instructions: %d compared with Ghidra's description, %d it does not know, %d it leaves to its host, %d it models in another way, %d of the floating-point facility left to float_ppc.py, %d of the vector facility left to vector_ppc.py, %d refused here; %d differences"%(n,n-ref-cannot-undef-apart-floats-vectors,cannot,undef,apart,floats,vectors,ref,bad))
if alone: print("of the %d instructions that QEMU does not run, %d were compared here"%(len(alone),third))
if why: print("not compared: "+", ".join("%s %d"%(k,v) for k,v in sorted(why.items())))
if kinds: print("differences by mnemonic: "+", ".join("%s %d"%(k,v) for k,v in sorted(kinds.items())))
sys.exit(bad!=0)
