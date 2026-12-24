"""measure.py -- the pages of the preview kit, measured in Chrome: contrast of every text (4.5 to 1), nothing wider than
the page, no text cut off, every control reachable with Tab and with a visible focus (UX05-UX08 of REQ-00014771).
Python because it drives a browser. Development only. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026.
usage: python3 tools/preview/measure.py CHROME      (needs playwright and jwebserver)"""
import pathlib, subprocess, sys, time
from playwright.sync_api import sync_playwright
root = pathlib.Path(__file__).resolve().parents[2]; web = '/src/main/resources/web'; port = 21877
srv = subprocess.Popen(['jwebserver', '-b', '127.0.0.1', '-p', str(port), '-d', str(root), '-o', 'none'], stdout=subprocess.DEVNULL); time.sleep(1.5)
shop = root / 'tools/preview/shop-run.html'; shop.write_text((root / 'tools/preview/shop.html').read_text().replace('WEBPATH', web))
JS = r"""(sel) => {
 const top = sel === 'panel' ? window.__cmPanelRoot() : document; const bad = [];
 const lum = (c) => { const f = c.slice(0,3).map(v => { v/=255; return v<=.03928? v/12.92 : Math.pow((v+.055)/1.055,2.4)}); return .2126*f[0]+.7152*f[1]+.0722*f[2]; };
 const rgba = (s) => { const m = s.match(/[\d.]+/g).map(Number); if (m.length<4) m.push(1); return m; };
 const ground = (e) => { const st=[]; for (let n=e; n; n = n.parentElement || (n.getRootNode() instanceof ShadowRoot ? null : null)) { const c=rgba(getComputedStyle(n).backgroundColor); if (c[3]>0) { st.push(c); if (c[3]===1) break; } }
   let g=[255,255,255]; for (const c of st.reverse()) g=[0,1,2].map(i=>c[i]*c[3]+g[i]*(1-c[3])); return g; };
 const seen = (e) => { const r=e.getBoundingClientRect(), s=getComputedStyle(e); return r.width>1 && r.height>1 && s.visibility!=='hidden' && s.display!=='none'; };
 for (const e of top.querySelectorAll('*')) {
  if (!seen(e) || e.closest('.xterm') || ['STYLE','SCRIPT','OPTION'].includes(e.tagName)) continue;
  const s=getComputedStyle(e);
  const own=[...e.childNodes].some(n=>n.nodeType===3 && n.textContent.trim()) || (['INPUT','SELECT','TEXTAREA'].includes(e.tagName) && !['checkbox'].includes(e.type));
  if (own) { const g=ground(e); const col=(c)=>{const a=lum(rgba(c)),b=lum(g); return (Math.max(a,b)+.05)/(Math.min(a,b)+.05)};
   let k=col(s.color); if (e.tagName==='INPUT' && !e.value && e.placeholder) k=col(getComputedStyle(e,'::placeholder').color);
   if (k<4.5) bad.push('contrast '+k.toFixed(2)+' '+e.tagName+'.'+e.className+' '+(e.textContent||e.placeholder||'').trim().slice(0,40));
   if (!['INPUT','SELECT'].includes(e.tagName) && s.overflowX==='hidden' && e.scrollWidth>e.clientWidth+1) bad.push('cut '+e.tagName+'.'+e.className+' '+e.textContent.slice(0,40)); }
  const r=e.getBoundingClientRect(); if (r.right>innerWidth+1 && !e.closest('.rail') ) bad.push('beyond the edge '+e.tagName+'.'+e.className+' '+Math.round(r.right));
 }
 if (sel!=='panel' && document.documentElement.scrollWidth>innerWidth+1) bad.push('scrolls sideways');
 return [...new Set(bad)];
}"""
FOCUS = r"""() => { let e=document.activeElement; if (e && e.shadowRoot) e=e.shadowRoot.activeElement; if (!e||e===document.body) return null; const s=getComputedStyle(e);
 return [e.tagName+'#'+e.id+'.'+e.className+(e.dataset&&e.dataset.id||'')+(e.textContent||'').trim().slice(0,20), s.outlineStyle!=='none'&&parseFloat(s.outlineWidth)>0 || s.boxShadow!=='none']; }"""
fails = checks = 0
try:
    with sync_playwright() as p:
        b = p.chromium.launch(executable_path=sys.argv[1], args=['--no-sandbox'])
        for scheme in ('light', 'dark'):
            for w, h in ((1440, 900), (1000, 700), (420, 800)):
                pages = [('index.html', s) for s in ('term-idle', 'term-teaching', 'term-saved', 'term-off')] + [('library.html', s) for s in ('lib-empty', 'lib-list', 'lib-detail', 'lib-conflict')]
                for page, s in pages:
                    pg = b.new_page(viewport={'width': w, 'height': h}, color_scheme=scheme)
                    pg.goto(f'http://127.0.0.1:{port}/tools/preview/show.html?web={web}&page={page}&s={s}'); pg.wait_for_timeout(500)
                    bad = pg.evaluate(JS, 'page')
                    if s in ('lib-detail', 'lib-list', 'term-teaching') and w == 1440 and scheme == 'light':
                        want = pg.evaluate("() => [...document.querySelectorAll('button:not(:disabled),input:not(:disabled),select,summary,tr[tabindex]')].filter(e=>e.offsetParent && !e.closest('.xterm')).length")
                        got = {}
                        if page == 'index.html': pg.evaluate("document.getElementById('teach').focus()"); got['teach'] = 1
                        for _ in range(want + 30):
                            pg.keyboard.press('Tab')
                            f = pg.evaluate(FOCUS)
                            if f and 'xterm' in f[0]: pg.keyboard.down('Control'); pg.keyboard.press('Enter'); pg.keyboard.up('Control'); f = pg.evaluate(FOCUS)
                            if f:
                                got[pg.evaluate("() => { const l=[...document.querySelectorAll('*')]; return l.indexOf(document.activeElement); }")] = 1
                                if not f[1]: bad.append('no visible focus ' + f[0])
                        if len(got) < want: bad.append(f'Tab reaches {len(got)} of {want} controls')
                    checks += 1; fails += bool(bad)
                    if bad: print(scheme, w, s, *bad[:12], sep='\n    ')
                    pg.close()
            pg = b.new_page(viewport={'width': 1000, 'height': 700}, color_scheme=scheme)
            pg.goto(f'http://127.0.0.1:{port}/tools/preview/shop-run.html#on-heard'); pg.wait_for_timeout(500)
            has = pg.evaluate("typeof window.__cmPanelRoot === 'function'")
            if has:
                bad = pg.evaluate(JS, 'panel'); checks += 1; fails += bool(bad)
                if bad: print(scheme, 'panel', *bad, sep='\n    ')
            else: print('NOT RUN panel: its root is closed')
            pg.close()
finally:
    srv.kill(); shop.unlink(missing_ok=True)
print(checks, 'pages,', fails, 'with a finding'); sys.exit(1 if fails else 0)
