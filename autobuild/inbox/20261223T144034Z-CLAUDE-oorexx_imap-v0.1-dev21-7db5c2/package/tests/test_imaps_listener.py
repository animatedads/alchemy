"""Loopback-only native TLS integration; the server is ooRexx."""
import os, pathlib, socket, ssl, subprocess, tempfile, time
root=pathlib.Path(__file__).resolve().parent.parent
bridge=pathlib.Path(os.environ["IMAP_TLS_BRIDGE"])
assert (bridge/"openssl_tls.bridge.json").is_file()
with tempfile.TemporaryDirectory(prefix="imap-tls-") as tmp:
    p=pathlib.Path(tmp); cert=p/"cert.pem"; key=p/"key.pem"; ready=p/"ready"
    subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","1","-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost","-keyout",str(key),"-out",str(cert)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    with socket.socket() as s:
        s.bind(("127.0.0.1",0)); port=s.getsockname()[1]
    env=dict(os.environ,IMAP_IMAPS_TEST_PORT=str(port),IMAP_TEST_CERT=str(cert),IMAP_TEST_KEY=str(key),IMAP_TEST_READY=str(ready),IMAP_TEST_STORE=str(p/"mail"))
    proc=subprocess.Popen(["rexx","tests/with_crypto_provider.rex","tests/test_rasenfalcon_auth.rex"],cwd=root,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
    try:
        for _ in range(200):
            if ready.exists(): break
            if proc.poll() is not None: raise RuntimeError("server startup failed")
            time.sleep(.05)
        else: raise RuntimeError("listener did not start")
        with socket.create_connection(("127.0.0.1",port),timeout=6) as raw:
            raw.sendall(b"A1 LOGIN alice wrong\r\n")
            try: data=raw.recv(4096)
            except (ConnectionResetError, BrokenPipeError): data=b""
            assert b"* OK" not in data and b"A1 " not in data, data
        print("PASS plaintext connection receives no IMAP greeting or response",flush=True)
        writable=os.environ.get("IMAP_TEST_WRITABLE")=="1"
        for i,version in enumerate((ssl.TLSVersion.TLSv1_2,ssl.TLSVersion.TLSv1_3)):
            context=ssl.create_default_context(cafile=str(cert)); context.minimum_version=version; context.maximum_version=version
            with socket.create_connection(("127.0.0.1",port),timeout=6) as raw:
                with context.wrap_socket(raw,server_hostname="localhost") as tls:
                    assert tls.version()==("TLSv1.2" if version==ssl.TLSVersion.TLSv1_2 else "TLSv1.3")
                    with tls.makefile("rb") as f:
                        assert f.readline().startswith(b"* OK")
                        def cmd(tag,line,status):
                            tls.sendall(tag+b" "+line+b"\r\n")
                            result=[]
                            while True:
                                response=f.readline()
                                assert response, result
                                result.append(response)
                                if response.startswith(tag+b" "):
                                    assert response.startswith(tag+b" "+status+b" "),result
                                    return b"".join(result)
                        cmd(b"A1",b"LOGIN uid=alice,dc=example wrong",b"NO")
                        cmd(b"A2",b"LOGIN uid=alice,dc=example fixture-password",b"OK")
                        caps=cmd(b"A3",b"CAPABILITY",b"OK")
                        assert b" IDLE" in caps and b"IMAP4rev1" in caps
                        selected=cmd(b"A4",b"SELECT INBOX",b"OK")
                        assert b"1 EXISTS" in selected and b"UIDVALIDITY 12345" in selected and (b"READ-WRITE" if writable else b"READ-ONLY") in selected, selected
                        body=cmd(b"A41",b"UID FETCH 1 (UID RFC822.SIZE BODY.PEEK[])",b"OK")
                        assert b"Alice signed body" in body and b"Bob confidential" not in body,body
                        size=cmd(b"A42",b"FETCH 1 RFC822.SIZE",b"OK")
                        assert b"RFC822.SIZE" in size and b"Alice signed body" not in size,size
                        search=cmd(b"A43",b"UID SEARCH ALL",b"OK")
                        assert b"* SEARCH 1" in search,search
                        selected=cmd(b"A44",b"SELECT INBOX-UNSIGNED",b"OK")
                        assert b"1 EXISTS" in selected,selected
                        body=cmd(b"A45",b"FETCH 1 BODY.PEEK[]",b"OK")
                        assert b"Alice unsigned body" in body and b"Alice signed body" not in body,body
                        cmd(b"A46",b"NOOP",b"OK")
                        if writable:
                            cmd(b"W1",b"SELECT INBOX",b"OK")
                            if i==0:
                                cmd(b"W2",b"UID STORE 1 +FLAGS (\\Deleted)",b"NO")
                                cmd(b"W3",b"UID FETCH 1 BODY[]",b"NO")
                                flags=cmd(b"W4",b"UID FETCH 1 FLAGS",b"OK")
                                assert b"\\Deleted" not in flags and b"\\Seen" not in flags,flags
                            else:
                                bad=cmd(b"W2",b"UID FETCH 1 (BODY[] BADITEM)",b"BAD")
                                flags=cmd(b"W3",b"UID FETCH 1 FLAGS",b"OK")
                                assert b"\\Seen" not in flags,flags
                                body=cmd(b"W4",b"UID FETCH 1 BODY[]",b"OK")
                                assert b"Alice signed body" in body and b"\\Seen" in body,body
                                cmd(b"W5",b"UID STORE 1 +FLAGS (\\Deleted)",b"OK")
                                exp=cmd(b"W6",b"UID EXPUNGE 1",b"OK")
                                assert b"1 EXPUNGE" in exp,exp
                                search=cmd(b"W7",b"UID SEARCH ALL",b"OK")
                                assert b"* SEARCH 1" not in search,search
                                cmd(b"W8",b"EXAMINE INBOX-UNSIGNED",b"OK")
                                cmd(b"W9",b"UID STORE 1 +FLAGS (\\Deleted)",b"NO")
                        cmd(b"A5",b"SELECT OTHER",b"NO")
                        cmd(b"A6",b"CREATE Folder",b"NO")
                        cmd(b"A7",b"LOGOUT",b"OK")
            print("PASS",version.name,"certificate verified; RF login, zoning, SMTP shared bytes, UID/SEARCH and role gates",flush=True)
        output,_=proc.communicate(timeout=15)
        print(output,end="")
        assert proc.returncode==0,proc.returncode
    finally:
        if proc.poll() is None:
            proc.kill(); print(proc.communicate()[0],end="")
