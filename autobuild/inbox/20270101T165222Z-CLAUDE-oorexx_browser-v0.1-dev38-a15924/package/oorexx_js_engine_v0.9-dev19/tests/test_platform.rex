/* Temporary test for JSPlatform.cls (Round 6 platform classes).
   Wiring assumed present: JSBuiltins install calls
   .JSPlatform~install(interp), callNative routes platform.* to
   .JSPlatform~callNative, Rexxmas requires JSPlatform.cls and
   provides engine~registerFetcher.
   Run from package root:
     REXX_PATH=src ~/workspace/oorexx-local/bin/rexx tests/test_platform.rex */
signal on syntax name testFailed
numeric digits 17
engine = .Rexxmas~new
.PlatState~setup(engine)

call section "globals present"
call check "typeof URL", "function"
call check "typeof URLSearchParams", "function"
call check "typeof Headers", "function"
call check "typeof Request", "function"
call check "typeof Response", "function"
call check "typeof fetch", "function"
call check "typeof AbortController", "function"
call check "typeof AbortSignal", "function"
call check "typeof Event", "function"
call check "typeof CustomEvent", "function"
call check "typeof EventTarget", "function"
call check "typeof FormData", "function"
call check "typeof TextEncoder", "function"
call check "typeof TextDecoder", "function"
call check "typeof atob", "function"
call check "typeof btoa", "function"
call check "typeof structuredClone", "function"
call check "typeof crypto", "object"
call check "typeof crypto.getRandomValues", "function"
call check "typeof crypto.randomUUID", "function"
call check "typeof crypto.subtle", "object"
call check "typeof crypto.subtle.digest", "function"
call check "typeof performance", "object"
call check "typeof performance.now", "function"
call check "typeof Intl", "object"
call check "typeof Intl.NumberFormat", "function"
call check "typeof Intl.DateTimeFormat", "function"
call check "typeof Uint8Array", "function"
call check "typeof ArrayBuffer", "function"
call check "typeof DOMException", "function"
call check "URL.prototype[Symbol.toStringTag]", "URL"
call check "Object.prototype.toString.call(new Headers())", ,
  "[object Headers]"

call section "URL parsing"
call check "new URL('https://user:pw@example.com:8443/a/b?x=1#frag').href", ,
  "https://user:pw@example.com:8443/a/b?x=1#frag"
call check "new URL('https://example.com/a').protocol", "https:"
call check "new URL('https://example.com/a').hostname", "example.com"
call check "new URL('https://example.com:443/a').port", ""
call check "new URL('https://example.com:443/a').host", "example.com"
call check "new URL('http://example.com:8080/a').host", "example.com:8080"
call check "new URL('http://example.com:8080/a').origin", ,
  "http://example.com:8080"
call check "new URL('https://EXAMPLE.com/A B').href", ,
  "https://example.com/A%20B"
call check "new URL('https://example.com').pathname", "/"
call check "new URL('https://example.com/a?x=1').search", "?x=1"
call check "new URL('https://example.com/a#h').hash", "#h"
call check "new URL('https://example.com/a').search", ""
call check "new URL('mailto:tom@example.com').protocol", "mailto:"
call check "new URL('mailto:tom@example.com').pathname", "tom@example.com"
call check "new URL('mailto:tom@example.com').origin", "null"
call check "new URL('file:///tmp/x.txt').href", "file:///tmp/x.txt"
call check "String(new URL('https://example.com/a'))", ,
  "https://example.com/a"
call check "JSON.stringify(new URL('https://example.com/a'))", ,
  '"https://example.com/a"'
call check "new URL('https://example.com/a') instanceof URL", "true"
call checkThrows "new URL('not a url')", "TypeError"
call checkThrows "new URL('/relative')", "TypeError"
call checkThrows "URL('https://example.com/')", "TypeError"
call check "URL.canParse('https://example.com/')", "true"
call check "URL.canParse('nope')", "false"
call check "URL.parse('nope')", "null"

call section "URL relative resolution"
call check "new URL('/abs', 'https://example.com/a/b?x=1#f').href", ,
  "https://example.com/abs"
call check "new URL('rel', 'https://example.com/a/b').href", ,
  "https://example.com/a/rel"
