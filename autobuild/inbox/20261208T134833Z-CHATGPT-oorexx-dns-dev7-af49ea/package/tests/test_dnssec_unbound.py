"""Independent libunbound validation on loopback; stub + catch-all forward
both explicitly local so no real DNS traffic. No trust anchor or resolver config
from system is used. Test fixture DNSSEC keys are public-only."""
import ctypes as C, socket, subprocess, struct, sys, time, tempfile, base64
from pathlib import Path
root=Path(__file__).resolve().parents[1]
lib=C.CDLL('libunbound.so.8')
class Result(C.Structure):
    _fields_=[('qname',C.c_char_p),('qtype',C.c_int),('qclass',C.c_int),
              ('data',C.c_void_p),('len',C.c_void_p),('canonname',C.c_char_p),
              ('rcode',C.c_int),('answer_packet',C.c_void_p),('answer_len',C.c_int),
              ('havedata',C.c_int),('nxdomain',C.c_int),('secure',C.c_int),
              ('bogus',C.c_int),('why_bogus',C.c_char_p)]
P=C.c_void_p;S=C.c_char_p;I=C.c_int
for fun,args,ret in [('ub_ctx_create',[],P),('ub_ctx_delete',[P],None),
   ('ub_ctx_set_option',[P,S,S],I),('ub_ctx_set_stub',[P,S,S,I],I),
   ('ub_ctx_set_fwd',[P,S],I),('ub_ctx_zone_add',[P,S,S],I),('ub_ctx_add_ta',[P,S],I),
   ('ub_resolve',[P,S,I,I,C.POINTER(C.POINTER(Result))],I),
   ('ub_resolve_free',[C.POINTER(Result)],None),('ub_strerror',[I],S),
   ('ub_version',[],S)]:
    f=getattr(lib,fun);f.argtypes=args;f.restype=ret
def ck(rc):
    if rc:raise RuntimeError(lib.ub_strerror(rc))
def wire(n):return b''.join(bytes([len(x)])+x.encode() for x in n.rstrip('.').split('.'))+b'\0'
def direct(host,port,qtype,name,do=False,family=socket.AF_INET,tcp=False,limit=1232):
    q=struct.pack('!6H',0xbeef,0x0100,1,0,0,int(do))+wire(name)+struct.pack('!HH',qtype,1)
    if do:q+=struct.pack('!BHHIH',0,41,limit,0x8000,0)
    with socket.socket(family,socket.SOCK_STREAM if tcp else socket.SOCK_DGRAM) as s:
        s.settimeout(2);s.connect((host,port))
        if tcp:
            def exact(n):
                r=b''
                while len(r)<n:
                    b=s.recv(n-len(r))
                    if not b:raise EOFError
                    r+=b
                return r
            s.sendall(struct.pack('!H',len(q))+q);return exact(struct.unpack('!H',exact(2))[0])
        s.send(q);return s.recv(65535)
def resolve(host,port,n,t,ta,tcp):
    ctx=lib.ub_ctx_create()
    try:
        for opt,val in [(b'do-not-query-localhost:',b'no'),(b'local-zone:',b'test. nodefault'),
                        (b'qname-minimisation:',b'no'),(b'target-fetch-policy:',b'0 0 0 0 0'),
                        (b'val-override-date:',b'20261207000000'),
                        (b'tcp-upstream:',b'yes' if tcp else b'no')]:
            ck(lib.ub_ctx_set_option(ctx,opt,val))
        addr=f'{host}@{port}'.encode()
        ck(lib.ub_ctx_set_fwd(ctx,addr))
        ck(lib.ub_ctx_set_stub(ctx,b'example.test.',addr,0))
        ck(lib.ub_ctx_add_ta(ctx,ta))
        ck(lib.ub_ctx_zone_add(ctx,b"example.test.",b"transparent"))
        out=C.POINTER(Result)()
        ck(lib.ub_resolve(ctx,n.encode(),t,1,C.byref(out)))
        try:
            r=out.contents
            return (r.rcode,r.havedata,r.nxdomain,r.secure,r.bogus,r.why_bogus)
        finally:lib.ub_resolve_free(out)
    finally:lib.ub_ctx_delete(ctx)
