"""framed.py IN OUT SHOTS - the page inside Cornerman's own frame, in a real browser.  IN: the port, the session id.  Architecture: Tom Dyer.  Claude (Fable 5.2), after the cage builder's (Claude (Opus 5.6))
own_proxy is from Cornerman's tests/pages/browser.py: the site's name goes to the test's own listener, and anything else is refused, so the live site is never reached."""
import os,socket,sys,threading
try: from playwright.sync_api import sync_playwright
except ImportError:
    open(sys.argv[2], 'w').write('NONE there is no Playwright here\n'); sys.exit(0)
port,sid=open(sys.argv[1]).read().split(); SITE='https://cornerman.rasenfalcon.com'; out=[]
def say(ok,what): out.append(('PASS ' if ok else 'FAIL ')+what.replace('\n',' ')[:300])
def own_proxy():
    # the browser's only way to any network: the site's name goes to the test's own listener, anything else is refused and noted
    s=socket.socket(); s.bind(('127.0.0.1',0)); s.listen(64); seen=[]
    def pipe(a,b):
        try:
            while True:
                d=a.recv(65536)
                if not d: break
                b.sendall(d)
        except OSError: pass
        for x in (a,b):
            try: x.shutdown(socket.SHUT_RDWR)
            except OSError: pass
    def one(c):
        h=b''
        while b'\r\n\r\n' not in h:
            d=c.recv(4096)
            if not d: return
            h+=d
        to=h.split(b' ')[1].decode(); seen.append(to)
        if h[:7]!=b'CONNECT' or to!='cornerman.rasenfalcon.com:443': c.sendall(b'HTTP/1.1 403 No\r\nContent-Length: 0\r\n\r\n'); c.close(); return
        u=socket.create_connection(('127.0.0.1',int(port))); c.sendall(b'HTTP/1.1 200 OK\r\n\r\n'); threading.Thread(target=pipe,args=(u,c),daemon=True).start(); pipe(c,u)
    def run():
        while True: threading.Thread(target=one,args=(s.accept()[0],),daemon=True).start()
    threading.Thread(target=run,daemon=True).start(); return 'http://127.0.0.1:%d'%s.getsockname()[1],seen
def look(p):
    way,seen=own_proxy(); env={k:v for k,v in os.environ.items() if 'proxy' not in k.lower()}
    b=p.chromium.launch(env=env,proxy={'server':way},args=['--ignore-certificate-errors']); c=b.new_context(ignore_https_errors=True,viewport={'width':1360,'height':900}); q=c.new_page(); q.goto(SITE+'/health'); q.close()
    if 'cornerman.rasenfalcon.com:443' not in seen: raise Exception("the browser does not use the test's own way; nothing more was asked")
    c.add_cookies([{'name':'cm_session','value':sid,'url':SITE+'/','httpOnly':True,'secure':True,'sameSite':'Lax'}]); g=c.new_page(); heard=[]; g.on('console',lambda m:heard.append(m.text) if m.type=='error' else None)
    g.goto(SITE+'/plugin/brand/'); f=g.frame_locator('iframe'); f.locator('.claim').first.wait_for(timeout=20000); say(f.locator('#voice .name').inner_text()=='Harbour Bikes','the page shows the brand that the LLM made')
    say(f.get_by_role('button',name='Yes, we may say this').count()==0 and 'Approvals page' in f.locator('#claims').inner_text(),'B2 the page in Cornerman has no yes: it points to Approvals')
    f.locator('#country').fill('GB'); f.locator('#occ').select_option('welcome'); f.locator('#brief').click(); f.locator('.packet').wait_for(timeout=15000); say('Delivered in 48 hours.' in f.locator('.packet').inner_text(),'a brief on the page')
    f.locator('#text').fill('Unfortunately <b>users</b> wait. 100% guaranteed.'); f.locator('#check').click(); f.locator('.badge.OUT').wait_for(timeout=15000); say(f.locator('mark').count()==4 and f.locator('.marked b').count()==0,'B16 a check on the page: four marks, and the text is text'); g.screenshot(path=sys.argv[3]+'/framed.png',full_page=True)
    say(not heard,'no error in the page '+' | '.join(heard)); say(set(seen)=={'cornerman.rasenfalcon.com:443'},'the browser asked for nothing else'); b.close()
try:
    with sync_playwright() as p:
        try: p.chromium.launch().close()
        except Exception as e: out.append('NONE no browser here'); raise SystemExit
        look(p)
except SystemExit: pass
except Exception as e: out.append('FAIL the test stopped: '+repr(e)[:700].replace('\n',' '))
open(sys.argv[2],'w').write('\n'.join(out)+'\n')
