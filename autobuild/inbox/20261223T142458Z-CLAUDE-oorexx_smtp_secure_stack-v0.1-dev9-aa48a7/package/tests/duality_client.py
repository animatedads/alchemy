# duality_client.py PORT HOST cases|hostile -- used by duality_smoke.sh.  SEC = folder of the scratch keys.
# Coding: Claude (Opus 5.6), 23 Dec 2026.
import smtplib,subprocess,sys,tempfile,os,socket,ssl,struct,time,threading
port,host,what=int(sys.argv[1]),sys.argv[2],sys.argv[3]; S=os.environ['SEC']; TO=float(os.environ.get('SMTP_TEST_TIMEOUT','30'))
def sign(who,frm,subj,extra='',opaque=False,body='Content-Type: text/plain\r\n\r\nhello from %s\r\n'):
    with tempfile.NamedTemporaryFile(delete=False) as f: f.write((body%who).encode())
    a=['openssl','cms','-sign','-in',f.name,'-signer',f'{S}/{who}.pem','-inkey',f'{S}/{who}.key','-md','sha256']+(['-nodetach'] if opaque else [])
    o=subprocess.run(a,capture_output=True); os.unlink(f.name)
    b=o.stdout.replace(b'\r\n',b'\n').replace(b'\n',b'\r\n')
    return (extra+(f'From: {frm}\r\n' if frm else '')+f'To: tom@rasenfalcon.com\r\nSubject: {subj}\r\n').encode()+b
def plain(frm,subj,extra=''): return f'{extra}From: {frm}\r\nTo: tom@rasenfalcon.com\r\nSubject: {subj}\r\n\r\nhello\r\n'.encode()
TOM='tom@rasenfalcon.com'; ALICE='alice@rasenfalcon.com'
def send(m,to=TOM,frm='bounce@example.net',tls=False,t=TO):
    try:
        s=smtplib.SMTP(host,port,timeout=t); s.ehlo('client.example.net')
        if tls: s._host='mail.rasenfalcon.com'; s.starttls(context=CTX)
        s.sendmail(frm,[to],m); s.quit(); return '250'
    except smtplib.SMTPRecipientsRefused as e: return '%d %s'%(list(e.recipients.values())[0][0],list(e.recipients.values())[0][1].decode())
    except smtplib.SMTPResponseException as e: return '%d %s'%(e.smtp_code,e.smtp_error.decode())
    except Exception as e: return type(e).__name__+' '+str(e)
def raw(lines):
    s=socket.create_connection((host,port),TO); f=s.makefile('rb'); f.readline(); r=''
    for l in lines:
        s.sendall(l)
        while True:
            r=f.readline().decode()
            if r[3:4]!='-': break
        if r[0] in '45': break
    s.close(); return r.strip()
