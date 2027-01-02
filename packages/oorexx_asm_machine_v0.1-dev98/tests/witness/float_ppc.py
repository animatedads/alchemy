# float_ppc.py [N] [SEED] - witnesses for the floating-point facility of the ppc64 chip.
#
# For N random cases (default 2000) it runs one instruction on the chip (float_ppc.rex) and compares:
# 1. QEMU, through Unicorn (2.1.4 was used).  Unicorn refuses floating point on its 64-bit Power models (an interrupt for
#    every instruction), so a 32-bit model with the same facility is used: the MPC7400.  It has the instructions of the
#    older books: the arithmetic in double and single, FSQRT, FSEL, FRSP, FCTIW, FCTIWZ, compares, moves, FPSCR, the loads
#    and stores.  It does not have FCFID, FCTID and the forms of ISA 2.05 and later.
#    Compared: the target register, FPSCR and CR, each bit only where the chip says it has a value.
# 2. This processor, through float_native.c: the result and the IEEE flags of the arithmetic, the conversions from and to
#    whole numbers and the roundings to a whole number, in the four rounding modes.  This is the only outside word here
#    on the instructions that the MPC7400 lacks.  Underflow is not compared with it: x86 tells it after rounding.
# A difference is printed with both answers.  Where the book and QEMU differ the chip follows the book: KNOWN lists these.
# Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
import sys, os, random, struct, subprocess, tempfile
here=os.path.dirname(os.path.abspath(__file__))
N=int(sys.argv[1]) if len(sys.argv)>1 else 2000
random.seed(int(sys.argv[2]) if len(sys.argv)>2 else 1)
SPECIAL=[0,1<<63,0x7ff0000000000000,0xfff0000000000000,1,0x8000000000000001,0x000fffffffffffff,0x0010000000000000,0x7fefffffffffffff,0xffefffffffffffff,
 0x3ff0000000000000,0xbff0000000000000,0x3ff0000000000001,0x3fefffffffffffff,0x4340000000000000,0x36a0000000000000,0x380fffffc0000000,0x3810000000000000,
 0x47efffffe0000000,0x47efffffefffffff,0x47effffff0000000,0x3690000000000000,0x3690000000000001,0x41dfffffffc00000,0x41e0000000000000,0xc1e0000000000000,
 0xc1e0000000200000,0x43e0000000000000,0xc3e0000000000000,0x3fe0000000000000,0x3ff8000000000000,0x4004000000000000,0xbfe0000000000000,
 0x7ff8000000000000,0xfff8000000000000,0x7ff4000000000000,0xfff0000000000001,0x7ff8000012345678,0x7ff00000ffffffff]
def rnd():
    k=random.random()
    if k<0.30: return random.choice(SPECIAL)
    if k<0.55: return (random.getrandbits(1)<<63)|((1023+random.randint(-70,70))<<52)|(random.getrandbits(52)&random.choice([(1<<52)-1,0xfffffe0000000,0xfff0000000000,0]))
    if k<0.65: return (random.getrandbits(1)<<63)|(random.randint(1,2046)<<52)|random.getrandbits(52)
    if k<0.75: return (random.getrandbits(1)<<63)|random.getrandbits(52)
    if k<0.85: return (random.getrandbits(1)<<63)|((1023+random.randint(-160,-120))<<52)|random.getrandbits(52)     # near the least single
    return struct.unpack(">Q",struct.pack(">d",float(random.randint(-100000,100000))/random.choice([1,2,3,7,10,1024,0.001])))[0]
