#!/usr/bin/env python3
"""Run one square fixture from an existing fault-probe build under local GDB.
Architecture Tom Dyer; implementation ChatGPT. Host diagnostic only.
"""
import argparse
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import time

def run(*args):
    return subprocess.check_output(args,text=True,timeout=30)
def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("work",type=Path,help="Existing /tmp/umi-pool-* private build root")
    ap.add_argument("--ram",type=int,default=40)
    ap.add_argument("--accel",choices=("tcg","kvm"),default="tcg")
    ap.add_argument("--qemu",default="qemu-system-x86_64")
    ap.add_argument("--gdb",default="gdb")
    ap.add_argument("--bios-dir",type=Path)
    ap.add_argument("--timeout",type=int,default=180)
    args=ap.parse_args()
    if not 32<=args.ram<=1024 or not 30<=args.timeout<=600: ap.error("invalid RAM or timeout")
    work=args.work.resolve(strict=True)
    out=work/"build/mi-pool"; elf=out/"guest.elf64"; guest=out/"guest.elf"
    here=Path(__file__).resolve().parent
    symbols={}
    for line in run("nm","-n","--defined-only",str(elf)).splitlines():
        parts=line.split(maxsplit=2)
        if len(parts)==3: symbols[parts[2]]=int(parts[0],16)
    sites={"logic":symbols["_ZN11Interpreter10logicErrorEPKc"],"fault":symbols["fault_common"],"allocators":[]}
    for name,symbol,arg in [
        ("heap_allocate","_ZN3umi4Heap8allocateEm","rsi"),
        ("heap_resize","_ZN3umi4Heap6resizeEPvm","rdx"),
        ("segment_allocate","_ZN3umi16allocate_segmentEm","rdi")
    ]:
        if symbol not in symbols: raise RuntimeError("Missing expected symbol "+symbol)
        dis=run("objdump","-d","--disassemble="+symbol,str(elf))
        rets=[int(m.group(1),16) for m in re.finditer(r"^\s*([0-9a-f]+):\s+(?:[0-9a-f]{2}\s+)+ret[q]?\b",dis,re.M)]
        if not rets and name!="segment_allocate": raise RuntimeError("No explicit return sites for "+symbol)
        if not rets: print("Entry-only trace (possible tail call):",symbol,flush=True)
        sites["allocators"].append({"name":name,"entry":symbols[symbol],"returns":rets,"arg":arg})
    spec=importlib.util.spec_from_file_location("pool",here/"mi-pool-test.py")
    pool=importlib.util.module_from_spec(spec); spec.loader.exec_module(pool)
    codec=pool.load_codec(work)
    evidence=Path(tempfile.mkdtemp(prefix="umi-gdb-"))
    print("Evidence:",evidence,flush=True)
    env=os.environ.copy();env["UMI_GDB_SITES"]=json.dumps(sites);env["UMI_GDB_RAM_BYTES"]=str(args.ram*1048576)
    (evidence/"sites.json").write_text(json.dumps(sites,indent=2)+"\n")
    print("Guest SHA256:",hashlib.sha256(guest.read_bytes()).hexdigest(),flush=True)
    sock=evidence/"gdb.sock"
    fw=["-L",str(args.bios_dir.resolve(strict=True))] if args.bios_dir else []
    argv=[args.qemu,*fw,"-machine",f"pc,accel={args.accel}","-m",f"{args.ram}M","-smp","1",
          "-display","none","-serial","stdio","-monitor","none","-nic","none","-no-reboot",
          "-device","isa-debug-exit,iobase=0xf4,iosize=0x04",
          "-debugcon",f"file:{evidence}/guest-fault.log","-global","isa-debugcon.iobase=0xe9",
          "-chardev",f"socket,path={sock},server=on,wait=off,id=dbg",
          "-gdb","chardev:dbg","-S","-kernel",str(guest)]
    g=None
    with (evidence/"qemu.log").open("wb") as qlog,(evidence/"gdb.log").open("wb") as glog:
        p=subprocess.Popen(argv,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=qlog,bufsize=0)
        try:
            deadline=time.monotonic()+10
            while not sock.exists():
                if p.poll() is not None or time.monotonic()>deadline: raise RuntimeError("QEMU socket unavailable")
                time.sleep(.05)
            g=subprocess.Popen([args.gdb,"-nx","-nh","-batch",str(elf),
                "-ex","set pagination off","-ex","set confirm off","-ex","set architecture i386:x86-64",
                "-ex","target remote "+str(sock),"-ex","source "+str(here/"small-heap-gdb.py"),
                "-ex","continue"],stdout=glog,stderr=subprocess.STDOUT,env=env)
            pool.ready_all([p])
            name,src,arg,slots,expected,exports=pool.jobs(1)[0]
            req=codec.request(src,arg,slots,1,1,time.time_ns()//1000)+pool.END
            raw,_=p.communicate(req,timeout=args.timeout)
            (evidence/"reply.bin").write_bytes(raw)
            print("QEMU exit:",p.returncode,"reply bytes:",len(raw),flush=True)
            if p.returncode==33:
                decoded=codec.decode(raw,slots,1,1)
                if decoded!=(0,expected,str(expected).encode(),b"",b"",{},0,0): raise RuntimeError("Wrong result")
            if g:
                try: print("GDB exit:",g.wait(timeout=10),flush=True)
                except subprocess.TimeoutExpired: raise RuntimeError("GDB did not exit")
            if "BREAKPOINTS_READY" not in (evidence/"gdb.log").read_text(errors="replace"):
                raise RuntimeError("GDB instrumentation not installed")
            if p.returncode!=33: raise SystemExit(1)
        finally:
            if p.poll() is None: p.kill()
            p.wait(timeout=10)
            if g and g.poll() is None: g.kill();g.wait(timeout=10)
            p.stdin.close();p.stdout.close()
if __name__=="__main__": main()