call check "new URL('../up', 'https://example.com/a/b/c').href", ,
  "https://example.com/a/up"
call check "new URL('./dot', 'https://example.com/a/b').href", ,
  "https://example.com/a/dot"
call check "new URL('//other.com/x', 'https://example.com/a').href", ,
  "https://other.com/x"
call check "new URL('?q=2', 'https://example.com/a?x=1#f').href", ,
  "https://example.com/a?q=2"
call check "new URL('#g', 'https://example.com/a?x=1#f').href", ,
  "https://example.com/a?x=1#g"
call check "new URL('', 'https://example.com/a?x=1#f').href", ,
  "https://example.com/a?x=1"
call check "new URL('a/./b/../c', 'https://example.com/x/').href", ,
  "https://example.com/x/a/c"

call section "URL setters and searchParams link"
call checkRun "const u=new URL('https://example.com/a?x=1'); u.pathname='/b c'; u.href", ,
  "https://example.com/b%20c?x=1"
call checkRun "const u=new URL('https://example.com/a'); u.search='?y=2'; u.searchParams.get('y')", "2"
call checkRun "const u=new URL('https://example.com/a?x=1'); u.searchParams.set('x','9'); u.href", ,
  "https://example.com/a?x=9"
call checkRun "const u=new URL('https://example.com/a?x=1'); const sp=u.searchParams; u.href='https://other.com/z?q=3'; (u.searchParams===sp)+':'+sp.get('q')", ,
  "true:3"
call checkRun "const u=new URL('https://example.com/a'); u.hash='frag'; u.href", ,
  "https://example.com/a#frag"
call checkRun "const u=new URL('https://example.com/a'); u.protocol='http:'; u.href", ,
  "http://example.com/a"
call checkRun "const u=new URL('https://example.com/a'); u.hostname='other.com'; u.port='8443'; u.host", ,
  "other.com:8443"
call checkRun "const u=new URL('https://example.com:8443/a'); u.port='443'; u.href", ,
  "https://example.com/a"
call checkRun "const u=new URL('https://example.com/a?x=1'); u.search=''; u.href", ,
  "https://example.com/a"

call section "URLSearchParams"
call check "new URLSearchParams('?a=1&b=two+words&a=3').get('a')", "1"
call check "(()=>{const f=new FormData(); f.append('a','1'); f.append('b','x y'); return String(new URLSearchParams(f))})()", "a=1&b=x+y"
call check "new URLSearchParams('a=1&a=3').getAll('a').join(',')", "1,3"
call check "new URLSearchParams('a=1&b=two+words').get('b')", "two words"
call check "new URLSearchParams('a=%41%42').get('a')", "AB"
call check "new URLSearchParams([['a','1'],['b','2']]).toString()", "a=1&b=2"
call check "new URLSearchParams({a:'1',b:'2'}).toString()", "a=1&b=2"
call check "new URLSearchParams('a=1&b=2').size", "2"
call check "new URLSearchParams('a=1').has('a')", "true"
call check "new URLSearchParams('a=1').get('zz')", "null"
call checkRun "const p=new URLSearchParams('a=1'); p.append('a','2'); p.set('b','x y'); p.toString()", ,
  "a=1&a=2&b=x+y"
call checkRun "const p=new URLSearchParams('a=1&b=2&a=3'); p.delete('a','1'); p.toString()", ,
  "b=2&a=3"
call checkRun "const p=new URLSearchParams('b=2&a=1'); p.sort(); p.toString()", "a=1&b=2"
call check "[...new URLSearchParams('a=1&b=2')].map(e=>e.join('=')).join('&')", "a=1&b=2"
call check "[...new URLSearchParams('a=1&b=2').keys()].join(',')", "a,b"
call checkRun "let s=''; new URLSearchParams('a=1&b=2').forEach((v,k)=>{s+=k+v;}); s", "a1b2"
call checkThrows "URLSearchParams('a=1')", "TypeError"

call section "Headers"
call check "new Headers({'Content-Type':'text/html'}).get('content-type')", ,
  "text/html"
