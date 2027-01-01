"""browser.py URL SHOTDIR - the page in a real browser, by mouse and keyboard only.  Architecture: Tom Dyer.  Claude (Opus 5.6)
Everything but 127.0.0.1 is refused by the browser itself, so a test can never reach a live site."""
import sys,time
from playwright.sync_api import sync_playwright
url,shots=sys.argv[1:3]; n=bad=0
def ck(what,ok,why=''):
    global n,bad; n+=1; bad+=not ok; print(('   ok    ' if ok else '   FAILED ')+what+('' if ok else ' | '+str(why)[:400]),flush=True)
with sync_playwright() as p:
    b=p.chromium.launch(args=['--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1']); g=b.new_page(viewport={'width':1360,'height':860}); err=[]
    g.on('pageerror',lambda e:err.append(str(e))); g.on('console',lambda m:err.append(m.text) if m.type=='error' else None)
    g.goto(url); g.wait_for_selector('#empty h2'); g.screenshot(path=shots+'/1_empty.png')
    def until(js,secs=30):      # the page forbids eval, so the browser's own waiting cannot be used
        for _ in range(secs*5):
            if g.evaluate(js): return True
            g.wait_for_timeout(200)
        return False
    def drag(sel,x,y):
        q=g.locator(sel).bounding_box(); r=g.locator('#board').bounding_box(); g.mouse.move(q['x']+20,q['y']+15); g.mouse.down(); g.mouse.move(r['x']+x-30,r['y']+y,steps=6); g.mouse.move(r['x']+x,r['y']+y,steps=3); g.mouse.up(); g.wait_for_timeout(500)
    names=lambda:[e.get_attribute('data-n') for e in g.locator('.t').all()]
    drag('[data-k=switch]',300,80); drag('[data-k=linux]',120,320); drag('[data-k=as400]',340,330); drag('[data-k=terminal]',560,320)
    ck('B10 four things are dragged to the board',names()==['SW1','LINUX1','OS41','PC1'],names()); ck('each has its cable',g.locator('#wires path.hit').count()==3,g.locator('#wires path.hit').count())
    g.locator('[data-k=windows]').click(); g.wait_for_timeout(500); ck('a click places one too','WIN1' in names(),names())
    g.locator('.t[data-n=WIN1]').click(); g.get_by_role('button',name='Remove').click(); g.wait_for_timeout(500); ck('and it is taken away again','WIN1' not in names(),names())
    g.locator('#undo').click(); g.wait_for_timeout(500); ck('undo brings it back','WIN1' in names(),names())
    drag('[data-k=switch]',620,80); ck('a second switch comes with a trunk',g.locator('#wires path.hit').count()==5,g.locator('#wires path.hit').count())
    q=g.locator('.t[data-n=PC1] .plug').bounding_box(); t=g.locator('.t[data-n=SW2]').bounding_box(); g.mouse.move(q['x']+11,q['y']+11); g.mouse.down(); g.mouse.move(t['x']+60,t['y']+50,steps=8); g.mouse.up(); g.wait_for_timeout(600)
    g.locator('.t[data-n=PC1]').click(); ck('a cable is drawn to the other switch',g.locator('#side').inner_text().find('SW2 port')>0,g.locator('#side').inner_text())
    q=g.locator('.t[data-n=PC1]').bounding_box(); g.mouse.move(q['x']+60,q['y']+60); g.mouse.down(); g.mouse.move(q['x']+330,q['y']+60,steps=6); g.mouse.up(); g.wait_for_timeout(700); ck('a machine is moved',g.locator('.t[data-n=PC1]').bounding_box()['x']>q['x']+250)
    g.screenshot(path=shots+'/2_drawn.png')
    g.locator('#power').click(); g.wait_for_selector('.lamp.up',timeout=60000); ck('switched on',True)
    g.locator('.t[data-n=LINUX1]').click(); g.wait_for_selector('.line input'); g.keyboard.type('ping -c 1 10.0.10.11'); g.keyboard.press('Enter'); until("document.querySelector('#panes').innerText.includes('packet loss')",30); ck('B10 bash on Linux reaches the AS/400',' 0% packet loss' in g.locator('#panes').inner_text(),g.locator('#panes').inner_text())
    g.locator('.t[data-n=PC1]').click(); g.get_by_role('button',name='Connect').click(); g.wait_for_selector('.crt input'); ck('the sign on screen has its fields',g.locator('.crt input').count()==5 and g.locator('.crt input[type=password]').count()==1,g.locator('.crt input').count())
    g.keyboard.type('QSECOFR'); g.keyboard.press('Tab'); g.keyboard.type('SESAME'); g.screenshot(path=shots+'/3_signon.png'); g.keyboard.press('Enter'); until("document.querySelector('.crt')?.innerText.includes('Main Menu')",20); ck('B10 signed on by the keyboard',True)
    g.keyboard.type('WRKACTJOB'); g.keyboard.press('Enter'); g.wait_for_timeout(1500); ck('a command there','Work with Active Jobs' in g.locator('.crt').inner_text(),g.locator('.crt').inner_text()); g.screenshot(path=shots+'/4_running.png')
    c=g.evaluate("(()=>{const e=document.querySelector('path.hit[data-c=PC1]'),p=e.getPointAtLength(e.getTotalLength()*.5),m=e.getScreenCTM();return[p.x+m.e,p.y+m.f]})()"); g.mouse.click(*c); g.get_by_role('button',name='Pull it out').click(); g.wait_for_timeout(800); ck('the cable is out',g.locator('#wires .x').count()==1); g.locator('.crt').click(); g.keyboard.press('F3'); g.wait_for_timeout(4500); ck('and the terminal feels it','The line is gone' in g.locator('#panes').inner_text(),g.locator('#panes').inner_text()); g.screenshot(path=shots+'/5_cut.png')
    g.locator('#rewind').click(); g.wait_for_timeout(200); until("document.querySelectorAll('#wires .x').length===0",40); ck('rewound: the cable is in',True)
    g.locator('#power').click(); until("document.querySelector('#lamp').textContent==='Off'",30); ck('switched off, and the drawing is still there',len(names())==6,names())
    g.set_viewport_size({'width':420,'height':860}); g.wait_for_timeout(400); g.screenshot(path=shots+'/6_phone.png'); ck('a telephone does not scroll sideways',g.evaluate('document.documentElement.scrollWidth')<=420,g.evaluate('document.documentElement.scrollWidth'))
    ck('no error in the page',not err,err); b.close()
print(f'{n-bad} of {n} passed'); sys.exit(bad>0)
