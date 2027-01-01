#!/usr/bin/env python3
"""layout_check.py -- the pages of a derived app keep the rules of LAYOUT.md.

    python3 tests/layout_check.py APPFOLDER [browser]

APPFOLDER holds app.py and is derived from examples/guarded_shop.p42.  The pages
are called with no socket, as the owner and as a customer.  With "browser" they
are also drawn by Chromium (playwright) at 320, 390 and 1280 points, and measured.
Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 Jan 2027."""
import io, os, re, sys, threading
from html.parser import HTMLParser
from urllib.parse import urlencode

sys.dont_write_bytecode = True
folder = os.path.abspath(sys.argv[1])
sys.path.insert(0, folder)
import app, look, signin

faults = []


def check(ok, what):
    global checks
    checks += 1
    if not ok:
        faults.append(what)


checks = 0
lists = app.lists_of(path=':memory:')
P, C, O, I = (lists[name] for name in ('products', 'customers', 'orders', 'order products'))
for name, price, stock in (('Lavender candle', 9.5, 5), ('Oat soap', 4.25, 5), ('A very long name of a gift set for wi', 24, 0)):
    number = P.add(name, price)
    if stock:
        P.act(number, 'restock', stock)
C.add('Ann Archer', 'ann@x.org')
C.add('Bob Byre', 'bob@x.org')
for who, note in ((1, 'Leave it next door'), (2, ''), (1, 'n' * 100)):
    number = O.add(who, note)
    I.add(number, 2, 1)
O.act(1, 'pay')
people = signin.Accounts(lists, path=':memory:', rounds=1000)
people.add('boss', 'shop owner', 'boss password 1')
people.add('ann@x.org', 'customer', 'ann password 1', 1)
site = app.make_site(lists, people)


class Read(HTMLParser):
    """The inputs, the forms and the plain facts of a page."""

    def __init__(self, text):
        super().__init__()
        self.inputs, self.forms, self.labels, self.styles, self.seen = [], [], 0, 0, []
        self.feed(text)

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        self.seen.append(tag)
        self.styles += 'style' in attrs or 'size' in attrs or 'width' in attrs
        if tag == 'label':
            self.labels += 1
        if tag == 'form':
            self.forms.append((attrs.get('action'), attrs.get('method'), {}))
        if tag in ('input', 'select', 'textarea') and attrs.get('type') != 'hidden':
            self.inputs.append((attrs, self.labels > 0 or 'aria-label' in attrs))
        if tag == 'input' and self.forms:
            self.forms[-1][2][attrs.get('name')] = attrs.get('value') or attrs.get('min') or '1'

    def handle_endtag(self, tag):
        if tag == 'label':
            self.labels -= 1


def call(method, path, form=None, cookie='', query=''):
    body = urlencode(form or {}).encode()
    seen = {}
    text = b''.join(site({'REQUEST_METHOD': method, 'PATH_INFO': path, 'QUERY_STRING': query, 'CONTENT_LENGTH': str(len(body)),
                          'wsgi.input': io.BytesIO(body), 'HTTP_COOKIE': 'signin=' + cookie},
                         lambda status, headers: seen.update(status=status[:3], headers=headers))).decode()
    return seen['status'], text, dict(seen['headers'])


css = look.STYLE
for part in ('nav a {', 'input, select, textarea {', 'button, .button {', '.show a {', 'details.add summary {'):
    rule = css[css.index(part):]
    check('min-height: 44px' in rule[:rule.index('}')], 'rule 3: 44 points high: ' + part)
check('font: 16px' in css and 'prefers-color-scheme: dark' in css and ':focus-visible' in css, 'rules 3 and 14: the size of the text, dark, the keyboard')

cookies = {}
for who, password in (('boss', 'boss password 1'), ('ann@x.org', 'ann password 1')):
    cookie = people.log_on(who, password)
    cookies[who] = cookie
    for address, name, module in app.PAGES:
        place = '/' + address + '/'
        status, text, headers = call('GET', place, cookie=cookie)
        if status != '200':
            continue
        page = Read(text)
        at = who + ' ' + place + ' '
        check('width=device-width' in text and page.seen.count('h1') == 1, at + 'rule 1: made for a phone, with one heading')
        check(page.styles == 0, at + 'rule 2: no width of its own')
        check(all(labelled for attrs, labelled in page.inputs), at + 'rule 4: every input has a label')
        check('<script' not in text, at + 'rule 14: no script')
        check(not re.search(r'>\d+\.\d<', text), at + 'rule 13: money has two decimals')
        # rule 9: every button of an action does something
        tried = set()
        while True:
            page = Read(call('GET', place, cookie=cookie)[1])
            left = [form for action, method, form in page.forms if action == place + 'act' and (form['number'], form['action']) not in tried]
            if not left:
                break
            form = left[0]
            tried.add((form['number'], form['action']))
            status, text, headers = call('POST', place + 'act', form, cookie)
            check(status == '303', at + 'rule 9: the button ' + form['action'] + ' of ' + form['number'] + ' is refused')
            call('GET', place, cookie=cookie)
