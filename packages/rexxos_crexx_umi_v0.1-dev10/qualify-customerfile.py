#!/usr/bin/env python3
"""Run published CustomerFile blocks through the native cREXX guest."""
import argparse, mmap, pathlib, struct, subprocess, tempfile
from decimal import Decimal
from importlib.machinery import SourceFileLoader
import grid_task_wire_v2 as grid
import crexx_wire as wire
from grid_task_wire import canonical, digest
HERE=pathlib.Path(__file__).resolve().parent
legacy=SourceFileLoader('legacy',str(HERE/'qualify-legacy.py')).load_module()
N,H,E,A,B,RAM=legacy.N,legacy.H,legacy.E,legacy.A,legacy.B,legacy.RAM
DESC='rxsig1|customerfile.compute|.string|block=.string'
def reference(text):
    totals=[0]*6
    for line in text.split('\n'):
        line=line.rstrip('\r')
        if not line:continue
        name,sep,_=line.partition(',"')
        if not sep:raise ValueError('missing name separator')
        amount=line.rsplit(',',1)[-1].strip()
        start=next(i for i,c in enumerate(amount) if '0'<=c<='9')
        x=len(name.encode('utf-8'));y=int(Decimal(amount[start:])*100)
        totals=[a+b for a,b in zip(totals,(1,x,y,x*y,x*x,y*y))]
    return [str(v) for v in totals]
def main():
    p=argparse.ArgumentParser()
    for n in ('qemu','bios','guest'):p.add_argument(n,type=pathlib.Path)
    o=p.parse_args();q,bios,g=(v.resolve() for v in (o.qemu,o.bios,o.guest))
    assert legacy.digest(q)=='42cb90037605aff2fd6cd77ad5e79c02b7938ad849bf92b9d6402de193f9e8b9'
    assert legacy.digest(bios)=='724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260'
    program=(HERE/'fixtures/customerfile.rxbin').read_bytes()
    cases=[]
    for file in ('mock_customers.csv','mock_uk_customers.csv'):
        rows=(HERE/'fixtures'/file).read_bytes().decode('utf-8').splitlines()[1:]
        assert len(rows)==1000
        for i in range(0,len(rows),25):cases.append((file+':'+str(i//25+1),'\n'.join(rows[i:i+25])))
    assert reference(cases[0][1])==['25','339','3169173','42703672','4697','568226091125']
    cases += [('unicode','Éva 😀,"Road",£1578.199\r\n\n李,"Street",$0.09\r\n'),('empty',''),('zero','A,"X",$0.00'),
              ('maximum','\n'.join(['A,"X",$100000.99']*100))]
    golden_request=(HERE/'fixtures/golden/request.jsonl').read_bytes()
    golden_response=(HERE/'fixtures/golden/response.jsonl').read_bytes()
    golden=grid.parse_request(golden_request)
    cases.append(('golden',golden['args'][0]))
    for i,block in enumerate(('A', 'A,"B",$', 'A,"B",$1.', 'A,"B",$1.2x',
                              'A,"B",$100001', '\n'.join(['A,"B",$1']*101))):
        cases.append(('invalid:'+str(i),block))
    with tempfile.TemporaryDirectory(prefix='crexx-customer-') as td:
        root=pathlib.Path(td);ram=root/'ram'
        with ram.open('wb') as f:f.truncate(RAM);f.seek(0x400000);f.write(g.read_bytes())
        ram.chmod(0o400)
        for i,(label,block) in enumerate(cases):
            wd=root/str(i);wd.mkdir();dp,up=wd/'down',wd/'up'
            for f in (dp,up):
                with f.open('wb') as s:s.truncate(N)
            gen,inv=100+i,1042 if label=='golden' else 1000+i
            with dp.open('r+b') as df,up.open('rb') as uf, mmap.mmap(df.fileno(),N) as d,mmap.mmap(uf.fileno(),N,access=mmap.ACCESS_READ) as u:
                d[:32]=struct.pack('<8sQQQ',b'UMIBNK01',gen,N,1)
                cmd=[str(q),'-bios',str(bios),'-machine','pc,accel=tcg,memory-backend=ram','-cpu','max','-m','40M,slots=2,maxmem=2G','-smp','1','-nodefaults','-display','none','-no-reboot','-nic','none','-object',f'memory-backend-file,id=ram,size=40M,mem-path={ram},share=off,prealloc=off,readonly=on,rom=off','-object',f'memory-backend-file,id=down,mem-path={dp},size=16M,share=on,readonly=on,rom=on','-device','pc-dimm,id=d0,memdev=down,addr=0x100000000','-object',f'memory-backend-file,id=up,mem-path={up},size=16M,share=on','-device','pc-dimm,id=d1,memdev=up,addr=0x101000000','-device','isa-debug-exit,iobase=0xf4,iosize=4','-debugcon',f'file:{wd}/debug']
                with (wd/'qemu.log').open('wb') as log:
                    proc=subprocess.Popen(cmd,stdin=subprocess.DEVNULL,stdout=log,stderr=log)
                    try:
                        legacy.wait(proc,u,16,1)
                        def exchange(fr,ge,iv,deadline):
                            assert (ge,iv)==(gen,inv)
                            d[B:B+len(fr)]=fr;d[E:E+16]=struct.pack('<8sII',b'UMIWIRE1',len(fr),0)
                            d[H:H+64]=struct.pack('<QQQI36x',0,gen,inv,16);legacy.put(d,H,inv)
                            legacy.wait(proc,u,H,inv)
                            size=struct.unpack_from('<I',u,E+8)[0]
                            response=bytes(u[B:B+size])
                            legacy.put(d,A,inv);assert proc.wait(timeout=10)==33
                            return response
                        if label.startswith('invalid:'):
                            try: grid.validate_block(block)
                            except ValueError: pass
                            else: raise AssertionError('preflight accepted '+label)
                            frame=wire.encode_request_v2(program,DESC,[block],gen,inv)
                            status,raw=wire.decode_response_v2(exchange(frame,gen,inv,60000),gen,inv)
                            assert (status,raw)==(0,b'invalid'), (label,status,raw)
                            print('PASS native refusal',label,flush=True)
                            continue
                        args=[block]
                        req=dict(op='customerfile.compute',job='qualification',step=i+1,attempt=1,inv=inv,args=args,args_sha256=digest(args),deadline_ms=60000)
                        request_line=golden_request if label=='golden' else canonical(req)
                        reply=grid.handle(request_line,program,DESC,gen,exchange)
                        if label=='golden':
                            assert reply==golden_response, (reply,golden_response)
                        status,result=grid.decode_reply(reply,inv)
                        assert (status,result)==(0,reference(block)),(label,status,result,reference(block))
                        print('PASS',label,','.join(result),flush=True)
                    except Exception:
                        print('FAIL',label, 'QEMU', (wd/'qemu.log').read_text(errors='replace'), 'DEBUG', (wd/'debug').read_text(errors='replace') if (wd/'debug').exists() else '',flush=True)
                        raise
                    finally:
                        if proc.poll() is None:proc.kill();proc.wait()
    print('PASS 80 published blocks, byte-exact golden pair and Unicode/empty/zero cases',flush=True)
if __name__=='__main__':main()