def run(mode,family,host,num,stem):
    ta=stem.with_suffix('.trust').read_text().strip().encode()
    with socket.socket(family) as s:s.bind((host,0));port=s.getsockname()[1]
    ps=[]
    try:
        for proto in ('UDP','TCP'):
            ps.append(subprocess.Popen(['rexx',str(root/'qualification/dnssec_lab.rex'),num,proto,str(port),mode,str(stem)],cwd=root,
                                       stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True))
        deadline=time.monotonic()+10
        while True:
            try:
                assert len(direct(host,port,1,'www.example.test.',True,family))>100
                assert len(direct(host,port,1,'www.example.test.',True,family,tcp=True))>100
                break
            except (OSError,EOFError):
                if any(p.poll() is not None for p in ps) or time.monotonic()>deadline:raise
                time.sleep(.05)
        for tcp in (False,True):
            # Plain fast path, signed path, direct DNSKEY, signed negatives and truncation.
            r=direct(host,port,1,'www.example.test.',False,family,tcp)
            assert struct.unpack('!6H',r[:12])[3]==1
            r=direct(host,port,1,'www.example.test.',True,family,tcp)
            assert struct.unpack('!6H',r[:12])[3]==2
            r=direct(host,port,48,'example.test.',False,family,tcp)
            assert struct.unpack('!6H',r[:12])[3]==1
            r=direct(host,port,16,'big.example.test.',True,family,tcp,512)
            assert bool(struct.unpack('!H',r[2:4])[0]&0x200)==(not tcp)
            cases=[('www.example.test.',1,0,1),('www.example.test.',28,0,1),
                   ('example.test.',15,0,1),('example.test.',16,0,1),
                   ('big.example.test.',16,0,1),('alias.example.test.',5,0,1),
                   ('example.test.',48,0,1),('www.example.test.',15,0,0),
                   ('branch.example.test.',1,0,0),('absent.example.test.',1,3,0),
                   ('sub.absent.branch.example.test.',1,3,0)]
            for name,t,rcode,has in cases:
                got=resolve(host,port,name,t,ta,tcp)
                assert got[:5]==(rcode,has,int(rcode==3),1,0),(mode,num,tcp,name,t,got)
            print('PASS',mode,'TCP' if tcp else 'UDP',num,len(cases),'libunbound SECURE answers and 4 raw wire checks',flush=True)
    finally:
        for p in ps:p.terminate()
        for p in ps:
            try:out=p.communicate(timeout=3)[0]
            except subprocess.TimeoutExpired:p.kill();out=p.communicate()[0]
            if sys.exc_info()[0]:print(out,file=sys.stderr)

print('libunbound',lib.ub_version().decode(),flush=True)
with tempfile.TemporaryDirectory(prefix='dnssec-lab-') as tmp:
    for mode in ('NSEC','NSEC3'):
        stem=root/'fixtures'/('signed-'+mode.lower())
        if '--generated' in sys.argv or '--staged' in sys.argv:
            stem=Path(tmp)/('signed-'+mode.lower())
            subprocess.run(['rexx',str(root/'qualification/sign_lab.rex'),mode,str(stem),'STAGED' if '--staged' in sys.argv else 'DIRECT'],cwd=root,check=True)
            key=bytes.fromhex(stem.with_suffix('.key').read_text().strip())
            stem.with_suffix('.trust').write_text('example.test. 300 IN DNSKEY 257 3 13 '+base64.b64encode(key[4:]).decode()+'\n')
        run(mode,socket.AF_INET,'127.0.0.1','4',stem)
        if '--ipv6' in sys.argv:run(mode,socket.AF_INET6,'::1','6',stem)
