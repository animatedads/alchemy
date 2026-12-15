#!/usr/bin/env python3
"""Four waiting stock-QEMU uMIs, four real Rexx jobs, then a fresh wave.
Host commissioning harness only; neither an MI implementation nor ABI2.
Architecture: Tom Dyer. Implementation: ChatGPT.
"""
import argparse
import concurrent.futures
import importlib.util
import os
from pathlib import Path
import selectors
import shutil
import struct
import subprocess
import tempfile
import time

READY = b"UMIRDY01"
END = b"\xa5"
PASS_EXIT = 33
TIMEOUT = 90
ENTRY = r'''
#include <stdint.h>
#include <stddef.h>
extern "C" int eh_host_main();
namespace {
constexpr uint16_t serial=0x3f8;
void outb(uint16_t p,uint8_t v){asm volatile("outb %0,%1"::"a"(v),"Nd"(p):"memory");}
uint8_t inb(uint16_t p){uint8_t v;asm volatile("inb %1,%0":"=a"(v):"Nd"(p):"memory");return v;}
void init(){
    outb(serial+1,0);outb(serial+3,0x80);outb(serial,1);
    outb(serial+1,0);outb(serial+3,3);outb(serial+2,0xc7);outb(serial+4,0x0b);
}
void put(uint8_t c){
    while(!(inb(serial+5)&0x20))asm volatile("pause");
    outb(serial,c);
}
[[noreturn]] void finish(bool ok){
    while(!(inb(serial+5)&0x40))asm volatile("pause");
    uint32_t value=ok?0x10:0x11;
    asm volatile("outl %0,%1"::"a"(value),"Nd"(uint16_t(0xf4)):"memory");
    for(;;)asm volatile("cli; hlt");
}
}
extern "C" long umi_wire_io(long nr,long fd,void* p,size_t n){
    auto b=static_cast<unsigned char*>(p);
    if(nr==0&&fd==0){
        for(size_t i=0;i<n;i++){
            uint8_t status;
            do{status=inb(serial+5);if(status&0x1e)return -5;asm volatile("pause");}while(!(status&1));
            b[i]=inb(serial);
        }
        return long(n);
    }
    if(nr==1&&fd==1){for(size_t i=0;i<n;i++)put(b[i]);return long(n);}
    // Fatal diagnostics must never contaminate the response stream.
    return -5;
}
extern "C" void kernel_main(uint32_t magic,uint32_t){
    init();
    if(magic!=0x2badb002u)finish(false);
    for(char c:"UMIRDY01"){if(c)put(uint8_t(c));}
    finish(eh_host_main()==0);
}
'''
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
    run("sha256sum", "-c", "commissioning/dev36-compiler-archives.sha256")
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
    entry=Path(__file__).with_name("bank-entry.cpp").read_text() if bank_mode else ENTRY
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
    compile_cpp(out/"runner.cpp",out/"runner.o","-Iport","-Isrc",f"-I{up}/api",f"-I{up}/api/platform/unix")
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
        "commissioning/dev36-compiler-archives.o",str(out/"boundary.o"),*probe_objects)
    if run("nm","-u",str(elf64),capture_output=True).stdout.strip():
        raise RuntimeError("Undefined native symbols")
    if b"INTERP" in run("readelf","-lW",str(elf64),capture_output=True).stdout:
        raise RuntimeError("Unexpected dynamic interpreter")
    guest=out/"guest.elf"
    run(objcopy,"-O","elf32-i386",str(elf64),str(guest))
    run("sha256sum",str(guest))
    return guest, out

def require(condition, message):
    if not condition:
        raise RuntimeError(message)

def load_codec(work):
    if not __debug__:
        raise RuntimeError("Run without Python -O: reference decoder uses assertions")
    spec=importlib.util.spec_from_file_location("dev37_codec",work/"commissioning/emulator/test_runner.py")
    mod=importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod

def ready_all(children):
    deadline=time.monotonic()+TIMEOUT
    pending={p:bytearray() for p in children}
    with selectors.DefaultSelector() as sel:
        for p in children:
            sel.register(p.stdout,selectors.EVENT_READ,p)
        while pending:
            left=deadline-time.monotonic()
            if left<=0:
                raise TimeoutError("Readiness barrier expired")
            events=sel.select(left)
            if not events:
                raise TimeoutError("Readiness barrier expired")
            for key,_ in events:
                p=key.data
                buf=pending[p]
                piece=os.read(key.fd,len(READY)-len(buf))
                require(bool(piece),"Guest exited before READY")
                buf.extend(piece)
                require(READY.startswith(buf),"Unexpected guest readiness bytes")
                if len(buf)==len(READY):
                    sel.unregister(p.stdout)
                    del pending[p]
                    print(f"  uMI {children.index(p)+1}: WAITING",flush=True)

