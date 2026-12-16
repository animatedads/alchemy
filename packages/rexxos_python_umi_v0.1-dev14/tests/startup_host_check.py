"""Cold-start genuine CPython via native-lifecycle source + bank bridge.
Linux executable is a host qualification fixture, not a µMI or parent."""
import concurrent.futures as cf
import hashlib
import pathlib
import re
import struct
import subprocess
import sys
import sysconfig
import tempfile
import unittest

EXE=pathlib.Path(sys.argv.pop(1)).resolve()
SOURCE_STATIC=(sys.argv[1]=='--source-static')
if SOURCE_STATIC: sys.argv.pop(1)
SHARED=pathlib.Path(sys.argv.pop(1)).resolve() # archive in source-static mode
REDUCED=SOURCE_STATIC and '--reduced' in sys.argv
if REDUCED: sys.argv.remove('--reduced')
assert sys.version_info[:3]==(3,13,5),sys.version
assert all(not sysconfig.get_config_var(k) for k in ('Py_DEBUG','Py_GIL_DISABLED','Py_STATS'))
assert sysconfig.get_config_vars('SIZEOF_VOID_P','SIZEOF_WCHAR_T','SIZEOF_LONG','SIZEOF_SIZE_T')==[8,4,8,8]
# The system python executable may be statically linked; verify any loaded
# shared library matches, and pin the fixture's actual shared-library bytes.
ldd=subprocess.run(['ldd',str(EXE)],check=True,capture_output=True,text=True).stdout
if SOURCE_STATIC:
    assert not re.search(r'libpython',ldd),ldd
    assert SHARED.name=='libpython3.13.a' and SHARED.open('rb').read(8)==b'!<arch>\n'
    print('Source static archive SHA256',hashlib.file_digest(SHARED.open('rb'),'sha256').hexdigest(),flush=True)
    symbols=subprocess.run(['nm','--defined-only',str(EXE)],check=True,capture_output=True,text=True).stdout
    assert all(re.search(r' [Tt] '+name+r'$',symbols,re.M) for name in ('Py_InitializeFromConfig','Py_CompileStringExFlags','PyInit_pyexpat','PyInit__elementtree'))
else:
    loaded=[pathlib.Path(x.rsplit(None,1)[-1]) for x in pathlib.Path('/proc/self/maps').read_text().splitlines() if 'libpython3.13.so' in x]
    assert not loaded or all(x.samefile(SHARED) for x in loaded)
    linked=re.search(r'libpython3\.13\.so[^ ]* => (\S+)',ldd)
    assert linked and pathlib.Path(linked.group(1)).samefile(SHARED),ldd
    assert hashlib.file_digest(SHARED.open('rb'),'sha256').hexdigest()=='362412239e5c87cbcd67c720f368ebf414632bfad3e0f30d1e3e95db9cc60b55'
    assert hashlib.file_digest(open(sys.executable,'rb'),'sha256').hexdigest()=='889c603f0d17cb54060951bcf4c4f9b8c9ebd9e52b392c70209bbb9755d797d9'
REQ=struct.Struct('<8sQQqIIII')
DESC=struct.Struct('<IIII')
RESP=struct.Struct('<8sQQiiIIIIQQ')
def frame(src,arg=b'',slots=(),gen=41,inv=71,final=b'\xa5'):
    s=src.encode()
    return REQ.pack(b'UMIIN001',gen,inv,1234,len(s),len(arg),len(slots),0)+s+arg+b''.join(DESC.pack(k,len(n),cap,len(b))+n+b for k,n,cap,b in slots)+final

def run(src,arg=b'',slots=(),gen=41,inv=71,final=b'\xa5',refuse=False):
    with tempfile.TemporaryDirectory(prefix='pyumi-startup-') as td:
        a=pathlib.Path(td)/'request';b=pathlib.Path(td)/'response'
        a.write_bytes(frame(src,arg,slots,gen,inv,final))
        p=subprocess.run([EXE,a,b],capture_output=True,timeout=12)
        if refuse:
            assert p.returncode==6 and not b.exists() and b'REFUSAL STOP PASS' in p.stderr,(p.returncode,p.stderr)
            return None
        assert p.returncode==0 and p.stdout==b'',(p.returncode,p.stderr,p.stdout)
        stats=re.search(rb'capacity=(\d+) peak=(\d+) live=(\d+) failures=(\d+) phase=(\d+) valid=(\d+)',p.stderr)
        assert stats,p.stderr
        cap,peak,live,failures,phase,valid=map(int,stats.groups())
        assert cap==16<<20 and 0<peak<=cap and 0<=live<=peak and phase==3 and valid==1,stats.groups()
        raw=b.read_bytes()
    magic,g,i,status,rc,n,count,out,err,d1,d2=RESP.unpack_from(raw)
    assert (magic,g,i,rc)==(b'UMIOUT01',gen,inv,0)
    assert status in (0,1)
    at=64; parts=[]
    for length in (n,out,err):
        parts.append(raw[at:at+length]);at+=length
    expected=[(idx,sl[2]) for idx,sl in enumerate(slots) if sl[0]==3] if status==0 else []
    assert count==len(expected)
    exports=[]
    for idx,cap in expected:
        got,present,size,res=DESC.unpack_from(raw,at);at+=16
        assert got==idx and present in (0,1) and not res and size<=cap and (present or not size)
        exports.append((idx,present,raw[at:at+size]));at+=size
    assert at==len(raw)
    print(f'cold generation={gen} inv={inv} status={status} peak={peak} live={live} alloc_fail={failures}',flush=True)
    return status,*parts,d1,d2,exports,peak,failures