THREE=["fmadd","fmsub","fnmadd","fnmsub"]; TWO=["fadd","fsub","fdiv"]
OLD=set(TWO+THREE+["fmul","fsqrt","fsel","frsp","fctiw","fctiwz","fcmpu","fcmpo","fneg","fabs","fnabs","fmr","mffs","mtfsf","mtfsfi","mtfsb0","mtfsb1","mcrfs","stfs","lfs","stfiwx","stfd","lfd"])
NEW=["fcfid","fcfidu","fcfids","fcfidus","fctid","fctidz","fctidu","fctiduz","fctiwu","fctiwuz","frin","friz","frip","frim","fcpsgn","lfiwax","lfiwzx"]
def case(i):
    k=random.random(); word="-"; dot=random.choice(["","","."])
    if k<0.45:
        op=random.choice(TWO+THREE+["fmul","fsqrt"]); s=random.choice(["","s"])
        if op in TWO: text="%s%s%s f1,f2,f3"%(op,s,dot)
        elif op=="fmul": text="fmul%s%s f1,f2,f4"%(s,dot)
        elif op=="fsqrt": text="fsqrt%s%s f1,f3"%(s,dot)
        else: text="%s%s%s f1,f2,f4,f3"%(op,s,dot)
    elif k<0.62: text="%s%s f1,f3"%(random.choice(["frsp","fctiw","fctiwz","fctid","fctidz","fctidu","fctiduz","fctiwu","fctiwuz","fcfid","fcfidu","fcfids","fcfidus","frin","friz","frip","frim"]),dot)
    elif k<0.72: text="%s cr3,f2,f3"%random.choice(["fcmpu","fcmpo"])
    elif k<0.80: text=random.choice(["fsel%s f1,f2,f4,f3"%dot,"fneg%s f1,f3"%dot,"fabs%s f1,f3"%dot,"fnabs%s f1,f3"%dot,"fcpsgn%s f1,f2,f3"%dot,"fmr%s f1,f3"%dot])
    elif k<0.92:
        j=random.randint(0,4)
        if j==0: text="mffs%s f1"%dot
        elif j==1: text="mtfsf%s %d,f3"%(dot,random.getrandbits(8))
        elif j==2: text="mtfsfi%s %d,%d"%(dot,random.randint(0,7),random.getrandbits(4))
        elif j==3: text="%s %d"%(random.choice(["mtfsb0","mtfsb1"]),random.randint(0,31))      # clang does not take their dot forms
        else: text="mcrfs cr3,cr%d"%random.randint(0,7)
    else:
        j=random.randint(0,4)
        if j==0: text="stfs f2,-8(r1)"
        elif j==1: text="lfs f1,-8(r1)"; word="%08X"%random.choice([0,0x80000000,0x3fc00000,0x7f800000,0x7fc00001,0x7f800001,1,0x007fffff,0x00800000,random.getrandbits(32),random.getrandbits(32)])
        elif j==2: text="stfiwx f2,r1,r5"
        elif j==3: text="lfiwax f1,r1,r5"; word="%08X"%random.getrandbits(32)
        else: text="lfiwzx f1,r1,r5"; word="%08X"%random.getrandbits(32)
    f=[rnd(),rnd(),rnd()]
    name=text.split()[0].rstrip(".")
    if name.endswith("s") and name not in ("fabs","fnabs","mffs","lfs","stfs","fcfids","fcfidus") and random.random()<0.9:       # singles for the single-precision instructions
        for k in range(3):
            try: f[k]=struct.unpack(">Q",struct.pack(">d",struct.unpack(">f",struct.pack(">f",struct.unpack(">d",struct.pack(">Q",f[k]))[0]))[0]))[0]
            except OverflowError: f[k]=random.choice(SPECIAL[:4])
    if text.startswith(("fcfid","mtfsf ","mtfsf.")): f[1]=random.choice([random.getrandbits(64),random.getrandbits(64),random.getrandbits(20),(1<<64)-random.getrandbits(30)-1,(1<<63)-1,1<<63,(1<<53)+1,(1<<24)+1,0])
    # exceptions stay disabled and NI is 0: the chip stops a program that enables one and meets it, and that is tested by itself
    fpscr=random.choice([0,0,random.getrandbits(32)])&0x9ffdf700|random.getrandbits(2)       # FI is 0: QEMU cannot be given a 1 there (KNOWN 5)
    if fpscr&0x01f80700: fpscr|=0x20000000                                                   # VX is the sum of its causes; FEX is 0 while nothing is enabled
    if text.startswith("mtfsf"):
        f[1]&=0xffffffffdffdff03
        if text.startswith("mtfsfi"):
            p=text.split()[1].split(","); bf,u=int(p[0]),int(p[1])
            if bf==6: text=text.replace(",%d"%u,",0")
            if bf==7: text=text.replace(",%d"%u,",%d"%(u&3))
    if text.startswith("mtfsb1"):
        b=int(text.split()[1])
        if 24<=b<=29: text="mtfsb1 30"
    return (i,fpscr,f[0],f[1],f[2],word,text)
