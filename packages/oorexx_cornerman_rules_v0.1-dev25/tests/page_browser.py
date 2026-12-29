"""page_browser.py WORK RULES [PICTURES] -- drives the rules plugin's page in a real browser, for tests/test_page.sh.
Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. The browser's way to the test's own listener is that of the core's
tests/pages/browser.py. Python, because Playwright drives the browser; a test and nothing else."""
import json,os,re,shutil,socket,ssl,sys,threading
work,rules=sys.argv[1:3]; pics=sys.argv[3] if len(sys.argv)>3 else ''; port=int(open(work+'/port').read()); sid=open(work+'/cookie').read().strip().split('=',1)[1]; token=open(work+'/token').read().strip()
HOST='cornerman.rasenfalcon.com'; SITE='https://'+HOST; n=bad=0
def check(id,ok,what=''):
    global n,bad
    n+=1
    if not ok: bad+=1
    print('%s %s %s'%(id,'PASS' if ok else 'FAIL','' if ok else str(what)[:700]))
def http(path,verb='GET',body=None,head={}):
    c=ssl.create_default_context(); c.check_hostname=False; c.verify_mode=ssl.CERT_NONE
    s=c.wrap_socket(socket.create_connection(('127.0.0.1',port),30),server_hostname=HOST); b=(body or '').encode()
    s.sendall(('%s %s HTTP/1.1\r\nHost: %s\r\nConnection: close\r\nContent-Length: %d\r\n%s\r\n'%(verb,path,HOST,len(b),''.join('%s: %s\r\n'%x for x in head.items()))).encode()+b); d=b''
    while True:
        x=s.recv(65536)
        if not x: break
        d+=x
    h,_,t=d.partition(b'\r\n\r\n'); return int(h.split()[1]),h.decode('latin1'),t.decode('utf-8','replace')
def mcp(name,args):
    c,h,t=http('/mcp','POST',json.dumps({'jsonrpc':'2.0','id':1,'method':'tools/call','params':{'name':name,'arguments':args}}),{'Content-Type':'application/json','Accept':'application/json, text/event-stream','MCP-Protocol-Version':'2025-11-25','Authorization':'Bearer '+token})
    m=re.search(r'\{.*\}',t,re.S); r=json.loads(m.group(0))
    if 'result' not in r: raise Exception(name+' '+str(c)+' '+t[:400])
    return r['result']
ck={'Cookie':'cm_session='+sid}
c,h,t=http('/plugin/rules/',head=ck); check('RP01',c==200 and 'rules_page.html' in t and 'sandbox=' in t,(c,t[:300])); c,h,t=http('/plugin/',head=ck); check('RP01',c==200 and '/plugin/rules/' in t,t[:300])
html=open(rules+'/rules_page.html').read(); js=open(rules+'/rules_page.js').read(); css=open(rules+'/rules_page.css').read()
check('RP13',not re.search(r'\son\w+=|style=|<script>|<style',html) and not re.search(r'innerHTML|outerHTML|insertAdjacent|document\.write|localStorage|sessionStorage|indexedDB|fetch\(|XMLHttp|eval\(',js.split("'use strict'",1)[1]) and 'http' not in html+css,'inline code, storage or an address from elsewhere')
mcp('rules.rule_put',{'group':'shop','rule':json.dumps({'id':'evil','title':'<img src=x onerror="document.title=1"><b>bold</b>','rule':'if age < 5 then permitted -> no','source':'<i>x</i>'})})
try:
    from playwright.sync_api import sync_playwright
    exe=next((x for x in (shutil.which(k) for k in ('google-chrome','chromium','chromium-browser')) if x),None)
    p=sync_playwright().start(); own=os.path.exists(p.chromium.executable_path)
    if not own and not exe: raise ImportError('no Chrome or Chromium')
except Exception as e:
    print('NO BROWSER here ('+str(e).split('\n')[0]+'): RP02 to RP12 were not looked at'); print('PAGE %d checks, %d failed'%(n,bad)); sys.exit(0)
