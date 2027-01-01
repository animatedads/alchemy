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
    # the test sheet (B46): build to the sheet, then a match
    side=lambda:g.locator('#side').inner_text(); pane=lambda:g.locator('#panes').inner_text(); btn=lambda n,w='#side':g.locator(w).get_by_role('button',name=n,exact=True)
    g.locator('#new').click(); g.wait_for_selector('#empty h2'); g.get_by_role('button',name='Build to a test sheet').click(); until("document.querySelectorAll('.t').length===4",20); ck('B46 the call is there to read','stock room' in side(),side())
    g.locator('#power').click(); g.wait_for_selector('.lamp.up',timeout=60000); btn('Run the tests').click(); until("document.querySelector('.results .sum')!==null",60); ck('B46 nothing is built: all fail, and it shows what came','3 failed, 0 passed' in pane() and 'Cannot open database' in pane(),pane())
    g.screenshot(path=shots+'/7_tests.png'); g.locator('.t[data-n=WEB]').click(); g.wait_for_selector('.line input'); g.keyboard.type('echo echo 500 > count.sh'); g.keyboard.press('Enter'); g.wait_for_timeout(900); g.keyboard.type('cat count.sh'); g.keyboard.press('Enter'); g.wait_for_timeout(900)
    btn('Make the last one a check','#panes').click(); d=g.locator('#box'); ck('B46 a command becomes a check, filled in',d.locator('input.mono').nth(0).input_value()=='cat count.sh' and d.locator('input.mono').nth(1).input_value()=='echo 500',d.inner_text()); g.keyboard.type('the script is written'); g.screenshot(path=shots+'/8_check.png'); btn('Save','#box').click(); g.wait_for_timeout(600)
    g.locator('#tests').click(); g.wait_for_timeout(300); ck('B46 and it is on the sheet','the script is written' in side(),side()); btn('Run the tests').click(); until("(document.querySelector('.results .sum')?.innerText||'').startsWith('2 failed, 2 passed')",60); ck('B46 what was built passes now','2 failed, 2 passed' in pane(),pane())
    btn('Keep what I built').click(); g.wait_for_selector('#box .ticks'); t=[(x.inner_text().strip(),x.locator('input').is_checked()) for x in g.locator('#box .ticks label').all()]; ck('B46 keep proposes what builds and not what looks',t==[('WEB: echo echo 500 > count.sh',True),('WEB: cat count.sh',False)],t); g.screenshot(path=shots+'/9_keep.png'); btn('Keep','#box').click(); g.wait_for_timeout(700); ck('B46 one step is setup now','1 step is done at each switching on' in side(),side())
    g.locator('#power').click(); until("document.querySelector('#lamp').textContent==='Off'",30); g.locator('#new').click(); g.wait_for_selector('#empty h2'); g.get_by_role('button',name='Match: the blackout').click(); until("document.querySelectorAll('.t').length===6",20); btn('Setup and match').click(); ck('B46 the faults are not shown','(hidden) 1' in g.locator('#box textarea').nth(2).input_value() and 'power off' not in g.locator('#box textarea').nth(2).input_value(),g.locator('#box textarea').nth(2).input_value()); g.screenshot(path=shots+'/10_sheet.png'); btn('Cancel','#box').click()
    g.locator('#power').click(); g.wait_for_selector('.lamp.up',timeout=60000); btn('Begin the match').click(); until("document.querySelector('#side').innerText.includes('End the match')",60); ck('B46 the match has begun',' no power' in g.locator('.t[data-n=CORE1]').inner_text(),side()); btn('Run the tests').click(); until("document.querySelector('.results .sum')!==null",60); ck('B46 three checks fail','3 failed, 3 passed' in pane(),pane()); g.screenshot(path=shots+'/11_match.png')
    g.locator('.t[data-n=NODEB]').click(); btn('Power on').click(); g.wait_for_timeout(900); g.locator('.t[data-n=NODEB]').click(); g.wait_for_selector('.line input')
    for l in ('STRCLUNOD SHOPCLU NODEB','CHGCLUNODE SHOPCLU NODEA *CHGSTS','VRYCFG IASP1 *DEV *ON',"STRTCPIFC '10.0.10.10'"): g.keyboard.type(l); g.keyboard.press('Enter'); until("!document.querySelector('.line input').disabled",20); g.wait_for_timeout(300)
    g.locator('#tests').click(); g.wait_for_timeout(300); btn('Run the tests').click(); until("(document.querySelector('.results .sum')?.innerText||'').includes('won')",60); ck('B46 mended by hand: the match is won','All 6 passed. The match is won.' in pane(),pane()); g.screenshot(path=shots+'/12_won.png')
    btn('End the match').click(); until("!document.querySelector('#side').innerText.includes('End the match')",60); ck('B46 the match is over, and the power is back','no power' not in g.locator('#things').inner_text(),g.locator('#things').inner_text()); g.locator('#power').click(); until("document.querySelector('#lamp').textContent==='Off'",30)
    g.set_viewport_size({'width':420,'height':860}); g.wait_for_timeout(400); g.screenshot(path=shots+'/6_phone.png'); ck('a telephone does not scroll sideways',g.evaluate('document.documentElement.scrollWidth')<=420,g.evaluate('document.documentElement.scrollWidth'))
    ck('no error in the page',not err,err); b.close()
print(f'{n-bad} of {n} passed'); sys.exit(bad>0)
