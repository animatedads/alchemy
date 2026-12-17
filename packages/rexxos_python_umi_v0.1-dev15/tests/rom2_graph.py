"""Commissioning-only ROM2 graph resolver; production parent remains UmiNativeHost."""
import hashlib,hmac,json,struct
CAP=2<<20
API={"PyModule_Create2","PyLong_AsUnsignedLongLong","PyLong_FromUnsignedLongLong","PyErr_Occurred","Py_BuildValue"}
EXPORTS={"counter_push","counter_total","counter_count","counter_seed","counter_reset"}
CONTRACT={
 "umi_counter":[("text.bin",0x102000000,5),("const.bin",0x102200000,4),("state.bin",0x103000000,6)],
 "counter-native":[("provider-text.bin",0x102400000,5),("provider-const.bin",0x102600000,4),("provider-state.bin",0x103200000,6)]
}
def require(ok,message):
    if not ok:raise ValueError(message)
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def unique(pairs):
    result={}
    for k,v in pairs:
        require(k not in result,"duplicate graph JSON key")
        result[k]=v
    return result
def resolve(root,guest,manifest_sha256):
    # The caller obtains this pin from its trusted provisioning configuration.
    require(isinstance(manifest_sha256,str) and len(manifest_sha256)==64
            and all(c in "0123456789abcdef" for c in manifest_sha256),"invalid graph manifest pin")
    raw=(root/"ROM2.json").read_bytes()
    require(hmac.compare_digest(hashlib.sha256(raw).hexdigest(),manifest_sha256),
            "graph manifest pin mismatch")
    m=json.loads(raw,object_pairs_hook=unique)
    require((m["schema"],m["root"],m["cpython"],m["core_bin_sha256"])==("pyumi.rom2.graph/1","umi_counter","3.13.5",sha(guest)),"ROM2 graph core pin/schema mismatch")
    nodes={}
    for n in m["packages"]:
        k=n["id"]
        require(k in CONTRACT and k not in nodes,"unknown/duplicate graph package")
        require(n["version"]=="1","graph ABI version")
        nodes[k]=n
    require(set(nodes)==set(CONTRACT),"missing graph package")
    # Dependency traversal is independent of manifest array order.
    visiting=set();done=set();order=[]
    def visit(k):
        require(k not in visiting,"graph dependency cycle")
        if k in done:return
        visiting.add(k);seen=set()
        for req in nodes[k]["requires"]:
            p=req["id"]
            require(p in nodes and p not in seen,"missing/duplicate graph dependency")
            seen.add(p)
            require((req["version"],req["elf_sha256"])==(nodes[p]["version"],nodes[p]["elf_sha256"]),"graph dependency version/digest mismatch")
            visit(p)
        visiting.remove(k);done.add(k);order.append(k)
    visit(m["root"])
    require(done==set(nodes),"unreachable graph package")
    mod,lib=nodes["umi_counter"],nodes["counter-native"]
    require([x["id"] for x in mod["requires"]]==["counter-native"] and lib["requires"]==[],"graph dependency shape")
    require(mod["imports"]["counter-native"]==lib["exports"] and set(lib["exports"])==EXPORTS,"graph provider import mismatch")
    require(len(set(lib["exports"].values()))==5 and all(type(v) is int and 0x102400000<=v<0x102600000 for v in lib["exports"].values()),"graph provider export range")
    require(set(mod["imports"])=={"cpython","counter-native"} and set(mod["imports"]["cpython"])==API and all(type(v) is int and 0x400000<=v<40<<20 for v in mod["imports"]["cpython"].values()),"graph core import shape")
    segments=[]
    for k in order:
        n=nodes[k];require(n["elf"]==k+".elf","graph ELF identity")
        ep=root/n["elf"];require(sha(ep)==n["elf_sha256"],"graph ELF pin mismatch: "+k)
        elf=ep.read_bytes();require(len(elf)>=64 and elf[:16]==b"\x7fELF\x02\x01\x01"+b"\x00"*9,"graph ELF identity")
        _,typ,machine,version,entry,phoff,_,_,ehsize,phentsize,phnum,*_=struct.unpack_from("<16sHHIQQQIHHHHHH",elf)
        rows=CONTRACT[k];require((typ,machine,version,entry,ehsize,phentsize,phnum)==(2,62,1,rows[0][1],64,56,3) and phoff+3*56<=len(elf),"graph ELF declaration")
        require(len(n["segments"])==3,"graph slot count")
        for i,(seg,(name,addr,flags)) in enumerate(zip(n["segments"],rows)):
            require((seg["file"],int(seg["gpa"],16),seg["flags"],seg["capacity"])==(name,addr,flags,CAP),"graph slot shape")
            require(0<seg["file_bytes"]<=seg["memory_bytes"]<=CAP,"graph slot extent")
            t,p,off,v,pa,filesz,memsz,_=struct.unpack_from("<IIQQQQQQ",elf,phoff+i*56)
            require((t,p,v,pa,filesz,memsz)==(1,flags,addr,addr,seg["file_bytes"],seg["memory_bytes"]) and off+filesz<=len(elf) and (flags==6 or filesz==memsz),"graph ELF segment mismatch")
            payload=root/name
            require(payload.stat().st_size==filesz and sha(payload)==seg["sha256"] and payload.read_bytes()==elf[off:off+filesz],"graph segment pin mismatch: "+name)
            segments.append(seg)
    require(len({int(s["gpa"],16) for s in segments})==6,"graph overlapping slots")
    return m,segments,order
