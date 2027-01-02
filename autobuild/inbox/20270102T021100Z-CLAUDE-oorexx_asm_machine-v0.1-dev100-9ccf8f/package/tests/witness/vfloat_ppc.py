# vfloat_ppc.py [N] [SEED] - a witness for floating point in the vector registers of the ppc64 chip (src/Ppc64VectorFloat.cls).
#
# For N random cases (default 3000) it runs one instruction on the chip (vfloat_ppc.rex) and on QEMU, through Unicorn
# (2.1.4 was used; the model is the MPC7400, as in vector_ppc.py, and the case is a small program in the same way: it sets
# VSCR, loads V1 to V4 from memory with LVX, runs the instruction, and stores V1 and VSCR back).  Compared: V1, CR, and the
# bits NJ and SAT of VSCR.  The assembler is clang's, so each word is LLVM's too.
# The operands are singles with the hard values mixed in: zeros, denormalized, the ends of the range, infinite, both NaN,
# whole numbers and halves.  VSCR has NJ 1 in two cases of three and NJ 0 in the third.
# SKIP names what is not compared because QEMU 5.0 and the book differ: with NJ 1 it computes with a denormalized operand, where the book takes 0
# (QEMU issue 1779; mended in QEMU in August 2023, so a Unicorn on a newer QEMU should agree there too and the skip can go).
# Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
import sys, os, random, subprocess, tempfile, struct
here=os.path.dirname(os.path.abspath(__file__))
N=int(sys.argv[1]) if len(sys.argv)>1 else 3000
random.seed(int(sys.argv[2]) if len(sys.argv)>2 else 1)
NAMES="VADDFP VSUBFP VMADDFP VNMSUBFP VMAXFP VMINFP VCMPEQFP VCMPGEFP VCMPGTFP VCMPBFP VCFSX VCFUX VCTSXS VCTUXS VRFIN VRFIZ VRFIP VRFIM".split()
HARD=[0x00000000,0x80000000,0x00000001,0x80000001,0x007FFFFF,0x00800000,0x80800000,0x00800001,0x7F7FFFFF,0xFF7FFFFF,0x7F800000,0xFF800000,
      0x7FC00000,0xFFC00000,0x7F800001,0x7FA00000,0xFF800123,0x7FFFFFFF,0x3F800000,0xBF800000,0x3F000000,0xBF000000,0x3FC00000,0x40200000,0xC0200000,
      0x4EFFFFFF,0x4F000000,0xCF000000,0xCF000001,0x4F7FFFFF,0x4F800000,0x5F000000,0x3F7FFFFF,0x3F800001,0x4B000000,0x4B000001,0x4A800001,0x33800000,0x0C000000,0x00400000]
def word(prev=None):
    k=random.random()
    if k<0.35: return random.choice(HARD)
    if k<0.45 and prev is not None: return random.choice([prev,prev^0x80000000,prev+1 if prev&0x7fffffff<0x7f7fffff else prev])
    if k<0.70: return struct.unpack(">I",struct.pack(">f",random.choice([1,-1])*random.choice([0.5,1,1.5,2.5,3,7,100,1000.25,65536,1e6,3e9,5e9,1e-3,1e-30,1e30])*random.random()*4))[0]
    if k<0.80: return random.getrandbits(32)&0x807FFFFF|(random.randint(0,3)<<23)        # near the bottom of the range
    if k<0.88: return random.getrandbits(32)&0x807FFFFF|(random.randint(252,254)<<23)    # near its top
    return random.getrandbits(32)
def vec(other=None):
    ws=[word(None if other is None else other[i]) for i in range(4)]
    return ws
