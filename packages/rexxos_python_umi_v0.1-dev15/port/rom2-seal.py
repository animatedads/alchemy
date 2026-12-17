#!/usr/bin/env python3
"""Offline exact-profile import binding and ELF verification, not a dynamic linker."""
import pathlib, subprocess, sys, struct, json, hashlib

API = {"PyModule_Create2", "PyLong_AsUnsignedLongLong", "PyLong_FromUnsignedLongLong", "PyErr_Occurred", "Py_BuildValue"}
DEPENDENCY = {"counter_push", "counter_total", "counter_count", "counter_seed", "counter_reset"}
CONTRACT = [(0x102000000, 5), (0x102200000, 4), (0x103000000, 6)]
CAP = 2 << 20

def nm(*args):
    return subprocess.check_output(["nm", *map(str,args)],text=True)
def bind(core, obj, destination):
    exports={}
    for line in nm("-g","--defined-only",core).splitlines():
        fields=line.split()
        if len(fields)==3 and fields[2] in API and fields[1]=="T":
            addr=int(fields[0],16)
            if not (0x400000 <= addr < 40<<20): raise ValueError("core address outside template")
            exports[fields[2]]=addr
    imports={line.split()[-1] for line in nm("-u",obj).splitlines() if line.strip()}
    if set(exports)!=API or imports-DEPENDENCY != API or imports & DEPENDENCY != DEPENDENCY:
        raise ValueError(f"unexpected dependency/API closure: {imports}; exports {exports}")
    destination.write_text("".join(f"{k} = 0x{v:x};\n" for k,v in sorted(exports.items())))
    print("Pinned import addresses:",exports)
def verify(core, corebin, elf, out):
    b=elf.read_bytes()
    if len(b)<64 or b[:16]!=b"\x7fELF\x02\x01\x01"+b"\x00"*9:
        raise ValueError("expected ELF64 little endian")
    _,typ,machine,version,entry,phoff,shoff,flags,ehsize,phentsize,phnum,shentsize,shnum,shstr=struct.unpack_from("<16sHHIQQQIHHHHHH",b)
    if (typ,machine,version,entry,ehsize,phentsize,phnum)!=(2,62,1,CONTRACT[0][0],64,56,3):
        raise ValueError("unexpected ELF declaration")
    segments=[]
    for i,(addr,prot) in enumerate(CONTRACT):
        t,p,off,v,paddr,filesz,memsz,align=struct.unpack_from("<IIQQQQQQ",b,phoff+i*56)
        if (t,p,v,paddr)!=(1,prot,addr,addr) or not 0<filesz<=memsz<=CAP or off+filesz>len(b):
            raise ValueError("unexpected segment")
        if i<2 and filesz!=memsz: raise ValueError("immutable segment has BSS")
        name=("text.bin","const.bin","state.bin")[i]
        data=b[off:off+filesz]
        (out/name).write_bytes(data)
        segments.append(dict(file=name,gpa=hex(addr),flags=prot,file_bytes=filesz,memory_bytes=memsz,capacity=CAP,sha256=hashlib.sha256(data).hexdigest()))
    if nm("-u",elf).strip(): raise ValueError("unresolved symbols")
    rel=subprocess.check_output(["readelf","-rW",elf],text=True)
    if "There are no relocations in this file." not in rel: raise ValueError("relocations remain")
    manifest={"schema":"pyumi.rom2.commissioning/1","module":"umi_counter","cpython":"3.13.5",
              "core_elf_sha256":hashlib.sha256(core.read_bytes()).hexdigest(),
              "core_bin_sha256":hashlib.sha256(corebin.read_bytes()).hexdigest(),
              "extension_elf_sha256":hashlib.sha256(b).hexdigest(),
              "dependency":"counter_dependency.a (statically closed into ROM image)",
              "segments":segments}
    (out/"ROM2.json").write_text(json.dumps(manifest,indent=2)+"\n")
    print(json.dumps(manifest,indent=2))
if __name__=="__main__":
    op,*paths=sys.argv[1:]
    if op=="bind":bind(*map(pathlib.Path,paths))
    elif op=="verify":verify(*map(pathlib.Path,paths))
    else:raise SystemExit("bind or verify required")
