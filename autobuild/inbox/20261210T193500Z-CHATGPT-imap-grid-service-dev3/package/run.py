"""Actual native IMAPS resident service on accepted emulator's process launcher.
Host-only fault driver. Architecture Tom Dyer; test implementation ChatGPT.
Reuse the independently accepted fixture builder, not a second IMAP server.
"""
import os, sys, pathlib, subprocess, tempfile, shutil, ssl, socket, time, hashlib, re
P=pathlib.Path
scripts=P(__file__).resolve().parent
repo=P(os.environ["ALCHEMY_REPO_ROOT"]).resolve()
previous=repo/"packages/imap_cluster_retest_v0.1-dev1/retest.py"
source=previous.read_text()
boundary='with tempfile.TemporaryDirectory(prefix="imap-cluster-retest-") as tmp:'
assert source.count(boundary)==1
# Reuse accepted fixture/manifest functions, without invoking its old launcher.
sys.argv=["retest.py","cluster","current"]
ns={}
exec(compile(source.split(boundary,1)[0],str(previous),"exec"),ns)
say=ns["say"]
with tempfile.TemporaryDirectory(prefix="imap-resident-grid-") as tmp:
    work=P(tmp); root=work/"imap"; shutil.copytree(ns["base"],root)
    ns["prepare_fixture"](root)
    env=ns["env_for"](root)
    packages=repo/"packages"
    grid=packages/"rexxos_grid_emulator_v0.1-dev8"
    extra=[grid/"src",packages/"alchemy_rto_core_v0.1-dev6/src",packages/"oorexx_queue_fabric_v0.9-dev8/src",packages/"newshell_llm_v0.1-dev11/src"]
    assert all(x.is_dir() for x in extra)
    env["REXX_PATH"]=os.pathsep.join(map(str,extra))+os.pathsep+env["REXX_PATH"]
    env.update(IMAP_GRID_WORK=str(work),IMAP_GRID_SCRIPTS=str(scripts),IMAP_GRID_FIXTURE=str(root),GRID_REXX=shutil.which("rexx"))
    cert=work/"cert.pem"; key=work/"key.pem"; store=work/"mail"
    subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","1","-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost","-keyout",str(key),"-out",str(cert)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    ctx=ssl.create_default_context(cafile=str(cert)); ctx.minimum_version=ssl.TLSVersion.TLSv1_2
    ports={}; pids={}; clients=[]; counter=0
    log=work/"controller.log"
    with log.open("wb") as out:
        ctl=subprocess.Popen(["rexx",str(scripts/"controller.rex")],cwd=root,env=env,stdout=out,stderr=subprocess.STDOUT)
    def wait_file(path,limit=25):
        deadline=time.monotonic()+limit
        while not path.exists() or not path.stat().st_size:
            assert ctl.poll() is None,log.read_text()
            assert time.monotonic()<deadline,("timeout",str(path),log.read_text())
            time.sleep(.025)
        return path.read_text().strip()
    def command(line,expected):
        global counter
        counter+=1
        request=work/f"ctl.{counter}.request"; temp=request.with_suffix(".tmp")
        temp.write_text(line+"\n"); temp.replace(request)
        ans=wait_file(work/f"ctl.{counter}.reply")
        assert ans==expected,(line,ans,expected)
        say("GRID CONTROL",ans)
    def start(name,bootstrap=False,barrier=False):
        with socket.socket() as s:
            s.bind(("127.0.0.1",0)); port=s.getsockname()[1]
        ports[name]=port
        cfg=dict(IMAP_IMAPS_TEST_PORT=port,IMAP_TEST_CERT=cert,IMAP_TEST_KEY=key,IMAP_TEST_READY=work/(name+".ready"),IMAP_TEST_STORE=store,IMAP_TEST_WRITABLE=1,CLUSTER_BOOTSTRAP=int(bootstrap),CLUSTER_PHASE="AFTER" if barrier else "",CLUSTER_ARM=work/(name+".arm"),CLUSTER_MARK=work/(name+".mark"))
        (work/(name+".env")).write_text("".join(f"{k}={v}\n" for k,v in cfg.items()))
        command("START "+name,"OK START "+name)
        wait_file(work/(name+".boot"))
        pids[name]=int(wait_file(work/"grid"/(name+".1.log.pid")))
        assert pids[name]>1 and len(set(pids.values()))==len(pids)
        say("MI BOOT",name,"pid",pids[name])
    def assert_closed(name):
        assert not (work/(name+".ready")).exists(),name
        with socket.socket() as s:
            s.settimeout(.5)
            assert s.connect_ex(("127.0.0.1",ports[name]))!=0,("standby accepted connection",name)
        say("PASS unactivated standby has no listener",name)
    def promote(name,epoch):
        command("PROMOTE "+name,f"OK PROMOTE {name} {epoch}")
        wait_file(work/(name+".ready"))
    class Client:
        def __init__(self,name,epoch):
            command("RESOLVE",f"OK RESOLVE {name} {epoch}")
            # Only external client/test resolver owns the loopback endpoint.
            self.name=name; self.tls=ctx.wrap_socket(socket.create_connection(("127.0.0.1",ports[name]),timeout=8),server_hostname="localhost")
            clients.append(self); self.f=self.tls.makefile("rb"); self.seq=0
            assert self.f.readline().startswith(b"* OK")
            self.cmd(b"LOGIN uid=alice,dc=example fixture-password")
        def send(self,line):
            self.seq+=1; tag=("A%d"%self.seq).encode()
            self.tls.sendall(tag+b" "+line+b"\r\n"); return tag
        def cmd(self,line):
            tag=self.send(line); result=[]
            while True:
                data=self.f.readline()
                assert data,(self.name,line,result)
                result.append(data)
                if data.startswith(tag+b" "):
                    assert data.split()[1]==b"OK",(self.name,line,result)
                    return b"".join(result)
        def select(self,box=b"INBOX",count=1):
            r=self.cmd(b"SELECT "+box)
            assert ("%d EXISTS"%count).encode() in r and b"UIDVALIDITY 12345" in r and b"UIDNEXT 2" in r,r
        def close(self):
            self.f.close(); self.tls.close()
        def kill_after(self,line,site=False):
            (work/(self.name+".arm")).touch()
            self.send(line)
            mark=wait_file(work/(self.name+".mark"),10)
            assert mark.split()[-1]=="OK",mark
            self.tls.settimeout(.15)
            try:
                raise AssertionError(("reply before kill",self.tls.recv(4096)))
            except (TimeoutError,socket.timeout): pass
            verb="SITELOSS" if site else "KILL"
            command(verb+" "+self.name,"OK "+verb+" "+self.name)
            deadline=time.monotonic()+6
            while True:
                stat=P(f"/proc/{pids[self.name]}/stat")
                if not stat.exists(): break
                try:
                    if stat.read_text().rsplit(")",1)[1].split()[0]=="Z": break
                except FileNotFoundError: break
                assert time.monotonic()<deadline,"MI process still alive"
                time.sleep(.025)
            self.close()
            say("PASS actual Grid "+verb+" after durable command before reply",self.name,mark)
    def state():
        p=store/"imap-metadata"/(hashlib.sha256(b"alice@example.test").hexdigest()+"-INBOX.state")
        raw=p.read_bytes(); payload,digest=raw.rsplit(b"SHA256 ",1)
        assert hashlib.sha256(payload).hexdigest().encode()+b"\n"==digest
        return raw
    def bodies():
        return {p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in (store/"objects").glob("*.eml")}
    try:
        wait_file(work/"controller.ready")
        start("MI-LON",True,True)
        start("MI-EDI",False,True)
        start("MI-MAN",False,False)
        command("START MI-US","REFUSED ZONE MI-US")
        for name in ports: assert_closed(name)
        promote("MI-LON",1)
        before=bodies(); assert len(before)==3
        command("SAMEEPOCH MI-EDI","OK SAMEEPOCH REFUSED MI-EDI")
        assert_closed("MI-EDI"); assert_closed("MI-MAN")
        a=Client("MI-LON",1); a.select(); a.cmd(b"UID STORE 1 +FLAGS (\\Flagged)")
        a.kill_after(b"UID STORE 1 +FLAGS (\\Deleted)",site=True)
        stored=state(); assert b"\\Deleted" in stored and b"\\Flagged" in stored
        promote("MI-EDI",2)
        b=Client("MI-EDI",2); b.select()
        flags=b.cmd(b"UID FETCH 1 FLAGS")
        assert b"\\Deleted" in flags and b"\\Flagged" in flags
        b.cmd(b"UID STORE 1 +FLAGS (\\Deleted)")
        assert state()==stored
        say("PASS committed STORE recovered; retry unchanged")
        b.kill_after(b"UID EXPUNGE 1")
        exp=state(); assert exp!=stored and b"\t1\t" in exp
        promote("MI-MAN",3)
        c=Client("MI-MAN",3); c.select(count=0)
        assert b"* SEARCH 1" not in c.cmd(b"UID SEARCH ALL")
        c.cmd(b"UID EXPUNGE 1")
        assert state()==exp and bodies()==before
        c.select(b"INBOX-UNSIGNED")
        body=c.cmd(b"UID FETCH 1 BODY.PEEK[]")
        assert b"Alice unsigned body" in body and b"Bob confidential" not in body
        c.cmd(b"LOGOUT"); c.close()
        logfile=work/"grid/MI-MAN.1.log"
        deadline=time.monotonic()+12
        while "PASS actual native crypto execution without fallback" not in logfile.read_text():
            assert time.monotonic()<deadline,logfile.read_text()
            time.sleep(.05)
        say("PASS three distinct emulated MI processes, real IMAPS, STORE/EXPUNGE ambiguity, UIDs and RFC822 body hashes preserved")
        command("STOP","OK STOP")
        assert ctl.wait(timeout=15)==0,log.read_text()
        say("PASS resident IMAPS emulator service witness")
        say("LIMIT host-confirmed compute/MU site loss with surviving external shared fixture store; test-controlled promotion, not replicated storage destruction or quorum; external loopback TLS, not XTP")
    finally:
        for c in clients:
            try: c.close()
            except Exception: pass
        if ctl.poll() is None:
            try: command("STOP","OK STOP"); ctl.wait(timeout=10)
            except Exception:
                ctl.kill(); ctl.wait(timeout=5)
        print(log.read_text(),flush=True)
        for name in ports:
            path=work/"grid"/(name+".1.log")
            if path.exists(): say("MI LOG",name,path.read_text()[-10000:])
        if (work/"grid.events").exists(): say("GRID EVENTS",(work/"grid.events").read_text()[-15000:])
