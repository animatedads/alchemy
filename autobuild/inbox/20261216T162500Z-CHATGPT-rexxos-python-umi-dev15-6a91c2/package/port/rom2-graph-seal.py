#!/usr/bin/env python3
"""Offline seal for independently mapped native provider and CPython consumer."""
import hashlib,json,pathlib,struct,subprocess,sys
API={"PyModule_Create2","PyLong_AsUnsignedLongLong","PyLong_FromUnsignedLongLong","PyErr_Occurred","Py_BuildValue"}
PROVIDER={"counter_push","counter_total","counter_count","counter_seed","counter_reset"}
CAP=2<<20
CONTRACT={
 "umi_counter":[(0x102000000,5),(0x102200000,4),(0x103000000,6)],
 "counter-native":[(0x102400000,5),(0x102600000,4),(0x103200000,6)]
}
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def nm(*args):return subprocess.check_output(["nm",*map(str,args)],text=True)
def functions(path,names,lo,hi):
    found={}
    for line in nm("-g","--defined-only",path).splitlines():
        f=line.split()
        if len(f)==3 and f[2] in names and f[1]=="T":
            addr=int(f[0],16)
            if f[2] in found or not lo<=addr<hi:raise ValueError("invalid export "+f[2])
            found[f[2]]=addr
    if set(found)!=names or len(set(found.values()))!=len(names):raise ValueError("incomplete export table")
    return found
def bind(core,provider,obj,dest):
    imports={line.split()[-1] for line in nm("-u",obj).splitlines() if line.strip()}
    if imports!=API|PROVIDER:raise ValueError("unexpected import closure")
    symbols=functions(core,API,0x400000,40<<20)|functions(provider,PROVIDER,0x102400000,0x102600000)
    dest.write_text("".join(f"{k} = 0x{v:x};\n" for k,v in sorted(symbols.items())))
    print("Offline API/provider imports:",symbols)
def extract(elf,out,name):
    b=elf.read_bytes()
    if len(b)<64 or b[:16]!=b"\x7fELF\x02\x01\x01"+b"\x00"*9:raise ValueError("ELF identity")
    _,typ,machine,version,entry,phoff,shoff,flags,ehsize,phentsize,phnum,shentsize,shnum,shstr=struct.unpack_from("<16sHHIQQQIHHHHHH",b)
    rows=CONTRACT[name]
    if (typ,machine,version,entry,ehsize,phentsize,phnum)!=(2,62,1,rows[0][0],64,56,3) or phoff+3*56>len(b):raise ValueError("ELF declaration")
    segments=[]
    for i,(addr,prot) in enumerate(rows):
        t,p,off,v,paddr,filesz,memsz,align=struct.unpack_from("<IIQQQQQQ",b,phoff+i*56)
        if (t,p,v,paddr)!=(1,prot,addr,addr) or not 0<filesz<=memsz<=CAP or off+filesz>len(b) or (i<2 and filesz!=memsz):raise ValueError("bad segment")
        fname=("provider-" if name=="counter-native" else "")+("text.bin","const.bin","state.bin")[i]
        data=b[off:off+filesz];(out/fname).write_bytes(data)
        segments.append(dict(file=fname,gpa=hex(addr),flags=prot,file_bytes=filesz,memory_bytes=memsz,capacity=CAP,sha256=hashlib.sha256(data).hexdigest()))
    if nm("-u",elf).strip() or "There are no relocations in this file." not in subprocess.check_output(["readelf","-rW",elf],text=True):raise ValueError("unclosed ELF")
    return {"id":name,"version":"1","elf":elf.name,"elf_sha256":sha(elf),"segments":segments}
def seal(core,corebin,provider,extension,out):
    lib=extract(provider,out,"counter-native")
    lib["requires"]=[]
    lib["exports"]=functions(provider,PROVIDER,0x102400000,0x102600000)
    mod=extract(extension,out,"umi_counter")
    mod["requires"]=[{"id":lib["id"],"version":lib["version"],"elf_sha256":lib["elf_sha256"]}]
    mod["imports"]={"cpython":functions(core,API,0x400000,40<<20),"counter-native":lib["exports"]}
    m={"schema":"pyumi.rom2.graph/1","root":"umi_counter","cpython":"3.13.5","core_elf_sha256":sha(core),"core_bin_sha256":sha(corebin),"packages":[mod,lib]}
    (out/"ROM2.json").write_text(json.dumps(m,indent=2,sort_keys=True)+"\n")
    print(json.dumps(m,indent=2,sort_keys=True))
if __name__=="__main__":
    op,*paths=sys.argv[1:]
    if op=="bind":bind(*map(pathlib.Path,paths))
    elif op=="seal":seal(*map(pathlib.Path,paths))
    else:raise SystemExit("bind or seal")
