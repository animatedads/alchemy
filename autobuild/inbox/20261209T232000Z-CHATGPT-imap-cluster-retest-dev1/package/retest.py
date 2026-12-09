"""Host-only fault driver. Architecture Tom Dyer; test implementation ChatGPT.
Unchanged accepted IMAP server classes, disposable fixture, shared local store.
No emulator, quorum, cross-host, production or distributed fencing claim.
"""
import hashlib, os, pathlib, shutil, socket, ssl, subprocess, sys, tempfile, time
P=pathlib.Path
repo=P(os.environ["ALCHEMY_REPO_ROOT"]).resolve()
base=repo/"packages/oorexx_imap_v0.1-dev18"
profile=sys.argv[2]
assert profile in ("crypto086","current")
import json
spec=json.loads((base/"integration.json").read_text())
def replace(s):
    s=s.replace("oorexx_crypto_v0.8.5","oorexx_crypto_v0.8.6")
    if profile=="current":
        s=s.replace("oorexx_smtp_secure_stack_v0.1-dev7.7","oorexx_smtp_secure_stack_v0.1-dev7.9")
        s=s.replace("packages/oorexx_storage_fabric/","packages/oorexx_storage_fabric_v0.1-dev23-precision2/")
        if s.endswith("packages/oorexx_storage_fabric"):
            s=s+"_v0.1-dev23-precision2"
    return s
def expand(s,root):
    return replace(s).replace("${REPO_ROOT}",str(repo)).replace("${PACKAGE_ROOT}",str(root))
def env_for(root):
    env=dict(os.environ)
    for k,v in spec["environment"]["set"].items(): env[k]=expand(v,root)
    entries=[expand(s,root) for s in spec["environment"]["rexx_path"]["entries"]]
    for entry in entries: assert P(entry).is_dir(),entry
    env["REXX_PATH"]=os.pathsep.join(entries)
    return env
def say(*a): print(*a,flush=True)
def replace_once(s,a,b):
    assert s.count(a)==1,("fixture drift",a,s.count(a))
    return s.replace(a,b,1)
def prepare_fixture(root):
    source=(root/"tests/test_rasenfalcon_auth.rex").read_text()
    source=replace_once(source,'  catalog=.StorageCatalogue~new\n','  catalog=.StorageCatalogue~new\n  bootstrap=(value("CLUSTER_BOOTSTRAP",,"ENVIRONMENT")=="1")\n  if \\bootstrap then catalog~load(mailroot||"/catalogue.tsv")\n')
    a=source.index('  call seedMail mailstore,')
    b=source.index('  mapping=.table~new;',a)
    source=source[:a]+'  if bootstrap then do\n'+source[a:b]+'  end\n'+source[b:]
    source=replace_once(source,'metadata=mailroot||"/imap-metadata"; call SysMkDir metadata','metadata=mailroot||"/imap-metadata"; if bootstrap then call SysMkDir metadata')
    a=source.index('    call check mutationFactory~provisionMailbox')
    b=source.index('    providers=.CountingSmtpFactory',a)
    source=source[:a]+'    if bootstrap then do\n'+source[a:b]+'    end\n'+source[b:]
    source=replace_once(source,'  host=.ImapRFImapsListener~new(sockets,"imaps",ctx,auth,dispatch,providers)','  call check dir~addGroupMember("writers","ALICE")~ok,"fixture writer group"\n  call check config~bindRole("A2","ALICE","MAIL_MUTATE","TENANT:ALICE",earlier,.nil,"SERVICE","GB"),"fixture writer binding"\n  host=.ImapRFImapsListener~new(sockets,"imaps",ctx,auth,dispatch,providers,.ClusterBarrier~new)')
    a=source.index('  outcome=host~serveOne(listener)')
    b=source.index('  listener~close',a)
    source=source[:a]+'  outcome=host~serveOne(listener)\n  call check outcome~ok,"cluster fixture session completed"\n'+source[b:]
    source+='''
::class ClusterBarrier
::method commandAccepted
  use strict arg name
  if value("CLUSTER_PHASE",,"ENVIRONMENT")=="BEFORE" then self~pause(name,"ACCEPTED")
::method commandCompleted
  use strict arg name,status
  if value("CLUSTER_PHASE",,"ENVIRONMENT")=="AFTER" then self~pause(name,status)
::method pause private
  use strict arg name,status
  arm=value("CLUSTER_ARM",,"ENVIRONMENT")
  if stream(arm,"c","query exists")=="" then return
  marker=value("CLUSTER_MARK",,"ENVIRONMENT")
  call lineout marker,name status
  call stream marker,"c","close"
  do i=1 to 200
    call SysSleep 0.1
  end
  raise syntax 88.900 array("CLUSTER_TEST_BARRIER_TIMEOUT")
'''
    path=root/"tests/cluster_fixture.rex"; path.write_text(source)
    return path
