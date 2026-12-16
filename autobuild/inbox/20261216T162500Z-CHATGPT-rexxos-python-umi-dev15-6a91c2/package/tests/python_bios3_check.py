#!/usr/bin/env python3
"""Native CPython commissioning fixture; NOT UmiNativeHost qualification."""
import argparse, hashlib, mmap, pathlib, struct, subprocess, tempfile, time
from bios3_check import digest, put, get, await_word, pss, N,H,E,A,B,RAM
REQ=struct.Struct('<8sQQqIIII'); DESC=struct.Struct('<IIII'); RESP=struct.Struct('<8sQQiiIIIIQQ')
def frame(src,arg,slots,g,i):
    s=src.encode()
    return REQ.pack(b'UMIIN001',g,i,1234,len(s),len(arg),len(slots),0)+s+arg+b''.join(DESC.pack(k,len(n),cap,len(b))+n+b for k,n,cap,b in slots)+b'\xa5'
def main():
    a=argparse.ArgumentParser();a.add_argument('qemu',type=pathlib.Path);a.add_argument('bios',type=pathlib.Path);a.add_argument('guest',type=pathlib.Path);a.add_argument('--cpu',default='max');a.add_argument('--one',action='store_true');a.add_argument('--negative',action='store_true');a.add_argument('--no-entropy',action='store_true');args=a.parse_args()
    q,b,g=map(lambda x:x.resolve(),(args.qemu,args.bios,args.guest))
    print('QEMU',digest(q),'BIOS',digest(b),'guest',digest(g),'CPU',args.cpu,flush=True)
    cases=[
       ('def main(a,s): return str(int(a)**3)',b'11',[],b'1331'),
       ('import json,xml.etree.ElementTree as ET, pyexpat, _elementtree\ndef main(a,s):\n assert json.__spec__.origin==ET.__spec__.origin=="frozen"\n assert pyexpat.__spec__.origin==_elementtree.__spec__.origin=="built-in"\n return json.dumps([sum(range(13)),ET.fromstring(a)[0].text])','<?xml version="1.0" encoding="utf-16"?><a><b>hello</b></a>'.encode('utf-16'),[],b'[78, "hello"]'),
       ('import math\ndef main(a,s): return str((math.sqrt(81),math.fma(2,3,4),math.sin(0)))',b'',[],b'(9.0, 10.0, 0.0)'),
       ('def main(a,s):\n s.write("out",s.read("in")+a)\n print("JOB LOG")\n return b"42"',b'c',[(1,b'in',3,b'a\0b'),(3,b'out',8,b'')],b'42'),
       ('import json\nclass Counter:\n def __init__(self,n): self.n=n\n def total(self): return sum(range(self.n+1))\ndef main(a,s): return json.dumps(Counter(int(a)).total())',b'20',[],b'210'),
       ('import sys\ndef main(a,s): return str(sys.version_info[:3])',b'',[],b'(3, 13, 5)'),
       ('import time\ndef main(a,s):\n assert time.monotonic()<=time.monotonic()\n return str(time.gmtime(0).tm_year)',b'',[],b'1970'),
       ('def main(a,s):\n s.write("out",b"pending")\n raise ValueError("rollback")',b'',[(3,b'out',8,b'')],None),
    ]
    if args.one or args.no_entropy:cases=cases[:1]
    if args.negative:cases=[cases[0]]*4
    with tempfile.TemporaryDirectory(prefix='pyumi-actual-') as td:
      root=pathlib.Path(td);template=root/'ram'
      with template.open('wb') as f:f.truncate(RAM);f.seek(0x400000);f.write(g.read_bytes())
      template.chmod(0o400);expected=digest(template)
      for wave in range((len(cases)+3)//4):
        ws=[]
        try:
          for j,case in enumerate(cases[wave*4:wave*4+4],wave*4):
            sub=root/str(j);sub.mkdir();dpath=sub/'down';upath=sub/'up'
            for path in [dpath,upath]:
              with path.open('wb') as f:f.truncate(N)
            df=dpath.open('r+b');uf=upath.open('rb');d=mmap.mmap(df.fileno(),N);u=mmap.mmap(uf.fileno(),N,access=mmap.ACCESS_READ)
            gen,inv=100+j,200+j
            d[:32]=struct.pack('<8sQQQ',b'UMIBNK01',gen,N,1)
            cmd=[str(q),'-L',str(q.parent/'pc-bios'),'-bios',str(b),'-machine','pc,accel=tcg,memory-backend=ram','-cpu',args.cpu,'-m','40M,slots=2,maxmem=2G','-smp','1','-nodefaults','-display','none','-no-reboot','-nic','none','-object',f'memory-backend-file,id=ram,size=40M,mem-path={template},share=off,prealloc=off,readonly=on,rom=off','-object',f'memory-backend-file,id=down,mem-path={dpath},size=16M,share=on,readonly=on,rom=on','-device','pc-dimm,id=d0,memdev=down,addr=0x100000000','-object',f'memory-backend-file,id=up,mem-path={upath},size=16M,share=on','-device','pc-dimm,id=d1,memdev=up,addr=0x101000000','-device','isa-debug-exit,iobase=0xf4,iosize=4','-debugcon',f'file:{sub}/debug']
            log=(sub/'qemu.log').open('wb');p=subprocess.Popen(cmd,stdin=subprocess.DEVNULL,stdout=log,stderr=log)
            ws.append((p,d,u,df,uf,log,gen,inv,sub,case))
          if args.no_entropy:
            p,d,u,*_=ws[0];assert p.wait(timeout=10)==49 and get(u,16)==0 and get(u,H)==0
            print('PASS no entropy: refused before READY or response',flush=True);continue
          for p,d,u,df,uf,log,gen,inv,sub,case in ws:
            await_word(p,u,16,1);assert u[:24]==struct.pack('<8sQQ',b'UMIBRD01',gen,1)
          print('WAVE',wave+1,len(ws),'WAITING; total PSS MiB',round(sum(pss(w[0]) for w in ws)/1024,2),flush=True)
          for p,d,u,df,uf,log,gen,inv,sub,case in ws:
            src,arg,slots,_=case;mode=gen-100 if args.negative else -1
            payload=frame(src,arg,[(4,b'lib',1,b'')] if mode==2 else slots,gen,inv)
            if mode==1:payload=payload[:-1]+b'Z'
            d[B:B+len(payload)]=payload;d[E:E+16]=struct.pack('<8sII',b'UMIWIRE1',len(payload),0);d[H:H+64]=struct.pack('<QQQI36x',0,gen+(mode==0),inv,16);put(d,H,inv)
          if args.negative:
            for p,d,u,df,uf,log,gen,inv,sub,case in ws:
              mode=gen-100
              if mode==3:await_word(p,u,H,inv);put(d,A,inv+1)
              assert p.wait(timeout=10)==35 and get(u,H)==(inv if mode==3 else 0)
              print('PASS native refusal', ['generation','final marker','unbound external library','wrong ACK'][mode],flush=True)
            assert digest(template)==expected;continue
          for p,d,u,df,uf,log,gen,inv,sub,case in ws:
            await_word(p,u,H,inv);assert p.poll() is None
            assert u[H:H+64]==struct.pack('<QQQI36x',inv,gen,inv,16)
            magic,n,res=struct.unpack_from('<8sII',u,E);assert magic==b'UMIWIRE1' and not res and 64<=n<=8<<20
            raw=u[B:B+n];magic,x,y,status,rc,ln,count,stdout,stderr,dropped,dropped_err=RESP.unpack_from(raw)
            assert (magic,x,y,rc)==(b'UMIOUT01',gen,inv,0)
            expected_result=case[3]; result=raw[64:64+ln];out=raw[64+ln:64+ln+stdout];err=raw[64+ln+stdout:64+ln+stdout+stderr]
            assert status==(expected_result is None),(status,result,err)
            assert result==(expected_result or b''),(result,expected_result,err)
            at=64+ln+stdout+stderr
            if expected_result==b'42':
              assert (count,out)==(1,b'JOB LOG\n');assert DESC.unpack_from(raw,at)==(1,1,4,0);assert raw[at+16:]==b'a\0bc';at+=20
            elif expected_result is None:assert count==0 and b'ValueError: rollback' in err
            else:assert count==0
            assert at==len(raw);print('JOB',gen,inv,'status',status,'result',result,flush=True)
          print('WAVE',wave+1,'ACK-held total PSS MiB',round(sum(pss(w[0]) for w in ws)/1024,2),flush=True)
          for p,d,u,df,uf,log,gen,inv,sub,case in ws:
            put(d,A,inv);assert p.wait(timeout=10)==33
          assert digest(template)==expected
          print('WAVE',wave+1,len(ws),'PASS',flush=True)
        finally:
          for p,d,u,df,uf,log,gen,inv,sub,case in ws:
            if p.poll() is None:p.kill();p.wait()
            for obj in [d,u,df,uf,log]:obj.close()
            print('DEBUG',sub.name,'exit',p.returncode,(sub/'debug').read_text(errors='replace') if (sub/'debug').exists() else '',(sub/'qemu.log').read_text(errors='replace'),flush=True)
      print('PASS',len(cases),('no-entropy refusal' if args.no_entropy else 'native refusal cases' if args.negative else 'native CPython jobs')+'; immutable template',flush=True)
if __name__=='__main__':main()
