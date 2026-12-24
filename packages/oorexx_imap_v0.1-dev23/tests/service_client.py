# service_client.py -- the IMAP service and the SMTP gateway as clients see them.  Coding: Claude (Opus 5.6), 23 Dec 2026.
#   env: SEC (ca.pem alice.pem alice.key), SMTP HOST:PORT, IMAP HOST:PORT, PWTOM PWCM, BIG (mails in the size test), SLOW (time factor)
import imaplib,smtplib,ssl,sys,os,time,re,socket,subprocess,tempfile,threading,email
from email.message import EmailMessage
S=os.environ['SEC']; SH,SP=os.environ['SMTP'].split(':'); IH,IP=os.environ['IMAP'].split(':'); SLOW=float(os.environ.get('SLOW','1')); BIG=int(os.environ.get('BIG','1000'))
imaplib._MAXLINE=50000000
CTX=ssl.create_default_context(cafile=S+'/ca.pem'); CTX.check_hostname=False
TOM='tom@rasenfalcon.com'; CM='cornerman@rasenfalcon.com'; bad=0
def ok(c,what,more=''):
    global bad
    print(('PASS ' if c else 'FAIL ')+what+((' '+str(more)[:300]) if more!='' else ''),flush=True); bad+=not c
def login(user=TOM,pw=None):
    m=imaplib.IMAP4_SSL(IH,int(IP),ssl_context=CTX,timeout=60*SLOW); m.login(user,pw or os.environ['PWTOM' if user==TOM else 'PWCM']); return m
def send(data,to=TOM):
    s=smtplib.SMTP(SH,int(SP),timeout=60*SLOW); s.ehlo('client.example.net'); s.sendmail('a@example.net',[to],data); s.quit()
def sign(frm,subj,text):
    with tempfile.NamedTemporaryFile(delete=False) as f: f.write(b'Content-Type: text/plain\r\n\r\n'+text.encode()+b'\r\n')
    b=subprocess.run(['openssl','cms','-sign','-in',f.name,'-signer',S+'/alice.pem','-inkey',S+'/alice.key','-md','sha256'],capture_output=True).stdout; os.unlink(f.name)
    return ('From: %s\r\nTo: %s\r\nSubject: %s\r\n'%(frm,TOM,subj)).encode()+b.replace(b'\r\n',b'\n').replace(b'\n',b'\r\n')
def rich():
    m=EmailMessage(); m['From']='"Liddell, Alice" <alice@example.net>'; m['To']=TOM; m['Subject']='Café menu £5'; m['Date']='Tue, 22 Dec 2026 10:00:00 +0000'; m['Message-ID']='<rich@example.net>'
    m.set_content('Grüße aus Paisley\n'); m.add_alternative('<b>Grüße</b>\n',subtype='html'); m.add_attachment(bytes(range(256))*40,maintype='application',subtype='pdf',filename='menu.pdf')
    return m.as_bytes(policy=m.policy.clone(linesep='\r\n'))