call check "new Headers([['X-A','1'],['x-a','2']]).get('X-A')", "1, 2"
call checkRun "const h=new Headers(); h.append('x-a','1'); h.append('X-A','2'); h.get('x-a')", "1, 2"
call checkRun "const h=new Headers({'x-b':'2','x-a':'1'}); [...h.keys()].join(',')", "x-a,x-b"
call checkRun "const h=new Headers({'x-a':'1'}); h.set('X-A','9'); h.get('x-a')+':'+h.has('X-A')", "9:true"
call checkRun "const h=new Headers({'x-a':'1'}); h.delete('x-a'); String(h.get('x-a'))+':'+h.has('x-a')", ,
  "null:false"
call check "new Headers(new Headers({'x-a':'1'})).get('x-a')", "1"
call checkThrows "new Headers({'bad name':'1'})", "TypeError"
call checkThrows "Headers()", "TypeError"

call section "Event / EventTarget / CustomEvent"
call check "new Event('click').type", "click"
call check "new Event('click',{bubbles:true}).bubbles", "true"
call check "new Event('click').cancelable", "false"
call check "new CustomEvent('x',{detail:42}).detail", "42"
call checkRun "const et=new EventTarget(); let s=''; et.addEventListener('hi',function(e){s+=this===et; s+=e.type; s+=e.target===et; s+=e.currentTarget===et; s+=e.eventPhase;}); et.dispatchEvent(new Event('hi')); s", ,
  "truehitruetrue2"
call checkRun "const et=new EventTarget(); let n=0; et.addEventListener('x',()=>{n++;},{once:true}); et.dispatchEvent(new Event('x')); et.dispatchEvent(new Event('x')); ''+n", "1"
call checkRun "const et=new EventTarget(); let n=0; const f=()=>{n++;}; et.addEventListener('x',f); et.removeEventListener('x',f); et.dispatchEvent(new Event('x')); ''+n", "0"
call checkRun "const et=new EventTarget(); let s=''; et.addEventListener('x',e=>{s+='a'; e.stopImmediatePropagation();}); et.addEventListener('x',()=>{s+='b';}); et.dispatchEvent(new Event('x')); s", "a"
call checkRun "const et=new EventTarget(); const ev=new Event('x',{cancelable:true}); et.addEventListener('x',e=>e.preventDefault()); ''+et.dispatchEvent(ev)+':'+ev.defaultPrevented", ,
  "false:true"
call checkRun "const ev=new Event('x'); ev.preventDefault(); ''+ev.defaultPrevented", "false"
call checkRun "const et=new EventTarget(); const o={handleEvent(e){this.seen=e.type;}}; et.addEventListener('y',o); et.dispatchEvent(new Event('y')); o.seen", "y"
call checkThrows "Event('x')", "TypeError"
call checkThrows "EventTarget()", "TypeError"
call check "Event.AT_TARGET", "2"

call section "AbortController / AbortSignal"
call check "new AbortController().signal.aborted", "false"
call checkRun "const c=new AbortController(); let s=''; c.signal.addEventListener('abort',()=>{s='aborted:'+c.signal.reason.name;}); c.abort(); s+':'+c.signal.aborted", ,
  "aborted:AbortError:true"
call checkRun "const c=new AbortController(); c.abort(new Error('stop')); c.signal.reason.message", "stop"
call checkRun "const c=new AbortController(); c.abort(); let s=''; try{c.signal.throwIfAborted();}catch(e){s=e.name;} s", ,
  "AbortError"
call check "AbortSignal.abort().aborted", "true"
call check "AbortSignal.abort('why').reason", "why"
call checkThrows "new AbortSignal()", "TypeError"
call checkRun "const c=new AbortController(); let s=''; c.signal.onabort=()=>{s='onabort';}; c.abort(); s", "onabort"
call checkRun "const a=new AbortController(); const s=AbortSignal.any([a.signal]); a.abort('no'); ''+s.aborted+':'+s.reason", ,
  "true:no"

