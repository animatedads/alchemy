# unicorn_ppc.py CASEFILE [LISTFILE] - two witnesses for the ppc64 chip, on the cases written by random_ppc.rex.
#
# 1. QEMU, through Unicorn: registers, CR, XER, PC and memory, each only where the chip says the value is defined.
#    Unicorn runs a 64-bit Power processor in its 32-bit mode only (MSR.SF cannot be set through it).  Every
#    instruction computes the same 64-bit register there; four things differ between the modes, and they are
#    compared like this:
#      - carry and overflow of add and subtract: QEMU's CA and OV are those of bit 32, which the chip keeps
#        as CA32 and OV32;
#      - the sign that a dot form records in CR0: compared with QEMU when the result is a sign-extended word;
#      - the upper half of a branch address: the low words are compared;
#      - a count in CTR that is zero only in its low word: such a case is not compared.
#    The processor models that Unicorn offers do not run the instructions that exist only on a 64-bit processor
#    (RLDICL, SLD, MULLD, DIVD, LD, STD, EXTSW, a compare with L=1 ...): QEMU answers with an interrupt there.
# 2. A second model, written here from the Power ISA book, for exactly those 64-bit facts:
#    CA and OV of the add and subtract family, CR0 after every dot form, the address after a branch through LR or CTR,
#    and every instruction that QEMU does not run here.  It is the same author's second reading of the same book
#    in another language: it finds slips, not a misreading that both share.
#
# Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
import sys
from unicorn import *
from unicorn.ppc_const import *
SCRATCH,SIZE,CODE=0x20000000,0x4000,0x10000000
M64=(1<<64)-1
u=Uc(UC_ARCH_PPC,UC_MODE_PPC64|UC_MODE_BIG_ENDIAN)
u.ctl_set_cpu_model(UC_CPU_PPC64_POWER9_V2_0)
u.mem_map(CODE,0x1000); u.mem_map(SCRATCH,SIZE)
u.mem_write(CODE+0x100,bytes.fromhex("7C0103A6"))    # mtxer 0
u.mem_write(CODE+0x200,bytes.fromhex("7C0102A6"))    # mfxer 0
init=bytes((i*167+(i>>5)*13+7)&255 for i in range(SIZE))
R=[UC_PPC_REG_0+i for i in range(32)]+[UC_PPC_REG_LR,UC_PPC_REG_CTR,UC_PPC_REG_CR]
names=["r%d"%i for i in range(32)]+["lr","ctr","cr"]
import struct
# The floating-point registers (dev56): columns 12 to 14 of a case (before, after, known).  The processor that Unicorn offers answers
# every floating-point instruction with an interrupt, also with MSR.FP set, so these 11 forms are compared with a model here:
# the moves by the book, and LFS by the conversion of this computer's own floating-point unit (a NaN by the bit rule of the book,
# because a conversion in C may make a signalling NaN quiet).
def modelF(text,r,f,init):
    name=text.split()[0]
    if name not in ("lfd","lfdu","lfdx","lfdux","stfd","stfdu","stfdx","stfdux","fmr","lfs","lfsx"): return None
    ops=text.split()[1].replace("("," ").replace(")"," ").replace(","," ").split()
    o={}; of={}; wr=[]
    if name=="fmr": of[int(ops[0])]=f[int(ops[1])]; return o,of,wr
    fr=int(ops[0]); upd="u" in name[3:]
    if name.endswith("x"): ra=int(ops[1]); ea=((r[ra] if (ra or upd) else 0)+r[int(ops[2])])&M64
    else: ra=int(ops[2]); ea=((r[ra] if (ra or upd) else 0)+int(ops[1]))&M64
    if upd: o[ra]=ea
    k=ea-SCRATCH
    if name.startswith("st"): wr.append((ea,f[fr].to_bytes(8,"big")))
    elif name.startswith("lfs"):
        w=init[k:k+4]; v=int.from_bytes(w,"big")
        if (v>>23)&0xff==0xff and v&0x7fffff: of[fr]=((v>>31)<<63)|(0x7ff<<52)|((v&0x7fffff)<<29)
        else: of[fr]=int.from_bytes(struct.pack(">d",struct.unpack(">f",w)[0]),"big")
    else: of[fr]=int.from_bytes(init[k:k+8],"big")
    return o,of,wr
