# submission_client.py PORT HOST doors|send|again|gone|crowd -- our own people, for submission_smoke.sh.  SEC = scratch keys, PWTOM.
# Coding: Claude (Opus 5.6), 23 Dec 2026.
import base64,os,smtplib,socket,ssl,subprocess,sys,tempfile,threading,time
port,host,what=int(sys.argv[1]),sys.argv[2],sys.argv[3]; S=os.environ['SEC']; T0=float(os.environ.get('SMTP_TEST_T0','20')); rc=0
TOM='tom@rasenfalcon.com'; CM='cornerman@rasenfalcon.com'; NAME=os.environ.get('SMTP_TEST_NAME','mail.rasenfalcon.com')
def check(ok,t):
    global rc; print(('PASS ' if ok else 'FAIL ')+t,flush=True); rc|=not ok
def ctx(cert=None):
    c=ssl.create_default_context(cafile=f'{S}/ca.pem')
    if cert: c.load_cert_chain(f'{S}/{cert}.pem',f'{S}/{cert}.key')
    return c
def mail(who,frm,to,subj,body='hello',head='Date: Wed, 23 Dec 2026 12:00:00 +0000\r\n',sign=True):
    b=f'Content-Type: text/plain\r\n\r\n{body}\r\n'.encode()
    if sign:
        with tempfile.NamedTemporaryFile(delete=False) as f: f.write(b)
        b=subprocess.run(['openssl','cms','-sign','-in',f.name,'-signer',f'{S}/{who}.pem','-inkey',f'{S}/{who}.key','-md','sha256'],capture_output=True).stdout.replace(b'\r\n',b'\n').replace(b'\n',b'\r\n'); os.unlink(f.name)
    return (f'From: {frm}\r\nTo: {", ".join(to)}\r\nSubject: {subj}\r\n{head}Message-ID: <{subj}@client>\r\n').encode()+b
def con(cert=None,tls=True):
    s=smtplib.SMTP(host,port,timeout=T0+40); s.ehlo('client')
    if tls: s._host=NAME; s.starttls(context=ctx(cert)); s.ehlo('client')
    return s
def ext(cert='cornerman',ident=''):
    s=con(cert); r=s.docmd('AUTH','EXTERNAL '+(base64.b64encode(ident.encode()).decode() or '=')); return s,r
def pw(user=TOM,p=None): s=con(); s.login(user,p or os.environ['PWTOM']); return s
def send(s,frm,to,m):
    try: r=s.sendmail(frm,to,m); return 250,str(r)
    except smtplib.SMTPRecipientsRefused as e: x=list(e.recipients.values())[0]; return x[0],x[1].decode()
    except smtplib.SMTPResponseException as e: return e.smtp_code,(e.smtp_error if isinstance(e.smtp_error,str) else e.smtp_error.decode())
def refused(f):
    try: f(); return 'let in'
    except smtplib.SMTPResponseException as e: return str(e.smtp_code)
    except (ssl.SSLError,OSError,smtplib.SMTPServerDisconnected) as e: return type(e).__name__
if what=='doors':
    s=con(tls=False); check('auth' not in s.esmtp_features and 'starttls' in s.esmtp_features,'without TLS no way to log in is offered')
    check(s.docmd('AUTH','PLAIN AAA=')[0]==530 and s.docmd('MAIL','FROM:<%s>'%TOM)[0]==530,'without TLS nothing but STARTTLS'); s.close()
    s=con(); check('EXTERNAL' not in s.esmtp_features['auth'],'no certificate shown: no EXTERNAL'); check(s.docmd('MAIL','FROM:<%s>'%TOM)[0]==530,'not logged in: no MAIL')
    check(s.docmd('AUTH','EXTERNAL =')[0]==504,'EXTERNAL without a certificate is refused'); s.close()
    check(refused(lambda:pw(p='wrong'))=='535','wrong password'); check(refused(lambda:pw('nobody@rasenfalcon.com'))=='535','unknown name'); check(refused(lambda:pw('reader@rasenfalcon.com'))=='535','right password, but not in the senders file')
    s,r=ext(); check(r[0]==235,'cornerman logs in with a certificate'); check(s.docmd('MAIL','FROM:<%s>'%TOM)[0]==553,'and cannot be tom'); s.close()
    s,r=ext(ident=TOM); check(r[0]==535,'a certificate for cornerman does not log in tom'); s.close()
    check(refused(lambda:ext('mallory'))!='let in' ,'a certificate of another CA: '+refused(lambda:ext('mallory')))
    check(refused(lambda:ext('smimeonly'))!='let in','a certificate without clientAuth: '+refused(lambda:ext('smimeonly')))
    s,r=ext('server'); check(r[0] in (504,535),'a certificate that names no person') if isinstance(r,tuple) else None; s.close()
    s=con(); n=0
    try:
        while n<10: s.docmd('AUTH','PLAIN '+base64.b64encode(b'\0'+TOM.encode()+b'\0x%d'%n).decode())[0]==535; n+=1; s.docmd('NOOP')
    except smtplib.SMTPServerDisconnected: pass
    check(n==3,'%d wrong passwords, then the line is cut'%n)
    s=con(); s.docmd('AUTH','LOGIN'); s.docmd(base64.b64encode(TOM.encode()).decode()); check(s.docmd(base64.b64encode(os.environ['PWTOM'].encode()).decode())[0]==235,'AUTH LOGIN'); s.quit()