call section "Uint8Array / ArrayBuffer"
call check "new Uint8Array(3).length", "3"
call check "new Uint8Array([1,2,300]).join(',')", "1,2,44"
call check "[...new Uint8Array([4,5])].join(',')", "4,5"
call checkRun "const u=new Uint8Array(2); u[0]=257; u[1]=9; u[0]+','+u[1]+','+u.length", "1,9,2"
call check "new Uint8Array([1,2,3]).subarray(1).join(',')", "2,3"
call checkRun "const u=new Uint8Array([1,2,3]); const v=u.subarray(1); v[0]=99; ''+u[1]", "99"
call check "new Uint8Array([1,2,3]).slice(1).join(',')", "2,3"
call checkRun "const u=new Uint8Array(4); u.set([7,8],1); u.join(',')", "0,7,8,0"
call check "new Uint8Array(new ArrayBuffer(5)).byteLength", "5"
call check "new ArrayBuffer(5).byteLength", "5"
call check "new ArrayBuffer(5).slice(1,3).byteLength", "2"
call check "ArrayBuffer.isView(new Uint8Array(1))", "true"
call check "ArrayBuffer.isView(new ArrayBuffer(1))", "false"
call check "Uint8Array.from([1,2],x=>x*10).join(',')", "10,20"
call check "Uint8Array.of(3,4).join(',')", "3,4"
call check "new Uint8Array([3,1,2]).sort().join(',')", "1,2,3"
call checkThrows "Uint8Array(3)", "TypeError"

call section "TextEncoder / TextDecoder"
call check "new TextEncoder().encoding", "utf-8"
call check "[...new TextEncoder().encode('hi')].join(',')", "104,105"
call check "new TextEncoder().encode('').length", "0"
call check "new TextDecoder().decode(new Uint8Array([104,105]))", "hi"
call check "new TextDecoder().decode(new TextEncoder().encode('hello'))", ,
  "hello"
call check "new TextDecoder().decode()", ""
call checkRun "const dest=new Uint8Array(5); const r=new TextEncoder().encodeInto('hi',dest); r.read+','+r.written+','+dest[0]+','+dest[1]", ,
  "2,2,104,105"
call checkThrows "new TextDecoder('iso-8859-1')", "RangeError"
call checkThrows "new TextDecoder('utf-8',{fatal:true}).decode(new Uint8Array([255]))", ,
  "TypeError"
call check "new TextDecoder().decode(new Uint8Array([104,255,105])).length", "5"

call section "atob / btoa"
call check "btoa('hello')", "aGVsbG8="
call check "atob('aGVsbG8=')", "hello"
call check "atob(btoa('Rexxmas!'))", "Rexxmas!"
call check "atob('aGk')", "hi"
call checkThrows "atob('!!!')", "InvalidCharacterError"
call checkRun "let s=''; try{atob('a');}catch(e){s=e.name+':'+(e instanceof DOMException);} s", ,
  "InvalidCharacterError:true"

call section "FormData"
call checkRun "const f=new FormData(); f.append('a','1'); f.append('a','2'); f.get('a')+':'+f.getAll('a').join(',')", ,
  "1:1,2"
call checkRun "const f=new FormData(); f.set('a','1'); f.set('a','2'); f.getAll('a').join(',')", "2"
call checkRun "const f=new FormData(); f.append('a','1'); ''+f.has('a'); f.delete('a'); ''+f.has('a')", "false"
call check "[...(()=>{const f=new FormData(); f.append('a','1'); return f;})()].map(e=>e.join('=')).join('&')", "a=1"

call section "Request / Response"
call check "new Request('https://example.com/a').method", "GET"
call check "new Request('https://example.com/a').url", "https://example.com/a"
call check "new Request('https://example.com/a',{method:'post',body:'hi'}).method", "POST"
call checkThrows "new Request('https://example.com/',{method:'GET',body:'x'})", "TypeError"
call checkThrows "new Request('not a url')", "TypeError"
call check "new Response('hi').status", "200"
call check "new Response('hi').ok", "true"
call check "new Response(null,{status:404}).ok", "false"
call check "new Response(null,{status:404,statusText:'Not Found'}).statusText", "Not Found"
call check "new Response('hi').headers.get('content-type')", ,
  "text/plain;charset=UTF-8"
