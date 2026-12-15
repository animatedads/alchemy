#!/usr/bin/env python3
"""Profile actual uMI guest mappings at two four-worker barriers.
Architecture Tom Dyer; commissioning tool ChatGPT. Linux host only.
Optional private file-backed guest RAM, never share=on.
"""
import argparse
import concurrent.futures
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re
import selectors
import subprocess
import tempfile
import threading
import time

FIELDS = ("Size","Rss","Pss","Shared_Clean","Shared_Dirty","Private_Clean",
          "Private_Dirty","Anonymous","AnonHugePages","Swap","Locked")
HEADER = re.compile(r"^[0-9a-f]+-[0-9a-f]+\s+\S+\s+\S+\s+\S+\s+\d+(?:\s+(.*))?$")

def load(path):
    spec=importlib.util.spec_from_file_location("pool",path)
    mod=importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod

def mappings(raw):
    records=[]
    for line in raw.splitlines():
        m=HEADER.match(line)
        if m:
            records.append({"mapping":m.group(1) or "[anonymous]","header":line})
        elif records and ":" in line:
            key,val=line.split(":",1)
            if key in FIELDS:
                records[-1][key]=int(val.split()[0])
    return records

def category(m,ram):
    n=m["mapping"]
    if ram and n.removesuffix(" (deleted)")==str(ram):
        return "guest-ram-file"
    if n=="[heap]": return "host-heap"
    if n=="[stack]" or n.startswith("[stack:"): return "host-stack"
    if n=="[anonymous]" or n.startswith("[anon"): return "anonymous-unresolved"
    if n.startswith("/"): return "file-backed-other"
    return "other"

def snapshot(children,out,phase,ram):
    total={k:0 for k in FIELDS}
    groups={}
    for i,p in enumerate(children,1):
        raw=Path(f"/proc/{p.pid}/smaps").read_text()
        (out/f"{phase}-uMI{i}.smaps").write_text(raw)
        records=mappings(raw)
        if not records: raise RuntimeError("empty smaps")
        for m in records:
            c=category(m,ram)
            g=groups.setdefault(c,{k:0 for k in FIELDS})
            for k in FIELDS:
                v=m.get(k,0);g[k]+=v;total[k]+=v
    print(f"{phase}: total RSS={total['Rss']/1024:.2f} MiB PSS={total['Pss']/1024:.2f} MiB",flush=True)
    for c,g in sorted(groups.items()):
        print(f"  {c}: PSS={g['Pss']/1024:.2f} MiB private-dirty={g['Private_Dirty']/1024:.2f} MiB",flush=True)
    return {"total_kib":total,"groups_kib":groups}

def read_exact(p,n,deadline):
    b=bytearray()
    with selectors.DefaultSelector() as s:
        s.register(p.stdout,selectors.EVENT_READ)
        while len(b)<n:
            left=deadline-time.monotonic()
            if left<=0 or not s.select(left): raise TimeoutError("reply timeout")
            part=os.read(p.stdout.fileno(),n-len(b))
            if not part: raise RuntimeError("short guest reply")
            b.extend(part)
    return bytes(b)