SLOT_JOB = """use arg a
s=.stream~new('input/data')
x=s~charin(1,3)
s~close
w=.stream~new('work/temp')
w~charout(x||a)
w~close
w=.stream~new('work/temp')
z=w~charin(1,6)
w~close
o=.stream~new('output/result')
o~charout(z)
o~close
say 'JOB LOG'
return 42
"""

def jobs(wave):
    n=7 if wave==1 else 11
    m=10 if wave==1 else 20
    j=b"[1,2,3]" if wave==1 else b"[1,2,3,4,5]"
    arg=b"XYZ" if wave==1 else b"DEF"
    inp=b"abc" if wave==1 else b"uvw"
    return [
        ("square","use arg n; return n*n",str(n).encode(),[],n*n,{}),
        ("sum","use arg n; s=0; do i=1 to n; s=s+i; end; return s",str(m).encode(),[],m*(m+1)//2,{}),
        ("json","use arg text\nj=.json~new\nreturn j~fromJSON(text)~items\n::requires 'json.cls'\n",j,[],3 if wave==1 else 5,{}),
        ("slots",SLOT_JOB,arg,[(1,"input/data",3,inp),(2,"work/temp",64,b""),(3,"output/result",64,b""),(3,"output/absent",64,b"")],42,
         {"output/result":(True,inp+arg),"output/absent":(False,b"")})
    ]

def wave_run(wave, guest, out, codec, qemu, accel, ram=128, trace_faults=False, fault_probe=False, bios_dir=None):
    children=[]
    logs=[]
    answers=[]
    try:
        for i in range(4):
            log=(out/f"wave{wave}-umi{i+1}.qemu.log").open("wb")
            logs.append(log)
            trace=["-d","int,cpu_reset","-D",str(out/f"wave{wave}-umi{i+1}.fault.log")] if trace_faults else []
            if fault_probe:
                trace+=["-debugcon",f"file:{out}/wave{wave}-umi{i+1}.guest-fault.log","-global","isa-debugcon.iobase=0xe9"]
            firmware=["-L",str(bios_dir)] if bios_dir is not None else []
            p=subprocess.Popen([qemu,*firmware,*trace,"-machine",f"pc,accel={accel}","-m",f"{ram}M","-smp","1",
                "-display","none","-serial","stdio","-monitor","none","-nic","none","-no-reboot",
                "-device","isa-debug-exit,iobase=0xf4,iosize=0x04","-kernel",str(guest)],
                stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=log,bufsize=0)
            children.append(p)
        print(f"WAVE {wave}: four uMIs launched; waiting for barrier",flush=True)
        ready_all(children)
        print(f"WAVE {wave}: 4/4 WAITING; dispatch four jobs",flush=True)
        def one(i,job):
            name,source,arg,slots,expected,exports=job
            gen=(wave-1)*4+i+1
            inv=gen
            payload=codec.request(source,arg,slots,gen,inv,time.time_ns()//1000)+END
            p=children[i]
            raw,_=p.communicate(payload,timeout=TIMEOUT)
            (out/f"wave{wave}-umi{i+1}.reply").write_bytes(raw)
            native_codes={41:"request header/source",43:"slot or request terminator",45:"runtime binding/initialisation",47:"result validation",49:"response transport"}
            require(p.returncode==PASS_EXIT,f"uMI {i+1}: QEMU exit {p.returncode}; diagnostic candidate: {native_codes.get(p.returncode, 'unclassified')}")
            rc,prc,result,stdout,stderr,actual,od,ed=codec.decode(raw,slots,gen,inv)
            require((rc,prc,result)==(0,expected,str(expected).encode()),f"uMI {i+1}: unexpected return {(rc,prc,result)}")
            require(actual==exports and not stderr and not od and not ed,f"uMI {i+1}: unexpected exports or logs")
            require(stdout==(b"JOB LOG\n" if name=="slots" else b""),f"uMI {i+1}: unexpected stdout")
            return f"  uMI {i+1} gen={gen} job={name}: {result.decode()}"+(f" output={actual['output/result'][1].decode()}" if exports else "")
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            futures=[pool.submit(one,i,job) for i,job in enumerate(jobs(wave))]
            for f in concurrent.futures.as_completed(futures):
                answers.append(f.result())
        for line in sorted(answers):
            print(line,flush=True)
        print(f"WAVE {wave}: 4/4 PASS; all guests terminated",flush=True)
    finally:
        for p in children:
            if p.poll() is None:
                p.kill()
            p.wait(timeout=10)
            p.stdin.close()
            p.stdout.close()
        for log in logs:
            log.close()

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("dev37",type=Path)
    ap.add_argument("--accel",choices=("tcg","kvm"),default="tcg")
    ap.add_argument("--qemu",default="qemu-system-x86_64")
    ap.add_argument("--bios-dir",type=Path,help="Explicit QEMU firmware directory (e.g. custom build pc-bios)")
    ap.add_argument("--build-only",action="store_true")
    ap.add_argument("--bank-build",action="store_true",help="Build directional bank ELF for ooRexx driver; requires --build-only")
    ap.add_argument("--heap",type=int,default=64,help="Interpreter arena MiB (4..64); commissioning class only")
    ap.add_argument("--ram",type=int,default=128,help="Guest MiB; below 85 is diagnostic only for the original image")
    ap.add_argument("--diagnostic-exit",action="store_true",help="Rebuild with separate native runner failure exit codes")
    ap.add_argument("--trace-faults",action="store_true",help="Record QEMU interrupt and CPU reset diagnostics per guest")
    ap.add_argument("--fault-probe",action="store_true",help="Separate diagnostic ELF with IDT and guest-side debug output")
    args=ap.parse_args()
    if not 4<=args.heap<=64: ap.error("Heap must be 4..64 MiB")
    if not 32<=args.ram<=1024: ap.error("RAM must be 32..1024 MiB")
    if args.bank_build and args.fault_probe: ap.error("fault probe currently supports serial commissioning only")
    if args.bank_build and (not args.build_only or args.diagnostic_exit): ap.error("--bank-build requires --build-only, without --diagnostic-exit")
    if args.diagnostic_exit:
        global ENTRY
        old="finish(eh_host_main()==0);"
        if ENTRY.count(old)!=1: raise RuntimeError("Unexpected entry source")
        ENTRY=ENTRY.replace(old, """const int rc=eh_host_main();
    if(rc==0)finish(true);
    if(rc>=20&&rc<=24){
        while(!(inb(serial+5)&0x40))asm volatile("pause");
        asm volatile("outl %0,%1"::"a"(uint32_t(rc)),"Nd"(uint16_t(0xf4)):"memory");
        for(;;)asm volatile("cli; hlt");
    }
    finish(false);""")
    base=args.dev37.resolve(strict=True)
    if args.bios_dir is not None:
        args.bios_dir=args.bios_dir.resolve(strict=True)
        if not args.bios_dir.is_dir(): ap.error("--bios-dir must be a directory")
    if not args.build_only:
        subprocess.run([args.qemu,"--version"],check=True,timeout=10)
    work=Path(tempfile.mkdtemp(prefix="umi-pool-"))
    print(f"Private evidence directory: {work}",flush=True)
    guest,out=build(base,work,args.heap,args.bank_build,args.fault_probe)
    if args.build_only:
        print(f"Static guest build only: {guest}")
        return
    subprocess.run(["readelf","-lW",str(out/"guest.elf64")],check=True,timeout=10)
    print(f"Configured guest RAM: {args.ram} MiB each; heap={args.heap} MiB; diagnostic exit={args.diagnostic_exit}",flush=True)
    elf=(out/"guest.elf64").read_bytes()
    phoff=struct.unpack_from("<Q",elf,32)[0]
    entsize,count=struct.unpack_from("<HH",elf,54)
    top=0
    for i in range(count):
        t,flags,off,vaddr,paddr,filesz,memsz,align=struct.unpack_from("<IIQQQQQQ",elf,phoff+i*entsize)
        if t==1: top=max(top,paddr+memsz)
    print(f"ELF load end: 0x{top:x}; {top/1048576:.3f} MiB",flush=True)
    if top>args.ram*1048576:
        raise RuntimeError("ELF load range exceeds configured guest RAM; refusing launch")
    codec=load_codec(work)
    for wave in (1,2):
        wave_run(wave,guest,out,codec,args.qemu,args.accel,args.ram,args.trace_faults,args.fault_probe,args.bios_dir)
    print(f"PASS 8/8 real Rexx jobs; two independent four-guest waves ({args.accel})")
    print(f"Evidence: {out}")

if __name__=="__main__":
    main()