call checkThrows "new Response(null,{status:99})", "RangeError"
call checkRun "globalThis.out=''; new Response('hello').text().then(t=>{globalThis.out=t;}); 0", "0"
call check "globalThis.out", "hello"
call checkRun "globalThis.out=''; new Response('{""a"":1}').json().then(o=>{globalThis.out=''+o.a;}); 0", "0"
call check "globalThis.out", "1"
call checkRun "globalThis.out=''; new Response('hi').arrayBuffer().then(b=>{globalThis.out=''+b.byteLength+':'+new Uint8Array(b)[0];}); 0", "0"
call check "globalThis.out", "2:104"
call checkRun "globalThis.out=''; const r=new Response('x'); r.text().then(()=>r.text()).catch(e=>{globalThis.out=e.name;}); 0", "0"
call check "globalThis.out", "TypeError"
call checkRun "globalThis.out=''; const r=new Response('orig'); const c=r.clone(); r.text().then(t=>c.text()).then(t=>{globalThis.out=t;}); 0", "0"
call check "globalThis.out", "orig"
call check "Response.json({a:1}).headers.get('content-type')", ,
  "application/json"
call checkRun "globalThis.out=''; Response.json({a:2}).json().then(o=>{globalThis.out=''+o.a;}); 0", "0"
call check "globalThis.out", "2"
call check "Response.error().type", "error"
call check "Response.error().status", "0"
call check "Response.redirect('https://example.com/x',301).headers.get('location')", ,
  "https://example.com/x"
call checkThrows "Response.redirect('https://example.com/x',200)", "RangeError"
call checkRun "globalThis.out=''; new Request('https://example.com/',{method:'POST',body:'payload'}).text().then(t=>{globalThis.out=t;}); 0", "0"
call check "globalThis.out", "payload"

call section "fetch with host fetcher"
engine~registerFetcher(.FakeFetcher~new)
call checkRun "globalThis.out=''; fetch('https://example.com/data').then(r=>{globalThis.out=r.status+':'+r.statusText+':'+r.url+':'+r.headers.get('x-test'); return r.text();}).then(t=>{globalThis.out+=':'+t;}); 0", "0"
call check "globalThis.out", "200:OK:https://example.com/data:yes:hello from host"
call checkRun "globalThis.out=''; fetch('https://example.com/missing').then(r=>{globalThis.out=''+r.status+':'+r.ok;}); 0", "0"
call check "globalThis.out", "404:false"
call checkRun "globalThis.out=''; fetch('https://example.com/echo',{method:'POST',body:'ping',headers:{'x-in':'1'}}).then(r=>r.text()).then(t=>{globalThis.out=t;}); 0", "0"
call check "globalThis.out", "POST:ping:1"
call checkRun "globalThis.out=''; fetch('https://example.com/boom').catch(e=>{globalThis.out=e.name+':'+e.message;}); 0", "0"
call check "globalThis.out", "TypeError:fetch failed: connection refused (fake)"
call checkRun "globalThis.out=''; const c=new AbortController(); c.abort(); fetch('https://example.com/data',{signal:c.signal}).catch(e=>{globalThis.out=e.name;}); 0", "0"
call check "globalThis.out", "AbortError"
call checkRun "globalThis.out=''; fetch('not a url').catch(e=>{globalThis.out=e.name;}); 0", "0"
call check "globalThis.out", "TypeError"

call section "fetch with no fetcher / JS fetcher"
engine2 = .Rexxmas~new
.PlatState~setup(engine2)
call checkRun "globalThis.out=''; fetch('https://example.com/').catch(e=>{globalThis.out=e.message;}); 0", "0"
call check "globalThis.out", "fetch failed: no fetcher registered"
call checkRun "globalThis.out=''; fetch('https://example.com/').catch(e=>{globalThis.out=e.name;}); 0", "0"
call check "globalThis.out", "TypeError"
jsFetcher = engine2~eval("(url, init) => new Response('js:' + url + ':' + init.method)")
engine2~registerFetcher(jsFetcher)
call checkRun "globalThis.out=''; fetch('https://example.com/x',{method:'PUT'}).then(r=>r.text()).then(t=>{globalThis.out=t;}); 0", "0"
call check "globalThis.out", "js:https://example.com/x:PUT"
.PlatState~setup(engine)

