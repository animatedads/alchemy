# vector_ppc.py [N] [SEED] - a witness for the vector facility of the ppc64 chip (src/Ppc64Vector.cls).
#
# For N random cases (default 3000) it runs one instruction on the chip (vector_ppc.rex) and on QEMU, through Unicorn
# (2.1.4 was used; the model is the MPC7400, the first processor with this facility: Unicorn's interface has no vector
# registers, so the case is a small program that loads V1 to V4 from memory with LVX, runs the instruction, and stores
# V1 and VSCR back).  Compared: V1, CR, the bits NJ and SAT of VSCR and 32 bytes of memory, each byte or bit only where
# the chip says it has a value.  The assembler is clang's, so each word is LLVM's too.
# A case that the chip refuses is counted and not compared (VSL and VSR with counts that differ: the book calls it undefined).
# Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
import sys, os, random, subprocess, tempfile, re
here=os.path.dirname(os.path.abspath(__file__))
N=int(sys.argv[1]) if len(sys.argv)>1 else 3000
random.seed(int(sys.argv[2]) if len(sys.argv)>2 else 1)
KINDS=dict((w.split(":")[0],(w.split(":")[1],int(w.split(":")[2]))) for w in """VADDUBM:add:1 VSUBUBM:sub:1 VMAXUB:maxu:1 VMAXSB:maxs:1 VMINUB:minu:1 VMINSB:mins:1 VAVGUB:avgu:1 VAVGSB:avgs:1 VRLB:rl:1 VSLB:sl:1 VSRB:sr:1 VSRAB:sra:1 VMRGHB:mrgh:1 VMRGLB:mrgl:1 VCMPEQUB:eq:1 VCMPGTUB:gtu:1 VCMPGTSB:gts:1 VADDUHM:add:2 VSUBUHM:sub:2 VMAXUH:maxu:2 VMAXSH:maxs:2 VMINUH:minu:2 VMINSH:mins:2 VAVGUH:avgu:2 VAVGSH:avgs:2 VRLH:rl:2 VSLH:sl:2 VSRH:sr:2 VSRAH:sra:2 VMRGHH:mrgh:2 VMRGLH:mrgl:2 VCMPEQUH:eq:2 VCMPGTUH:gtu:2 VCMPGTSH:gts:2 VADDUWM:add:4 VSUBUWM:sub:4 VMAXUW:maxu:4 VMAXSW:maxs:4 VMINUW:minu:4 VMINSW:mins:4 VAVGUW:avgu:4 VAVGSW:avgs:4 VRLW:rl:4 VSLW:sl:4 VSRW:sr:4 VSRAW:sra:4 VMRGHW:mrgh:4 VMRGLW:mrgl:4 VCMPEQUW:eq:4 VCMPGTUW:gtu:4 VCMPGTSW:gts:4 VMULOUB:mulou:1 VMULOSB:mulos:1 VMULEUB:muleu:1 VMULESB:mules:1 VMULOUH:mulou:2 VMULOSH:mulos:2 VMULEUH:muleu:2 VMULESH:mules:2 VAND:logic:1 VANDC:logic:1 VOR:logic:1 VXOR:logic:1 VNOR:logic:1 VSL:whole:1 VSR:whole:1 VSLO:whole:1 VSRO:whole:1 VPKUHUM:whole:1 VPKUWUM:whole:1 VSEL:three:1 VPERM:three:1 VMSUMUBM:three:1 VMSUMUHM:three:1 VMLADDUHM:three:1 VSLDOI:whole:1 VSPLTB:splat:1 VSPLTISB:splati:1 VSPLTH:splat:2 VSPLTISH:splati:2 VSPLTW:splat:4 VSPLTISW:splati:4 VUPKHSB:upkh:1 VUPKHSH:upkh:2 VUPKLSB:upkl:1 VUPKLSH:upkl:2 MFVSCR:vscr:1 MTVSCR:vscr:1 LVSL:lvs:1 LVSR:lvs:1 LVEBX:lve:1 LVEHX:lve:2 LVEWX:lve:4 LVXL:lvx:1 STVEBX:stve:1 STVEHX:stve:2 STVEWX:stve:4 STVXL:stvx:1 VADDUBS:addus:1 VADDSBS:addss:1 VSUBUBS:subus:1 VSUBSBS:subss:1 VADDUHS:addus:2 VADDSHS:addss:2 VSUBUHS:subus:2 VSUBSHS:subss:2 VADDUWS:addus:4 VADDSWS:addss:4 VSUBUWS:subus:4 VSUBSWS:subss:4 VADDCUW:addc:4 VSUBCUW:subc:4 VPKUHUS:pack:1 VPKUWUS:pack:1 VPKSHUS:pack:1 VPKSWUS:pack:1 VPKSHSS:pack:1 VPKSWSS:pack:1 VPKPX:pack:1 VSUM4UBS:sum:1 VSUM4SBS:sum:1 VSUM4SHS:sum:1 VSUM2SWS:sum:1 VSUMSWS:sum:1 VUPKHPX:px:1 VUPKLPX:px:1 VMHADDSHS:three:1 VMHRADDSHS:three:1 VMSUMMBM:three:1 VMSUMUHS:three:1 VMSUMSHM:three:1 VMSUMSHS:three:1""".split())
NAMES=sorted(KINDS)
def vec():
    k=random.random()
    if k<0.10: return bytes(16)
    if k<0.18: return bytes([255])*16
    if k<0.30: return bytes([random.choice([0,1,2,3,7,8,15,16,31,32,127,128,255])])*16
    if k<0.45: return bytes(random.choice([0,1,0x7f,0x80,0xff,0xfe,random.getrandbits(8)]) for _ in range(16))
    if k<0.55: w=random.getrandbits(32).to_bytes(4,"big"); return w*4
    return random.getrandbits(128).to_bytes(16,"big")
