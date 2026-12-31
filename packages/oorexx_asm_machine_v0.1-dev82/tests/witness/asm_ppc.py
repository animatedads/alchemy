# asm_ppc.py CASEFILE - the LLVM assembler as witness for the ppc64 assembler.
# Every line of the case file is assembled by llvm-mc for powerpc64 and the four bytes are compared.
# Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
import sys,subprocess,tempfile,os
rows=[l.rstrip("\n").split("\t") for l in open(sys.argv[1])]
d=tempfile.mkdtemp(); bad=0; n=0
src=os.path.join(d,"a.s"); obj=os.path.join(d,"a.o"); raw=os.path.join(d,"a.bin")
# each line alone in a block of 4096 bytes at the address the chip used, so that .+N and absolute targets mean the same
with open(src,"w") as f:
    for r in rows:
        t=r[0]
        if t.startswith(("mtfsb0. ","mtfsb1. ")): t=t.replace(". "," ",1); r.append("dot")      # LLVM has no dot form of these two: the plain form, and the last bit set
        f.write(" "+t+"\n .space 4092\n")
subprocess.run(["llvm-mc","-triple=powerpc64-unknown-linux-gnu","-mcpu=pwr9","-filetype=obj","-o",obj,src],check=True)
subprocess.run(["llvm-objcopy","-O","binary","-j",".text",obj,raw],check=True)
data=open(raw,"rb").read()
for i,r in enumerate(rows):
    n+=1; theirs=data[i*4096:i*4096+4].hex().upper()
    if r[-1]=="dot": theirs="%08X"%(int(theirs,16)|1)
    if theirs!=r[1].upper():
        bad+=1
        if bad<=40: print("%s: here %s, LLVM %s"%(r[0],r[1],theirs))
print("%d ppc64 instructions assembled by LLVM, %d differences"%(n,bad))
sys.exit(bad!=0)
