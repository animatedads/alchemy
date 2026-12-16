#!/usr/bin/env python3
"""TCG/KVM host fixture, genuine Expat native guest, not CPython or estate parent."""
import argparse, hashlib, mmap, os, pathlib, struct, subprocess, tempfile, shutil
from xml.parsers import expat
from bios3_check import N,H,E,A,B,RAM,digest,put,get,await_word,pss

def expected(data):
    p=expat.ParserCreate(namespace_separator='|');p.ordered_attributes=True
    h=14695981039346656037; elements=attrs=depth=maximum=textbytes=0; pending=False; refused=False
    def byte(b):
        nonlocal h
        h=((h^b)*1099511628211)&((1<<64)-1)
    def string(s):
        for b in s.encode():byte(b)
        byte(0)
    def flush():
        nonlocal pending
        if pending:byte(0);pending=False
    def start(n,a):
        nonlocal elements,attrs,depth,maximum
        flush();byte(83);string(n);elements+=1;depth+=1;maximum=max(maximum,depth)
        for i in range(0,len(a),2):byte(65);string(a[i]);string(a[i+1]);attrs+=1
        byte(59)
    def end(n):
        nonlocal depth
        flush();byte(69);string(n);depth-=1
    def text(s):
        nonlocal pending,textbytes
        if not pending:byte(84);pending=True
        b=s.encode();textbytes+=len(b)
        for x in b:byte(x)
    def doctype(*_):
        nonlocal refused
        refused=True;raise ValueError('DTD disabled')
    p.StartElementHandler=start;p.EndElementHandler=end;p.CharacterDataHandler=text;p.StartDoctypeDeclHandler=doctype
    try:p.Parse(data,True);flush();return (0,0,h,elements,attrs,maximum,textbytes)
    except ValueError:
        if refused:return (2,expat.errors.codes[expat.errors.XML_ERROR_ABORTED],0,0,0,0,0)
        raise
    except expat.ExpatError as e:return (1,e.code,0,0,0,0,0)