SO,OV,CA,OV32,CA32=0x80000000,0x40000000,0x20000000,0x00080000,0x00040000
trap=[0]
def on(uc,n,d): trap[0]=1; uc.emu_stop()
u.hook_add(UC_HOOK_INTR,on)
def one(at):
    try: u.emu_start(at,0xfffffffffffffffc,0,1); return None
    except UcError as e: return e
def s64(v): return v-(1<<64) if v>>63 else v
SUMS={"add":"ab0","addc":"ab0","adde":"abc","addme":"amc","addze":"azc","subf":"nb1","subfc":"nb1","subfe":"nbc","subfme":"nmc","subfze":"nzc","neg":"nz1","addic":"ai0","subfic":"ni1"}
def book(text,regs,xer):
    """CA and OV of the add and subtract family in 64-bit mode, or None"""
    name,_,ops=text.partition(" "); dot=name.endswith("."); name=name.rstrip("."); o=name.endswith("o") and name[:-1] in SUMS
    if o: name=name[:-1]
    if name not in SUMS: return None
    k=SUMS[name]; a=ops.split(","); ra=regs[int(a[1])]
    x=ra if k[0]=="a" else (~ra)&M64
    y={"b":lambda:regs[int(a[2])],"m":lambda:M64,"z":lambda:0,"i":lambda:int(a[2])&M64}[k[1]]()
    c={"0":0,"1":1,"c":1 if xer&CA else 0}[k[2]]
    s=x+y+c; t=s64(x)+s64(y)+c
    return (s>>64)&1, int(t<-(1<<63) or t>=(1<<63)), bool(o), name
def rotl(v,n): n&=63; return ((v<<n)|(v>>(64-n)))&M64 if n else v
def mask(mb,me):
    if mb<=me: return ((1<<(me-mb+1))-1)<<(63-me)
    return M64^(((1<<(mb-me-1))-1)<<(64-mb))