def case(i):
    name=random.choice(NAMES); op,n=KINDS[name]; r5=random.choice([-32,-31,-30,-29,-28,-24,-17,-16,-15,-9,-8,-4,-3,-2,-1]); v=[vec(),vec(),vec()]
    low=name.lower()
    if op in ("eq","gtu","gts"): text="%s%s 1,2,3"%(low,random.choice(["",".","."]));  v[1]=random.choice([v[1],v[0],v[0]])
    elif op=="three": text="%s 1,2,3,4"%low
    elif name=="VSLDOI": text="vsldoi 1,2,3,%d"%random.randint(0,15)
    elif op=="splat": text="%s 1,3,%d"%(low,random.randint(0,16//n-1))
    elif op=="splati": text="%s 1,%d"%(low,random.randint(-16,15))
    elif op in ("upkh","upkl","px"): text="%s 1,3"%low
    elif name=="MFVSCR": text="mfvscr 1"
    elif name=="MTVSCR": text="mtvscr 3"; v[1]=v[1][:12]+random.choice([b"\0\0\0\0",b"\0\1\0\0",b"\0\1\0\1",b"\0\0\0\1"])
    elif op in ("lvs","lve","lvx"): text="%s 1,1,5"%low
    elif op in ("stve","stvx"): text="%s 2,1,5"%low
    else:
        text="%s 1,2,3"%low
        if name in ("VSL","VSR") and random.random()<0.9: c=random.getrandbits(3); v[1]=bytes((b&0xf8)|c for b in v[1])
        if op in ("sl","sr","sra","rl") and random.random()<0.4: v[1]=random.getrandbits(8*n).to_bytes(n,"big")*(16//n)   # every element by the same count, as a compiler shifts (dev74: the chip does the whole register at once then)
    if op in ("lvx","stvx"): r5=random.choice([-32,-31,-20,-16,-15,-1])
    return (i,v[0].hex().upper(),v[1].hex().upper(),v[2].hex().upper(),"%016X"%(r5&0xffffffffffffffff),text)
cases=[case(i) for i in range(N)]
r=subprocess.run(["rexx",os.path.join(here,"vector_ppc.rex")],input="".join("%d %s %s %s %s %s\n"%c for c in cases),capture_output=True,text=True)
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
PRE=" lis 3,0x200\n ori 3,3,0x2000\n mtmsr 3\n li 6,0\n lvx 1,7,6\n li 6,16\n lvx 2,7,6\n li 6,32\n lvx 3,7,6\n li 6,48\n lvx 4,7,6\n"      # 11 words
POST=" li 6,64\n stvx 1,7,6\n mfvscr 0\n li 6,80\n stvx 0,7,6\n nop\n"                                                                      # 6 words
open(d+"/c.s","w").write("".join(PRE+" %s\n"%c[5]+POST for c in cases))
a=subprocess.run(["clang","--target=powerpc-unknown-linux-gnu","-mcpu=7400","-c","-o",d+"/c.o",d+"/c.s"],capture_output=True,text=True)
if a.returncode: print("clang could not assemble the cases:",a.stderr[:600]); sys.exit(2)
subprocess.run(["llvm-objcopy","-O","binary","-j",".text",d+"/c.o",d+"/c.bin"],check=True)
blob=open(d+"/c.bin","rb").read(); assert len(blob)==N*18*4
CODE,STACK,DATA=0x10000000,0x20000000,0x30000000
trap=[0]
def on(uc,n,dd): trap[0]=n; uc.emu_stop()
def run_qemu(k,c):
    u=Uc(UC_ARCH_PPC,UC_MODE_PPC32|UC_MODE_BIG_ENDIAN); u.ctl_set_cpu_model(UC_CPU_PPC32_7400_V2_9)
    u.mem_map(CODE,0x1000); u.mem_map(STACK,0x2000); u.mem_map(DATA,0x1000); trap[0]=0; u.hook_add(UC_HOOK_INTR,on)
    u.mem_write(CODE,blob[k*72:k*72+72]); sp=STACK+0x1000
    u.reg_write(UC_PPC_REG_1,sp); u.reg_write(UC_PPC_REG_7,DATA); u.reg_write(UC_PPC_REG_5,int(c[4],16)&0xffffffff); u.reg_write(UC_PPC_REG_CR,0)
    u.mem_write(DATA,bytes.fromhex("A1A2A3A4A5A6A7A8A9AAABACADAEAFA0"+c[1]+c[2]+c[3])); u.mem_write(sp-32,bytes(range(0x40,0x60)))
    try: u.emu_start(CODE,CODE+68)
    except UcError as e: return None
    if trap[0]: return None
    return bytes(u.mem_read(DATA+64,16)),u.reg_read(UC_PPC_REG_CR)&0xffffffff,int.from_bytes(bytes(u.mem_read(DATA+92,4)),"big"),bytes(u.mem_read(sp-32,32))
n=0; bad=0; refused=0; skipped=0; shown=0; per={}; seen=0; record=[]
for k,c in enumerate(cases):
    o=ours[c[0]]
    if o[1]!="OK":
        refused+=1; per[o[1]]=per.get(o[1],0)+1
        if o[1] not in ("NOT_MODELLED",) and shown<12: shown+=1; print("REFUSED",o[1],c[5],"V3",c[2],"R5",c[4])
        continue
    q=run_qemu(k,c)
    if q is None: skipped+=1; continue
    n+=1; v1=bytes.fromhex(o[2]); kv=o[3]; cr=int(o[4],16); kcr=o[5]; vscr=int(o[6],16); mem=bytes.fromhex(o[7]); km=o[8]
    why=[]; seen+=kv.count("1")
    if any(kv[j]=="1" and v1[j]!=q[0][j] for j in range(16)): why.append("V1 %s (marks %s) QEMU %s"%(o[2],kv,q[0].hex().upper()))
    if any(kcr[j]=="1" and ((cr>>(31-j))&1)!=((q[1]>>(31-j))&1) for j in range(32)): why.append("CR %08X QEMU %08X"%(cr,q[1]))
    if (vscr&0x10001)!=(q[2]&0x10001): why.append("VSCR %08X QEMU %08X"%(vscr,q[2]))
    if any(km[j]=="1" and mem[j]!=q[3][j] for j in range(32)): why.append("memory %s QEMU %s"%(o[7],q[3].hex().upper()))
    if not why and os.environ.get("RECORD"): record.append("%s %s %s %s %s %s %08X %s %s"%(c[1],c[2],c[3],c[4],q[0].hex().upper(),kv,q[1],q[3].hex().upper(),c[5]))
    if why:
        bad+=1
        if shown<12: shown+=1; print("DIFFERS",c[5],"V2",c[1],"V3",c[2],"V4",c[3],"R5",c[4],"|"," ; ".join(why))
print("%d cases over %d vector instructions; the chip refused %d %s.  QEMU (MPC7400 through Unicorn): %d compared (%d bytes of V1 that the chip says it knows), %d differ, %d not run by it."%(N,len(NAMES),refused,per if per else "",n,seen,bad,skipped))
# RECORD=file: QEMU's answers are written there, one line a case (V2 V3 V4 R5, then V1, the chip's marks of it, CR and the memory as QEMU has them, then the instruction).
# tests/test_vector.rex has 500 of them at its end, so that the suite holds the chip to them without QEMU: RECORD=/tmp/v.txt python3 tests/witness/vector_ppc.py 500 7
if os.environ.get("RECORD"): open(os.environ["RECORD"],"w").write("\n".join(record)+"\n")
sys.exit(1 if bad else 0)
