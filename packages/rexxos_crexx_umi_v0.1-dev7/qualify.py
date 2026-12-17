#!/usr/bin/env python3
"""Commission typed calls against real compiled cREXX in isolated µMIs."""
import argparse, hashlib, mmap, pathlib, struct, subprocess, tempfile, time
import crexx_wire
import grid_task_wire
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
    program=(pathlib.Path(__file__).parent/'fixtures/umitask.rxbin').read_bytes()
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
        def submit(w,arguments):
            p,d,u,df,uf,log,gen,inv,wd=w
            legacy.wait(p,u,16,1)
            if isinstance(arguments,bytes) and arguments.startswith(b'UMIIN001'):
                fr=arguments
            elif isinstance(arguments,tuple):
                desc,values=arguments
                fr=crexx_wire.encode_request(program,desc,values,gen,inv,1234)
            else:
                fr=struct.pack('<8sQQqIIII',b'UMIIN001',gen,inv,1234,len(program),len(arguments),0,0)+program+arguments+b'\xa5'
            d[B:B+len(fr)]=fr;d[E:E+16]=struct.pack('<8sII',b'UMIWIRE1',len(fr),0)
            d[H:H+64]=struct.pack('<QQQI36x',0,gen,inv,16);legacy.put(d,H,inv)
        def close(w):
            p,d,u,df,uf,log,gen,inv,wd=w
            if p.poll() is None:p.kill();p.wait()
            for f in (d,u,df,uf,log):f.close()
        for wave in range(2):
            ws=[]
            try:
                for i in range(4):ws.append(launch(wave*4+i))
                for w,(desc,args,expected) in zip(ws,tests[wave*4:wave*4+4]):submit(w,(desc,args))
                for w,(desc,args,expected) in zip(ws,tests[wave*4:wave*4+4]):
                    p,d,u,df,uf,log,gen,inv,wd=w
                    legacy.wait(p,u,H,inv)
                    assert u[B:B+64]==struct.pack('<8sQQiiIIIIQQ',b'UMIOUT01',gen,inv,0,0,16,0,0,0,0,0)
                    assert u[B+64:B+80]==b'CRXRES01'+struct.pack('<q',expected), (desc,args,(wd/'debug').read_text())
                    assert crexx_wire.decode_response(u[B:B+80],gen,inv)==(0,expected)
                    legacy.put(d,A,inv);assert p.wait(timeout=10)==33
                    print('PASS',desc,args,expected,flush=True)
            finally:
                for w in ws:close(w)
        # The controller commits only complete waves. Drop one reply from the
        # first wave and repeat all six jobs on fresh guest generations.
        serial=100
        def wave(chunks,drop=None):
            nonlocal serial
            workers=[]
            try:
                for first,count in chunks:
                    w=launch(serial);serial+=1;workers.append(w)
                    submit(w,('rxsig1|umitask.sumrows|.int|first=.int,count=.int',[first,count]))
                results=[]
                for index,w in enumerate(workers):
                    p,d,u,df,uf,log,gen,inv,wd=w
                    legacy.wait(p,u,H,inv)
                    if index==drop:
                        results.append(None)
                        p.kill();p.wait()
                    else:
                        status,value=crexx_wire.decode_response(u[B:B+80],gen,inv)
                        assert status==0
                        results.append(value)
                if drop is not None:
                    return None
                for w in workers:
                    p,d,u,df,uf,log,gen,inv,wd=w
                    legacy.put(d,A,inv);assert p.wait(timeout=10)==33
                return results
            finally:
                for w in workers:close(w)
        chunks=[(first,25) for first in range(1,1001,25)]
        committed=[]
        for offset in range(0,len(chunks),6):
            batch=chunks[offset:offset+6]
            if offset==0:
                assert wave(batch,drop=2) is None
                print('PASS dropped reply; discarded entire wave of six',flush=True)
            values=wave(batch)
            expected=[sum(i*i+3*i for i in range(first,first+count)) for first,count in batch]
            assert values==expected,(values,expected)
            committed.extend(values)
        assert len(committed)==40 and sum(committed)==sum(i*i+3*i for i in range(1,1001))
        print('PASS 40 TASK chunks / 1000 synthetic rows; replayed one wave; total',sum(committed),flush=True)
        # Exercise the proposed grid envelope over real guests. Only the
        # missing item is retried, with a new invocation and attempt.
        workers=[launch(300+i) for i in range(6)]
        committed_items={}
        def grid_call(worker,step,attempt,lose=False):
            p,d,u,df,uf,log,gen,inv,wd=worker
            args=[1+25*step,25]
            request=dict(op='umitask.sumrows',job='wave-test',step=step+1,
                         attempt=attempt,inv=inv,args=args,
                         args_sha256=grid_task_wire.digest(args),deadline_ms=10000)
            def exchange(frame,g,v,deadline):
                assert (g,v,deadline)==(gen,inv,10000)
                submit(worker,frame)
                legacy.wait(p,u,H,inv)
                if lose:
                    p.kill();p.wait()
                    raise TimeoutError('injected lost reply')
                reply=bytes(u[B:B+80])
                legacy.put(d,A,inv);assert p.wait(timeout=10)==33
                return reply
            reply=grid_task_wire.json.loads(grid_task_wire.handle(
                grid_task_wire.canonical(request),program,gen,exchange))
            assert reply['inv']==inv and reply['status']=='ok'
            assert reply['result_sha256']==grid_task_wire.digest(reply['result'])
            return reply['result']
        try:
            for i,w in enumerate(workers):
                try: value=grid_call(w,i,1,lose=(i==2))
                except TimeoutError: continue
                committed_items[i]=value
        finally:
            for w in workers:close(w)
        retry=launch(310)
        try:committed_items[2]=grid_call(retry,2,2)
        finally:close(retry)
        assert len(committed_items)==6
        assert sum(committed_items.values())==sum(i*i+3*i for i in range(1,151))
        print('PASS grid envelope; one lost item retried on attempt 2; six results committed',flush=True)
        # Draft 2 uses the shipped RXBIN fixtures and the exact shipped guest.
        import grid_task_wire_v2 as grid2
        programs = {k: (pathlib.Path(__file__).parent / 'fixtures' / (k + '.rxbin')).read_bytes()
                    for k in ('umitask', 'strings')}
        cases = [('umitask.multiply', [7, 9], '63'),
                 ('umitask.identity', [-(1 << 63)], '-9223372036854775808'),
                 ('crxstrings.identity', ['café\0終'], 'café\0終'),
                 ('crxstrings.join', ['café', '\0終'], 'café\0終')]
        for index, (op, args, expected) in enumerate(cases):
            worker = launch(400 + index)
            p,d,u,df,uf,log,gen,inv,wd = worker
            try:
                request = dict(op=op, job='grid-v2', step=index+1, attempt=1,
                               inv=inv, args=args, args_sha256=grid2.digest(args), deadline_ms=10000)
                def exchange2(frame, generation, invocation, deadline):
                    assert (generation, invocation, deadline) == (gen, inv, 10000)
                    submit(worker, frame)
                    legacy.wait(p, u, H, inv)
                    size = struct.unpack_from('<I', u, B+32)[0]
                    reply = bytes(u[B:B+64+size])
                    legacy.put(d, A, inv)
                    assert p.wait(timeout=10) == 33
                    return reply
                reply = grid2.json.loads(grid2.handle(grid2.canonical(request), programs, gen, exchange2))
                assert reply['status'] == 'ok' and reply['result'] == expected
                assert reply['result_sha256'] == grid2.digest(expected)
                print('PASS grid v2', op, flush=True)
            finally:
                close(worker)
        invalid=[('bad magic',b'BAD'),('truncated',frame_args(mul,[7,9])[:-1]),
                 ('wrong type',frame_args('rxsig1|umitask.twice|.int|input=.string',[1])),
                 ('wrong count',frame_args(mul,[1])),('extra bytes',frame_args(identity,[1])+b'x')]
        for i,(name,arg) in enumerate(invalid,20):
            w=launch(i)
            try:
                submit(w,arg);p,d,u,*_=w
                assert p.wait(timeout=10)==35 and legacy.get(u,H)==0
                print('PASS refusal',name,flush=True)
            finally:close(w)
        w=launch(30)
        try:
            submit(w,frame_args('rxsig1|umitask.missing|.int|input=.int',[1]))
            p,d,u,df,uf,log,gen,inv,wd=w;legacy.wait(p,u,H,inv)
            assert u[B+24:B+28]==struct.pack('<i',1) and u[B+32:B+36]==bytes(4)
            legacy.put(d,A,inv);assert p.wait(timeout=10)==33
            print('PASS unknown procedure reported',flush=True)
        finally:close(w)
        assert legacy.digest(template)==orig
    print('PASS 8 typed calls, 5 invalid frames, 1 missing procedure, immutable template')
if __name__=='__main__':main()
