"""Actual CPython execution through the C guest adapter using in-memory banks.
This is a guest-side unit/integration fixture, not a parent implementation.
No QEMU boot, no production parent, no isolation/sandbox claim."""
import ctypes as c
import importlib.util
import mmap
import struct
import sys
import unittest
from pathlib import Path

assert sys.version_info[:3] == (3,13,5), sys.version
path=Path(__file__).resolve().parents[1]/'src/bootstrap.py'
spec=importlib.util.spec_from_file_location('python_umi_bootstrap',path)
boot=importlib.util.module_from_spec(spec)
spec.loader.exec_module(boot)
lib=c.PyDLL(str(Path(sys.argv.pop(1)).resolve()))
N=16<<20; CAP=8<<20; H=0x1000; E=0x2000; A=0x5000; B=0x200000
Q=struct.Struct('<Q')
class State(c.Structure):
    _fields_=[('down',c.c_void_p),('up',c.c_void_p),('generation',c.c_uint64),('invocation',c.c_uint64),('hold',c.c_uint),('state',c.c_uint)]
lib.pyumi_bank_ready.argtypes=[c.POINTER(State),c.c_void_p,c.c_void_p,c.c_size_t]
lib.pyumi_bank_execute.argtypes=[c.POINTER(State),c.py_object]
lib.pyumi_bank_ack.argtypes=[c.POINTER(State)]
for name in ('ready','execute','ack'):getattr(lib,'pyumi_bank_'+name).restype=c.c_int

def req(src,arg=b'',slots=(),gen=17,inv=99,final=b'\xa5'):
    if isinstance(src,str):src=src.encode()
    return boot.REQ.pack(b'UMIIN001',gen,inv,1234,len(src),len(arg),len(slots),0)+src+arg+b''.join(boot.DESC.pack(k,len(n),cap,len(data))+n+data for k,n,cap,data in slots)+final
def addr(m):return c.addressof(c.c_char.from_buffer(m))
class Banks:
    def __init__(self,gen=17,hold=1):
        self.d=mmap.mmap(-1,N);self.u=mmap.mmap(-1,N);self.state=State();self.gen=gen
        self.d[:32]=struct.pack('<8sQQQ',b'UMIBNK01',gen,N,hold)
    def __enter__(self):return self
    def __exit__(self,*args):self.d.close();self.u.close()
    def ready(self):return lib.pyumi_bank_ready(c.byref(self.state),addr(self.d),addr(self.u),N)
    def submit(self,frame,inv=99):
        self.d[B:B+len(frame)]=frame
        self.d[E:E+16]=struct.pack('<8sII',b'UMIWIRE1',len(frame),0)
        self.d[H:H+64]=struct.pack('<QQQI36x',0,self.gen,inv,16)
        Q.pack_into(self.d,H,inv)
    def execute(self,handler=boot.run_frame):return lib.pyumi_bank_execute(c.byref(self.state),handler)
    def ack(self):return lib.pyumi_bank_ack(c.byref(self.state))
    def collect(self,slots=(),inv=99):
        # Local assertion helper; no QEMU launcher or replacement parent.
        assert self.u[:24]==struct.pack('<8sQQ',b'UMIBRD01',self.gen,1)
        assert self.u[H:H+64]==struct.pack('<QQQI36x',inv,self.gen,inv,16)
        magic,n,res=struct.unpack_from('<8sII',self.u,E)
        assert magic==b'UMIWIRE1' and not res and 64<=n<=CAP
        b=self.u[B:B+n];h=boot.RESP.unpack_from(b)
        magic,gen,v,status,rc,ln,count,stdout,stderr,dropped,dropped_err=h
        assert (magic,gen,v,rc)==(b'UMIOUT01',self.gen,inv,0)
        assert status in (0,1)
        at=64;parts=[]
        for length in (ln,stdout,stderr):
            parts.append(b[at:at+length]);at+=length
        expected=[(i,s[2]) for i,s in enumerate(slots) if s[0]==3] if status==0 else []
        assert len(expected)==count
        exports=[]
        for idx,cap in expected:
            j,present,size,r=boot.DESC.unpack_from(b,at);at+=16
            assert idx==j and present in (0,1) and size<=cap and not r and (present or not size)
            exports.append((idx,present,b[at:at+size]));at+=size
        assert at==len(b)
        return status,*parts,dropped,dropped_err,exports