cases=[case(i) for i in range(N)]
inp="".join("%d %08X %016X %016X %016X %s %s\n"%c for c in cases)
r=subprocess.run(["rexx",os.path.join(here,"float_ppc.rex")],input=inp,capture_output=True,text=True)
ours={}
for line in r.stdout.split("\n"):
    p=line.split()
    if p: ours[int(p[0])]=p
if len(ours)!=N: print("the chip answered",len(ours),"of",N,"cases"); print(r.stdout[-400:],r.stderr[-400:]); sys.exit(2)
# ---- QEMU ----
qemu=None
try:
    from unicorn import *
    from unicorn.ppc_const import *
    CODE,STACK=0x10000000,0x20000000
    def machine():
        u=Uc(UC_ARCH_PPC,UC_MODE_PPC32|UC_MODE_BIG_ENDIAN); u.ctl_set_cpu_model(UC_CPU_PPC32_7400_V2_9)
        u.mem_map(CODE,0x1000); u.mem_map(STACK,0x2000)
        u.mem_write(CODE,bytes.fromhex("386020007C600124"))      # li r3,0x2000 ; mtmsr r3: floating point is available
        u.emu_start(CODE,CODE+8); return u
    qemu=machine()
except Exception as e: print("QEMU through Unicorn is not here (pip install unicorn):",e)
def asm(text):
    """the word of an instruction, from clang's assembler"""
    return None
words={}
if qemu is not None:
    import re
    src="".join(" %s\n"%re.sub(r"\b(cr|f|r)(\d+)\b",r"\2",c[6]) for c in cases)        # clang writes registers as numbers
    d=tempfile.mkdtemp(); open(d+"/c.s","w").write(src)
    a=subprocess.run(["clang","--target=powerpc64-unknown-linux-gnu","-mcpu=pwr9","-c","-o",d+"/c.o",d+"/c.s"],capture_output=True,text=True)
    if a.returncode: print("clang could not assemble the cases:",a.stderr[:400]); qemu=None
    else:
        subprocess.run(["llvm-objcopy","-O","binary","-j",".text",d+"/c.o",d+"/c.bin"],check=True)
        blob=open(d+"/c.bin","rb").read()
        for k,c in enumerate(cases): words[c[0]]=blob[4*k:4*k+4]
trap=[0]
def on(uc,n,dd): trap[0]=n; uc.emu_stop()
def run_qemu(c):
    i,fpscr,f2,f3,f4,word,text=c
    u=machine(); trap[0]=0; u.hook_add(UC_HOOK_INTR,on)
    sp=STACK+0x1000
    u.reg_write(UC_PPC_REG_1,sp); u.reg_write(UC_PPC_REG_5,0xfffffff8); u.reg_write(UC_PPC_REG_CR,0)
    u.mem_write(sp-8,bytes.fromhex("AAAAAAAA55555555"))
    if word!="-": u.mem_write(sp-8,bytes.fromhex(word))
    u.reg_write(UC_PPC_REG_FPR0,fpscr)
    u.mem_write(CODE+0x100,bytes.fromhex("FDFE058E")+words[i]+bytes.fromhex("60000000"))   # mtfsf 0xff,f0 ; the instruction ; nop
    u.reg_write(UC_PPC_REG_FPR1,0x1111111111111111); u.reg_write(UC_PPC_REG_FPR2,f2); u.reg_write(UC_PPC_REG_FPR3,f3); u.reg_write(UC_PPC_REG_FPR4,f4)
    try: u.emu_start(CODE+0x100,CODE+0x108)
    except UcError as e: return None
    if trap[0]: return None
    return u.reg_read(UC_PPC_REG_FPR1),u.reg_read(UC_PPC_REG_FPSCR)&0xffffffff,u.reg_read(UC_PPC_REG_CR)&0xffffffff,bytes(u.mem_read(sp-8,8)).hex().upper()
