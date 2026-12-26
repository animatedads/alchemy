#!/usr/bin/env python3
"""Commission typed calls against real compiled cREXX in isolated µMIs."""
import argparse, hashlib, mmap, pathlib, struct, subprocess, tempfile, time
import crexx_wire
import grid_task_wire_v2 as grid2
from grid_task_wire import canonical, digest
from importlib.machinery import SourceFileLoader
legacy=SourceFileLoader('legacy',str(pathlib.Path(__file__).with_name('qualify-legacy.py'))).load_module()
N,H,E,A,B,RAM=legacy.N,legacy.H,legacy.E,legacy.A,legacy.B,legacy.RAM
def frame_args(desc,args):
    b=desc.encode('ascii')
    return b'CRXARG01'+struct.pack('<II',len(b),len(args))+b+b''.join(struct.pack('<q',v) for v in args)
def main():
    ap=argparse.ArgumentParser()
    for n in ('qemu','bios','guest'):ap.add_argument(n,type=pathlib.Path)
    ap.add_argument('--accel',choices=['tcg','kvm'],default='tcg')
    o=ap.parse_args();q,bios,g=(p.resolve() for p in (o.qemu,o.bios,o.guest))
    assert legacy.digest(q)=='42cb90037605aff2fd6cd77ad5e79c02b7938ad849bf92b9d6402de193f9e8b9'
    assert legacy.digest(bios)=='724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260'
    program=(pathlib.Path(__file__).parent/'fixtures/strings.rxbin').read_bytes()
    mul='rxsig1|umitask.multiply|.int|a=.int,b=.int'
    twice='rxsig1|umitask.twice|.int|input=.int'
    add='rxsig1|umitask.add|.int|a=.int,b=.int'
    identity='rxsig1|umitask.identity|.int|input=.int'
    tests=[(mul,[7,9],63),(mul,[-8,6],-48),(twice,[4294967317],8589934634),
           (add,[2**40,5],2**40+5),(identity,[-2**63],-2**63),
           (identity,[2**63-1],2**63-1),(twice,[-2**40],-2**41),(identity,[0],0)]
    print('Guest',legacy.digest(g),'acceleration',o.accel,flush=True)
    with tempfile.TemporaryDirectory(prefix='crexx-typed-') as td:
        root=pathlib.Path(td);template=root/'ram'
        with template.open('wb') as f:f.truncate(RAM);f.seek(0x400000);f.write(g.read_bytes())
        template.chmod(0o400);orig=legacy.digest(template)
        def launch(i):
            wd=root/str(i);wd.mkdir();dp,up=wd/'down',wd/'up'
            for f in (dp,up):
                with f.open('wb') as s:s.truncate(N)
            df,uf=dp.open('r+b'),up.open('rb')
            d,u=mmap.mmap(df.fileno(),N),mmap.mmap(uf.fileno(),N,access=mmap.ACCESS_READ)
            gen,inv=100+i,200+i
            d[:32]=struct.pack('<8sQQQ',b'UMIBNK01',gen,N,1)
            cmd=[str(q),'-bios',str(bios),'-machine',f'pc,accel={o.accel},memory-backend=ram','-cpu','max' if o.accel=='tcg' else 'host','-m','40M,slots=2,maxmem=2G','-smp','1','-nodefaults','-display','none','-no-reboot','-nic','none','-object',f'memory-backend-file,id=ram,size=40M,mem-path={template},share=off,prealloc=off,readonly=on,rom=off','-object',f'memory-backend-file,id=down,mem-path={dp},size=16M,share=on,readonly=on,rom=on','-device','pc-dimm,id=d0,memdev=down,addr=0x100000000','-object',f'memory-backend-file,id=up,mem-path={up},size=16M,share=on','-device','pc-dimm,id=d1,memdev=up,addr=0x101000000','-device','isa-debug-exit,iobase=0xf4,iosize=4','-debugcon',f'file:{wd}/debug']
            log=(wd/'qemu.log').open('wb');p=subprocess.Popen(cmd,stdin=subprocess.DEVNULL,stdout=log,stderr=log)
            return p,d,u,df,uf,log,gen,inv,wd

        def submit(w,fr):
            p,d,u,df,uf,log,gen,inv,wd=w
            legacy.wait(p,u,16,1)
            d[B:B+len(fr)]=fr;d[E:E+16]=struct.pack('<8sII',b'UMIWIRE1',len(fr),0)
            d[H:H+64]=struct.pack('<QQQI36x',0,gen,inv,16);legacy.put(d,H,inv)
        def close(w):
            p,d,u,df,uf,log,gen,inv,wd=w
            if p.poll() is None:p.kill();p.wait()
            for f in (d,u,df,uf,log):f.close()
        identity='rxsig1|crxstrings.identity|.string|input=.string'
        join='rxsig1|crxstrings.join|.string|a=.string,b=.string'
        cases=[(identity,[b''],b''),(identity,[b'a\0b'],b'a\0b'),
               (identity,['Rexx café'], 'Rexx café'.encode()),
               (join,[b'hello ',b'world'],b'hello world'),
               (join,[b'a\0',b'b\0c'],b'a\0b\0c'),
               (identity,[b'x'*65536],b'x'*65536)]
        for i,(desc,args,expected) in enumerate(cases):
            w=launch(i);p,d,u,df,uf,log,gen,inv,wd=w
            try:
                submit(w,crexx_wire.encode_request_v2(program,desc,args,gen,inv))
                legacy.wait(p,u,H,inv)
                size=struct.unpack_from('<I',u,B+32)[0]
                actual=crexx_wire.decode_response_v2(u[B:B+64+size],gen,inv)
                assert actual==(0,expected),(desc,repr(actual)[:100],repr(expected)[:100])
                legacy.put(d,A,inv);assert p.wait(timeout=10)==33
                print('PASS string',desc,len(expected),flush=True)
            finally:close(w)
        # Synthetic identity fixture exercises the draft 2 bridge through RXVML.
        values=['1','-2','9007199254740993','0','999999999999999999999','42']
        args=[canonical(values).decode('ascii')]
        w=launch(10);p,d,u,df,uf,log,gen,inv,wd=w
        try:
            request=dict(op='customerfile.compute',job='fixture',step=1,attempt=1,inv=inv,
                         args=args,args_sha256=digest(args),deadline_ms=10000)
            def exchange(frame,g,v,deadline):
                assert (g,v,deadline)==(gen,inv,10000)
                submit(w,frame);legacy.wait(p,u,H,inv)
                size=struct.unpack_from('<I',u,E+8)[0]
                reply=bytes(u[B:B+size])
                legacy.put(d,A,inv);assert p.wait(timeout=10)==33
                return reply
            reply=grid2.handle(canonical(request),program,identity,gen,exchange)
            assert grid2.decode_reply(reply,inv)==(0,values)
            print('PASS draft 2 JSON bridge through native identity fixture',flush=True)
        finally:close(w)
        # Bypass host preflight to verify that the VM refuses invalid UTF-8.
        w=launch(11);p,d,u,df,uf,log,gen,inv,wd=w
        try:
            fr=bytearray(crexx_wire.encode_request_v2(program,identity,[b'x'],gen,inv))
            fr[-2]=255
            submit(w,fr);legacy.wait(p,u,H,inv)
            assert struct.unpack_from('<i',u,B+24)[0]==1
            legacy.put(d,A,inv);assert p.wait(timeout=10)==33
            print('PASS VM refused invalid UTF-8',flush=True)
        finally:close(w)
        # Malformed wire data must retire without publishing a response.
        sample=crexx_wire.encode_arguments_v2(identity,[b'hello'])
        bad_type=bytearray(sample)
        offset=16+len(identity.encode())
        struct.pack_into('<I',bad_type,offset,1)
        invalid=[sample[:-1],sample+b'x',bytes(bad_type),b'CRXARG02',
                 sample[:offset]+struct.pack('<II',2,65537)+b'x'*65537]
        for i,args in enumerate(invalid,20):
            w=launch(i);p,d,u,df,uf,log,gen,inv,wd=w
            try:
                fr=struct.pack('<8sQQqIIII',b'UMIIN001',gen,inv,0,len(program),len(args),0,0)+program+args+b'\xa5'
                submit(w,fr)
                assert p.wait(timeout=15)==35 and legacy.get(u,H)==0
                print('PASS malformed string request',i,flush=True)
            finally:close(w)
        assert legacy.digest(template)==orig
    print('PASS string native qualification',flush=True)
if __name__=='__main__':main()
