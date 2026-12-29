"""PG04, PG05: the test plugin's page in a real browser.  usage: browser.py IN OUT    IN: the port, the session id
Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 27 Dec 2026.  Python, because Playwright drives the browser; a test and nothing else."""
import json,os,socket,sys,threading
from playwright.sync_api import sync_playwright
port,sid=open(sys.argv[1]).read().split(); SITE='https://cornerman.rasenfalcon.com'; out=[]
def say(id,ok,what): out.append('%s %s %s'%(id,'PASS' if ok else 'FAIL',what))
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
    b=p.chromium.launch(env=env,proxy={'server':way},args=['--ignore-certificate-errors'])
    c=b.new_context(ignore_https_errors=True); q=c.new_page(); q.goto(SITE+'/health'); q.close()      # no session goes out before this is known:
    if 'cornerman.rasenfalcon.com:443' not in seen: raise Exception('the browser does not use the test\'s own way; nothing more was asked')
    c.add_cookies([{'name':'cm_session','value':sid,'url':SITE+'/','httpOnly':True,'secure':True,'sameSite':'Lax'}])
    pg=c.new_page(); asked=[]; pg.on('request',lambda r:asked.append((r.method,r.url)))
    heard=[]; pg.on('console',lambda m:heard.append(m.text)); pg.on('requestfailed',lambda r:heard.append('failed '+r.url+' '+str(r.failure)))
    pg.goto(SITE+'/plugin/pager/'); fr=lambda:next((f for f in pg.frames if f!=pg.main_frame),None)
    pg.wait_for_timeout(500); f=fr()
    if f is None: raise Exception('no frame: '+pg.url+' '+pg.title()+' '+pg.inner_text('body')[:200]+' '+' | '.join(heard)[:600])
    f.wait_for_function("document.getElementById('r').textContent.startsWith('ready')",timeout=15000)
    say('PG05','"name":"Cornerman"' in f.inner_text('#r'),'ui/initialize '+f.inner_text('#r')[:200])
    r=f.evaluate("rpc('ping')"); say('PG05',r.get('result')=={},'ping')
    r=f.evaluate("rpc('tools/call',{name:'pager.look',arguments:{text:'hello'}})"); say('PG05',r.get('result',{}).get('structuredContent',{}).get('text')=='hello','tools/call '+json.dumps(r)[:120])
    r=f.evaluate("rpc('tools/call',{name:'pager.hidden',arguments:{}})"); say('PG05',r.get('result',{}).get('structuredContent',{}).get('code')=='NOT_FOUND','a tool that the page does not name '+json.dumps(r)[:120])
    for m in ('resources/read','ui/open-link','ui/message','tools/list','approvals'):
        r=f.evaluate("m=>rpc(m,{url:'https://example.com/',uri:'x'})",m); say('PG05',r.get('error',{}).get('code')==-32601,m+' '+json.dumps(r)[:80])
    r=f.evaluate("Promise.all([...Array(30).keys()].map(i=>rpc('tools/call',{name:'pager.look',arguments:{text:'n'+i}})))"); say('PG05',[x.get('result',{}).get('structuredContent',{}).get('text') for x in r]==['n%d'%i for i in range(30)],'30 calls at once, each with its own answer; not so: '+str([json.dumps(x.get('error') or x['result']['structuredContent'])[:200] for i,x in enumerate(r) if (x.get('result') or {}).get('structuredContent',{}).get('text')!='n%d'%i][:3]))
    n=len(asked); pg.evaluate("window.postMessage({jsonrpc:'2.0',id:9,method:'tools/call',params:{name:'pager.keep',arguments:{text:'x'}}},'*')"); pg.wait_for_timeout(400); say('PG05',not any(u.endswith('/call') for m,u in asked[n:]),'a message from another window is not heard')
    n=len(asked); o=f.evaluate('all()'); good={'origin':'null','style':'rgb(1, 2, 3)','submit':'event'}
    for k,v in o.items(): say('PG04',v==good[k] if k in good else v.startswith('NO ') or (k=='open' and v=='GOT null'),k+': '+v)
    say('PG04',True,'the network saw '+str(sorted({u.split('?')[0] for m,u in asked[n:]})))
    ctx_pages=len(c.pages); say('PG04',ctx_pages==1,'no second window')
    try: f.evaluate("top.location.href='/approvals'")
    except Exception: pass
    pg.wait_for_timeout(500); say('PG04',pg.url==SITE+'/plugin/pager/','the tab stays: '+pg.url)
    for to in ('/approvals','/plugin/pager/','https://example.com/?secret=1'):
        n=len(asked)
        try: f.evaluate("u=>{location.href=u}",to)
        except Exception: pass
        pg.wait_for_timeout(600); g=fr(); t=''
        try: t=g.evaluate("document.title+' '+document.body.innerText.slice(0,80)")
        except Exception as e: t='(no page)'
        say('PG04','Approvals' not in t and 'Example' not in t,'the frame led to '+to+' shows: '+t.replace('\n',' ')[:80]+' '+g.url)
        pg.goto(SITE+'/plugin/pager/'); f=fr(); f.wait_for_function("document.getElementById('r').textContent.startsWith('ready')",timeout=15000)
    # the page opened by itself, in a tab of its own
    q=c.new_page(); q.goto(SITE+'/plugin/pager/page/pager.html'); q.wait_for_function('window.all'); o=q.evaluate('all()')
    say('PG04',o['origin']=='null' and all(o[k].startswith('NO ') for k in ('cookie','storage','approvals','nocors','call','outside','xhr','img','ws','frame')),'opened by itself: '+json.dumps(o)[:400])
    r=c.new_page(); r.goto(SITE+'/plugin/'); say('PG04','Plugin pages' in r.title() and r.locator('a[href="/plugin/pager/"]').count()==1,'the list shows it')
    say('PG04',True,'every address that the browser asked for: '+str(sorted(set(seen))))
    b.close()

with sync_playwright() as p:
    try: p.chromium.launch().close()
    except Exception as e: print('no browser',str(e)[:200]); sys.exit(0)      # nothing is written: the test says that no browser is here
    try: look(p)
    except Exception as e: say('PG04',False,'the test stopped: '+repr(e)[:900].replace('\n',' '))
open(sys.argv[2],'w').write('\n'.join(out)+'\n')