def marks(lowfirst): return "".join(reversed([c*8 for c in lowfirst]))      # byte marks, low byte first -> bit marks, high bit first
def same(a,b,known,width):
    for k in range(width):
        if known[k]=="1" and ((a>>(width-1-k))&1)!=((b>>(width-1-k))&1): return False
    return True
# Where QEMU 5.0 (the code inside Unicorn 2.1.4) and the book differ, the chip follows the book.  Each entry: a test on the
# case, and the bits of FPSCR that are then not compared.
FRFI=0x00060000; FPRF=0x0001f000
qn=0; qbad=0; qskip=0; shown=0; refused=0
for c in cases:
    i,fpscr,f2,f3,f4,word,text=c; o=ours[i]; name=text.split()[0].rstrip(".")
    if o[1]!="OK":
        refused+=1
        if shown<25: shown+=1; print("THE CHIP REFUSED",text,o[1:4])
        continue
    if qemu is None or name.rstrip("s") not in OLD and name not in OLD: continue
    q=run_qemu(c)
    if q is None: qskip+=1; continue
    qn+=1
    F1,kF,FP,kP,CR,kC,MEM,kM=int(o[2],16),marks(o[3]),int(o[4],16),o[5],int(o[6],16),o[7],o[8],o[9]
    # KNOWN: where QEMU 5.0 (the code inside Unicorn 2.1.4) and the book differ, the chip follows the book, and the bit is not compared.
    skipP=0x00040000                                # 1. QEMU never writes FR (the book: 4.2.2, "Fraction Rounded")
    raised=q[1]&0x1ff80700
    if raised&fpscr&0x1ff80700: skipP|=0x80000000   # 2. QEMU sets FX whenever an exception bit is raised; the book: only when one goes from 0 to 1
    if name in ("mtfsf","mtfsfi","mtfsb1","mtfsb0"): skipP|=0x00020000      # 5. QEMU clears FI after a move to FPSCR; the book: the bits are written as given
    single_op=name.endswith("s") and name not in ("fabs","fnabs","mffs","lfs","stfs")
    isnan=lambda v:(v&0x7ff0000000000000)==0x7ff0000000000000 and (v&0xfffffffffffff)!=0
    cmpF=q[0]
    if single_op and isnan(F1) and isnan(q[0]): F1c=F1&~0x1fffffff; cmpF=q[0]&~0x1fffffff      # 3. QEMU cuts a NaN to what a single holds in every single-precision instruction; the book: only FRSP does
    else: F1c=F1
    if name.rstrip("s") in ("fnmadd","fnmsub") and fpscr&2: F1c=cmpF=0; skipP|=0x1e07f000      # 4. QEMU negates before it rounds; the book: FNMADD is FMADD, then the other sign.  This processor judges these.
    if name in ("fcmpo","fcmpu") and q[1]&0x00080000: skipP|=0x00010000      # 6. QEMU sets C of FPRF with VXVC; the book: a compare writes FPCC only
    if (single_op or name=="frsp") and (FP&0x0001f000) in (0x00018000,0x00014000): skipP|=0x00010000      # 7. QEMU calls a denormalized single a normal number in FPRF; the book: by the measure of the format of the result
    if name.rstrip("s") in ("fmadd","fmsub","fnmadd","fnmsub") and FP&0x00100000 and not FP&0x00800000: skipP|=0x00800000      # 8. infinity times zero, and an infinity to add: QEMU 5.0 sets VXISI beside VXIMZ; the book: VXISI is for a product that is an infinity (QEMU itself since December 2021, "target/ppc: Update fmadd for new flags")
    kPc="".join("0" if (skipP>>(31-k))&1 else kP[k] for k in range(32))
    if name in ("fctiw","fctiwz") and (F1&0xffffffff)==0x7fffffff and (q[0]&0xffffffff)==0x80000000 and FP&0x100: F1c=cmpF=0      # 8. QEMU answers 8000 0000 for a number that is too large; the book: 7FFF FFFF (and 8000 0000 for one too small or a NaN)
    okF=same(F1c,cmpF,kF,64); okP=same(FP,q[1],kPc,32); okC=same(CR,q[2],kC if not (skipP&0xf0000000) else kC[:4]+"0000"+kC[8:],32)
    okM=all(kM[k]=="0" or MEM[2*k:2*k+2]==q[3][2*k:2*k+2] for k in range(8))
    if not (okF and okP and okC and okM):
        qbad+=1
        if shown<25:
            shown+=1
            print("QEMU DIFFERS %s | fpscr %08X f2 %016X f3 %016X f4 %016X %s\n   chip F1 %016X FPSCR %08X CR %08X mem %s\n   QEMU F1 %016X FPSCR %08X CR %08X mem %s   %s"%(text,fpscr,f2,f3,f4,word,F1,FP,CR,MEM,q[0],q[1],q[2],q[3]," ".join(n for n,k in (("F1",okF),("FPSCR",okP),("CR",okC),("memory",okM)) if not k)))