def div(a,b): q=abs(a)//abs(b); return -q if (a<0)!=(b<0) else q
def model64(text,regs,xer,cr,mem):
    """what the book says an instruction of the 64-bit processor does: (registers, xer bits, cr, memory writes, trap) or None"""
    name,_,ops=text.partition(" "); dot=name.endswith("."); name=name.rstrip(".")
    out={}; x={}; w=[]; trap=False
    if "(" in ops:
        a,rest=ops.split(",",1); d,_,b=rest.partition("("); a=int(a); d=int(d); b=int(b.rstrip(")")); idx=None
    else:
        try: o=[int(v) for v in ops.split(",")] if ops else []
        except ValueError: return None
    R=lambda i: regs[i]
    def setcr(f,a,b): 
        nonlocal cr
        c=(8 if a<b else 4 if a>b else 2)|(1 if xer&SO else 0); sh=28-4*f; cr=(cr&~(0xF<<sh))|(c<<sh)
    sizes={"ld":8,"ldu":8,"lwa":4,"std":8,"stdu":8,"ldx":8,"ldux":8,"lwax":4,"lwaux":4,"stdx":8,"stdux":8,"ldbrx":8,"stdbrx":8,"ldarx":8,"lbarx":1,"lharx":2}
    if name in sizes:
        n=sizes[name]; upd=name in ("ldu","stdu","ldux","lwaux","stdux")
        if "(" in ops: ea=((R(b) if (b or upd) else 0)+d)&M64; ra=b
        else: a,ra,rb=o; ea=((R(ra) if (ra or upd) else 0)+R(rb))&M64
        if name.startswith("st"):
            v=R(a).to_bytes(8,"big")[8-n:]
            if "br" in name: v=v[::-1]
            w.append((ea,v))
        else:
            v=bytes(mem[ea-SCRATCH:ea-SCRATCH+n])
            if "br" in name: v=v[::-1]
            v=int.from_bytes(v,"big")
            if name.startswith("lwa") and v>>31: v|=0xFFFFFFFF00000000
            out[a]=v
        if upd: out[ra]=ea
        return out,x,cr,w,trap
    if name in ("stdcx","stbcx","sthcx"): cr=(cr&0x0FFFFFFF)|((1 if xer&SO else 0)<<28); return out,x,cr,w,trap
    if name in ("rldicl","rldicr","rldic","rldimi"):
        ra,rs,sh,m=o; r=rotl(R(rs),sh)
        if name=="rldicl": v=r&mask(m,63)
        elif name=="rldicr": v=r&mask(0,m)
        elif name=="rldic": v=r&mask(m,63-sh)
        else: k=mask(m,63-sh); v=(r&k)|(R(ra)&~k&M64)
        out[ra]=v
    elif name in ("rldcl","rldcr"):
        ra,rs,rb,m=o; r=rotl(R(rs),R(rb)&63); out[ra]=r&(mask(m,63) if name=="rldcl" else mask(0,m))
    elif name in ("sld","srd"):
        ra,rs,rb=o; n=R(rb)&127; out[ra]=0 if n>63 else ((R(rs)<<n)&M64 if name=="sld" else R(rs)>>n)
    elif name in ("srad","sradi"):
        ra,rs,k=o; n=(R(k)&127) if name=="srad" else k; v=s64(R(rs))
        if n>63: r=-1 if v<0 else 0; ca=v<0
        else: r=v>>n; ca=v<0 and (v&((1<<n)-1))!=0
        out[ra]=r&M64; x[CA]=ca
    elif name in ("mulld","mulldo"):
        rt,ra,rb=o; p=s64(R(ra))*s64(R(rb)); out[rt]=p&M64
        if name.endswith("o"): x[OV]=not(-(1<<63)<=p<(1<<63))
    elif name=="mulhd": rt,ra,rb=o; out[rt]=((s64(R(ra))*s64(R(rb)))>>64)&M64
    elif name=="mulhdu": rt,ra,rb=o; out[rt]=(R(ra)*R(rb))>>64
    elif name in ("divd","divdo","divdu","divduo","modsd","modud"):
        rt,ra,rb=o; sg=name in ("divd","divdo","modsd"); a=s64(R(ra)) if sg else R(ra); b=s64(R(rb)) if sg else R(rb)
        badd=b==0 or (sg and a==-(1<<63) and b==-1)
        if name.endswith("o"): x[OV]=badd
        if not badd:
            q=div(a,b); out[rt]=(q if name.startswith("div") else a-q*b)&M64
    elif name=="setb": rt,bfa=o; c=(cr>>(28-4*bfa))&15; out[rt]=M64 if c&8 else (1 if c&4 else 0)
    elif name=="maddld": rt,ra,rb,rc=o; out[rt]=(s64(R(ra))*s64(R(rb))+s64(R(rc)))&M64
    elif name=="maddhd": rt,ra,rb,rc=o; out[rt]=((s64(R(ra))*s64(R(rb))+s64(R(rc)))>>64)&M64
    elif name=="maddhdu": rt,ra,rb,rc=o; out[rt]=(R(ra)*R(rb)+R(rc))>>64
    elif name=="extswsli": ra,rs,sh=o; v=R(rs)&0xFFFFFFFF; out[ra]=((v|(0xFFFFFFFF00000000 if v>>31 else 0))<<sh)&M64
    elif name=="extsw": ra,rs=o; v=R(rs)&0xFFFFFFFF; out[ra]=v|(0xFFFFFFFF00000000 if v>>31 else 0)
    elif name=="cntlzd": ra,rs=o; out[ra]=64-R(rs).bit_length()
    elif name=="cnttzd": ra,rs=o; v=R(rs); out[ra]=64 if v==0 else (v&-v).bit_length()-1
    elif name=="cnttzw": ra,rs=o; v=R(rs)&0xFFFFFFFF; out[ra]=32 if v==0 else (v&-v).bit_length()-1
    elif name=="popcntd": ra,rs=o; out[ra]=bin(R(rs)).count("1")
    elif name=="popcntw": ra,rs=o; v=R(rs); out[ra]=(bin(v>>32).count("1")<<32)|bin(v&0xFFFFFFFF).count("1")
    elif name=="popcntb": ra,rs=o; out[ra]=int.from_bytes(bytes(bin(b).count("1") for b in R(rs).to_bytes(8,"big")),"big")
    elif name=="cmpb": ra,rs,rb=o; out[ra]=int.from_bytes(bytes(0xFF if p==q else 0 for p,q in zip(R(rs).to_bytes(8,"big"),R(rb).to_bytes(8,"big"))),"big")
    elif name in ("cmp","cmpl","cmpi","cmpli"):
        bf,l,ra,k=o
        if l!=1: return None
        if name=="cmp": setcr(bf,s64(R(ra)),s64(R(k)))
        elif name=="cmpl": setcr(bf,R(ra),R(k))
        elif name=="cmpi": setcr(bf,s64(R(ra)),k)
        else: setcr(bf,R(ra),k)
    elif name in ("td","tdi"):
        to,ra,k=o; a=R(ra); b=R(k) if name=="td" else k&M64
        trap=bool((to&16 and s64(a)<s64(b)) or (to&8 and s64(a)>s64(b)) or (to&4 and a==b) or (to&2 and a<b) or (to&1 and a>b))
    elif name in ("moduw","modsw"):
        rt,ra,rb=o; a=R(ra)&0xFFFFFFFF; b=R(rb)&0xFFFFFFFF
        if name=="modsw": a=((a^0x80000000)-0x80000000); b=((b^0x80000000)-0x80000000)
        if not(b==0 or (name=="modsw" and a==-(1<<31) and b==-1)): out[rt]=(a-div(a,b)*b)&0xFFFFFFFF      # the upper half is undefined
    elif name=="isel":
        rt,ra,rb,bc=o; out[rt]=(R(ra) if ra else 0) if (cr>>(31-bc))&1 else R(rb)
    else: return None
    return out,x,cr,w,trap