def hexv(ws): return "".join("%08X"%w for w in ws)
def case(i):
    name=random.choice(NAMES); low=name.lower(); a=vec(); b=vec(a); c=vec(a)
    if name in ("VCFSX","VCFUX"):
        b=[random.choice([0,1,2,3,100,0x7FFFFFFF,0x80000000,0xFFFFFFFF,0x01000001,0x01000003,0xFF000001,0x00FFFFFF,random.getrandbits(32),random.getrandbits(32),random.getrandbits(32)>>random.randint(0,31)]) for _ in range(4)]
    if low.startswith("vcmp"): text="%s%s 1,2,3"%(low,random.choice(["",".","."]))
    elif name in ("VMADDFP","VNMSUBFP"): text="%s 1,2,4,3"%low
    elif name in ("VCFSX","VCFUX","VCTSXS","VCTUXS"): text="%s 1,3,%d"%(low,random.choice([0,0,1,2,7,16,23,24,30,31,random.randint(0,31)]))
    elif low.startswith("vrfi"): text="%s 1,3"%low
    else: text="%s 1,2,3"%low
    vscr=random.choice([0x00010000,0x00010000,0x00000000])|random.choice([0,0,0,1])
    return (i,hexv(a),hexv(b),hexv(c),"%08X"%vscr,text)
cases=[case(i) for i in range(N)]
r=subprocess.run(["rexx",os.path.join(here,"vfloat_ppc.rex")],input="".join("%d %s %s %s %s %s\n"%c for c in cases),capture_output=True,text=True)
ours={}
for line in r.stdout.split("\n"):
    p=line.split()
    if p: ours[int(p[0])]=p
if len(ours)!=N: print("the chip answered",len(ours),"of",N,"cases"); print(r.stdout[-400:],r.stderr[-400:]); sys.exit(2)
try:
    from unicorn import *
    from unicorn.ppc_const import *
except Exception as e: print("QEMU through Unicorn is not here (pip install unicorn):",e); sys.exit(2)
d=tempfile.mkdtemp()
PRE=" lis 3,0x200\n ori 3,3,0x2000\n mtmsr 3\n li 6,96\n lvx 0,7,6\n mtvscr 0\n li 6,0\n lvx 1,7,6\n li 6,16\n lvx 2,7,6\n li 6,32\n lvx 3,7,6\n li 6,48\n lvx 4,7,6\n"   # 14 words
POST=" li 6,64\n stvx 1,7,6\n mfvscr 0\n li 6,80\n stvx 0,7,6\n nop\n"                                                                              # 6 words
W=21
open(d+"/c.s","w").write("".join(PRE+" %s\n"%c[5]+POST for c in cases))
a=subprocess.run(["clang","--target=powerpc-unknown-linux-gnu","-mcpu=7400","-c","-o",d+"/c.o",d+"/c.s"],capture_output=True,text=True)
if a.returncode: print("clang could not assemble the cases:",a.stderr[:600]); sys.exit(2)
subprocess.run(["llvm-objcopy","-O","binary","-j",".text",d+"/c.o",d+"/c.bin"],check=True)
blob=open(d+"/c.bin","rb").read(); assert len(blob)==N*W*4
CODE,DATA=0x10000000,0x30000000
trap=[0]
def on(uc,n,dd): trap[0]=n; uc.emu_stop()
def run_qemu(k,c):
    u=Uc(UC_ARCH_PPC,UC_MODE_PPC32|UC_MODE_BIG_ENDIAN); u.ctl_set_cpu_model(UC_CPU_PPC32_7400_V2_9)
    u.mem_map(CODE,0x1000); u.mem_map(DATA,0x1000); trap[0]=0; u.hook_add(UC_HOOK_INTR,on)
    u.mem_write(CODE,blob[k*W*4:(k+1)*W*4]); u.reg_write(UC_PPC_REG_7,DATA); u.reg_write(UC_PPC_REG_CR,0)
    u.mem_write(DATA,bytes.fromhex("A1A2A3A4A5A6A7A8A9AAABACADAEAFA0"+c[1]+c[2]+c[3])); u.mem_write(DATA+96,bytes(12)+bytes.fromhex(c[4]))
    try: u.emu_start(CODE,CODE+(W-1)*4)
    except UcError as e: return None
    if trap[0]: return None
    return bytes(u.mem_read(DATA+64,16)),u.reg_read(UC_PPC_REG_CR)&0xffffffff,int.from_bytes(bytes(u.mem_read(DATA+92,4)),"big")