# ---- this processor ----
native=os.path.join(tempfile.gettempdir(),"float_native")
if subprocess.run(["cc","-O0","-frounding-math","-o",native,os.path.join(here,"float_native.c"),"-lm"],capture_output=True).returncode: native=None; print("no C compiler here: this processor was not asked")
nn=0; nbad=0
if native:
    ask=[]; which=[]
    for c in cases:
        i,fpscr,f2,f3,f4,word,text=c; name=text.split()[0].rstrip("."); o=ours[i]
        if o[1]!="OK": continue
        base=name
        ops=None
        if name in ("fadd","fsub","fdiv"): ops=(f2,f3,0)
        elif name=="fmul": ops=(f2,f4,0)
        elif name=="fsqrt": ops=(f3,0,0)
        elif name in THREE: ops=(f2,f4,f3)
        elif name in ("frsp","fcfid","fcfidu","fcfids","fcfidus","frin","friz","frip","frim","fctid","fctidz"): ops=(f3,0,0)
        if ops is None: continue
        ask.append("%s %d %x %x %x\n"%(base,fpscr&3,ops[0],ops[1],ops[2])); which.append(c)
    out=subprocess.run([native],input="".join(ask),capture_output=True,text=True).stdout.split("\n")
    for c,line in zip(which,out):
        i,fpscr,f2,f3,f4,word,text=c; o=ours[i]; p=line.split(); name=text.split()[0].rstrip(".")
        if not p or p[0]=="-": continue
        want=int(p[0],16); flags=p[1] if len(p)>1 else ""; got=int(o[2],16); FP=int(o[4],16)
        nan=lambda v:(v&0x7ff0000000000000)==0x7ff0000000000000 and (v&0xfffffffffffff)!=0
        if name in ("fctid","fctidz") and "I" in flags: continue        # outside the range C promises nothing; the book decides
        nn+=1
        new=FP&~fpscr                                                   # the bits that this instruction set
        okv=(want==got) or (nan(want) and nan(got))
        okf=(("X" in flags)==bool(FP&0x00020000)) if name not in ("frin","friz","frip","frim") else True      # FI: this result is inexact
        if "I" in flags and not FP&0x20000000: okf=False
        if "Z" in flags and not FP&0x04000000: okf=False
        if "O" in flags and not FP&0x10000000: okf=False
        if not (okv and okf):
            nbad+=1
            if shown<25: shown+=1; print("THIS PROCESSOR DIFFERS %s | fpscr %08X f2 %016X f3 %016X f4 %016X\n   chip %016X FPSCR %08X   processor %016X flags %s"%(text,fpscr,f2,f3,f4,got,FP,want,flags))
print("%d cases; the chip refused %d.  QEMU (MPC7400 through Unicorn): %d compared, %d differ, %d not run by it.  This processor: %d compared, %d differ."%(N,refused,qn,qbad,qskip,nn,nbad))
sys.exit(1 if (qbad or nbad or refused) else 0)