n=bad=ref=second=only64=floats=vectors=0
vsx=0
alone=set()          # the lines that QEMU does not run
for line in open(sys.argv[1]):
    p=line.rstrip("\n").split("\t"); n+=1
    if p[4]!="OK": ref+=1; continue
    text=p[0]; name=text.split()[0]; base=name.rstrip(".")
    if (base[0]=="f" or base[:2]=="lf" or base[:3]=="stf" or base in ("mffs","mtfsf","mtfsfi","mtfsb0","mtfsb1","mcrfs")) and name not in ("lfd","lfdu","lfdx","lfdux","stfd","stfdu","stfdx","stfdux","fmr","lfs","lfsx"): floats+=1; continue      # the floating-point facility: float_ppc.py asks QEMU about it, on a model that has it
    if base[:2] in ("xs","xv","xx") or base[:5] in ("mtvsr","mfvsr","lxvw4","lxvd2","stxvw","stxvd","lxsiw","stxsi"): vsx+=1; continue          # VSX: QEMU cannot switch it on here; tests/test_ppc_vsx.rex
    if (base[0]=="v" or base[:2]=="lv" or base[:3]=="stv" or base in ("mfvscr","mtvscr")): vectors+=1; continue          # the vector facility (dev70): this interface of QEMU has no vector registers; vector_ppc.py asks QEMU with a small program
    regs_in=[int(v,16) for v in p[2].split()]; xer_in=int(p[3],16)
    want=[int(v,16) for v in p[5].split()]; known=[int(v,16) for v in p[6].split()]; known[34]=int(p[11],16)
    xer_out=int(p[7],16); xer_known=int(p[8],16); pc_out=int(p[9],16)
    msg=[]
    # ---- the second model ----
    b=book(text,regs_in,xer_in)
    if b:
        second+=1; ca,ov,sets_ov,fam=b
        if fam not in ("add","subf","neg") and bool(xer_out&CA)!=bool(ca): msg.append("CA %d, the book %d"%(bool(xer_out&CA),ca))
        if sets_ov and bool(xer_out&OV)!=bool(ov): msg.append("OV %d, the book %d"%(bool(xer_out&OV),ov))
    if name.endswith(".") and (known[34]>>28)==0xF:
        second+=1; ops=text.split()[1].split(","); dest=int(ops[0]); v=s64(want[dest])
        if base in ("stwcx","stdcx","stbcx","sthcx"): pass
        else:
            e=(8 if v<0 else 4 if v>0 else 2)|(1 if xer_out&SO else 0)
            if (want[34]>>28)!=e: msg.append("CR0 %x, the book %x"%(want[34]>>28,e))
    if base.rstrip("l") in ("bclr","bcctr"):
        second+=1; t=regs_in[32 if "lr" in base else 33]&~3
        if pc_out not in (CODE+4,t): msg.append("pc %x is neither the next instruction nor %x"%(pc_out,t))
    # ---- QEMU ----
    u.mem_write(CODE,bytes.fromhex(p[1])+bytes(60)); u.mem_write(SCRATCH,init); u.ctl_remove_cache(CODE,CODE+64)
    u.reg_write(UC_PPC_REG_0,xer_in); one(CODE+0x100)
    f_in=[int(v,16) for v in p[12].split()] if len(p)>14 else []; f_want=[int(v,16) for v in p[13].split()] if len(p)>14 else []; f_known=[int(v,16) for v in p[14].split()] if len(p)>14 else []
    for r,v in zip(R,regs_in): u.reg_write(r,v)
    trap[0]=0; err=one(CODE)
    got=[u.reg_read(r) for r in R]; pc=u.reg_read(UC_PPC_REG_PC)
    mf=modelF(text,regs_in,f_in,init) if f_in else None
    if mf:
        only64+=1; alone.add(n); o,of,wr=mf
        for i in range(34):
            e=o.get(i,regs_in[i])
            if (want[i]^e)&known[i]: msg.append("%s %x, the book %x"%(names[i],want[i],e))
        if (want[34]^regs_in[34])&known[34]: msg.append("cr changed")
        for i in range(32):
            e=of.get(i,f_in[i])
            if (f_want[i]^e)&f_known[i]: msg.append("f%d %x, the model %x"%(i,f_want[i],e))
            if i in of and f_known[i]!=M64: msg.append("f%d is not known in full after it was loaded from known bytes"%i)
        if pc_out!=CODE+4: msg.append("pc %x"%pc_out)
        mem=bytearray(init)
        for a,d in wr: mem[a-SCRATCH:a-SCRATCH+len(d)]=d
        ours=bytearray(init)
        for w in p[10].rstrip("-").split(","):
            if w:
                a,d=w.split(":"); a=int(a,16)-SCRATCH; d=bytes.fromhex(d); ours[a:a+len(d)]=d
        if ours!=mem: msg.append("memory differs from the model")
        if msg:
            bad+=1
            if bad<=30: print(text+": "+"; ".join(msg))
        continue
    m64=model64(text,regs_in,xer_in,regs_in[34],init)
    if trap[0] or (m64 and base in ("cmp","cmpl","cmpi","cmpli")):          # not an instruction of QEMU's processor: the book alone
        only64+=1
        alone.add(n)
        if not m64: msg.append("QEMU does not run it and the second model does not know it")
        else:
            o,xb,cr,wr,tr=m64
            if tr: msg.append("the book says it traps")
            for i in range(34):
                e=o.get(i,regs_in[i])
                if i in o or known[i]==M64:
                    if (want[i]^e)&known[i]: msg.append("%s %x, the book %x"%(names[i],want[i],e))
            kc=known[34]&(0x0fffffff if name.endswith(".") else 0xffffffff)      # CR0 of a dot form is checked above
            if (want[34]^cr)&kc: msg.append("cr %x, the book %x"%(want[34],cr))
            for bit,v in xb.items():
                if bool(xer_out&bit)!=bool(v): msg.append("xer bit %x is %d, the book %d"%(bit,bool(xer_out&bit),v))
            mem=bytearray(init)
            for a,d in wr: mem[a-SCRATCH:a-SCRATCH+len(d)]=d
            ours=bytearray(init)
            for w in p[10].rstrip("-").split(","):
                if w:
                    a,d=w.split(":"); a=int(a,16)-SCRATCH; d=bytes.fromhex(d); ours[a:a+len(d)]=d
            if ours!=mem: msg.append("memory differs from the book")
        if msg:
            bad+=1
            if bad<=30: print(text+": "+"; ".join(msg)+"   in "+p[2]+" xer "+p[3])
        continue
    if err and err.errno not in (UC_ERR_FETCH_UNMAPPED,): msg.append("QEMU error %s"%err)
    trap[0]=0; one(CODE+0x200); x=u.reg_read(UC_PPC_REG_0)
    narrow_cr0=True
    if name.endswith("."):
        ops=text.split()[1].split(","); v=want[int(ops[0])]
        narrow_cr0=(base in ("stwcx","stdcx","stbcx","sthcx")) or (((v&0xffffffff)^0x80000000)-0x80000000)&M64==v
    for i in range(35):
        k=known[i]
        if i==34 and not narrow_cr0: k&=0x1fffffff
        if i==34 and name.endswith(".") and b and b[2] and bool(xer_out&OV)!=bool(xer_out&OV32): k&=0xefffffff      # SO follows the overflow of the mode
        if base=="mfspr" and text.endswith(",1"): k&=~(OV32|CA32)
        if (want[i]^got[i])&k: msg.append("%s %x, QEMU %x (of %x)"%(names[i],want[i],got[i],k))
    if b:      # QEMU's CA and OV are those of bit 32
        ca,ov,sets_ov,fam=b
        if fam not in ("add","subf","neg") and bool(xer_out&CA32)!=bool(x&CA): msg.append("CA32 %d, QEMU's CA in 32-bit mode %d"%(bool(xer_out&CA32),bool(x&CA)))
        if sets_ov and bool(xer_out&OV32)!=bool(x&OV): msg.append("OV32 %d, QEMU's OV in 32-bit mode %d"%(bool(xer_out&OV32),bool(x&OV)))
        if sets_ov and bool(xer_out&OV)==bool(xer_out&OV32) and (xer_out^x)&SO: msg.append("SO differs")
    else:
        k=xer_known&(SO|OV|CA)
        if (xer_out^x)&k: msg.append("xer %x, QEMU %x (of %x)"%(xer_out&k,x&k,k))
    counts=base.rstrip("la") in ("bc","bclr") and not (int(text.split()[1].split(",")[0])&4)
    c1=(regs_in[33]-1)&M64
    if counts and (c1!=0)!=((c1&0xffffffff)!=0): pass
    elif (pc^pc_out)&0xffffffff: msg.append("pc %x, QEMU %x"%(pc_out,pc))
    mem=bytearray(init)
    for w in p[10].rstrip("-").split(","):
        if w:
            a,d=w.split(":"); a=int(a,16)-SCRATCH; d=bytes.fromhex(d); mem[a:a+len(d)]=d
    m=u.mem_read(SCRATCH,SIZE)
    if m!=mem:
        i=next(i for i in range(SIZE) if m[i]!=mem[i]); msg.append("memory +%x is %02x, QEMU %02x"%(i,mem[i],m[i]))
    if msg:
        bad+=1
        if bad<=30: print(text+": "+"; ".join(msg)+"   in "+p[2]+" xer "+p[3])
print("%d ppc64 instructions: %d compared with QEMU, %d that QEMU does not run compared with the second model, %d of the floating-point facility left to float_ppc.py, %d of the vector facility left to vector_ppc.py, %d of VSX left to test_ppc_vsx.rex, %d refused here; %d further checks against the book; %d differences"%(n,n-ref-only64-floats-vectors-vsx,only64,floats,vectors,vsx,ref,second,bad))
if len(sys.argv)>2: open(sys.argv[2],"w").write(" ".join(str(i) for i in sorted(alone)))          # for ghidra_ppc.py
sys.exit(bad!=0)