class Check(unittest.TestCase):
    def test_frozen_identity(self):
        r=run("""import sys,json,struct,re,traceback,encodings,xml.etree.ElementTree as ET, pyexpat,_elementtree
def main(a,s):
 assert sys.path==[]
 assert sys.flags.isolated==1 and sys.flags.no_site==1 and sys.dont_write_bytecode
 assert all(m.__spec__.origin=='frozen' for m in (json,struct,re,traceback,encodings,ET))
 assert pyexpat.__spec__.origin=='built-in' and _elementtree.__spec__.origin=='built-in'
 return json.dumps([sys.version_info[:3],ET.fromstring(a).tag])""",b'<root/>')
        self.assertEqual((r[0],r[1]),(0,b'[[3, 13, 5], "root"]'),r[3])
    @unittest.skipUnless(REDUCED,'reduced source profile only')
    def test_native_profile_claims(self):
        r=run("""import sys, _imp, posix
def main(a,s):
 assert _imp.extension_suffixes()==[]
 assert not hasattr(sys,'getdlopenflags')
 assert not any(hasattr(posix,n) for n in ('fork','execv','posix_spawn','system','waitpid'))
 assert not set(('_socket','_ctypes','pwd','_posixsubprocess','zlib','_ssl','_hashlib'))&set(sys.builtin_module_names)
 for n in ('_socket','_ctypes','pwd'):
  try: __import__(n)
  except ImportError: pass
  else: raise AssertionError(n)
 return b'reduced'""")
        self.assertEqual((r[0],r[1]),(0,b'reduced'),r[3])
    def test_xml_slots_and_utf16(self):
        blob='<?xml version="1.0" encoding="utf-16"?><a xmlns="urn:test"><b>£ café</b></a>'.encode('utf-16')
        slots=[(1,b'xml',len(blob),blob),(2,b'work',128,b''),(3,b'out',128,b''),(3,b'absent',8,b''),(3,b'empty',16,b'')]
        r=run("""import xml.etree.ElementTree as ET,json
def main(a,s):
 n=ET.fromstring(s.read('xml')).find('{urn:test}b')
 s.write('work',n.text.encode())
 s.write('out',s.read('work')+a)
 s.write('empty',b'')
 print('XML')
 return json.dumps([n.tag,n.text],ensure_ascii=False)""",b'!',slots)
        self.assertEqual(r[0],0,r[3])
        self.assertEqual(r[1],'["{urn:test}b", "£ café"]'.encode())
        self.assertEqual(r[2],b'XML\n')
        self.assertEqual(r[6],[(2,1,'£ café!'.encode()),(3,0,b''),(4,1,b'')])
    def test_exception_rollback(self):
        r=run("def main(a,s):\n s.write('out',b'pending')\n raise ValueError('test')",slots=[(3,b'out',8,b'')])
        self.assertEqual((r[0],r[1],r[6]),(1,b'',[]))
        self.assertIn(b'ValueError: test',r[3])
    def test_arena_exhaustion(self):
        r=run("def main(a,s):\n try: b'x'*(64*1024*1024)\n except MemoryError: return 'bounded'\n raise AssertionError('arena escaped')")
        self.assertEqual((r[0],r[1]),(0,b'bounded'),r[3])
        self.assertGreater(r[8],0)
    def test_limited_log(self):
        r=run("import sys\ndef main(a,s):\n print('z'*70000,end='')\n print('error',file=sys.stderr)\n return b'OK'")
        self.assertEqual((r[0],r[1],len(r[2]),r[3],r[4]),(0,b'OK',65536,b'error\n',4464))
    def test_refusal(self):
        run("def main(a,s): return b'no'",final=b'',refuse=True)
        run("def main(a,s): return b'no'",slots=[(4,b'library',1,b'')],refuse=True)
    def test_cold_two_waves(self):
        def job(i):
            src="""class Counter:
 def __init__(self,n):self.n=n
 def value(self):return sum(range(1,self.n+1))
def main(a,s):
 assert s.read('out')==b''
 s.write('out',a)
 return str(Counter(int(a)).value())"""
            a=str(i+3).encode()
            r=run(src,a,[(3,b'out',16,b'')],100+i,200+i)
            return r[0]==0 and r[1]==str((i+3)*(i+4)//2).encode() and r[6]==[(0,1,a)]
        with cf.ThreadPoolExecutor(max_workers=4) as pool:
            for base in (0,4):self.assertEqual(list(pool.map(job,range(base,base+4))),[True]*4)
if __name__=='__main__':
    print('Source-built static host profile' if SOURCE_STATIC else 'Exact host profile',sys.version,SHARED,flush=True)
    unittest.main(verbosity=2)