cookie = cookies['ann@x.org']
status, text, headers = call('GET', '/orders/', cookie=cookie)
check('Bob' not in text and 'Customer' not in text, 'rule 7: an order of hers does not say that it is hers')
token = Read(text).forms[0][2]['token']
was = O.count()
status, text, headers = call('POST', '/orders/add', {'token': token, 'note': 'once'}, cookie)
check(status == '303' and O.count() == was + 1, 'rule 12: after a form the page is loaded anew')
first, again = call('GET', '/orders/', cookie=cookie)[1], call('GET', '/orders/', cookie=cookie)[1]
check('class="said"' in first and 'class="said"' not in again and O.count() == was + 1, 'rule 12: what was done is said once')
status, text, headers = call('GET', '/orders/', cookie=cookie)
check('class="parts"' in text and 'Oat soap' in text, 'rule 8: the lines of an order stand inside it, by name, also when the product is no longer shown')
P._run("UPDATE products SET stock = 5 WHERE number < 3")
status, text, headers = call('GET', '/order_products/', cookie=cookie, query='orders=%d' % max(n for n, held in O.all()))
check('<option value="2">Oat soap</option>' in text and 'A very long name' not in text, 'rules 7 and 9: a product is picked by name, and one that is out is not offered')
status, text, headers = call('POST', '/order_products/add', {'token': token, 'owner': 1, 'owner2': 2, 'quantity': 99}, cookie)
check(status == '200' and 'class="said no"' in text and 'value="99"' in text and '<details class="add" open>' in text, 'rules 5 and 11: a refusal is said, and the form holds what was typed')

if 'browser' in sys.argv[2:]:
    from wsgiref.simple_server import WSGIRequestHandler, make_server
    from playwright.sync_api import sync_playwright

    class Quiet(WSGIRequestHandler):
        def log_message(self, *words):
            pass
    box, ready = {}, threading.Event()

    def serve():
        # a database in memory belongs to one thread: the same things again, in a file
        import tempfile
        place = os.path.join(tempfile.mkdtemp(), 'shop.db')
        mine = app.lists_of(path=place)
        for name, price in (('Lavender candle', 9.5), ('A very long name of a gift set for wi', 24)):
            mine['products'].act(mine['products'].add(name, price), 'restock', 5)
        mine['customers'].add('Ann Archer', 'a.very.long.address.of.ann.archer@example.org')
        mine['order products'].add(mine['orders'].add(1, 'n' * 100), 1, 2)
        accounts = signin.Accounts(mine, path=place, rounds=1000)
        accounts.add('boss', 'shop owner', 'boss password 1')
        with make_server('127.0.0.1', 0, app.make_site(mine, accounts), handler_class=Quiet) as server:
            box['port'] = server.server_port
            ready.set()
            server.serve_forever()
    threading.Thread(target=serve, daemon=True).start()
    ready.wait(20)
    base = 'http://127.0.0.1:%d' % box['port']
    low = """[...document.querySelectorAll('button, select, input, nav a, .show a, summary, .button')].filter(e => {
        const r = e.getBoundingClientRect(); return r.height > 0 && r.height < 43.5 }).map(e => e.outerHTML.slice(0, 60))"""
    with sync_playwright() as play:
        browser = play.chromium.launch(args=['--no-sandbox', '--no-proxy-server'])
        for width in (320, 390, 1280):
            context = browser.new_context(viewport={'width': width, 'height': 800}, is_mobile=width < 800, has_touch=width < 800)
            tab = context.new_page()
            tab.goto(base + '/')
            tab.fill('input[name=name]', 'boss')
            tab.fill('input[name=password]', 'boss password 1')
            tab.click('button.main')
            tab.wait_for_selector('nav')
            for address, name, module in app.PAGES:
                tab.goto(base + '/' + address + '/')
                tab.evaluate("document.querySelectorAll('details').forEach(d => d.open = true)")
                wide = tab.evaluate('document.documentElement.scrollWidth')
                check(wide <= width, 'rule 2: %s is %d wide on a screen of %d' % (address, wide, width))
                small = tab.evaluate(low)
                check(not small, 'rule 3: %s at %d has small targets: %s' % (address, width, small))
            context.close()
        browser.close()

for fault in faults:
    print('FAULT', fault)
print('%d checks of the layout, %d faults' % (checks, len(faults)))
sys.exit(1 if faults else 0)
