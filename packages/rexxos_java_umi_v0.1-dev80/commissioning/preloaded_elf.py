"""Cold preloaded ELF witness; not a CPU/device or restored heap snapshot.
Architecture Tom Dyer. Implementation ChatGPT.
"""
import hashlib
import os
from pathlib import Path
import struct
import subprocess

def prepare(elf_path, out, ram_mib):
    data=elf_path.read_bytes()
    if data[:7]!=b"\x7fELF\x02\x01\x01":
        raise ValueError("expected little-endian ELF64")
    etype,machine=struct.unpack_from("<HH",data,16)
    entry,phoff=struct.unpack_from("<QQ",data,24)
    entsize,count=struct.unpack_from("<HH",data,54)
    if etype!=2 or machine!=62 or entsize!=56 or not count or phoff+entsize*count>len(data):
        raise ValueError("unexpected ELF executable header")
    size=ram_mib*1048576
    segments=[]
    for i in range(count):
        t,flags,off,vaddr,paddr,filesz,memsz,align=struct.unpack_from("<IIQQQQQQ",data,phoff+i*entsize)
        if t!=1: continue
        if vaddr!=paddr or paddr<4*1048576 or filesz>memsz or off+filesz>len(data) or paddr+memsz>size:
            raise ValueError("unsupported ELF load extent")
        if any(paddr<b and a<paddr+memsz for a,b,*_ in segments):
            raise ValueError("overlapping ELF loads")
        segments.append((paddr,paddr+memsz,off,filesz,flags))
    if not any(a<=entry<b and flags&1 for a,b,off,n,flags in segments) or entry>=2**32:
        raise ValueError("entry not in executable load")
    # The new sparse file is initially zero, including every BSS byte.
    template=out/"guest-ram-preloaded.bin"
    with template.open("xb") as f:
        f.truncate(size)
        for a,b,off,n,flags in segments:
            f.seek(a); f.write(data[off:off+n])
        f.flush(); os.fsync(f.fileno())
    template.chmod(0o400)
    # Only this one small ELF is supplied to -kernel. The existing Multiboot
    # entry receives EAX/EBX intact. Jump clobbers EDX only, not boot arguments.
    # Bootstrap at 2 MiB, outside all original PT_LOAD ranges.
    asm=out/"preload-jump.S"
    asm.write_text(f"""
.section .multiboot,"a",@progbits
.align 4
.long 0x1badb002, 0x00000003, -(0x1badb002+0x00000003)
.section .text,"ax",@progbits
.code32
.global _start
_start:
    mov ${entry:#x}, %edx
    jmp *%edx
.section .note.GNU-stack,"",@progbits
""")
    script=out/"preload-jump.ld"
    script.write_text("""ENTRY(_start)
PHDRS { text PT_LOAD FLAGS(5); }
SECTIONS {
 . = 2M;
 .multiboot : { KEEP(*(.multiboot)) } :text
 .text : { *(.text) } :text
 /DISCARD/ : { *(.note*) *(.comment) }
}
""")
    obj=out/"preload-jump.o"; stub=out/"preload-jump.elf"
    subprocess.run([os.environ.get("CXX","g++"),"-m32","-c",str(asm),"-o",str(obj)],check=True,timeout=30)
    subprocess.run([os.environ.get("LD","ld"),"-m","elf_i386","-T",str(script),"-o",str(stub),str(obj)],check=True,timeout=30)
    # Refuse a linker layout that would overwrite the original image.
    b=stub.read_bytes()
    ph=struct.unpack_from("<I",b,28)[0]
    es,n=struct.unpack_from("<HH",b,42)
    if b[:7]!=b"\x7fELF\x01\x01\x01" or es!=32 or n!=1:
        raise ValueError("unexpected trampoline ELF")
    t,off,vaddr,paddr,fs,ms,flags,align=struct.unpack_from("<IIIIIIII",b,ph)
    if t!=1 or not (2*1048576<=paddr<paddr+ms<=4*1048576) or fs>ms:
        raise ValueError("unexpected trampoline load range")
    print(f"Preloaded {len(segments)} ELF segments; entry 0x{entry:x}; separate bootstrap {stub}",flush=True)
    return template,stub