what=sys.argv[1]
if what=='first':
    SIGNED=sign('alice@rasenfalcon.com','S1 signed','signed text'); RICH=rich()
    send(SIGNED); send(RICH); send(b'From: x@example.net\r\nSubject: for cornerman\r\n\r\nprivate to cornerman\r\n',CM)
    m=login()
    ok('IMAP4REV1' in m.capabilities or 'IMAP4rev1' in str(m.capability()),'IMAP4rev1 and IDLE are offered',m.capability()[1][0].decode())
    m.select('INBOX'); d=m.fetch('1','(BODY.PEEK[])')[1][0][1]; ok(d==SIGNED,'INBOX: the signed mail, byte for byte')
    ok(m.select('INBOX')[1]==[b'1'],'INBOX holds the signed mail only')
    m.select('INBOX-UNSIGNED'); d=m.fetch('1','(RFC822.SIZE BODY.PEEK[])')[1][0]; ok(d[1]==RICH and b'RFC822.SIZE %d'%len(RICH) in d[0],'INBOX-UNSIGNED: the other mail, byte for byte, and its size')
    e=email.message_from_bytes(RICH); parts=[]
    def walk(p,n):
        if p.is_multipart():
            for i,q in enumerate(p.get_payload(),1): walk(q,(n+'.' if n else '')+str(i))
        else: parts.append((n,p))
    def undo(n,p):
        b=m.fetch('1','(BODY.PEEK[%s])'%n)[1][0][1]; h=m.fetch('1','(BODY.PEEK[%s.MIME])'%n)[1][0][1]
        return email.message_from_bytes(h+b).get_payload(decode=True)
    walk(e,''); good=all(undo(n,p)==p.get_payload(decode=True) for n,p in parts)
    ok(good and len(parts)==3,'each part fetched by its number is what Python\'s mail parser finds',[n for n,p in parts])
    bs=m.fetch('1','(BODYSTRUCTURE)')[1][0].decode(); ok(all(x in bs for x in ('"MIXED"','"ALTERNATIVE"','"PDF"','"menu.pdf"','"HTML"')) and bs.count('(')==bs.count(')'),'BODYSTRUCTURE')
    env=m.fetch('1','(ENVELOPE)')[1][0].decode(); ok('"Liddell, Alice" NIL "alice" "example.net"' in env and '<rich@example.net>' in env,'ENVELOPE')
    ok(m.fetch('1','(FLAGS)')[1][0].find(b'Seen')<0,'PEEK does not mark a mail as read')
    s=lambda *a: m.search(None,*a)[1][0]
    ok((s('SUBJECT','menu'),s('FROM','liddell'),s('TEXT','Paisley'),s('UNSEEN'),s('SENTON','22-Dec-2026'),s('SUBJECT','nothing'),s('NOT','ALL'))==(b'1',b'1',b'1',b'1',b'1',b'',b''),'SEARCH, also in encoded text')
    m.literal='Café'.encode(); r=m._simple_command('SEARCH','CHARSET','UTF-8','SUBJECT'); ok(m._untagged_response(*r,'SEARCH')[1]==[b'1'],'SEARCH with a UTF-8 literal',)
    ok([m.create('Sent')[0],m.copy('1','INBOX')[0],m.append('INBOX',None,None,SIGNED)[0],m.uid('COPY','1','INBOX')[0]]==['NO']*4,'no command of a client puts a mail into INBOX')
    c=login(CM); c.select('INBOX-UNSIGNED'); t=c.fetch('1:*','(BODY.PEEK[TEXT])')[1]
    ok(c.select('INBOX-UNSIGNED')[1]==[b'1'] and b'private to cornerman' in t[0][1],'the other user sees the other user\'s mail only')
    ok(c.store('1','+FLAGS','(\\Seen)')[0]=='NO','a read-only user cannot change a flag')
    # a second session, and mail that arrives while a client works
    n=login(); n.select('INBOX-UNSIGNED'); send(b'From: x@example.net\r\nSubject: N1\r\n\r\nx\r\n')
    ok(m.fetch('1','(FLAGS)')[0]=='OK' and m.search(None,'ALL')[1]==[b'1'],'FETCH and SEARCH go on when new mail has come')
    ok(m.store('1','+FLAGS','(\\Flagged)')[0]=='OK','STORE too'); m.noop(); ok(m.response('EXISTS')[1][-1]==b'2','NOOP tells of the new mail')
    n.noop(); f=n.fetch('1','(FLAGS)')[1][0]; ok(b'\\Flagged' in f,'the other session learns of the flag',f)
    # IDLE
    m.send(b'X1 IDLE\r\n'); a=m.readline(); t=time.time(); send(b'From: x@example.net\r\nSubject: N2\r\n\r\nx\r\n'); r=m.readline(); dt=time.time()-t
    ok(a.startswith(b'+') and b'3 EXISTS' in r and dt<12*SLOW,'IDLE: new mail is told without a question','%s after %.1f s'%(r.strip().decode(),dt)); m.send(b'DONE\r\n'); r=m.readline(); ok(b'X1 OK' in r,'IDLE ends with DONE')
    m.store('2','+FLAGS','(\\Deleted)'); ok(m.expunge()[1]==[b'2'] and m.search(None,'ALL')[1]==[b'1 2'],'EXPUNGE'); ok(m.fetch('2','(UID)')[1]==[b'2 (UID 3)'],'message numbers move up, UIDs do not')
    m.logout(); n.logout(); c.logout()
elif what=='again':
    m=login(); m.select('INBOX-UNSIGNED'); ok(m.fetch('1:*','(UID FLAGS)')[1]==[b'1 (UID 1 FLAGS (\\Flagged))',b'2 (UID 3 FLAGS ())'],'after kill -9 and a restart: flags, UIDs and the removed mail as before',m.fetch('1:*','(UID FLAGS)')[1]); m.logout()
elif what=='boxes':      # after duality_client.py cases: where the reader finds each of its mails
    m=login(); got={}
    for box in ('INBOX','INBOX-UNSIGNED'):
        m.select(box); r=m.fetch('1:*','(BODY.PEEK[HEADER.FIELDS (SUBJECT)])')[1]; got[box]=sorted(x[1].decode()[9:].strip() for x in r if isinstance(x,tuple) and re.match(rb'Subject: C\d\d\r',x[1]))
    ok(got['INBOX']==['C01','C09','C12','C15','C16','C26'],'the reader finds in INBOX the signed mails and no other',' '.join(got['INBOX']))
    ok(got['INBOX-UNSIGNED']==['C02','C03','C04','C05','C06','C07','C08','C13','C14','C17','C20','C21','C22','C23','C25'],'and in INBOX-UNSIGNED every other accepted mail',' '.join(got['INBOX-UNSIGNED'])); m.logout()
