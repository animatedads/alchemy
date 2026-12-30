#!/usr/bin/env python3
"""Builds the bank guest: the interpreter, its runner and the bank adapter as one Multiboot image.
Architecture: Tom Dyer. Implementation: ChatGPT (mi-pool-test.py of dev37); cut to the bank build and fitted to
dev39's runner by Claude (Opus 5.6).
"""
import os
from pathlib import Path
import shutil
import subprocess

FLAGS = "-U_FORTIFY_SOURCE -m64 -O2 -ffreestanding -fno-builtin -fno-exceptions -fno-rtti -fno-stack-protector -fno-pic -fno-pie -mno-red-zone -Wall -Wextra -Werror".split()

def build(base, work, heap_mib=64, bank_mode=False, fault_probe=False):
    if not isinstance(heap_mib,int) or not 4<=heap_mib<=64:
        raise ValueError('unsupported commissioning heap class')
    if not (base/"commissioning/emulator/runner.cpp").is_file():
        raise RuntimeError("Use published dev37 package from GitHub, including commissioning/emulator/runner.cpp; original zip is insufficient")
    shutil.copytree(base, work, dirs_exist_ok=True)
    work.chmod(0o700)  # copytree copies source directory mode
    out = work / "build" / "mi-pool"
    out.mkdir(parents=True, exist_ok=True)
    def run(*argv, **kw):
        return subprocess.run(argv, cwd=work, check=True, timeout=180, **kw)
    run("sh", "commissioning/prepare-binaries.sh")
    run("sha256sum", "-c", "commissioning/dev38-compiler-archives.sha256")
    up = work / "commissioning" / "upstream-r13938"
    subprocess.run(["sha256sum","-c","headers.sha256"], cwd=up, check=True, timeout=30)
    runner = (work / "commissioning/emulator/runner.cpp").read_text()
    arena = "arena[64*1024*1024]"
    if runner.count(arena)!=1:
        raise RuntimeError("Unexpected dev37 arena declaration")
    # Preserve the accepted 64 MiB source verbatim; other classes change only the arena.
    if heap_mib!=64:
        runner=runner.replace(arena,f"arena[{heap_mib}*1024*1024]")
    print(f"Interpreter arena reservation: {heap_mib} MiB",flush=True)
    old = 'long io(long nr,long fd,void* p,size_t n){long r;asm volatile("syscall":"=a"(r):"a"(nr),"D"(fd),"S"(p),"d"(n):"rcx","r11","memory");return r;}'
    new = 'long io(long nr,long fd,void* p,size_t n){return umi_wire_io(nr,fd,p,n);}'
    eof = 'unsigned char trailing;if(io(0,0,&trailing,1)!=0)return 21;'
    if runner.count(old)!=1 or runner.count(eof)!=1:
        raise RuntimeError("Unexpected dev37 runner source")
    runner = 'extern "C" long umi_wire_io(long,long,void*,__SIZE_TYPE__);\n' + runner.replace(old,new).replace(eof,'unsigned char trailing;if(!input(&trailing,1)||trailing!=0xa5)return 21;')
    if fault_probe:
        runner='extern "C" void umi_trace(const char*,__UINT64_TYPE__);\n'+runner
        stages=[
            ("umi::Heap heap;",'umi_trace("HEAP_BIND",sizeof arena); umi::Heap heap;'),
            ("umi::Activities a;",'umi_trace("HEAP_FREE",heap.available()); umi::Activities a;'),
            ("umi::Platform platform;",'umi_trace("PLATFORM_BIND",heap.available()); umi::Platform platform;'),
            ("for(auto p=__init_array_start;",'umi_trace("CONSTRUCTORS_BEGIN",heap.available()); for(auto p=__init_array_start;'),
            ("RXSTRING instore[2]",'umi_trace("CONSTRUCTORS_END",heap.available()); RXSTRING instore[2]'),
            ("int rc=RexxStart(",'umi_trace("REXX_START",heap.available()); int rc=RexxStart('),
            ("if(result.strlength>max_bytes",'umi_trace("REXX_RETURN",uint64_t(int64_t(rc))); umi_trace("HEAP_FREE_AFTER",heap.available()); if(result.strlength>max_bytes'),
            ("void terminal(int){",'void terminal(int code){umi_trace("NATIVE_TERMINATION",uint64_t(int64_t(code)));'),
        ]
        for old,new in stages:
            if runner.count(old)!=1: raise RuntimeError("Unexpected diagnostic runner source: "+old)
            runner=runner.replace(old,new)
    (out/"runner.cpp").write_text(runner)
    entry=Path(__file__).with_name("bank-entry.cpp").read_text()
    if fault_probe:
        entry='extern "C" void umi_fault_init();\n'+entry
        old='    init();'
        if entry.count(old)!=1: raise RuntimeError("Unexpected diagnostic entry")
        entry=entry.replace(old,'    umi_fault_init();\n    init();')
    (out/"entry.cpp").write_text(entry)
    cxx=os.environ.get("CXX","g++")
    ld=os.environ.get("LD","ld")
    objcopy=os.environ.get("OBJCOPY","objcopy")
    def compile_cpp(src, dest, *inc):
        run(cxx,*FLAGS,*inc,"-c",str(src),"-o",str(dest))
    compile_cpp(out/"entry.cpp",out/"entry.o")
    compile_cpp(out/"runner.cpp",out/"runner.o","-DUMI_BANK","-Iport","-Isrc",f"-I{up}/api",f"-I{up}/api/platform/unix")
    compile_cpp("port/NativeBoundary.cpp",out/"boundary.o","-Iport")
    boot="src/boot.S"
    if bank_mode:
        # Map only the 32 MiB of directional banks at 4 GiB.
        asm=(work/boot).read_text()
        changes=[
            ("$(3*4096/4)","$(4*4096/4)"),
            ("mov %eax, pdpt\n","mov %eax, pdpt\n    mov $(pd2+3), %eax\n    mov %eax, pdpt+32\n"),
            ("    mov %cr4, %eax\n","    mov $pd2, %ebx\n    mov $0x83, %eax\n    mov $16, %ecx\n3:  mov %eax, (%ebx)\n    movl $1, 4(%ebx)\n    add $0x200000, %eax\n    add $8, %ebx\n    loop 3b\n    mov %cr4, %eax\n"),
            ("pd: .skip 4096\n","pd: .skip 4096\npd2: .skip 4096\n"),
        ]
        for old,new in changes:
            # CR4 appears in both 32 and 64-bit blocks, but only eax in 32-bit.
            if asm.count(old)!=1: raise RuntimeError("Unexpected boot source: "+old)
            asm=asm.replace(old,new)
        boot=str(out/"bank-boot.S")
        Path(boot).write_text(asm)
    run(cxx,"-m64","-c",boot,"-o",str(out/"boot.o"))
    run(cxx,"-c","tests/native_full_image.S","-o",str(out/"image.o"))
    probe_objects=[]
    if fault_probe:
        sources=Path(__file__).resolve().parent
        compile_cpp(sources/"fault-probe.cpp",out/"fault-probe.o")
        run(cxx,"-m64","-c",str(sources/"fault-probe.S"),"-o",str(out/"fault-asm.o"))
        probe_objects=[str(out/"fault-probe.o"),str(out/"fault-asm.o")]
    elf64=out/"guest.elf64"
    run(ld,"-m","elf_x86_64","--eh-frame-hdr","-T","tests/eh_host.ld","-o",str(elf64),
        *[str(out/x) for x in ("boot.o","entry.o","runner.o","image.o")],
        "commissioning/dev38-compiler-archives.o",str(out/"boundary.o"),*probe_objects)
    if run("nm","-u",str(elf64),capture_output=True).stdout.strip():
        raise RuntimeError("Undefined native symbols")
    if b"INTERP" in run("readelf","-lW",str(elf64),capture_output=True).stdout:
        raise RuntimeError("Unexpected dynamic interpreter")
    guest=out/"guest.elf"
    run(objcopy,"-O","elf32-i386",str(elf64),str(guest))
    run("sha256sum",str(guest))
    return guest, out