def main():
    a=argparse.ArgumentParser();a.add_argument('qemu',type=pathlib.Path);a.add_argument('bios',type=pathlib.Path);a.add_argument('guest',type=pathlib.Path);a.add_argument('--accel',choices=['tcg','kvm'],default='tcg');a.add_argument('--rom',type=pathlib.Path);a.add_argument('--private',type=pathlib.Path);args=a.parse_args();assert bool(args.rom)==bool(args.private)
    q,b,g=(x.resolve() for x in (args.qemu,args.bios,args.guest));print('QEMU',digest(q),'BIOS',digest(b),'guest',digest(g),flush=True)
    rom=args.rom.resolve() if args.rom else None;private=args.private.resolve() if args.private else None
    if rom:
        assert rom.stat().st_size==4<<20 and private.stat().st_size==8<<20
        rom_hash=digest(rom);private_hash=digest(private);print('ROM',rom_hash,'private template',private_hash,flush=True)
    cases=[('namespaces',b'<r xmlns="urn:r"><x a="1">abc&amp;def</x></r>'),('utf16','<?xml version="1.0" encoding="utf-16"?><a>£ café</a>'.encode('utf-16')),('invalid',b'<r><x></r>'),('DTD refused',b'<!DOCTYPE r [<!ENTITY x "test">]><r>&x;</r>'),('mixed',b'<r>one<a/>two<!-- ignore -->three<![CDATA[four]]></r>'),('empty',b''),('large',b'<r>'+b'x'*500000+b'</r>'),('nested',b'<r>'*300+b'</r>'*300)]
    with tempfile.TemporaryDirectory(prefix='pyumi-expat-') as temp:
        root=pathlib.Path(temp);template=root/'ram'
        with template.open('wb') as f:f.truncate(RAM);f.seek(0x400000);f.write(g.read_bytes())
        template.chmod(0o400);expected_hash=digest(template)
        def launch(i):
            sub=root/str(i);sub.mkdir();down=sub/'down';up=sub/'up'
            for f in (down,up):
                with f.open('wb') as fd:fd.truncate(N)
            df=down.open('r+b');uf=up.open('rb');d=mmap.mmap(df.fileno(),N);u=mmap.mmap(uf.fileno(),N,access=mmap.ACCESS_READ)
            gen=100+i;inv=200+i;d[:8]=b'UMIBNK01';put(d,8,gen);put(d,16,N);put(d,24,1)
            cmd=[str(q),'-bios',str(b),'-machine',f'pc,accel={args.accel},memory-backend=ram','-m','40M,slots=2,maxmem=2G','-smp','1','-nodefaults','-display','none','-no-reboot','-nic','none','-object',f'memory-backend-file,id=ram,size=40M,mem-path={template},share=off,prealloc=off,readonly=on,rom=off','-object',f'memory-backend-file,id=down,mem-path={down},size=16M,share=on,readonly=on,rom=on','-device','pc-dimm,id=d0,memdev=down,addr=0x100000000','-object',f'memory-backend-file,id=up,mem-path={up},size=16M,share=on','-device','pc-dimm,id=d1,memdev=up,addr=0x101000000','-device','isa-debug-exit,iobase=0xf4,iosize=4','-debugcon',f'file:{sub}/debug']
            if rom:
                state=sub/'private';shutil.copyfile(private,state);state.chmod(0o600)
                cmd[cmd.index('40M,slots=2,maxmem=2G')]='40M,slots=4,maxmem=2G'
                cmd+=['-object',f'memory-backend-file,id=extrom,mem-path={rom},size=4M,share=on,readonly=on,rom=on','-device','pc-dimm,id=romslot,memdev=extrom,addr=0x102000000','-object',f'memory-backend-file,id=extprivate,mem-path={state},size=8M,share=off','-device','pc-dimm,id=privslot,memdev=extprivate,addr=0x103000000']
            log=(sub/'qemu.log').open('wb');p=subprocess.Popen(cmd,stdin=subprocess.DEVNULL,stdout=log,stderr=log);return p,d,u,df,uf,log,gen,inv,sub
        def ready(w):
            p,d,u,*_,gen,inv,sub=w;await_word(p,u,16,1);assert u[:8]==b'UMIBRD01' and get(u,8)==gen
        def submit(w,data,mode='ok'):
            p,d,u,*_,gen,inv,sub=w;seed=os.urandom(16)
            if mode=='seed':seed=bytes(16)
            payload=seed+data;d[B:B+len(payload)]=payload;d[E:E+8]=b'PYXML001' if mode!='identity' else b'PYBOOT01';struct.pack_into('<I',d,E+8,15 if mode=='length' else len(payload));put(d,H+8,gen+(mode=='generation'));put(d,H+16,inv);struct.pack_into('<I',d,H+24,16);put(d,H,inv)
        def cleanup(w):
            p,d,u,df,uf,log,gen,inv,sub=w
            if p.poll() is None:p.kill();p.wait()
            for x in d,u,df,uf,log:x.close()
            if p.returncode not in (33,35):print('FAULT',sub.name,p.returncode,(sub/'debug').read_bytes(),(sub/'qemu.log').read_text(),flush=True)
        for wave in range(2):
            ws=[]
            try:
                for i in range(4):ws.append(launch(wave*4+i))
                for w in ws:ready(w)
                waiting=sum(pss(w[0]) for w in ws)
                for w,(_,data) in zip(ws,cases[wave*4:wave*4+4]):submit(w,data)
                for w in ws:await_word(w[0],w[2],H,w[7])
                held=sum(pss(w[0]) for w in ws)
                for w,(name,data) in zip(ws,cases[wave*4:wave*4+4]):
                    p,d,u,*_,gen,inv,sub=w;assert p.poll() is None;put(d,A,inv);assert p.wait(timeout=10)==33
                    assert u[E:E+8]==b'PYXML001' and get(u,H+8)==gen and get(u,H+16)==inv and struct.unpack_from('<I',u,E+8)[0]==48 and u[B:B+8]==b'XMLRES01'
                    out=struct.unpack_from('<IIQIIIIQ',u,B+8);assert out[:-1]==expected(data),(name,out,expected(data));assert 0<out[-1]<=4*1024*1024
                    print('PASS',name,'status',out[0],'elements',out[3],'peak heap payload',out[-1],flush=True)
                assert digest(template)==expected_hash;print('WAVE',wave+1,'waiting MiB',waiting/1024,'held MiB',held/1024,flush=True)
            finally:
                for w in ws:cleanup(w)
        for i,mode in enumerate(('seed','identity','length','generation','ack'),10):
            w=launch(i)
            try:
                ready(w);submit(w,b'<a/>',mode)
                if mode=='ack':await_word(w[0],w[2],H,w[7]);put(w[1],A,w[7]+1)
                assert w[0].wait(timeout=10)==35;assert get(w[2],H)==(w[7] if mode=='ack' else 0);print('PASS refused',mode,flush=True)
            finally:cleanup(w)
        if rom:
            assert digest(rom)==rom_hash and digest(private)==private_hash
            print('PASS immutable external ROM and private state template',flush=True)
        assert digest(template)==expected_hash;print('PASS 8/8 native Expat cases, 5/5 transport refusals, immutable template',expected_hash,flush=True)
if __name__=='__main__':main()