def dispatch(pool,codec,p,i,job,out):
    name,source,arg,slots,expected,exports=job
    gen=i+1
    body=codec.request(source,arg,slots,gen,gen,time.time_ns()//1000)+pool.END
    deadline=time.monotonic()+pool.TIMEOUT
    # Small approved fixtures fit a pipe; no bulk stress in this profile.
    if len(body)>4096: raise RuntimeError("fixture too large")
    if p.stdin.write(body)!=len(body): raise RuntimeError("short write")
    head=read_exact(p,codec.RESPONSE.size,deadline)
    magic,g,inv,rc,prc,n,ne,no,ns,od,ed=codec.RESPONSE.unpack(head)
    if (magic,g,inv,rc,prc)!=(b"UMIOUT01",gen,gen,0,expected): raise RuntimeError("bad response header")
    if n>8*1024*1024 or no>65536 or ns>65536 or ne!=sum(s[0]==3 for s in slots):
        raise RuntimeError("response bounds")
    raw=head+read_exact(p,n+no+ns,deadline)
    for slot in (s for s in slots if s[0]==3):
        e=read_exact(p,codec.EXPORT.size,deadline)
        idx,present,length,reserved=codec.EXPORT.unpack(e)
        if length>slot[2]: raise RuntimeError("export bounds")
        raw+=e+read_exact(p,length,deadline)
    decoded=codec.decode(raw,slots,gen,gen)
    if decoded[:3]!=(0,expected,str(expected).encode()) or decoded[5]!=exports or decoded[4] or any(decoded[6:]):
        raise RuntimeError("incorrect result")
    if decoded[3]!=(b"JOB LOG\n" if name=="slots" else b""):
        raise RuntimeError("unexpected job log")
    # Separate marker comes from guest only after native runner has completed.
    if read_exact(p,8,deadline)!=b"UMIHOLD1": raise RuntimeError("missing completion barrier")
    (out/f"uMI{i+1}.reply").write_bytes(raw)
    print(f"  uMI {i+1}: {name} = {expected}; completion hold",flush=True)

def digest(path):
    h=hashlib.sha256()
    with path.open("rb") as f:
        for b in iter(lambda:f.read(1024*1024),b""): h.update(b)
    return h.hexdigest()

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("dev37",type=Path)
    ap.add_argument("--pool-script",type=Path,default=Path(__file__).with_name("mi-pool-test.py"))
    ap.add_argument("--qemu",default="qemu-system-x86_64")
    ap.add_argument("--bios-dir",type=Path,help="Explicit QEMU firmware directory")
    ap.add_argument("--accel",choices=["kvm","tcg"],default="kvm")
    ap.add_argument("--ram",type=int,default=128)
    ap.add_argument("--headroom-mib",type=int,choices=(2,4,8),default=8,help="Minimum RAM above ELF end; 2 is experimental for known 40 MiB class")
    ap.add_argument("--heap",type=int,choices=[4,8,16,32,64],default=64)
    ap.add_argument("--workers",type=int,choices=[1,4,8,16,32],default=4)
    ap.add_argument("--wave",type=int,choices=[1,2],default=1)
    ap.add_argument("--backing",choices=["anonymous","private-file","preloaded-elf"],default="anonymous")
    args=ap.parse_args()
    if not __debug__: raise RuntimeError("Do not use Python -O")
    if args.bios_dir is not None:
        args.bios_dir=args.bios_dir.resolve(strict=True)
        if not args.bios_dir.is_dir(): ap.error("--bios-dir must be a directory")
    if not 32<=args.ram<=1024: ap.error("RAM must be 32..1024 MiB")
    pool=load(args.pool_script.resolve())
    old="finish(eh_host_main()==0);"
    if pool.ENTRY.count(old)!=1: raise RuntimeError("unexpected pool guest entry")
    pool.ENTRY=pool.ENTRY.replace(old,r'''
    const bool ok=eh_host_main()==0;
    if(!ok)finish(false);
    for(char c:"UMIHOLD1"){if(c)put(uint8_t(c));}
    unsigned char ack=0;
    if(umi_wire_io(0,0,&ack,1)!=1||ack!=0x5a)finish(false);
    finish(true);
''')
    work=Path(tempfile.mkdtemp(prefix="umi-phase-"))
    print(f"Evidence: {work}",flush=True)
    guest,out=pool.build(args.dev37.resolve(strict=True),work,args.heap)
    codec=pool.load_codec(work)
    # Enforce actual ELF load extent, not just file length.
    elf=(out/"guest.elf64").read_bytes()
    import struct
    phoff=struct.unpack_from("<Q",elf,32)[0]
    entsize,count=struct.unpack_from("<HH",elf,54)
    top=0
    for i in range(count):
        t,flags,off,vaddr,paddr,filesz,memsz,align=struct.unpack_from("<IIQQQQQQ",elf,phoff+i*entsize)
        if t==1: top=max(top,paddr+memsz)
    if top+args.headroom_mib*1024*1024>args.ram*1024*1024:
        raise RuntimeError(f"ELF memory end 0x{top:x} leaves insufficient guest RAM headroom")
    print(f"ELF PT_LOAD memory end: 0x{top:x}",flush=True)
    ram=None
    boot_guest=guest
    if args.backing=="preloaded-elf":
        from preloaded_elf import prepare
        ram,boot_guest=prepare(out/"guest.elf64",out,args.ram)
    elif args.backing=="private-file":
        ram=out/"guest-ram-template.bin"
        with ram.open("xb") as f: f.truncate(args.ram*1024*1024)
    if ram:
        before=digest(ram)
    children=[];logs=[];report={}
    try:
        for i in range(args.workers):
            log=(out/f"uMI{i+1}.qemu.log").open("wb");logs.append(log)
            machine=f"pc,accel={args.accel}"
            extra=[]
            if ram:
                machine+=",memory-backend=ram"
                mode=",readonly=on,rom=off" if args.backing=="preloaded-elf" else ""
                extra=["-object",f"memory-backend-file,id=ram,size={args.ram}M,mem-path={ram},share=off,prealloc=off{mode}"]
            firmware=["-L",str(args.bios_dir)] if args.bios_dir else []
            p=subprocess.Popen([args.qemu,*firmware,"-machine",machine,"-m",f"{args.ram}M","-smp","1",
                "-display","none","-serial","stdio","-monitor","none","-nic","none","-no-reboot",
                "-device","isa-debug-exit,iobase=0xf4,iosize=0x04",*extra,"-kernel",str(boot_guest)],
                stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=log,bufsize=0)
            children.append(p)
        pool.ready_all(children)
        report["waiting"]=snapshot(children,out,"waiting",ram)
        # Sequential smaps_rollup reads are not an atomic pool sample.
        # Record dispatch-window samples independently of phase barriers.
        stop=threading.Event(); samples=[]; sample_errors=[]
        def sample():
            try:
                while not stop.is_set():
                    t=time.monotonic_ns(); totals={"Rss":0,"Pss":0}
                    for p in children:
                        raw=Path(f"/proc/{p.pid}/smaps_rollup").read_text()
                        for k in totals:
                            m=re.search(r"^"+k+r":\s+(\d+)\s+kB",raw,re.M)
                            if not m: raise RuntimeError("missing rollup field "+k)
                            totals[k]+=int(m.group(1))
                    samples.append({"start_ns":t,"end_ns":time.monotonic_ns(),**totals})
                    stop.wait(0.01)
            except Exception as exc: sample_errors.append(str(exc))
        sampler=threading.Thread(target=sample,daemon=True); sampler.start()
        try:
            fixtures=pool.jobs(args.wave)
            with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as ex:
                fs=[ex.submit(dispatch,pool,codec,p,i,fixtures[i%len(fixtures)],out) for i,p in enumerate(children)]
                for f in fs: f.result()
        finally:
            stop.set(); sampler.join()
            (out/"dispatch-samples.json").write_text(json.dumps({"samples":samples,"errors":sample_errors},indent=2)+"\n")
        if sample_errors or not samples: raise RuntimeError(f"dispatch sampler failed: {sample_errors}")
        report["dispatch_sampled_peak_kib"]={k:max(x[k] for x in samples) for k in ("Rss","Pss")}
        report["dispatch_sample_count"]=len(samples)
        report["completed"]=snapshot(children,out,"completed",ram)
        for p in children:
            if p.stdin.write(b"\x5a")!=1: raise RuntimeError("short ack")
            p.stdin.close()
        for p in children:
            if p.wait(timeout=10)!=33 or p.stdout.read(): raise RuntimeError("unexpected completion")
        if ram and digest(ram)!=before: raise RuntimeError("RAM template changed")
        report.update({"accel":args.accel,"ram_mib_each":args.ram,"heap_mib":args.heap,"workers":args.workers,"wave":args.wave,"qemu":args.qemu,"backing":args.backing,"elf_memory_end":top,"headroom_mib":args.headroom_mib,
                       "guest_sha256":digest(guest),"boot_guest_sha256":digest(boot_guest),"template_sha256":before if ram else None,"template_unchanged":True if ram else None})
        (out/"phase-summary.json").write_text(json.dumps(report,indent=2)+"\n")
        print(f"PASS {args.workers}/{args.workers}; readiness, dispatch and completion evidence preserved",flush=True)
    finally:
        for p in children:
            if p.poll() is None: p.kill()
            p.wait(timeout=10)
            p.stdin.close();p.stdout.close()
        for f in logs:f.close()

if __name__=="__main__":
    main()
