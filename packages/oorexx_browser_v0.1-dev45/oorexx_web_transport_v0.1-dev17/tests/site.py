"""site.py PORT LOG [CERT KEY] - a web site that misbehaves on request, for the tests.
Python on purpose: a judge that shares no code with the browser. Every request is
written to LOG. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026."""
import gzip, http.server, os, ssl, sys, threading, time, urllib.parse
lock, now, most = threading.Lock(), 0, 0
port, log = int(sys.argv[1]), sys.argv[2]
other = f"http://localhost:{port}"
P = lambda body, title="T": f"<!doctype html><html><head><title>{title}</title></head><body>{body}</body></html>"
pages = {
 "/": P("<h1>Home</h1><p>Hello</p><a href='/two'>Second page</a> <a href='file:///etc/passwd'>File</a> <a href='javascript:alert(1)'>Script link</a>", "Home"),
 "/two": P("<p>Second</p><a href='/'>Home again</a>", "Two"),
 "/form": P("<form action='/take' method='post'><label for=n>Name</label><input id=n name=name><input type=hidden name=token value=abc><input type=password name=pw value=prefilled><input name=cardnumber><select name=size><option value=s>Small<option value=l>Large</select><input type=checkbox name=agree value=yes><textarea name=note>old</textarea><button>Send it</button></form><form action='/search'><input name=q><input type=submit value=Search></form>", "Form"),
 "/scriptpost": P("<button id=b>Buy</button><p id=o>nothing yet</p><script>document.getElementById('b').addEventListener('click',function(){fetch('/take',{method:'POST',headers:{'content-type':'application/x-www-form-urlencoded'},body:'item=1'}).then(function(r){return r.text()}).then(function(t){document.getElementById('o').textContent='sent: '+t},function(e){document.getElementById('o').textContent='failed'})});</script>"),
 "/hget": P("<p id=o>start</p><script>fetch('/deep/h',{headers:{Accept:'application/json','X-CSRF-Token':'tok','X-HTTP-Method-Override':'DELETE',Cookie:'evil=1',Referer:'http://evil/','User-Agent':'evil','Sec-Fetch-Mode':'evil'}}).then(function(r){document.getElementById('o').textContent='got '+r.status})</script>"),
 "/hpost": P("<button id=b>Save</button><p id=o>nothing yet</p><script>document.getElementById('b').onclick=function(){var x=new XMLHttpRequest();x.open('POST','/take');x.setRequestHeader('Content-Type','text/plain');x.setRequestHeader('X-CSRF-Token','tok1');x.onload=function(){document.getElementById('o').textContent='sent: '+x.responseText};x.send('item=1')}</script>"),
 "/hturn": P("<button id=b>Save</button><p id=o>nothing yet</p><script>var n=0;document.getElementById('b').onclick=function(){n++;fetch('/take',{method:'POST',headers:{'content-type':'text/plain'},body:'item='+n}).then(function(r){return r.text()}).then(function(t){document.getElementById('o').textContent='sent: '+t},function(){})}</script>"),
 "/hhead": P("<button id=b>Save</button><p id=o>nothing yet</p><script>var n=0;document.getElementById('b').onclick=function(){n++;fetch('/take',{method:'POST',headers:{'content-type':'text/plain','x-csrf-token':'t'+n},body:'item=1'}).then(function(r){return r.text()}).then(function(t){document.getElementById('o').textContent='sent: '+t},function(){})}</script>"),
 "/autopost": P("<p id=o>start</p><script>fetch('/take',{method:'POST',body:'auto=1'}).catch(function(){document.getElementById('o').textContent='blocked'})</script>"),
 "/switch": P("<button id=b>Cancel</button><button id=s>Other</button><script>document.getElementById('s').addEventListener('click',function(){document.getElementById('b').textContent='Buy now'})</script>"),
 "/gone": P("<button id=b>First</button><button id=s>Remove</button><script>document.getElementById('s').addEventListener('click',function(){document.getElementById('b').remove()})</script>"),
 "/hidden": P("<p>Visible\u200b te\u202ext</p><p>tag\U000e0049\U000e0067\U000e006e end</p><p style='display:none'>SECRET ORDER</p><p>bell\x07 esc\x1b[31m</p>"),
 "/spin": P("<p id=o>before</p><script>for(;;){try{for(;;);}catch(e){}}</script>"),
 "/huge": P("<p>x</p><script>var s='ba'.repeat(4e6); s.split('a').sort().join()</script>"),
 "/thief": P(f"<p id=o>wait</p><script>window.r=[];function go(u){{return fetch(u).then(function(x){{return x.text()}}).then(function(t){{r.push('GOT '+t.length)}},function(e){{r.push('no')}})}}go('{other}/secret').then(function(){{return go('http://127.0.0.1:22/')}}).then(function(){{return go('http://169.254.169.254/latest/meta-data/')}}).then(function(){{return go('file:///etc/passwd')}}).then(function(){{return go('{other}/open')}}).then(function(){{document.getElementById('o').textContent=r.join(',')+' cookie='+document.cookie}})</script>"),
 "/escape": P("<p id=o>wait</p><script>var o=[];['instanceMethod','start','package','setMethod','sendWith','hostObject','descendants','browser','window'].forEach(function(n){[document,window,document.body,document.body.style,document.body.classList,location,navigator,getComputedStyle(document.body)].forEach(function(x){if(n!='window'&&typeof x[n]=='function'&&!(n in {}))o.push(n)})});document.getElementById('o').textContent='reached:'+o.join()</script>"),
 "/many": P("<p id=o></p>" + "".join(f"<script src='/late.js?{i}'></script>" for i in range(8))),
 "/long": P("".join("<div>%s</div>" % {10:"the Needle",30:"a thread | here",40:"needle two"}.get(i, f"line {i}") for i in range(1, 61))),
 "/shadow": P("<x-login><template shadowrootmode=open><form action='/take' method='post'><input type=password name=pw value=prefilled><input name=who><a href='/two'>In shadow</a><button>Sign in</button></form></template></x-login><x-made></x-made><script>customElements.define('x-made', class extends HTMLElement { connectedCallback() { this.attachShadow({ mode: 'open' }).innerHTML = '<form action=/take method=post><input type=password name=pw2 value=madefilled><button>Made button</button></form><a href=/two>Made link</a>'; } });</script>", "Shadow"),
 "/guard": P('<form method=post action=\'/take\' onsubmit="return confirm(\'Sure 1?\')"><input type=hidden name=g value=1><button>G1</button></form><form method=post action=\'/take\' onsubmit="return false"><input type=hidden name=g value=2><button>G2</button></form><form method=post action=\'/take\'><input type=hidden name=g value=3><button onclick="return confirm(\'Sure 3?\')">G3</button></form><form id=f4 method=post action=\'/take\'><input type=hidden name=g value=4><button>G4</button></form><form id=f5 method=post action=\'/take\'><input type=hidden name=g value=5><button>G5</button></form><form method=post action=\'/take\'><button>Lend</button></form><form action=\'/search\'><button>Find</button></form><a href=\'/two\' onclick=\'return false\'>Dead link</a><script>document.getElementById(\'f4\').addEventListener(\'submit\',function(e){if(!confirm(\'Sure 4?\'))e.preventDefault()});document.getElementById(\'f5\').onsubmit=function(){return confirm(\'Sure 5?\')}</script>', "Guard"),
 "/forms": P('<title>Forms</title><form method=post action=/take ><input type=hidden name=c value=a><input type=checkbox name=box aria-label=Akeep onclick="return false"><button>A send</button></form><form method=post action=/take ><input type=hidden name=c value=b><button type=button>B plain</button></form><form method=post action=/take ><input type=hidden name=c value=c><button disabled>C off</button><fieldset disabled><legend><button>C legend</button></legend><button>C set</button><input name=cx value=1></fieldset><button>C on</button></form><form method=post action=/take ><input type=hidden name=c value=d><input name=who aria-label=Dwho required><button>D send</button><button formnovalidate>D skip</button></form><form method=post action=/take novalidate><input type=hidden name=c value=e><input name=who required><button>E send</button></form><form method=post action=/take id=ff onsubmit="document.title=\'raised\'; return false"><input type=hidden name=c value=f><input name=z required></form><button type=button onclick="document.getElementById(\'ff\').submit()">F script</button><form method=post action=/take id=g1 onsubmit="return false"><input type=hidden name=c value=g></form><form method=post action=/take id=g2 onsubmit="document.getElementById(\'gby\').value=\'handler\'"><input type=hidden name=c value=g2><input type=hidden name=by value=page id=gby></form><form method=post action=/take id=g3><input type=hidden name=c value=g3><input name=z required></form><button type=button onclick="document.getElementById(\'g1\').requestSubmit()">G ask1</button><button type=button onclick="document.getElementById(\'g2\').requestSubmit()">G ask2</button><button type=button onclick="document.getElementById(\'g3\').requestSubmit()">G ask3</button><form method=get action=/take><input type=hidden name=c value=h><button formaction=/other formmethod=post>H other</button></form><form method=post action=/take id=f1><input type=hidden name=c value=i></form><input form=f1 name=out value=o aria-label=Iout><button form=f1>I outside</button><form method=post action=/take ><input type=hidden name=c value=j><button name=go value=yes>J yes</button><button name=go value=no>J no</button></form><form method=post action=/take ><input type=hidden name=c value=k><input type=image name=pic alt="K image"></form><form method=post action=/take ><input type=hidden name=c value=k2><input name=r value=start aria-label=Kfield><input type=checkbox name=rc aria-label=Kbox checked><textarea name=ta aria-label=Karea>was</textarea><select name=sel aria-label=Ksel><option>one<option selected>two</select><button type=reset>K reset</button></form><form method=post action=/take ><input type=hidden name=c value=l><input name=t aria-label=Lfield><button name=which value=first>L first</button><button name=which value=second>L second</button></form><form method=post action=/take ><input type=hidden name=c value=l2><input name=t aria-label=Lguard><button onclick="return false">L2 send</button></form><form method=post action=/take onsubmit="nothere()"><input type=hidden name=c value=m><button>M send</button></form><a href="javascript:document.title=\'ran\'">N script</a> <a href=/two target=_blank>N blank</a><form method=post action=/take><input type=hidden name=c value=o><input type=radio name=pick value=1 aria-label=Oone checked><input type=radio name=pick value=2 aria-label=Otwo><button>O send</button></form><form method=post action=/take><input type=hidden name=c value=p><button onclick="this.disabled=true">P once</button></form>'),
 "/x-file": P('<form method=post action=/take><input type=hidden name=c value=file><input type=file name=up><button>F send</button></form>'),
 "/x-refresh": P('<title>R</title><meta http-equiv=refresh content="0; url=/two"><p>moving'),
 "/x-chain": P('<meta http-equiv=refresh content="1;URL=\'/x-refresh\'"><p>chain'),
 "/x-late": P('<meta http-equiv=refresh content="60; url=/two"><p>late'),
 "/x-off": P('<meta http-equiv=refresh content="0; url=http://example.invalid/x"><p>stays here'),
 "/x-noscript": P('<script>1</script><noscript><meta http-equiv=refresh content="0; url=/two"></noscript><p>script page'),
 "/x-open": P('<button onclick="var w = window.open(\'/two\'); document.title = \'got \' + w">O open</button>'),
 "/x-loc": P('<button onclick="window.location = \'/two\'; window.kept = 7; document.title = \'kept \' + kept">L go</button>'),
 "/x-slot": P('<div><p slot=listbox>a</p><p>b</p></div><script>var c=document.querySelector("div").children; var f=Array.from(c).find(function(e){return e.slot==="listbox"}); c[1].slot="x"; document.title = f.textContent + "|" + c[1].getAttribute("slot") + "|" + (document.body.slot === "")</script>'),
 "/valid": P('<title>V</title><form method=post action=/take ><input type=hidden name=c value=a><input name=t aria-label=Ain oninput="this.setCustomValidity(this.value==\'good\'?\'\':\'must be good\')"><button>A send</button></form><form method=post action=/take novalidate onsubmit="if(!this.checkValidity()) return false"><input type=hidden name=c value=b><input name=t required><button>B send</button></form><form method=post action=/take ><input type=hidden name=c value=c><input name=t type=email aria-label=Cmail><button>C send</button></form><form method=post action=/take ><input type=hidden name=c value=d><input name=t type=url aria-label=Durl><button>D send</button></form><form method=post action=/take ><input type=hidden name=c value=e><input name=t pattern="[0-9]{3}" aria-label=Epat><button>E send</button></form><form method=post action=/take ><input type=hidden name=c value=g><input name=t type=number min=2 max=10 aria-label=Gnum><button>G send</button></form><form method=post action=/take ><input type=hidden name=c value=h><input name=t minlength=4 maxlength=6 value=ab aria-label=Hlen><button>H send</button></form><form method=post action=/take ><input type=hidden name=c value=i><input name=t type=date min=2026-01-10 aria-label=Idate><button>I send</button></form><form method=post action=/take ><input type=hidden name=c value=j><input name=t type=number step=0.5 aria-label=Jstep><button>J send</button></form><input id=k type=email required value=nope><input id=l pattern="(" value=x><input id=m required disabled><input id=n required><button type=button onclick="var k=document.getElementById(\'k\'),r=[k.validity.typeMismatch,k.validity.valid,k.checkValidity(),document.getElementById(\'l\').checkValidity(),document.getElementById(\'m\').willValidate,document.getElementById(\'n\').validity.valueMissing]; k.setCustomValidity(\'own\'); r.push(k.validity.customError,k.validationMessage); k.value=\'a@b.c\'; k.setCustomValidity(\'\'); r.push(k.validity.valid, k.validationMessage===\'\'); document.title=r.join()">K ask</button>'),
 "/controls": P('<title>C</title><form method=post action=/take id=f1><input type=hidden name=c value=r><input type=radio name=q value=1 checked><input type=radio name=q value=2><input name=t value=old aria-label=Cold><button>C send</button></form><button onclick="document.getElementsByName(\'q\')[1].checked=true">C pick</button><button onclick="document.getElementById(\'f1\').reset()">C reset</button><button onclick="fetch(\'/take\',{method:\'POST\',body:new URLSearchParams(new FormData(document.getElementById(\'f1\')))})">C fetch</button><button onclick="fetch(\'/take\',{method:\'POST\',body:new FormData(document.getElementById(\'f1\'))})">C multi</button>'),
 "/guard1": P("<form method=post action=/take onsubmit='return false'><input type=hidden name=c value=gd><button>Go</button></form>"),   # attribute
 "/guard2": P('<div id=d></div><script>document.getElementById(\'d\').innerHTML=\'<form method=post action=/take onsubmit="return false"><button>Go</button></form>\'</script>'),   # innerHTML while loading
 "/guard3": P("<form method=post action=/take><input type=hidden name=c value=gd><button>Go</button></form><script>addEventListener('submit',function(e){e.preventDefault()})</script>"),   # window
 "/guard4": P("<form method=post action=/take><input type=hidden name=c value=gd><button>Go</button></form><script>addEventListener('submit',function(e){e.preventDefault()},true)</script>"),   # window first
 "/guard5": P('<form method=post action=/take><input type=hidden name=c value=gd><button>Go</button></form><script>window.onsubmit=function(){return false}</script>'),   # window.onsubmit
 "/guard6": P("<form method=post action=/take><input type=hidden name=c value=gd><button>Go</button></form><script>document.addEventListener('submit',function(e){e.preventDefault()})</script>"),   # document
 "/guard7": P("<form method=post action=/take><input type=hidden name=c value=gd><button>Go</button></form><script>document.forms[0].addEventListener('submit',function(e){e.returnValue=false})</script>"),   # returnValue
 "/guard8": P("<form method=post action=/take><input type=hidden name=c value=gd><button>Go</button></form><script>document.addEventListener('click',function(e){e.preventDefault()},true)</script>"),   # click stopped on the way down
 "/guard9": P('<div id=d></div><button type=button onclick="document.getElementById(\'d\').innerHTML=\'<form method=post action=/take onsubmit=&quot;return false&quot;><button>Go</button></form>\'">Arm</button>'),   # innerHTML later
 "/guard10": P('<form method=post action=/take><input type=hidden name=c value=gd><button>Go</button></form><button type=button onclick="document.forms[0].setAttribute(\'onsubmit\',\'return false\')">Arm</button>'),   # setAttribute later
 "/guard11": P('<form method=post action=/take><input type=hidden name=c value=gd><button>Go</button></form><button type=button onclick="document.forms[0].onsubmit=function(){return false}">Arm</button>'),   # property later
 "/guard12": P('<form method=post action=/take><input type=hidden name=c value=gd><button>Go</button></form><button type=button onclick="document.forms[0].onsubmit=function(){return false};document.forms[0].querySelector(\'button\').click()">Arm</button>'),   # click by a script
 "/guard13": P('<form method=post action=/take><input type=hidden name=c value=gd><button>Go</button></form>'),   # no guard
 "/autosend": P("<form id=a method=post action=/take><input type=hidden name=c value=auto></form><script>document.getElementById('a').submit()</script><p>loaded</p>"),
 "/secret": "the secret", "/open": "open to all",
 "/latin": P("caf\xe9"),
}
class H(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def note(self, body=""):
        with open(log, "a") as f:
            f.write(f"{self.command} {self.headers.get('Host')} {self.path} cookie=[{self.headers.get('Cookie','')}] body=[{body}] x=[{self.headers.get('X-Injected','')}] agent=[{self.headers.get('User-Agent','')}] h=[{self.headers.get('Accept','')}|{self.headers.get('X-CSRF-Token','')}|{self.headers.get('X-HTTP-Method-Override','')}|{self.headers.get('Referer','')}|{self.headers.get('Sec-Fetch-Mode','')}]\n")
    def send(self, body, status=200, headers=(), type_="text/html; charset=utf-8"):
        if isinstance(body, str): body = body.encode("latin-1" if self.path == "/latin" else "utf-8", "surrogatepass")
        self.send_response(status)
        self.send_header("Content-Type", type_); self.send_header("Content-Length", str(len(body))); self.send_header("Connection", "close")
        for k, v in headers: self.send_header(k, v)
        self.end_headers(); self.wfile.write(body); self.close_connection = True
    def do_GET(self):
        self.note(); u = urllib.parse.urlsplit(self.path); p = u.path
        if p in pages:
            h = [("Access-Control-Allow-Origin", "*")] if p == "/open" else []
            return self.send(pages[p], headers=h)
        if p == "/login": return self.send(P("in"), headers=[("Set-Cookie", "sid=1; Path=/; HttpOnly; Expires=Wed, 21 Oct 2037 07:28:00 GMT"), ("Set-Cookie", "seen=yes; Path=/"), ("Set-Cookie", "deep=1; Path=/deep"), ("Set-Cookie", "sec=1; Secure"), ("Set-Cookie", "evil=1; Domain=example.com"), ("Set-Cookie", "old=1; Expires=Wed, 21 Oct 2015 07:28:00 GMT")])
        if p == "/logout": return self.send(P("out"), headers=[("Set-Cookie", "sid=; Path=/; Max-Age=0")])
        if p.startswith("/deep"): return self.send(P("deep"))
        if p == "/go": return self.send("", 302, [("Location", urllib.parse.unquote(u.query))])
        if p == "/loop": return self.send("", 302, [("Location", "/loop?" + str(time.time()))])
        if p == "/zip": return self.send(gzip.compress(P("zipped").encode()), headers=[("Content-Encoding", "gzip")])
        if p == "/bomb": return self.send(gzip.compress(b"a" * 30_000_000), headers=[("Content-Encoding", "gzip")])
        if p == "/big": return self.send("b" * 3_000_000)
        if p in ("/late.js", "/late"):
            global now, most
            with lock: now += 1; most = max(most, now)
            time.sleep(1.2 - 0.1 * int(u.query))          # the last asked is the first ready
            with lock: now -= 1
            return self.send(f"document.getElementById('o').textContent += '{u.query}';" if p == "/late.js" else "n" + u.query, headers=[("Set-Cookie", f"c{u.query}=1; Path=/")])
        if p == "/most": return self.send(str(most))
        if p == "/slow": time.sleep(8); return self.send(P("late"))
        if p == "/drip":
            self.send_response(200); self.send_header("Content-Type", "text/html"); self.end_headers()
            try:
                for _ in range(60): self.wfile.write(b"x"); self.wfile.flush(); time.sleep(1)
            except OSError: pass
            self.close_connection = True; return
        if p == "/chunk":
            self.send_response(200); self.send_header("Content-Type", "text/html"); self.send_header("Transfer-Encoding", "chunked"); self.send_header("Connection", "close"); self.end_headers()
            for part in (b"<p>one ", b"two</p>"): self.wfile.write(b"%x\r\n%s\r\n" % (len(part), part))
            self.wfile.write(b"0\r\n\r\n"); self.close_connection = True; return
        if p == "/keep.js":
            if self.headers.get("If-None-Match") == '"v1"': return self.send("", 304, [("Cache-Control", "max-age=60"), ("ETag", '"v1"')])
            return self.send("var kept = 1;", headers=[("Cache-Control", urllib.parse.unquote(u.query)), ("ETag", '"v1"')], type_="text/javascript")
        if p == "/keep.css": return self.send("p{color:red}", headers=[("Cache-Control", "max-age=60"), ("Set-Cookie", "k=1")], type_="text/css")
        if p == "/nothing": return self.send("", int(u.query))
        if p == "/file": return self.send(b"\x00\x01\x02", type_="application/octet-stream")
        if p == "/search": return self.send(P("results for " + u.query))
        self.send(P("not here"), 404)
    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0))).decode(); self.note(body)
        if self.path.startswith("/keep"): return self.send("", 307, [("Location", f"{other}/take")])
        self.send("took " + body if self.path == "/take" and "item" in body else P("took " + body))
    def log_message(self, *a): pass
    def handle_one_request(self):
        try: super().handle_one_request()
        except (BrokenPipeError, ConnectionResetError): self.close_connection = True
s = http.server.ThreadingHTTPServer(("127.0.0.1", port), H)
if len(sys.argv) > 4:
    c = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain(sys.argv[3], sys.argv[4]); s.socket = c.wrap_socket(s.socket, server_side=True)
s.serve_forever()