def way():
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
        if h[:7]!=b'CONNECT' or to!=HOST+':443': c.sendall(b'HTTP/1.1 403 No\r\nContent-Length: 0\r\n\r\n'); c.close(); return
        u=socket.create_connection(('127.0.0.1',port)); c.sendall(b'HTTP/1.1 200 OK\r\n\r\n'); threading.Thread(target=pipe,args=(u,c),daemon=True).start(); pipe(c,u)
    def run():
        while True: threading.Thread(target=one,args=(s.accept()[0],),daemon=True).start()
    threading.Thread(target=run,daemon=True).start(); return 'http://127.0.0.1:%d'%s.getsockname()[1],seen
proxy,seen=way(); env={k:v for k,v in os.environ.items() if 'proxy' not in k.lower()}
b=p.chromium.launch(env=env,proxy={'server':proxy},args=['--ignore-certificate-errors'],**({} if own else {'executable_path':exe}))
def page(width=1000,dark=False,who=None):
    c=b.new_context(ignore_https_errors=True,viewport={'width':width,'height':900},color_scheme='dark' if dark else 'light'); c.add_cookies([{'name':'cm_session','value':who or sid,'url':SITE+'/','httpOnly':True,'secure':True,'sameSite':'Lax'}])
    g=c.new_page(); g.heard=[]; g.sent=[]; g.on('console',lambda m:g.heard.append(m.text)); g.on('pageerror',lambda e:g.heard.append('error '+str(e))); g.on('request',lambda r:g.sent.append((r.url,r.post_data)))
    g.goto(SITE+'/plugin/rules/'); f=next(x for x in g.frames if x!=g.main_frame); f.wait_for_selector('h1',timeout=20000); return g,f
shot=0
def snap(g,name):
    if pics: g.screenshot(path='%s/%s.png'%(pics,name))