if what=='send':
    s=pw(); g=['a@good.test']
    def t(n,want,m,to,text,frm=TOM,word=''): r=send(s,frm,to,m); check(r[0]==want and word in r[1],f'{n} {want}: {text} ({r[1][:70]})')
    t('S01',250,mail('tom',f'Tom <{TOM}>',g,'S01'),g,'signed, to the Internet')
    t('S02',550,mail('tom',TOM,g,'S02',sign=False),g,'not signed',word='sign the mail')
    t('S03',550,mail('cornerman',TOM,g,'S03'),g,'signed by somebody else',word='somebody else')
    t('S04',550,mail('tom',TOM,g,'S04').replace(b'hello',b'HELLO'),g,'changed after signing',word='not valid')
    t('S05',550,mail('mallory',TOM,g,'S05'),g,'signed by another CA')
    t('S06',550,mail('tom',CM,g,'S06'),g,'From says somebody else')
    t('S07',550,mail('tom',TOM,g,'S07',head=''),g,'no Date',word='Date')
    t('S08',550,mail('tom',TOM,g,'S08',head='Date: Wed, 23 Dec 2026 12:00:00 +0000\r\nBcc: x@good.test\r\n'),g,'a Bcc line',word='Bcc')
    t('S09',250,mail('tom',TOM,[CM],'S09'),[CM],'to one of our own people')
    t('S10',250,mail('tom',TOM,[CM]+g,'S10'),[CM,'postmaster@rasenfalcon.com']+g,'to our own people and the Internet')
    r=s.docmd('MAIL','FROM:<%s>'%TOM); r=s.docmd('RCPT','TO:<nobody@rasenfalcon.com>'); check(r[0]==550,'S11 no such mailbox here'); s.rset()
    m=['a@good.test','nobody@good.test']; t('S12',250,mail('tom',TOM,m,'S12'),m,'one receiver exists, one does not')
    t('S13',250,mail('tom',TOM,['a@second.test'],'S13'),['a@second.test'],'first server dead, second has no address, third takes it')
    for n,d,x in (('S14','nothere.test','no such domain'),('S15','nomail.test','a domain that takes no mail'),('S16','badname.test','the server has a certificate for another name'),('S17','plain.test','the server has no TLS'),('S18','drop.test','the connection breaks after the mail'),('S19','dead.test','the server is down')):
        t(n,250,mail('tom',TOM,['a@'+d],n),['a@'+d],x)
    t('S20',250,mail('tom',TOM,['later@good.test'],'S20'),['later@good.test'],'"try again later"')
    m=mail('tom',TOM,g,'S21'); t('S21',250,m,g,'a mail'); a=s.docmd('NOOP'); t('S21',250,m,g,'the same mail again (client did not hear the 250)')
    s.quit(); s,r=ext(); t('S22',250,mail('cornerman',CM,g,'S22'),g,'cornerman, by certificate',frm=CM); s.quit()
    s=pw(); t('S23',250,mail('tom',TOM,g,'S23',body='.dot\r\n..two\r\n .\r\n'+('x'*900+'\r\n')*9000),g,'8 MB, with lines that begin with dots'); s.quit()
if what=='inside':
    s=pw(); check(send(s,TOM,['a@inside.test'],mail('tom',TOM,['a@inside.test'],'S24'))[0]==250,'S24 250: a domain whose mail server is said to be inside our own network'); s.quit()
if what=='gone':
    s=pw(); print(send(s,TOM,['later@good.test'],mail('tom',TOM,['later@good.test'],'G01'))[0]); s.quit()
if what=='limit':
    s=pw(); R=[send(s,TOM,['a@good.test','b@good.test'],mail('tom',TOM,['a@good.test'],'L%02d'%i))[0] for i in range(4)]; check(R==[250,250,451,451],'the limit for one hour: %s'%R)
if what=='crowd':
    R=[]; t=time.time()
    def one(i):
        try:
            s,r=ext(); R.append(send(s,CM,['c%d@good.test'%i],mail('cornerman',CM,['c%d@good.test'%i],'X%02d'%i))[0]); s.quit()
        except Exception as e: R.append(type(e).__name__)
    W=[threading.Thread(target=one,args=(i,)) for i in range(20)]; [w.start() for w in W]; [w.join() for w in W]
    check(R==[250]*20,'20 mails at once: %.1f s %s'%(time.time()-t,set(R)))
sys.exit(rc)
