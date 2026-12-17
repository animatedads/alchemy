#!/usr/bin/env python3
"""Graph contract fixtures: independent package identities, pins and dependency order."""
import copy,hashlib,json,pathlib,shutil,sys,tempfile
from rom2_graph import resolve
guest,src,other=map(pathlib.Path,sys.argv[1:])
manifest=json.loads((src/"ROM2.json").read_text())
def pin(root):return hashlib.sha256((root/"ROM2.json").read_bytes()).hexdigest()
trusted=pin(src) # Test fixture only. Production supplies an independently trusted pin.
m,segments,order=resolve(src,guest,trusted)
assert order==["counter-native","umi_counter"] and len(segments)==6
print("PASS dependency order",order)
def reject(path,g,needle):
    try:resolve(path,g,pin(path))
    except (ValueError,KeyError,FileNotFoundError) as e:
        assert needle in str(e),(needle,e)
        print("PASS prelaunch graph refusal:",needle)
    else:raise AssertionError("accepted "+needle)
reject(src,other,"core pin/schema mismatch")
with tempfile.TemporaryDirectory() as d:
    root=pathlib.Path(d)/"graph";shutil.copytree(src,root)
    f=root/"ROM2.json"
    def write(m):f.write_text(json.dumps(m))
    def denial(mut,needle):
        m=copy.deepcopy(manifest);mut(m);write(m);reject(root,guest,needle);write(manifest)
    write(dict(manifest,packages=manifest["packages"][::-1]))
    assert resolve(root,guest,pin(root))[2]==order
    print("PASS manifest record ordering independent")
    write(manifest)
    denial(lambda m:m["packages"].pop(),"missing graph package")
    denial(lambda m:m["packages"].append(m["packages"][0]),"duplicate graph package")
    denial(lambda m:m["packages"][0]["requires"][0].update(version="2"),"dependency version/digest mismatch")
    denial(lambda m:m["packages"][0]["requires"][0].update(elf_sha256="0"*64),"dependency version/digest mismatch")
    denial(lambda m:m["packages"][1]["requires"].append({k:m["packages"][0][k] for k in ("id","version","elf_sha256")}),"dependency cycle")
    denial(lambda m:m["packages"][0]["imports"]["counter-native"].update(counter_push=0x102400001),"provider import mismatch")
    denial(lambda m:m["packages"][1]["segments"][0].update(gpa="0x102000000"),"graph slot shape")
    denial(lambda m:m["packages"][1]["segments"][0].update(file="../provider-text.bin"),"graph slot shape")
    for n in manifest["packages"]:
        for name in [n["elf"]]+[s["file"] for s in n["segments"]]:
            p=root/name;b=p.read_bytes();p.write_bytes(bytes([b[0]^1])+b[1:])
            reject(root,guest,("graph ELF pin mismatch" if name.endswith(".elf") else "graph segment pin mismatch"))
            p.write_bytes(b)
    print("PASS exact graph restoration",resolve(root,guest,pin(root))[2])

    # A coherent rewrite still fails the original external manifest pin.
    write(dict(manifest,root="umi_counter",extra="changed"))
    try:resolve(root,guest,trusted)
    except ValueError as e:
        assert str(e)=="graph manifest pin mismatch"
        print("PASS externally pinned manifest rejects coherent rewrite")
    else:raise AssertionError("accepted altered manifest")
    for invalid in (None,"","a"*63,"G"*64):
        try:resolve(root,guest,invalid)
        except ValueError as e:assert str(e)=="invalid graph manifest pin"
        else:raise AssertionError("accepted invalid pin")
    print("PASS invalid manifest pins rejected")