CTX=ssl.create_default_context(cafile=f'{S}/ca.pem')
if what=='cases':
    good=sign('alice','Alice <alice@rasenfalcon.com>','C01')
    C=[('C01',good,TOM),('C02',plain('x@example.net','C02'),TOM),('C03',plain('Tom <tom@rasenfalcon.com>','C03'),TOM),
    ('C04',sign('alice','Tom <tom@rasenfalcon.com>','C04'),TOM),('C05',good.replace(b'hello from',b'HELLO from').replace(b'C01',b'C05'),TOM),
    ('C06',sign('alice',ALICE,'C06',extra='From: tom@rasenfalcon.com\r\n'),TOM),('C07',sign('alice',TOM+', '+ALICE,'C07'),TOM),
    ('C08',plain('x@example.net','C08',extra='X-Signature: application/pkcs7-signature verified INBOX\r\n'),TOM),
    ('C09',sign('alice',ALICE,'C09'),'TOM@RasenFalcon.com'),('C10',plain('x@example.net','C10'),'nobody@rasenfalcon.com'),('C11',plain('x@example.net','C11'),'someone@example.org'),
    ('C12',sign('alice',ALICE,'C12',opaque=True),TOM),('C13',sign('mallory',ALICE,'C13'),TOM),('C14',sign('tlsalice',ALICE,'C14'),TOM),
    ('C15',sign('alice','"Liddell, Alice" <alice@rasenfalcon.com>','C15'),TOM),('C16',sign('alice',ALICE,'C16'),'postmaster@rasenfalcon.com'),
    ('C17',plain(TOM,'C17',extra='Authentication-Results: mail.rasenfalcon.com; dkim=pass; spf=pass; dmarc=pass\r\nDKIM-Signature: v=1; d=rasenfalcon.com; b=AAAA\r\n'),TOM),
    ('C21',sign('alice','','C21'),TOM),('C22',plain('"tom@rasenfalcon.com" <alice@example.net>','C22'),TOM)]
    for n,m,to in C: print(n,send(m,to),flush=True)
    h=[b'EHLO x\r\n',b'MAIL FROM:<a@example.net>\r\n']
    print('C18',raw(h+[b'RCPT TO:<tom@rasenfalcon.com>\r\n',b'DATA\r\n',b'From: a@example.net\r\nSubject: C18\n\r\nx\r\n.\r\n']))
    print('C19',raw(h+[b'RCPT TO:<tom@rasenfalcon.com,a@example.org>\r\n']))
    # " ." and ". " are text, not the end of the mail: what follows them must not become a second mail
    print('C23',raw(h+[b'RCPT TO:<tom@rasenfalcon.com>\r\n',b'DATA\r\n',b'From: a@example.net\r\nSubject: C23\r\n\r\nx\r\n .\r\n. \r\n.\t\r\nMAIL FROM:<b@example.net>\r\nRCPT TO:<tom@rasenfalcon.com>\r\nDATA\r\nSubject: C24\r\n\r\nsmuggled\r\n.\r\n']))
    try:
        s=smtplib.SMTP(host,port,timeout=TO); s.ehlo('x'); s._host='mail.rasenfalcon.com'; s.starttls(context=CTX)
        s.sendmail('b@example.net',[TOM],good.replace(b'hello from',b'HELLO from').replace(b'C01',b'C25')); s.sendmail('b@example.net',[TOM],good.replace(b'C01',b'C26')); s.quit()
    except Exception as e: print('C26',e)
    print('C20',send(plain('mailer-daemon@example.net','C20'),TOM,''))
else:
    T0=float(os.environ.get('SMTP_TEST_T0','5')); m=lambda k: plain('x@example.net',k)
    def ok(k,t,r): print(('PASS ' if r=='250' else 'FAIL ')+k+': '+r+' in %.1f s'%(time.time()-t),flush=True)
    L=[socket.create_connection((host,port)) for i in range(10)]; time.sleep(.5)
    t=time.time(); ok('mail while 10 clients say nothing',t,send(m('H01'),tls=True,t=T0)); [s.close() for s in L]; L=[]
    for i in range(5):
        s=socket.create_connection((host,port),5); s.recv(200); s.sendall(b'STARTTLS\r\n'); s.recv(200); L.append(s)
    t=time.time(); ok('mail while 5 clients stop half way through TLS',t,send(m('H02'),tls=True,t=T0)); [s.close() for s in L]
    n=0
    for i in range(20):
        s=socket.create_connection((host,port),5); s.recv(200); s.sendall(b'STARTTLS\r\n'); s.recv(200)
        w=CTX.wrap_socket(s,server_hostname='mail.rasenfalcon.com'); w.send(b'EHLO x\r\n'*50); w.setsockopt(socket.SOL_SOCKET,socket.SO_LINGER,struct.pack('ii',1,0)); w.close(); n+=1
    t=time.time(); ok('mail after %d TLS clients reset'%n,t,send(m('H03'),tls=True,t=T0))
    R=[]; t=time.time(); W=[threading.Thread(target=lambda:R.append(send(m('H04'),tls=True))) for i in range(24)]; [x.start() for x in W]; [x.join() for x in W]
    print(('PASS' if R.count('250')==24 else 'FAIL')+' 24 mails at once: %d accepted in %.1f s %s'%(R.count('250'),time.time()-t,set(R)-{'250'}))
    r=raw([b'RCPT TO:<tom@rasenfalcon.com>\r\n']); print(('PASS' if r[:3]=='503' else 'FAIL')+' RCPT before MAIL: '+r)