call section "structuredClone"
call check "structuredClone(42)", "42"
call check "structuredClone('s')", "s"
call check "structuredClone(null)", "null"
call checkRun "const o={a:[1,{b:2}]}; const c=structuredClone(o); c.a[1].b=99; ''+o.a[1].b+':'+c.a[0]", "2:1"
call checkRun "const o={}; o.self=o; const c=structuredClone(o); ''+(c.self===c)+':'+(c!==o)", "true:true"
call checkRun "const m=new Map([['k',{v:1}]]); const c=structuredClone(m); c.get('k').v=9; ''+m.get('k').v+':'+(c instanceof Map)", "1:true"
call checkRun "const s=new Set([1,2]); const c=structuredClone(s); ''+c.size+':'+c.has(2)", "2:true"
call checkRun "const d=new Date(0); const c=structuredClone(d); ''+c.getTime()+':'+(c instanceof Date)", "0:true"
call checkRun "const r=/ab+c/gi; const c=structuredClone(r); c.source+':'+c.flags", "ab+c:gi"
call checkRun "const u=new Uint8Array([1,2]); const c=structuredClone(u); c[0]=99; ''+u[0]+':'+c[0]", "1:99"
call check "String(structuredClone(10n))", "10"
call checkThrows "structuredClone(()=>{})", "DataCloneError"
call checkThrows "structuredClone(Symbol('x'))", "DataCloneError"

call section "crypto / performance"
call checkRun "const u=new Uint8Array(16); const r=crypto.getRandomValues(u); ''+(r===u)+':'+u.length", "true:16"
call checkRun "const u=new Uint8Array(32); crypto.getRandomValues(u); let any=false; for(const b of u){if(b!==0)any=true;} ''+any", "true"
call check "crypto.randomUUID().length", "36"
call check "crypto.randomUUID()[14]", "4"
call checkRun "const id=crypto.randomUUID(); ''+(/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/.test(id))", "true"
call check "performance.now() >= 0", "true"
call checkRun "const a=performance.now(); const b=performance.now(); ''+(b>=a)", "true"
call check "performance.timeOrigin > 0", "true"

call section "Intl.NumberFormat"
call check "new Intl.NumberFormat('en-GB').format(1234567.891)", ,
  "1,234,567.891"
call check "new Intl.NumberFormat('en-GB',{style:'currency',currency:'GBP'}).format(1234.5)", ,
  "£1,234.50"
call check "new Intl.NumberFormat('en-US',{style:'currency',currency:'USD'}).format(9.9)", ,
  "$9.90"
call check "new Intl.NumberFormat('en-GB',{style:'currency',currency:'EUR'}).format(9.9)", ,
  "€9.90"
call check "new Intl.NumberFormat('en-GB',{style:'percent'}).format(0.1234)", "12%"
call check "new Intl.NumberFormat('en-GB',{minimumFractionDigits:2,maximumFractionDigits:2}).format(1.5)", ,
  "1.50"
call check "new Intl.NumberFormat('en-GB',{useGrouping:false}).format(1234567)", ,
  "1234567"
call check "Intl.NumberFormat('en-GB').format(1000)", "1,000"
call checkRun "const f=new Intl.NumberFormat('en-GB').format; f(1234)", "1,234"
call check "new Intl.NumberFormat('en-GB').resolvedOptions().locale", "en-GB"
call check "new Intl.NumberFormat('en-GB',{style:'currency',currency:'GBP'}).formatToParts(1.5).map(p=>p.type).join(',')", ,
  "currency,integer,decimal,fraction"
call checkThrows "new Intl.NumberFormat('en-GB',{style:'currency'})", "TypeError"

call section "Intl.DateTimeFormat"
call check "new Intl.DateTimeFormat('en-GB').format(new Date(Date.UTC(2026,11,22)))", ,
  "22/12/2026"
call check "new Intl.DateTimeFormat('en-US').format(new Date(Date.UTC(2026,11,22)))", ,
  "12/22/2026"
call check "new Intl.DateTimeFormat('en-GB',{dateStyle:'medium'}).format(new Date(Date.UTC(2026,11,22)))", ,
  "22 Dec 2026"
call check "new Intl.DateTimeFormat('en-GB',{dateStyle:'long'}).format(new Date(Date.UTC(2026,11,22)))", ,
  "22 December 2026"