def nan(w): return (w&0x7fffffff)>0x7f800000
def den(w): return (w&0x7f800000)==0 and (w&0x007fffff)!=0
SKIP={}
SKIPPED=[0]; record=[]
def skip(why): SKIP[why]=SKIP.get(why,0)+1; SKIPPED[0]=1; return True
n=0; bad=0; refused=0; notrun=0; shown=0; per={}
for k,c in enumerate(cases):
    o=ours[c[0]]; name=c[5].split()[0].rstrip(".").upper()
    if o[1]!="OK":
        refused+=1; per[o[1]]=per.get(o[1],0)+1
        if shown<12: shown+=1; print("REFUSED",o[1:],c[5],"V2",c[1],"V3",c[2],"V4",c[3],"VSCR",c[4])
        continue
    q=run_qemu(k,c)
    if q is None: notrun+=1; continue
    SKIPPED[0]=0
    n+=1; v1=o[2]; cr=int(o[4],16); vscr=int(o[6],16); qv=q[0].hex().upper(); why=[]
    for j in range(4):
        mine=int(v1[j*8:j*8+8],16); his=int(qv[j*8:j*8+8],16)
        if mine==his: continue
        src=[int(c[2][j*8:j*8+8],16)]
        if name not in ("VRFIN","VRFIZ","VRFIP","VRFIM","VCTSXS","VCTUXS"): src.append(int(c[1][j*8:j*8+8],16))
        if name in ("VMADDFP","VNMSUBFP"): src.append(int(c[3][j*8:j*8+8],16))
        if int(c[4],16)&0x10000 and name not in ("VCFSX","VCFUX") and any(den(w) for w in src) and skip("a denormalized operand with NJ 1: the book takes a zero of its sign, QEMU 5.0 the number"): continue
        why.append("element %d %08X QEMU %08X"%(j,mine,his))
    crskip=name.startswith("VCMP") and int(c[4],16)&0x10000 and any(den(int(c[x][j*8:j*8+8],16)) for x in (1,2) for j in range(4))
    if cr!=q[1] and not (crskip and skip("CR6 of a compare with a denormalized operand and NJ 1: the same difference")): why.append("CR %08X QEMU %08X"%(cr,q[1]))
    if (vscr&0x10001)!=(q[2]&0x10001): why.append("VSCR %08X QEMU %08X"%(vscr,q[2]))
    if not why and os.environ.get("RECORD") and not SKIPPED[0]: record.append("%s %s %s %s %s %08X %08X %s"%(c[1],c[2],c[3],c[4],qv,q[1],q[2]&0x10001,c[5]))
    if why:
        bad+=1; per[name]=per.get(name,0)+1
        if shown<int(os.environ.get("SHOW","12")): shown+=1; print("DIFFERS",c[5],"V2",c[1],"V3",c[2],"V4",c[3],"VSCR",c[4],"|"," ; ".join(why))
print("%d cases over %d instructions; the chip refused %d.  QEMU (MPC7400 through Unicorn): %d compared, %d differ %s, %d not run by it.  Not compared: %s"%(N,len(NAMES),refused,n,bad,per if per else "",notrun,SKIP if SKIP else "nothing"))
# RECORD=file: QEMU's answers are written there, one line a case that was compared in full (V2 V3 V4 VSCR, then V1, CR and the bits NJ and SAT
# as QEMU has them, then the instruction).  tests/test_vfloat.rex has 400 of them at its end:  RECORD=/tmp/vf.txt python3 tests/witness/vfloat_ppc.py 440 9
if os.environ.get("RECORD"): open(os.environ["RECORD"],"w").write("\n".join(record)+"\n")
sys.exit(1 if bad else 0)
