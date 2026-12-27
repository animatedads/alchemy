"""Seeded output witnesses. Python integer formatting is an independent oracle.
No user program is compiled; rexx witness.rex executes the generated source.
"""
import random, subprocess, tempfile
from pathlib import Path
r = random.Random(20261227)
types = [("signed char","hh",8,True),("unsigned char","hh",8,False),
         ("short","h",16,True),("unsigned short","h",16,False),
         ("int","",32,True),("unsigned int","",32,False),
         ("long","l",64,True),("unsigned long","l",64,False),
         ("long long","ll",64,True),("unsigned long long","ll",64,False)]
def literal(v, signed, bits, modifier):
    suffix = ("LL" if modifier=="ll" else "L" if modifier=="l" else "") + ("" if signed else "U")
    if signed and v == -(1 << (bits-1)):
        return f"(-{(1 << (bits-1))-1}{suffix}-1)"
    return f"{v}{suffix}"
def expected(v, code, flags, width, precision):
    sign = "-" if v<0 else "+" if "+" in flags else " " if " " in flags else ""
    digits = format(abs(v), {"d":"d","u":"d","x":"x","X":"X","o":"o"}[code])
    if precision == 0 and v == 0: digits = ""
    if precision is not None: digits = digits.rjust(precision,"0")
    pre = ""
    if "#" in flags:
        if code in "xX" and v: pre = "0"+code
        if code == "o" and not digits.startswith("0"): pre="0"
    core=sign+pre+digits
    if "-" in flags: return core.ljust(width)
    if "0" in flags and precision is None:
        return sign+pre+digits.rjust(max(len(digits),width-len(sign+pre)),"0")
    return core.rjust(width)
lines=["int main(){"]
outputs=[]
for typ, mod, bits, signed in types:
    lo=-(1<<(bits-1)) if signed else 0
    hi=(1<<(bits-1))-1 if signed else (1<<bits)-1
    values=[lo,hi,0,1]+[r.randint(lo,hi) for _ in range(16)]
    for ix,v in enumerate(values):
        code="d" if signed else ["u","x","X","o"][ix%4]
        flags=r.choice(["","0","-","+"," ","+0","-0"]) if signed else r.choice(["","0","-","#","0#","-#"] if code!="u" else ["","0","-"])
        width=r.randint(0,25); precision=r.choice([None,0,1,4,12,23])
        fmt="%"+flags+str(width)+(f".{precision}" if precision is not None else "")+mod+code
        exp=expected(v,code,flags,width,precision)
        arg=f"({typ})({literal(v,signed,bits,mod)})"
        if ix%3==0:
            fmt="%"+flags+"*"+(".*" if precision is not None else "")+mod+code
            arg=f"{width},"+(f"{precision}," if precision is not None else "")+arg
        n=len(outputs)+1
        lines.append(f'if(printf("{fmt}|",{arg})!={len(exp)+1}) return {n};')
        outputs.append(exp+"|")
lines.append("return 0;}")
with tempfile.TemporaryDirectory() as td:
    p=Path(td)/"p.c"; p.write_text("\n".join(lines))
    o=subprocess.run(["rexx","witness.rex",str(p)],capture_output=True,text=True,timeout=90)
    assert o.returncode==0,(o.stdout,o.stderr)
    fields=o.stdout.strip().split("\t")
    assert fields[:2]==["RETURN","0"],fields[:2]
    got=bytes.fromhex(fields[2]).decode().split("|")[:-1]
    want=[x[:-1] for x in outputs]
    assert len(got)==len(want),(len(got),len(want))
    for i,(a,b) in enumerate(zip(got,want)):
        assert a==b,(i,lines[i+1],a,b)
print(f"GENERATED_FORMAT {len(outputs)} cases, 0 failures (seed 20261227; Python arithmetic oracle)")