call check "new Intl.DateTimeFormat('en-GB',{dateStyle:'full'}).format(new Date(Date.UTC(2026,11,22)))", ,
  "Tuesday, 22 December 2026"
call check "new Intl.DateTimeFormat('en-GB',{day:'numeric',month:'short',year:'numeric'}).format(new Date(Date.UTC(2026,11,22)))", ,
  "22 Dec 2026"
call check "new Intl.DateTimeFormat('en-GB',{hour:'2-digit',minute:'2-digit',second:'2-digit'}).format(new Date(Date.UTC(2026,11,22,13,5,9)))", ,
  "13:05:09"
call check "new Intl.DateTimeFormat('en-GB').resolvedOptions().locale", "en-GB"
call check "Intl.getCanonicalLocales('en-GB').join(',')", "en-GB"

call section "AbortSignal.timeout (virtual clock)"
call checkRun "globalThis.out=''; const s=AbortSignal.timeout(1000); s.addEventListener('abort',()=>{globalThis.out=s.reason.name;}); ''+s.aborted", "false"
engine~advanceTime(1000)
call check "globalThis.out", "TimeoutError"

engine~dispose
engine2~dispose
say "PASS test_platform:" .PlatState~count "asserts"
exit 0

testFailed:
cond = condition('O')
say "FAIL test_platform:" cond["MESSAGE"] cond["ADDITIONAL"]
exit 1

::routine section
  use strict arg name
  say "--" name
  return

::routine check
  use strict arg source, expected
  v = .PlatState~engine~eval(source)
  call assertEq stringify(v), expected, source
  return

::routine checkRun
  use strict arg source, expected
  out = .PlatState~engine~runSafe(source)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("checkRun failed for: "source" -> "out["error"]~string)
  end
  call assertEq stringify(out["value"]), expected, source
  return

::routine checkThrows
  use strict arg source, needle
  out = .PlatState~engine~runSafe(source)
  .PlatState~bump
  if out["status"] = "ok" then do
    raise syntax 93.900 additional ("expected throw for: "source)
  end
  errText = out["error"]~string
  if out["error"]~isA(.JSValue) then do
    errText = .JSConvert~inspect(out["error"])
    if out["error"]~isObject then do
      errText = errText" ".JSConvert~toStringJS(out["error"]~jsGet("name"))
      errText = errText" ".JSConvert~toStringJS(out["error"]~jsGet("message"))
    end
  end
  if pos(needle, errText) = 0 then do
    raise syntax 93.900 additional ("throw for "source" missing '"needle"': "errText)
  end
  return

::routine stringify
  use strict arg v
  if v~isA(.JSString) then return v~value
  if v~isA(.JSUndefined) then return "undefined"
  if v~isA(.JSNull) then return "null"
  return .JSConvert~toStringJS(v)

::routine assertEq
  use strict arg actual, expected, label
  .PlatState~bump
  if actual~identityHash == .nil~identityHash then do
    if expected~identityHash == .nil~identityHash then return
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got [.nil]")
  end
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::class PlatState public
::method setup class unguarded
  expose engine count
  use strict arg engineArg
  engine = engineArg
  if \var("count") then count = 0
::method engine class unguarded
  expose engine
  return engine
::method count class unguarded
  expose count
  return count
::method bump class unguarded
  expose count
  count = count + 1
  return count

/* Fake host fetcher per the JSPlatform contract. */
::class FakeFetcher public
::method fetch unguarded
  use strict arg req
  resp = .directory~new
  if pos("/missing", req["url"]) > 0 then do
    resp["status"] = 404
    resp["body"] = "not here"
    return resp
  end
  if pos("/boom", req["url"]) > 0 then do
    raise syntax 93.900 additional ("connection refused (fake)")
  end
  if pos("/echo", req["url"]) > 0 then do
    resp["status"] = 200
    resp["body"] = req["method"]":"req["body"]":"req["headers"]["x-in"]
    return resp
  end
  resp["status"] = 200
  headers = .directory~new
  headers["x-test"] = "yes"
  resp["headers"] = headers
  resp["body"] = "hello from host"
  return resp

::requires "Rexxmas.cls"