class Check(unittest.TestCase):
    def success(self,src,arg=b'',slots=(),gen=17,hold=1):
        with Banks(gen,hold) as b:
            self.assertEqual(b.ready(),1);self.assertEqual(b.execute(),0)
            frame=req(src,arg,slots,gen)
            b.submit(frame);initial=b.d[:]
            # Ensure actual jobs do not need stdio transport at all.
            old=sys.stdin;sys.stdin=None
            try:self.assertEqual(b.execute(),1)
            finally:sys.stdin=old
            self.assertEqual(b.d[:],initial)
            result=b.collect(slots)
            if hold:
                self.assertEqual(b.ack(),0);Q.pack_into(b.d,A,99)
            self.assertEqual(b.ack(),1);self.assertEqual(b.execute(),-1)
            return result
    def test_source_arithmetic(self):
        self.assertEqual(self.success('def main(a,s): return str(int(a)**3)',b'11')[1],b'1331')
    def test_classes_json_xml(self):
        src="""import json, xml.etree.ElementTree as ET
class Counter:
    def __init__(self,n): self.n=n
    def total(self): return sum(range(self.n+1))
def main(a,s): return json.dumps([Counter(12).total(),ET.fromstring(a)[0].text])"""
        self.assertEqual(self.success(src,b'<a><b>hello</b></a>')[1],b'[78, "hello"]')
    def test_input_work_outputs_logs(self):
        slots=[(1,b'in',3,b'a\0b'),(2,b'work',8,b''),(3,b'out',8,b''),(3,b'no',8,b''),(3,b'empty',8,b'')]
        r=self.success("""def main(a,s):
 s.write('work',s.read('in')+a)
 s.write('out',s.read('work'))
 s.write('empty',b'')
 print('JOB LOG')
 return b'42'""",b'c',slots)
        self.assertEqual(r,(0,b'42',b'JOB LOG\n',b'',0,0,[(2,1,b'a\0bc'),(3,0,b''),(4,1,b'')]))
    def test_rollback(self):
        r=self.success("def main(a,s):\n s.write('out',b'pending')\n raise ValueError('x')",slots=[(3,b'out',10,b'')])
        self.assertEqual((r[0],r[1],r[-1]),(1,b'',[]));self.assertIn(b'ValueError: x',r[3])
    def test_combined_capacity(self):
        r=self.success("def main(a,s):\n s.write('out',b'x'*1048576)\n return b'y'*(7*1048576)",slots=[(3,b'out',1048576,b'')])
        self.assertEqual((r[0],r[1],r[-1]),(1,b'',[]));self.assertIn(b'combined result',r[3])
    def test_bounded_log(self):
        r=self.success("def main(a,s): print('z'*70000,end=''); return 'ok'")
        self.assertEqual((r[1],len(r[2]),r[4]),(b'ok',65536,4464))
    def test_two_waves(self):
        for i in range(8):
            r=self.success("def main(a,s):\n assert s.read('out')==b''\n s.write('out',a)\n return str(s.generation)",str(i).encode(),[(3,b'out',8,b'')],gen=100+i,hold=i%2)
            self.assertEqual(r[1],str(100+i).encode());self.assertEqual(r[-1],[(0,1,str(i).encode())])
    def test_bank_refusals(self):
        source='def main(a,s): return b"ok"'
        variants=[req(source,gen=18),req(source,inv=98),req(source,final=b''),req(source,final=b'Z'),req(source,final=b'\xa5\xa5'),req(source,slots=[(4,b'lib',1,b'')]),req(source,slots=[(1,b'in',1,b'')]),req(source,slots=[(3,b'../escape',1,b'')])]
        for data in variants:
            with self.subTest(data=data[-40:]),Banks() as b:
                self.assertEqual(b.ready(),1);b.submit(data)
                self.assertEqual(b.execute(),-1);self.assertEqual(Q.unpack_from(b.u,H)[0],0);self.assertEqual(b.execute(),-1)
        for offset,byte in [(H+8,1),(H+24,15),(H+31,1),(E,0),(E+12,1),(A,1)]:
            with self.subTest(offset=offset),Banks() as b:
                self.assertEqual(b.ready(),1);b.submit(req(source));b.d[offset]=byte
                self.assertEqual(b.execute(),-1);self.assertEqual(Q.unpack_from(b.u,H)[0],0)
    def test_forged_callback_refusals(self):
        src=req('def main(a,s): return b"ok"')
        good=boot.run_frame(src)
        variants=[None,b'',good+b'X',good[:63],good[:8]+struct.pack('<Q',18)+good[16:],good[:32]+struct.pack('<I',0xffffffff)+good[36:]]
        for answer in variants:
            with self.subTest(answer=type(answer)),Banks() as b:
                self.assertEqual(b.ready(),1);b.submit(src)
                self.assertEqual(b.execute(lambda f:answer),-1);self.assertEqual(Q.unpack_from(b.u,H)[0],0)
    def test_ack_fence(self):
        with Banks() as b:
            self.assertEqual(b.ready(),1);b.submit(req('def main(a,s): return "ok"'))
            self.assertEqual(b.execute(),1);self.assertEqual(b.ack(),0)
            Q.pack_into(b.d,A,100);self.assertEqual(b.ack(),-1)
    def test_ready_fences(self):
        with Banks() as b:
            Q.pack_into(b.d,24,2);self.assertEqual(b.ready(),-1)
            self.assertEqual(b.u[:24],b'\0'*24)
        with Banks() as b:
            self.assertEqual(lib.pyumi_bank_ready(c.byref(b.state),addr(b.d),addr(b.d),N),-1)
    def test_legacy_host_frame(self):
        frame=req('def main(a,s):return "legacy"',final=b'')
        self.assertEqual(boot.execute(boot.request(boot.MemoryInput(frame)))[64:],b'legacy')
        with self.assertRaises(boot.BadRequest):boot.run_frame(frame)

if __name__=='__main__':
    print('Actual interpreter:',sys.version,flush=True)
    unittest.main(verbosity=2)
