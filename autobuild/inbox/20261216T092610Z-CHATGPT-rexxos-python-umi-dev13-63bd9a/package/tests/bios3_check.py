#!/usr/bin/env python3
"""Host-only BIOS3 diagnostic runner. No Python execution inside guest."""
import argparse, hashlib, mmap, os, pathlib, struct, subprocess, tempfile, time
N=16<<20; H=0x1000; E=0x2000; A=0x5000; B=0x200000; RAM=40<<20

def digest(p):
    with open(p,'rb') as f: return hashlib.file_digest(f,'sha256').hexdigest()
def put(m,o,v): struct.pack_into('<Q',m,o,v)
def get(m,o): return struct.unpack_from('<Q',m,o)[0]
def await_word(p,m,o,v):
    until=time.monotonic()+10
    while get(m,o)!=v:
        if p.poll() is not None: raise RuntimeError(f'exited {p.returncode}')
        if time.monotonic()>until: raise TimeoutError(f'word {o:x}')
        time.sleep(.002)
def pss(p):
    return int(next(l.split()[1] for l in pathlib.Path(f'/proc/{p.pid}/smaps_rollup').read_text().splitlines() if l.startswith('Pss:')))
def main():
    a=argparse.ArgumentParser(); a.add_argument('qemu',type=pathlib.Path);a.add_argument('bios',type=pathlib.Path);a.add_argument('guest',type=pathlib.Path);a.add_argument('--accel',choices=['tcg','kvm'],default='tcg'); a.add_argument('--cpu'); args=a.parse_args()
    q,b,g=map(lambda x:x.resolve(),(args.qemu,args.bios,args.guest));print('QEMU',digest(q),'BIOS',digest(b),'guest',digest(g),flush=True)
    with tempfile.TemporaryDirectory(prefix='pyumi-bios3-') as temp:
        root=pathlib.Path(temp); template=root/'ram';
        with template.open('wb') as f: f.truncate(RAM);f.seek(0x400000);f.write(g.read_bytes())
        template.chmod(0o400); expected=digest(template)
        def launch(i, mode='ok'):
            sub=root/str(i);sub.mkdir(); down=sub/'down';up=sub/'up'
            for file in [down,up]:
                with file.open('wb') as f:f.truncate(N)
            df=down.open('r+b');uf=up.open('rb');d=mmap.mmap(df.fileno(),N);u=mmap.mmap(uf.fileno(),N,access=mmap.ACCESS_READ)
            gen=100+i;inv=200+i;d[:8]=b'UMIBNK01';put(d,8,gen);put(d,16,N);put(d,24,2 if mode=='flag' else 1)
            cmd=[str(q),'-L',str(q.parent/'pc-bios'),'-bios',str(b),'-machine',f'pc,accel={args.accel},memory-backend=ram','-m','40M,slots=2,maxmem=2G','-smp','1','-nodefaults','-display','none','-no-reboot','-nic','none','-object',f'memory-backend-file,id=ram,size=40M,mem-path={template},share=off,prealloc=off,readonly=on,rom=off','-object',f'memory-backend-file,id=down,mem-path={down},size=16M,share=on,readonly=on,rom=on','-device','pc-dimm,id=d0,memdev=down,addr=0x100000000','-object',f'memory-backend-file,id=up,mem-path={up},size=16M,share=on','-device','pc-dimm,id=d1,memdev=up,addr=0x101000000','-device','isa-debug-exit,iobase=0xf4,iosize=4','-debugcon',f'file:{sub}/debug']
            if args.cpu:cmd.extend(['-cpu',args.cpu])
            log=(sub/'qemu.log').open('wb');p=subprocess.Popen(cmd,stdin=subprocess.DEVNULL,stdout=log,stderr=log);return p,d,u,df,uf,log,gen,inv,sub
        def clean(w):
            p,d,u,df,uf,log,gen,inv,sub=w
            if p.poll() is None:p.kill();p.wait()
            for v in [d,u,df,uf,log]:v.close()
            print('debug',sub.name,(sub/'debug').read_text(errors='replace') if (sub/'debug').exists() else '',(sub/'qemu.log').read_text(errors='replace'),flush=True)
        def submit(w,mode='ok'):
            p,d,u,_,_,_,gen,inv,_=w; payload=bytes(range(256))* (1+inv%9); d[B:B+len(payload)]=payload;d[E:E+8]=b'PYBOOT01' if mode!='identity' else b'UMIWIRE1';struct.pack_into('<I',d,E+8,0 if mode=='length' else len(payload));put(d,H+8,gen+(mode=='generation'));put(d,H+16,inv);struct.pack_into('<I',d,H+24,16);put(d,H,inv);return payload
        for wave in range(2):
            workers=[]
            try:
                for i in range(4):workers.append(launch(wave*4+i))
                for p,d,u,_,_,_,gen,inv,_ in workers:
                    await_word(p,u,16,1);assert u[:8]==b'UMIBRD01' and get(u,8)==gen
                waiting=sum(pss(w[0]) for w in workers);payloads=[submit(w) for w in workers]
                for w,payload in zip(workers,payloads):
                    p,d,u,_,_,_,gen,inv,_=w;await_word(p,u,H,inv);assert p.poll() is None;assert u[E:E+8]==b'PYBOOT01' and get(u,H+8)==gen and get(u,H+16)==inv
                held=sum(pss(w[0]) for w in workers)
                for w,payload in zip(workers,payloads):
                    p,d,u,_,_,_,gen,inv,_=w;put(d,A,inv);assert p.wait(timeout=10)==33;assert struct.unpack_from('<I',u,E+8)[0]==len(payload) and u[B:B+len(payload)]==payload
                assert digest(template)==expected;print(f'PASS wave {wave+1} 4/4 waiting PSS {waiting/1024:.2f} MiB held {held/1024:.2f} MiB',flush=True)
            finally:
                for w in workers:clean(w)
        for i,mode in enumerate(['flag','generation','identity','length','ack'],10):
            w=launch(i,mode);p,d,u,_,_,_,gen,inv,_=w
            try:
                if mode!='flag':
                    await_word(p,u,16,1);submit(w,mode)
                    if mode=='ack':await_word(p,u,H,inv);put(d,A,inv+1)
                assert p.wait(timeout=10)==35;assert get(u,H)==(inv if mode=='ack' else 0);print('PASS rejected',mode,flush=True)
            finally:clean(w)
        assert digest(template)==expected;print('PASS immutable template; 8/8 diagnostics, 5/5 refusal cases',flush=True)
if __name__=='__main__':main()
