# submission_mx.py PORT FOLDER -- other people's mail servers, for submission_smoke.sh.  SEC = scratch keys.  Each mail that is
# accepted is written to FOLDER/NNN.eml with its envelope in FOLDER/NNN.env.  Coding: Claude (Opus 5.6), 23 Dec 2026.
import os,socket,ssl,sys,threading,itertools
port,out=int(sys.argv[1]),sys.argv[2]; S=os.environ['SEC']; N=itertools.count(1); L=threading.Lock()
def ctx(n): c=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain(f'{S}/{n}.pem',f'{S}/{n}.key'); return c
def client(c,kind,cert):
    f=c.makefile('rb'); say=lambda t:c.sendall(t.encode()+b'\r\n'); tls=False; frm=''; to=[]
    try:
        say('220 mx.test ESMTP')
        while True:
            l=f.readline()
            if not l: return
            u=l.strip().upper()
            if u.startswith(b'EHLO'): say('250-mx.test'); (kind!='plain' and not tls) and say('250-STARTTLS'); say('250-8BITMIME'); say('250 SIZE 30000000')
            elif u==b'STARTTLS': say('220 go'); c=ctx(cert).wrap_socket(c,server_side=True); f=c.makefile('rb'); tls=True
            elif u.startswith(b'MAIL'): frm=l.decode().strip(); to=[]; say('250 ok')
            elif u.startswith(b'RCPT'):
                if b'NOBODY@' in u: say('550 5.1.1 no such person \x07 here')
                elif b'LATER@' in u: say('451 4.2.0 greylisted')
                else: to.append(l.decode().strip()); say('250 ok')
            elif u==b'DATA':
                say('354 go'); b=[]
                while True:
                    l=f.readline()
                    if l==b'.\r\n' or not l: break
                    b.append(l[1:] if l.startswith(b'..') else l)
                with L: n=next(N)
                open(f'{out}/{n:03}.eml','wb').write(b''.join(b)); open(f'{out}/{n:03}.env','w').write('\n'.join([frm]+to+['TLS' if tls else 'PLAIN'])+'\n')
                if kind=='drop': c.close(); return
                say('250 queued')
            elif u==b'QUIT': say('221 bye'); return
            else: say('500 ?')
    except Exception as e: pass
def server(ip,kind,cert):
    s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1); s.bind((ip,port)); s.listen(50)
    def go():
        while True: c,_=s.accept(); c.settimeout(30); threading.Thread(target=client,args=(c,kind,cert),daemon=True).start()
    threading.Thread(target=go,daemon=True).start()
B=os.environ.get('MXNET','127.0.0.')      # the first three numbers of the addresses
server(B+'2','ok','mx1'); server(B+'3','ok','mx1'); server(B+'4','plain','mx1'); server(B+'5','drop','mxdrop')
open(out+'/ready','w').write('READY\n'); threading.Event().wait()