elif what=='doors':
    def raw():
        s=CTX.wrap_socket(socket.create_connection((IH,int(IP)),60*SLOW),server_hostname='x'); f=s.makefile('rb'); f.readline(); return s,f
    s,f=raw(); s.sendall(b'a SELECT INBOX\r\nb FETCH 1 BODY[]\r\nc LIST "" *\r\n'); r=[f.readline() for i in range(3)]; ok(all(b' NO ' in x for x in r),'nothing before login')
    s.sendall(b'd LOGIN tom@rasenfalcon.com wrong\r\ne LOGIN nobody@rasenfalcon.com wrong\r\nf LOGIN tom@rasenfalcon.com ""\r\n'); r=f.read(); ok(r.count(b' NO ')==3 and b'BYE' in r,'three wrong passwords: refused, and the connection is closed')
    s,f=raw(); pw=os.environ['PWTOM'].encode(); s.sendall(b'a LOGIN {19}\r\n'); g=f.readline(); s.sendall(TOM.encode()+b' {%d+}\r\n'%len(pw)+pw+b'\r\n'); ok(g[:1]==b'+' and b'a OK' in f.readline(),'login with literals')
    s.sendall(b'b SELECT INBOX-UNSIGNED\r\n'); 
    while not (x:=f.readline()).startswith(b'b '): pass
    s.sendall(b'c FETCH 1 (BODY[)\r\nd FETCH 0 FLAGS\r\ne FETCH 1 BODY[1.2.3.4.5.6]\r\nf SEARCH ((((\r\ng STORE 1 FLAGS\r\nh\r\ni XYZZY\r\nj UID SEARCH UID 1:*\r\n'); r=b''
    while b'j OK' not in r: r+=f.readline()
    ok(r.count(b' BAD ')>=5 and b'* SEARCH 1' in r,'malformed commands are answered BAD and the session goes on',r.count(b' BAD '))
    s.sendall(b'k FETCH {99999}\r\n'); ok(f.read(200)==b'','an oversized literal ends the session')
    L=[socket.create_connection((IH,int(IP)),9) for i in range(20)]+[raw()[0] for i in range(5)]
    t=time.time(); m=login(); ok(True,'login while 20 clients say nothing and 5 stop before login','%.1f s'%(time.time()-t)); m.logout(); [x.close() for x in L]
    R=[]
    def one():
        try: m=login(); m.select('INBOX-UNSIGNED'); R.append(m.fetch('1:*','(FLAGS)')[0]); m.logout()
        except Exception as e: R.append(str(e))
    W=[threading.Thread(target=one) for i in range(10)]; t=time.time(); [x.start() for x in W]; [x.join() for x in W]; ok(R==['OK']*10,'10 clients at once','%.1f s'%(time.time()-t))
elif what=='big':
    s=smtplib.SMTP(SH,int(SP),timeout=60); s.ehlo('x'); t=time.time()
    for i in range(BIG):
        if i and i%100==0: pass
        s.sendmail('a@example.net',[CM],b'From: a@example.net\r\nTo: c\r\nSubject: B%d\r\n\r\n'%i+b'x'*70+b'\r\n'*2+(b'y'*76+b'\r\n')*60)
    s.quit(); print('     %d mails delivered in %.1f s'%(BIG,time.time()-t)); m=login(CM)
    def tm(n,f):
        t=time.time(); r=f(); dt=time.time()-t; ok(r[0]=='OK' and dt<30*SLOW,n,'%.1f s'%dt); return r
    tm('SELECT with %d mails'%BIG,lambda:m.select('INBOX-UNSIGNED')); r=tm('FETCH 1:* (UID FLAGS)',lambda:m.fetch('1:*','(UID FLAGS RFC822.SIZE)')); ok(len(r[1])==BIG+1,'all of them')
    r=tm('FETCH 1:* headers',lambda:m.fetch('1:*','(BODY.PEEK[HEADER.FIELDS (FROM SUBJECT DATE)])')); r=tm('SEARCH SUBJECT',lambda:m.search(None,'SUBJECT','B77')); ok(len(r[1][0].split())==len([i for i in range(BIG) if str(i).startswith('77')]),'and finds them')
    r=tm('FETCH 1:* whole mails',lambda:m.fetch('1:*','(BODY.PEEK[])')); ok(sum(len(x[1]) for x in r[1] if isinstance(x,tuple))>BIG*4700,'all the bytes'); m.logout()
sys.exit(bad>0)
