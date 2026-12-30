#!/usr/bin/env python3
"""chrome.py BOOK HOME PICTURES -- UNDO COMMAND... - plays the finished manual in a second browser, by the words that a reader has, and takes pictures.
Architecture: Tom Dyer. Code: Claude (Opus 5.6). A task that fails here is marked FAILED in the book, so that no printer prints it: two browsers must agree. Python because Playwright is; it reads only the book."""
import json, os, re, subprocess, sys
from playwright.sync_api import sync_playwright
book, home, pics = json.load(open(sys.argv[1])), sys.argv[2], sys.argv[3]; undo = sys.argv[5:]; os.makedirs(pics, exist_ok=True)
topic = {t['title']: t for t in book['topics']}; good = 0; bad = []
def name(t, i): return re.sub(r'["]', '', t.lower().replace(' ', '-').replace("'", '-')) + f'-{i}.png'
def play(p, t, shots):
    for n in t['needs']: play(p, topic[n], False)
    for i, s in enumerate(t['steps'], 1):
        v, label, near = s['verb'], s['label'], s['near']; asks = i < len(t['steps']) and t['steps'][i]['verb'] == 'answer'
        root = p
        if v == 'open': p.goto(home)
        elif v in ('type', 'choose'):
            c = p.get_by_label(label, exact=True); c.fill(s['value']) if v == 'type' else c.select_option(label=s['value'])
        elif v == 'click':
            c = p.get_by_role('button', name=label).or_(p.get_by_role('link', name=label))
            if near:
                at = p.get_by_text(near, exact=False).first.element_handle()
                c = next(x for x in c.element_handles() if at.evaluate('(a, b) => !!(a.compareDocumentPosition(b) & 4)', x))
            else: c = c.first
            if asks:
                said = []; yes = t['steps'][i]['value'].lower() == 'yes'
                p.once('dialog', lambda d: (said.append(d.message), d.accept() if yes else d.dismiss())); c.click(); p.wait_for_load_state()
                for w in s['see']: assert any(w in x for x in said), f'the question does not say "{w}"'
                continue
            c.click(); p.wait_for_load_state()
        for w in s['see']:
            body = ' '.join((p.inner_text('body') + ' ' + ' '.join(x.input_value() for x in p.locator('input:not([type=hidden]),textarea').all())).split()); assert w in body, f'step {i} of "{t["title"]}": no "{w}"'
        if shots and s['see']: p.screenshot(path=os.path.join(pics, name(t['title'], i)), full_page=True)
with sync_playwright() as pw:
    b = pw.chromium.launch(executable_path=os.environ.get('CHROME', '/usr/bin/google-chrome'), args=['--no-sandbox'])
    for t in book['topics']:
        if t['kind'] != 'task' or t['state'] != 'PROVEN': continue
        subprocess.run(undo, check=True, stdout=subprocess.DEVNULL); c = b.new_context(viewport={'width': 1000, 'height': 760}); p = c.new_page(); p.set_default_timeout(6000)
        try: play(p, t, True); good += 1
        except Exception as e: bad.append(f'{t["title"]}: {str(e)[:200]}'); t['state'], t['why'] = 'FAILED', 'in Chrome: ' + str(e)[:200]
        c.close()
    b.close()
if bad: json.dump(book, open(sys.argv[1], 'w'), ensure_ascii=False, indent=1)   # what the second browser cannot do is not printed
print(f'CHROME {good} of {good + len(bad)} tasks'); [print('  FAILED', x) for x in bad]; sys.exit(bool(bad))