def text(f): return f.inner_text('#app')
def until(f,what,ok,ms=30000):
    # wait_for_function needs eval, and the page's own rules forbid it
    for i in range(ms//50):
        if ok(): return
        f.wait_for_timeout(50)
    raise Exception('waited in vain for '+what+': '+text(f)[:400])
def idle(f): until(f,'an answer',lambda:f.evaluate("()=>!document.querySelector('#app[aria-busy]')&&!document.body.innerText.includes('Looking.')"))
def tab(f,t): f.click('role=tab[name="%s"]'%t); idle(f)
def fits(f): return f.evaluate("()=>document.documentElement.scrollWidth<=document.documentElement.clientWidth&&[...document.querySelectorAll('#app *')].every(e=>{const r=e.getBoundingClientRect();return r.width===0||r.right<=innerWidth+1&&r.left>=-1})")
CON="""()=>{const L=c=>{const a=c.map(v=>{v/=255;return v<=.03928?v/12.92:((v+.055)/1.055)**2.4});return .2126*a[0]+.7152*a[1]+.0722*a[2]},P=s=>(s.match(/[\\d.]+/g)||[]).map(Number);
const out=[];for(const e of document.querySelectorAll('#app *')){if(![...e.childNodes].some(x=>x.nodeType===3&&x.data.trim())||!e.offsetParent||e.disabled)continue;let g=e,c;do{c=P(getComputedStyle(g).backgroundColor);if(c.length<4||c[3]>0)break;g=g.parentElement}while(g);const i=L(P(getComputedStyle(e).color)),k=L(c),r=(Math.max(i,k)+.05)/(Math.min(i,k)+.05);if(r<4.5)out.push(e.tagName+' '+r.toFixed(2)+' '+e.textContent.slice(0,30))}return out}"""
LAB="()=>[...document.querySelectorAll('#app input,#app select,#app textarea')].filter(i=>!i.labels||!i.labels.length||!i.labels[0].textContent.trim()).map(i=>i.outerHTML.slice(0,80))"
g,f=page(); f.wait_for_selector('.list'); t=text(f); snap(g,'1_all')
check('RP02',all(x in t for x in ('May they buy?','checkPermitted','Who answers this message?','routeMessage','release 1','dev','live','prod')),t)
f.click('text=May they buy?'); f.wait_for_selector('.hole'); t=text(f); snap(g,'2_hole')
check('RP03','No rule covers this' in t and 'FR' in t and 'after a release' not in t and 'That changes with a release' in t and f.locator('.choices button').count()>=2,t)
before=f.inner_text('.hole'); f.click('text=Later'); until(f,'the next hole',lambda:f.inner_text('.hole')!=before); t=text(f); check('RP03','put aside (1)' in t and before not in t,t); f.click('text=/^Show again/'); until(f,'the first hole',lambda:f.inner_text('.hole')==before); check('RP03',True)
sent=len(g.sent); f.evaluate("()=>{const b=document.querySelector('.choices button');b.click();b.click();document.querySelectorAll('.choices button')[1].click()}"); idle(f); f.wait_for_selector('.done'); t=text(f); snap(g,'3_settled')
fills=[x for x in g.sent[sent:] if x[1] and 'hole_fill' in x[1]]; check('RP10',len(fills)==1,fills); check('RP03','Settled' in t and 'Callers see it after a release' in t,t)
check('RP03',json.dumps(mcp('rules.groups',{'group':'shop'})).count('fill-')>=1,'the choice is no rule in the group')
tab(f,'Try it'); f.wait_for_selector('form'); t=text(f); check('RP04','Age in years' in t and '0 to 120' in t and 'one decision of your allowance' in t and f.locator('form select').first.input_value()=='dev',t)
f.click('text=Decide'); idle(f); f.wait_for_selector('.answer .result'); t=text(f); check('RP04','Something is not right yet' in t and f.locator('[aria-invalid=true]').count()>=1 and 'Is required' in t,t)
f.get_by_label('Age in years').fill('44'); s=f.locator('form .field').nth(2).locator('input,select'); tag=s.evaluate('e=>e.tagName')
if tag=='SELECT': s.select_option(label='UK')
else: s.fill('UK')
f.click('text=Decide'); idle(f); f.wait_for_selector('text=Because'); t=text(f); snap(g,'4_try'); check('RP04','permitted is yes' in t and 'Adults may buy' in t and 'if age >= 18' in t,t)
f.get_by_label('Name of the case').fill('A grown-up in the UK'); f.click('text=This is right, keep it'); idle(f); f.wait_for_selector('.answer .done'); check('RP06','A grown-up in the UK' in json.dumps(mcp('rules.cases',{'endpoint':'checkPermitted'})),text(f))
f.get_by_label('Age in years').fill('44.00000000000000000001'); sent=len(g.sent); f.click('text=Decide'); idle(f); f.wait_for_timeout(300); check('RP05',any(x[1] and '44.00000000000000000001' in x[1] for x in g.sent[sent:]),g.sent[sent:])
f.get_by_label('Age in years').fill('44')
if tag=='SELECT': s.select_option(label='FR')
else: s.fill('FR')
f.click('text=Decide'); idle(f); f.wait_for_selector('text=No rule covers this case'); t=text(f); check('RP04','What came near' in t,t)
tab(f,'Rules'); f.wait_for_selector('.sentence'); t=text(f); snap(g,'5_rules'); check('RP07',all(x in t for x in ('Adults only','if age < 18 then permitted -> no','Terms 2','In force')),t)
check('RP09','<img src=x' in t and '<i>x</i>' in t and f.locator('#app img, #app b, #app i').count()==0 and f.title()!='1',t)
tab(f,'Release'); f.wait_for_selector('text=Check the rules'); check('RP08',f.locator('text=Release into dev').count()==0,'a release without a check'); f.click('role=button[name="Check the rules"]'); idle(f); f.wait_for_selector('role=button[name="Release into dev"]'); t=text(f); snap(g,'6_release'); check('RP08','Every case' in t or 'no rule' in t,t)
f.click('role=button[name="Release into dev"]'); f.wait_for_selector('text=Release 2 is in dev.'); idle(f); f.click('role=button[name="Put release 2 into live"]'); f.wait_for_selector('text=Yes, put release 2 into live'); st=json.dumps(mcp('rules.endpoints',{'endpoint':'checkPermitted'})['structuredContent']['endpoints'][0]['stages'])
check('RP08','"live": 1' in st or '"live": "1"' in st,st); snap(g,'7_sure'); f.click('role=button[name="Yes, put release 2 into live"]'); idle(f); f.wait_for_timeout(600); t=text(f)
if 'Release 2 is in live.' not in t: check('RP08','trouble' in f.inner_html('#panel') and f.locator('.tick input').count()==1,t); f.check('.tick input'); f.click('role=button[name="Yes, put release 2 into live"]') if f.locator('role=button[name="Yes, put release 2 into live"]').count() else (f.click('role=button[name="Put release 2 into live"]'),f.click('role=button[name="Yes, put release 2 into live"]')); f.wait_for_selector('text=Release 2 is in live.')
idle(f); f.click('role=button[name="Put release 1 back into live"]'); f.click('role=button[name="Yes, put release 1 back into live"]'); f.wait_for_selector('text=Release 1 is back in live.'); idle(f); check('RP08',True); check('RP13',not [x for x in g.heard if 'error' in x.lower() or 'refused' in x.lower()],g.heard); check('RP13',{x for x in seen if HOST not in x}==set() or all('google' in x or 'gvt' in x for x in seen if HOST not in x),set(seen))
# a call that fails, and the page goes on
g.route('**/plugin/rules/call',lambda r:r.abort()); tab(f,'Rules'); f.wait_for_selector('.trouble'); check('RP10','Cornerman does not answer' in text(f),text(f)); g.unroute('**/plugin/rules/call'); tab(f,'Rules'); f.wait_for_selector('.sentence'); check('RP10',True)
# an account that may only read, for real. It has its own library, which is empty: the first view says how to begin
h,q=page(who=open(work+'/cookie2').read().strip().split('=',1)[1]); t=text(q); snap(h,'8_empty'); check('RP02','There is no decision here yet' in t and 'Ask your agent' in t,t)
r=q.evaluate("tool('release',{endpoint:'x',try:true}).then(()=>'DONE',e=>words(e,'release')+' '+e.code)"); check('RP11','may look and try' in r and 'REFUSED_SCOPE' in r,r)
r=q.evaluate("tool('groups').then(()=>'DONE',e=>e.code)"); check('RP11',r=='DONE',r)
# every kind of parameter, gaps that are accepted with a tick, a value that is typed for a hole
mcp('rules.rule_put',{'group':'ship','rule':json.dumps({'id':'free','title':'Free from 100','rule':'if sum(basket.price * basket.quantity) >= 100 and gift = false then shipping -> free'})})
mcp('rules.rule_put',{'group':'ship','rule':json.dumps({'id':'red','title':'Red goods','rule':'if tags has "red" and gift then shipping -> paid'})})
r=mcp('rules.endpoint_put',{'definition':json.dumps({'endpoint':'shipping','title':'What does shipping cost?','groups':['ship'],'data':{'about':'NOBODY'},'parameters':[{'name':'basket','type':'ROWS','required':True,'columns':[{'name':'price','type':'NUMBER','min':0},{'name':'quantity','type':'NUMBER','min':1,'whole':True,'default':1}]},{'name':'gift','type':'BOOLEAN','required':True},{'name':'tags','type':'STRING','list':True,'required':True},{'name':'day','type':'DATE'}],'returns':[{'name':'shipping','type':'STRING','values':['free','paid']}]})})
if r.get('isError'): raise Exception(json.dumps(r)[:500])
r=mcp('rules.release',{'endpoint':'shipping'})
if r.get('isError'): raise Exception(json.dumps(r)[:500])
f.click('text=All decisions'); f.wait_for_selector('.list'); f.click('text=What does shipping cost?'); f.wait_for_selector('#panel'); idle(f); tab(f,'Try it'); f.wait_for_selector('form'); f.click('text=Add a row'); f.click('text=Add a row')
rows=f.locator('fieldset .rows .rows' if f.locator('fieldset .rows .rows').count() else 'fieldset div.rows'); rows.nth(0).get_by_label('price').fill('39.90'); rows.nth(0).get_by_label('quantity').fill('2'); rows.nth(1).get_by_label('price').fill('20.20')
f.locator('form select').nth(1).select_option(label='no'); f.locator('textarea').fill('blue\nnew'); snap(g,'9_basket'); sent=len(g.sent); f.click('text=Decide'); idle(f); f.wait_for_selector('.result'); t=text(f); check('RP04','shipping is free' in t and 'Free from 100' in t,(t,g.sent[sent:]))
f.locator('form select').nth(1).select_option(label='yes'); f.locator('textarea').fill('red'); f.click('text=Decide'); until(f,'paid',lambda:'shipping is paid' in text(f)); check('RP04',True); f.locator('text=Take this row away').first.click(); check('RP04',rows.count()==1,rows.count())
tab(f,'Release'); f.wait_for_selector('.tick'); t=text(f); check('RP08',re.search(r'I know that \d+ kinds? of cases? ha(s|ve) no rule',t),t); snap(g,'10_gaps')
f.click('role=button[name="Put release 1 into live"]'); f.click('role=button[name="Yes, put release 1 into live"]'); f.wait_for_selector('.trouble'); idle(f); t=f.inner_text('.trouble'); check('RP08','gaps' in t,t); st=json.dumps(mcp('rules.endpoints',{'endpoint':'shipping'})['structuredContent']['endpoints'][0]['stages']); check('RP08','live' not in st,st)
f.check('.tick input'); f.click('role=button[name="Yes, put release 1 into live"]'); f.wait_for_selector('text=Release 1 is in live.'); idle(f); t=text(f); check('RP08',True); check('RP07','A9' not in t.split('What happened')[1] and not re.search(r'[A-Za-z0-9]{16}',t.split('What happened')[1]),t.split('What happened')[1])
# phone and dark, every part
for width,dark in ((360,False),(360,True),(1000,True)):
    h,q=page(width,dark); q.wait_for_selector('.list'); ok=[fits(q)]; con=q.evaluate(CON); lab=q.evaluate(LAB); q.click('text=May they buy?'); q.wait_for_selector('#panel'); idle(q)
    for k in ('Holes','Try it','Rules','Release'):
        tab(q,k); q.wait_for_timeout(250)
        if k=='Release': q.click('role=button[name="Check the rules"]'); idle(q); q.wait_for_timeout(300)
        ok.append(fits(q)); con+=q.evaluate(CON); lab+=q.evaluate(LAB); snap(h,'p%d%s_%s'%(width,'d' if dark else '',k.replace(' ','')))
    check('RP12',all(ok),(width,ok)); check('RP12',not con,con); check('RP12',not lab,lab)
# the keyboard alone: from the list to a settled tab
h,q=page(); q.wait_for_selector('.list'); q.focus('.list button'); h.keyboard.press('Enter'); q.wait_for_selector('#panel'); idle(q); q.focus('role=tab[name="Holes"]'); h.keyboard.press('ArrowRight'); idle(q); q.wait_for_selector('form'); check('RP12',q.evaluate("document.activeElement.id")=='tab-try',q.evaluate("document.activeElement.outerHTML")[:200])
b.close(); p.stop(); print('PAGE %d checks, %d failed'%(n,bad))