def run_cluster(root,env,work):
    fixture=prepare_fixture(root)
    cert=work/"cert.pem"; key=work/"key.pem"; store=work/"mail"
    subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","1","-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost","-keyout",str(key),"-out",str(cert)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    ctx=ssl.create_default_context(cafile=str(cert)); ctx.minimum_version=ssl.TLSVersion.TLSv1_2
    workers=[]
    class Worker:
        def __init__(self,name,phase="",bootstrap=False):
            self.name=name; self.arm=work/(name+".arm"); self.mark=work/(name+".mark")
            self.ready=work/(name+".ready"); self.log=work/(name+".log")
            with socket.socket() as s:
                s.bind(("127.0.0.1",0)); port=s.getsockname()[1]
            self.env=dict(env,IMAP_IMAPS_TEST_PORT=str(port),IMAP_TEST_CERT=str(cert),IMAP_TEST_KEY=str(key),IMAP_TEST_READY=str(self.ready),IMAP_TEST_STORE=str(store),IMAP_TEST_WRITABLE="1",CLUSTER_BOOTSTRAP="1" if bootstrap else "0",CLUSTER_PHASE=phase,CLUSTER_ARM=str(self.arm),CLUSTER_MARK=str(self.mark))
            with self.log.open("wb") as out:
                self.proc=subprocess.Popen(["rexx","tests/with_crypto_provider.rex",str(fixture)],cwd=root,env=self.env,stdout=out,stderr=subprocess.STDOUT)
            workers.append(self); self.tls=None; self.f=None; self.seq=0
            deadline=time.monotonic()+15
            while not self.ready.exists():
                assert self.proc.poll() is None,(name,self.log.read_text())
                assert time.monotonic()<deadline,(name,"startup timeout")
                time.sleep(.025)
            self.tls=ctx.wrap_socket(socket.create_connection(("127.0.0.1",port),timeout=8),server_hostname="localhost")
            self.f=self.tls.makefile("rb")
            assert self.f.readline().startswith(b"* OK")
            self.cmd(b"LOGIN uid=alice,dc=example fixture-password")
            say("WORKER",name,"pid",self.proc.pid,"TLS",self.tls.version(),"ready")
        def send(self,line):
            self.seq+=1; tag=("A%d"%self.seq).encode()
            self.tls.sendall(tag+b" "+line+b"\r\n"); return tag
        def cmd(self,line,expected=b"OK"):
            tag=self.send(line); result=[]
            while True:
                data=self.f.readline()
                assert data,(self.name,line,result)
                result.append(data)
                if data.startswith(tag+b" "):
                    status=data.split()[1]
                    assert status in (expected if isinstance(expected,tuple) else (expected,)),(self.name,line,result)
                    return b"".join(result)
        def select(self,box=b"INBOX",count=1):
            r=self.cmd(b"SELECT "+box)
            assert ("%d EXISTS"%count).encode() in r and b"UIDVALIDITY 12345" in r and b"UIDNEXT 2" in r,r
            return r
        def kill_at(self,line,phase):
            self.arm.touch(); self.send(line)
            deadline=time.monotonic()+10
            while not self.mark.exists() or not self.mark.read_text().strip():
                assert self.proc.poll() is None,(self.name,self.log.read_text())
                assert time.monotonic()<deadline,(self.name,"no barrier",self.log.read_text())
                time.sleep(.01)
            mark=self.mark.read_text().strip()
            assert mark.split()[-1]==phase,(self.name,mark)
            # No response may have been emitted while the observer is blocked.
            self.tls.settimeout(.15)
            try:
                received=self.tls.recv(4096)
                raise AssertionError(("response before kill",received))
            except (TimeoutError,socket.timeout): pass
            self.kill()
            say("PASS KILL",self.name,"at",mark,"before client reply")
        def kill(self):
            self.proc.kill(); assert self.proc.wait(timeout=5)==-9
            self.close()
        def close(self):
            if self.f: self.f.close(); self.f=None
            if self.tls: self.tls.close(); self.tls=None
        def finish(self):
            self.cmd(b"LOGOUT"); self.close()
            assert self.proc.wait(timeout=12)==0,self.log.read_text()
            out=self.log.read_text()
            assert "PASS actual native crypto execution without fallback" in out,out
            say("GRACEFUL",self.name,out.split("PROVIDER ")[-1].strip())
    def state(box="INBOX"):
        path=store/"imap-metadata"/(hashlib.sha256(b"alice@example.test").hexdigest()+"-"+box+".state")
        data=path.read_bytes()
        payload,digest=data.rsplit(b"SHA256 ",1)
        assert hashlib.sha256(payload).hexdigest().encode()+b"\n"==digest
        return data
    def objects():
        return {p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in (store/"objects").glob("*.eml")}
    try:
        a=Worker("A","BEFORE",True); a.select()
        initial=objects(); assert len(initial)==3,initial
        b=Worker("B"); b.select()
        assert a.proc.pid!=b.proc.pid
        a.cmd(b"UID STORE 1 +FLAGS (\\Flagged)")
        stale=b.cmd(b"UID STORE 1 +FLAGS (\\Seen)",(b"NO",b"OK"))
        b.select()
        flags=b.cmd(b"UID FETCH 1 FLAGS")
        assert b"\\Flagged" in flags,flags
        say("PASS independent worker stale snapshot denied or merged without losing acknowledged Flagged",stale.splitlines()[-1].decode())
        b.finish()
        before=state()
        a.kill_at(b"UID STORE 1 +FLAGS (\\Deleted)","ACCEPTED")
        assert state()==before
        say("PASS pre-commit worker loss left checkpoint byte-identical")
        c=Worker("C","AFTER"); c.select()
        flags=c.cmd(b"UID FETCH 1 FLAGS")
        assert b"\\Flagged" in flags and b"\\Deleted" not in flags,flags
        assert b"Alice signed body" in c.cmd(b"UID FETCH 1 BODY.PEEK[]")
        c.kill_at(b"UID STORE 1 +FLAGS (\\Deleted)","OK")
        after=state(); assert after!=before and b"\\Deleted" in after
        d=Worker("D","AFTER"); d.select()
        assert b"\\Deleted" in d.cmd(b"UID FETCH 1 FLAGS")
        d.cmd(b"UID STORE 1 +FLAGS (\\Deleted)")
        assert state()==after
        say("PASS ambiguous STORE reconciled; idempotent retry did not increment revision")
        d.kill_at(b"UID EXPUNGE 1","OK")
        exp=state(); assert exp!=after and b"\t1\t" in exp
        e=Worker("E"); e.select(count=0)
        assert b"* SEARCH 1" not in e.cmd(b"UID SEARCH ALL")
        e.cmd(b"UID EXPUNGE 1")
        assert state()==exp
        assert objects()==initial
        say("PASS ambiguous EXPUNGE reconciled; UIDVALIDITY/UIDNEXT unchanged, no duplicate effect, body hashes intact")
        e.select(b"INBOX-UNSIGNED")
        body=e.cmd(b"UID FETCH 1 BODY.PEEK[]")
        assert b"Alice unsigned body" in body and b"Bob confidential" not in body
        e.cmd(b"UID STORE 1 +FLAGS (\\Seen)")
        unsigned=state("INBOX-UNSIGNED")
        e.kill()
        f=Worker("F"); f.select(b"INBOX-UNSIGNED")
        assert b"\\Seen" in f.cmd(b"UID FETCH 1 FLAGS")
        assert state("INBOX-UNSIGNED")==unsigned and objects()==initial
        f.select(count=0); f.finish()
        say("PASS acknowledged mutation survives process loss; same UID generation and recipient isolation")
        say("PASS IMAP LOCAL MULTI-PROCESS RECONNECT AND COMMIT-AMBIGUITY WITNESS")
        say("LIMIT shared host filesystem, manual takeover, synthetic identity and zone, no RTO2 quorum/epoch or cross-host fencing proof")
    finally:
        for w in workers:
            if w.proc.poll() is None: w.proc.kill(); w.proc.wait(timeout=5)
            w.close()
            say("WORKER LOG",w.name,"rc",w.proc.returncode,w.log.read_text()[-5000:])
with tempfile.TemporaryDirectory(prefix="imap-cluster-retest-") as tmp:
    work=P(tmp); root=work/"imap"; shutil.copytree(base,root)
    env=env_for(root)
    say("PROFILE",profile,"source",base,"runtime",subprocess.check_output(["rexx","-v"],stderr=subprocess.STDOUT,text=True).strip())
    if sys.argv[1]=="cluster":
        run_cluster(root,env,work)
    else:
        for test in spec["tests"]:
            say("RUN",test["name"])
            subprocess.run(test["argv"],cwd=root,env=env,check=True,timeout=test["timeout_seconds"])
            say("PASS",test["name"])
        say("PASS all eight accepted IMAP suites",profile)
