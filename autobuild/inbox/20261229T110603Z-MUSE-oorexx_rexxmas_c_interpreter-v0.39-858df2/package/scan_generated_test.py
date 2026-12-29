"""Deterministic generated source-only scan oracle; no native C compiler.
Expected values are computed in Python from independently selected integers.
Runs both guest stdin and guest string variants against one Bench process.
"""
import json, random, subprocess

rng = random.Random(20261226)
p = subprocess.Popen(["rexx", "bench_api.rex"], stdin=subprocess.PIPE,
                     stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
n = 0
def call(op, **kwargs):
    global n
    n += 1
    p.stdin.write(json.dumps({"id": n, "op": op, **kwargs}) + "\n")
    p.stdin.flush()
    line = p.stdout.readline()
    if not line:
        raise AssertionError("API stopped: " + p.stderr.read())
    r = json.loads(line)
    assert r["ok"] and r["id"] == n, r
    return r["data"]

def lit(v, signed, bits):
    suffix = ("LL" if bits == 64 else "") if signed else ("ULL" if bits == 64 else "U")
    if signed and v == -(1 << (bits-1)):
        return f"(-{(1 << (bits-1))-1}{suffix}-1)"
    return f"{v}{suffix}"

cases = 0
try:
    for typ, mod, bits, signed in [
        ("signed char","hh",8,True), ("unsigned char","hh",8,False),
        ("short","h",16,True), ("unsigned short","h",16,False),
        ("int","",32,True), ("unsigned int","",32,False),
        ("long","l",64,True), ("unsigned long","l",64,False),
        ("long long","ll",64,True), ("unsigned long long","ll",64,False),
    ]:
        lo, hi = (-(1 << (bits-1)), (1 << (bits-1))-1) if signed else (0,(1 << bits)-1)
        values = [lo, hi, 0, 1] + [rng.randint(lo,hi) for _ in range(12)]
        for ix, value in enumerate(values):
            spec = "d" if signed else ["u","x","o"][ix % 3]
            spelling = str(value) if spec in ("d","u") else ("0x"+format(value,"x") if spec=="x" else format(value,"o"))
            # Exercise an exact width as well as unrestricted numeric input.
            width = str(len(spelling)) if ix % 2 else ""
            fmt = "%"+width+mod+spec
            mode = "sscanf" if ix % 2 else "scanf"
            stdin = " \t"+spelling+"!"
            scan = f'{mode}("{stdin.replace(chr(9),chr(92)+"t")}","{fmt}",&x)' if mode=="sscanf" else f'scanf("{fmt}",&x)'
            source = f'int main(){{{typ} x=0;int n={scan};return n==1 && x=={lit(value,signed,bits)};}}'
            dialect = "aix-openxl" if ix%3==0 else "iso"
            call("open", source=source, input=stdin, dialect=dialect)
            r=call("finish")
            assert r["status"]=="RETURN" and r["result"]=="1",(source,stdin,r)
            cases+=1
        for value in (hi+1, lo-1) if signed else (hi+1,):
            spec="d" if signed else "u"
            source=f'int main(){{{typ} x=0;return scanf("%{mod}{spec}",&x);}}'
            call("open", source=source, input=str(value))
            r=call("finish")
            assert r["status"]=="REFUSE" and "UB_CONVERSION_RANGE:" in r["result"],(source,value,r)
            cases+=1
    print(f"GENERATED_SCAN {cases} cases, 0 failures (seed 20261226; arithmetic oracle, no compiler)")
finally:
    p.stdin.close()
    p.wait(timeout=15)
    assert p.returncode==0,p.stderr.read()
