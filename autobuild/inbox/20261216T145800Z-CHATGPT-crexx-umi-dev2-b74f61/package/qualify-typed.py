#!/usr/bin/env python3
"""Disposable commissioning harness only; the estate's UmiNativeHost remains the parent."""
import argparse, hashlib, mmap, pathlib, struct, subprocess, tempfile, time
N=16<<20; H=0x1000; E=0x2000; A=0x5000; B=0x200000; RAM=40<<20
def digest(p):
    with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
def put(m,o,v):struct.pack_into('<Q',m,o,v)
def get(m,o):return struct.unpack_from('<Q',m,o)[0]
def wait(p,m,o,v):
    deadline=time.monotonic()+15
    while get(m,o)!=v:
        if p.poll() is not None:raise RuntimeError(f'exit {p.returncode} before {o:x}')
        if time.monotonic()>deadline:raise TimeoutError(f'wait {o:x}')
        time.sleep(.005)
def pss(p):
    return int(next(l.split()[1] for l in pathlib.Path(f'/proc/{p.pid}/smaps_rollup').read_text().splitlines() if l.startswith('Pss:')))
def main():
    ap=argparse.ArgumentParser();ap.add_argument('qemu',type=pathlib.Path);ap.add_argument('bios',type=pathlib.Path);ap.add_argument('guest',type=pathlib.Path);ap.add_argument('--fixtures',type=pathlib.Path,default=pathlib.Path(__file__).resolve().parent/'fixtures');ap.add_argument('--accel',choices=['tcg','kvm'],default='tcg');o=ap.parse_args()
    q,bios,g=(x.resolve() for x in (o.qemu,o.bios,o.guest))
    assert digest(q)=='42cb90037605aff2fd6cd77ad5e79c02b7938ad849bf92b9d6402de193f9e8b9'
    assert digest(bios)=='724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260'
    print('QEMU',digest(q),'BIOS',digest(bios),'guest',digest(g),'accel',o.accel,flush=True)
    tests=[(7,9),(11,11),(0,4),(-8,6),(13,17),(125,8),(-5,-7),(99,99)]
    fixtures=o.fixtures
    with tempfile.TemporaryDirectory(prefix='crexx-umi-') as td:
        root=pathlib.Path(td);template=root/'ram'
        with template.open('wb') as f:f.truncate(RAM);f.seek(0x400000);f.write(g.read_bytes())
        template.chmod(0o400);orig=digest(template)
        def launch(i):
            wd=root/str(i);wd.mkdir()
            dp,up=wd/'down',wd/'up'
            for file in (dp,up):
                with file.open('wb') as f:f.truncate(N)
            df,uf=dp.open('r+b'),up.open('rb')
            d,u=mmap.mmap(df.fileno(),N),mmap.mmap(uf.fileno(),N,access=mmap.ACCESS_READ)
            gen,inv=100+i,200+i;d[:32]=struct.pack('<8sQQQ',b'UMIBNK01',gen,N,1)
            cmd=[str(q),'-bios',str(bios),'-machine',f'pc,accel={o.accel},memory-backend=ram','-cpu','max' if o.accel=='tcg' else 'host','-m','40M,slots=2,maxmem=2G','-smp','1','-nodefaults','-display','none','-no-reboot','-nic','none','-object',f'memory-backend-file,id=ram,size=40M,mem-path={template},share=off,prealloc=off,readonly=on,rom=off','-object',f'memory-backend-file,id=down,mem-path={dp},size=16M,share=on,readonly=on,rom=on','-device','pc-dimm,id=d0,memdev=down,addr=0x100000000','-object',f'memory-backend-file,id=up,mem-path={up},size=16M,share=on','-device','pc-dimm,id=d1,memdev=up,addr=0x101000000','-device','isa-debug-exit,iobase=0xf4,iosize=4','-debugcon',f'file:{wd}/debug']
            log=(wd/'qemu.log').open('wb');p=subprocess.Popen(cmd,stdin=subprocess.DEVNULL,stdout=log,stderr=log)
            return p,d,u,df,uf,log,gen,inv,wd
        def submit(w,a,b,mode='ok'):
            p,d,u,df,uf,log,gen,inv,wd=w
            program=(fixtures/f'{a}-{b}.rxbin').read_bytes()
            if mode=='format':program=b'badmagic'+program[8:]
            frame=struct.pack('<8sQQqIIII',b'UMIIN001',gen,inv,1234,len(program),0,0,0)+program+(b'X' if mode=='marker' else b'\xa5')
            d[B:B+len(frame)]=frame
            d[E:E+16]=struct.pack('<8sII',b'UMIWIRE1',len(frame),0)
            d[H:H+64]=struct.pack('<QQQI36x',0,gen+(mode=='generation'),inv,16);put(d,H,inv)
        def close(w):
            p,d,u,df,uf,log,gen,inv,wd=w
            if p.poll() is None:p.kill();p.wait()
            for f in (d,u,df,uf,log):f.close()
            print('DEBUG',gen,p.returncode,(wd/'debug').read_text(errors='replace') if (wd/'debug').exists() else '',(wd/'qemu.log').read_text(errors='replace'),flush=True)
        def request(w, descriptor, values, bad=None):
            p,d,u,df,uf,log,gen,inv,wd=w
            program=(fixtures/'umitask.rxbin').read_bytes()
            desc=descriptor.encode('ascii')
            args=struct.pack('<8sII',b'CRXARG01',len(desc),len(values))+desc+b''.join(struct.pack('<q',v) for v in values)
            if bad=='truncated': args=args[:-1]
            frame=struct.pack('<8sQQqIIII',b'UMIIN001',gen,inv,1234,len(program),len(args),0,0)+program+args+b'\xa5'
            d[B:B+len(frame)]=frame
            d[E:E+16]=struct.pack('<8sII',b'UMIWIRE1',len(frame),0)
            d[H:H+64]=struct.pack('<QQQI36x',0,gen,inv,16);put(d,H,inv)
        cases=[
            ('multiply',[7,9],63,None),('multiply',[-8,6],-48,None),
            ('add',[4294967317,-2],4294967315,None),('twice',[21],42,None),
            ('identity',[-9223372036854775807],-9223372036854775807,None),
            ('multiply',[0,4],0,None),
            ('absent',[1],None,None),('twice',[1],None,'truncated')]
        for i,(name,values,expected,bad) in enumerate(cases):
            w=launch(i);p,d,u,df,uf,log,gen,inv,wd=w
            try:
                wait(p,u,16,1)
                descriptor='rxsig1|umitask.'+name+'|.int|'+('a=.int,b=.int' if name in ('multiply','add') else 'input=.int')
                request(w,descriptor,values,bad)
                if bad:
                    assert p.wait(timeout=15)==35 and get(u,H)==0
                else:
                    wait(p,u,H,inv)
                    status=struct.unpack_from('<i',u,B+24)[0]
                    length=struct.unpack_from('<I',u,B+32)[0]
                    if expected is None:
                        assert status!=0 and length==0,(status,length)
                    else:
                        payload=u[B+64:B+64+length]
                        assert status==0 and payload==struct.pack('<8sq',b'CRXRES01',expected),(status,payload)
                    put(d,A,inv);assert p.wait(timeout=10)==33
                print('PASS typed',name,values,'refusal' if expected is None else expected,flush=True)
            finally:close(w)
        assert digest(template)==orig
        print('PASS typed native procedure qualification; immutable template',flush=True)
if __name__=='__main__':main()
