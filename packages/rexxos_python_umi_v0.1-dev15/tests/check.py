import concurrent.futures as cf
import struct, subprocess, sys, unittest
from pathlib import Path
EXE = str(Path(sys.argv.pop(1)).resolve())
REQ=struct.Struct('<8sQQqIIII'); DESC=struct.Struct('<IIII'); RESP=struct.Struct('<8sQQiiIIIIQQ')
CAP=8*1024*1024

def frame(src, arg=b'', slots=(), gen=11, inv=1, utc=1797358860000000):
    if isinstance(src,str): src=src.encode()
    return REQ.pack(b'UMIIN001',gen,inv,utc,len(src),len(arg),len(slots),0)+src+arg+b''.join(DESC.pack(k,len(n),cap,len(data))+n+data for k,n,cap,data in slots)

def run(data): return subprocess.run([EXE],input=data,capture_output=True,timeout=5)
def parse(p,gen=11,inv=1,slots=()):
    assert p.returncode==0,p.stderr
    h=RESP.unpack_from(p.stdout); magic,g,i,api,rc,n,c,l1,l2,d1,d2=h
    assert (magic,g,i)==(b'UMIOUT01',gen,inv) and rc==0
    assert n<=CAP and l1<=65536 and l2<=65536 and api in (0,1)
    expected=[(i,s[2]) for i,s in enumerate(slots) if s[0]==3] if api==0 else []
    assert c==len(expected) and (api==0 or n==0)
    at=RESP.size; blobs=[]
    for size in (n,l1,l2):
        assert at+size<=len(p.stdout); blobs.append(p.stdout[at:at+size]); at+=size
    exports=[]
    for idx,cap in expected:
        j,present,size,res=DESC.unpack_from(p.stdout,at);at+=DESC.size
        assert j==idx and present in (0,1) and res==0 and size<=cap and (present or size==0)
        assert at+size<=len(p.stdout);exports.append((j,present,p.stdout[at:at+size]));at+=size
    assert at==len(p.stdout)
    return api,*blobs,d1,d2,exports

class Check(unittest.TestCase):
    def test_arithmetic(self):
        self.assertEqual(parse(run(frame('def main(arg, slots): return str(6*7)')))[1],b'42')
    def test_full_python_classes_imports(self):
        src='''import json, math, hashlib
class Item:
    def __init__(self,n): self.n=n
    def total(self): return sum(i*i for i in range(self.n))
def main(arg, slots):
    return json.dumps([Item(4).total(),math.isqrt(81),hashlib.sha256(arg).hexdigest()])'''
        self.assertEqual(parse(run(frame(src,b'abc')))[1],b'[14, 9, "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"]')
    def test_slots(self):
        slots=[(1,b'in/a',3,b'a\x00b'),(2,b'work',20,b''),(3,b'out',20,b''),(3,b'absent',1,b''),(3,b'empty',1,b'')]
        src='''def main(arg,s):
    s.write('work', s.read('in/a')+arg)
    s.write('out',s.read('work'))
    s.write('empty',b'')
    return s.read('out')'''
        r=parse(run(frame(src,b'c',slots)),slots=slots)
        self.assertEqual(r[1],b'a\x00bc'); self.assertEqual(r[-1],[(2,1,b'a\x00bc'),(3,0,b''),(4,1,b'')])
    def test_error_rollback(self):
        slots=[(3,b'out',5,b'')]
        r=parse(run(frame("def main(arg,s):\n s.write('out',b'yes')\n raise ValueError('oops')",slots=slots)),slots=slots)
        self.assertEqual((r[0],r[1],r[-1]),(1,b'',[]));self.assertIn(b'ValueError: oops',r[3])
    def test_slot_denial(self):
        slots=[(1,b'in',1,b'x'),(3,b'out',1,b'')]
        for line in ["s.write('in',b'y')","s.write('out',b'xx')","s.read('absent')","s.write('new',b'x')"]:
            with self.subTest(line=line): self.assertEqual(parse(run(frame('def main(arg,s): '+line,slots=slots)),slots=slots)[0],1)
    def test_logs(self):
        r=parse(run(frame("import sys\ndef main(arg,s):\n print('x'*70000,end='')\n print('err',file=sys.stderr)")))
        self.assertEqual((len(r[2]),r[3],r[4],r[5]),(65536,b'err\n',4464,0))
    def test_syntax_error(self): self.assertEqual(parse(run(frame('def :')))[0],1)
    def test_bad_return(self): self.assertEqual(parse(run(frame('def main(arg,s): return 42')))[0],1)
    def test_big_return(self): self.assertEqual(parse(run(frame('def main(arg,s): return b"x"*(8388609)')))[0],1)
    def test_bad_frames(self):
        good=frame('def main(arg,s): pass')
        variants=[b'',good[:47],b'badmagic'+good[8:],good[:-1],good+b'x',frame('x',gen=0),frame('x',inv=0),frame('x',slots=[(3,b'../a',1,b'')]),frame('x',slots=[(3,b'a',1,b''),(2,b'a',1,b'')]),frame('x',slots=[(3,b'a',0,b'')]),frame('x',slots=[(3,b'a',CAP+1,b'')]),frame('x',slots=[(3,b'a',1,b'x')]),frame('x',slots=[(4,b'a',1,b'')]),frame('x',slots=[(1,b'a',2,b'x')])]
        for i,data in enumerate(variants):
            with self.subTest(case=i):
                p=run(data);self.assertEqual(p.returncode,20);self.assertEqual(p.stdout,b'')
    def test_two_waves(self):
        src='''def main(arg,s):
    global fresh
    assert 'fresh' not in globals()
    fresh=1
    assert s.read('out')==b''
    s.write('out',arg)
    return str(s.generation)+':'+str(s.invocation)+':'+str(s.utc_us)'''
        slots=[(3,b'out',16,b'')]
        def job(i):
            arg=str(i).encode();r=parse(run(frame(src,arg,slots,gen=30+i,inv=1)),gen=30+i,slots=slots)
            return r[0]==0 and r[1]==f'{30+i}:1:1797358860000000'.encode() and r[-1]==[(0,1,arg)]
        with cf.ThreadPoolExecutor(max_workers=4) as pool:
            for base in (0,4): self.assertEqual(list(pool.map(job,range(base,base+4))),[True]*4)
    def test_deadline_supervisor(self):
        with self.assertRaises(subprocess.TimeoutExpired): subprocess.run([EXE],input=frame('def main(arg,s):\n while True: pass'),capture_output=True,timeout=.25)
        self.assertEqual(parse(run(frame('def main(arg,s): return b"clean"',gen=12)),gen=12)[1],b'clean')

if __name__=='__main__': unittest.main(verbosity=2)
